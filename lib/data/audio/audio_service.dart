import 'package:flutter/foundation.dart';

/// Unidade individual de leitura em voz alta (parágrafo, seção ou versículo).
class AudioSegment {
  const AudioSegment({
    required this.id,
    required this.label,
    required this.text,
  });

  final String id;
  final String label;
  final String text;
}

/// Voz disponível no motor TTS do dispositivo ou navegador.
class TtsVoiceOption {
  const TtsVoiceOption({
    required this.name,
    required this.locale,
    this.isNatural = false,
  });

  final String name;
  final String locale;

  /// Verdadeiro para vozes neurais, aprimoradas ou online de alta qualidade.
  final bool isNatural;

  String get id => '$name|$locale';

  /// Rótulo amigável para exibição no seletor de voz.
  String get displayLabel {
    var cleaned = name.trim().replaceAllMapped(
      RegExp(r'^pt-[A-Za-z]{2}-(\w+?)Neural$'),
      (match) => match.group(1)!,
    );
    cleaned = cleaned
        .replaceAll(RegExp(r'^Microsoft\s+', caseSensitive: false), '')
        .replaceAll(
          RegExp(
            r'\s*Online\s*\(Natural\)\s*-\s*Portuguese\s*\([^)]*\)',
            caseSensitive: false,
          ),
          ' (Natural)',
        )
        .replaceAll(
          RegExp(r'\s*-\s*Portuguese\s*\([^)]*\)', caseSensitive: false),
          '',
        )
        .replaceAll(
          RegExp(r'\s*\(Português\s*\([^)]*\)\)', caseSensitive: false),
          '',
        )
        .replaceAll(RegExp(r'\s*\(Brazil\)', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    if (cleaned.isEmpty) cleaned = name;
    if (isNatural &&
        !cleaned.toLowerCase().contains('natural') &&
        !cleaned.toLowerCase().contains('neural') &&
        !cleaned.toLowerCase().contains('enhanced') &&
        !cleaned.toLowerCase().contains('premium') &&
        !cleaned.toLowerCase().contains('aprimorada') &&
        !cleaned.toLowerCase().contains('google')) {
      return '$cleaned (Natural)';
    }
    return cleaned;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TtsVoiceOption && other.name == name && other.locale == locale;

  @override
  int get hashCode => Object.hash(name, locale);
}

enum AudioPlaybackStatus {
  idle,
  initializing,
  playing,
  paused,
  voiceUnavailable,
  error,
}

class AudioPlaybackState {
  const AudioPlaybackState({
    required this.status,
    required this.speechRate,
    required this.languageTag,
    required this.statusHeadline,
    required this.statusDetail,
    this.contentId,
    this.contentTitle,
    this.currentSegmentIndex = 0,
    this.totalSegments = 0,
    this.supportsMidSentencePause = false,
    this.availableVoices = const [],
    this.selectedVoice,
  });

  static const double defaultSpeechRate = 1.0;
  static const List<double> supportedRates = [0.75, 1.0, 1.25, 1.5, 2.0];

  final AudioPlaybackStatus status;
  final double speechRate;
  final String languageTag;
  final String statusHeadline;
  final String statusDetail;
  final String? contentId;
  final String? contentTitle;
  final int currentSegmentIndex;
  final int totalSegments;
  final bool supportsMidSentencePause;
  final List<TtsVoiceOption> availableVoices;
  final TtsVoiceOption? selectedVoice;

  bool isActiveFor(String id) =>
      contentId == id &&
      (status == AudioPlaybackStatus.playing ||
          status == AudioPlaybackStatus.paused ||
          status == AudioPlaybackStatus.initializing);

  bool isPlayingFor(String id) =>
      contentId == id && status == AudioPlaybackStatus.playing;

  bool isPausedFor(String id) =>
      contentId == id && status == AudioPlaybackStatus.paused;

  bool get canGoPrevious => currentSegmentIndex > 0 && totalSegments > 0;

  bool get canGoNext =>
      totalSegments > 0 && currentSegmentIndex + 1 < totalSegments;

  AudioPlaybackState copyWith({
    AudioPlaybackStatus? status,
    double? speechRate,
    String? languageTag,
    String? statusHeadline,
    String? statusDetail,
    String? contentId,
    bool clearContent = false,
    String? contentTitle,
    int? currentSegmentIndex,
    int? totalSegments,
    bool? supportsMidSentencePause,
    List<TtsVoiceOption>? availableVoices,
    TtsVoiceOption? selectedVoice,
  }) {
    return AudioPlaybackState(
      status: status ?? this.status,
      speechRate: speechRate ?? this.speechRate,
      languageTag: languageTag ?? this.languageTag,
      statusHeadline: statusHeadline ?? this.statusHeadline,
      statusDetail: statusDetail ?? this.statusDetail,
      contentId: clearContent ? null : (contentId ?? this.contentId),
      contentTitle: clearContent ? null : (contentTitle ?? this.contentTitle),
      currentSegmentIndex: currentSegmentIndex ?? this.currentSegmentIndex,
      totalSegments: totalSegments ?? this.totalSegments,
      supportsMidSentencePause:
          supportsMidSentencePause ?? this.supportsMidSentencePause,
      availableVoices: availableVoices ?? this.availableVoices,
      selectedVoice: selectedVoice ?? this.selectedVoice,
    );
  }

  factory AudioPlaybackState.initial({
    double speechRate = defaultSpeechRate,
    String languageTag = 'pt-BR',
    List<TtsVoiceOption> availableVoices = const [],
    TtsVoiceOption? selectedVoice,
  }) {
    return AudioPlaybackState(
      status: AudioPlaybackStatus.idle,
      speechRate: speechRate,
      languageTag: languageTag,
      statusHeadline: 'TTS nativo do dispositivo pronto',
      statusDetail:
          'Toque em Ouvir para iniciar a leitura em voz alta em português. '
          'Áudio em segundo plano com tela bloqueada ainda não foi validado '
          'em aparelho físico.',
      availableVoices: availableVoices,
      selectedVoice: selectedVoice,
    );
  }
}

/// Contrato de leitura em áudio local (TTS do dispositivo).
abstract interface class AudioService {
  ValueListenable<AudioPlaybackState> get stateListenable;

  AudioPlaybackState get state;

  Future<void> play({
    required String contentId,
    required String title,
    required List<AudioSegment> segments,
    int startIndex = 0,
    String languageTag = 'pt-BR',
  });

  Future<void> pause();

  Future<void> resume();

  Future<void> stop();

  Future<void> nextSegment();

  Future<void> previousSegment();

  Future<void> setSpeechRate(double rate);

  Future<void> refreshVoices({String languageTag = 'pt-BR'});

  Future<void> selectVoice(TtsVoiceOption voice);

  void dispose();
}
