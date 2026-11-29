import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'audio_service.dart';
import 'spoken_text.dart';

/// Abstração mínima do motor nativo de síntese de voz para permitir testes
/// determinísticos sem depender do canal nativo no ambiente de teste.
abstract interface class TtsEngine {
  Future<bool> isLanguageAvailable(String languageTag);
  Future<List<TtsVoiceOption>> getVoices();
  Future<void> setLanguage(String languageTag);
  Future<void> setVoice(TtsVoiceOption voice);
  Future<void> setSpeechRate(double pluginRate);
  Future<void> setPitch(double pitch);
  Future<void> setVolume(double volume);
  Future<void> configurePlatformAudio();
  Future<void> speak(String text);
  Future<void> stop();
  void setCompletionHandler(VoidCallback onComplete);
  void setCancelHandler(VoidCallback onCancel);
  void setErrorHandler(void Function(String message) onError);
}

/// Adaptador real sobre o plugin `flutter_tts` (Web Speech API, Android
/// `TextToSpeech` e iOS/macOS `AVSpeechSynthesizer`).
class FlutterTtsEngine implements TtsEngine {
  FlutterTtsEngine([FlutterTts? tts]) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;

  @override
  Future<bool> isLanguageAvailable(String languageTag) async {
    final result = await _tts.isLanguageAvailable(languageTag);
    if (result is bool) return result;
    if (result is num) return result >= 0;
    return false;
  }

  @override
  Future<List<TtsVoiceOption>> getVoices() async {
    try {
      var raw = await _tts.getVoices;
      // Na Web (Chrome/Edge), speechSynthesis.getVoices() pode retornar vazio
      // na primeira chamada antes de carregar a lista de vozes.
      if (kIsWeb && (raw is! List || raw.isEmpty)) {
        await Future<void>.delayed(const Duration(milliseconds: 180));
        raw = await _tts.getVoices;
      }
      if (raw is! List) return const [];
      final voices = <TtsVoiceOption>[];
      for (final item in raw) {
        if (item is! Map) continue;
        final name = item['name']?.toString().trim() ?? '';
        final locale = item['locale']?.toString().trim() ?? '';
        if (name.isEmpty || locale.isEmpty) continue;
        voices.add(
          TtsVoiceOption(
            name: name,
            locale: locale,
            isNatural: DeviceTtsAudioService.isNaturalVoiceName(name),
          ),
        );
      }
      return voices;
    } on MissingPluginException {
      rethrow;
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> setLanguage(String languageTag) async {
    await _tts.setLanguage(languageTag);
  }

  @override
  Future<void> setVoice(TtsVoiceOption voice) async {
    await _tts.setVoice({'name': voice.name, 'locale': voice.locale});
  }

  @override
  Future<void> setSpeechRate(double pluginRate) async {
    await _tts.setSpeechRate(pluginRate);
  }

  @override
  Future<void> setPitch(double pitch) async {
    await _tts.setPitch(pitch);
  }

  @override
  Future<void> setVolume(double volume) async {
    await _tts.setVolume(volume);
  }

  @override
  Future<void> configurePlatformAudio() async {
    await _tts.awaitSpeakCompletion(false);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      await _tts.setSharedInstance(true);
      await _tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [
        IosTextToSpeechAudioCategoryOptions.allowBluetooth,
        IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
        IosTextToSpeechAudioCategoryOptions.defaultToSpeaker,
      ], IosTextToSpeechAudioMode.spokenAudio);
    }
  }

  @override
  Future<void> speak(String text) async {
    await _tts.speak(text);
  }

  @override
  Future<void> stop() async {
    await _tts.stop();
  }

  @override
  void setCompletionHandler(VoidCallback onComplete) {
    _tts.setCompletionHandler(onComplete);
  }

  @override
  void setCancelHandler(VoidCallback onCancel) {
    _tts.setCancelHandler(onCancel);
  }

  @override
  void setErrorHandler(void Function(String message) onError) {
    _tts.setErrorHandler((dynamic message) {
      onError(message?.toString() ?? 'Erro desconhecido no motor de voz.');
    });
  }
}

/// Serviço de áudio real usando o TTS nativo do dispositivo ou navegador.
///
/// Prioriza automaticamente vozes neurais/naturais em português do Brasil
/// (evitando vozes robóticas/novidade do sistema) e normaliza a taxa de fala
/// conforme a plataforma (Web vs. Android/iOS).
class DeviceTtsAudioService implements AudioService {
  DeviceTtsAudioService({
    TtsEngine? engine,
    double initialSpeechRate = AudioPlaybackState.defaultSpeechRate,
    this.isWeb = kIsWeb,
  }) : _engine = engine ?? FlutterTtsEngine(),
       _state = ValueNotifier<AudioPlaybackState>(
         AudioPlaybackState.initial(speechRate: initialSpeechRate),
       ) {
    _bindHandlers();
  }

  /// Vozes antigas/novidade (ex.: Eloquence no macOS/iOS) com som robótico.
  static const Set<String> _roboticKeywords = {
    'eddy',
    'flo',
    'grandma',
    'grandpa',
    'reed',
    'rocko',
    'sandy',
    'shelley',
    'compact',
    'espeak',
    'eloquence',
    'superstar',
    'bells',
    'boing',
    'bubbles',
    'cellos',
    'zarvox',
    'whisper',
    'trinoids',
    'bad news',
    'good news',
    'bahh',
    'albert',
    'jester',
    'organ',
    'wobble',
    'kathy',
    'fred',
    'ralph',
    'junior',
  };

  /// Vozes humanas conhecidas em português (Brasil e Portugal).
  static const Set<String> _knownHumanVoices = {
    'francisca',
    'antonio',
    'thalita',
    'luciana',
    'felipe',
    'fernanda',
    'camila',
    'vitoria',
    'vitória',
    'ricardo',
    'daniel',
    'maria',
    'joana',
    'catarina',
    'raquel',
    'duarte',
    'yara',
    'leticia',
    'letícia',
    'brenda',
    'donato',
    'elza',
    'fabio',
    'fábio',
    'giovanna',
    'humberto',
    'julio',
    'júlio',
    'leila',
    'manuela',
    'nicolau',
    'valerio',
    'valério',
  };

  final TtsEngine _engine;
  final bool isWeb;
  final ValueNotifier<AudioPlaybackState> _state;

  List<AudioSegment> _segments = const [];
  bool _platformConfigured = false;
  bool _userChoseVoice = false;
  int _generation = 0;

  @override
  ValueListenable<AudioPlaybackState> get stateListenable => _state;

  @override
  AudioPlaybackState get state => _state.value;

  static bool isNaturalVoiceName(String name) {
    final lower = name.toLowerCase();
    if (_roboticKeywords.any(lower.contains)) return false;
    return lower.contains('natural') ||
        lower.contains('neural') ||
        lower.contains('premium') ||
        lower.contains('enhanced') ||
        lower.contains('aprimorada') ||
        lower.contains('wavenet') ||
        lower.contains('studio') ||
        lower.contains('chirp') ||
        lower.contains('siri') ||
        lower.contains('-network') ||
        lower.contains('google português') ||
        lower.contains('google portugues');
  }

  static bool _isRoboticVoiceName(String name) {
    final lower = name.toLowerCase();
    return _roboticKeywords.any(lower.contains);
  }

  static String _normalizeLocale(String locale) =>
      locale.trim().replaceAll('_', '-').toLowerCase();

  /// Pontua vozes candidatas privilegiando vozes neurais/naturais em pt-BR
  /// e rebaixando vozes robóticas antigas.
  static int scoreVoice(TtsVoiceOption voice, String preferredLanguage) {
    final name = voice.name.toLowerCase();
    final locale = _normalizeLocale(voice.locale);
    final preferred = _normalizeLocale(preferredLanguage);
    final baseLang = preferred.split('-').first;

    var score = 0;
    if (locale == preferred) {
      score += 40;
    } else if (locale.startsWith('$baseLang-')) {
      score += 15;
    } else if (locale == baseLang) {
      score += 10;
    }

    if (_isRoboticVoiceName(name)) {
      score -= 220;
    }
    if (name.contains('online (natural)') ||
        name.contains('neural') ||
        name.contains('wavenet') ||
        name.contains('studio') ||
        name.contains('chirp')) {
      score += 140;
    } else if (name.contains('natural')) {
      score += 130;
    } else if (name.contains('premium') ||
        name.contains('enhanced') ||
        name.contains('aprimorada') ||
        name.contains('siri')) {
      score += 115;
    } else if (name.contains('google português') ||
        name.contains('google portugues') ||
        name.contains('-network')) {
      score += 110;
    } else if (name.contains('-local') ||
        name.contains('google') ||
        name.contains('microsoft')) {
      score += 75;
    }

    if (_knownHumanVoices.any(name.contains)) {
      score += 55;
    }
    return score;
  }

  /// Filtra vozes compatíveis com [languageTag] e ordena da mais natural
  /// para a menos natural.
  static List<TtsVoiceOption> rankVoicesForLanguage(
    List<TtsVoiceOption> voices,
    String languageTag,
  ) {
    final baseLang = _normalizeLocale(languageTag).split('-').first;
    final matching = <TtsVoiceOption>[];
    final seen = <String>{};
    for (final voice in voices) {
      final normLocale = _normalizeLocale(voice.locale);
      if (normLocale != baseLang && !normLocale.startsWith('$baseLang-')) {
        continue;
      }
      if (!seen.add(voice.id)) continue;
      matching.add(
        TtsVoiceOption(
          name: voice.name,
          locale: voice.locale,
          isNatural: voice.isNatural || isNaturalVoiceName(voice.name),
        ),
      );
    }

    matching.sort((a, b) {
      final byScore = scoreVoice(
        b,
        languageTag,
      ).compareTo(scoreVoice(a, languageTag));
      if (byScore != 0) return byScore;
      return a.displayLabel.compareTo(b.displayLabel);
    });

    // Oculta vozes novidade/robóticas do seletor quando já existem vozes reais.
    final nonRobotic = matching
        .where((voice) => !_isRoboticVoiceName(voice.name))
        .toList();
    return nonRobotic.isNotEmpty ? nonRobotic : matching;
  }

  void _bindHandlers() {
    _engine.setCompletionHandler(_handleSegmentCompleted);
    _engine.setCancelHandler(() {
      // Cancelamentos iniciados por stop()/pause()/troca de trecho são
      // controlados pelo contador `_generation`.
    });
    _engine.setErrorHandler((message) {
      _state.value = _state.value.copyWith(
        status: AudioPlaybackStatus.error,
        statusHeadline: 'Erro ao reproduzir voz',
        statusDetail:
            'O motor de voz do dispositivo retornou um erro ($message). '
            'Você pode tentar novamente.',
      );
    });
  }

  double _toPluginSpeechRate(double displayRate) {
    if (isWeb) {
      // Na Web Speech API, 1.0 corresponde à velocidade normal 1.0x.
      return displayRate.clamp(0.5, 2.0).toDouble();
    }
    // No flutter_tts (Android e iOS), 0.5 corresponde à velocidade normal 1.0x.
    return (displayRate * 0.5).clamp(0.25, 1.0).toDouble();
  }

  Future<String?> _resolveAvailableLanguage(String preferred) async {
    final candidates = <String>[
      preferred,
      if (preferred.contains('-')) preferred.split('-').first,
    ];
    for (final tag in candidates) {
      final available = await _engine.isLanguageAvailable(tag);
      if (available) return tag;
    }
    return null;
  }

  @override
  Future<void> refreshVoices({String languageTag = 'pt-BR'}) async {
    try {
      final allVoices = await _engine.getVoices();
      final ranked = rankVoicesForLanguage(allVoices, languageTag);
      if (ranked.isEmpty) return;

      final current = _state.value.selectedVoice;
      final selected =
          (_userChoseVoice && current != null && ranked.contains(current))
          ? current
          : ranked.first;

      _state.value = _state.value.copyWith(
        availableVoices: ranked,
        selectedVoice: selected,
      );
    } catch (_) {
      // Ambientes sem suporte a listagem de vozes continuam usando setLanguage.
    }
  }

  @override
  Future<void> selectVoice(TtsVoiceOption voice) async {
    _userChoseVoice = true;
    final wasPlaying = _state.value.status == AudioPlaybackStatus.playing;
    _state.value = _state.value.copyWith(selectedVoice: voice);

    if (!wasPlaying) return;

    final currentGen = ++_generation;
    try {
      await _engine.stop();
      await _engine.setLanguage(voice.locale);
      await _engine.setVoice(voice);
      await _engine.setSpeechRate(_toPluginSpeechRate(_state.value.speechRate));
      await _speakCurrentSegment(currentGen, voice.locale);
    } catch (error) {
      _state.value = _state.value.copyWith(
        status: AudioPlaybackStatus.error,
        statusHeadline: 'Erro ao trocar a voz',
        statusDetail: 'Não foi possível aplicar a voz selecionada: $error',
      );
    }
  }

  @override
  Future<void> play({
    required String contentId,
    required String title,
    required List<AudioSegment> segments,
    int startIndex = 0,
    String languageTag = 'pt-BR',
  }) async {
    final nonEmpty = segments
        .where((segment) => segment.text.trim().isNotEmpty)
        .toList();
    if (nonEmpty.isEmpty) {
      _state.value = _state.value.copyWith(
        status: AudioPlaybackStatus.error,
        contentId: contentId,
        contentTitle: title,
        statusHeadline: 'Nada para ler neste trecho',
        statusDetail: 'Este conteúdo não possui texto disponível para leitura.',
      );
      return;
    }

    final currentGen = ++_generation;
    _segments = nonEmpty;
    final clampedIndex = startIndex.clamp(0, nonEmpty.length - 1);

    _state.value = _state.value.copyWith(
      status: AudioPlaybackStatus.initializing,
      contentId: contentId,
      contentTitle: title,
      currentSegmentIndex: clampedIndex,
      totalSegments: nonEmpty.length,
      languageTag: languageTag,
      statusHeadline: 'Preparando voz natural...',
      statusDetail:
          'Selecionando a melhor voz disponível em $languageTag no dispositivo.',
    );

    try {
      await _engine.stop();
      if (!_platformConfigured) {
        await _engine.configurePlatformAudio();
        _platformConfigured = true;
      }

      await refreshVoices(languageTag: languageTag);
      if (currentGen != _generation) return;

      final selectedVoice = _state.value.selectedVoice;
      final resolvedLanguage =
          selectedVoice?.locale ?? await _resolveAvailableLanguage(languageTag);
      if (currentGen != _generation) return;

      if (resolvedLanguage == null) {
        _state.value = _state.value.copyWith(
          status: AudioPlaybackStatus.voiceUnavailable,
          contentId: contentId,
          contentTitle: title,
          statusHeadline: 'Voz indisponível neste dispositivo',
          statusDetail:
              'Nenhuma voz compatível com "$languageTag" foi encontrada no '
              'motor de leitura do aparelho. Instale ou ative uma voz em '
              'português nas configurações de acessibilidade (Texto para voz).',
        );
        return;
      }

      await _engine.setLanguage(resolvedLanguage);
      // Na Web, setLanguage sobrescreve utterance.voice com a primeira voz
      // alfabética; por isso setVoice precisa vir imediatamente depois.
      if (selectedVoice != null) {
        await _engine.setVoice(selectedVoice);
      }
      await _engine.setVolume(1.0);
      await _engine.setPitch(1.0);
      await _engine.setSpeechRate(_toPluginSpeechRate(_state.value.speechRate));

      if (currentGen != _generation) return;
      await _speakCurrentSegment(currentGen, resolvedLanguage);
    } on MissingPluginException {
      _state.value = _state.value.copyWith(
        status: AudioPlaybackStatus.voiceUnavailable,
        contentId: contentId,
        contentTitle: title,
        statusHeadline: 'Voz indisponível neste ambiente',
        statusDetail:
            'O plugin de leitura em voz alta não está disponível nesta '
            'plataforma ou ambiente de execução.',
      );
    } catch (error) {
      _state.value = _state.value.copyWith(
        status: AudioPlaybackStatus.error,
        contentId: contentId,
        contentTitle: title,
        statusHeadline: 'Não foi possível iniciar o áudio',
        statusDetail: 'Falha ao acionar o TTS local: $error',
      );
    }
  }

  Future<void> _speakCurrentSegment(int generation, String languageTag) async {
    if (generation != _generation) return;
    final index = _state.value.currentSegmentIndex;
    if (index < 0 || index >= _segments.length) return;

    final segment = _segments[index];
    final voiceLabel = _state.value.selectedVoice?.displayLabel;
    final voicePrefix = voiceLabel != null ? 'Voz: $voiceLabel • ' : '';

    _state.value = _state.value.copyWith(
      status: AudioPlaybackStatus.playing,
      languageTag: languageTag,
      statusHeadline:
          'Lendo trecho ${index + 1} de ${_segments.length} (${segment.label})',
      statusDetail:
          '${voicePrefix}Velocidade ${_formatRate(_state.value.speechRate)} • '
          'Idioma $languageTag. Pausar interrompe o trecho atual; retomar '
          'recomeça do início deste trecho.',
    );

    final prepared = spokenText(segment.text);
    await _engine.speak(prepared.isEmpty ? segment.text : prepared);
  }

  void _handleSegmentCompleted() {
    if (_state.value.status != AudioPlaybackStatus.playing) return;
    final nextIndex = _state.value.currentSegmentIndex + 1;
    if (nextIndex < _segments.length) {
      final activeGeneration = _generation;
      _state.value = _state.value.copyWith(currentSegmentIndex: nextIndex);
      _speakCurrentSegment(activeGeneration, _state.value.languageTag);
    } else {
      _state.value = _state.value.copyWith(
        status: AudioPlaybackStatus.idle,
        currentSegmentIndex: 0,
        statusHeadline: 'Leitura concluída',
        statusDetail:
            'Todos os trechos foram lidos. Toque em Ouvir para escutar '
            'novamente.',
      );
    }
  }

  @override
  Future<void> pause() async {
    if (_state.value.status != AudioPlaybackStatus.playing) return;
    _generation++;
    try {
      await _engine.stop();
    } catch (_) {
      // Mesmo se stop falhar, refletimos o estado pausado com segurança.
    }
    final index = _state.value.currentSegmentIndex;
    final total = _segments.length;
    final label = (index >= 0 && index < total) ? _segments[index].label : '';
    _state.value = _state.value.copyWith(
      status: AudioPlaybackStatus.paused,
      statusHeadline:
          'Pausado no trecho ${index + 1} de $total${label.isEmpty ? '' : ' ($label)'}',
      statusDetail:
          'No Android, a pausa interrompe o trecho atual. Toque em Retomar '
          'para continuar do início deste trecho.',
    );
  }

  @override
  Future<void> resume() async {
    if (_state.value.status != AudioPlaybackStatus.paused) return;
    if (_segments.isEmpty) return;
    final contentId = _state.value.contentId;
    final title = _state.value.contentTitle;
    if (contentId == null || title == null) return;

    final currentGen = ++_generation;
    try {
      final selectedVoice = _state.value.selectedVoice;
      if (selectedVoice != null) {
        await _engine.setLanguage(selectedVoice.locale);
        await _engine.setVoice(selectedVoice);
      }
      await _engine.setSpeechRate(_toPluginSpeechRate(_state.value.speechRate));
      await _speakCurrentSegment(currentGen, _state.value.languageTag);
    } catch (error) {
      _state.value = _state.value.copyWith(
        status: AudioPlaybackStatus.error,
        statusHeadline: 'Não foi possível retomar a leitura',
        statusDetail: 'Erro ao retomar o TTS local: $error',
      );
    }
  }

  @override
  Future<void> stop() async {
    _generation++;
    try {
      await _engine.stop();
    } catch (_) {
      // Ignora falhas ao parar quando o motor não estava falando.
    }
    _segments = const [];
    _state.value = AudioPlaybackState.initial(
      speechRate: _state.value.speechRate,
      languageTag: _state.value.languageTag,
      availableVoices: _state.value.availableVoices,
      selectedVoice: _state.value.selectedVoice,
    );
  }

  @override
  Future<void> nextSegment() async {
    if (!_state.value.canGoNext || _segments.isEmpty) return;
    final nextIndex = _state.value.currentSegmentIndex + 1;
    await _jumpToSegment(nextIndex);
  }

  @override
  Future<void> previousSegment() async {
    if (!_state.value.canGoPrevious || _segments.isEmpty) return;
    final previousIndex = _state.value.currentSegmentIndex - 1;
    await _jumpToSegment(previousIndex);
  }

  Future<void> _jumpToSegment(int targetIndex) async {
    final wasPlaying = _state.value.status == AudioPlaybackStatus.playing;
    final currentGen = ++_generation;
    try {
      await _engine.stop();
    } catch (_) {
      // Prossegue para o segmento solicitado.
    }
    _state.value = _state.value.copyWith(currentSegmentIndex: targetIndex);
    if (wasPlaying) {
      await _speakCurrentSegment(currentGen, _state.value.languageTag);
    } else if (_state.value.status == AudioPlaybackStatus.paused) {
      final label = _segments[targetIndex].label;
      _state.value = _state.value.copyWith(
        statusHeadline:
            'Pausado no trecho ${targetIndex + 1} de ${_segments.length} ($label)',
      );
    }
  }

  @override
  Future<void> setSpeechRate(double rate) async {
    final clamped = rate.clamp(0.75, 2.0).toDouble();
    final wasPlaying = _state.value.status == AudioPlaybackStatus.playing;
    _state.value = _state.value.copyWith(speechRate: clamped);

    if (!wasPlaying) return;

    final currentGen = ++_generation;
    try {
      await _engine.stop();
      await _engine.setSpeechRate(_toPluginSpeechRate(clamped));
      await _speakCurrentSegment(currentGen, _state.value.languageTag);
    } catch (error) {
      _state.value = _state.value.copyWith(
        status: AudioPlaybackStatus.error,
        statusHeadline: 'Erro ao atualizar velocidade',
        statusDetail: 'Não foi possível aplicar a nova velocidade: $error',
      );
    }
  }

  static String _formatRate(double rate) {
    final formatted = rate.toStringAsFixed(
      rate == rate.roundToDouble() ? 1 : 2,
    );
    return '${formatted.replaceAll('.', ',')}x';
  }

  @override
  void dispose() {
    _generation++;
    _engine.stop();
    _state.dispose();
  }
}
