import 'package:material_ui/material_ui.dart';

import '../prayers/rosary_catalog.dart';

/// Card exibido na tela "Hoje" convidando o usuário a rezar o Terço do dia.
class DailyRosaryCard extends StatelessWidget {
  const DailyRosaryCard({
    super.key,
    required this.rosary,
    required this.onTap,
  });

  final DailyRosary rosary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textTheme = theme.textTheme;

    return RepaintBoundary(
      child: Card(
        key: const Key('today_rosary_card_frame'),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const Key('today_rosary_card'),
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                alignment: Alignment.bottomLeft,
                children: [
                  Positioned.fill(
                    child: Image.asset(
                      'assets/liturgy/terco.jpg',
                      key: const Key('today_rosary_image'),
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -0.15),
                      cacheWidth: 720,
                      filterQuality: FilterQuality.medium,
                      gaplessPlayback: true,
                    ),
                  ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: const [
                          Color(0x281D1318),
                          Color(0xB823171D),
                          Color(0xEC23171D),
                        ],
                        stops: const [0.0, 0.56, 1.0],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 68, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.auto_awesome_outlined,
                            size: 15,
                            color: Color(0xFFFFE0AA),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'TERÇO DE HOJE · ${rosary.weekdayLabel.toUpperCase()}',
                              style: textTheme.labelSmall?.copyWith(
                                color: const Color(0xFFFFE0AA),
                                letterSpacing: 0.85,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Venha rezar o Terço',
                        style: textTheme.titleLarge?.copyWith(
                          color: const Color(0xFFFFF9EF),
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Container(height: 3, color: colors.primary),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          rosary.mysterySet.title,
                          style: textTheme.labelMedium?.copyWith(
                            color: colors.onPrimaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${rosary.mysterySet.subtitle}. Medite os cinco mistérios e '
                    'acompanhe as orações completas do dia.',
                    style: textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    key: const Key('today_rosary_button'),
                    onPressed: onTap,
                    icon: const Icon(Icons.auto_stories_outlined),
                    label: const Text('Rezar o Terço de hoje'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
