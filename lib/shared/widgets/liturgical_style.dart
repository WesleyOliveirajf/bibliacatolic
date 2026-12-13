import 'package:material_ui/material_ui.dart';

import 'site_backdrop.dart';
import 'site_footer.dart';

class LiturgicalPage extends StatelessWidget {
  const LiturgicalPage({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SiteBackdrop(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: ListView(
            scrollCacheExtent: const ScrollCacheExtent.pixels(500),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            children: [
              ...children,
              const SizedBox(height: 28),
              const SiteFooter(),
            ],
          ),
        ),
      ),
    );
  }
}

class LiturgicalCross extends StatelessWidget {
  const LiturgicalCross({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final bar = BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(2),
    );

    return SizedBox(
      width: 16,
      height: 20,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Container(width: 2, height: 20, decoration: bar),
          Positioned(
            top: 6,
            child: Container(width: 14, height: 2, decoration: bar),
          ),
        ],
      ),
    );
  }
}

class LiturgicalHeading extends StatelessWidget {
  const LiturgicalHeading(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Semantics(
      header: true,
      headingLevel: 2,
      child: Row(
        children: [
          Container(
            width: 18,
            height: 1,
            color: theme.colorScheme.tertiary.withAlpha(170),
            margin: const EdgeInsets.only(right: 10),
          ),
          Expanded(child: Text(title, style: theme.textTheme.titleLarge)),
        ],
      ),
    );
  }
}

class LiturgicalIcon extends StatelessWidget {
  const LiturgicalIcon(this.icon, {super.key});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ExcludeSemantics(
      child: Container(
        width: 42,
        height: 46,
        decoration: BoxDecoration(
          color: colors.tertiaryContainer,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(24),
            bottom: Radius.circular(9),
          ),
        ),
        child: Icon(icon, size: 21, color: colors.onTertiaryContainer),
      ),
    );
  }
}
