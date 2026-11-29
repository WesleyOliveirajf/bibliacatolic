import 'package:material_ui/material_ui.dart';

import '../../data/models/liturgy_models.dart';

class CelebrationCard extends StatelessWidget {
  const CelebrationCard({super.key, required this.day});

  final LiturgicalDay day;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final text = theme.textTheme;
    final hex = day.liturgicalColorHex.replaceFirst('#', '');
    final colorValue = hex.length == 6 ? int.tryParse(hex, radix: 16) : null;
    final accent = colorValue == null
        ? colors.primary
        : Color(0xFF000000 | colorValue);
    final secondaryColor = colors.onSurfaceVariant;
    final cycles = [
      if (day.sundayCycle.isNotEmpty) day.sundayCycle,
      if (day.weekdayCycle.isNotEmpty) day.weekdayCycle,
    ];

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            alignment: Alignment.bottomLeft,
            children: [
              Positioned.fill(
                child: Image.asset(
                  day.celebrationImageAsset ?? 'assets/liturgy/comum.jpg',
                  key: const Key('today_celebration_image'),
                  scale: 1,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  excludeFromSemantics: true,
                  errorBuilder: (context, error, stackTrace) => ColoredBox(
                    color: Color.lerp(const Color(0xFF271E28), accent, 0.35)!,
                    child: const Align(
                      alignment: Alignment(0, -0.55),
                      child: Icon(
                        Icons.auto_stories_outlined,
                        size: 48,
                        color: Color(0xFFFFE4B7),
                      ),
                    ),
                  ),
                ),
              ),
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x09231A21),
                        Color(0x43231A21),
                        Color(0xDA231A21),
                        Color(0xFF231A21),
                      ],
                      stops: [0, 0.28, 0.67, 1],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 108, 20, 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 102),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (day.displayDate.isNotEmpty) ...[
                        Text(
                          day.displayDate,
                          style: text.labelLarge?.copyWith(
                            color: const Color(0xFFFFE0AA),
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                      ],
                      Text(
                        day.celebrationTitle,
                        style: text.headlineMedium?.copyWith(
                          color: const Color(0xFFFFF9EF),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          ColoredBox(color: accent, child: const SizedBox(height: 3)),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 7,
                  runSpacing: 6,
                  children: [
                    if (day.liturgicalSeason.isNotEmpty)
                      _CelebrationTag(label: day.liturgicalSeason),
                    if (day.liturgicalColorName.isNotEmpty)
                      _CelebrationTag(
                        label: day.liturgicalColorName,
                        swatch: accent,
                      ),
                    if (day.celebrationRank.isNotEmpty)
                      _CelebrationTag(label: day.celebrationRank),
                  ],
                ),
                if (day.saintOfTheDay.isNotEmpty || cycles.isNotEmpty) ...[
                  const Divider(height: 20),
                  if (day.saintOfTheDay.isNotEmpty)
                    Text(
                      'Santo do dia: ${day.saintOfTheDay}',
                      style: text.bodyMedium,
                    ),
                  if (cycles.isNotEmpty)
                    Text(
                      cycles.join(' • '),
                      style: text.bodySmall?.copyWith(color: secondaryColor),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CelebrationTag extends StatelessWidget {
  const _CelebrationTag({required this.label, this.swatch});

  final String label;
  final Color? swatch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: swatch == null
            ? colors.surfaceContainerHigh
            : colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (swatch != null) ...[
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: swatch,
                border: Border.all(color: colors.onSurface.withAlpha(100)),
              ),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
