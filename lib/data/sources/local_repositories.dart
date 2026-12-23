import '../audio/audio_service.dart';
import '../audio/device_tts_audio_service.dart';
import '../models/bible_models.dart';
import '../models/library_models.dart';
import '../models/liturgy_models.dart';
import '../models/search_models.dart';
import '../repositories/bible_repository.dart';
import '../repositories/library_repository.dart';
import '../repositories/liturgy_repository.dart';
import '../repositories/search_repository.dart';
import 'liturgical_calendar.dart';
import 'local_demo_data_source.dart';
import 'gospel_reflection_source.dart';
import 'remote_liturgy_repository.dart';
import 'saint_catalog.dart';
import 'search_text.dart';

class LocalLiturgyRepository implements LiturgyRepository {
  LocalLiturgyRepository(this._dataSource);

  final LocalDemoDataSource _dataSource;

  @override
  Future<LiturgicalDay?> fetchDay(DateTime date) async {
    final json = await _dataSource.loadTodayJson();
    final celebration = celebrationForDate(date);
    final saint = SaintCatalog.forDate(
      date,
      celebrationTitle: celebration['celebrationTitle'] ?? '',
    );
    return LiturgicalDay.fromJson({
      ...json,
      ...celebration,
      'saintOfTheDay': saint.name,
      'saint': saint.toJson(),
      'demoNotice':
          'As leituras e a reflexão usam textos de demonstração. O cartão '
          'acompanha o tempo litúrgico e as principais datas do calendário.',
    });
  }
}

class LocalBibleRepository implements BibleRepository {
  LocalBibleRepository(this._dataSource);

  final LocalDemoDataSource _dataSource;

  @override
  Future<BibleCatalog> fetchCatalog() async {
    final json = await _dataSource.loadBibleJson();
    return BibleCatalog.fromJson(json);
  }

  @override
  Future<BibleChapter> fetchChapter({
    required String editionId,
    required String bookId,
    required int chapterNumber,
  }) async {
    final catalog = await fetchCatalog();
    return catalog.editions
        .firstWhere((edition) => edition.id == editionId)
        .books
        .firstWhere((book) => book.id == bookId)
        .chapters
        .firstWhere((chapter) => chapter.number == chapterNumber);
  }

  @override
  Future<List<BibleVerseHit>> searchVerses(
    String query, {
    String? editionId,
  }) async {
    final normalizedQuery = normalizeForSearch(query);
    if (normalizedQuery.isEmpty) return const [];

    final catalog = await fetchCatalog();
    final results = <BibleVerseHit>[];
    for (final edition in catalog.editions) {
      if (editionId != null && edition.id != editionId) continue;
      for (final book in edition.books) {
        for (final chapter in book.chapters) {
          for (final verse in chapter.verses) {
            final position = '${chapter.number},${verse.number}';
            final haystack = normalizeForSearch(
              '${book.abbreviation} $position '
              '${book.abbreviation} ${chapter.number}:${verse.number} '
              '${book.name} $position ${edition.name} ${verse.text}',
            );
            if (haystack.contains(normalizedQuery)) {
              results.add(
                BibleVerseHit(
                  edition: edition,
                  book: book,
                  chapterNumber: chapter.number,
                  verse: verse,
                ),
              );
            }
          }
        }
      }
    }
    return results;
  }
}

class LocalLibraryRepository implements LibraryRepository {
  LocalLibraryRepository(this._dataSource);

  final LocalDemoDataSource _dataSource;

  @override
  Future<LibraryCatalog> fetchCatalog() async {
    final json = await _dataSource.loadLibraryJson();
    return LibraryCatalog.fromJson(json);
  }

  @override
  Future<List<CatechismEntry>> fetchCatechismEntries({
    required String editionId,
    required String sectionCode,
  }) async => const [];

  @override
  Future<List<CatechismEntry>> searchCatechism({
    required String editionId,
    required String query,
  }) async => const [];
}

typedef _SearchOutcome = ({
  List<SearchResult> results,
  Object? error,
  StackTrace? stackTrace,
});

class LocalSearchRepository implements SearchRepository {
  LocalSearchRepository({
    required this.bibleRepository,
    required this.liturgyRepository,
    required this.libraryRepository,
  });

  final BibleRepository bibleRepository;
  final LiturgyRepository liturgyRepository;
  final LibraryRepository libraryRepository;

  @override
  Future<List<SearchResult>> search(
    String query, {
    SearchScope scope = SearchScope.all,
  }) async {
    final normalizedQuery = normalizeForSearch(query);
    if (normalizedQuery.isEmpty) {
      return const [];
    }

    // Future.wait preserva a ordem das fontes, mesmo que terminem fora de ordem.
    final groups = await Future.wait([
      for (final source in [
        SearchScope.bible,
        SearchScope.today,
        SearchScope.library,
      ])
        if (scope == SearchScope.all || scope == source)
          _searchSource(query, normalizedQuery, source),
    ]);
    // Não confunde uma indisponibilidade de todas as fontes com busca vazia.
    if (groups.every((group) => group.error != null)) {
      Error.throwWithStackTrace(groups.first.error!, groups.first.stackTrace!);
    }
    return [for (final group in groups) ...group.results];
  }

  Future<_SearchOutcome> _searchSource(
    String query,
    String normalizedQuery,
    SearchScope source,
  ) async {
    try {
      final results = await switch (source) {
        SearchScope.bible => _searchBible(query),
        SearchScope.today => _searchToday(normalizedQuery),
        SearchScope.library => _searchLibrary(normalizedQuery),
        SearchScope.all => throw ArgumentError.value(source),
      };
      return (results: results, error: null, stackTrace: null);
    } catch (error, stackTrace) {
      // Uma fonte com falha não impede os resultados das fontes disponíveis.
      return (
        results: const <SearchResult>[],
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<List<SearchResult>> _searchBible(String query) async {
    final results = <SearchResult>[];
    final hits = await bibleRepository.searchVerses(query);
    for (final BibleVerseHit(:edition, :book, :chapterNumber, :verse) in hits) {
      final position = '$chapterNumber,${verse.number}';
      results.add(
        SearchResult(
          id: '${edition.id}:${book.id}:$chapterNumber:${verse.number}',
          kind: SearchResultKind.bibleVerse,
          title: '${book.name} $position (${book.abbreviation} $position)',
          subtitle: edition.shortName,
          excerpt: verse.text,
          editionId: edition.id,
          bookId: book.id,
          chapterNumber: chapterNumber,
          verseNumber: verse.number,
        ),
      );
    }
    return results;
  }

  Future<List<SearchResult>> _searchToday(String normalizedQuery) async {
    final results = <SearchResult>[];
    final today = await liturgyRepository.fetchDay(DateTime.now());
    if (today != null) {
      for (final reading in today.readings) {
        final haystack = normalizeForSearch(
          '${reading.kind} ${reading.reference} ${reading.title} ${reading.fullText}',
        );
        if (haystack.contains(normalizedQuery)) {
          results.add(
            SearchResult(
              id: 'reading:${reading.id}',
              kind: SearchResultKind.todayReading,
              title: '${reading.kind} — ${reading.title}',
              subtitle: reading.reference,
              excerpt: reading.paragraphs.isNotEmpty
                  ? reading.paragraphs.first
                  : '',
              readingId: reading.id,
            ),
          );
        }
      }

      final reflection = today.reflection;
      final reflectionHaystack = normalizeForSearch(
        '${reflection.title} ${reflection.anchorReference} ${reflection.fullText}',
      );
      if (reflectionHaystack.contains(normalizedQuery)) {
        results.add(
          SearchResult(
            id: 'reflection:${reflection.id}',
            kind: SearchResultKind.todayReflection,
            title: 'Reflexão: ${reflection.title}',
            subtitle: reflection.anchorReference,
            excerpt: reflection.anchorExcerpt,
          ),
        );
      }
    }
    return results;
  }

  Future<List<SearchResult>> _searchLibrary(String normalizedQuery) async {
    final results = <SearchResult>[];
    final library = await libraryRepository.fetchCatalog();
    for (final collection in library.collections) {
      final haystack = normalizeForSearch(
        '${collection.title} ${collection.subtitle} ${collection.plannedScope} ${collection.statusLabel}',
      );
      if (haystack.contains(normalizedQuery)) {
        results.add(
          SearchResult(
            id: 'library:${collection.id}',
            kind: SearchResultKind.libraryCollection,
            title: collection.title,
            subtitle: collection.statusLabel,
            excerpt: collection.subtitle,
          ),
        );
      }
    }
    return results;
  }
}

/// Agrupa os repositórios e serviços injetados na árvore do aplicativo.
class AppDependencies {
  const AppDependencies({
    required this.liturgyRepository,
    required this.bibleRepository,
    required this.libraryRepository,
    required this.searchRepository,
    required this.audioService,
  });

  final LiturgyRepository liturgyRepository;
  final BibleRepository bibleRepository;
  final LibraryRepository libraryRepository;
  final SearchRepository searchRepository;
  final AudioService audioService;

  factory AppDependencies.localDemo({
    LocalDemoDataSource? dataSource,
    AudioService? audioService,
    BibleRepository? bibleRepository,
    LibraryRepository? libraryRepository,
  }) {
    final source = dataSource ?? LocalDemoDataSource();
    return AppDependencies._withLiturgy(
      source,
      LocalLiturgyRepository(source),
      audioService,
      bibleRepository: bibleRepository,
      libraryRepository: libraryRepository,
    );
  }

  /// Leituras reais pela API. A reflexão é gerada no servidor a partir do
  /// Evangelho do dia. Bíblia e Biblioteca usam demonstração local, salvo se
  /// os repositórios forem informados.
  factory AppDependencies.remoteLiturgy({
    LocalDemoDataSource? dataSource,
    AudioService? audioService,
    BibleRepository? bibleRepository,
    LibraryRepository? libraryRepository,
  }) {
    final source = dataSource ?? LocalDemoDataSource();
    return AppDependencies._withLiturgy(
      source,
      RemoteLiturgyRepository(source, reflections: GospelReflectionSource()),
      audioService,
      bibleRepository: bibleRepository,
      libraryRepository: libraryRepository,
    );
  }

  factory AppDependencies._withLiturgy(
    LocalDemoDataSource source,
    LiturgyRepository liturgy,
    AudioService? audioService, {
    BibleRepository? bibleRepository,
    LibraryRepository? libraryRepository,
  }) {
    final bible = bibleRepository ?? LocalBibleRepository(source);
    final library = libraryRepository ?? LocalLibraryRepository(source);
    final search = LocalSearchRepository(
      bibleRepository: bible,
      liturgyRepository: liturgy,
      libraryRepository: library,
    );
    return AppDependencies(
      liturgyRepository: liturgy,
      bibleRepository: bible,
      libraryRepository: library,
      searchRepository: search,
      audioService: audioService ?? DeviceTtsAudioService(),
    );
  }
}
