import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';
import '../../data/models/content_state.dart';
import '../../data/models/search_models.dart';
import '../../data/sources/local_repositories.dart';
import '../../shared/widgets/async_state_views.dart';
import '../../shared/widgets/demo_banner.dart';
import '../../shared/widgets/liturgical_style.dart';
import '../../shared/widgets/site_backdrop.dart';
import '../../shared/widgets/site_footer.dart';
import '../bible/bible_reader_screen.dart';
import '../today/reading_detail_screen.dart';
import '../today/reflection_detail_screen.dart';

/// Busca na Bíblia, na tela Hoje e na Biblioteca (acessada no topo).
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.dependencies,
    required this.settings,
    this.onNavigateToLibraryTab,
  });

  final AppDependencies dependencies;
  final AppSettingsController settings;
  final VoidCallback? onNavigateToLibraryTab;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  SearchScope _scope = SearchScope.all;
  ContentState<List<SearchResult>>? _state;
  Timer? _debounce;
  int _searchId = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// Espera uma pausa na digitação antes de consultar o banco.
  void _scheduleSearch() {
    _debounce?.cancel();
    _searchId++;
    if (_controller.text.trim().isEmpty) {
      _runSearch();
      return;
    }
    setState(() {
      _state = const ContentLoading();
    });
    _debounce = Timer(const Duration(milliseconds: 350), _runSearch);
  }

  Future<void> _runSearch() async {
    _debounce?.cancel();
    final searchId = ++_searchId;
    final query = _controller.text.trim();
    if (query.isEmpty) {
      setState(() {
        _state = null;
      });
      return;
    }
    setState(() {
      _state = const ContentLoading();
    });
    try {
      final results = await widget.dependencies.searchRepository.search(
        query,
        scope: _scope,
      );
      // Descarta a resposta de uma busca que já foi substituída.
      if (!mounted || searchId != _searchId) return;
      if (results.isEmpty) {
        setState(() {
          _state = ContentEmpty(
            title: 'Nenhum resultado encontrado',
            message:
                'Não encontramos correspondências para "$query". Na Bíblia, '
                'escreva as palavras com os acentos.',
          );
        });
        return;
      }
      setState(() {
        _state = ContentData(results);
      });
    } catch (_) {
      if (!mounted || searchId != _searchId) return;
      setState(() {
        _state = const ContentError(
          title: 'Não foi possível buscar',
          message: 'Verifique sua conexão com a internet e tente de novo.',
        );
      });
    }
  }

  Future<void> _openResult(SearchResult result) async {
    switch (result.kind) {
      case SearchResultKind.bibleVerse:
        final catalog = await widget.dependencies.bibleRepository
            .fetchCatalog();
        if (!mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => BibleReaderScreen(
              repository: widget.dependencies.bibleRepository,
              catalog: catalog,
              initialEditionId: result.editionId ?? catalog.editions.first.id,
              bookId: result.bookId ?? 'gn',
              initialChapterNumber: result.chapterNumber ?? 1,
              initialVerseNumber: result.verseNumber,
              audioService: widget.dependencies.audioService,
              settings: widget.settings,
            ),
          ),
        );
      case SearchResultKind.todayReading:
        final day = await widget.dependencies.liturgyRepository.fetchDay(
          DateTime.now(),
        );
        if (!mounted || day == null) return;
        final reading = day.readings.firstWhere(
          (item) => item.id == result.readingId,
          orElse: () => day.readings.first,
        );
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ReadingDetailScreen(
              reading: reading,
              isDemo: day.isDemo,
              demoNotice: day.demoNotice,
              audioService: widget.dependencies.audioService,
              settings: widget.settings,
            ),
          ),
        );
      case SearchResultKind.todayReflection:
        final day = await widget.dependencies.liturgyRepository.fetchDay(
          DateTime.now(),
        );
        if (!mounted || day == null) return;
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ReflectionDetailScreen(
              reflection: day.reflection,
              celebrationTitle: day.celebrationTitle,
              isDemo: day.isReflectionDemo,
              demoNotice: day.reflectionNotice,
              audioService: widget.dependencies.audioService,
              settings: widget.settings,
            ),
          ),
        );
      case SearchResultKind.libraryCollection:
        Navigator.of(context).pop();
        widget.onNavigateToLibraryTab?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Busca')),
      body: SiteBackdrop(
        child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: CustomScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            slivers: [
              SliverToBoxAdapter(child: _buildSearchControls()),
              switch (_state) {
                null => const SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyStateView(
                    icon: Icons.manage_search_outlined,
                    title: 'Digite para pesquisar',
                    message:
                        'A busca percorre a Bíblia, a tela Hoje e a '
                        'Biblioteca informativa.',
                  ),
                ),
                ContentLoading() => const SliverFillRemaining(
                  hasScrollBody: false,
                  child: LoadingStateView(message: 'Pesquisando...'),
                ),
                ContentEmpty(:final title, :final message) =>
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyStateView(
                      icon: Icons.search_off_outlined,
                      title: title,
                      message: message,
                    ),
                  ),
                ContentError(:final title, :final message) =>
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: ErrorStateView(
                      title: title,
                      message: message,
                      onRetry: _runSearch,
                    ),
                  ),
                ContentData(:final data) => _buildResults(data),
              },
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, 20, 16, 20),
                  child: SiteFooter(),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildSearchControls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('search_input_field'),
            controller: _controller,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Palavra ou referência (João 3 ou João 3:16)',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _controller.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Limpar busca',
                      onPressed: () {
                        _controller.clear();
                        _runSearch();
                      },
                      icon: const Icon(Icons.clear),
                    ),
            ),
            onChanged: (_) => _scheduleSearch(),
            onSubmitted: (_) => _runSearch(),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: SearchScope.values.map((scope) {
              return ChoiceChip(
                key: Key('search_scope_${scope.name}'),
                selected: _scope == scope,
                label: Text(scope.label),
                onSelected: (_) {
                  setState(() {
                    _scope = scope;
                  });
                  _runSearch();
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          const DemoBanner(
            title: 'Como pesquisar',
            message:
                'Exemplos: Jo 3,16, Sl 23, pastor, Advento ou Agostinho. A '
                'Bíblia mostra até 50 versículos por busca.',
          ),
        ],
      ),
    );
  }

  Widget _buildResults(List<SearchResult> results) {
    final theme = Theme.of(context);

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      sliver: SliverList.separated(
        itemCount: results.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final item = results[index];
          return Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              key: Key('search_result_${item.id}'),
              leading: LiturgicalIcon(switch (item.kind) {
                SearchResultKind.bibleVerse => Icons.auto_stories_outlined,
                SearchResultKind.todayReading => Icons.menu_book_outlined,
                SearchResultKind.todayReflection => Icons.spa_outlined,
                SearchResultKind.libraryCollection =>
                  Icons.local_library_outlined,
              }),
              title: Text(
                item.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 2),
                  Text(
                    '${item.kind.label} • ${item.subtitle}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.excerpt,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.tertiary,
              ),
              onTap: () => _openResult(item),
            ),
          );
        },
      ),
    );
  }
}
