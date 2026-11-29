import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';

import '../sources/supabase_config.dart';
import 'audio_service.dart';
import 'device_tts_audio_service.dart';

/// Reprodutor de áudio gerado na nuvem. Existe para permitir testes sem o
/// canal nativo do `audioplayers`.
abstract interface class CloudAudioPlayer {
  Stream<void> get onComplete;
  Future<void> play(Uint8List mp3);
  Future<void> stop();
  void dispose();
}

class AudioPlayersCloudPlayer implements CloudAudioPlayer {
  AudioPlayersCloudPlayer() : _player = AudioPlayer();

  final AudioPlayer _player;

  @override
  Stream<void> get onComplete => _player.onPlayerComplete;

  @override
  Future<void> play(Uint8List mp3) => _player.play(BytesSource(mp3));

  @override
  Future<void> stop() => _player.stop();

  @override
  void dispose() => _player.dispose();
}

/// Motor de voz neural (Azure Speech via Edge Function do Supabase).
///
/// Quando a nuvem falha, cai automaticamente para o motor do dispositivo, para
/// que a leitura nunca fique muda.
class CloudTtsEngine implements TtsEngine {
  CloudTtsEngine({
    Uri? endpoint,
    this.apiKey = SupabaseConfig.publishableKey,
    http.Client? client,
    CloudAudioPlayer? player,
    TtsEngine? fallback,
    this.isWeb = kIsWeb,
    this.timeout = const Duration(seconds: 15),
  }) : _endpoint =
           endpoint ??
           Uri.parse('${SupabaseConfig.url}/functions/v1/tts-azure'),
       _client = client ?? http.Client(),
       _player = player ?? AudioPlayersCloudPlayer(),
       _fallback = fallback ?? FlutterTtsEngine() {
    _player.onComplete.listen((_) => _handleComplete());
  }

  /// Vozes neurais pt-BR disponíveis no servidor. Os nomes precisam ser os
  /// mesmos da lista `ALLOWED_VOICES` da Edge Function.
  static const neuralVoices = <TtsVoiceOption>[
    TtsVoiceOption(
      name: 'pt-BR-FranciscaNeural',
      locale: 'pt-BR',
      isNatural: true,
    ),
    TtsVoiceOption(
      name: 'pt-BR-AntonioNeural',
      locale: 'pt-BR',
      isNatural: true,
    ),
    TtsVoiceOption(name: 'pt-BR-YaraNeural', locale: 'pt-BR', isNatural: true),
    TtsVoiceOption(
      name: 'pt-BR-DonatoNeural',
      locale: 'pt-BR',
      isNatural: true,
    ),
  ];

  /// Limite do servidor. Trechos maiores vão para a voz do dispositivo.
  static const maxCloudChars = 2800;

  final Uri _endpoint;
  final String apiKey;
  final http.Client _client;
  final CloudAudioPlayer _player;
  final TtsEngine _fallback;
  final bool isWeb;
  final Duration timeout;

  String _voice = neuralVoices.first.name;
  double _pluginRate = 0.5;
  int _token = 0;
  bool _playing = false;
  VoidCallback? _onComplete;

  /// Converte a taxa do plugin (escala depende da plataforma) para a taxa
  /// exibida (1.0 = normal), espelhando [DeviceTtsAudioService].
  double get _displayRate => isWeb ? _pluginRate : _pluginRate * 2;

  int get _ratePercent => ((_displayRate - 1) * 100).round().clamp(-50, 100);

  void _handleComplete() {
    if (!_playing) return;
    _playing = false;
    _onComplete?.call();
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
      throw http.ClientException(
        'Voz neural indisponível (HTTP ${response.statusCode}).',
      );
    }
    return response.bodyBytes;
  }

  Future<void> _speakWithDevice(String text) async {
    _playing = true;
    await _fallback.speak(text);
  }

  @override
  Future<bool> isLanguageAvailable(String languageTag) async =>
      languageTag.toLowerCase().startsWith('pt');

  @override
  Future<List<TtsVoiceOption>> getVoices() async => neuralVoices;

  @override
  Future<void> setLanguage(String languageTag) =>
      _fallback.setLanguage(languageTag);

  @override
  Future<void> setVoice(TtsVoiceOption voice) async {
    // Só vozes do servidor valem para a nuvem. A voz do dispositivo fica
    // com o padrão do aparelho.
    if (neuralVoices.any((known) => known.name == voice.name)) {
      _voice = voice.name;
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
    if (text.length > maxCloudChars) {
      await _speakWithDevice(text);
      return;
    }
    try {
      final mp3 = await _fetchSpeech(text);
      if (token != _token) return;
      _playing = true;
      await _player.play(mp3);
    } catch (_) {
      if (token != _token) return;
      // Sem rede ou sem chave no servidor: a leitura continua com a voz local.
      await _speakWithDevice(text);
    }
  }

  @override
  Future<void> stop() async {
    _token++;
    _playing = false;
    await _player.stop();
    await _fallback.stop();
  }

  @override
  void setCompletionHandler(VoidCallback onComplete) {
    _onComplete = onComplete;
    _fallback.setCompletionHandler(_handleComplete);
  }

  @override
  void setCancelHandler(VoidCallback onCancel) {
    _fallback.setCancelHandler(onCancel);
  }

  @override
  void setErrorHandler(void Function(String message) onError) {
    _fallback.setErrorHandler(onError);
  }

  void dispose() {
    _client.close();
    _player.dispose();
  }
}
