import '../../../restaurant/data/models/product_model.dart';

/// Résultat de recherche pour un store donné.
/// Utilisé aussi bien pour la recherche globale que la recherche in-store.
class StoreSearchResult {
  final String slug;
  final String? logoUrl;
  final List<ProductModel> products;

  const StoreSearchResult({
    required this.slug,
    this.logoUrl,
    required this.products,
  });

  bool get isEmpty => products.isEmpty;
  bool get isNotEmpty => products.isNotEmpty;
}
