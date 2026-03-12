/// Résultat retourné par l'API /make-payment-restaurent
/// Chaque provider retourne une structure différente.
sealed class PaymentResult {
  const PaymentResult();
}

// ── Cash on Delivery ──────────────────────────────────────────────────────────
// {"provider":"cash_on_delivery","message":"Order created successfully",
//  "order_id":209,"cross_store":false}

final class CashOnDeliveryResult extends PaymentResult {
  final String message;
  final int orderId;
  final bool crossStore;

  const CashOnDeliveryResult({
    required this.message,
    required this.orderId,
    required this.crossStore,
  });

  factory CashOnDeliveryResult.fromJson(Map<String, dynamic> json) =>
      CashOnDeliveryResult(
        message: json['message'] as String? ?? 'Commande créée avec succès',
        orderId: json['order_id'] as int? ?? 0,
        crossStore: json['cross_store'] as bool? ?? false,
      );
}

// ── Stripe ────────────────────────────────────────────────────────────────────
// {"provider":"stripe","client_secret":"pi_xxx_secret_xxx",
//  "public_key":"pk_test_xxx","transaction_id":340,
//  "amount":409.2,"payment_intent_id":"pi_xxx"}

final class StripePaymentResult extends PaymentResult {
  final String clientSecret;
  final String publicKey;
  final int transactionId;
  final double amount;
  final String paymentIntentId;

  const StripePaymentResult({
    required this.clientSecret,
    required this.publicKey,
    required this.transactionId,
    required this.amount,
    required this.paymentIntentId,
  });

  factory StripePaymentResult.fromJson(Map<String, dynamic> json) =>
      StripePaymentResult(
        clientSecret: json['client_secret'] as String,
        publicKey: json['public_key'] as String,
        transactionId: json['transaction_id'] as int,
        amount: (json['amount'] as num).toDouble(),
        paymentIntentId: json['payment_intent_id'] as String,
      );
}

// ── PayPal ────────────────────────────────────────────────────────────────────
// {"provider":"paypal","transaction_id":341,"order_id":"3FW37472UD418771H",
//  "status":"CREATED","amount":"409.20","currency":"USD",
//  "approval_url":"https://www.sandbox.paypal.com/checkoutnow?token=..."}

final class PayPalPaymentResult extends PaymentResult {
  final int transactionId;
  final String paypalOrderId;
  final String approvalUrl;
  final String amount;
  final String currency;

  const PayPalPaymentResult({
    required this.transactionId,
    required this.paypalOrderId,
    required this.approvalUrl,
    required this.amount,
    required this.currency,
  });

  factory PayPalPaymentResult.fromJson(Map<String, dynamic> json) =>
      PayPalPaymentResult(
        transactionId: json['transaction_id'] as int,
        paypalOrderId: json['order_id'] as String,
        approvalUrl: json['approval_url'] as String,
        amount: json['amount'] as String,
        currency: json['currency'] as String,
      );
}

// ── CMI (Centre Monétique Interbancaire) ──────────────────────────────────────
// Le backend retourne un formulaire POST à soumettre (pas une URL directe).
// Réponse réelle :
// {
//   "provider": "cmi",
//   "gateway_url": "https://testpayment.cmi.co.ma/fim/est3Dgate",
//   "form_data": {
//     "clientid": "...", "storetype": "3D_PAY_HOSTING", "amount": "409.20",
//     "oid": "123456", "HASH": "base64hash==", ... (tous les champs CMI)
//   }
// }
// Le WebView génère une page HTML avec un <form method="POST"> et auto-soumet.

final class CmiPaymentResult extends PaymentResult {
  /// URL de la passerelle CMI (sandbox ou production)
  final String gatewayUrl;

  /// Tous les champs du formulaire CMI (clientid, storetype, HASH, etc.)
  final Map<String, String> formData;

  const CmiPaymentResult({
    required this.gatewayUrl,
    required this.formData,
  });

  factory CmiPaymentResult.fromJson(Map<String, dynamic> json) {
    final rawFormData = json['form_data'] as Map<String, dynamic>? ?? {};
    return CmiPaymentResult(
      gatewayUrl: json['gateway_url'] as String? ?? '',
      formData: rawFormData.map(
        (key, value) => MapEntry(key, value?.toString() ?? ''),
      ),
    );
  }
}

// ── Factory ───────────────────────────────────────────────────────────────────

PaymentResult paymentResultFromJson(Map<String, dynamic> data) {
  final provider = data['provider'] as String?;
  switch (provider) {
    case 'cash_on_delivery':
      return CashOnDeliveryResult.fromJson(data);
    case 'stripe':
      return StripePaymentResult.fromJson(data);
    case 'paypal':
      return PayPalPaymentResult.fromJson(data);
    case 'cmi':
      return CmiPaymentResult.fromJson(data);
    default:
      // Fallback : si la réponse contient order_id sans provider connu
      if (data.containsKey('order_id') && !data.containsKey('approval_url')) {
        return CashOnDeliveryResult.fromJson(data);
      }
      throw Exception('Fournisseur de paiement inconnu : $provider');
  }
}
