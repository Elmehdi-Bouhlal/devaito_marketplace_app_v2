import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../cart/data/models/cart_item_model.dart';
import '../models/payment_method_model.dart';
import '../models/payment_result_model.dart';

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  return PaymentRepository(ref.watch(apiClientProvider));
});

class PaymentRepository {
  final ApiClient _api;
  PaymentRepository(this._api);

  /// GET /payment-methods/{slug}
  Future<List<PaymentMethodModel>> getPaymentMethods(String storeSlug) async {
    final response = await _api.get(ApiConstants.paymentMethods(storeSlug));
    final body = response.data as Map<String, dynamic>;
    final data = body['data'] as List<dynamic>? ?? [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(PaymentMethodModel.fromJson)
        .toList();
  }

  /// POST /make-payment-restaurent
  /// Retourne un [PaymentResult] typé selon le provider :
  ///   - [CashOnDeliveryResult] → commande créée directement
  ///   - [StripePaymentResult]  → client_secret pour le payment sheet
  ///   - [PayPalPaymentResult]  → approval_url à ouvrir en WebView
  ///   - [CmiPaymentResult]     → payment_url à ouvrir en WebView
  Future<PaymentResult> makePayment({
    required String storeName,
    required int paymentMethodId,
    required List<CartItem> items,
    String? couponCode,
    String? customerName,
    String? customerAddress,
    String? customerPhone,
  }) async {
    final payload = <String, dynamic>{
      'store_name': storeName,
      'payment_method_id': paymentMethodId,
      'products': items.map((i) => i.toPaymentPayload()).toList(),
      if (couponCode != null && couponCode.isNotEmpty)
        'coupon_code': couponCode,
      if (customerName != null && customerName.isNotEmpty)
        'customer_name': customerName,
      if (customerAddress != null && customerAddress.isNotEmpty)
        'delivery_address': customerAddress,
      if (customerPhone != null && customerPhone.isNotEmpty)
        'customer_phone': customerPhone,
    };

    final response = await _api.post(ApiConstants.makePayment, data: payload);
    final body = response.data as Map<String, dynamic>;

    if (body['success'] == false) {
      final error = body['error'] as String? ??
          body['message'] as String? ??
          'Paiement refusé';
      throw PaymentException(error);
    }

    final data = body['data'] as Map<String, dynamic>? ?? {};
    // Log pour débugger le format de réponse par provider
    // ignore: avoid_print
    print('[PaymentRepository] makePayment response data: $data');
    return paymentResultFromJson(data);
  }
}

class PaymentException implements Exception {
  final String message;
  const PaymentException(this.message);
  @override
  String toString() => message;
}
