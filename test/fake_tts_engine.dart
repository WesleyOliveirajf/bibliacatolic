import 'package:estudo_biblico/data/audio/audio_service.dart';
import 'package:estudo_biblico/data/audio/device_tts_audio_service.dart';
import 'package:flutter/foundation.dart';

/// Motor TTS simulado exclusivo para testes determinísticos de [DeviceTtsAudioService].
class FakeTtsEngine implements TtsEngine {
  FakeTtsEngine({
    this.availableLanguages = const {'pt-BR', 'pt'},
    this.voices = const [],
  });

  final Set<String> availableLanguages;
  final List<TtsVoiceOption> voices;
  final List<String> spokenTexts = [];
  String? lastLanguage;
  TtsVoiceOption? lastVoice;
  double? lastPluginRate;
  int stopCalls = 0;
  bool disposed = false;

  VoidCallback? _onComplete;
  VoidCallback? _onCancel;
  void Function(String message)? _onError;
  VoidCallback? _onVoicesChanged;

  @override
  bool get isUsingCloudVoice => false;

  @override
  Future<bool> isLanguageAvailable(String languageTag) async {
    return availableLanguages.contains(languageTag);
  }

  @override
  Future<List<TtsVoiceOption>> getVoices() async => voices;

  @override
  Future<void> setLanguage(String languageTag) async {
    lastLanguage = languageTag;
  }

  @override
  Future<void> setVoice(TtsVoiceOption voice) async {
    lastVoice = voice;
  }

  @override
  Future<void> setSpeechRate(double pluginRate) async {
    lastPluginRate = pluginRate;
  }

  @override
  Future<void> setPitch(double pitch) async {}

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> configurePlatformAudio() async {}

  @override
  Future<void> speak(String text) async {
    spokenTexts.add(text);
  }

  @override
  Future<bool> pause() async => false;

  @override
  Future<bool> resume() async => false;

  @override
  Future<void> stop() async {
    stopCalls++;
    _onCancel?.call();
  }

  @override
  void prefetch(String text) {}

  @override
  void setCompletionHandler(VoidCallback onComplete) {
    _onComplete = onComplete;
  }

  @override
  void setCancelHandler(VoidCallback onCancel) {
    _onCancel = onCancel;
  }

  @override
  void setErrorHandler(void Function(String message) onError) {
    _onError = onError;
  }

  @override
  void setVoicesChangedHandler(VoidCallback? onVoicesChanged) {
    _onVoicesChanged = onVoicesChanged;
  }

  @override
  void dispose() {
    disposed = true;
  }

  void completeCurrentUtterance() {
    _onComplete?.call();
  }

  void emitError(String message) {
    _onError?.call(message);
  }

  void emitVoicesChanged() {
    _onVoicesChanged?.call();
  }
}
