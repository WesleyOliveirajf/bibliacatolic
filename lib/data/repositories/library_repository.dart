import '../models/library_models.dart';

/// Contrato de acesso à Biblioteca (Catecismos, Santo Agostinho e Padres).
abstract interface class LibraryRepository {
  Future<LibraryCatalog> fetchCatalog();

  Future<List<CatechismEntry>> fetchCatechismEntries({
    required String editionId,
    required String sectionCode,
  });

  Future<List<CatechismEntry>> searchCatechism({
    required String editionId,
    required String query,
  });
}
