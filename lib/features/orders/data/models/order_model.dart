// ── Order status ──────────────────────────────────────────────────────────────

enum OrderStatus {
  pending,
  confirmed,
  preparing,
  ready,
  delivering,
  delivered,
  cancelled,
  refunded,
  unknown;

  /// Accepte aussi les valeurs numériques du backend (delivery_status: int)
  /// 0=pending, 1=confirmed, 2=delivering, 3=delivered, 4=cancelled
  static OrderStatus fromValue(dynamic value) {
    if (value == null) return OrderStatus.unknown;
    // Valeur numérique (delivery_status: 0,1,2,3,4...)
    final asInt = value is int ? value : int.tryParse(value.toString());
    if (asInt != null) {
      return switch (asInt) {
        0 => OrderStatus.pending,
        1 => OrderStatus.confirmed,
        2 => OrderStatus.delivering,
        3 => OrderStatus.delivered,
        4 => OrderStatus.cancelled,
        5 => OrderStatus.refunded,
        _ => OrderStatus.unknown,
      };
    }
    // Valeur string
    return fromString(value.toString());
  }

  static OrderStatus fromString(String? value) {
    return switch (value?.toLowerCase()) {
      'pending' => OrderStatus.pending,
      'confirmed' || 'accepted' || 'processing' => OrderStatus.confirmed,
      'preparing' || 'in_preparation' => OrderStatus.preparing,
      'ready' || 'ready_for_pickup' => OrderStatus.ready,
      'delivering' || 'on_the_way' || 'shipped' || 'out_for_delivery' => OrderStatus.delivering,
      'delivered' || 'completed' => OrderStatus.delivered,
      'cancelled' || 'canceled' || 'rejected' => OrderStatus.cancelled,
      'refunded' => OrderStatus.refunded,
      _ => OrderStatus.unknown,
    };
  }

  String get label => switch (this) {
        OrderStatus.pending => 'En attente',
        OrderStatus.confirmed => 'Confirmée',
        OrderStatus.preparing => 'En préparation',
        OrderStatus.ready => 'Prête',
        OrderStatus.delivering => 'En livraison',
        OrderStatus.delivered => 'Livrée',
        OrderStatus.cancelled => 'Annulée',
        OrderStatus.refunded => 'Remboursée',
        OrderStatus.unknown => 'Inconnu',
      };

  bool get isActive => switch (this) {
        OrderStatus.pending ||
        OrderStatus.confirmed ||
        OrderStatus.preparing ||
        OrderStatus.ready ||
        OrderStatus.delivering =>
          true,
        _ => false,
      };

  bool get isTerminal => switch (this) {
        OrderStatus.delivered ||
        OrderStatus.cancelled ||
        OrderStatus.refunded =>
          true,
        _ => false,
      };

  /// Sequence index used for the progress timeline (0 = not started).
  int get progressIndex => switch (this) {
        OrderStatus.pending => 1,
        OrderStatus.confirmed => 2,
        OrderStatus.preparing => 3,
        OrderStatus.ready => 4,
        OrderStatus.delivering => 5,
        OrderStatus.delivered => 6,
        _ => 0,
      };
}

// ── Order summary (list item) ─────────────────────────────────────────────────

class OrderSummaryModel {
  final int id;
  final String? reference;
  final OrderStatus status;
  final double total;
  final double? deliveryFee;
  final int itemsCount;
  final String storeName; // slug
  final String? storeDisplayName;
  final String? storeLogo;
  final String? paymentMethod;
  final DateTime? createdAt;

  const OrderSummaryModel({
    required this.id,
    this.reference,
    required this.status,
    required this.total,
    this.deliveryFee,
    required this.itemsCount,
    required this.storeName,
    this.storeDisplayName,
    this.storeLogo,
    this.paymentMethod,
    this.createdAt,
  });

  factory OrderSummaryModel.fromJson(Map<String, dynamic> json) {
    // Nombre d'articles : clés possibles selon le backend
    final countRaw = json['total_products'] ??
        json['products_count'] ??
        json['items_count'] ??
        json['total_items'] ??
        (json['products'] is List ? (json['products'] as List).length : 0);
    final itemsCount =
        countRaw is int ? countRaw : int.tryParse(countRaw.toString()) ?? 0;

    // Statut : label string en priorité, sinon valeur numérique
    final statusLabel = json['delivery_status_label'] as String? ??
        json['status_label'] as String?;
    final statusVal = json['delivery_status'] ?? json['status'];
    final status = statusLabel != null
        ? OrderStatus.fromString(statusLabel)
        : OrderStatus.fromValue(statusVal);

    // slug du store (injecté par le repo lors du parsing)
    final storeName = json['store_name'] as String? ??
        json['restaurant_slug'] as String? ??
        json['slug'] as String? ??
        '';

    return OrderSummaryModel(
      id: json['id'] as int? ?? 0,
      reference: json['order_code'] as String? ??
          json['reference'] as String? ??
          json['order_number'] as String?,
      status: status,
      total: _parseDouble(
          json['total_payable_amount'] ?? json['total'] ?? json['total_price'] ?? 0),
      deliveryFee: json['delivery_fee'] != null
          ? _parseDouble(json['delivery_fee'])
          : null,
      itemsCount: itemsCount,
      storeName: storeName,
      storeDisplayName: json['store_display_name'] as String? ??
          json['store_title'] as String?,
      storeLogo: json['store_logo'] as String? ??
          json['logo'] as String?,
      paymentMethod: json['payment_method'] as String? ??
          json['payment_type'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}

// ── Order product line ────────────────────────────────────────────────────────

class OrderProductModel {
  final int id;
  final String name;
  final int quantity;
  final double unitPrice;
  final double lineTotal;
  final String? imageUrl;
  final String? options; // e.g. "Taille: L, Couleur: Rouge"

  const OrderProductModel({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    this.imageUrl,
    this.options,
  });

  factory OrderProductModel.fromJson(Map<String, dynamic> json) {
    final qtyRaw = json['quantity'];
    final qty = qtyRaw is int ? qtyRaw : int.tryParse(qtyRaw.toString()) ?? 1;

    final price = _parseDouble(
        json['unit_price'] ?? json['price'] ?? json['unit_amount'] ?? 0);
    final total = json['total'] != null
        ? _parseDouble(json['total'])
        : price * qty;

    // id : product_id ou id
    final id = json['product_id'] as int? ??
        json['id'] as int? ?? 0;

    return OrderProductModel(
      id: id,
      name: json['name'] as String? ??
          json['product_name'] as String? ??
          'Produit',
      quantity: qty,
      unitPrice: price,
      lineTotal: total,
      imageUrl: json['image'] as String? ??
          json['image_url'] as String? ??
          json['photo'] as String?,
      options: json['options'] as String? ??
          json['variant'] as String? ??
          json['description'] as String?,
    );
  }
}

// ── Status history entry ──────────────────────────────────────────────────────

class OrderStatusHistoryModel {
  final OrderStatus status;
  final DateTime? timestamp;
  final String? note;

  const OrderStatusHistoryModel({
    required this.status,
    this.timestamp,
    this.note,
  });

  factory OrderStatusHistoryModel.fromJson(Map<String, dynamic> json) {
    final statusVal = json['delivery_status'] ?? json['status'] ?? json['state'];
    return OrderStatusHistoryModel(
      status: OrderStatus.fromValue(statusVal),
      timestamp: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      note: json['note'] as String? ?? json['message'] as String?,
    );
  }
}

// ── Full order detail ─────────────────────────────────────────────────────────

class OrderDetailModel {
  final int id;
  final String? reference;
  final OrderStatus status;

  // Financials
  final double subtotal;
  final double deliveryFee;
  final double discount;
  final double total;

  // Store
  final String storeName;
  final String? storeDisplayName;
  final String? storeLogo;
  final String? storeAddress;

  // Customer
  final String? customerName;
  final String? customerAddress;
  final String? customerPhone;

  // Payment
  final String? paymentMethod;
  final String? transactionId;

  // Products
  final List<OrderProductModel> products;

  // Timeline
  final List<OrderStatusHistoryModel> statusHistory;

  // Dates
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // Raw notes
  final String? notes;

  // Extra backend fields
  final String? currency;
  final bool canCancel;

  const OrderDetailModel({
    required this.id,
    this.reference,
    required this.status,
    required this.subtotal,
    required this.deliveryFee,
    required this.discount,
    required this.total,
    required this.storeName,
    this.storeDisplayName,
    this.storeLogo,
    this.storeAddress,
    this.customerName,
    this.customerAddress,
    this.customerPhone,
    this.paymentMethod,
    this.transactionId,
    required this.products,
    required this.statusHistory,
    this.createdAt,
    this.updatedAt,
    this.notes,
    this.currency,
    this.canCancel = false,
  });

  factory OrderDetailModel.fromJson(Map<String, dynamic> json) {
    // ── Products ─────────────────────────────────────────────────────────────
    // Backend: "products": { "data": [...] }  ou  "products": [...]
    dynamic productsRaw = json['products'] ?? json['order_products'] ?? [];
    if (productsRaw is Map<String, dynamic>) {
      productsRaw = productsRaw['data'] ?? productsRaw['items'] ?? [];
    }
    final products = (productsRaw as List)
        .whereType<Map<String, dynamic>>()
        .map(OrderProductModel.fromJson)
        .toList();

    // ── Status history ────────────────────────────────────────────────────────
    // Construit depuis les tracking_list de chaque produit (backend actuel)
    // ou depuis un champ dédié si présent
    final List<OrderStatusHistoryModel> history = [];
    final rawHistory = json['status_history'] ?? json['histories'];
    if (rawHistory is List) {
      history.addAll(rawHistory
          .whereType<Map<String, dynamic>>()
          .map(OrderStatusHistoryModel.fromJson));
    } else if (products.isNotEmpty) {
      // Récupère la tracking_list du premier produit comme historique
      final firstProductRaw = productsRaw is List && productsRaw.isNotEmpty
          ? productsRaw.first as Map<String, dynamic>?
          : null;
      if (firstProductRaw != null) {
        final trackingList = firstProductRaw['tracking_list'];
        if (trackingList is List) {
          for (final entry in trackingList) {
            if (entry is Map<String, dynamic>) {
              history.add(OrderStatusHistoryModel(
                status: OrderStatus.pending, // statut initial
                timestamp: entry['date'] != null
                    ? DateTime.tryParse(entry['date'].toString())
                    : null,
                note: entry['message'] as String?,
              ));
            }
          }
        }
      }
    }

    // ── Financials ────────────────────────────────────────────────────────────
    final subtotal = _parseDouble(
        json['sub_total'] ?? json['subtotal'] ?? 0);
    final deliveryFee = _parseDouble(
        json['total_delivery_cost'] ?? json['delivery_fee'] ?? json['shipping_fee'] ?? 0);
    final discount = _parseDouble(
        json['total_discount'] ?? json['discount'] ?? 0);
    final total = _parseDouble(
        json['total_payable_amount'] ?? json['total'] ??
        (subtotal + deliveryFee - discount));

    // ── Status ────────────────────────────────────────────────────────────────
    // Priorité : label string > valeur numérique
    final statusLabel = json['delivery_status_label'] as String? ??
        json['status'] as String?;
    final statusVal = json['delivery_status'];
    final status = statusLabel != null
        ? OrderStatus.fromString(statusLabel)
        : OrderStatus.fromValue(statusVal);

    // ── Customer info (billing_details / shipping_details) ────────────────────
    final billing = json['billing_details'] as Map<String, dynamic>?;
    final shipping = json['shipping_details'] as Map<String, dynamic>?;
    final customerName = json['customer_name'] as String? ??
        billing?['name'] as String? ??
        shipping?['name'] as String?;
    final customerAddress = json['delivery_address'] as String? ??
        json['customer_address'] as String? ??
        billing?['address'] as String? ??
        shipping?['address'] as String?;
    final customerPhone = json['customer_phone'] as String? ??
        billing?['phone'] as String? ??
        shipping?['phone'] as String?;

    // ── Date ──────────────────────────────────────────────────────────────────
    final createdStr = json['order_date'] as String? ??
        json['created_at'] as String?;

    return OrderDetailModel(
      id: json['id'] as int? ?? 0,
      reference: json['order_code'] as String? ??
          json['reference'] as String? ??
          json['order_number'] as String?,
      status: status,
      subtotal: subtotal,
      deliveryFee: deliveryFee,
      discount: discount,
      total: total,
      storeName: json['store_name'] as String? ??
          json['restaurant_slug'] as String? ?? '',
      storeDisplayName: json['store_display_name'] as String? ??
          json['restaurant_name'] as String?,
      storeLogo: json['store_logo'] as String? ??
          json['restaurant_logo'] as String? ??
          json['logo'] as String?,
      storeAddress: json['store_address'] as String?,
      customerName: customerName,
      customerAddress: customerAddress,
      customerPhone: customerPhone,
      paymentMethod: json['payment_method'] as String? ??
          json['payment_type'] as String?,
      transactionId: json['transaction_id'] as String?,
      products: products,
      statusHistory: history,
      createdAt: createdStr != null ? DateTime.tryParse(createdStr) : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
      notes: json['note'] as String? ?? json['notes'] as String?,
      currency: json['currency'] as String? ??
          json['currency_code'] as String?,
      canCancel: (json['can_cancel'] == 1 || json['can_cancel'] == true),
    );
  }
}

// ── Helper ────────────────────────────────────────────────────────────────────

double _parseDouble(dynamic value) {
  if (value == null) return 0.0;
  if (value is double) return value;
  if (value is int) return value.toDouble();
  return double.tryParse(value.toString()) ?? 0.0;
}
