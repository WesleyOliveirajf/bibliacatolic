import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/bible_models.dart';
import '../repositories/bible_repository.dart';
import 'search_text.dart';
import 'supabase_config.dart';

/// Catálogo e leitura das edições com texto carregado no Supabase.
class SupabaseBibleRepository implements BibleRepository {
  SupabaseBibleRepository({
    this.url = SupabaseConfig.url,
    this.publishableKey = SupabaseConfig.publishableKey,
    http.Client? client,
    this.timeout = const Duration(seconds: 15),
  }) : _client = client ?? http.Client();

  static const searchLimit = 50;

  /// Palavras menores que isto casariam com quase todos os versículos.
  static const minTextSearchLength = 3;

  final String url;
  final String publishableKey;
  final Duration timeout;
  final http.Client _client;

  Future<BibleCatalog>? _catalog;
  final Map<String, Future<BibleChapter>> _chapters = {};

  @override
  Future<BibleCatalog> fetchCatalog() async {
    final pending = _catalog ??= _loadCatalog();
    try {
      return await pending;
    } catch (_) {
      // Falhas não ficam em cache, para permitir "Tentar novamente".
      if (identical(_catalog, pending)) _catalog = null;
      rethrow;
    }
  }

  @override
  Future<BibleChapter> fetchChapter({
    required String editionId,
    required String bookId,
    required int chapterNumber,
  }) async {
    final key = '$editionId/$bookId/$chapterNumber';
    final pending = _chapters[key] ??= _loadChapter(
      editionId,
      bookId,
      chapterNumber,
    );
    try {
      return await pending;
    } catch (_) {
      if (identical(_chapters[key], pending)) _chapters.remove(key);
      rethrow;
    }
  }

  @override
  Future<List<BibleVerseHit>> searchVerses(
    String query, {
    String? editionId,
  }) async {
    final term = query.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (term.isEmpty) return const [];

    final catalog = await fetchCatalog();
    final byReference = await _searchByReference(catalog, term, editionId);
    if (byReference != null) return byReference;
    if (term.length < minTextSearchLength) return const [];

    // `*` é curinga na API e não tem escape; `%` e `_` são do ILIKE.
    final pattern = term
        .replaceAll('*', ' ')
        .replaceAllMapped(RegExp(r'[\\%_]'), (match) => '\\${match[0]}');
    final rows = await _get('bible_verses', {
      'select':
          'edition_id,book_code,chapter_number,verse_number,verse_text,'
          'bible_books(book_order)',
      'verse_text': 'ilike.*$pattern*',
      if (editionId != null) 'edition_id': 'eq.$editionId',
      'order': 'edition_id,bible_books(book_order),chapter_number,verse_number',
      'limit': '$searchLimit',
    });
    return _hits(catalog, rows);
  }

  /// Retorna `null` quando [term] não é uma referência a um livro conhecido.
  Future<List<BibleVerseHit>?> _searchByReference(
    BibleCatalog catalog,
    String term,
    String? editionId,
  ) async {
    final match = RegExp(r'^(.+?)\.?\s*(\d{1,3})(?:\s*[,:.]\s*(\d{1,3}))?$')
        .firstMatch(term);
    if (match == null) return null;

    final wanted = match[1]!.replaceAll(' ', '').toLowerCase();
    final plain = normalizeForSearch(wanted);
    final books = [
      for (final edition in catalog.editions)
        if (editionId == null || edition.id == editionId)
          for (final book in edition.books) (edition: edition, book: book),
    ];
    String compact(String value) => value.replaceAll(' ', '').toLowerCase();

    // A grafia exata vem primeiro: "Jó" é Jó, e "Jo" é João.
    var found = books
        .where(
          (item) =>
              compact(item.book.abbreviation) == wanted ||
              compact(item.book.name) == wanted,
        )
        .toList();
    if (found.isEmpty) {
      found = books
          .where(
            (item) =>
                normalizeForSearch(compact(item.book.abbreviation)) == plain ||
                normalizeForSearch(compact(item.book.name)) == plain,
          )
          .toList();
    }
    if (found.isEmpty) return null;

    final results = <BibleVerseHit>[];
    for (final item in found) {
      final verse = match[3];
      final rows = await _get('bible_verses', {
        'select': 'edition_id,book_code,chapter_number,verse_number,verse_text',
        'edition_id': 'eq.${item.edition.id}',
        'book_code': 'eq.${item.book.id}',
        'chapter_number': 'eq.${match[2]}',
        if (verse != null) 'verse_number': 'eq.$verse',
        'order': 'verse_number',
        'limit': '$searchLimit',
      });
      results.addAll(_hits(catalog, rows));
    }
    return results;
  }

  List<BibleVerseHit> _hits(
    BibleCatalog catalog,
    List<Map<String, dynamic>> rows,
  ) {
    final result = <BibleVerseHit>[];
    for (final row in rows) {
      for (final edition in catalog.editions) {
        if (edition.id != row['edition_id']) continue;
        for (final book in edition.books) {
          if (book.id != row['book_code']) continue;
          result.add(
            BibleVerseHit(
              edition: edition,
              book: book,
              chapterNumber: row['chapter_number'] as int,
              verse: _verse(row),
            ),
          );
        }
      }
    }
    return result;
  }

  Future<BibleCatalog> _loadCatalog() async {
    final responses = await Future.wait([
      _get('text_editions', {
        'select':
            'id,title,canon,text_available,license_name,license_url,'
            'source_url,attribution',
        'content_kind': 'eq.bible',
        'text_available': 'eq.true',
        'order': 'title',
      }),
      _get('bible_books', {
        'select':
            'edition_id,book_code,name,abbreviation,testament,'
            'is_deuterocanonical,chapter_count',
        'order': 'edition_id,book_order',
      }),
    ]);
    final [editionRows, bookRows] = responses;

    final editions = <BibleEdition>[];
    for (final row in editionRows.where(
      (row) => row['text_available'] == true,
    )) {
      final books = [
        for (final book in bookRows)
          if (book['edition_id'] == row['id']) _book(book),
      ];
      if (books.isNotEmpty) editions.add(_edition(row, books));
    }
    return BibleCatalog(isDemo: false, demoNotice: '', editions: editions);
  }

  Future<BibleChapter> _loadChapter(
    String editionId,
    String bookId,
    int chapterNumber,
  ) async {
    final rows = await _get('bible_verses', {
      'select': 'verse_number,verse_text',
      'edition_id': 'eq.$editionId',
      'book_code': 'eq.$bookId',
      'chapter_number': 'eq.$chapterNumber',
      'order': 'verse_number',
    });
    if (rows.isEmpty) {
      throw const FormatException('Capítulo sem versículos.');
    }
    return BibleChapter(
      number: chapterNumber,
      verses: rows.map(_verse).toList(),
    );
  }

  Future<List<Map<String, dynamic>>> _get(
    String table,
    Map<String, String> query,
  ) async {
    final uri = Uri.parse('$url/rest/v1/$table')
        .replace(queryParameters: query);
    final response = await _client
        .get(uri, headers: {'apikey': publishableKey})
        .timeout(timeout);
    if (response.statusCode != 200) {
      throw http.ClientException(
        'O banco respondeu ${response.statusCode}.',
        uri,
      );
    }
    final json = jsonDecode(utf8.decode(response.bodyBytes));
    if (json is! List) {
      throw const FormatException('Resposta inesperada do banco.');
    }
    return json.cast<Map<String, dynamic>>();
  }

  static BibleVerse _verse(Map<String, dynamic> row) => BibleVerse(
    number: row['verse_number'] as int,
    text: row['verse_text'] as String,
  );

  static BibleBook _book(Map<String, dynamic> row) => BibleBook(
    id: row['book_code'] as String,
    name: row['name'] as String,
    abbreviation: row['abbreviation'] as String,
    testament: row['testament'] == 'new'
        ? 'Novo Testamento'
        : 'Antigo Testamento',
    isDeuterocanonical: row['is_deuterocanonical'] as bool? ?? false,
    chapters: [
      for (var n = 1; n <= (row['chapter_count'] as int); n++)
        BibleChapter(number: n, verses: const []),
    ],
  );

  static BibleEdition _edition(
    Map<String, dynamic> row,
    List<BibleBook> books,
  ) {
    final canonKey = row['canon'] as String? ?? '';
    final (canon, canonLabel) = switch (canonKey) {
      'protestant_66' => (BibleCanon.protestant, 'protestante'),
      'catholic_73' => (BibleCanon.catholic, 'católico'),
      _ => (BibleCanon.septuagint, 'da Septuaginta'),
    };
    final title = row['title'] as String;
    final attribution = row['attribution'] as String? ?? '';

    return BibleEdition(
      id: row['id'] as String,
      name: title,
      shortName: title,
      canon: canon,
      bookCountLabel:
          '${books.length} ${books.length == 1 ? 'livro' : 'livros'}',
      description: 'Cânon $canonLabel.',
      licenseNote: '$attribution Notas de rodapé omitidas.'.trim(),
      textAvailable: true,
      books: books,
      sourceUrl: row['source_url'] as String? ?? '',
      licenseUrl: row['license_url'] as String? ?? '',
    );
  }
}
