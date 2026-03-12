import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../data/models/payment_method_model.dart';
import '../../data/models/payment_result_model.dart';
import '../../data/repositories/payment_repository.dart';
import '../../../cart/domain/providers/cart_provider.dart';

// ── State ─────────────────────────────────────────────────────────────────────

class CheckoutState {
  final List<PaymentMethodModel> paymentMethods;
  final int? selectedPaymentMethodId;

  final String customerName;
  final String customerPhone;
  final String customerAddress;
  final LatLng? customerLatLng;

  final bool isLoadingMethods;
  final bool isPlacingOrder;
  final String? methodsError;
  final String? orderError;
  final bool orderPlaced;

  const CheckoutState({
    this.paymentMethods = const [],
    this.selectedPaymentMethodId,
    this.customerName = '',
    this.customerPhone = '',
    this.customerAddress = '',
    this.customerLatLng,
    this.isLoadingMethods = false,
    this.isPlacingOrder = false,
    this.methodsError,
    this.orderError,
    this.orderPlaced = false,
  });

  bool get hasPaymentMethods => paymentMethods.isNotEmpty;

  bool get canPlaceOrder =>
      selectedPaymentMethodId != null &&
      customerName.trim().isNotEmpty &&
      customerAddress.trim().isNotEmpty &&
      !isPlacingOrder;

  CheckoutState copyWith({
    List<PaymentMethodModel>? paymentMethods,
    int? Function()? selectedPaymentMethodId,
    String? customerName,
    String? customerPhone,
    String? customerAddress,
    LatLng? Function()? customerLatLng,
    bool? isLoadingMethods,
    bool? isPlacingOrder,
    String? methodsError,
    String? orderError,
    bool? orderPlaced,
    bool clearOrderError = false,
  }) {
    return CheckoutState(
      paymentMethods: paymentMethods ?? this.paymentMethods,
      selectedPaymentMethodId: selectedPaymentMethodId != null
          ? selectedPaymentMethodId()
          : this.selectedPaymentMethodId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      customerAddress: customerAddress ?? this.customerAddress,
      customerLatLng:
          customerLatLng != null ? customerLatLng() : this.customerLatLng,
      isLoadingMethods: isLoadingMethods ?? this.isLoadingMethods,
      isPlacingOrder: isPlacingOrder ?? this.isPlacingOrder,
      methodsError: methodsError,
      orderError: clearOrderError ? null : (orderError ?? this.orderError),
      orderPlaced: orderPlaced ?? this.orderPlaced,
    );
  }
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class CheckoutNotifier extends StateNotifier<CheckoutState> {
  final PaymentRepository _repo;
  final Ref _ref;
  final String _slug;

  CheckoutNotifier(this._repo, this._ref, this._slug)
      : super(const CheckoutState());

  Future<void> loadPaymentMethods() async {
    state = state.copyWith(isLoadingMethods: true, methodsError: null);
    try {
      final methods = await _repo.getPaymentMethods(_slug);
      state = state.copyWith(
        paymentMethods: methods,
        isLoadingMethods: false,
        // Auto-sélection du premier
        selectedPaymentMethodId:
            methods.isNotEmpty ? () => methods.first.id : null,
      );
    } catch (e) {
      state = state.copyWith(
        isLoadingMethods: false,
        methodsError: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  void selectPaymentMethod(int id) {
    state = state.copyWith(selectedPaymentMethodId: () => id);
  }

  void updateCustomerName(String v) => state = state.copyWith(customerName: v);
  void updateCustomerPhone(String v) =>
      state = state.copyWith(customerPhone: v);
  void updateCustomerAddress(String v) =>
      state = state.copyWith(customerAddress: v);
  void updateCustomerLatLng(LatLng latlng) =>
      state = state.copyWith(customerLatLng: () => latlng);

  /// Lance le paiement via l'API.
  ///
  /// Retourne un [PaymentResult] typé pour que l'UI puisse gérer
  /// le flux approprié (sheet Stripe, WebView PayPal/CMI, ou succès direct).
  ///
  /// Pour [CashOnDeliveryResult] : le panier est vidé et [orderPlaced] = true
  /// immédiatement (succès sans action supplémentaire).
  ///
  /// Pour les autres providers : l'UI gère la suite (payment sheet / WebView).
  /// Le panier sera vidé par l'UI après confirmation du paiement.
  ///
  /// Retourne `null` en cas d'erreur (l'erreur est dans [state.orderError]).
  Future<PaymentResult?> placeOrder() async {
    if (!state.canPlaceOrder) return null;

    final cartState = _ref.read(cartProvider(_slug));
    if (cartState.isEmpty) return null;

    state = state.copyWith(isPlacingOrder: true, clearOrderError: true);
    try {
      final result = await _repo.makePayment(
        storeName: _slug,
        paymentMethodId: state.selectedPaymentMethodId!,
        items: cartState.items,
        couponCode: cartState.appliedCouponCode,
        customerName: state.customerName,
        customerAddress: state.customerAddress,
        customerPhone: state.customerPhone,
      );

      state = state.copyWith(isPlacingOrder: false);

      // Cash on delivery : la commande est créée, on finalise ici
      if (result is CashOnDeliveryResult) {
        _ref.read(cartProvider(_slug).notifier).clearCart();
        state = state.copyWith(orderPlaced: true);
      }
      // Pour Stripe / PayPal / CMI : l'UI gère le reste

      return result;
    } catch (e) {
      state = state.copyWith(
        isPlacingOrder: false,
        orderError: e.toString().replaceFirst('Exception: ', ''),
      );
      return null;
    }
  }

  /// Appelé par l'UI après un paiement Stripe/PayPal/CMI réussi
  void markOrderPlaced() {
    _ref.read(cartProvider(_slug).notifier).clearCart();
    state = state.copyWith(orderPlaced: true);
  }
}

// ── Provider (par slug de store) ──────────────────────────────────────────────

final checkoutProvider = StateNotifierProvider.autoDispose
    .family<CheckoutNotifier, CheckoutState, String>(
  (ref, slug) {
    final notifier = CheckoutNotifier(
      ref.watch(paymentRepositoryProvider),
      ref,
      slug,
    );
    notifier.loadPaymentMethods();
    return notifier;
  },
);
