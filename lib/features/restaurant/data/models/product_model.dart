/// Produit d'un restaurant.
///
/// Compatible avec les deux endpoints :
///   - /get-products-restaurant/{slug}        → [ProductModel.fromStoreJson]
///   - /get-all-products-categorie/{slug}?slug= → [ProductModel.fromCategoryJson]
///   - /search-products-restaurant(/{slug})   → [ProductModel.fromStoreJson]
class ProductModel {
  final int id;
  final String name;
  final String? slug;
  final String? image;
  final double price;
  final String devise;
  final String? discountType;  // 'percentage' | 'flat' | null
  final double? discountAmount;
  final String? productType;   // 'customizable' | 'basic' | null
  final int quantity;
  final List<String> categories; // issu de l'API search

  const ProductModel({
    required this.id,
    required this.name,
    this.slug,
    this.image,
    required this.price,
    required this.devise,
    this.discountType,
    this.discountAmount,
    this.productType,
    required this.quantity,
    this.categories = const [],
  });

  // ── Parsers ────────────────────────────────────────────────────────────────

  /// Depuis /get-products-restaurant/{slug}
  /// ET depuis /search-products-restaurant(/{slug})
  /// → champs search : id_product, product_name, image_url, categories
  /// → champs store  : id, name, image
  factory ProductModel.fromStoreJson(Map<String, dynamic> json) {
    // Catégories : liste de String (présent dans search, absent ailleurs)
    final rawCats = json['categories'];
    final cats = (rawCats is List)
        ? rawCats.whereType<String>().toList()
        : <String>[];

    return ProductModel(
      // id_product (search) | id (store listing)
      id: (json['id_product'] as num?)?.toInt() ??
          (json['id'] as num?)?.toInt() ??
          0,
      // product_name (search) | name (store listing) | title (fallback)
      name: _str(json['product_name']) ??
          _str(json['name']) ??
          _str(json['title']) ??
          '',
      slug: json['slug'] as String?,
      // image_url (search) | image (store) | thumbnail (fallback)
      image: _str(json['image_url']) ??
          _str(json['image']) ??
          _str(json['thumbnail']),
      price: (json['price'] as num?)?.toDouble() ??
          (json['unit_price'] as num?)?.toDouble() ??
          0.0,
      devise: _str(json['devise']) ?? _str(json['currency']) ?? '\$',
      discountType: json['discount_type'] as String?,
      discountAmount: (json['discount_amount'] as num?)?.toDouble(),
      productType: json['product_type'] as String?,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      categories: cats,
    );
  }

  /// Depuis /get-all-products-categorie/{slug}?slug={cat}
  factory ProductModel.fromCategoryJson(Map<String, dynamic> json) {
    return ProductModel(
      id: (json['id_product'] as num?)?.toInt() ??
          (json['id'] as num?)?.toInt() ??
          0,
      name: _str(json['product_name']) ??
          _str(json['name']) ??
          _str(json['title']) ??
          '',
      slug: json['slug'] as String?,
      image: _str(json['image_url']) ??
          _str(json['image']) ??
          _str(json['thumbnail']),
      price: (json['price'] as num?)?.toDouble() ??
          (json['unit_price'] as num?)?.toDouble() ??
          0.0,
      devise: _str(json['devise']) ?? _str(json['currency']) ?? '\$',
      discountType: json['discount_type'] as String?,
      discountAmount: (json['discount_amount'] as num?)?.toDouble(),
      productType: null,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
    );
  }

  /// Helper : cast sécurisé vers String.
  static String? _str(dynamic v) => v is String ? v : null;

  // ── Computed ───────────────────────────────────────────────────────────────

  bool get isAvailable => quantity > 0;

  bool get hasDiscount =>
      discountAmount != null && discountAmount! > 0 && discountType != null;

  double get finalPrice {
    if (!hasDiscount) return price;
    if (discountType == 'percentage') {
      return price * (1 - discountAmount! / 100);
    }
    // flat
    return (price - discountAmount!).clamp(0.0, double.infinity);
  }

  /// Prix final formaté : "$ 5.00"
  String get formattedFinalPrice =>
      '$devise ${finalPrice.toStringAsFixed(2)}';

  /// Prix original formaté : "$ 5.56"
  String get formattedOriginalPrice =>
      '$devise ${price.toStringAsFixed(2)}';

  /// Badge de réduction : "-10%" ou "-$ 2"
  String get discountLabel {
    if (!hasDiscount) return '';
    if (discountType == 'percentage') {
      return '-${discountAmount!.toInt()}%';
    }
    return '-$devise${discountAmount!.toStringAsFixed(0)}';
  }

  bool get isCustomizable => productType == 'customizable';
}
