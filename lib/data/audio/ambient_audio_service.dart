import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../../app/local_prefs.dart';
import 'ambient_sound_synthesizer.dart';

/// Opções de som ambiente disponíveis para acompanhar a leitura e a oração.
enum AmbientSound {
  off(
    label: 'Desligado',
    subtitle: 'Sem som de fundo',
  ),
  rain(
    label: 'Chuva',
    subtitle: 'Chuva suave e constante',
  ),
  fireplace(
    label: 'Fogueira',
    subtitle: 'Brasas e estalos acolhedores',
  ),
  meditation(
    label: 'Meditação',
    subtitle: 'Harmonia serena para oração',
  );

  const AmbientSound({
    required this.label,
    required this.subtitle,
  });

  final String label;
  final String subtitle;
}

/// Contrato do reprodutor de som ambiente em loop, isolado para facilitar testes.
abstract interface class AmbientAudioPlayer {
  Future<void> playLoop(AmbientSound sound, {required double volume});

  Future<void> setVolume(double volume);

  Future<void> stop();

  Future<void> dispose();
}

/// Implementação real usando `audioplayers`, com criação sob demanda para não
/// inicializar canais nativos quando o usuário não ativa o som ambiente.
class AudioPlayersAmbientPlayer implements AmbientAudioPlayer {
  AudioPlayersAmbientPlayer({AudioPlayer Function()? playerFactory})
    : _playerFactory = playerFactory ?? AudioPlayer.new;

  final AudioPlayer Function() _playerFactory;
  AudioPlayer? _player;
  bool _contextConfigured = false;

  Future<AudioPlayer> _ensurePlayer() async {
    final existing = _player;
    if (existing != null) return existing;

    final created = _playerFactory();
    _player = created;

    if (!kIsWeb && !_contextConfigured) {
      _contextConfigured = true;
      try {
        await created.setAudioContext(
          AudioContextConfig(
            focus: AudioContextConfigFocus.mixWithOthers,
          ).build(),
        );
      } catch (_) {
        // Segue com o contexto padrão caso a plataforma não suporte mixagem.
      }
    }
    return created;
  }

  @override
  Future<void> playLoop(AmbientSound sound, {required double volume}) async {
    if (sound == AmbientSound.off) {
      await stop();
      return;
    }
    final wavBytes = AmbientSoundSynthesizer.wavFor(sound);
    final player = await _ensurePlayer();
    await player.stop();
    await player.setReleaseMode(ReleaseMode.loop);
    await player.setVolume(volume.clamp(0.0, 1.0));
    await player.play(BytesSource(wavBytes, mimeType: 'audio/wav'));
  }

  @override
  Future<void> setVolume(double volume) async {
    final player = _player;
    if (player == null) return;
    await player.setVolume(volume.clamp(0.0, 1.0));
  }

  @override
  Future<void> stop() async {
    final player = _player;
    if (player == null) return;
    await player.stop();
  }

  @override
  Future<void> dispose() async {
    final player = _player;
    _player = null;
    if (player == null) return;
    await player.dispose();
  }
}

/// Controla o som ambiente global (chuva, fogueira ou meditação) e seu volume.
///
/// O volume começa baixo por padrão (18%) para não competir com a leitura em
/// voz alta nem distrair durante a oração.
class AmbientAudioController extends ChangeNotifier {
  AmbientAudioController({
    AmbientAudioPlayer? player,
    double initialVolume = defaultVolume,
    this.persist = false,
  }) : _player = player ?? AudioPlayersAmbientPlayer(),
       _volume = initialVolume.clamp(minVolume, maxVolume).toDouble();

  factory AmbientAudioController.fromSaved({AmbientAudioPlayer? player}) {
    final rawVolume = readLocalPref(_volumePrefKey);
    final parsed = rawVolume != null ? double.tryParse(rawVolume) : null;
    return AmbientAudioController(
      player: player,
      initialVolume: parsed ?? defaultVolume,
      persist: true,
    );
  }

  static const _volumePrefKey = 'estudo_biblico_ambient_volume';
  static const double minVolume = 0.0;
  static const double maxVolume = 1.0;

  /// Volume inicial bem baixo (18%) para fundo sutil.
  static const double defaultVolume = 0.18;

  /// Fator de atenuação automática quando a leitura em voz alta está ativa.
  static const double duckFactor = 0.35;

  final AmbientAudioPlayer _player;
  final bool persist;

  AmbientSound _sound = AmbientSound.off;
  double _volume;
  bool _ducked = false;
  String? _errorMessage;
  int _operationToken = 0;
  bool _disposed = false;

  AmbientSound get sound => _sound;
  double get volume => _volume;
  bool get isDucked => _ducked;
  double get effectiveVolume =>
      (_volume * (_ducked ? duckFactor : 1.0)).clamp(minVolume, maxVolume).toDouble();
  int get volumePercent => (_volume * 100).round();
  bool get isPlaying => _sound != AmbientSound.off;
  String? get errorMessage => _errorMessage;

  Future<void> selectSound(AmbientSound next) async {
    if (_disposed) return;
    if (next == _sound && _errorMessage == null) return;

    final token = ++_operationToken;
    _sound = next;
    _errorMessage = null;
    notifyListeners();

    try {
      if (next == AmbientSound.off) {
        await _player.stop();
      } else {
        await _player.playLoop(next, volume: effectiveVolume);
      }
    } catch (_) {
      if (_disposed || token != _operationToken) return;
      _sound = AmbientSound.off;
      _errorMessage =
          'Não foi possível reproduzir o som ambiente neste navegador.';
      notifyListeners();
    }
  }

  Future<void> toggleSound(AmbientSound target) {
    if (_sound == target) {
      return selectSound(AmbientSound.off);
    }
    return selectSound(target);
  }

  Future<void> stop() => selectSound(AmbientSound.off);

  Future<void> setDucked(bool ducked) async {
    if (_disposed || _ducked == ducked) return;
    _ducked = ducked;
    if (isPlaying) {
      try {
        await _player.setVolume(effectiveVolume);
      } catch (_) {
        // Mantém o estado de atenuação mesmo se o player falhar.
      }
    }
  }

  Future<void> setVolume(double value) async {
    if (_disposed) return;
    final clamped = value.clamp(minVolume, maxVolume).toDouble();
    if ((clamped - _volume).abs() < 0.001) return;
    _volume = clamped;
    if (persist) {
      writeLocalPref(_volumePrefKey, clamped.toStringAsFixed(3));
    }
    notifyListeners();

    if (isPlaying) {
      try {
        await _player.setVolume(effectiveVolume);
      } catch (_) {
        // Mantém o volume atualizado no estado mesmo se o player falhar.
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _operationToken++;
    _player.dispose();
    super.dispose();
  }
}
