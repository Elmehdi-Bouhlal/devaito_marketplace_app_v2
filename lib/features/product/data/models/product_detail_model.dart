// ─────────────────────────────────────────────────────────────────────────────
// Utilitaire : strip balises HTML basiques
// ─────────────────────────────────────────────────────────────────────────────

String stripHtml(String html) {
  return html
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .trim();
}

// ─────────────────────────────────────────────────────────────────────────────
// MODÈLES CUSTOMIZABLE
// ─────────────────────────────────────────────────────────────────────────────

class OptionModel {
  final int id;
  final String name;
  final double price;
  final int stock;
  final int qtyMax;

  const OptionModel({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
    required this.qtyMax,
  });

  factory OptionModel.fromJson(Map<String, dynamic> j) => OptionModel(
        id: (j['id'] as num).toInt(),
        name: j['option_name'] as String,
        price: (j['price'] as num).toDouble(),
        stock: (j['stock'] as num? ?? 0).toInt(),
        qtyMax: (j['qty_max'] as num? ?? 1).toInt(),
      );
}

class OptionGroupModel {
  final int id;
  final String groupName;
  final int minOptions;
  final int maxOptions;
  final List<OptionModel> options;

  const OptionGroupModel({
    required this.id,
    required this.groupName,
    required this.minOptions,
    required this.maxOptions,
    required this.options,
  });

  bool get isRequired => minOptions > 0;
  bool get isRadio => maxOptions == 1;

  factory OptionGroupModel.fromJson(Map<String, dynamic> j) => OptionGroupModel(
        id: (j['id'] as num).toInt(),
        groupName: j['group_name'] as String,
        minOptions: (j['min_options'] as num? ?? 0).toInt(),
        maxOptions: (j['max_options'] as num? ?? 1).toInt(),
        options: (j['options'] as List? ?? [])
            .map((e) => OptionModel.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// MODÈLES BASIC (variantes couleur / attribut)
// ─────────────────────────────────────────────────────────────────────────────

class ColorImageModel {
  final int colorId;
  final String colorName;
  final String colorCode;
  final String imagePath;

  const ColorImageModel({
    required this.colorId,
    required this.colorName,
    required this.colorCode,
    required this.imagePath,
  });

  factory ColorImageModel.fromJson(Map<String, dynamic> j) => ColorImageModel(
        colorId: (j['color_id'] as num).toInt(),
        colorName: j['color_name'] as String,
        colorCode: j['color_code'] as String,
        imagePath: j['image_path'] as String,
      );
}

class AttributeModel {
  final int parentId;
  final int childId;
  final String name;
  final String value;

  const AttributeModel({
    required this.parentId,
    required this.childId,
    required this.name,
    required this.value,
  });

  factory AttributeModel.fromJson(Map<String, dynamic> j) => AttributeModel(
        parentId: (j['parent_attribute_id'] as num).toInt(),
        childId: (j['child_attribute_id'] as num).toInt(),
        name: j['attribute_name'] as String,
        value: j['attribute_value'] as String,
      );
}

/// Regroupement des valeurs d'un même attribut parent (ex: Size → [XS, S, M, L])
class AttributeGroupModel {
  final int parentId;
  final String name;
  final List<AttributeModel> values;

  const AttributeGroupModel({
    required this.parentId,
    required this.name,
    required this.values,
  });
}

class VariantPriceModel {
  final int variantId;
  final double price;
  final double basePrice;
  final String variantKey; // ex: "1:4/color:7"
  final int quantity;
  final bool hasDiscount;

  const VariantPriceModel({
    required this.variantId,
    required this.price,
    required this.basePrice,
    required this.variantKey,
    required this.quantity,
    required this.hasDiscount,
  });

  bool get isAvailable => quantity > 0;

  factory VariantPriceModel.fromJson(Map<String, dynamic> j) =>
      VariantPriceModel(
        variantId: (j['variant_id'] as num).toInt(),
        price: (j['price'] as num).toDouble(),
        basePrice: (j['base_price'] as num).toDouble(),
        variantKey: j['variant'] as String,
        quantity: (j['quantity'] as num? ?? 0).toInt(),
        hasDiscount: j['has_discount'] == true || j['has_discount'] == 1,
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// MODÈLE UNIFIÉ
// ─────────────────────────────────────────────────────────────────────────────

class ProductDetailModel {
  final int id;
  final String name;
  final String productType; // "customizable" | "basic"
  final String? thumbnail;
  final List<String> gallery;
  final double price;
  final double? oldPrice;
  final bool hasDiscount;
  final String devise;
  final String? description; // peut être du HTML (basic) ou null (customizable)
  final String? summary;
  final int quantity;
  final int maxItemOnPurchase;
  final int minItemOnPurchase;

  // ── Customizable ────────────────────────────────────────────────────────────
  final List<OptionGroupModel> optionsGroups;
  final bool hasOptions;

  // ── Basic ───────────────────────────────────────────────────────────────────
  final bool hasVariant;
  final bool hasColor;
  final bool hasColorPhoto;
  final List<ColorImageModel> colorImages;
  final List<AttributeModel> attributes;
  final List<AttributeGroupModel> attributeGroups; // groupés par parentId
  final List<VariantPriceModel> variantsDataPrice;

  const ProductDetailModel({
    required this.id,
    required this.name,
    required this.productType,
    this.thumbnail,
    this.gallery = const [],
    required this.price,
    this.oldPrice,
    this.hasDiscount = false,
    required this.devise,
    this.description,
    this.summary,
    required this.quantity,
    required this.maxItemOnPurchase,
    required this.minItemOnPurchase,
    this.optionsGroups = const [],
    this.hasOptions = false,
    this.hasVariant = false,
    this.hasColor = false,
    this.hasColorPhoto = false,
    this.colorImages = const [],
    this.attributes = const [],
    this.attributeGroups = const [],
    this.variantsDataPrice = const [],
  });

  bool get isCustomizable => productType == 'customizable';
  bool get isAvailable => quantity > 0;

  /// Construit la clé de variante à partir des attributs et couleur sélectionnés.
  /// Format attendu par l'API : "1:4/color:7"
  String buildVariantKey(Map<int, int> selectedAttrs, int? colorId) {
    final parts = <String>[];
    final sorted = selectedAttrs.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    for (final e in sorted) {
      parts.add('${e.key}:${e.value}');
    }
    if (colorId != null) parts.add('color:$colorId');
    return parts.join('/');
  }

  /// Retrouve la variante correspondant aux sélections.
  VariantPriceModel? findVariant(Map<int, int> selectedAttrs, int? colorId) {
    final key = buildVariantKey(selectedAttrs, colorId);
    try {
      return variantsDataPrice.firstWhere((v) => v.variantKey == key);
    } catch (_) {
      return null;
    }
  }

  factory ProductDetailModel.fromJson(Map<String, dynamic> json) {
    final productType = json['product_type'] as String? ?? 'basic';
    final p = json['product'] as Map<String, dynamic>;

    if (productType == 'customizable') {
      return _fromCustomizableJson(p);
    } else {
      // Pour basic : la plupart des champs sont à la RACINE du JSON,
      // pas dans l'objet product imbriqué.
      return _fromBasicJson(json, p);
    }
  }

  static ProductDetailModel _fromCustomizableJson(Map<String, dynamic> p) {
    final groups = (p['options_groups'] as List? ?? [])
        .map((e) => OptionGroupModel.fromJson(e as Map<String, dynamic>))
        .toList();

    final gallery = <String>[];
    final thumb = p['thumbnail'] as String?;
    if (thumb != null && thumb.isNotEmpty) gallery.add(thumb);
    for (final img in (p['gallery'] as List? ?? [])) {
      if (img is String && img.isNotEmpty && !gallery.contains(img)) {
        gallery.add(img);
      }
    }

    final basePrice = (p['base_price'] as num).toDouble();
    final rawOldPrice = p['oldPrice'];
    final oldPrice =
        rawOldPrice != null ? (rawOldPrice as num).toDouble() : null;

    return ProductDetailModel(
      id: (p['id'] as num).toInt(),
      name: p['name'] as String,
      productType: 'customizable',
      thumbnail: thumb,
      gallery: gallery,
      price: basePrice,
      oldPrice: oldPrice,
      hasDiscount: oldPrice != null && oldPrice > basePrice,
      devise: p['devise'] as String? ?? '',
      description: p['description'] as String?,
      quantity: (p['quantity'] as num? ?? 0).toInt(),
      maxItemOnPurchase: (p['max_item_on_purchase'] as num? ?? 10).toInt(),
      minItemOnPurchase: (p['min_item_on_purchase'] as num? ?? 1).toInt(),
      optionsGroups: groups,
      hasOptions: (p['has_options'] as num? ?? 0) > 0,
    );
  }

  /// [json] = corps complet de la réponse API (niveau racine)
  /// [p]    = json['product'] (sous-objet avec id, name, description…)
  ///
  /// Pour les produits basic, les champs comme colorImages, attributes,
  /// variantsDataPrice, price, has_color, galleryImagesLeft, etc.
  /// sont tous au NIVEAU RACINE du JSON, PAS dans l'objet product imbriqué.
  static ProductDetailModel _fromBasicJson(
    Map<String, dynamic> json,
    Map<String, dynamic> p,
  ) {
    // ── Champs racine ──────────────────────────────────────────────────────
    final colorImages = (json['colorImages'] as List? ?? [])
        .map((e) => ColorImageModel.fromJson(e as Map<String, dynamic>))
        .toList();

    final attributes = (json['attributes'] as List? ?? [])
        .map((e) => AttributeModel.fromJson(e as Map<String, dynamic>))
        .toList();

    // Grouper les attributs par parentId
    final Map<int, AttributeGroupModel> groupMap = {};
    for (final attr in attributes) {
      if (!groupMap.containsKey(attr.parentId)) {
        groupMap[attr.parentId] = AttributeGroupModel(
          parentId: attr.parentId,
          name: attr.name,
          values: [],
        );
      }
      groupMap[attr.parentId]!.values.add(attr);
    }
    final attributeGroups = groupMap.values.toList();

    final variants = (json['variantsDataPrice'] as List? ?? [])
        .map((e) => VariantPriceModel.fromJson(e as Map<String, dynamic>))
        .toList();

    // thumbnail_image racine = vrai URL (≠ product.thumbnail_image = "189")
    final thumbRaw = json['thumbnail_image'];
    final thumb = (thumbRaw is String &&
            thumbRaw.isNotEmpty &&
            thumbRaw.startsWith('http'))
        ? thumbRaw
        : null;

    // Galerie (galleryImagesLeft est aussi à la racine)
    final gallery = <String>[];
    if (thumb != null) gallery.add(thumb);
    for (final img in (json['galleryImagesLeft'] as List? ?? [])) {
      if (img is String && img.isNotEmpty && !gallery.contains(img)) {
        gallery.add(img);
      }
    }

    final price =
        (json['price'] as num? ?? json['base_price'] as num? ?? 0).toDouble();
    final basePrice = (json['base_price'] as num? ?? price).toDouble();
    final hasDiscount =
        json['has_discount'] == true || json['has_discount'] == 1;
    final quantity = (json['quantity'] as num? ?? 0).toInt();
    final hasColor = json['has_color'] == true;
    final hasColorPhoto = json['has_color_photo'] == true;
    final hasVariant =
        json['has_variant'] == true || (json['has_variant'] as num? ?? 0) > 0;
    final devise = json['devise'] as String? ?? '';

    // ── Champs depuis l'objet product imbriqué ────────────────────────────
    final descRaw = p['description'] as String?;
    final maxItem = (p['max_item_on_purchase'] as num? ?? 10).toInt();
    final minItem = (p['min_item_on_purchase'] as num? ?? 1).toInt();

    return ProductDetailModel(
      id: (p['id'] as num).toInt(),
      name: p['name'] as String,
      productType: 'basic',
      thumbnail: thumb,
      gallery: gallery,
      price: price,
      oldPrice: hasDiscount ? basePrice : null,
      hasDiscount: hasDiscount,
      devise: devise,
      description: descRaw,
      summary: p['summary'] as String?,
      quantity: quantity,
      maxItemOnPurchase: maxItem.clamp(1, 99),
      minItemOnPurchase: minItem.clamp(1, 99),
      hasVariant: hasVariant,
      hasColor: hasColor,
      hasColorPhoto: hasColorPhoto,
      colorImages: colorImages,
      attributes: attributes,
      attributeGroups: attributeGroups,
      variantsDataPrice: variants,
    );
  }
}
