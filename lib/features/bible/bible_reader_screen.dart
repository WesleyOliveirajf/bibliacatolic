import 'package:material_ui/material_ui.dart';

import '../../app/app_settings.dart';
import '../../app/app_theme.dart';
import '../../data/audio/audio_service.dart';
import '../../data/models/bible_models.dart';
import '../../data/repositories/bible_repository.dart';
import '../../shared/widgets/async_state_views.dart';
import '../../shared/widgets/audio_control_card.dart';
import '../../shared/widgets/demo_banner.dart';
import '../../shared/widgets/font_size_controls.dart';
import '../../shared/widgets/liturgical_style.dart';
import 'external_link_button.dart';

/// Leitor bíblico: permite alternar edição preservando a posição
/// (com aviso neutro quando um livro não existe no cânon escolhido), navegar
/// entre capítulos e ajustar o tamanho da fonte.
class BibleReaderScreen extends StatefulWidget {
  const BibleReaderScreen({
    super.key,
    required this.repository,
    required this.catalog,
    required this.initialEditionId,
    required this.bookId,
    this.initialBookName,
    required this.initialChapterNumber,
    this.initialVerseNumber,
    required this.settings,
    required this.audioService,
  });

  final BibleRepository repository;
  final BibleCatalog catalog;
  final String initialEditionId;
  final String bookId;
  final String? initialBookName;
  final int initialChapterNumber;
  final int? initialVerseNumber;
  final AppSettingsController settings;
  final AudioService audioService;

  @override
  State<BibleReaderScreen> createState() => _BibleReaderScreenState();
}

class _BibleReaderScreenState extends State<BibleReaderScreen> {
  late String _selectedEditionId;
  late int _selectedChapterNumber;
  late final String _initialBookName;
  final _verseAnchor = GlobalKey();
  int? _selectedVerseNumber;
  bool _verseJumpScheduled = false;
  String? _requestKey;
  Future<BibleChapter>? _chapterRequest;

  @override
  void initState() {
    super.initState();
    _selectedEditionId = widget.initialEditionId;
    _selectedChapterNumber = widget.initialChapterNumber;
    _selectedVerseNumber = widget.initialVerseNumber;
    _initialBookName =
        widget.initialBookName ??
        _findBookIn(_currentEdition)?.name ??
        widget.bookId;
  }

  BibleEdition get _currentEdition {
    return widget.catalog.editions.firstWhere(
      (edition) => edition.id == _selectedEditionId,
      orElse: () => widget.catalog.editions.first,
    );
  }

  BibleBook? _findBookIn(BibleEdition edition) {
    for (final book in edition.books) {
      if (book.id == widget.bookId) {
        return book;
      }
    }
    return null;
  }

  BibleChapter? _findChapterIn(BibleBook book) {
    for (final chapter in book.chapters) {
      if (chapter.number == _selectedChapterNumber) {
        return chapter;
      }
    }
    return book.chapters.isNotEmpty ? book.chapters.first : null;
  }

  /// Reaproveita o pedido enquanto edição, livro e capítulo não mudam.
  Future<BibleChapter> _requestChapter(String key, int chapterNumber) {
    if (_requestKey != key) {
      _requestKey = key;
      _chapterRequest = widget.repository.fetchChapter(
        editionId: _selectedEditionId,
        bookId: widget.bookId,
        chapterNumber: chapterNumber,
      );
    }
    return _chapterRequest!;
  }

  void _selectChapter(int number) {
    if (number == _selectedChapterNumber) return;
    setState(() {
      _selectedChapterNumber = number;
      _selectedVerseNumber = null;
    });
  }

  void _selectVerse(int? number) {
    setState(() {
      _selectedVerseNumber = number;
      _verseJumpScheduled = false;
    });
  }

  void _jumpToSelectedVerse() {
    if (_verseJumpScheduled) return;
    _verseJumpScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _verseAnchor.currentContext;
      if (mounted && target != null) {
        Scrollable.ensureVisible(target, alignment: 0.2);
      }
    });
  }

  BibleEdition? _findAlternativeEditionWithBook() {
    for (final edition in widget.catalog.editions) {
      if (edition.id == _selectedEditionId) {
        continue;
      }
      if (edition.textAvailable && _findBookIn(edition) != null) {
        return edition;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final edition = _currentEdition;
    final book = _findBookIn(edition);
    final chapter = book != null ? _findChapterIn(book) : null;
    final displayBookName = book?.name ?? _initialBookName;
    final displayChapterNumber = chapter?.number ?? _selectedChapterNumber;

    return Scaffold(
      appBar: AppBar(title: Text('$displayBookName $displayChapterNumber')),
      body: ListenableBuilder(
        listenable: widget.settings,
        builder: (context, _) {
          return LiturgicalPage(
            // Um novo capítulo começa do topo.
            key: ValueKey('reader_page_$displayChapterNumber'),
            children: [
              if (widget.catalog.isDemo) ...[
                DemoBanner(
                  title: 'Leitor bíblico demonstrativo',
                  message: widget.catalog.demoNotice,
                ),
                const SizedBox(height: 14),
              ],

              // Seletor de edição mantendo posição de leitura (RF-02)
              Text(
                'Edição',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.catalog.editions.map((candidate) {
                  return ChoiceChip(
                    key: Key('reader_edition_${candidate.id}'),
                    label: Text(candidate.shortName),
                    selected: candidate.id == edition.id,
                    onSelected: (_) {
                      setState(() {
                        _selectedEditionId = candidate.id;
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              FontSizeControls(settings: widget.settings),
              const SizedBox(height: 16),

              if (!edition.textAvailable)
                _UnavailableEditionCard(
                  edition: edition,
                  fallbackEdition: _findAlternativeEditionWithBook(),
                  onSwitchEdition: (editionId) {
                    setState(() {
                      _selectedEditionId = editionId;
                    });
                  },
                )
              else if (book == null || chapter == null)
                _BookNotInCanonCard(
                  bookName: displayBookName,
                  edition: edition,
                  alternativeEdition: _findAlternativeEditionWithBook(),
                  onSwitchEdition: (editionId) {
                    setState(() {
                      _selectedEditionId = editionId;
                    });
                  },
                )
              else ...[
                if (book.chapters.length > 1) ...[
                  _ChapterNavigator(
                    book: book,
                    chapterNumber: chapter.number,
                    onSelect: _selectChapter,
                  ),
                  const SizedBox(height: 16),
                ],
                _buildChapter(edition, book, chapter.number),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildChapter(BibleEdition edition, BibleBook book, int number) {
    final key = '${edition.id}_${book.id}_$number';
    return FutureBuilder<BibleChapter>(
      key: ValueKey(key),
      future: _requestChapter(key, number),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const LoadingStateView(message: 'Carregando capítulo...');
        }
        final chapter = snapshot.data;
        if (chapter == null) {
          return ErrorStateView(
            title: 'Não foi possível carregar o capítulo',
            message: 'Verifique sua conexão com a internet e tente de novo.',
            onRetry: () => setState(() => _requestKey = null),
          );
        }
        return _buildText(context, edition, book, chapter);
      },
    );
  }

  Widget _buildText(
    BuildContext context,
    BibleEdition edition,
    BibleBook book,
    BibleChapter chapter,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final index = book.chapters.indexWhere(
      (item) => item.number == chapter.number,
    );
    final selectedVerse = chapter.number == _selectedChapterNumber
        ? _selectedVerseNumber
        : null;
    final hasSelectedVerse =
        selectedVerse != null &&
        chapter.verses.any((verse) => verse.number == selectedVerse);
    if (hasSelectedVerse) _jumpToSelectedVerse();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (MediaQuery.sizeOf(context).width < 600 &&
            chapter.verses.isNotEmpty) ...[
          DropdownButtonFormField<int>(
            key: const Key('reader_verse_selector'),
            initialValue: hasSelectedVerse ? selectedVerse : null,
            decoration: const InputDecoration(labelText: 'Versículo'),
            hint: const Text('Capítulo inteiro'),
            isExpanded: true,
            menuMaxHeight: 300,
            items: [
              const DropdownMenuItem<int>(child: Text('Capítulo inteiro')),
              for (final verse in chapter.verses)
                DropdownMenuItem(
                  value: verse.number,
                  child: Text('Versículo ${verse.number}'),
                ),
            ],
            onChanged: _selectVerse,
          ),
          const SizedBox(height: 16),
        ],
        AudioControlCard(
          key: ValueKey('${edition.id}_${book.id}_${chapter.number}'),
          audioService: widget.audioService,
          contentId: '${edition.id}_${book.id}_${chapter.number}',
          contentTitle: '${book.name} ${chapter.number} (${edition.shortName})',
          settings: widget.settings,
          segments: [
            for (final verse in chapter.verses)
              AudioSegment(
                id: '${edition.id}_${book.id}_${chapter.number}_v${verse.number}',
                label: 'Versículo ${verse.number}',
                text: verse.text,
              ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${book.name} — Capítulo ${chapter.number}',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${edition.name} • ${edition.licenseNote}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const Divider(height: 28),
                if (selectedVerse != null && !hasSelectedVerse) ...[
                  Text(
                    'O versículo $selectedVerse está indisponível neste capítulo.',
                  ),
                  const SizedBox(height: 14),
                ],
                for (var i = 0; i < chapter.verses.length; i++) ...[
                  _buildVerse(book, chapter, chapter.verses[i], selectedVerse),
                  if (i < chapter.verses.length - 1) const SizedBox(height: 14),
                ],
              ],
            ),
          ),
        ),
        if (index >= 0 && index < book.chapters.length - 1) ...[
          const SizedBox(height: 16),
          FilledButton.tonalIcon(
            key: const Key('next_chapter_bottom_button'),
            onPressed: () => _selectChapter(book.chapters[index + 1].number),
            icon: const Icon(Icons.arrow_forward_rounded),
            label: const Text('Próximo capítulo'),
          ),
        ],
      ],
    );
  }

  Widget _buildVerse(
    BibleBook book,
    BibleChapter chapter,
    BibleVerse verse,
    int? selectedVerse,
  ) {
    final row = _VerseRow(
      key: Key('bible_verse_${book.id}_${chapter.number}_${verse.number}'),
      verse: verse,
      fontSize: widget.settings.fontSize,
      lineHeight: AppSettingsController.readingLineHeight,
    );
    if (verse.number != selectedVerse) return row;

    return Semantics(
      key: const Key('selected_bible_verse'),
      selected: true,
      child: Container(
        key: _verseAnchor,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.tertiaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: row,
      ),
    );
  }
}

class _ChapterNavigator extends StatelessWidget {
  const _ChapterNavigator({
    required this.book,
    required this.chapterNumber,
    required this.onSelect,
  });

  final BibleBook book;
  final int chapterNumber;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final index = book.chapters.indexWhere(
      (item) => item.number == chapterNumber,
    );
    final mobile = MediaQuery.sizeOf(context).width < 600;
    final selector = DropdownButton<int>(
      key: const Key('chapter_selector'),
      value: chapterNumber,
      isExpanded: mobile,
      menuMaxHeight: 360,
      items: [
        for (final item in book.chapters)
          DropdownMenuItem(
            value: item.number,
            child: Text(
              'Capítulo ${item.number}',
              maxLines: mobile ? 1 : null,
              overflow: mobile ? TextOverflow.ellipsis : null,
            ),
          ),
      ],
      onChanged: (value) {
        if (value != null) onSelect(value);
      },
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton.filledTonal(
          key: const Key('previous_chapter_button'),
          tooltip: 'Capítulo anterior',
          onPressed: index > 0
              ? () => onSelect(book.chapters[index - 1].number)
              : null,
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        const SizedBox(width: 16),
        if (mobile) Expanded(child: selector) else selector,
        const SizedBox(width: 16),
        IconButton.filledTonal(
          key: const Key('next_chapter_button'),
          tooltip: 'Próximo capítulo',
          onPressed: index >= 0 && index < book.chapters.length - 1
              ? () => onSelect(book.chapters[index + 1].number)
              : null,
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}

class _VerseRow extends StatelessWidget {
  const _VerseRow({
    super.key,
    required this.verse,
    required this.fontSize,
    required this.lineHeight,
  });

  final BibleVerse verse;
  final double fontSize;
  final double lineHeight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 32,
          child: Text(
            '${verse.number}',
            style: TextStyle(
              fontSize: (fontSize - 3).clamp(12, 22),
              fontWeight: FontWeight.w800,
              color: scheme.primary,
              height: lineHeight,
            ),
          ),
        ),
        Expanded(
          child: Text(
            verse.text,
            style: AppTheme.readingStyle(
              context,
              fontSize,
            ).copyWith(height: lineHeight),
          ),
        ),
      ],
    );
  }
}

class _BookNotInCanonCard extends StatelessWidget {
  const _BookNotInCanonCard({
    required this.bookName,
    required this.edition,
    required this.alternativeEdition,
    required this.onSwitchEdition,
  });

  final String bookName;
  final BibleEdition edition;
  final BibleEdition? alternativeEdition;
  final ValueChanged<String> onSwitchEdition;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Livro ausente no cânon selecionado',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'O livro $bookName não consta em ${edition.name}. Conforme o SDD, '
              'cada tradição bíblica possui lista própria de livros (por exemplo, '
              'os deuterocanônicos integram o cânon católico e não constam no '
              'cânon protestante).',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            if (alternativeEdition != null) ...[
              const SizedBox(height: 14),
              FilledButton.tonalIcon(
                onPressed: () => onSwitchEdition(alternativeEdition!.id),
                icon: const Icon(Icons.swap_horiz),
                label: Text('Ler em ${alternativeEdition!.shortName}'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _UnavailableEditionCard extends StatelessWidget {
  const _UnavailableEditionCard({
    required this.edition,
    required this.fallbackEdition,
    required this.onSwitchEdition,
  });

  final BibleEdition edition;
  final BibleEdition? fallbackEdition;
  final ValueChanged<String> onSwitchEdition;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              edition.name,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${edition.description} ${edition.licenseNote}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            if (edition.sourceUrl.isNotEmpty) ...[
              const SizedBox(height: 14),
              ExternalLinkButton(
                url: edition.sourceUrl,
                label: 'Abrir fonte externa',
              ),
            ],
            if (fallbackEdition != null) ...[
              const SizedBox(height: 14),
              FilledButton.tonalIcon(
                onPressed: () => onSwitchEdition(fallbackEdition!.id),
                icon: const Icon(Icons.arrow_back),
                label: Text('Voltar para ${fallbackEdition!.shortName}'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
