import 'dart:async';

import 'package:estudo_biblico/data/models/bible_models.dart';
import 'package:estudo_biblico/data/models/library_models.dart';
import 'package:estudo_biblico/data/models/liturgy_models.dart';
import 'package:estudo_biblico/data/models/search_models.dart';
import 'package:estudo_biblico/data/sources/local_demo_data_source.dart';
import 'package:estudo_biblico/data/sources/local_repositories.dart';
import 'package:flutter_test/flutter_test.dart';

class _Bible extends LocalBibleRepository {
  _Bible() : super(LocalDemoDataSource());

  final result = Completer<List<BibleVerseHit>>();
  int calls = 0;

  @override
  Future<List<BibleVerseHit>> searchVerses(String query, {String? editionId}) {
    calls++;
    return result.future;
  }
}

class _Liturgy extends LocalLiturgyRepository {
  _Liturgy() : super(LocalDemoDataSource());

  final result = Completer<LiturgicalDay?>();
  int calls = 0;

  @override
  Future<LiturgicalDay?> fetchDay(DateTime date) {
    calls++;
    return result.future;
  }
}

class _Library extends LocalLibraryRepository {
  _Library() : super(LocalDemoDataSource());

  final result = Completer<LibraryCatalog>();
  int calls = 0;

  @override
  Future<LibraryCatalog> fetchCatalog() {
    calls++;
    return result.future;
  }
}

class _Sources {
  final bible = _Bible();
  final liturgy = _Liturgy();
  final library = _Library();

  LocalSearchRepository get search => LocalSearchRepository(
    bibleRepository: bible,
    liturgyRepository: liturgy,
    libraryRepository: library,
  );

  List<int> get calls => [bible.calls, liturgy.calls, library.calls];
}

List<BibleVerseHit> _verses() => [
  BibleVerseHit(
    edition: BibleEdition.fromJson({'id': 'ed', 'name': 'Bíblia'}),
    book: BibleBook.fromJson({'id': 'John', 'name': 'João'}),
    chapterNumber: 3,
    verse: const BibleVerse(number: 16, text: 'Teste bíblico'),
  ),
];

LiturgicalDay _day() => LiturgicalDay.fromJson({
  'readings': [
    {
      'id': 'leitura',
      'title': 'Teste litúrgico',
      'paragraphs': ['Teste de leitura'],
    },
  ],
  'reflection': {'id': 'reflexao', 'title': 'Teste de reflexão'},
});

LibraryCatalog _catalog() => LibraryCatalog.fromJson({
  'collections': [
    {'id': 'colecao', 'title': 'Teste de biblioteca'},
  ],
});

void main() {
  test(
    'inicia as três fontes sem esperar respostas e preserva a ordem',
    () async {
      final sources = _Sources();
      final results = sources.search.search('tÉste');
      expect(sources.calls, [1, 1, 1]);
      sources.library.result.complete(_catalog());
      sources.liturgy.result.complete(_day());
      sources.bible.result.complete(_verses());
      expect((await results).map((item) => item.kind), [
        SearchResultKind.bibleVerse,
        SearchResultKind.todayReading,
        SearchResultKind.todayReflection,
        SearchResultKind.libraryCollection,
      ]);
    },
  );

  for (final failedScope in [
    SearchScope.bible,
    SearchScope.today,
    SearchScope.library,
  ]) {
    test(
      'busca geral preserva as outras fontes se ${failedScope.name} falhar',
      () async {
        final sources = _Sources();
        final results = sources.search.search('teste');
        if (failedScope == SearchScope.bible) {
          sources.bible.result.completeError(StateError('offline'));
        } else {
          sources.bible.result.complete(_verses());
        }
        if (failedScope == SearchScope.today) {
          sources.liturgy.result.completeError(StateError('offline'));
        } else {
          sources.liturgy.result.complete(_day());
        }
        if (failedScope == SearchScope.library) {
          sources.library.result.completeError(StateError('offline'));
        } else {
          sources.library.result.complete(_catalog());
        }
        final kinds = (await results).map((item) => item.kind).toList();
        expect(
          kinds.contains(SearchResultKind.bibleVerse),
          failedScope != SearchScope.bible,
        );
        expect(
          kinds.contains(SearchResultKind.todayReading),
          failedScope != SearchScope.today,
        );
        expect(
          kinds.contains(SearchResultKind.todayReflection),
          failedScope != SearchScope.today,
        );
        expect(
          kinds.contains(SearchResultKind.libraryCollection),
          failedScope != SearchScope.library,
        );
      },
    );

    test(
      'filtro ${failedScope.name} consulta apenas sua fonte e propaga a falha',
      () async {
        final sources = _Sources();
        final results = sources.search.search('teste', scope: failedScope);
        final expectation = expectLater(results, throwsStateError);
        switch (failedScope) {
          case SearchScope.bible:
            expect(sources.calls, [1, 0, 0]);
            sources.bible.result.completeError(StateError('offline'));
          case SearchScope.today:
            expect(sources.calls, [0, 1, 0]);
            sources.liturgy.result.completeError(StateError('offline'));
          case SearchScope.library:
            expect(sources.calls, [0, 0, 1]);
            sources.library.result.completeError(StateError('offline'));
          case SearchScope.all:
            fail('O teste exige um filtro específico');
        }
        await expectation;
      },
    );
  }

  test('não consulta fontes para busca vazia', () async {
    final sources = _Sources();
    expect(await sources.search.search('   '), isEmpty);
    expect(sources.calls, [0, 0, 0]);
  });

  test('informa erro quando todas as fontes estão indisponíveis', () async {
    final sources = _Sources();
    final results = sources.search.search('teste');
    final expectation = expectLater(results, throwsStateError);
    sources.bible.result.completeError(StateError('Bíblia offline'));
    sources.liturgy.result.completeError(StateError('Liturgia offline'));
    sources.library.result.completeError(StateError('Biblioteca offline'));
    await expectation;
  });

  test(
    'dia sem liturgia não impede os resultados da Bíblia e biblioteca',
    () async {
      final sources = _Sources();
      final results = sources.search.search('teste');
      sources.liturgy.result.complete(null);
      sources.bible.result.complete(_verses());
      sources.library.result.complete(_catalog());
      expect((await results).map((item) => item.kind), [
        SearchResultKind.bibleVerse,
        SearchResultKind.libraryCollection,
      ]);
    },
  );
}
