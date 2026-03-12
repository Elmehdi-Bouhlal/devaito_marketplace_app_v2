import '../../../../core/api/api_client.dart';
import '../../../../core/constants/api_constants.dart';
import '../models/product_model.dart';
import '../models/product_category_model.dart';

// ── Résultat de la requête produits ──────────────────────────────────────────

class StoreProductsResult {
  final String? logo;
  final String? address;
  final List<ProductModel> products;
  final int currentPage;
  final int lastPage;

  const StoreProductsResult({
    this.logo,
    this.address,
    required this.products,
    required this.currentPage,
    required this.lastPage,
  });
}

// ── Repository ────────────────────────────────────────────────────────────────

class RestaurantRepository {
  final ApiClient _api;
  RestaurantRepository(this._api);

  /// Charge les produits paginés d'un store.
  /// Retourne aussi logo + adresse (disponibles dans data{}).
  Future<StoreProductsResult> getProducts(
    String slug, {
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _api.get(
      ApiConstants.productsByStore(slug),
      queryParameters: {'page': page, 'limit': limit},
    );
    final body = response.data as Map<String, dynamic>;
    final data = (body['data'] as Map<String, dynamic>?) ?? {};
    final pagination = (body['pagination'] as Map<String, dynamic>?) ?? {};

    final adresse = data['adresse'] as Map<String, dynamic>?;
    final rawProducts = data['products'] as List? ?? [];

    return StoreProductsResult(
      logo: data['logo'] as String?,
      address: adresse?['address'] as String?,
      products: rawProducts
          .map((e) => ProductModel.fromStoreJson(e as Map<String, dynamic>))
          .toList(),
      currentPage: (pagination['current_page'] as num? ?? 1).toInt(),
      lastPage: (pagination['last_page'] as num? ?? 1).toInt(),
    );
  }

  /// Charge TOUTES les catégories d'un store depuis /get-all-categories/{slug}.
  /// Gère la pagination automatiquement (charge toutes les pages).
  Future<List<ProductCategoryModel>> getCategories(String slug) async {
    final all = <ProductCategoryModel>[];
    int page = 1;
    int totalPages = 1;

    do {
      final response = await _api.get(
        ApiConstants.categoriesOfStore(slug),
        queryParameters: {'page': page, 'limit': 50},
      );
      final body = response.data as Map<String, dynamic>;
      final entities = body['entities'] as List? ?? [];
      final pagination =
          (body['pagination'] as Map<String, dynamic>?) ?? {};

      all.addAll(entities.map(
          (e) => ProductCategoryModel.fromJson(e as Map<String, dynamic>)));

      totalPages = (pagination['total_pages'] as num? ?? 1).toInt();
      page++;
    } while (page <= totalPages && page <= 5); // sécurité : max 5 pages

    return all;
  }

  /// Charge les produits d'une catégorie spécifique.
  Future<List<ProductModel>> getProductsByCategory(
    String storeSlug,
    String categorySlug,
  ) async {
    final response = await _api.get(
      ApiConstants.categoriesByStore(storeSlug),
      queryParameters: {'slug': categorySlug},
    );
    final body = response.data as Map<String, dynamic>;
    final items = body['products'] as List? ?? [];
    return items
        .map((e) => ProductModel.fromCategoryJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Recherche dans les produits d'un store.
  Future<List<ProductModel>> searchProducts(
    String slug,
    String query, {
    int limit = 10,
  }) async {
    final response = await _api.get(
      ApiConstants.searchInStore(slug),
      queryParameters: {'query': query, 'limit': limit},
    );
    final body = response.data as Map<String, dynamic>;
    final items = body['data'] as List? ??
        body['products'] as List? ??
        [];
    return items
        .map((e) => ProductModel.fromStoreJson(e as Map<String, dynamic>))
        .toList();
  }
}
