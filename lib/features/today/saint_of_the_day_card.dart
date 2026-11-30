import 'package:material_ui/material_ui.dart';

import '../../data/models/liturgy_models.dart';

/// Card clicável exibido na tela "Hoje", logo abaixo da liturgia do dia,
/// apresentando a imagem devocional e o resumo do santo referente à data.
class SaintOfTheDayCard extends StatelessWidget {
  const SaintOfTheDayCard({
    super.key,
    required this.saint,
    required this.onTap,
  });

  final DailySaint saint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const Key('today_saint_card'),
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              alignment: Alignment.bottomLeft,
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: Image.asset(
                      saint.imageAsset,
                      key: const Key('today_saint_image'),
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -0.45),
                      cacheWidth: 720,
                      filterQuality: FilterQuality.medium,
                      gaplessPlayback: true,
                      excludeFromSemantics: true,
                      errorBuilder: (context, error, stackTrace) => ColoredBox(
                        color: Color.lerp(
                          const Color(0xFF271E28),
                          colors.tertiary,
                          0.3,
                        )!,
                        child: const Align(
                          alignment: Alignment(0, -0.35),
                          child: Icon(
                            Icons.auto_awesome_outlined,
                            size: 46,
                            color: Color(0xFFFFE4B7),
                          ),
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
                          Color(0x06231A21),
                          Color(0x36231A21),
                          Color(0xD8231A21),
                          Color(0xFF231A21),
                        ],
                        stops: [0, 0.34, 0.72, 1],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 128, 18, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        saint.feastDate.isNotEmpty
                            ? 'SANTO DO DIA · ${saint.feastDate.toUpperCase()}'
                            : 'SANTO DO DIA',
                        style: textTheme.labelSmall?.copyWith(
                          color: const Color(0xFFFFE0AA),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        saint.name,
                        style: textTheme.titleLarge?.copyWith(
                          color: const Color(0xFFFFF9EF),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            ColoredBox(color: colors.tertiary, child: const SizedBox(height: 3)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (saint.title.isNotEmpty) ...[
                    Text(
                      saint.title,
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.tertiary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  if (saint.summary.isNotEmpty) ...[
                    Text(
                      saint.summary,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible(
                        child: Text(
                          'Ler história e oração',
                          style: textTheme.labelLarge?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: colors.primary,
                        size: 18,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
