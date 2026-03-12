/// Représente une option sélectionnée pour le payload de paiement.
/// Format attendu par l'API /make-payment-restaurent.
class CartOptionPayload {
  final int groupId;
  final int childId;
  final int childQty;

  const CartOptionPayload({
    required this.groupId,
    required this.childId,
    this.childQty = 1,
  });

  Map<String, dynamic> toJson() => {
        'group_id': groupId,
        'child_id': childId,
        'child_qty': childQty,
      };
}

/// Représente un article dans le panier local (in-memory).
class CartItem {
  /// Clé unique pour déduplication : productId + options/variant sélectionnés.
  final String itemKey;
  final int productId;
  final String productName;
  final String? thumbnail;
  final String storeSlug;
  final double unitPrice;
  final int quantity;
  final String devise;
  final String productType; // "customizable" | "basic"

  /// Résumé lisible pour affichage (ex: "Cheese, Hawaii" ou "L / Black")
  final String? configSummary;

  // ── Payload pour l'API coupon ─────────────────────────────────────────────
  /// IDs des options sélectionnées (customizable) — pour /cart/apply-coupon
  final List<int> selectedOptionIds;

  /// Format variant pour basic : [{"parent_id": 1, "child_id": 4}, ...]
  final List<Map<String, int>> variantPayload;

  /// Color ID pour basic (optionnel)
  final int? colorId;

  // ── Payload pour l'API paiement ───────────────────────────────────────────
  /// Sélections d'options avec groupId+childId — pour /make-payment-restaurent
  final List<CartOptionPayload> optionSelections;

  const CartItem({
    required this.itemKey,
    required this.productId,
    required this.productName,
    this.thumbnail,
    required this.storeSlug,
    required this.unitPrice,
    required this.quantity,
    required this.devise,
    required this.productType,
    this.configSummary,
    this.selectedOptionIds = const [],
    this.variantPayload = const [],
    this.colorId,
    this.optionSelections = const [],
  });

  double get totalPrice => unitPrice * quantity;

  CartItem copyWith({int? quantity}) => CartItem(
        itemKey: itemKey,
        productId: productId,
        productName: productName,
        thumbnail: thumbnail,
        storeSlug: storeSlug,
        unitPrice: unitPrice,
        quantity: quantity ?? this.quantity,
        devise: devise,
        productType: productType,
        configSummary: configSummary,
        selectedOptionIds: selectedOptionIds,
        variantPayload: variantPayload,
        colorId: colorId,
        optionSelections: optionSelections,
      );

  /// Payload pour /cart/apply-coupon/{slug}
  Map<String, dynamic> toCouponPayload() {
    if (productType == 'customizable') {
      return {
        'id': productId,
        'quantity': quantity,
        'options': selectedOptionIds.map((id) => {'id': id}).toList(),
      };
    } else {
      return {
        'id': productId,
        'quantity': quantity,
        'variant': variantPayload,
        if (colorId != null) 'color': colorId,
      };
    }
  }

  /// Payload pour /make-payment-restaurent (products array)
  Map<String, dynamic> toPaymentPayload() {
    return {
      'id': productId,
      'quantity': quantity,
      'options': optionSelections.map((o) => o.toJson()).toList(),
    };
  }
}
