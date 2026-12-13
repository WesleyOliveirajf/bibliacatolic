import 'package:estudo_biblico/data/models/bible_models.dart';
import 'package:estudo_biblico/data/repositories/bible_repository.dart';
import 'package:estudo_biblico/features/library/downloadable_books_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

class _Bible implements BibleRepository {
  @override
  Future<BibleCatalog> fetchCatalog() async => const BibleCatalog(
    isDemo: false,
    demoNotice: '',
    editions: [
      BibleEdition(
        id: 'livre',
        name: 'Bíblia Livre',
        shortName: 'Livre',
        canon: BibleCanon.protestant,
        bookCountLabel: '1 livro',
        description: '',
        licenseNote: 'Atribuição',
        sourceUrl: 'https://example.org',
        licenseUrl: 'https://example.org/licenca',
        textAvailable: true,
        books: [
          BibleBook(
            id: 'jo',
            name: 'João',
            abbreviation: 'Jo',
            testament: 'Novo Testamento',
            isDeuterocanonical: false,
            chapters: [BibleChapter(number: 1, verses: [])],
          ),
        ],
      ),
    ],
  );
  @override
  Future<BibleChapter> fetchChapter({
    required String editionId,
    required String bookId,
    required int chapterNumber,
  }) async => const BibleChapter(
    number: 1,
    verses: [BibleVerse(number: 1, text: 'No princípio')],
  );
  @override
  Future<List<BibleVerseHit>> searchVerses(
    String query, {
    String? editionId,
  }) async => [];
}

void main() {
  testWidgets('gera livro com versículos e atribuição', (tester) async {
    String? filename;
    String? contents;
    await tester.pumpWidget(
      MaterialApp(
        home: DownloadableBooksScreen(
          repository: _Bible(),
          saveFile: (name, text) async {
            filename = name;
            contents = text;
            return 'Preparado';
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bíblia Livre'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Baixar João'));
    await tester.pumpAndSettle();
    expect(filename, 'livre-jo.txt');
    expect(contents, contains('1. No princípio'));
    expect(contents, contains('Atribuição'));
    expect(contents, contains('https://example.org/licenca'));
  });
}
