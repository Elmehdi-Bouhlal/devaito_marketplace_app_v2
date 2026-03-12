import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/order_model.dart';
import '../../data/repositories/orders_repository.dart';

// ── Orders list state ─────────────────────────────────────────────────────────

class OrdersState {
  final List<OrderSummaryModel> orders;
  final bool isLoading;
  final String? error;
  final bool hasLoaded;

  const OrdersState({
    this.orders = const [],
    this.isLoading = false,
    this.error,
    this.hasLoaded = false,
  });

  bool get isEmpty => !isLoading && hasLoaded && orders.isEmpty;
  bool get hasError => error != null;

  OrdersState copyWith({
    List<OrderSummaryModel>? orders,
    bool? isLoading,
    String? error,
    bool? hasLoaded,
    bool clearError = false,
  }) {
    return OrdersState(
      orders: orders ?? this.orders,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      hasLoaded: hasLoaded ?? this.hasLoaded,
    );
  }
}

// ── Orders list notifier ──────────────────────────────────────────────────────

class OrdersNotifier extends StateNotifier<OrdersState> {
  final OrdersRepository _repo;

  OrdersNotifier(this._repo) : super(const OrdersState());

  Future<void> loadOrders() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final orders = await _repo.getOrders();
      state = state.copyWith(
        orders: orders,
        isLoading: false,
        hasLoaded: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        hasLoaded: true,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final orders = await _repo.getOrders();
      state = state.copyWith(
        orders: orders,
        isLoading: false,
        hasLoaded: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }
}

// ── Orders list provider ──────────────────────────────────────────────────────

final ordersProvider =
    StateNotifierProvider.autoDispose<OrdersNotifier, OrdersState>((ref) {
  final notifier = OrdersNotifier(ref.watch(ordersRepositoryProvider));
  notifier.loadOrders();
  return notifier;
});

// ── Order detail state ────────────────────────────────────────────────────────

class OrderDetailState {
  final OrderDetailModel? order;
  final bool isLoading;
  final String? error;

  const OrderDetailState({
    this.order,
    this.isLoading = false,
    this.error,
  });

  bool get hasError => error != null;

  OrderDetailState copyWith({
    OrderDetailModel? order,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return OrderDetailState(
      order: order ?? this.order,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

// ── Order detail notifier ─────────────────────────────────────────────────────

class OrderDetailNotifier extends StateNotifier<OrderDetailState> {
  final OrdersRepository _repo;
  final String _storeName;
  final int _orderId;

  OrderDetailNotifier(this._repo, this._storeName, this._orderId)
      : super(const OrderDetailState());

  Future<void> loadDetail() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final detail = await _repo.getOrderDetail(
        storeName: _storeName,
        orderId: _orderId,
      );
      state = state.copyWith(order: detail, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }
}

// ── Order detail provider (keyed by store + id) ───────────────────────────────

typedef _OrderDetailKey = ({String store, int id});

final orderDetailProvider = StateNotifierProvider.autoDispose
    .family<OrderDetailNotifier, OrderDetailState, _OrderDetailKey>(
  (ref, key) {
    final notifier = OrderDetailNotifier(
      ref.watch(ordersRepositoryProvider),
      key.store,
      key.id,
    );
    notifier.loadDetail();
    return notifier;
  },
);
