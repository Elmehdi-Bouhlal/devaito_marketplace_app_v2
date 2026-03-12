/// Résultat d'un coupon appliqué avec succès.
class CouponResult {
  final double originalPrice;
  final double discountAmount;
  final double finalPrice;
  final String currencySymbol;
  final String couponCode;

  const CouponResult({
    required this.originalPrice,
    required this.discountAmount,
    required this.finalPrice,
    required this.currencySymbol,
    required this.couponCode,
  });

  factory CouponResult.fromJson(Map<String, dynamic> j) => CouponResult(
        originalPrice: (j['original_price'] as num).toDouble(),
        discountAmount: (j['discount_amount'] as num).toDouble(),
        finalPrice: (j['final_price'] as num).toDouble(),
        currencySymbol: j['currency_symbol'] as String? ?? '',
        couponCode: j['coupon_code'] as String? ?? '',
      );
}
