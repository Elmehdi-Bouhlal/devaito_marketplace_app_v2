/// Catégorie interne d'un restaurant.
///
/// Retournée par /get-all-products-categorie/{slug} (sans filtre).
/// Chaque item représente une catégorie avec son slug, nom et image.
class ProductCategoryModel {
  final int id;
  final String slug;
  final String name;
  final String? image;

  const ProductCategoryModel({
    required this.id,
    required this.slug,
    required this.name,
    this.image,
  });

  factory ProductCategoryModel.fromJson(Map<String, dynamic> json) {
    return ProductCategoryModel(
      id: (json['id'] as num).toInt(),
      slug: (json['slug'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      image: json['image'] as String?,
    );
  }

  // Deux catégories sont égales si elles ont le même slug
  @override
  bool operator ==(Object other) =>
      other is ProductCategoryModel && other.slug == slug;

  @override
  int get hashCode => slug.hashCode;
}
