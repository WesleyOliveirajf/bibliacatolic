import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';
import '../../data/audio/audio_service.dart';
import '../../data/models/content_state.dart';
import '../../data/models/library_models.dart';
import '../../data/repositories/bible_repository.dart';
import '../../data/repositories/library_repository.dart';
import '../../shared/widgets/async_state_views.dart';
import '../../shared/widgets/demo_banner.dart';
import '../../shared/widgets/liturgical_style.dart';
import '../../shared/widgets/site_footer.dart';
import '../bible/external_link_button.dart';
import 'augustine_studies_screen.dart';
import 'catechism_screen.dart';
import 'cic_guide_screen.dart';
import 'downloadable_books_screen.dart';
import 'patristics_screen.dart';
import 'study_center_catalog.dart';
import 'study_center_screens.dart';

/// Tela Biblioteca: exibe catecismos abertos carregados do Supabase (como o
/// Catecismo Maior de São Pio X), referências oficiais e coleções planejadas.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    super.key,
    required this.repository,
    this.bibleRepository,
    this.audioService,
    this.settings,
  });

  final LibraryRepository repository;
  final BibleRepository? bibleRepository;
  final AudioService? audioService;
  final AppSettingsController? settings;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  ContentState<LibraryCatalog> _state = const ContentLoading();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _state = const ContentLoading();
    });
    try {
      final catalog = await widget.repository.fetchCatalog();
      if (!mounted) {
        return;
      }
      if (catalog.collections.isEmpty && catalog.catechisms.isEmpty) {
        setState(() {
          _state = const ContentEmpty(
            title: 'Biblioteca sem obras autorizadas',
            message:
                'Nenhuma coleção está disponível no momento. Na versão pública, '
                'esta aba ficará oculta até haver conteúdo licenciado.',
          );
        });
        return;
      }
      setState(() {
        _state = ContentData(catalog);
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _state = const ContentError(
          title: 'Não foi possível carregar a Biblioteca',
          message:
              'Ocorreu um erro ao consultar o catálogo da Biblioteca. '
              'Tente novamente.',
        );
      });
    }
  }

  void _openCatechism(CatechismEdition edition) {
    final audio = widget.audioService;
    final settings = widget.settings;
    if (audio == null || settings == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CatechismScreen(
          edition: edition,
          repository: widget.repository,
          audioService: audio,
          settings: settings,
        ),
      ),
    );
  }

  void _openCicGuide() {
    final settings = widget.settings;
    if (settings == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CicGuideScreen(settings: settings),
      ),
    );
  }

  void _openPatristics() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const PatristicsScreen(showAppBar: true),
      ),
    );
  }

  void _openAugustineStudies() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AugustineStudiesScreen(
          bibleRepository: widget.bibleRepository,
          audioService: widget.audioService,
          settings: widget.settings,
        ),
      ),
    );
  }

  void _openStudyTrack(StudyTrack track) {
    final settings = widget.settings ?? AppSettingsScope.maybeOf(context);
    if (settings == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudyTrackScreen(
          track: track,
          settings: settings,
          bibleRepository: widget.bibleRepository,
          audioService: widget.audioService,
        ),
      ),
    );
  }

  void _openStudyGlossary() {
    final settings = widget.settings ?? AppSettingsScope.maybeOf(context);
    if (settings == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudyGlossaryScreen(
          settings: settings,
          bibleRepository: widget.bibleRepository,
          audioService: widget.audioService,
        ),
      ),
    );
  }

  void _openStudyFaq() {
    final settings = widget.settings ?? AppSettingsScope.maybeOf(context);
    if (settings == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudyFaqScreen(
          settings: settings,
          bibleRepository: widget.bibleRepository,
          audioService: widget.audioService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return switch (_state) {
      ContentLoading() => const LoadingStateView(
        message: 'Carregando acervo da Biblioteca...',
      ),
      ContentEmpty(:final title, :final message) => EmptyStateView(
        title: title,
        message: message,
      ),
      ContentError(:final title, :final message) => ErrorStateView(
        title: title,
        message: message,
        onRetry: _load,
      ),
      ContentData(:final data) => _LibraryContent(
        catalog: data,
        bibleRepository: widget.bibleRepository,
        settings: widget.settings ?? AppSettingsScope.maybeOf(context),
        onOpenStudyTrack: _openStudyTrack,
        onOpenStudyGlossary: _openStudyGlossary,
        onOpenStudyFaq: _openStudyFaq,
        onOpenCatechism: _openCatechism,
        onOpenCicGuide: _openCicGuide,
        onOpenPatristics: _openPatristics,
        onOpenAugustineStudies: _openAugustineStudies,
      ),
    };
  }
}

class _LibraryContent extends StatelessWidget {
  const _LibraryContent({
    required this.catalog,
    required this.bibleRepository,
    required this.settings,
    required this.onOpenStudyTrack,
    required this.onOpenStudyGlossary,
    required this.onOpenStudyFaq,
    required this.onOpenCatechism,
    required this.onOpenCicGuide,
    required this.onOpenPatristics,
    required this.onOpenAugustineStudies,
  });

  final LibraryCatalog catalog;
  final BibleRepository? bibleRepository;
  final AppSettingsController? settings;
  final ValueChanged<StudyTrack> onOpenStudyTrack;
  final VoidCallback onOpenStudyGlossary;
  final VoidCallback onOpenStudyFaq;
  final void Function(CatechismEdition edition) onOpenCatechism;
  final VoidCallback onOpenCicGuide;
  final VoidCallback onOpenPatristics;
  final VoidCallback onOpenAugustineStudies;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final availableCatechisms = catalog.catechisms
        .where((item) => item.textAvailable)
        .toList();
    final referenceCatechisms = catalog.catechisms
        .where((item) => !item.textAvailable)
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (bibleRepository != null) ...[
            Card(
              child: ListTile(
                leading: const Icon(Icons.download_for_offline_outlined),
                title: const Text('Livros para baixar'),
                subtitle: const Text(
                  'Baixe livros bíblicos para estudar offline.',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        DownloadableBooksScreen(repository: bibleRepository!),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (settings != null) ...[
            _StudyCenterCompactBanner(
              settings: settings!,
              onOpenFirstTrack: () =>
                  onOpenStudyTrack(StudyCenterCatalog.tracks.first),
              onOpenGlossary: onOpenStudyGlossary,
              onOpenFaq: onOpenStudyFaq,
            ),
            const SizedBox(height: 16),
          ],
          if (catalog.isDemo) ...[
            DemoBanner(
              title: 'Biblioteca informativa (sem textos protegidos)',
              message: catalog.demoNotice,
            ),
            const SizedBox(height: 16),
          ],
          if (availableCatechisms.isNotEmpty) ...[
            const LiturgicalHeading('Catecismos disponíveis'),
            const SizedBox(height: 4),
            Text(
              'Textos em domínio público carregados do Supabase, com navegação '
              'por partes e capítulos, busca e leitura em voz alta.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            for (final edition in availableCatechisms)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _AvailableCatechismCard(
                  edition: edition,
                  onOpen: () => onOpenCatechism(edition),
                ),
              ),
            const SizedBox(height: 10),
          ],
          if (referenceCatechisms.isNotEmpty) ...[
            const LiturgicalHeading('Catecismo da Igreja Católica'),
            const SizedBox(height: 10),
            for (final edition in referenceCatechisms)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _ReferenceCatechismCard(
                  edition: edition,
                  onOpenCicGuide: edition.id == 'catecismo-igreja-catolica'
                      ? onOpenCicGuide
                      : null,
                ),
              ),
            const SizedBox(height: 10),
          ],
          if (settings != null) ...[
            _StudyTracksSection(
              settings: settings!,
              onOpenTrack: onOpenStudyTrack,
            ),
            const SizedBox(height: 20),
          ],
          if (catalog.collections.isNotEmpty) ...[
            const LiturgicalHeading('Acervo planejado'),
            const SizedBox(height: 4),
            Text(
              'Cada coleção abaixo ficará disponível somente após verificação '
              'formal de direitos autorais e licenciamento.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            ...catalog.collections.map(
              (collection) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const LiturgicalIcon(Icons.local_library_outlined),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    collection.title,
                                    style: theme.textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    collection.statusLabel,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: collection.isContentAvailable
                                          ? scheme.primary
                                          : scheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          collection.subtitle,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                        const Divider(height: 22),
                        _InfoRow(
                          icon: Icons.layers_outlined,
                          label: 'Escopo previsto',
                          value: collection.plannedScope,
                        ),
                        const SizedBox(height: 8),
                        _InfoRow(
                          icon: Icons.verified_user_outlined,
                          label: 'Licenciamento',
                          value: collection.licenseRequirement,
                        ),
                        if (collection.id == 'agostinho') ...[
                          const SizedBox(height: 14),
                          FilledButton.tonalIcon(
                            key: const Key('library_open_augustine_button'),
                            onPressed: onOpenAugustineStudies,
                            icon: const Icon(Icons.menu_book_outlined),
                            label: const Text(
                              'Abrir estudos de Santo Agostinho',
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          const LiturgicalHeading('Patrística e Patriarcas'),
          const SizedBox(height: 10),
          _PatristicsEntryCard(onOpen: onOpenPatristics),
          const SizedBox(height: 24),
          const SiteFooter(),
        ],
      ),
    );
  }
}

class _AvailableCatechismCard extends StatelessWidget {
  const _AvailableCatechismCard({required this.edition, required this.onOpen});

  final CatechismEdition edition;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final partsCount = edition.topLevelSections.length;

    return Card(
      child: InkWell(
        key: Key('catechism_card_${edition.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const LiturgicalIcon(Icons.menu_book_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(edition.title, style: theme.textTheme.titleLarge),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text(
                                edition.licenseName.isNotEmpty
                                    ? edition.licenseName
                                    : 'Domínio Público',
                                style: theme.textTheme.labelSmall,
                              ),
                            ),
                            Chip(
                              visualDensity: VisualDensity.compact,
                              label: Text(
                                '$partsCount partes • ${edition.sections.length} seções',
                                style: theme.textTheme.labelSmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (edition.notes.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  edition.notes,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    key: Key('open_catechism_${edition.id}'),
                    onPressed: onOpen,
                    icon: const Icon(Icons.auto_stories_outlined),
                    label: const Text('Abrir Catecismo'),
                  ),
                  if (edition.sourceUrl.isNotEmpty)
                    ExternalLinkButton(
                      url: edition.sourceUrl,
                      label: 'Ver fonte',
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReferenceCatechismCard extends StatelessWidget {
  const _ReferenceCatechismCard({required this.edition, this.onOpenCicGuide});

  final CatechismEdition edition;
  final VoidCallback? onOpenCicGuide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: InkWell(
        key: Key('catechism_ref_${edition.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: onOpenCicGuide,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const LiturgicalIcon(Icons.account_balance_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(edition.title, style: theme.textTheme.titleLarge),
                        const SizedBox(height: 4),
                        Text(
                          onOpenCicGuide != null
                              ? 'Temas, parágrafos (§ 1–2865), busca e favoritos'
                              : 'Referência oficial externa',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: onOpenCicGuide != null
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                onOpenCicGuide != null
                    ? 'Consulte o Catecismo por temas e parágrafos, com busca, '
                          'favoritos e acesso rápido à doutrina da Igreja no '
                          'site oficial do Vaticano.'
                    : edition.notes,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (onOpenCicGuide != null)
                    FilledButton.icon(
                      key: const Key('open_cic_guide_button'),
                      onPressed: onOpenCicGuide,
                      icon: const Icon(Icons.menu_book_outlined),
                      label: const Text('Consultar temas e parágrafos'),
                    ),
                  if (edition.sourceUrl.isNotEmpty)
                    ExternalLinkButton(
                      url: edition.sourceUrl,
                      label: 'Abrir no Vaticano',
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PatristicsEntryCard extends StatelessWidget {
  const _PatristicsEntryCard({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: InkWell(
        key: const Key('patristics_entry_card'),
        borderRadius: BorderRadius.circular(12),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const LiturgicalIcon(Icons.history_edu_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Padres da Igreja e Patriarcas',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '22 biografias ilustradas · Séculos I a VIII',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Conheça os Padres Apostólicos, Apologistas, Patriarcas e '
                'Doutores da Igreja, com retratos históricos e um breve '
                'resumo de suas vidas.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                key: const Key('open_patristics_button'),
                onPressed: onOpen,
                icon: const Icon(Icons.groups_outlined),
                label: const Text('Explorar Patrística'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: scheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$label: ',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                TextSpan(
                  text: value,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StudyCenterCompactBanner extends StatelessWidget {
  const _StudyCenterCompactBanner({
    required this.settings,
    required this.onOpenFirstTrack,
    required this.onOpenGlossary,
    required this.onOpenFaq,
  });

  final AppSettingsController settings;
  final VoidCallback onOpenFirstTrack;
  final VoidCallback onOpenGlossary;
  final VoidCallback onOpenFaq;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final allIds = StudyCenterCatalog.allLessonIds;

    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final completedTotal = settings.completedLessonsCount(allIds);
        final totalLessons = allIds.length;

        return Card(
          key: const Key('study_center_hero_card'),
          color: scheme.primaryContainer.withValues(alpha: 0.45),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.school_outlined,
                      size: 18,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Centro de Estudo Bíblico e Católico',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '$completedTotal/$totalLessons lições',
                      key: const Key('study_center_overall_progress'),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    FilledButton.icon(
                      key: const Key('study_hero_start_button'),
                      onPressed: onOpenFirstTrack,
                      icon: const Icon(Icons.play_arrow_rounded, size: 16),
                      label: const Text('Trilhas guiadas (3)'),
                    ),
                    FilledButton.tonalIcon(
                      key: const Key('study_open_glossary_button'),
                      onPressed: onOpenGlossary,
                      icon: const Icon(Icons.menu_book_outlined, size: 16),
                      label: Text(
                        'Dicionário (${StudyCenterCatalog.glossary.length})',
                      ),
                    ),
                    FilledButton.tonalIcon(
                      key: const Key('study_open_faq_button'),
                      onPressed: onOpenFaq,
                      icon: const Icon(Icons.quiz_outlined, size: 16),
                      label: Text(
                        'Perguntas da Fé (${StudyCenterCatalog.faqs.length})',
                      ),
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
}

class _StudyTracksSection extends StatelessWidget {
  const _StudyTracksSection({
    required this.settings,
    required this.onOpenTrack,
  });

  final AppSettingsController settings;
  final ValueChanged<StudyTrack> onOpenTrack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const LiturgicalHeading('Trilhas de Estudo Guiadas'),
            const SizedBox(height: 4),
            Text(
              'Escolha uma trilha passo a passo com passagens bíblicas '
              'clicáveis, áudio, mini-revisão e progresso salvo.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 820;
                if (!wide) {
                  return Column(
                    children: [
                      for (final track in StudyCenterCatalog.tracks) ...[
                        _StudyTrackCard(
                          track: track,
                          completed: settings.completedLessonsCount(
                            track.lessonIds,
                          ),
                          expandHeight: false,
                          onOpen: () => onOpenTrack(track),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ],
                  );
                }
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (
                        var i = 0;
                        i < StudyCenterCatalog.tracks.length;
                        i++
                      ) ...[
                        if (i > 0) const SizedBox(width: 12),
                        Expanded(
                          child: _StudyTrackCard(
                            track: StudyCenterCatalog.tracks[i],
                            completed: settings.completedLessonsCount(
                              StudyCenterCatalog.tracks[i].lessonIds,
                            ),
                            expandHeight: true,
                            onOpen: () =>
                                onOpenTrack(StudyCenterCatalog.tracks[i]),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}

class _StudyTrackCard extends StatelessWidget {
  const _StudyTrackCard({
    required this.track,
    required this.completed,
    required this.expandHeight,
    required this.onOpen,
  });

  final StudyTrack track;
  final int completed;
  final bool expandHeight;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final total = track.lessons.length;
    final progress = total == 0 ? 0.0 : completed / total;

    return Card(
      key: Key('study_track_card_${track.id}'),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: expandHeight ? MainAxisSize.max : MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      track.level.label,
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      '$total lições • ~${track.estimatedMinutes} min',
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                track.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                track.subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              if (expandHeight) const Spacer(),
              const SizedBox(height: 12),
              Text(
                '$completed de $total concluídas',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(value: progress, minHeight: 5),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                key: Key('study_track_open_${track.id}'),
                onPressed: onOpen,
                icon: Icon(
                  completed == 0
                      ? Icons.play_arrow_rounded
                      : Icons.auto_stories_outlined,
                  size: 18,
                ),
                label: Text(
                  completed == 0
                      ? 'Começar trilha'
                      : completed == total
                      ? 'Revisar trilha'
                      : 'Continuar',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
