import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../data/models/product_detail_model.dart';
import '../../data/repositories/product_repository.dart';

// ── Paramètre du provider family ─────────────────────────────────────────────

class ProductDetailParams {
  final String slug;
  final int id;

  const ProductDetailParams({required this.slug, required this.id});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductDetailParams && other.slug == slug && other.id == id;

  @override
  int get hashCode => Object.hash(slug, id);
}

// ── State ─────────────────────────────────────────────────────────────────────

class ProductDetailState {
  final ProductDetailModel? product;
  final bool isLoading;
  final String? error;
  final int quantity;

  /// Pour customizable : Map(groupId → Set(optionId))
  final Map<int, Set<int>> selectedOptions;

  /// Pour basic : couleur sélectionnée
  final int? selectedColorId;

  /// Pour basic : Map(parentAttributeId → childAttributeId)
  final Map<int, int> selectedAttributes;

  const ProductDetailState({
    this.product,
    this.isLoading = true,
    this.error,
    this.quantity = 1,
    this.selectedOptions = const {},
    this.selectedColorId,
    this.selectedAttributes = const {},
  });

  // ── Prix calculé ─────────────────────────────────────────────────────────

  double get displayPrice {
    final p = product;
    if (p == null) return 0.0;
    if (p.isCustomizable) {
      double extra = 0.0;
      for (final group in p.optionsGroups) {
        final selected = selectedOptions[group.id] ?? {};
        for (final optId in selected) {
          try {
            extra += group.options.firstWhere((o) => o.id == optId).price;
          } catch (_) {}
        }
      }
      return p.price + extra;
    } else {
      if (p.hasVariant) {
        final variant = p.findVariant(selectedAttributes, selectedColorId);
        if (variant != null) return variant.price;
      }
      return p.price;
    }
  }

  double get totalPrice => displayPrice * quantity;

  // ── Validation ────────────────────────────────────────────────────────────

  bool get canAddToCart {
    final p = product;
    if (p == null || !p.isAvailable) return false;
    if (p.isCustomizable) {
      for (final group in p.optionsGroups) {
        if (group.isRequired) {
          final selected = selectedOptions[group.id] ?? {};
          if (selected.length < group.minOptions) return false;
        }
      }
      return true;
    } else {
      if (p.hasVariant) {
        if (p.hasColor && selectedColorId == null) return false;
        for (final group in p.attributeGroups) {
          if (!selectedAttributes.containsKey(group.parentId)) return false;
        }
      }
      return true;
    }
  }

  /// Message d'erreur de validation (null si tout est valide)
  String? get validationMessage {
    final p = product;
    if (p == null) return null;
    if (p.isCustomizable) {
      for (final group in p.optionsGroups) {
        if (group.isRequired) {
          final selected = selectedOptions[group.id] ?? {};
          if (selected.length < group.minOptions) {
            return 'Veuillez choisir au moins ${group.minOptions} option(s) pour « ${group.groupName} »';
          }
        }
      }
    } else if (p.hasVariant) {
      if (p.hasColor && selectedColorId == null) {
        return 'Veuillez sélectionner une couleur';
      }
      for (final group in p.attributeGroups) {
        if (!selectedAttributes.containsKey(group.parentId)) {
          return 'Veuillez sélectionner « ${group.name} »';
        }
      }
    }
    return null;
  }

  ProductDetailState copyWith({
    ProductDetailModel? product,
    bool? isLoading,
    String? error,
    int? quantity,
    Map<int, Set<int>>? selectedOptions,
    int? selectedColorId,
    bool clearColor = false,
    Map<int, int>? selectedAttributes,
  }) {
    return ProductDetailState(
      product: product ?? this.product,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      quantity: quantity ?? this.quantity,
      selectedOptions: selectedOptions ?? this.selectedOptions,
      selectedColorId:
          clearColor ? null : (selectedColorId ?? this.selectedColorId),
      selectedAttributes: selectedAttributes ?? this.selectedAttributes,
    );
  }
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class ProductDetailNotifier extends StateNotifier<ProductDetailState> {
  final Ref _ref;
  final String _slug;
  final int _id;

  ProductDetailNotifier(this._ref, this._slug, this._id)
      : super(const ProductDetailState()) {
    _load();
  }

  Future<void> _load() async {
    state = state.copyWith(isLoading: true);
    try {
      final repo = ProductRepository(_ref.read(apiClientProvider));
      final product = await repo.getProductDetail(_slug, _id);
      final minQty = product.minItemOnPurchase.clamp(1, 99);
      state = state.copyWith(
        product: product,
        isLoading: false,
        quantity: minQty,
        selectedOptions: {},
        selectedAttributes: {},
        clearColor: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Impossible de charger le produit. Vérifiez votre connexion.',
      );
    }
  }

  Future<void> retry() => _load();

  // ── Quantité ────────────────────────────────────────────────────────────

  void incrementQty() {
    final max = state.product?.maxItemOnPurchase ?? 99;
    if (state.quantity < max) {
      state = state.copyWith(quantity: state.quantity + 1);
    }
  }

  void decrementQty() {
    final min = (state.product?.minItemOnPurchase ?? 1).clamp(1, 99);
    if (state.quantity > min) {
      state = state.copyWith(quantity: state.quantity - 1);
    }
  }

  // ── Options (customizable) ───────────────────────────────────────────────

  void toggleOption(int groupId, int optionId) {
    final p = state.product;
    if (p == null) return;
    final group = p.optionsGroups.firstWhere((g) => g.id == groupId);

    final current = Map<int, Set<int>>.from(
      state.selectedOptions.map((k, v) => MapEntry(k, Set<int>.from(v))),
    );
    final groupSet = current[groupId] ?? <int>{};

    if (group.isRadio) {
      current[groupId] = {optionId};
    } else {
      if (groupSet.contains(optionId)) {
        groupSet.remove(optionId);
        current[groupId] = groupSet;
      } else if (groupSet.length < group.maxOptions) {
        groupSet.add(optionId);
        current[groupId] = groupSet;
      }
    }
    state = state.copyWith(selectedOptions: current);
  }

  // ── Couleur (basic) ──────────────────────────────────────────────────────

  void selectColor(int colorId) {
    state = state.copyWith(selectedColorId: colorId);
  }

  // ── Attribut (basic) ─────────────────────────────────────────────────────

  void selectAttribute(int parentId, int childId) {
    final updated = Map<int, int>.from(state.selectedAttributes)
      ..[parentId] = childId;
    state = state.copyWith(selectedAttributes: updated);
  }
}

// ── Provider ──────────────────────────────────────────────────────────────────

final productDetailProvider = StateNotifierProvider.autoDispose
    .family<ProductDetailNotifier, ProductDetailState, ProductDetailParams>(
  (ref, params) => ProductDetailNotifier(ref, params.slug, params.id),
);
