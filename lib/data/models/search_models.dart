enum SearchScope {
  all('Tudo'),
  bible('Bíblia'),
  today('Hoje'),
  library('Biblioteca');

  const SearchScope(this.label);

  final String label;
}

enum SearchResultKind {
  bibleVerse('Bíblia'),
  todayReading('Liturgia (Demo)'),
  todayReflection('Reflexão (Demo)'),
  libraryCollection('Biblioteca (Informativo)');

  const SearchResultKind(this.label);

  final String label;
}

class SearchResult {
  const SearchResult({
    required this.id,
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.excerpt,
    this.editionId,
    this.bookId,
    this.chapterNumber,
    this.verseNumber,
    this.readingId,
  });

  final String id;
  final SearchResultKind kind;
  final String title;
  final String subtitle;
  final String excerpt;
  final String? editionId;
  final String? bookId;
  final int? chapterNumber;
  final int? verseNumber;
  final String? readingId;
}
