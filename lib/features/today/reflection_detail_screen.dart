import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';
import '../../app/app_theme.dart';
import '../../data/audio/audio_service.dart';
import '../../data/models/liturgy_models.dart';
import '../../shared/widgets/audio_control_card.dart';
import '../../shared/widgets/demo_banner.dart';
import '../../shared/widgets/font_size_controls.dart';
import '../../shared/widgets/liturgical_style.dart';

/// Detalhe da reflexão diária seguindo a estrutura fixa da seção 6.6 do SDD:
/// 1. Leitura-âncora, 2. Reflexão, 3. Citação de apoio, 4. Pergunta, 5. Oração.
class ReflectionDetailScreen extends StatelessWidget {
  const ReflectionDetailScreen({
    super.key,
    required this.reflection,
    required this.celebrationTitle,
    required this.isDemo,
    required this.demoNotice,
    required this.settings,
    required this.audioService,
  });

  final DailyReflection reflection;
  final String celebrationTitle;
  final bool isDemo;
  final String demoNotice;
  final AppSettingsController settings;
  final AudioService audioService;

  /// Trechos na mesma ordem da estrutura fixa da reflexão (seção 6.6 do SDD).
  List<AudioSegment> _buildSegments() {
    return [
      AudioSegment(
        id: '${reflection.id}_anchor',
        label: 'Leitura-âncora',
        text: '${reflection.title}. ${reflection.anchorExcerpt}',
      ),
      AudioSegment(
        id: '${reflection.id}_body',
        label: 'Reflexão',
        text: reflection.body,
      ),
      AudioSegment(
        id: '${reflection.id}_quote',
        label: 'Citação de apoio',
        text: reflection.supportingQuote,
      ),
      AudioSegment(
        id: '${reflection.id}_question',
        label: 'Pergunta para meditação',
        text: reflection.meditationQuestion,
      ),
      AudioSegment(
        id: '${reflection.id}_prayer',
        label: 'Oração curta',
        text: reflection.closingPrayer,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final bodyParagraphs = reflection.body
        .split('\n\n')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Reflexão diária')),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          final bodyStyle = AppTheme.readingStyle(context, settings.fontSize);

          return LiturgicalPage(
            children: [
              if (isDemo) ...[
                DemoBanner(
                  title: 'Reflexão de demonstração',
                  message: demoNotice,
                ),
                const SizedBox(height: 16),
              ],
              Text(
                reflection.editorialStatus,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.tertiary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                celebrationTitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Text(reflection.title, style: theme.textTheme.headlineMedium),
              const SizedBox(height: 16),
              AudioControlCard(
                audioService: audioService,
                settings: settings,
                contentId: reflection.id,
                contentTitle: reflection.title,
                segments: _buildSegments(),
              ),
              const SizedBox(height: 14),
              FontSizeControls(settings: settings),
              const SizedBox(height: 20),

              // 1. Leitura-âncora
              _ReflectionBlock(
                label: '1. Leitura-âncora',
                subtitle: reflection.anchorReference,
                emphasized: true,
                child: Text(
                  reflection.anchorExcerpt,
                  style: bodyStyle.copyWith(
                    color: scheme.onTertiaryContainer,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 2. Reflexão
              _ReflectionBlock(
                label: '2. Reflexão',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < bodyParagraphs.length; i++) ...[
                      Text(bodyParagraphs[i], style: bodyStyle),
                      if (i < bodyParagraphs.length - 1)
                        const SizedBox(height: 14),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 3. Citação de apoio
              _ReflectionBlock(
                label: '3. Citação de apoio',
                subtitle: reflection.supportingReference,
                child: Text(reflection.supportingQuote, style: bodyStyle),
              ),
              const SizedBox(height: 14),

              // 4. Pergunta para meditação
              _ReflectionBlock(
                label: '4. Pergunta para meditação',
                child: Text(
                  reflection.meditationQuestion,
                  style: bodyStyle.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(height: 14),

              // 5. Oração curta final
              _ReflectionBlock(
                label: '5. Oração',
                emphasized: true,
                child: Text(
                  reflection.closingPrayer,
                  style: bodyStyle.copyWith(color: scheme.onTertiaryContainer),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ReflectionBlock extends StatelessWidget {
  const _ReflectionBlock({
    required this.label,
    required this.child,
    this.subtitle,
    this.emphasized = false,
  });

  final String label;
  final String? subtitle;
  final Widget child;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = emphasized ? scheme.onTertiaryContainer : scheme.primary;

    return Card(
      color: emphasized ? scheme.tertiaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (emphasized) ...[
                  LiturgicalCross(color: accent),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.titleLarge?.copyWith(color: accent),
                  ),
                ),
              ],
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                subtitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: emphasized
                      ? scheme.onTertiaryContainer
                      : scheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}
