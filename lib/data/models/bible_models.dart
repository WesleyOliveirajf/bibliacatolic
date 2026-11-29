enum BibleCanon {
  catholic,
  protestant,
  septuagint;

  static BibleCanon fromKey(String raw) {
    return switch (raw) {
      'catholic' => BibleCanon.catholic,
      'protestant' => BibleCanon.protestant,
      'septuagint' => BibleCanon.septuagint,
      _ => BibleCanon.catholic,
    };
  }
}

class BibleVerse {
  const BibleVerse({required this.number, required this.text});

  final int number;
  final String text;

  factory BibleVerse.fromJson(Map<String, dynamic> json) {
    return BibleVerse(
      number: json['number'] as int? ?? 0,
      text: json['text'] as String? ?? '',
    );
  }
}

class BibleChapter {
  const BibleChapter({required this.number, required this.verses});

  final int number;
  final List<BibleVerse> verses;

  String get fullText => verses.map((v) => '${v.number}. ${v.text}').join(' ');

  factory BibleChapter.fromJson(Map<String, dynamic> json) {
    final rawVerses = json['verses'] as List<dynamic>? ?? const [];
    return BibleChapter(
      number: json['number'] as int? ?? 1,
      verses: rawVerses
          .map((item) => BibleVerse.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class BibleBook {
  const BibleBook({
    required this.id,
    required this.name,
    required this.abbreviation,
    required this.testament,
    required this.isDeuterocanonical,
    required this.chapters,
  });

  final String id;
  final String name;
  final String abbreviation;
  final String testament;
  final bool isDeuterocanonical;
  final List<BibleChapter> chapters;

  factory BibleBook.fromJson(Map<String, dynamic> json) {
    final rawChapters = json['chapters'] as List<dynamic>? ?? const [];
    return BibleBook(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      abbreviation: json['abbreviation'] as String? ?? '',
      testament: json['testament'] as String? ?? '',
      isDeuterocanonical: json['isDeuterocanonical'] as bool? ?? false,
      chapters: rawChapters
          .map((item) => BibleChapter.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class BibleEdition {
  const BibleEdition({
    required this.id,
    required this.name,
    required this.shortName,
    required this.canon,
    required this.bookCountLabel,
    required this.description,
    required this.licenseNote,
    required this.textAvailable,
    required this.books,
    this.sourceUrl = '',
    this.licenseUrl = '',
  });

  final String id;
  final String name;
  final String shortName;
  final BibleCanon canon;
  final String bookCountLabel;
  final String description;
  final String licenseNote;
  final bool textAvailable;
  final List<BibleBook> books;
  final String sourceUrl;
  final String licenseUrl;

  factory BibleEdition.fromJson(Map<String, dynamic> json) {
    final rawBooks = json['books'] as List<dynamic>? ?? const [];
    return BibleEdition(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      shortName: json['shortName'] as String? ?? '',
      canon: BibleCanon.fromKey(json['canon'] as String? ?? 'catholic'),
      bookCountLabel: json['bookCountLabel'] as String? ?? '',
      description: json['description'] as String? ?? '',
      licenseNote: json['licenseNote'] as String? ?? '',
      textAvailable: json['textAvailable'] as bool? ?? false,
      books: rawBooks
          .map((item) => BibleBook.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Versículo encontrado por uma busca, com sua edição e livro.
class BibleVerseHit {
  const BibleVerseHit({
    required this.edition,
    required this.book,
    required this.chapterNumber,
    required this.verse,
  });

  final BibleEdition edition;
  final BibleBook book;
  final int chapterNumber;
  final BibleVerse verse;
}

class BibleCatalog {
  const BibleCatalog({
    required this.isDemo,
    required this.demoNotice,
    required this.editions,
  });

  final bool isDemo;
  final String demoNotice;
  final List<BibleEdition> editions;

  factory BibleCatalog.fromJson(Map<String, dynamic> json) {
    final rawEditions = json['editions'] as List<dynamic>? ?? const [];
    return BibleCatalog(
      isDemo: json['isDemo'] as bool? ?? true,
      demoNotice: json['demoNotice'] as String? ?? '',
      editions: rawEditions
          .map((item) => BibleEdition.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}
