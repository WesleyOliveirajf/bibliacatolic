import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';
import '../../app/app_theme.dart';
import '../../data/audio/audio_service.dart';
import '../../shared/widgets/audio_control_card.dart';
import '../../shared/widgets/font_size_controls.dart';
import '../../shared/widgets/liturgical_style.dart';
import 'rosary_catalog.dart';

/// Página com os mistérios e as orações completas do Santo Terço do dia.
class RosaryScreen extends StatefulWidget {
  const RosaryScreen({
    super.key,
    required this.rosary,
    required this.settings,
    required this.audioService,
  });

  final DailyRosary rosary;
  final AppSettingsController settings;
  final AudioService audioService;

  @override
  State<RosaryScreen> createState() => _RosaryScreenState();
}

class _RosaryScreenState extends State<RosaryScreen> {
  late RosaryMysterySet _selectedSet;
  final Set<int> _completedMysteries = {};

  @override
  void initState() {
    super.initState();
    _selectedSet = widget.rosary.mysterySet;
  }

  List<AudioSegment> _buildSegments(List<RosaryMystery> mysteries) {
    return [
      AudioSegment(
        id: 'rosary_${_selectedSet.name}_intro',
        label: 'Orações iniciais',
        text:
            'Santo Terço, ${_selectedSet.title}. '
            '${RosaryCatalog.crossPrayer} '
            '${RosaryCatalog.offeringPrayer} '
            '${RosaryCatalog.prayerById('credo')}',
      ),
      for (final mystery in mysteries)
        AudioSegment(
          id: 'rosary_${_selectedSet.name}_m${mystery.number}',
          label: '${mystery.number}º Mistério',
          text:
              '${mystery.number}º Mistério: ${mystery.title}. '
              '${mystery.meditation} Fruto do mistério: ${mystery.fruit}.',
        ),
      AudioSegment(
        id: 'rosary_${_selectedSet.name}_closing',
        label: 'Orações finais',
        text:
            '${RosaryCatalog.closingThanksgiving} '
            '${RosaryCatalog.prayerById('salve-rainha')}',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final mysteries = RosaryCatalog.mysteriesFor(_selectedSet);
    final isTodaySet = _selectedSet == widget.rosary.mysterySet;

    return Scaffold(
      appBar: AppBar(title: const Text('Santo Terço')),
      body: ListenableBuilder(
        listenable: widget.settings,
        builder: (context, _) {
          final bodyStyle = AppTheme.readingStyle(
            context,
            widget.settings.fontSize,
          );

          return LiturgicalPage(
            children: [
              Card(
                clipBehavior: Clip.antiAlias,
                color: scheme.tertiaryContainer,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 148,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            'assets/liturgy/terco.jpg',
                            key: const Key('rosary_detail_image'),
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                            cacheWidth: 960,
                            filterQuality: FilterQuality.medium,
                            gaplessPlayback: true,
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  const Color(0x181D1318),
                                  scheme.tertiaryContainer.withValues(
                                    alpha: 0.72,
                                  ),
                                ],
                                stops: const [0.35, 1.0],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              LiturgicalCross(color: scheme.onTertiaryContainer),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  isTodaySet
                                      ? 'TERÇO DE HOJE · ${widget.rosary.weekdayLabel.toUpperCase()}'
                                      : 'SANTO TERÇO',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: scheme.onTertiaryContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _selectedSet.title,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: scheme.onTertiaryContainer,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _selectedSet.subtitle,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onTertiaryContainer.withValues(
                                alpha: 0.9,
                              ),
                            ),
                          ),
                          if (isTodaySet &&
                              widget.rosary.liturgicalNote.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              widget.rosary.liturgicalNote,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onTertiaryContainer.withValues(
                                  alpha: 0.85,
                                ),
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final set in RosaryMysterySet.values)
                    ChoiceChip(
                      key: Key('rosary_set_${set.name}'),
                      label: Text(set.title.replaceFirst('Mistérios ', '')),
                      selected: _selectedSet == set,
                      onSelected: (_) {
                        setState(() {
                          _selectedSet = set;
                          _completedMysteries.clear();
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              AudioControlCard(
                key: ValueKey('rosary_audio_${_selectedSet.name}'),
                audioService: widget.audioService,
                settings: widget.settings,
                contentId: 'rosary_${_selectedSet.name}',
                contentTitle: _selectedSet.title,
                segments: _buildSegments(mysteries),
              ),
              const SizedBox(height: 14),
              FontSizeControls(settings: widget.settings),
              const SizedBox(height: 20),
              const LiturgicalHeading('1. Orações iniciais'),
              const SizedBox(height: 10),
              Card(
                key: const Key('rosary_opening_card'),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PrayerSubBlock(
                        title: 'Sinal da Cruz',
                        text: RosaryCatalog.crossPrayer,
                        style: bodyStyle,
                      ),
                      const Divider(height: 24),
                      _PrayerSubBlock(
                        title: 'Oferecimento do Terço',
                        text: RosaryCatalog.offeringPrayer,
                        style: bodyStyle,
                      ),
                      const Divider(height: 24),
                      _PrayerSubBlock(
                        title: 'Creio (Símbolo dos Apóstolos)',
                        text: RosaryCatalog.prayerById('credo'),
                        style: bodyStyle,
                      ),
                      const Divider(height: 24),
                      Text(
                        'Na cruz e nas primeiras contas: reze 1 Pai-Nosso, 3 '
                        'Ave-Marias (pela fé, esperança e caridade) e 1 Glória ao Pai.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              LiturgicalHeading('2. ${_selectedSet.title}'),
              const SizedBox(height: 10),
              for (final mystery in mysteries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _MysteryCard(
                    mystery: mystery,
                    bodyStyle: bodyStyle,
                    completed: _completedMysteries.contains(mystery.number),
                    onToggleCompleted: () {
                      setState(() {
                        if (!_completedMysteries.remove(mystery.number)) {
                          _completedMysteries.add(mystery.number);
                        }
                      });
                    },
                  ),
                ),
              const SizedBox(height: 10),
              const LiturgicalHeading('3. Orações finais'),
              const SizedBox(height: 10),
              Card(
                key: const Key('rosary_closing_card'),
                color: scheme.tertiaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _PrayerSubBlock(
                        title: 'Agradecimento',
                        text: RosaryCatalog.closingThanksgiving,
                        style: bodyStyle.copyWith(
                          color: scheme.onTertiaryContainer,
                        ),
                        titleColor: scheme.onTertiaryContainer,
                      ),
                      const Divider(height: 24),
                      _PrayerSubBlock(
                        title: 'Salve-Rainha',
                        text: RosaryCatalog.prayerById('salve-rainha'),
                        style: bodyStyle.copyWith(
                          color: scheme.onTertiaryContainer,
                          fontStyle: FontStyle.italic,
                        ),
                        titleColor: scheme.onTertiaryContainer,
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

class _MysteryCard extends StatelessWidget {
  const _MysteryCard({
    required this.mystery,
    required this.bodyStyle,
    required this.completed,
    required this.onToggleCompleted,
  });

  final RosaryMystery mystery;
  final TextStyle bodyStyle;
  final bool completed;
  final VoidCallback onToggleCompleted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      key: Key('rosary_mystery_${mystery.number}'),
      color: completed ? scheme.primaryContainer.withValues(alpha: 0.45) : null,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${mystery.number}º MISTÉRIO · ${mystery.reference.toUpperCase()}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.primary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        mystery.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: Key('rosary_mystery_check_${mystery.number}'),
                  tooltip: completed ? 'Desmarcar mistério' : 'Marcar rezado',
                  onPressed: onToggleCompleted,
                  icon: Icon(
                    completed
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: completed ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(mystery.meditation, style: bodyStyle),
            const SizedBox(height: 10),
            Text(
              'Fruto: ${mystery.fruit}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.tertiary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHigh.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reze nesta dezena: 1 Pai-Nosso · 10 Ave-Marias · 1 Glória ao Pai',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    RosaryCatalog.fatimaPrayer,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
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

class _PrayerSubBlock extends StatelessWidget {
  const _PrayerSubBlock({
    required this.title,
    required this.text,
    required this.style,
    this.titleColor,
  });

  final String title;
  final String text;
  final TextStyle style;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            color: titleColor ?? theme.colorScheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(text, style: style),
      ],
    );
  }
}
