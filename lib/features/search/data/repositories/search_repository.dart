import '../../../../core/api/api_client.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../restaurant/data/models/product_model.dart';
import '../models/search_result_model.dart';

class SearchRepository {
  final ApiClient _api;

  SearchRepository(this._api);

  // ── Recherche globale (tous les stores) ───────────────────────────────────

  /// GET /search-products-restaurant?query=...&limit=...
  /// Réponse : { "data": { "[slug]": { "products": [...], "logo": "..." } } }
  Future<List<StoreSearchResult>> searchGlobal({
    required String query,
    int limit = 10,
  }) async {
    final response = await _api.get(
      ApiConstants.globalSearch,
      queryParameters: {'query': query, 'limit': limit},
    );

    final data = response.data['data'];
    if (data == null || data is! Map) return [];

    final results = <StoreSearchResult>[];
    for (final entry in (data as Map<String, dynamic>).entries) {
      final slug = entry.key;
      final storeData = entry.value;
      if (storeData is! Map) continue;

      final logoUrl = storeData['logo'] as String?;
      final rawProducts = (storeData['products'] as List?) ?? [];
      final products = rawProducts
          .whereType<Map<String, dynamic>>()
          .map(ProductModel.fromStoreJson)
          .toList();

      if (products.isNotEmpty) {
        results.add(StoreSearchResult(
          slug: slug,
          logoUrl: logoUrl,
          products: products,
        ));
      }
    }
    return results;
  }

  // ── Recherche dans un store spécifique ────────────────────────────────────

  /// GET /search-products-restaurant/{slug}?query=...&limit=...
  /// Réponse : { "data": { "[slug]": { "products": [...], "logo": "..." } } }
  /// (même structure que la recherche globale)
  Future<StoreSearchResult> searchInStore({
    required String slug,
    required String query,
    int limit = 10,
  }) async {
    final response = await _api.get(
      ApiConstants.searchInStore(slug),
      queryParameters: {'query': query, 'limit': limit},
    );

    final data = response.data['data'];
    if (data == null || data is! Map) {
      return StoreSearchResult(slug: slug, products: const []);
    }

    // Même format que searchGlobal : on itère les entrées
    for (final entry in (data as Map<String, dynamic>).entries) {
      final storeData = entry.value;
      if (storeData is! Map) continue;

      final logoUrl = storeData['logo'] as String?;
      final rawProducts = (storeData['products'] as List?) ?? [];
      final products = rawProducts
          .whereType<Map<String, dynamic>>()
          .map(ProductModel.fromStoreJson)
          .toList();

      // On retourne la première entrée (c'est le store demandé)
      return StoreSearchResult(
        slug: entry.key,
        logoUrl: logoUrl,
        products: products,
      );
    }

    return StoreSearchResult(slug: slug, products: const []);
  }
}
