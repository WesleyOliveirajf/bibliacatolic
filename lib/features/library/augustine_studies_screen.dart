import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';
import '../../app/app_theme.dart';
import '../../data/audio/audio_service.dart';
import '../../data/repositories/bible_repository.dart';
import '../../data/sources/search_text.dart';
import '../../shared/widgets/audio_control_card.dart';
import '../../shared/widgets/liturgical_style.dart';
import '../bible/bible_reference_navigator.dart';
import 'augustine_studies.dart';

/// Tela de estudos sobre as principais obras de Santo Agostinho,
/// acessível a partir da aba Biblioteca.
class AugustineStudiesScreen extends StatefulWidget {
  const AugustineStudiesScreen({
    super.key,
    this.bibleRepository,
    this.audioService,
    this.settings,
  });

  final BibleRepository? bibleRepository;
  final AudioService? audioService;
  final AppSettingsController? settings;

  @override
  State<AugustineStudiesScreen> createState() => _AugustineStudiesScreenState();
}

class _AugustineStudiesScreenState extends State<AugustineStudiesScreen> {
  String _query = '';
  AugustineCategory? _selectedCategory;

  Future<void> _openStudy(AugustineStudy study) async {
    final filterCategory = await Navigator.of(context).push<AugustineCategory?>(
      MaterialPageRoute<AugustineCategory?>(
        builder: (_) => _AugustineStudyDetailScreen(
          study: study,
          bibleRepository: widget.bibleRepository,
          audioService: widget.audioService,
          settings: widget.settings,
        ),
      ),
    );
    if (filterCategory != null && mounted) {
      setState(() {
        _query = '';
        _selectedCategory = filterCategory;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final normalizedQuery = normalizeForSearch(_query);
    final results = AugustineStudiesCatalog.studies
        .where((study) {
          if (_selectedCategory != null &&
              study.category != _selectedCategory) {
            return false;
          }
          if (normalizedQuery.isEmpty) return true;
          return study.matches(normalizedQuery);
        })
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(title: const Text('Estudos de Santo Agostinho')),
      body: LiturgicalPage(
        children: [
          _AugustineIntroHero(),
          const SizedBox(height: 16),
          TextField(
            key: const Key('augustine_search'),
            onChanged: (value) => setState(() => _query = value),
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              labelText: 'Buscar obra ou tema',
              hintText: 'Ex.: Confissões, Trindade, graça, Salmos',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                key: const Key('augustine_filter_all'),
                label: const Text('Todos os estudos'),
                selected: _selectedCategory == null,
                onSelected: (_) => setState(() => _selectedCategory = null),
              ),
              for (final category in AugustineCategory.values)
                ChoiceChip(
                  key: Key('augustine_filter_${category.name}'),
                  label: Text(category.label),
                  selected: _selectedCategory == category,
                  onSelected: (_) => setState(() {
                    _selectedCategory = _selectedCategory == category
                        ? null
                        : category;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 16),
          LiturgicalHeading(
            'Principais obras (${results.length} de ${AugustineStudiesCatalog.studies.length})',
          ),
          const SizedBox(height: 12),
          if (results.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nenhum estudo encontrado',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tente buscar por outro termo ou limpe o filtro de categoria.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            for (final study in results)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _AugustineStudyCard(
                  study: study,
                  onOpen: () => _openStudy(study),
                ),
              ),
        ],
      ),
    );
  }
}

class _AugustineIntroHero extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dpr = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.0);

    return RepaintBoundary(
      child: Card(
        color: colors.tertiaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.asset(
                  AugustineStudiesCatalog.portraitAsset,
                  key: const Key('augustine_portrait_image'),
                  width: 82,
                  height: 104,
                  cacheWidth: (82 * dpr).round(),
                  filterQuality: FilterQuality.medium,
                  gaplessPlayback: true,
                  fit: BoxFit.cover,
                  alignment: const Alignment(0, -0.35),
                  semanticLabel: 'Retrato de Santo Agostinho de Hipona',
                  errorBuilder: (_, _, _) => Container(
                    width: 82,
                    height: 104,
                    color: colors.surfaceContainerHigh,
                    child: const Icon(Icons.menu_book_outlined, size: 32),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DOUTOR DA GRAÇA · BISPO DE HIPONA (354–430)',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onTertiaryContainer,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Principais estudos de Santo Agostinho',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: colors.onTertiaryContainer,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Guia de estudo com estrutura das obras, síntese teológica, '
                      'referências bíblicas e trechos clássicos traduzidos do '
                      'original latino em domínio público.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onTertiaryContainer.withValues(
                          alpha: 0.9,
                        ),
                        height: 1.45,
                      ),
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

class _AugustineStudyCard extends StatelessWidget {
  const _AugustineStudyCard({required this.study, required this.onOpen});

  final AugustineStudy study;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return RepaintBoundary(
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('augustine_study_${study.id}'),
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const LiturgicalIcon(Icons.auto_stories_outlined),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            study.title,
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${study.latinTitle} · ${study.period}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colors.primary,
                              fontStyle: FontStyle.italic,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: colors.tertiary,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  study.summary,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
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
                        study.category.label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    for (final themeLabel in study.keyThemes.take(2))
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHigh,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          themeLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AugustineStudyDetailScreen extends StatelessWidget {
  const _AugustineStudyDetailScreen({
    required this.study,
    this.bibleRepository,
    this.audioService,
    this.settings,
  });

  final AugustineStudy study;
  final BibleRepository? bibleRepository;
  final AudioService? audioService;
  final AppSettingsController? settings;

  void _showThemeSheet(
    BuildContext context,
    int index,
    AppSettingsController? activeSettings,
  ) {
    final themeTitle = study.keyThemes[index];
    final detail = study.themeDetail(index);
    final ref = detail.scriptureRef;
    final parentContext = context;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        final colors = theme.colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'TEMA CENTRAL · ${study.title.toUpperCase()}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 6),
                Text(themeTitle, style: theme.textTheme.titleLarge),
                const SizedBox(height: 10),
                Text(
                  detail.explanation,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (ref != null &&
                        bibleRepository != null &&
                        audioService != null &&
                        activeSettings != null)
                      FilledButton.icon(
                        key: Key('augustine_theme_open_bible_$ref'),
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          openBibleReference(
                            context: parentContext,
                            reference: ref,
                            bibleRepository: bibleRepository!,
                            audioService: audioService!,
                            settings: activeSettings,
                          );
                        },
                        icon: const Icon(Icons.menu_book_outlined),
                        label: Text('Abrir $ref na Bíblia'),
                      ),
                    OutlinedButton.icon(
                      key: const Key('augustine_theme_filter_category'),
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        Navigator.of(parentContext).pop(study.category);
                      },
                      icon: const Icon(Icons.filter_list_rounded),
                      label: Text('Ver estudos de ${study.category.label}'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final activeSettings = settings ?? AppSettingsScope.maybeOf(context);
    final fontSize =
        activeSettings?.fontSize ?? AppSettingsController.defaultFontSize;
    final bodyStyle = AppTheme.readingStyle(context, fontSize);

    final segments = [
      for (var i = 0; i < study.audioSegments.length; i++)
        AudioSegment(
          id: 'augustine_${study.id}_$i',
          label: i == 0 ? study.title : 'Parte ${i + 1}',
          text: study.audioSegments[i],
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(study.title)),
      body: LiturgicalPage(
        children: [
          Card(
            color: colors.tertiaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${study.category.label.toUpperCase()} · ${study.period.toUpperCase()}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onTertiaryContainer,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    study.title,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: colors.onTertiaryContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    study.latinTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colors.onTertiaryContainer.withValues(alpha: 0.85),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    study.summary,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onTertiaryContainer,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (audioService != null && activeSettings != null) ...[
            const SizedBox(height: 14),
            AudioControlCard(
              audioService: audioService!,
              settings: activeSettings,
              contentId: 'augustine_study_${study.id}',
              contentTitle: 'Santo Agostinho · ${study.title}',
              segments: segments,
            ),
          ],
          const SizedBox(height: 18),
          Card(
            color: colors.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.format_quote_rounded,
                        color: colors.onSecondaryContainer,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Citação clássica (domínio público)',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.onSecondaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '“${study.classicQuote}”',
                    style: bodyStyle.copyWith(
                      color: colors.onSecondaryContainer,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '— Santo Agostinho, ${study.quoteReference}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSecondaryContainer.withValues(
                        alpha: 0.85,
                      ),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 22),
          const LiturgicalHeading('Estudo e síntese'),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < study.studyParagraphs.length; i++) ...[
                    if (i > 0) const SizedBox(height: 14),
                    Text(study.studyParagraphs[i], style: bodyStyle),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const LiturgicalHeading('Estrutura da obra'),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < study.structure.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.bookmark_outline_rounded,
                          size: 18,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            study.structure[i],
                            style: theme.textTheme.bodyMedium?.copyWith(
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const LiturgicalHeading('Temas centrais e Escritura'),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Temas centrais (clique para explorar)',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < study.keyThemes.length; i++)
                        ActionChip(
                          key: Key('augustine_theme_${study.id}_$i'),
                          avatar: Icon(
                            Icons.lightbulb_outline_rounded,
                            size: 16,
                            color: colors.primary,
                          ),
                          label: Text(study.keyThemes[i]),
                          onPressed: () =>
                              _showThemeSheet(context, i, activeSettings),
                        ),
                    ],
                  ),
                  const Divider(height: 24),
                  Text(
                    'Referências bíblicas ligadas ao estudo (clique para abrir na Bíblia)',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final ref in study.scriptureRefs)
                        ActionChip(
                          key: Key('augustine_bible_ref_$ref'),
                          avatar: Icon(
                            Icons.menu_book_outlined,
                            size: 16,
                            color: colors.onPrimaryContainer,
                          ),
                          backgroundColor: colors.primaryContainer,
                          side: BorderSide.none,
                          label: Text(
                            ref,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colors.onPrimaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed:
                              bibleRepository != null &&
                                  audioService != null &&
                                  activeSettings != null
                              ? () => openBibleReference(
                                  context: context,
                                  reference: ref,
                                  bibleRepository: bibleRepository!,
                                  audioService: audioService!,
                                  settings: activeSettings,
                                )
                              : null,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.volunteer_activism_outlined,
                        color: colors.tertiary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Para meditação e estudo',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    study.reflectionQuestion,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
