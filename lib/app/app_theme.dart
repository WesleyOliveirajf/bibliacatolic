import 'package:material_ui/material_ui.dart';

import 'app_settings.dart';

class AppTheme {
  const AppTheme._();

  /// Cores sólidas originais do fundo preservadas caso o usuário volte
  /// ao estilo sem imagem nos Ajustes.
  static const Color originalLightSurface = Color(0xFFF8F4EC);
  static const Color originalSepiaSurface = Color(0xFFF3E8D5);
  static const Color originalDarkSurface = Color(0xFF1B1518);

  static const _serifFamily = 'Merriweather';
  static const _serifFallback = ['packages/estudo_biblico/Merriweather'];

  static TextStyle readingStyle(BuildContext context, double fontSize) {
    return TextStyle(
      fontFamily: _serifFamily,
      fontFamilyFallback: _serifFallback,
      fontSize: fontSize,
      height: AppSettingsController.readingLineHeight,
      color: Theme.of(context).colorScheme.onSurface,
    );
  }

  static ThemeData build(AppThemeChoice choice) {
    final colors = switch (choice) {
      AppThemeChoice.light =>
        ColorScheme.fromSeed(seedColor: const Color(0xFF743C47)).copyWith(
          primary: const Color(0xFF763D49),
          primaryContainer: const Color(0xFFF1E0E2),
          onPrimaryContainer: const Color(0xFF55252F),
          secondaryContainer: const Color(0xFFF2E7DF),
          onSecondaryContainer: const Color(0xFF4C372D),
          tertiary: const Color(0xFF795426),
          tertiaryContainer: const Color(0xFFF1E2C8),
          onTertiaryContainer: const Color(0xFF503713),
          surface: originalLightSurface,
          surfaceContainerLow: const Color(0xFFFFFCF6),
          surfaceContainerHigh: const Color(0xFFF0E8DC),
          onSurface: const Color(0xFF30231E),
          onSurfaceVariant: const Color(0xFF62534A),
          outlineVariant: const Color(0xFFDDD0BF),
        ),
      AppThemeChoice.sepia =>
        ColorScheme.fromSeed(seedColor: const Color(0xFF795032)).copyWith(
          primary: const Color(0xFF78483A),
          primaryContainer: const Color(0xFFEFE0CD),
          onPrimaryContainer: const Color(0xFF4E2B20),
          secondaryContainer: const Color(0xFFE9DDC6),
          onSecondaryContainer: const Color(0xFF4D392B),
          tertiary: const Color(0xFF755021),
          tertiaryContainer: const Color(0xFFEED9AD),
          onTertiaryContainer: const Color(0xFF4A300E),
          surface: originalSepiaSurface,
          surfaceContainerLow: const Color(0xFFFCF3E3),
          surfaceContainerHigh: const Color(0xFFEDE0C8),
          onSurface: const Color(0xFF302119),
          onSurfaceVariant: const Color(0xFF5C483A),
          outlineVariant: const Color(0xFFD8C5A7),
        ),
      AppThemeChoice.dark =>
        ColorScheme.fromSeed(
          seedColor: const Color(0xFF743C47),
          brightness: Brightness.dark,
        ).copyWith(
          primary: const Color(0xFFF2B8C2),
          primaryContainer: const Color(0xFF4F2C38),
          onPrimaryContainer: const Color(0xFFFFDCE2),
          secondaryContainer: const Color(0xFF44342F),
          onSecondaryContainer: const Color(0xFFF4DDD0),
          tertiary: const Color(0xFFE8C48B),
          tertiaryContainer: const Color(0xFF41301D),
          onTertiaryContainer: const Color(0xFFFFE0AC),
          surface: originalDarkSurface,
          surfaceContainerLow: const Color(0xFF241C20),
          surfaceContainerHigh: const Color(0xFF32272B),
          onSurface: const Color(0xFFF5E8E2),
          onSurfaceVariant: const Color(0xFFCEBCB5),
          outlineVariant: const Color(0xFF4C3B3D),
        ),
    };

    final base = ThemeData(useMaterial3: true, colorScheme: colors);
    final text = base.textTheme;

    OutlineInputBorder inputBorder(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: color),
    );

    return base.copyWith(
      scaffoldBackgroundColor: colors.surface,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _SmoothPageTransitionsBuilder(),
          TargetPlatform.iOS: _SmoothPageTransitionsBuilder(),
          TargetPlatform.linux: _SmoothPageTransitionsBuilder(),
          TargetPlatform.macOS: _SmoothPageTransitionsBuilder(),
          TargetPlatform.windows: _SmoothPageTransitionsBuilder(),
          TargetPlatform.fuchsia: _SmoothPageTransitionsBuilder(),
        },
      ),
      textTheme: text.copyWith(
        headlineLarge: text.headlineLarge?.copyWith(
          fontFamily: _serifFamily,
          fontFamilyFallback: _serifFallback,
          height: 1.2,
          letterSpacing: -0.7,
        ),
        headlineMedium: text.headlineMedium?.copyWith(
          fontFamily: _serifFamily,
          fontFamilyFallback: _serifFallback,
          height: 1.18,
          letterSpacing: -0.65,
        ),
        headlineSmall: text.headlineSmall?.copyWith(
          fontFamily: _serifFamily,
          fontFamilyFallback: _serifFallback,
          height: 1.24,
          letterSpacing: -0.45,
        ),
        titleLarge: text.titleLarge?.copyWith(
          fontFamily: _serifFamily,
          fontFamilyFallback: _serifFallback,
          height: 1.3,
          letterSpacing: -0.35,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: colors.outlineVariant),
        ),
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          color: colors.onSurface,
          fontFamily: _serifFamily,
          fontFamilyFallback: _serifFallback,
          fontSize: 20,
        ),
      ),
      dividerTheme: DividerThemeData(color: colors.outlineVariant),
      chipTheme: base.chipTheme.copyWith(
        selectedColor: colors.primaryContainer,
        checkmarkColor: colors.onPrimaryContainer,
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: colors.surfaceContainerLow,
        border: inputBorder(colors.outlineVariant),
        enabledBorder: inputBorder(colors.outlineVariant),
        focusedBorder: inputBorder(colors.primary),
      ),
    );
  }
}

/// Transição leve (fade + leve deslocamento vertical) que evita o custo de
/// zoom em tela inteira do Material 3 em navegadores Web.
class _SmoothPageTransitionsBuilder extends PageTransitionsBuilder {
  const _SmoothPageTransitionsBuilder();

  static final _slideTween = Tween<Offset>(
    begin: const Offset(0, 0.025),
    end: Offset.zero,
  ).chain(CurveTween(curve: Curves.easeOutCubic));

  static final _fadeTween = CurveTween(curve: Curves.easeOut);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (route.isFirst) return child;
    return FadeTransition(
      opacity: animation.drive(_fadeTween),
      child: SlideTransition(
        position: animation.drive(_slideTween),
        child: child,
      ),
    );
  }
}
