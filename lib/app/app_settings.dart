import 'package:material_ui/material_ui.dart';

import '../data/audio/audio_service.dart';
import 'local_prefs.dart';

enum AppThemeChoice {
  light('Claro'),
  sepia('Sépia'),
  dark('Escuro');

  const AppThemeChoice(this.label);

  final String label;
}

enum AppBackgroundStyle {
  sacredImage('Imagem católica suave'),
  solidColor('Cor sólida original');

  const AppBackgroundStyle(this.label);

  final String label;
}

/// Preferências locais de leitura, aparência e velocidade de áudio, compartilhadas
/// entre as telas.
class AppSettingsController extends ChangeNotifier {
  AppSettingsController({
    double initialFontSize = defaultFontSize,
    AppThemeChoice initialThemeChoice = AppThemeChoice.light,
    AppBackgroundStyle initialBackgroundStyle = AppBackgroundStyle.sacredImage,
    double initialSpeechRate = AudioPlaybackState.defaultSpeechRate,
    String? initialPreferredVoiceId,
    Set<String> initialCompletedStudyLessons = const {},
    this.persist = false,
  }) : _fontSize = initialFontSize.clamp(minFontSize, maxFontSize),
       _themeChoice = initialThemeChoice,
       _backgroundStyle = initialBackgroundStyle,
       _speechRate = initialSpeechRate.clamp(minSpeechRate, maxSpeechRate),
       _preferredVoiceId =
           (initialPreferredVoiceId == null ||
               initialPreferredVoiceId.trim().isEmpty)
           ? null
           : initialPreferredVoiceId.trim(),
       _completedStudyLessons = Set<String>.from(initialCompletedStudyLessons);

  factory AppSettingsController.fromSaved() {
    final savedTheme = readLocalPref(_themePrefKey);
    final savedBg = readLocalPref(_backgroundPrefKey);
    final savedLessons = readLocalPref(_completedLessonsPrefKey);
    final savedSpeechRate = readLocalPref(_speechRatePrefKey);
    final savedVoiceId = readLocalPref(_voiceIdPrefKey);
    final parsedRate = savedSpeechRate != null
        ? double.tryParse(savedSpeechRate)
        : null;
    final themeChoice = AppThemeChoice.values.firstWhere(
      (c) => c.name == savedTheme,
      orElse: () => AppThemeChoice.light,
    );
    final backgroundStyle = AppBackgroundStyle.values.firstWhere(
      (s) => s.name == savedBg,
      orElse: () => AppBackgroundStyle.sacredImage,
    );
    final completedLessons = savedLessons == null || savedLessons.trim().isEmpty
        ? const <String>{}
        : savedLessons
              .split(',')
              .map((item) => item.trim())
              .where((item) => item.isNotEmpty)
              .toSet();
    return AppSettingsController(
      initialThemeChoice: themeChoice,
      initialBackgroundStyle: backgroundStyle,
      initialSpeechRate: parsedRate ?? AudioPlaybackState.defaultSpeechRate,
      initialPreferredVoiceId: savedVoiceId,
      initialCompletedStudyLessons: completedLessons,
      persist: true,
    );
  }

  static const _themePrefKey = 'estudo_biblico_theme_choice';
  static const _backgroundPrefKey = 'estudo_biblico_background_style';
  static const _completedLessonsPrefKey = 'estudo_biblico_completed_lessons';
  static const _speechRatePrefKey = 'estudo_biblico_speech_rate';
  static const _voiceIdPrefKey = 'estudo_biblico_voice_id';

  final bool persist;

  static const double minFontSize = 14.0;
  static const double maxFontSize = 28.0;
  static const double defaultFontSize = 17.0;
  static const double fontStep = 2.0;
  static const double readingLineHeight = 1.5;

  static const double minSpeechRate = 0.75;
  static const double maxSpeechRate = 2.0;

  double _fontSize;
  AppThemeChoice _themeChoice;
  AppBackgroundStyle _backgroundStyle;
  double _speechRate;
  String? _preferredVoiceId;
  final Set<String> _favoriteCicSections = {};
  final Set<int> _favoriteCatechismEntries = {};
  final Set<String> _completedStudyLessons;

  double get fontSize => _fontSize;
  AppThemeChoice get themeChoice => _themeChoice;
  bool get isDarkTheme => _themeChoice == AppThemeChoice.dark;
  AppBackgroundStyle get backgroundStyle => _backgroundStyle;
  double get speechRate => _speechRate;
  String? get preferredVoiceId => _preferredVoiceId;
  Set<String> get favoriteCicSections => Set.unmodifiable(_favoriteCicSections);
  Set<int> get favoriteCatechismEntries =>
      Set.unmodifiable(_favoriteCatechismEntries);
  Set<String> get completedStudyLessons =>
      Set.unmodifiable(_completedStudyLessons);

  bool isStudyLessonCompleted(String lessonId) =>
      _completedStudyLessons.contains(lessonId);

  int completedLessonsCount(Iterable<String> lessonIds) =>
      lessonIds.where(_completedStudyLessons.contains).length;

  void toggleStudyLessonCompleted(String lessonId) {
    if (!_completedStudyLessons.remove(lessonId)) {
      _completedStudyLessons.add(lessonId);
    }
    if (persist) {
      writeLocalPref(_completedLessonsPrefKey, _completedStudyLessons.join(','));
    }
    notifyListeners();
  }

  void markStudyLessonCompleted(String lessonId) {
    if (_completedStudyLessons.add(lessonId)) {
      if (persist) {
        writeLocalPref(
          _completedLessonsPrefKey,
          _completedStudyLessons.join(','),
        );
      }
      notifyListeners();
    }
  }

  bool isCicSectionFavorite(String id) => _favoriteCicSections.contains(id);

  void toggleCicSectionFavorite(String id) {
    if (!_favoriteCicSections.remove(id)) {
      _favoriteCicSections.add(id);
    }
    notifyListeners();
  }

  bool isCatechismEntryFavorite(int entryNumber) =>
      _favoriteCatechismEntries.contains(entryNumber);

  void toggleCatechismEntryFavorite(int entryNumber) {
    if (!_favoriteCatechismEntries.remove(entryNumber)) {
      _favoriteCatechismEntries.add(entryNumber);
    }
    notifyListeners();
  }

  bool get canDecreaseFont => _fontSize > minFontSize;
  bool get canIncreaseFont => _fontSize < maxFontSize;

  void setFontSize(double value) {
    final clamped = value.clamp(minFontSize, maxFontSize).toDouble();
    if (clamped == _fontSize) return;
    _fontSize = clamped;
    notifyListeners();
  }

  void increaseFont() => setFontSize(_fontSize + fontStep);

  void decreaseFont() => setFontSize(_fontSize - fontStep);

  void resetFont() => setFontSize(defaultFontSize);

  void setThemeChoice(AppThemeChoice choice) {
    if (choice == _themeChoice) return;
    _themeChoice = choice;
    if (persist) {
      writeLocalPref(_themePrefKey, choice.name);
    }
    notifyListeners();
  }

  void toggleLightDark() {
    setThemeChoice(isDarkTheme ? AppThemeChoice.light : AppThemeChoice.dark);
  }

  void setBackgroundStyle(AppBackgroundStyle style) {
    if (style == _backgroundStyle) return;
    _backgroundStyle = style;
    if (persist) {
      writeLocalPref(_backgroundPrefKey, style.name);
    }
    notifyListeners();
  }

  void setSpeechRate(double rate) {
    final clamped = rate.clamp(minSpeechRate, maxSpeechRate).toDouble();
    if (clamped == _speechRate) return;
    _speechRate = clamped;
    if (persist) {
      writeLocalPref(_speechRatePrefKey, clamped.toStringAsFixed(2));
    }
    notifyListeners();
  }

  void setPreferredVoiceId(String? voiceId) {
    final normalized = (voiceId == null || voiceId.trim().isEmpty)
        ? null
        : voiceId.trim();
    if (normalized == _preferredVoiceId) return;
    _preferredVoiceId = normalized;
    if (persist) {
      writeLocalPref(_voiceIdPrefKey, normalized ?? '');
    }
    notifyListeners();
  }
}

/// Disponibiliza o [AppSettingsController] para qualquer tela sem alterar
/// construtores individuais.
class AppSettingsScope extends InheritedNotifier<AppSettingsController> {
  const AppSettingsScope({
    super.key,
    required AppSettingsController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppSettingsController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<AppSettingsScope>()
      ?.notifier;
}
