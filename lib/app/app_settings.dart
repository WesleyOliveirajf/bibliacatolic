import 'package:flutter/foundation.dart';

import '../data/audio/audio_service.dart';

enum AppThemeChoice {
  light('Claro'),
  sepia('Sépia'),
  dark('Escuro');

  const AppThemeChoice(this.label);

  final String label;
}

/// Preferências locais de leitura, aparência e velocidade de áudio, compartilhadas
/// entre as telas.
class AppSettingsController extends ChangeNotifier {
  AppSettingsController({
    double initialFontSize = defaultFontSize,
    AppThemeChoice initialThemeChoice = AppThemeChoice.light,
    double initialSpeechRate = AudioPlaybackState.defaultSpeechRate,
  }) : _fontSize = initialFontSize.clamp(minFontSize, maxFontSize),
       _themeChoice = initialThemeChoice,
       _speechRate = initialSpeechRate.clamp(minSpeechRate, maxSpeechRate);

  static const double minFontSize = 14.0;
  static const double maxFontSize = 28.0;
  static const double defaultFontSize = 17.0;
  static const double fontStep = 2.0;
  static const double readingLineHeight = 1.5;

  static const double minSpeechRate = 0.75;
  static const double maxSpeechRate = 2.0;

  double _fontSize;
  AppThemeChoice _themeChoice;
  double _speechRate;
  final Set<String> _favoriteCicSections = {};
  final Set<int> _favoriteCatechismEntries = {};

  double get fontSize => _fontSize;
  AppThemeChoice get themeChoice => _themeChoice;
  double get speechRate => _speechRate;
  Set<String> get favoriteCicSections => Set.unmodifiable(_favoriteCicSections);
  Set<int> get favoriteCatechismEntries =>
      Set.unmodifiable(_favoriteCatechismEntries);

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
    notifyListeners();
  }

  void setSpeechRate(double rate) {
    final clamped = rate.clamp(minSpeechRate, maxSpeechRate).toDouble();
    if (clamped == _speechRate) return;
    _speechRate = clamped;
    notifyListeners();
  }
}
