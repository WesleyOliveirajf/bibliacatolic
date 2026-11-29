import '../models/search_models.dart';

/// Contrato de busca unificada (local no template; full-text no backend futuro).
abstract interface class SearchRepository {
  Future<List<SearchResult>> search(
    String query, {
    SearchScope scope = SearchScope.all,
  });
}
