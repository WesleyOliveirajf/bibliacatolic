import 'package:material_ui/material_ui.dart';

import '../../data/models/bible_models.dart';
import '../../data/repositories/bible_repository.dart';

class BiblePassagePicker extends StatefulWidget {
  const BiblePassagePicker({
    super.key,
    required this.repository,
    required this.edition,
    required this.onOpen,
  });

  final BibleRepository repository;
  final BibleEdition edition;
  final void Function(BibleBook book, int chapter, int? verse) onOpen;

  @override
  State<BiblePassagePicker> createState() => _BiblePassagePickerState();
}

class _BiblePassagePickerState extends State<BiblePassagePicker> {
  BibleBook? _book;
  int? _chapterNumber;
  int? _verseNumber;
  Future<BibleChapter>? _chapterRequest;

  void _selectBook(BibleBook? book) {
    setState(() {
      _book = book;
      _chapterNumber = null;
      _verseNumber = null;
      _chapterRequest = null;
    });
  }

  void _selectChapter(int? chapter) {
    final book = _book;
    if (book == null || chapter == null) return;
    setState(() {
      _chapterNumber = chapter;
      _verseNumber = null;
      _chapterRequest = widget.repository.fetchChapter(
        editionId: widget.edition.id,
        bookId: book.id,
        chapterNumber: chapter,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final book = _book;
    final chapterNumber = _chapterNumber;
    final chapterField = DropdownButtonFormField<int>(
      key: ValueKey('passage_chapter_${book?.id}'),
      decoration: const InputDecoration(labelText: 'Capítulo'),
      initialValue: chapterNumber,
      isExpanded: true,
      menuMaxHeight: 360,
      items: [
        for (final chapter in book?.chapters ?? const <BibleChapter>[])
          DropdownMenuItem(
            value: chapter.number,
            child: Text('${chapter.number}'),
          ),
      ],
      onChanged: book == null ? null : _selectChapter,
    );
    final verseField = FutureBuilder<BibleChapter>(
      key: ValueKey((book?.id, chapterNumber)),
      future: _chapterRequest,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done &&
            snapshot.hasError) {
          return TextButton.icon(
            onPressed: () => _selectChapter(chapterNumber),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Recarregar versículos'),
          );
        }
        final verseNumbers = snapshot.data?.verses
            .map((verse) => verse.number)
            .toSet();
        return DropdownButtonFormField<int>(
          key: const Key('passage_verse'),
          decoration: const InputDecoration(labelText: 'Versículo'),
          initialValue: _verseNumber,
          isExpanded: true,
          menuMaxHeight: 360,
          hint: const Text('Capítulo inteiro'),
          disabledHint: snapshot.connectionState == ConnectionState.waiting
              ? const Text('Carregando…')
              : null,
          items: [
            const DropdownMenuItem(child: Text('Capítulo inteiro')),
            for (final number in verseNumbers ?? const <int>{})
              DropdownMenuItem(value: number, child: Text('$number')),
          ],
          onChanged: verseNumbers == null
              ? null
              : (value) => setState(() => _verseNumber = value),
        );
      },
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Buscar passagem',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<BibleBook>(
              key: const Key('passage_book'),
              decoration: const InputDecoration(labelText: 'Livro'),
              initialValue: book,
              isExpanded: true,
              menuMaxHeight: 360,
              items: [
                for (final candidate in widget.edition.books)
                  if (candidate.chapters.isNotEmpty)
                    DropdownMenuItem(
                      value: candidate,
                      child: Text(candidate.name),
                    ),
              ],
              onChanged: _selectBook,
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale =
                    MediaQuery.textScalerOf(context).scale(16) / 16;
                if (constraints.maxWidth >= 420 * textScale) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: chapterField),
                      const SizedBox(width: 12),
                      Expanded(child: verseField),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    chapterField,
                    const SizedBox(height: 12),
                    verseField,
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                key: const Key('open_bible_passage'),
                onPressed: book == null || chapterNumber == null
                    ? null
                    : () => widget.onOpen(book, chapterNumber, _verseNumber),
                child: const Text('Abrir passagem'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
