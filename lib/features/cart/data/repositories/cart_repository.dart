import '../../../../core/api/api_client.dart';
import '../../../../core/constants/api_constants.dart';
import '../models/cart_item_model.dart';
import '../models/coupon_result_model.dart';

class CartRepository {
  final ApiClient _api;
  CartRepository(this._api);

  /// POST /cart/apply-coupon/{slug}
  /// Retourne [CouponResult] si succès, ou lance une exception avec le message d'erreur.
  Future<CouponResult> applyCoupon({
    required String storeSlug,
    required String couponCode,
    required List<CartItem> items,
  }) async {
    final payload = {
      'coupon_code': couponCode,
      'items': items.map((i) => i.toCouponPayload()).toList(),
    };

    final response = await _api.post(
      ApiConstants.applyCoupon(storeSlug),
      data: payload,
    );

    final body = response.data as Map<String, dynamic>;
    final success = body['success'] == true;

    if (!success) {
      final error = body['error'] as String? ?? 'Coupon invalide';
      throw Exception(error);
    }

    return CouponResult.fromJson(body['data'] as Map<String, dynamic>);
  }
}
