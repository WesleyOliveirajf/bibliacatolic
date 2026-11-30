import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';

/// Fundo discreto com arte sacra católica suave sobre a cor original do tema.
///
/// Quando o usuário escolhe `Cor sólida original` em Ajustes, preserva
/// integralmente o fundo sólido padrão do tema.
class SiteBackdrop extends StatelessWidget {
  const SiteBackdrop({super.key, required this.child});

  static const String imageAsset = 'assets/liturgy/eucaristia.jpg';

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Evita aplicar duas camadas de fundo quando já há um SiteBackdrop acima.
    if (_SiteBackdropMarker.isPresent(context)) {
      return child;
    }

    final settings = AppSettingsScope.maybeOf(context);
    final style = settings?.backgroundStyle ?? AppBackgroundStyle.sacredImage;
    final theme = Theme.of(context);
    final surface = theme.colorScheme.surface;
    final isDark = theme.brightness == Brightness.dark;

    return _SiteBackdropMarker(
      child: DecoratedBox(
        decoration: BoxDecoration(color: surface),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (style == AppBackgroundStyle.sacredImage)
              Positioned.fill(
                child: RepaintBoundary(
                  child: IgnorePointer(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          imageAsset,
                          key: const Key('site_backdrop_image'),
                          fit: BoxFit.cover,
                          alignment: Alignment.center,
                          cacheWidth: 1280,
                          filterQuality: FilterQuality.low,
                          gaplessPlayback: true,
                          color: Colors.white.withValues(
                            alpha: isDark ? 0.08 : 0.13,
                          ),
                          colorBlendMode: BlendMode.modulate,
                          excludeFromSemantics: true,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              center: Alignment.center,
                              radius: 1.05,
                              colors: [
                                surface.withValues(alpha: 0.42),
                                surface.withValues(alpha: 0.14),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            child,
          ],
        ),
      ),
    );
  }
}

class _SiteBackdropMarker extends InheritedWidget {
  const _SiteBackdropMarker({required super.child});

  static bool isPresent(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SiteBackdropMarker>() != null;

  @override
  bool updateShouldNotify(covariant _SiteBackdropMarker oldWidget) => false;
}
