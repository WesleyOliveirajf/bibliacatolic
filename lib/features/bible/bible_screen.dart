import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';
import '../../data/audio/audio_service.dart';
import '../../data/models/bible_models.dart';
import '../../data/models/content_state.dart';
import '../../data/repositories/bible_repository.dart';
import '../../shared/widgets/async_state_views.dart';
import '../../shared/widgets/demo_banner.dart';
import '../../shared/widgets/liturgical_style.dart';
import '../../shared/widgets/site_footer.dart';
import 'bible_chapters_screen.dart';
import 'bible_passage_picker.dart';
import 'bible_reader_screen.dart';
import 'external_link_button.dart';

/// Tela principal da Bíblia: Seletor de edição -> lista de livros.
class BibleScreen extends StatefulWidget {
  const BibleScreen({
    super.key,
    required this.repository,
    required this.settings,
    required this.audioService,
  });

  final BibleRepository repository;
  final AppSettingsController settings;
  final AudioService audioService;

  @override
  State<BibleScreen> createState() => _BibleScreenState();
}

class _BibleScreenState extends State<BibleScreen> {
  ContentState<BibleCatalog> _state = const ContentLoading();
  String? _selectedEditionId;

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
      if (catalog.editions.isEmpty) {
        setState(() {
          _state = const ContentEmpty(
            title: 'Nenhuma edição bíblica cadastrada',
            message: 'Não há edições disponíveis no catálogo.',
          );
        });
        return;
      }
      setState(() {
        _selectedEditionId ??= catalog.editions.first.id;
        _state = ContentData(catalog);
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _state = const ContentError(
          title: 'Erro ao carregar catálogo bíblico',
          message:
              'Não foi possível carregar as Bíblias. Verifique sua conexão e '
              'tente novamente.',
        );
      });
    }
  }

  BibleEdition _resolveSelectedEdition(BibleCatalog catalog) {
    return catalog.editions.firstWhere(
      (edition) => edition.id == _selectedEditionId,
      orElse: () => catalog.editions.first,
    );
  }

  void _openBook(BibleCatalog catalog, BibleEdition edition, BibleBook book) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BibleChaptersScreen(
          repository: widget.repository,
          catalog: catalog,
          edition: edition,
          book: book,
          settings: widget.settings,
          audioService: widget.audioService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return switch (_state) {
      ContentLoading() => const LoadingStateView(
        message: 'Carregando as Bíblias...',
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
      ContentData(:final data) => _buildCatalog(data),
    };
  }

  Widget _buildCatalog(BibleCatalog catalog) {
    final selectedEdition = _resolveSelectedEdition(catalog);
    return _BibleCatalogView(
      catalog: catalog,
      selectedEdition: selectedEdition,
      onSelectEdition: (editionId) {
        setState(() {
          _selectedEditionId = editionId;
        });
      },
      onSelectBook: (book) => _openBook(catalog, selectedEdition, book),
      passagePicker: BiblePassagePicker(
        key: ValueKey(selectedEdition.id),
        repository: widget.repository,
        edition: selectedEdition,
        onOpen: (book, chapter, verse) => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => BibleReaderScreen(
              repository: widget.repository,
              catalog: catalog,
              initialEditionId: selectedEdition.id,
              bookId: book.id,
              initialBookName: book.name,
              initialChapterNumber: chapter,
              initialVerseNumber: verse,
              settings: widget.settings,
              audioService: widget.audioService,
            ),
          ),
        ),
      ),
    );
  }
}

class _BibleCatalogView extends StatelessWidget {
  const _BibleCatalogView({
    required this.catalog,
    required this.selectedEdition,
    required this.onSelectEdition,
    required this.onSelectBook,
    required this.passagePicker,
  });

  final BibleCatalog catalog;
  final BibleEdition selectedEdition;
  final ValueChanged<String> onSelectEdition;
  final ValueChanged<BibleBook> onSelectBook;
  final Widget passagePicker;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        if (catalog.isDemo) ...[
          DemoBanner(
            title: 'Catálogo bíblico de demonstração',
            message: catalog.demoNotice,
          ),
          const SizedBox(height: 16),
        ],
        const LiturgicalHeading('Edições bíblicas'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: catalog.editions.map((edition) {
            final isSelected = edition.id == selectedEdition.id;
            return ChoiceChip(
              key: Key('bible_edition_${edition.id}'),
              label: Text(edition.shortName),
              selected: isSelected,
              onSelected: (_) => onSelectEdition(edition.id),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      selectedEdition.name,
                      style: theme.textTheme.titleLarge,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        selectedEdition.bookCountLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onPrimaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  selectedEdition.description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  selectedEdition.licenseNote,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (selectedEdition.textAvailable &&
                    selectedEdition.licenseUrl.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ExternalLinkButton(
                    url: selectedEdition.licenseUrl,
                    label: 'Ver licença',
                  ),
                ],
              ],
            ),
          ),
        ),
        if (selectedEdition.textAvailable &&
            selectedEdition.books.any((book) => book.chapters.isNotEmpty)) ...[
          const SizedBox(height: 20),
          passagePicker,
        ],
        const SizedBox(height: 20),
        LiturgicalHeading(catalog.isDemo ? 'Livros na demonstração' : 'Livros'),
        const SizedBox(height: 8),
        if (!selectedEdition.textAvailable || selectedEdition.books.isEmpty)
          Card(
            key: const Key('bible_edition_unavailable_card'),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.schedule_outlined, color: scheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          catalog.isDemo
                              ? 'Edição prevista sem texto real nesta etapa'
                              : 'Leitura não disponível neste site',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    catalog.isDemo
                        ? 'A estrutura já prevê ${selectedEdition.name}, mas '
                              'nenhuma carga de texto real foi incluída neste '
                              'template local. Selecione o Cânon Católico '
                              '(Demo) ou o Cânon Protestante (Demo) para '
                              'testar a leitura de capítulos.'
                        : 'Você pode consultar ${selectedEdition.name} na '
                              'fonte indicada.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                  if (selectedEdition.sourceUrl.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ExternalLinkButton(
                      url: selectedEdition.sourceUrl,
                      label: 'Abrir fonte externa',
                    ),
                  ],
                ],
              ),
            ),
          )
        else
          ...selectedEdition.books.map(
            (book) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: Key('bible_book_${selectedEdition.id}_${book.id}'),
                  onTap: () => onSelectBook(book),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: scheme.tertiaryContainer,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(24),
                              bottom: Radius.circular(9),
                            ),
                          ),
                          child: Text(
                            book.abbreviation,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: scheme.onTertiaryContainer,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                book.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    '${book.testament} • ${book.chapters.length} '
                                    '${book.chapters.length == 1 ? 'capítulo' : 'capítulos'}'
                                    '${catalog.isDemo ? ' de exemplo' : ''}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  if (book.isDeuterocanonical)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: scheme.secondaryContainer,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        'Deuterocanônico',
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color:
                                                  scheme.onSecondaryContainer,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, color: scheme.tertiary),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 24),
        const SiteFooter(),
      ],
    );
  }
}
