import 'package:estudo_biblico/data/models/bible_models.dart';
import 'package:estudo_biblico/data/models/library_models.dart';
import 'package:estudo_biblico/data/repositories/library_repository.dart';
import 'package:estudo_biblico/data/repositories/bible_repository.dart';
import 'package:estudo_biblico/features/study_chat/study_sources.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeBible implements BibleRepository {
  final queries = <String>[];
  final editions = <String?>[];

  @override
  Future<List<BibleVerseHit>> searchVerses(
    String query, {
    String? editionId,
  }) async {
    queries.add(query);
    editions.add(editionId);
    return [];
  }

  @override
  Future<BibleCatalog> fetchCatalog() => throw UnimplementedError();

  @override
  Future<BibleChapter> fetchChapter({
    required String editionId,
    required String bookId,
    required int chapterNumber,
  }) => throw UnimplementedError();
}

class FakeLibrary implements LibraryRepository {
  @override
  Future<LibraryCatalog> fetchCatalog() async => const LibraryCatalog(
    isDemo: false,
    demoNotice: '',
    collections: [],
    catechisms: [
      CatechismEdition(
        id: 'pio',
        title: 'Catecismo de São Pio X',
        languageCode: 'pt',
        textAvailable: true,
      ),
      CatechismEdition(
        id: 'cic',
        title: 'CIC',
        languageCode: 'pt',
        textAvailable: false,
      ),
    ],
  );

  @override
  Future<List<CatechismEntry>> searchCatechism({
    required String editionId,
    required String query,
  }) async => [
    CatechismEntry(
      editionId: editionId,
      sectionCode: 'a',
      entryNumber: 1,
      entryKind: 'qa',
      questionText: 'Qual é?',
      bodyText: 'Texto da fonte.',
    ),
  ];

  @override
  Future<List<CatechismEntry>> fetchCatechismEntries({
    required String editionId,
    required String sectionCode,
  }) async => [];
}

void main() {
  test('a busca envia a edição escolhida ao repositório', () async {
    final bible = FakeBible();
    await StudySources(
      bible,
      editionId: 'septuaginta',
    ).search('Explique Jo 3,16');
    expect(bible.editions, isNotEmpty);
    expect(bible.editions.every((id) => id == 'septuaginta'), isTrue);
  });
  test(
    'inclui conteúdo de catecismo disponível sem duplicar entradas',
    () async {
      final result = await StudySources(
        FakeBible(),
        library: FakeLibrary(),
      ).search('sacramentos e oração');
      expect(result.catechismEntries, hasLength(1));
      expect(
        result.catechismEntries.single.editionTitle,
        'Catecismo de São Pio X',
      );
      expect(result.catechismEntries.single.entry.bodyText, 'Texto da fonte.');
    },
  );
  test('reconhece referência bíblica e sugere tema oficial do CIC', () async {
    final bible = FakeBible();
    final result = await StudySources(bible)
        .search('Explique Jo 3,16 e Eucaristia');
    expect(bible.queries.first, 'Jo 3,16');
    expect(
      result.catechismTopics.any(
        (topic) => topic.themes.contains('Eucaristia'),
      ),
      isTrue,
    );
    expect(result.catechismTopics.first.officialUri.host, 'www.vatican.va');
  });

  test('pergunta vazia não consulta o banco', () async {
    final bible = FakeBible();
    final result = await StudySources(bible).search(' ');
    expect(bible.queries, isEmpty);
    expect(result.verses, isEmpty);
  });
}
