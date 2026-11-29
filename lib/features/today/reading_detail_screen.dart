import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';
import '../../app/app_theme.dart';
import '../../data/audio/audio_service.dart';
import '../../data/audio/spoken_text.dart';
import '../../data/models/liturgy_models.dart';
import '../../shared/widgets/audio_control_card.dart';
import '../../shared/widgets/demo_banner.dart';
import '../../shared/widgets/font_size_controls.dart';
import '../../shared/widgets/liturgical_style.dart';

/// Detalhe de uma leitura litúrgica com controle de fonte e controle de áudio.
class ReadingDetailScreen extends StatelessWidget {
  const ReadingDetailScreen({
    super.key,
    required this.reading,
    required this.isDemo,
    required this.demoNotice,
    required this.settings,
    required this.audioService,
  });

  final LiturgicalReading reading;
  final bool isDemo;
  final String demoNotice;
  final AppSettingsController settings;
  final AudioService audioService;

  /// Cada parágrafo da leitura é um trecho independente para o TTS.
  List<AudioSegment> _buildSegments() {
    return [
      for (var i = 0; i < reading.paragraphs.length; i++)
        AudioSegment(
          id: '${reading.id}_p$i',
          label: 'Parágrafo ${i + 1}',
          text: spokenText(reading.paragraphs[i]),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(reading.kind)),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          return LiturgicalPage(
            children: [
              if (isDemo) ...[
                DemoBanner(
                  title: 'Leitura de demonstração',
                  message: demoNotice,
                ),
                const SizedBox(height: 16),
              ],
              Card(
                color: scheme.tertiaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: LiturgicalCross(
                          color: scheme.onTertiaryContainer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              reading.reference,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: scheme.onTertiaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              reading.title,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: scheme.onTertiaryContainer,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              reading.sourceCredit,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onTertiaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AudioControlCard(
                audioService: audioService,
                settings: settings,
                contentId: reading.id,
                contentTitle: '${reading.kind} — ${reading.title}',
                segments: _buildSegments(),
              ),
              const SizedBox(height: 14),
              FontSizeControls(settings: settings),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < reading.paragraphs.length; i++) ...[
                        Text(
                          reading.paragraphs[i],
                          style: AppTheme.readingStyle(
                            context,
                            settings.fontSize,
                          ),
                        ),
                        if (i < reading.paragraphs.length - 1)
                          const SizedBox(height: 16),
                      ],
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
