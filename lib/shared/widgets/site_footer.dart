import 'package:material_ui/material_ui.dart';

/// Rodapé exibido ao final das páginas do aplicativo.
class SiteFooter extends StatelessWidget {
  const SiteFooter({super.key, this.bottomBar = false});

  final bool bottomBar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return DecoratedBox(
      key: const Key('site_footer'),
      decoration: BoxDecoration(
        color: bottomBar ? colors.surfaceContainerLow : Colors.transparent,
        border: Border(
          top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.7)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: bottomBar ? 8 : 14,
          ),
          child: Text(
            'Criado por Wesley Oliveira',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
