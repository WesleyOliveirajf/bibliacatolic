import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../sources/supabase_config.dart';
import 'audio_service.dart';
import 'device_tts_audio_service.dart';

/// Reprodutor de áudio gerado na nuvem. Existe para permitir testes sem o
/// canal nativo do `audioplayers`.
abstract interface class CloudAudioPlayer {
  Stream<void> get onComplete;
  Future<void> play(Uint8List mp3);
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
  void dispose();
}

class AudioPlayersCloudPlayer implements CloudAudioPlayer {
  AudioPlayersCloudPlayer() : _player = AudioPlayer();

  final AudioPlayer _player;
  bool _contextConfigured = false;

  Future<void> _ensureAudioContext() async {
    if (kIsWeb || _contextConfigured) return;
    _contextConfigured = true;
    try {
      await _player.setAudioContext(
        AudioContextConfig(
          focus: AudioContextConfigFocus.mixWithOthers,
        ).build(),
      );
    } catch (_) {
      // Segue com o contexto padrão caso a plataforma não suporte mixagem.
    }
  }

  @override
  Stream<void> get onComplete => _player.onPlayerComplete;

  @override
  Future<void> play(Uint8List mp3) async {
    await _ensureAudioContext();
    await _player.play(BytesSource(mp3, mimeType: 'audio/mpeg'));
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> resume() => _player.resume();

  @override
  Future<void> stop() => _player.stop();

  @override
  void dispose() => _player.dispose();
}

class _CloudHttpException extends http.ClientException {
  _CloudHttpException(this.statusCode, super.message);

  final int statusCode;
}

/// Motor de voz neural (Azure Speech via Edge Function do Supabase).
///
/// Inclui circuit breaker, cache LRU em memória, pré-carregamento do próximo
/// trecho e pausa/retomada no ponto exato. Quando a nuvem falha ou ainda não
/// está configurada, cai automaticamente para a melhor voz natural disponível
/// no dispositivo.
class CloudTtsEngine implements TtsEngine {
  CloudTtsEngine({
    Uri? endpoint,
    this.apiKey = SupabaseConfig.publishableKey,
    http.Client? client,
    CloudAudioPlayer? player,
    TtsEngine? fallback,
    this.isWeb = kIsWeb,
    this.timeout = const Duration(seconds: 15),
    DateTime Function()? clock,
  }) : _endpoint =
           endpoint ??
           Uri.parse('${SupabaseConfig.url}/functions/v1/tts-azure'),
       _client = client ?? http.Client(),
       _player = player ?? AudioPlayersCloudPlayer(),
       _fallback = fallback ?? FlutterTtsEngine(),
       _clock = clock ?? DateTime.now {
    _completeSub = _player.onComplete.listen((_) => _handleCloudComplete());
  }

  /// Vozes neurais pt-BR disponíveis no servidor. Os nomes precisam ser os
  /// mesmos da lista `ALLOWED_VOICES` da Edge Function.
  static const neuralVoices = <TtsVoiceOption>[
    TtsVoiceOption(
      name: 'pt-BR-ThalitaMultilingualNeural',
      locale: 'pt-BR',
      isNatural: true,
      isCloud: true,
    ),
    TtsVoiceOption(
      name: 'pt-BR-AntonioNeural',
      locale: 'pt-BR',
      isNatural: true,
      isCloud: true,
    ),
    TtsVoiceOption(
      name: 'pt-BR-MacerioMultilingualNeural',
      locale: 'pt-BR',
      isNatural: true,
      isCloud: true,
    ),
    TtsVoiceOption(
      name: 'pt-BR-FranciscaNeural',
      locale: 'pt-BR',
      isNatural: true,
      isCloud: true,
    ),
    TtsVoiceOption(
      name: 'pt-BR-YaraNeural',
      locale: 'pt-BR',
      isNatural: true,
      isCloud: true,
    ),
    TtsVoiceOption(
      name: 'pt-BR-DonatoNeural',
      locale: 'pt-BR',
      isNatural: true,
      isCloud: true,
    ),
  ];

  /// Limite do servidor. Trechos maiores vão para a voz do dispositivo.
  static const maxCloudChars = 2800;

  /// Quantidade máxima de áudios MP3 mantidos em cache de sessão.
  static const maxCacheEntries = 40;

  final Uri _endpoint;
  final String apiKey;
  final http.Client _client;
  final CloudAudioPlayer _player;
  final TtsEngine _fallback;
  final bool isWeb;
  final Duration timeout;
  final DateTime Function() _clock;

  final Map<String, Uint8List> _cache = <String, Uint8List>{};
  final Map<String, Future<Uint8List>> _inFlight =
      <String, Future<Uint8List>>{};

  late final StreamSubscription<void> _completeSub;
  String _voice = neuralVoices.first.name;
  String _languageTag = 'pt-BR';
  double _pluginRate = 0.5;
  int _token = 0;
  bool _playingCloud = false;
  bool _pausedCloud = false;
  bool _playingFallback = false;
  DateTime? _cloudUnavailableUntil;
  bool _fallbackVoicePrepared = false;
  bool _fallbackVoiceApplied = false;
  TtsVoiceOption? _selectedFallbackVoice;
  VoidCallback? _onComplete;
  VoidCallback? _onVoicesChanged;

  bool get _isCloudAvailable {
    final until = _cloudUnavailableUntil;
    return until == null || _clock().isAfter(until);
  }

  @override
  bool get isUsingCloudVoice => _isCloudAvailable;

  /// Converte a taxa do plugin (escala depende da plataforma) para a taxa
  /// exibida (1.0 = normal), espelhando [DeviceTtsAudioService].
  double get _displayRate => isWeb ? _pluginRate : _pluginRate * 2;

  int get _ratePercent => ((_displayRate - 1) * 100).round().clamp(-50, 100);

  String _cacheKey(String text) => '$_voice|$_ratePercent|$text';

  void _handleCloudComplete() {
    if (!_playingCloud) return;
    _playingCloud = false;
    _pausedCloud = false;
    _onComplete?.call();
  }

  void _handleFallbackComplete() {
    if (!_playingFallback) return;
    _playingFallback = false;
    _onComplete?.call();
  }

  void _openCircuitBreaker(Object error) {
    final cooldown = switch (error) {
      _CloudHttpException(statusCode: 503 || 404 || 401 || 403) =>
        const Duration(minutes: 10),
      _ => const Duration(seconds: 45),
    };
    _cloudUnavailableUntil = _clock().add(cooldown);
  }

  Future<void> _prepareFallbackVoice() async {
    if (!_fallbackVoicePrepared) {
      _fallbackVoicePrepared = true;
      try {
        final deviceVoices = await _fallback.getVoices();
        final ranked = DeviceTtsAudioService.rankVoicesForLanguage(
          deviceVoices,
          _languageTag,
        );
        if (ranked.isNotEmpty) {
          final current = _selectedFallbackVoice;
          final chosen = (current != null && ranked.contains(current))
              ? current
              : ranked.first;
          _selectedFallbackVoice = chosen;
          await _fallback.setLanguage(chosen.locale);
          await _fallback.setVoice(chosen);
          _fallbackVoiceApplied = true;
          return;
        }
      } catch (_) {
        // Segue usando a língua padrão do dispositivo se não houver lista.
      }
    }

    final selected = _selectedFallbackVoice;
    if (selected != null && !_fallbackVoiceApplied) {
      await _fallback.setLanguage(selected.locale);
      await _fallback.setVoice(selected);
      _fallbackVoiceApplied = true;
    }
  }

  Future<Uint8List> _fetchSpeech(String text) async {
    final response = await _client
        .post(
          _endpoint,
          headers: {
            'apikey': apiKey,
            'authorization': 'Bearer $apiKey',
            'content-type': 'application/json',
          },
          body: jsonEncode({
            'text': text,
            'voice': _voice,
            'ratePercent': _ratePercent,
          }),
        )
        .timeout(timeout);
    if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
      throw _CloudHttpException(
        response.statusCode,
        'Voz neural indisponível (HTTP ${response.statusCode}).',
      );
    }
    return response.bodyBytes;
  }

  Future<Uint8List> _getOrFetchSpeech(String text) {
    final key = _cacheKey(text);
    final cached = _cache.remove(key);
    if (cached != null) {
      _cache[key] = cached;
      return Future<Uint8List>.value(cached);
    }
    final pending = _inFlight[key];
    if (pending != null) return pending;

    final future = () async {
      try {
        final bytes = await _fetchSpeech(text);
        if (_cache.length >= maxCacheEntries) {
          _cache.remove(_cache.keys.first);
        }
        _cache[key] = bytes;
        return bytes;
      } finally {
        _inFlight.remove(key);
      }
    }();
    _inFlight[key] = future;
    return future;
  }

  Future<void> _speakWithDevice(String text) async {
    _playingCloud = false;
    _pausedCloud = false;
    _playingFallback = true;
    await _fallback.speak(text);
  }

  @override
  Future<bool> isLanguageAvailable(String languageTag) async {
    if (_isCloudAvailable) {
      return languageTag.toLowerCase().startsWith('pt');
    }
    return _fallback.isLanguageAvailable(languageTag);
  }

  @override
  Future<List<TtsVoiceOption>> getVoices() async {
    if (_isCloudAvailable) return neuralVoices;
    return _fallback.getVoices();
  }

  @override
  Future<void> setLanguage(String languageTag) {
    _languageTag = languageTag;
    _fallbackVoiceApplied = false;
    return _fallback.setLanguage(languageTag);
  }

  @override
  Future<void> setVoice(TtsVoiceOption voice) async {
    if (neuralVoices.any((known) => known.name == voice.name)) {
      _voice = voice.name;
      return;
    }
    if (!_isCloudAvailable) {
      _selectedFallbackVoice = voice;
      _fallbackVoicePrepared = true;
      await _fallback.setLanguage(voice.locale);
      await _fallback.setVoice(voice);
      _fallbackVoiceApplied = true;
    }
  }

  @override
  Future<void> setSpeechRate(double pluginRate) async {
    _pluginRate = pluginRate;
    await _fallback.setSpeechRate(pluginRate);
  }

  @override
  Future<void> setPitch(double pitch) => _fallback.setPitch(pitch);

  @override
  Future<void> setVolume(double volume) => _fallback.setVolume(volume);

  @override
  Future<void> configurePlatformAudio() => _fallback.configurePlatformAudio();

  @override
  Future<void> speak(String text) async {
    final token = ++_token;
    _pausedCloud = false;
    if (text.length > maxCloudChars || !_isCloudAvailable) {
      await _prepareFallbackVoice();
      if (token != _token) return;
      await _speakWithDevice(text);
      return;
    }
    try {
      final mp3 = await _getOrFetchSpeech(text);
      if (token != _token) return;
      _playingFallback = false;
      _playingCloud = true;
      await _player.play(mp3);
    } catch (error) {
      if (token != _token) return;
      final wasAvailable = _isCloudAvailable;
      _openCircuitBreaker(error);
      await _prepareFallbackVoice();
      if (token != _token) return;
      if (wasAvailable) {
        _onVoicesChanged?.call();
      }
      // Sem rede ou sem chave no servidor: a leitura continua com a melhor voz
      // natural do dispositivo.
      await _speakWithDevice(text);
    }
  }

  @override
  void prefetch(String text) {
    final trimmed = text.trim();
    if (!_isCloudAvailable ||
        trimmed.isEmpty ||
        trimmed.length > maxCloudChars) {
      return;
    }
    final key = _cacheKey(trimmed);
    if (_cache.containsKey(key) || _inFlight.containsKey(key)) return;
    unawaited(_getOrFetchSpeech(trimmed).then((_) {}, onError: (_) {}));
  }

  @override
  Future<bool> pause() async {
    if (!_playingCloud) return false;
    await _player.pause();
    _playingCloud = false;
    _pausedCloud = true;
    return true;
  }

  @override
  Future<bool> resume() async {
    if (!_pausedCloud) return false;
    await _player.resume();
    _pausedCloud = false;
    _playingCloud = true;
    return true;
  }

  @override
  Future<void> stop() async {
    _token++;
    _playingCloud = false;
    _pausedCloud = false;
    _playingFallback = false;
    await _player.stop();
    await _fallback.stop();
  }

  @override
  void setCompletionHandler(VoidCallback onComplete) {
    _onComplete = onComplete;
    _fallback.setCompletionHandler(_handleFallbackComplete);
  }

  @override
  void setCancelHandler(VoidCallback onCancel) {
    _fallback.setCancelHandler(onCancel);
  }

  @override
  void setErrorHandler(void Function(String message) onError) {
    _fallback.setErrorHandler(onError);
  }

  @override
  void setVoicesChangedHandler(VoidCallback? onVoicesChanged) {
    _onVoicesChanged = onVoicesChanged;
  }

  @override
  void dispose() {
    _completeSub.cancel();
    _client.close();
    _player.dispose();
    _fallback.dispose();
  }
}
