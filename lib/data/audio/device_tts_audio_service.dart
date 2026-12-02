import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'audio_service.dart';
import 'spoken_text.dart';

/// Abstração mínima do motor de síntese de voz para permitir testes
/// determinísticos sem depender do canal nativo no ambiente de teste.
abstract interface class TtsEngine {
  bool get isUsingCloudVoice;
  Future<bool> isLanguageAvailable(String languageTag);
  Future<List<TtsVoiceOption>> getVoices();
  Future<void> setLanguage(String languageTag);
  Future<void> setVoice(TtsVoiceOption voice);
  Future<void> setSpeechRate(double pluginRate);
  Future<void> setPitch(double pitch);
  Future<void> setVolume(double volume);
  Future<void> configurePlatformAudio();
  Future<void> speak(String text);
  Future<bool> pause();
  Future<bool> resume();
  Future<void> stop();
  void prefetch(String text);
  void setCompletionHandler(VoidCallback onComplete);
  void setCancelHandler(VoidCallback onCancel);
  void setErrorHandler(void Function(String message) onError);
  void setVoicesChangedHandler(VoidCallback? onVoicesChanged);
  void dispose();
}

/// Adaptador real sobre o plugin `flutter_tts` (Web Speech API, Android
/// `TextToSpeech` e iOS/macOS `AVSpeechSynthesizer`).
class FlutterTtsEngine implements TtsEngine {
  FlutterTtsEngine([FlutterTts? tts]) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;

  @override
  bool get isUsingCloudVoice => false;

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
      // Na Web (Chrome/Edge), speechSynthesis.getVoices() carrega de forma
      // assíncrona após o primeiro acesso; fazemos backoff curto até povoar.
      if (kIsWeb) {
        const delays = [100, 200, 300, 400];
        for (var i = 0; i < delays.length && (raw is! List || raw.isEmpty); i++) {
          await Future<void>.delayed(Duration(milliseconds: delays[i]));
          raw = await _tts.getVoices;
        }
        // Em alguns navegadores, as vozes locais aparecem primeiro e as vozes
        // Online (Natural) chegam alguns milissegundos depois.
        if (raw is List && raw.isNotEmpty) {
          final hasNatural = raw.any(
            (item) =>
                item is Map &&
                DeviceTtsAudioService.isNaturalVoiceName(
                  item['name']?.toString() ?? '',
                ),
          );
          if (!hasNatural) {
            await Future<void>.delayed(const Duration(milliseconds: 220));
            final refreshed = await _tts.getVoices;
            if (refreshed is List && refreshed.isNotEmpty) {
              raw = refreshed;
            }
          }
        }
      }
      if (raw is! List) return const [];

      final isAndroid =
          !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
      final voices = <TtsVoiceOption>[];
      for (final item in raw) {
        if (item is! Map) continue;
        final name = item['name']?.toString().trim() ?? '';
        final locale = item['locale']?.toString().trim() ?? '';
        if (name.isEmpty || locale.isEmpty) continue;

        final features = item['features']?.toString().toLowerCase() ?? '';
        if (isAndroid && features.contains('notinstalled')) {
          continue;
        }

        final identifier = item['identifier']?.toString().trim();
        final quality = item['quality']?.toString().trim();
        final rawNetwork = item['network_required'];
        final networkRequired =
            rawNetwork == true ||
            rawNetwork == 1 ||
            rawNetwork?.toString() == '1' ||
            rawNetwork?.toString().toLowerCase() == 'true';

        voices.add(
          TtsVoiceOption(
            name: name,
            locale: locale,
            identifier: (identifier == null || identifier.isEmpty)
                ? null
                : identifier,
            quality: (quality == null || quality.isEmpty) ? null : quality,
            networkRequired: networkRequired,
            isNatural: DeviceTtsAudioService.isNaturalVoice(
              name: name,
              quality: quality,
              identifier: identifier,
              networkRequired: networkRequired,
            ),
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
    final payload = <String, String>{
      'name': voice.name,
      'locale': voice.locale,
    };
    if (voice.identifier != null && voice.identifier!.isNotEmpty) {
      payload['identifier'] = voice.identifier!;
    }
    await _tts.setVoice(payload);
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
      await _tts.autoStopSharedSession(false);
      await _tts.setIosAudioCategory(
        IosTextToSpeechAudioCategory.playback,
        [IosTextToSpeechAudioCategoryOptions.mixWithOthers],
        IosTextToSpeechAudioMode.spokenAudio,
      );
    }
  }

  @override
  Future<void> speak(String text) async {
    await _tts.speak(text);
  }

  @override
  Future<bool> pause() async => false;

  @override
  Future<bool> resume() async => false;

  @override
  Future<void> stop() async {
    await _tts.stop();
    if (kIsWeb) {
      // Aguarda um ciclo curto para o speechSynthesis.cancel() concluir na Web
      // antes de disparar nova fala na sequência.
      await Future<void>.delayed(const Duration(milliseconds: 60));
    }
  }

  @override
  void prefetch(String text) {}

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

  @override
  void setVoicesChangedHandler(VoidCallback? onVoicesChanged) {}

  @override
  void dispose() {}
}

/// Serviço de áudio real usando o motor TTS (nuvem com fallback para o
/// dispositivo ou navegador).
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
    'macerio',
    'macério',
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
  List<String> _currentChunks = const [];
  int _currentChunkIndex = 0;
  bool _platformConfigured = false;
  bool _userChoseVoice = false;
  bool _pausedInPlace = false;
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
        lower.contains('dragonhd') ||
        lower.contains('multilingual') ||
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

  static bool isNaturalVoice({
    required String name,
    String? quality,
    String? identifier,
    bool networkRequired = false,
  }) {
    if (_isRoboticVoiceName(name) ||
        (identifier != null && _isRoboticVoiceName(identifier))) {
      return false;
    }
    final q = (quality ?? '').toLowerCase();
    if (q == 'premium' ||
        q == 'enhanced' ||
        q == 'very high' ||
        q == 'high') {
      return true;
    }
    final id = (identifier ?? '').toLowerCase();
    if (id.contains('premium') ||
        id.contains('enhanced') ||
        id.contains('siri') ||
        id.contains('neural') ||
        id.contains('natural')) {
      return true;
    }
    if (networkRequired) return true;
    return isNaturalVoiceName(name);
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
    final idLower = (voice.identifier ?? '').toLowerCase();
    final qualityLower = (voice.quality ?? '').toLowerCase();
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

    if (voice.isCloud) {
      score += 160;
    }

    if (_isRoboticVoiceName(name) || _isRoboticVoiceName(idLower)) {
      score -= 220;
    }

    if (name.contains('dragonhd')) {
      score += 175;
    } else if (name.contains('multilingual')) {
      score += 160;
    } else if (name.contains('online (natural)') ||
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

    if (qualityLower == 'premium') {
      score += 150;
    } else if (qualityLower == 'very high') {
      score += 135;
    } else if (qualityLower == 'enhanced') {
      score += 130;
    } else if (qualityLower == 'high') {
      score += 110;
    } else if (qualityLower == 'normal') {
      score += 30;
    } else if (qualityLower == 'low' || qualityLower == 'very low') {
      score -= 60;
    }

    if (idLower.contains('siri')) {
      score += 135;
    }
    if (idLower.contains('premium')) {
      score += 145;
    } else if (idLower.contains('enhanced')) {
      score += 125;
    } else if (idLower.contains('compact')) {
      score -= 120;
    }

    if (voice.networkRequired) {
      score += 25;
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
    final candidates = <TtsVoiceOption>[];
    for (final voice in voices) {
      final normLocale = _normalizeLocale(voice.locale);
      if (normLocale != baseLang && !normLocale.startsWith('$baseLang-')) {
        continue;
      }
      candidates.add(
        TtsVoiceOption(
          name: voice.name,
          locale: voice.locale,
          identifier: voice.identifier,
          quality: voice.quality,
          networkRequired: voice.networkRequired,
          isCloud: voice.isCloud,
          isNatural:
              voice.isNatural ||
              isNaturalVoice(
                name: voice.name,
                quality: voice.quality,
                identifier: voice.identifier,
                networkRequired: voice.networkRequired,
              ),
        ),
      );
    }

    // Ordena antes de deduplicar para que variantes Premium/Enhanced com o
    // mesmo nome e locale (comum no iOS) vençam variantes Compact.
    candidates.sort((a, b) {
      final byScore = scoreVoice(
        b,
        languageTag,
      ).compareTo(scoreVoice(a, languageTag));
      if (byScore != 0) return byScore;
      return a.displayLabel.compareTo(b.displayLabel);
    });

    final matching = <TtsVoiceOption>[];
    final seen = <String>{};
    for (final voice in candidates) {
      if (seen.add(voice.id)) {
        matching.add(voice);
      }
    }

    // Oculta vozes novidade/robóticas do seletor quando já existem vozes reais.
    final nonRobotic = matching
        .where(
          (voice) =>
              !_isRoboticVoiceName(voice.name) &&
              !_isRoboticVoiceName(voice.identifier ?? ''),
        )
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
      final lower = message.toLowerCase();
      if (lower.contains('interrupted') ||
          lower.contains('canceled') ||
          lower.contains('cancelled')) {
        return;
      }
      final status = _state.value.status;
      if (status != AudioPlaybackStatus.playing &&
          status != AudioPlaybackStatus.initializing) {
        return;
      }
      _state.value = _state.value.copyWith(
        status: AudioPlaybackStatus.error,
        statusHeadline: 'Erro ao reproduzir voz',
        statusDetail:
            'O motor de voz retornou um erro ($message). '
            'Você pode tentar novamente.',
      );
    });
    _engine.setVoicesChangedHandler(() {
      _userChoseVoice = false;
      refreshVoices(languageTag: _state.value.languageTag);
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
      if (ranked.isEmpty) {
        _state.value = _state.value.copyWith(
          usingCloudVoice: _engine.isUsingCloudVoice,
        );
        return;
      }

      final current = _state.value.selectedVoice;
      final matchedCurrent = current == null
          ? null
          : ranked.cast<TtsVoiceOption?>().firstWhere(
              (v) => v == current,
              orElse: () => null,
            );
      final selected = (_userChoseVoice && matchedCurrent != null)
          ? matchedCurrent
          : ranked.first;

      _state.value = _state.value.copyWith(
        availableVoices: ranked,
        selectedVoice: selected,
        usingCloudVoice: _engine.isUsingCloudVoice,
      );
    } catch (_) {
      // Ambientes sem suporte a listagem de vozes continuam usando setLanguage.
    }
  }

  @override
  Future<void> selectVoice(TtsVoiceOption voice) async {
    _userChoseVoice = true;
    final wasPlaying = _state.value.status == AudioPlaybackStatus.playing;
    final wasPausedInPlace =
        _state.value.status == AudioPlaybackStatus.paused && _pausedInPlace;
    _state.value = _state.value.copyWith(selectedVoice: voice);

    if (wasPausedInPlace) {
      _pausedInPlace = false;
      try {
        await _engine.stop();
      } catch (_) {}
    }

    if (!wasPlaying) {
      try {
        await _engine.setVoice(voice);
      } catch (_) {}
      return;
    }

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
    _pausedInPlace = false;
    _segments = nonEmpty;
    _currentChunks = const [];
    _currentChunkIndex = 0;
    final clampedIndex = startIndex.clamp(0, nonEmpty.length - 1);

    _state.value = _state.value.copyWith(
      status: AudioPlaybackStatus.initializing,
      contentId: contentId,
      contentTitle: title,
      currentSegmentIndex: clampedIndex,
      totalSegments: nonEmpty.length,
      languageTag: languageTag,
      usingCloudVoice: _engine.isUsingCloudVoice,
      statusHeadline: 'Preparando voz natural...',
      statusDetail:
          'Selecionando a melhor voz disponível em $languageTag.',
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

  List<String> _prepareChunksForSegment(AudioSegment segment) {
    final prepared = spokenText(segment.text);
    final source = prepared.isEmpty ? segment.text : prepared;
    final maxChars = (isWeb && !_engine.isUsingCloudVoice) ? 340 : 1800;
    final chunks = splitForNaturalSpeech(source, maxChunkChars: maxChars);
    return chunks.isEmpty ? [source] : chunks;
  }

  void _prefetchUpcoming(int segmentIndex, int chunkIndex) {
    if (!_engine.isUsingCloudVoice) return;
    if (chunkIndex + 1 < _currentChunks.length) {
      _engine.prefetch(_currentChunks[chunkIndex + 1]);
    } else if (segmentIndex + 1 < _segments.length) {
      final nextChunks = _prepareChunksForSegment(_segments[segmentIndex + 1]);
      if (nextChunks.isNotEmpty) {
        _engine.prefetch(nextChunks.first);
      }
    }
  }

  String _playingDetail(String languageTag) {
    final voiceLabel = _state.value.selectedVoice?.displayLabel;
    final voicePrefix = voiceLabel != null ? 'Voz: $voiceLabel • ' : '';
    final rateText = _formatRate(_state.value.speechRate);
    if (_engine.isUsingCloudVoice) {
      return '${voicePrefix}Velocidade $rateText • Idioma $languageTag.';
    }
    return '${voicePrefix}Velocidade $rateText • '
        'Idioma $languageTag. Pausar interrompe o trecho atual; retomar '
        'recomeça do início deste trecho.';
  }

  Future<void> _speakCurrentSegment(
    int generation,
    String languageTag, {
    int chunkIndex = 0,
  }) async {
    if (generation != _generation) return;
    final index = _state.value.currentSegmentIndex;
    if (index < 0 || index >= _segments.length) return;

    final segment = _segments[index];
    _currentChunks = _prepareChunksForSegment(segment);
    _currentChunkIndex = chunkIndex.clamp(0, _currentChunks.length - 1);
    _pausedInPlace = false;

    _state.value = _state.value.copyWith(
      status: AudioPlaybackStatus.playing,
      languageTag: languageTag,
      usingCloudVoice: _engine.isUsingCloudVoice,
      supportsMidSentencePause: _engine.isUsingCloudVoice,
      statusHeadline:
          'Lendo trecho ${index + 1} de ${_segments.length} (${segment.label})',
      statusDetail: _playingDetail(languageTag),
    );

    _prefetchUpcoming(index, _currentChunkIndex);
    await _engine.speak(_currentChunks[_currentChunkIndex]);

    // Se a nuvem falhou dentro de speak() e acionou fallback local, garante
    // que o estado reflita o motor ativo atual.
    if (generation == _generation &&
        _state.value.status == AudioPlaybackStatus.playing &&
        _state.value.usingCloudVoice != _engine.isUsingCloudVoice) {
      _state.value = _state.value.copyWith(
        usingCloudVoice: _engine.isUsingCloudVoice,
        supportsMidSentencePause: _engine.isUsingCloudVoice,
        statusDetail: _playingDetail(languageTag),
      );
    }
  }

  Future<void> _speakNextChunk(int generation) async {
    if (generation != _generation) return;
    final index = _state.value.currentSegmentIndex;
    if (_currentChunkIndex < 0 || _currentChunkIndex >= _currentChunks.length) {
      return;
    }
    _prefetchUpcoming(index, _currentChunkIndex);
    await _engine.speak(_currentChunks[_currentChunkIndex]);
  }

  void _handleSegmentCompleted() {
    if (_state.value.status != AudioPlaybackStatus.playing) return;
    if (_currentChunkIndex + 1 < _currentChunks.length) {
      final activeGeneration = _generation;
      _currentChunkIndex++;
      _speakNextChunk(activeGeneration);
      return;
    }
    final nextIndex = _state.value.currentSegmentIndex + 1;
    if (nextIndex < _segments.length) {
      final activeGeneration = _generation;
      _state.value = _state.value.copyWith(currentSegmentIndex: nextIndex);
      _speakCurrentSegment(activeGeneration, _state.value.languageTag);
    } else {
      _currentChunks = const [];
      _currentChunkIndex = 0;
      _pausedInPlace = false;
      _state.value = _state.value.copyWith(
        status: AudioPlaybackStatus.idle,
        currentSegmentIndex: 0,
        supportsMidSentencePause: false,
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

    var pausedInPlace = false;
    try {
      pausedInPlace = await _engine.pause();
    } catch (_) {
      pausedInPlace = false;
    }

    final index = _state.value.currentSegmentIndex;
    final total = _segments.length;
    final label = (index >= 0 && index < total) ? _segments[index].label : '';
    final headline =
        'Pausado no trecho ${index + 1} de $total${label.isEmpty ? '' : ' ($label)'}';

    if (pausedInPlace) {
      _pausedInPlace = true;
      _state.value = _state.value.copyWith(
        status: AudioPlaybackStatus.paused,
        supportsMidSentencePause: true,
        usingCloudVoice: _engine.isUsingCloudVoice,
        statusHeadline: headline,
        statusDetail: 'Toque em Retomar para continuar exatamente de onde parou.',
      );
      return;
    }

    _pausedInPlace = false;
    _generation++;
    try {
      await _engine.stop();
    } catch (_) {
      // Mesmo se stop falhar, refletimos o estado pausado com segurança.
    }
    _state.value = _state.value.copyWith(
      status: AudioPlaybackStatus.paused,
      supportsMidSentencePause: false,
      usingCloudVoice: _engine.isUsingCloudVoice,
      statusHeadline: headline,
      statusDetail:
          'Neste motor de voz, a pausa interrompe o trecho atual. Toque em '
          'Retomar para continuar do início deste trecho.',
    );
  }

  @override
  Future<void> resume() async {
    if (_state.value.status != AudioPlaybackStatus.paused) return;
    if (_segments.isEmpty) return;
    final contentId = _state.value.contentId;
    final title = _state.value.contentTitle;
    if (contentId == null || title == null) return;

    if (_pausedInPlace) {
      try {
        final resumed = await _engine.resume();
        if (resumed) {
          _pausedInPlace = false;
          final index = _state.value.currentSegmentIndex;
          final segment = _segments[index];
          _state.value = _state.value.copyWith(
            status: AudioPlaybackStatus.playing,
            usingCloudVoice: _engine.isUsingCloudVoice,
            supportsMidSentencePause: _engine.isUsingCloudVoice,
            statusHeadline:
                'Lendo trecho ${index + 1} de ${_segments.length} (${segment.label})',
            statusDetail: _playingDetail(_state.value.languageTag),
          );
          return;
        }
      } catch (_) {
        // Caso a retomada no ponto exato falhe, reinicia o trecho abaixo.
      }
      _pausedInPlace = false;
    }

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
        statusDetail: 'Erro ao retomar o TTS: $error',
      );
    }
  }

  @override
  Future<void> stop() async {
    _generation++;
    _pausedInPlace = false;
    try {
      await _engine.stop();
    } catch (_) {
      // Ignora falhas ao parar quando o motor não estava falando.
    }
    _segments = const [];
    _currentChunks = const [];
    _currentChunkIndex = 0;
    _state.value = AudioPlaybackState.initial(
      speechRate: _state.value.speechRate,
      languageTag: _state.value.languageTag,
      usingCloudVoice: _engine.isUsingCloudVoice,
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
    _pausedInPlace = false;
    try {
      await _engine.stop();
    } catch (_) {
      // Prossegue para o segmento solicitado.
    }
    _currentChunks = const [];
    _currentChunkIndex = 0;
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
    final wasPausedInPlace =
        _state.value.status == AudioPlaybackStatus.paused && _pausedInPlace;
    _state.value = _state.value.copyWith(speechRate: clamped);

    if (wasPausedInPlace) {
      _pausedInPlace = false;
      try {
        await _engine.stop();
      } catch (_) {}
    }

    if (!wasPlaying) {
      try {
        await _engine.setSpeechRate(_toPluginSpeechRate(clamped));
      } catch (_) {}
      return;
    }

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
    _pausedInPlace = false;
    _engine.stop();
    _engine.dispose();
    _state.dispose();
  }
}
