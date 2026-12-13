import '../models/bible_models.dart';

/// Contrato de acesso ao catálogo e leitura bíblica por edição, livro e capítulo.
abstract interface class BibleRepository {
  /// Edições e seus livros. Os capítulos podem vir sem versículos; o texto é
  /// obtido com [fetchChapter].
  Future<BibleCatalog> fetchCatalog();

  Future<BibleChapter> fetchChapter({
    required String editionId,
    required String bookId,
    required int chapterNumber,
  });

  /// Procura por referência (ex.: "Jo 3,16") ou por palavras do texto.
  Future<List<BibleVerseHit>> searchVerses(String query, {String? editionId});
}
