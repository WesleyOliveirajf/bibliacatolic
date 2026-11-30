import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';
import '../../app/app_theme.dart';
import '../../data/audio/audio_service.dart';
import '../../data/models/liturgy_models.dart';
import '../../shared/widgets/audio_control_card.dart';
import '../../shared/widgets/font_size_controls.dart';
import '../../shared/widgets/liturgical_style.dart';

/// Página com a imagem devocional, o resumo da história do santo e sua oração.
class SaintDetailScreen extends StatelessWidget {
  const SaintDetailScreen({
    super.key,
    required this.saint,
    required this.settings,
    required this.audioService,
  });

  final DailySaint saint;
  final AppSettingsController settings;
  final AudioService audioService;

  List<AudioSegment> _buildSegments() {
    final prayerHeading = saint.prayerTitle.isNotEmpty
        ? saint.prayerTitle
        : 'Oração';
    return [
      if (saint.historyParagraphs.isNotEmpty)
        AudioSegment(
          id: '${saint.id}_history',
          label: 'Resumo da história',
          text: '${saint.name}. ${saint.historyParagraphs.join(' ')}',
        ),
      if (saint.prayer.isNotEmpty)
        AudioSegment(
          id: '${saint.id}_prayer',
          label: 'Oração',
          text: '$prayerHeading. ${saint.prayer}',
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final subtitleParts = [
      if (saint.feastDate.isNotEmpty) saint.feastDate,
      if (saint.title.isNotEmpty) saint.title,
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Santo do dia')),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          final bodyStyle = AppTheme.readingStyle(context, settings.fontSize);

          return LiturgicalPage(
            children: [
              _SaintHeroCard(saint: saint, subtitleParts: subtitleParts),
              const SizedBox(height: 16),
              AudioControlCard(
                audioService: audioService,
                settings: settings,
                contentId: saint.id,
                contentTitle: saint.name,
                segments: _buildSegments(),
              ),
              const SizedBox(height: 14),
              FontSizeControls(settings: settings),
              const SizedBox(height: 20),
              Card(
                key: const Key('saint_detail_history_card'),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Resumo da história',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: 14),
                      for (
                        var i = 0;
                        i < saint.historyParagraphs.length;
                        i++
                      ) ...[
                        Text(saint.historyParagraphs[i], style: bodyStyle),
                        if (i < saint.historyParagraphs.length - 1)
                          const SizedBox(height: 14),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                key: const Key('saint_detail_prayer_card'),
                color: scheme.tertiaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          LiturgicalCross(color: scheme.onTertiaryContainer),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              saint.prayerTitle.isNotEmpty
                                  ? saint.prayerTitle
                                  : 'Oração',
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: scheme.onTertiaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        saint.prayer,
                        style: bodyStyle.copyWith(
                          color: scheme.onTertiaryContainer,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SaintHeroCard extends StatelessWidget {
  const _SaintHeroCard({required this.saint, required this.subtitleParts});

  final DailySaint saint;
  final List<String> subtitleParts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final portrait = ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: AspectRatio(
        aspectRatio: 3 / 4,
        child: Image.asset(
          saint.imageAsset,
          key: const Key('saint_detail_image'),
          fit: BoxFit.cover,
          alignment: const Alignment(0, -0.35),
          cacheWidth: 800,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
          semanticLabel: 'Arte sacra de ${saint.name}',
          errorBuilder: (context, error, stackTrace) => ColoredBox(
            color: Color.lerp(
              const Color(0xFF271E28),
              scheme.tertiary,
              0.3,
            )!,
            child: const Center(
              child: Icon(
                Icons.auto_awesome_outlined,
                size: 48,
                color: Color(0xFFFFE4B7),
              ),
            ),
          ),
        ),
      ),
    );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          children: [
            LiturgicalCross(color: scheme.onTertiaryContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'MEMÓRIA DO DIA',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onTertiaryContainer,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          saint.name,
          style: theme.textTheme.headlineSmall?.copyWith(
            color: scheme.onTertiaryContainer,
          ),
        ),
        if (subtitleParts.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            subtitleParts.join(' · '),
            style: theme.textTheme.labelLarge?.copyWith(
              color: scheme.onTertiaryContainer.withValues(alpha: 0.88),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        if (saint.summary.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            saint.summary,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onTertiaryContainer.withValues(alpha: 0.92),
              height: 1.45,
            ),
          ),
        ],
      ],
    );

    return Card(
      color: scheme.tertiaryContainer,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 520) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(width: 190, child: portrait),
                  const SizedBox(width: 20),
                  Expanded(child: details),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: SizedBox(width: 220, child: portrait)),
                const SizedBox(height: 16),
                details,
              ],
            );
          },
        ),
      ),
    );
  }
}
