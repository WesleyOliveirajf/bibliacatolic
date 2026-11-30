import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';
import '../../app/app_theme.dart';
import '../../data/audio/audio_service.dart';
import '../../data/models/library_models.dart';
import '../../data/repositories/library_repository.dart';
import '../../shared/widgets/async_state_views.dart';
import '../../shared/widgets/audio_control_card.dart';
import '../../shared/widgets/font_size_controls.dart';
import '../../shared/widgets/liturgical_style.dart';
import '../bible/external_link_button.dart';

/// Tela de navegação por Partes, Capítulos e busca do Catecismo.
class CatechismScreen extends StatefulWidget {
  const CatechismScreen({
    super.key,
    required this.edition,
    required this.repository,
    required this.audioService,
    required this.settings,
  });

  final CatechismEdition edition;
  final LibraryRepository repository;
  final AudioService audioService;
  final AppSettingsController settings;

  @override
  State<CatechismScreen> createState() => _CatechismScreenState();
}

class _CatechismScreenState extends State<CatechismScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String _query = '';
  bool _searching = false;
  String? _searchError;
  List<CatechismEntry> _searchResults = const [];
  int _searchGeneration = 0;

  /// Lista linear apenas das seções que possuem perguntas/respostas para
  /// navegação Anterior/Próximo no leitor.
  late final List<CatechismSection> _readableSections = _buildReadableSections(
    widget.edition,
  );

  static List<CatechismSection> _buildReadableSections(
    CatechismEdition edition,
  ) {
    final readable = <CatechismSection>[];
    for (final part in edition.topLevelSections) {
      final children = edition.childrenOf(part.sectionCode);
      if (children.isEmpty) {
        readable.add(part);
      } else {
        readable.addAll(children);
      }
    }
    return readable;
  }

  CatechismSection? _findSection(String code) {
    for (final section in widget.edition.sections) {
      if (section.sectionCode == code) return section;
    }
    return null;
  }

  CatechismSection? _findParent(CatechismSection section) {
    final parentCode = section.parentSectionCode;
    if (parentCode == null) return null;
    return _findSection(parentCode);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _query = '';
        _searching = false;
        _searchError = null;
        _searchResults = const [];
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 280), () {
      _runSearch(trimmed);
    });
  }

  Future<void> _runSearch(String term) async {
    final generation = ++_searchGeneration;
    setState(() {
      _query = term;
      _searching = true;
      _searchError = null;
    });
    try {
      final hits = await widget.repository.searchCatechism(
        editionId: widget.edition.id,
        query: term,
      );
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _searching = false;
        _searchResults = hits;
      });
    } catch (_) {
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _searching = false;
        _searchError =
            'Não foi possível pesquisar no catecismo agora. Verifique sua '
            'conexão e tente novamente.';
      });
    }
  }

  void _openSection(CatechismSection section, {int? highlightEntryNumber}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CatechismReaderScreen(
          edition: widget.edition,
          section: section,
          parentSection: _findParent(section),
          readableSections: _readableSections,
          repository: widget.repository,
          audioService: widget.audioService,
          settings: widget.settings,
          highlightEntryNumber: highlightEntryNumber,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final topSections = widget.edition.topLevelSections;

    return Scaffold(
      appBar: AppBar(title: Text(widget.edition.title)),
      body: LiturgicalPage(
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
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
                            Text(
                              widget.edition.title,
                              style: theme.textTheme.titleLarge,
                            ),
                            if (widget.edition.sourceVersion.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                widget.edition.sourceVersion,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (widget.edition.attribution.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      widget.edition.attribution,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (widget.edition.sourceUrl.isNotEmpty ||
                      widget.edition.licenseUrl.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (widget.edition.sourceUrl.isNotEmpty)
                          ExternalLinkButton(
                            url: widget.edition.sourceUrl,
                            label: 'Fonte original',
                          ),
                        if (widget.edition.licenseUrl.isNotEmpty)
                          ExternalLinkButton(
                            url: widget.edition.licenseUrl,
                            label: widget.edition.licenseName.isNotEmpty
                                ? widget.edition.licenseName
                                : 'Licença',
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('catechism_search_field'),
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onChanged: _onSearchChanged,
            onSubmitted: (value) {
              _debounce?.cancel();
              if (value.trim().isNotEmpty) _runSearch(value.trim());
            },
            decoration: InputDecoration(
              hintText: 'Buscar por palavra (ex.: Eucaristia) ou nº (ex.: 18)',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isNotEmpty || _query.isNotEmpty
                  ? IconButton(
                      tooltip: 'Limpar busca',
                      onPressed: () {
                        _searchController.clear();
                        _onSearchChanged('');
                      },
                      icon: const Icon(Icons.close_rounded),
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              filled: true,
            ),
          ),
          const SizedBox(height: 16),
          if (_query.isNotEmpty)
            _buildSearchResults(theme, scheme)
          else ...[
            const LiturgicalHeading('Partes e capítulos'),
            const SizedBox(height: 10),
            for (final part in topSections)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _PartCard(
                  part: part,
                  chapters: widget.edition.childrenOf(part.sectionCode),
                  onOpenSection: _openSection,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildSearchResults(ThemeData theme, ColorScheme scheme) {
    if (_searching) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: LoadingStateView(message: 'Pesquisando no catecismo...'),
      );
    }
    if (_searchError != null) {
      return ErrorStateView(
        title: 'Erro na busca',
        message: _searchError!,
        onRetry: () => _runSearch(_query),
      );
    }
    if (_searchResults.isEmpty) {
      return EmptyStateView(
        title: 'Nenhuma pergunta encontrada',
        message:
            'Nenhum resultado para "$_query". Tente outro termo ou um número '
            'de pergunta (1 a 994).',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LiturgicalHeading(
          'Resultados (${_searchResults.length}${_searchResults.length == 50 ? '+' : ''})',
        ),
        const SizedBox(height: 10),
        for (final entry in _searchResults)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: InkWell(
                key: Key('catechism_hit_${entry.entryNumber}'),
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  final sec = _findSection(entry.sectionCode);
                  if (sec != null) {
                    _openSection(sec, highlightEntryNumber: entry.entryNumber);
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Chip(
                            visualDensity: VisualDensity.compact,
                            label: Text('Pergunta ${entry.entryNumber}'),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _findSection(entry.sectionCode)?.title ?? '',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (entry.isQuestionAnswer) ...[
                        const SizedBox(height: 8),
                        Text(
                          entry.questionText!,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        entry.bodyText,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _PartCard extends StatelessWidget {
  const _PartCard({
    required this.part,
    required this.chapters,
    required this.onOpenSection,
  });

  final CatechismSection part;
  final List<CatechismSection> chapters;
  final void Function(CatechismSection section) onOpenSection;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // Seção folha sem subcapítulos (ex.: Lição Preliminar).
    if (chapters.isEmpty) {
      return Card(
        child: ListTile(
          key: Key('catechism_section_${part.sectionCode}'),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 8,
          ),
          leading: const LiturgicalIcon(Icons.auto_stories_outlined),
          title: Text(part.title, style: theme.textTheme.titleMedium),
          subtitle: part.subtitle.isNotEmpty
              ? Text(
                  part.subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                )
              : null,
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => onOpenSection(part),
        ),
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: Key('catechism_part_${part.sectionCode}'),
        initiallyExpanded: part.sectionCode == 'parte-1',
        tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        leading: const LiturgicalIcon(Icons.bookmarks_outlined),
        title: Text(part.title, style: theme.textTheme.titleMedium),
        subtitle: Text(
          part.subtitle.isNotEmpty
              ? '${part.subtitle} • ${chapters.length} capítulos'
              : '${chapters.length} capítulos',
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        children: [
          const Divider(height: 1),
          for (final chapter in chapters)
            ListTile(
              key: Key('catechism_section_${chapter.sectionCode}'),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 2,
              ),
              title: Text(chapter.title, style: theme.textTheme.bodyMedium),
              trailing: const Icon(Icons.chevron_right_rounded, size: 20),
              onTap: () => onOpenSection(chapter),
            ),
        ],
      ),
    );
  }
}

/// Tela de leitura e áudio de um capítulo/seção do Catecismo.
class CatechismReaderScreen extends StatefulWidget {
  const CatechismReaderScreen({
    super.key,
    required this.edition,
    required this.section,
    required this.readableSections,
    required this.repository,
    required this.audioService,
    required this.settings,
    this.parentSection,
    this.highlightEntryNumber,
  });

  final CatechismEdition edition;
  final CatechismSection section;
  final CatechismSection? parentSection;
  final List<CatechismSection> readableSections;
  final LibraryRepository repository;
  final AudioService audioService;
  final AppSettingsController settings;
  final int? highlightEntryNumber;

  @override
  State<CatechismReaderScreen> createState() => _CatechismReaderScreenState();
}

class _CatechismReaderScreenState extends State<CatechismReaderScreen> {
  late CatechismSection _section;
  CatechismSection? _parentSection;
  int? _highlightNumber;
  late Future<List<CatechismEntry>> _entriesFuture;
  final GlobalKey _highlightedKey = GlobalKey();
  bool _scrolledToHighlight = false;

  @override
  void initState() {
    super.initState();
    _section = widget.section;
    _parentSection = widget.parentSection;
    _highlightNumber = widget.highlightEntryNumber;
    _loadEntries();
  }

  void _loadEntries() {
    _scrolledToHighlight = false;
    _entriesFuture = widget.repository.fetchCatechismEntries(
      editionId: widget.edition.id,
      sectionCode: _section.sectionCode,
    );
  }

  int get _currentIndex => widget.readableSections.indexWhere(
    (item) => item.sectionCode == _section.sectionCode,
  );

  void _goToSection(CatechismSection next) {
    CatechismSection? parent;
    if (next.parentSectionCode != null) {
      for (final sec in widget.edition.sections) {
        if (sec.sectionCode == next.parentSectionCode) {
          parent = sec;
          break;
        }
      }
    }
    setState(() {
      _section = next;
      _parentSection = parent;
      _highlightNumber = null;
      _loadEntries();
    });
  }

  void _scrollToHighlightIfNeeded() {
    if (_scrolledToHighlight || _highlightNumber == null) return;
    _scrolledToHighlight = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _highlightedKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 300),
          alignment: 0.15,
        );
      }
    });
  }

  List<AudioSegment> _buildAudioSegments(List<CatechismEntry> entries) {
    return [
      for (final entry in entries)
        AudioSegment(
          id: '${widget.edition.id}_${entry.entryNumber}',
          label: 'Pergunta ${entry.entryNumber}',
          text: entry.isQuestionAnswer
              ? 'Pergunta ${entry.entryNumber}. ${entry.questionText} ${entry.bodyText}'
              : entry.bodyText,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final idx = _currentIndex;
    final previous = idx > 0 ? widget.readableSections[idx - 1] : null;
    final next = idx >= 0 && idx + 1 < widget.readableSections.length
        ? widget.readableSections[idx + 1]
        : null;

    return Scaffold(
      appBar: AppBar(title: Text(_section.title)),
      body: ListenableBuilder(
        listenable: widget.settings,
        builder: (context, _) {
          return FutureBuilder<List<CatechismEntry>>(
            future: _entriesFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingStateView(
                  message: 'Carregando perguntas e respostas...',
                );
              }
              if (snapshot.hasError) {
                return ErrorStateView(
                  title: 'Não foi possível carregar este capítulo',
                  message:
                      'Falha ao consultar o catecismo no Supabase. Verifique '
                      'sua conexão e tente novamente.',
                  onRetry: () => setState(_loadEntries),
                );
              }
              final entries = snapshot.data ?? const [];
              if (entries.isEmpty) {
                return const EmptyStateView(
                  title: 'Capítulo sem entradas',
                  message: 'Nenhuma pergunta foi encontrada nesta seção.',
                );
              }

              if (entries.isNotEmpty &&
                  _highlightNumber != entries.first.entryNumber) {
                _scrollToHighlightIfNeeded();
              }

              return LiturgicalPage(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (_parentSection != null)
                              Text(
                                '${_parentSection!.title} • ${_parentSection!.subtitle}',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            const SizedBox(height: 2),
                            Text(
                              _section.title,
                              style: theme.textTheme.headlineSmall,
                            ),
                            if (_section.subtitle.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                _section.subtitle,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FontSizeControls(settings: widget.settings),
                  const SizedBox(height: 12),
                  AudioControlCard(
                    key: ValueKey('${widget.edition.id}_${_section.sectionCode}'),
                    audioService: widget.audioService,
                    settings: widget.settings,
                    contentId: '${widget.edition.id}_${_section.sectionCode}',
                    contentTitle: _section.title,
                    segments: _buildAudioSegments(entries),
                  ),
                  const SizedBox(height: 16),
                  for (final entry in entries)
                    Padding(
                      key: entry.entryNumber == _highlightNumber
                          ? _highlightedKey
                          : null,
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Card(
                        color: entry.entryNumber == _highlightNumber
                            ? scheme.primaryContainer.withValues(alpha: 0.45)
                            : null,
                        child: Padding(
                          key: Key('catechism_entry_${entry.entryNumber}'),
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (entry.isQuestionAnswer) ...[
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${entry.entryNumber}) ${entry.questionText}',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              color: scheme.primary,
                                              fontWeight: FontWeight.w700,
                                              height: 1.35,
                                            ),
                                      ),
                                    ),
                                    IconButton(
                                      key: Key(
                                        'catechism_entry_fav_${entry.entryNumber}',
                                      ),
                                      tooltip:
                                          widget.settings
                                              .isCatechismEntryFavorite(
                                                entry.entryNumber,
                                              )
                                          ? 'Remover dos favoritos'
                                          : 'Favoritar pergunta',
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => widget.settings
                                          .toggleCatechismEntryFavorite(
                                            entry.entryNumber,
                                          ),
                                      icon: Icon(
                                        widget.settings
                                                .isCatechismEntryFavorite(
                                                  entry.entryNumber,
                                                )
                                            ? Icons.star
                                            : Icons.star_border,
                                        color:
                                            widget.settings
                                                .isCatechismEntryFavorite(
                                                  entry.entryNumber,
                                                )
                                            ? scheme.primary
                                            : scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                              ] else ...[
                                Text(
                                  '§ ${entry.entryNumber}',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                              ],
                              SelectableText(
                                entry.bodyText,
                                style: AppTheme.readingStyle(
                                  context,
                                  widget.settings.fontSize,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: previous != null
                              ? () => _goToSection(previous)
                              : null,
                          icon: const Icon(Icons.arrow_back_rounded),
                          label: const Text('Capítulo anterior'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: next != null
                              ? () => _goToSection(next)
                              : null,
                          icon: const Icon(Icons.arrow_forward_rounded),
                          label: const Text('Próximo capítulo'),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
