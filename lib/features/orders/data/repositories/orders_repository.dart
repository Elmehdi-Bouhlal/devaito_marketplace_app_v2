import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/constants/api_constants.dart';
import '../models/order_model.dart';

final ordersRepositoryProvider = Provider<OrdersRepository>((ref) {
  return OrdersRepository(ref.watch(apiClientProvider));
});

class OrdersRepository {
  final ApiClient _api;
  OrdersRepository(this._api);

  /// GET /restaurent/order
  /// Retourne la liste des commandes de l'utilisateur connecté.
  Future<List<OrderSummaryModel>> getOrders() async {
    try {
      final response = await _api.get(ApiConstants.orders);
      return _parseOrderList(response.data);
    } on DioException catch (e) {
      throw OrdersException(e.userMessage);
    }
  }

  /// GET /restaurent/order/{store_name}/{id}
  /// Retourne le détail d'une commande.
  Future<OrderDetailModel> getOrderDetail({
    required String storeName,
    required int orderId,
  }) async {
    try {
      final response = await _api.get(
        ApiConstants.orderDetail(storeName, orderId),
      );
      final raw = response.data;
      if (raw is Map<String, dynamic>) {
        // { "success": false, "message": "..." }
        if (raw['success'] == false) {
          throw OrdersException(
              (raw['message'] ?? raw['error'] ?? 'Erreur inconnue').toString());
        }
        final data = raw['data'] ?? raw['order'] ?? raw;
        return OrderDetailModel.fromJson(data as Map<String, dynamic>);
      }
      throw const OrdersException('Format de réponse invalide');
    } on DioException catch (e) {
      throw OrdersException(e.userMessage);
    }
  }

  // ── Helper : parse flexible list response ─────────────────────────────────

  List<OrderSummaryModel> _parseOrderList(dynamic raw) {
    // Cas 1 : liste directe [ {...}, {...} ]
    if (raw is List) return _mapList(raw);

    if (raw is Map<String, dynamic>) {
      // Erreur API explicite
      if (raw['success'] == false) {
        final msg = raw['message'] ?? raw['error'] ?? 'Erreur inconnue';
        throw OrdersException(msg.toString());
      }

      final inner = raw['data'] ?? raw['orders'] ?? raw['result'];

      // Cas 2 : { "data": [ {...} ] }  — liste directe dans data
      if (inner is List) return _mapList(inner);

      // Cas 3 : { "data": { "orders": [...] } }  — map simple
      if (inner is Map<String, dynamic>) {
        final nested = inner['orders'] ?? inner['data'] ?? inner['items'];
        if (nested is List) return _mapList(nested);

        // Cas 4 (notre backend) :
        // { "data": { "mcdonalds": { "store_database": "...", "logo": "...", "orders": [...] },
        //             "pizza":     { ... } } }
        // Chaque clé est un slug de store contenant { orders: [...] }
        return _parseNestedStoreMap(inner);
      }
    }

    // ignore: avoid_print
    print('[OrdersRepo] aucun format reconnu pour: ${raw.runtimeType}');
    return [];
  }

  /// Cas backend réel : data est un Map dont chaque valeur est { logo, orders: [...] }
  List<OrderSummaryModel> _parseNestedStoreMap(Map<String, dynamic> storesMap) {
    final allOrders = <OrderSummaryModel>[];

    for (final storeSlug in storesMap.keys) {
      final storeData = storesMap[storeSlug];
      if (storeData is! Map<String, dynamic>) continue;

      final ordersRaw = storeData['orders'];
      if (ordersRaw is! List) continue;

      // Infos du store à injecter dans chaque commande
      final logo = storeData['logo'] as String?;
      final displayName = storeData['store_name'] as String?;
      // store_database = slug court ex: "mcdonalds"
      final dbSlug = storeData['store_database'] as String? ?? storeSlug;

      for (final order in ordersRaw) {
        if (order is! Map<String, dynamic>) continue;
        // On enrichit la commande avec les infos du store
        final enriched = Map<String, dynamic>.from(order)
          ..['store_name'] = dbSlug
          ..['store_display_name'] = displayName
          ..['store_logo'] = logo;
        allOrders.add(OrderSummaryModel.fromJson(enriched));
      }
    }

    // Trier du plus récent au plus ancien
    allOrders.sort((a, b) {
      if (a.createdAt == null && b.createdAt == null) return 0;
      if (a.createdAt == null) return 1;
      if (b.createdAt == null) return -1;
      return b.createdAt!.compareTo(a.createdAt!);
    });

    return allOrders;
  }

  List<OrderSummaryModel> _mapList(List raw) {
    return raw
        .whereType<Map<String, dynamic>>()
        .map(OrderSummaryModel.fromJson)
        .toList();
  }
}

class OrdersException implements Exception {
  final String message;
  const OrdersException(this.message);
  @override
  String toString() => message;
}
