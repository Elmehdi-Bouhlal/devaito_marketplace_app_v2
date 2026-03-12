import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../data/models/cart_item_model.dart';
import '../../data/models/coupon_result_model.dart';
import '../../data/repositories/cart_repository.dart';

// ── Registry global : slugs ayant un panier non-vide ─────────────────────────

final cartRegistryProvider = StateProvider<Set<String>>((ref) => const {});

// ── State ─────────────────────────────────────────────────────────────────────

class CartState {
  final List<CartItem> items;
  final String? appliedCouponCode;
  final CouponResult? couponResult;
  final bool isApplyingCoupon;
  final String? couponError;
  final String? storeLogoUrl;
  final String? storeName;

  const CartState({
    this.items = const [],
    this.appliedCouponCode,
    this.couponResult,
    this.isApplyingCoupon = false,
    this.couponError,
    this.storeLogoUrl,
    this.storeName,
  });

  // ── Calculs ───────────────────────────────────────────────────────────────

  bool get isEmpty => items.isEmpty;
  int get itemCount => items.length;
  int get totalQuantity => items.fold(0, (s, i) => s + i.quantity);
  String get devise => items.isEmpty ? '' : items.first.devise;

  /// Sous-total local (avant coupon)
  double get subtotal => items.fold(0.0, (s, i) => s + i.totalPrice);

  /// Remise issue du coupon (0 si aucun)
  double get discount => couponResult?.discountAmount ?? 0.0;

  /// Total final : price du coupon si appliqué, sinon subtotal local
  double get total => couponResult?.finalPrice ?? subtotal;

  bool get hasCoupon => couponResult != null;

  CartState copyWith({
    List<CartItem>? items,
    String? appliedCouponCode,
    CouponResult? couponResult,
    bool? isApplyingCoupon,
    String? couponError,
    String? storeLogoUrl,
    String? storeName,
    bool clearCoupon = false,
    bool clearCouponError = false,
  }) {
    return CartState(
      items: items ?? this.items,
      appliedCouponCode:
          clearCoupon ? null : (appliedCouponCode ?? this.appliedCouponCode),
      couponResult: clearCoupon ? null : (couponResult ?? this.couponResult),
      isApplyingCoupon: isApplyingCoupon ?? this.isApplyingCoupon,
      couponError: clearCouponError
          ? null
          : (couponError ?? this.couponError),
      storeLogoUrl: storeLogoUrl ?? this.storeLogoUrl,
      storeName: storeName ?? this.storeName,
    );
  }
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class CartNotifier extends StateNotifier<CartState> {
  final Ref _ref;
  final String _slug;

  CartNotifier(this._ref, this._slug) : super(const CartState());

  // ── Info du store (logo + nom) ────────────────────────────────────────────

  void setStoreInfo({required String logoUrl, required String name}) {
    if (state.storeLogoUrl == logoUrl && state.storeName == name) return;
    state = state.copyWith(storeLogoUrl: logoUrl, storeName: name);
  }

  // ── Helpers registry ──────────────────────────────────────────────────────

  void _register() {
    _ref.read(cartRegistryProvider.notifier).update(
          (s) => {...s, _slug},
        );
  }

  void _unregisterIfEmpty() {
    if (state.isEmpty) {
      _ref.read(cartRegistryProvider.notifier).update((s) {
        final updated = Set<String>.from(s);
        updated.remove(_slug);
        return updated;
      });
    }
  }

  // ── Panier ────────────────────────────────────────────────────────────────

  /// Ajoute un article. Si la même combinaison existe déjà (même itemKey),
  /// augmente la quantité.
  void addItem(CartItem item) {
    final existing = state.items.indexWhere((i) => i.itemKey == item.itemKey);
    List<CartItem> updated;

    if (existing != -1) {
      updated = List.from(state.items);
      final old = updated[existing];
      updated[existing] = old.copyWith(quantity: old.quantity + item.quantity);
    } else {
      updated = [...state.items, item];
    }

    // Invalider le coupon si le panier change
    state = state.copyWith(items: updated, clearCoupon: true);
    _register();
  }

  /// Modifie la quantité d'un article (supprime si qty <= 0).
  void updateQty(String itemKey, int newQty) {
    List<CartItem> updated;
    if (newQty <= 0) {
      updated = state.items.where((i) => i.itemKey != itemKey).toList();
    } else {
      updated = state.items.map((i) {
        return i.itemKey == itemKey ? i.copyWith(quantity: newQty) : i;
      }).toList();
    }
    state = state.copyWith(items: updated, clearCoupon: true);
    _unregisterIfEmpty();
  }

  /// Supprime un article par sa clé.
  void removeItem(String itemKey) {
    final updated = state.items.where((i) => i.itemKey != itemKey).toList();
    state = state.copyWith(items: updated, clearCoupon: true);
    _unregisterIfEmpty();
  }

  /// Vide le panier (conserve storeLogoUrl et storeName).
  void clearCart() {
    state = CartState(
      storeLogoUrl: state.storeLogoUrl,
      storeName: state.storeName,
    );
    _ref.read(cartRegistryProvider.notifier).update((s) {
      final updated = Set<String>.from(s);
      updated.remove(_slug);
      return updated;
    });
  }

  // ── Coupon ────────────────────────────────────────────────────────────────

  Future<void> applyCoupon(String couponCode) async {
    if (state.items.isEmpty) return;
    final code = couponCode.trim();
    if (code.isEmpty) return;

    state = state.copyWith(
      isApplyingCoupon: true,
      clearCouponError: true,
      clearCoupon: true,
    );

    try {
      final repo = CartRepository(_ref.read(apiClientProvider));
      final result = await repo.applyCoupon(
        storeSlug: _slug,
        couponCode: code,
        items: state.items,
      );
      state = state.copyWith(
        couponResult: result,
        appliedCouponCode: code,
        isApplyingCoupon: false,
      );
    } catch (e) {
      state = state.copyWith(
        isApplyingCoupon: false,
        couponError: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  void removeCoupon() {
    state = state.copyWith(clearCoupon: true);
  }
}

// ── Provider (par store, persiste pendant la session) ─────────────────────────

final cartProvider =
    StateNotifierProvider.family<CartNotifier, CartState, String>(
  (ref, slug) => CartNotifier(ref, slug),
);
