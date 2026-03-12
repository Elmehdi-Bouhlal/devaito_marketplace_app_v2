import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../data/models/product_model.dart';
import '../../data/models/product_category_model.dart';
import '../../data/repositories/restaurant_repository.dart';

// ── Sentinel pour nullable copyWith ──────────────────────────────────────────
const _none = Object();

// ── State ─────────────────────────────────────────────────────────────────────

class RestaurantState {
  final String slug;
  final String? storeLogo;
  final String? storeAddress;
  final List<ProductModel> products;
  final List<ProductCategoryModel> categories;
  final String? selectedCategorySlug; // null = "Tous"
  final int currentPage;
  final int lastPage;
  final bool isLoadingInitial;
  final bool isLoadingMore;
  final bool isLoadingCategories;
  final String? error;

  const RestaurantState({
    required this.slug,
    this.storeLogo,
    this.storeAddress,
    this.products = const [],
    this.categories = const [],
    this.selectedCategorySlug,
    this.currentPage = 1,
    this.lastPage = 1,
    this.isLoadingInitial = false,
    this.isLoadingMore = false,
    this.isLoadingCategories = false,
    this.error,
  });

  factory RestaurantState.initial(String slug) => RestaurantState(
        slug: slug,
        isLoadingInitial: true,
        isLoadingCategories: true,
      );

  // ── Computed ───────────────────────────────────────────────────────────────

  bool get hasMore => currentPage < lastPage;
  bool get isEmpty =>
      !isLoadingInitial && products.isEmpty && error == null;
  bool get hasCategoryFilter => selectedCategorySlug != null;
  bool get hasError => error != null;

  RestaurantState copyWith({
    String? storeLogo,
    String? storeAddress,
    List<ProductModel>? products,
    List<ProductCategoryModel>? categories,
    Object? selectedCategorySlug = _none, // permet de passer null explicitement
    int? currentPage,
    int? lastPage,
    bool? isLoadingInitial,
    bool? isLoadingMore,
    bool? isLoadingCategories,
    Object? error = _none,
  }) {
    return RestaurantState(
      slug: slug,
      storeLogo: storeLogo ?? this.storeLogo,
      storeAddress: storeAddress ?? this.storeAddress,
      products: products ?? this.products,
      categories: categories ?? this.categories,
      selectedCategorySlug: selectedCategorySlug == _none
          ? this.selectedCategorySlug
          : selectedCategorySlug as String?,
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      isLoadingInitial: isLoadingInitial ?? this.isLoadingInitial,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isLoadingCategories: isLoadingCategories ?? this.isLoadingCategories,
      error: error == _none ? this.error : error as String?,
    );
  }
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class RestaurantNotifier extends StateNotifier<RestaurantState> {
  final RestaurantRepository _repo;

  RestaurantNotifier(String slug, this._repo)
      : super(RestaurantState.initial(slug)) {
    _loadInitial();
  }

  // ── Chargement initial (parallèle : produits + catégories) ────────────────

  Future<void> _loadInitial() async {
    state = state.copyWith(
      isLoadingInitial: true,
      isLoadingCategories: true,
      error: null,
      products: [],
    );

    // Lancement en parallèle
    late StoreProductsResult productsResult;
    late List<ProductCategoryModel> categories;

    try {
      await Future.wait([
        _repo
            .getProducts(state.slug)
            .then((r) => productsResult = r),
        _repo
            .getCategories(state.slug)
            .then((c) => categories = c),
      ]);

      if (!mounted) return;
      state = state.copyWith(
        storeLogo: productsResult.logo,
        storeAddress: productsResult.address,
        products: productsResult.products,
        categories: categories,
        currentPage: productsResult.currentPage,
        lastPage: productsResult.lastPage,
        isLoadingInitial: false,
        isLoadingCategories: false,
        error: null,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoadingInitial: false,
        isLoadingCategories: false,
        error: 'Impossible de charger le restaurant. Vérifiez votre connexion.',
      );
    }
  }

  // ── Infinite scroll : charger la page suivante ────────────────────────────

  Future<void> loadMore() async {
    // Pas de pagination en mode filtre catégorie
    if (state.isLoadingMore || !state.hasMore || state.hasCategoryFilter) {
      return;
    }

    state = state.copyWith(isLoadingMore: true);
    try {
      final result = await _repo.getProducts(
        state.slug,
        page: state.currentPage + 1,
      );
      if (!mounted) return;
      state = state.copyWith(
        products: [...state.products, ...result.products],
        currentPage: result.currentPage,
        lastPage: result.lastPage,
        isLoadingMore: false,
      );
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(isLoadingMore: false);
    }
  }

  // ── Filtrage par catégorie ────────────────────────────────────────────────

  Future<void> selectCategory(String? categorySlug) async {
    // Pas de changement si même catégorie déjà sélectionnée
    if (state.selectedCategorySlug == categorySlug) return;

    state = state.copyWith(
      selectedCategorySlug: categorySlug,
      isLoadingInitial: true,
      products: [],
      currentPage: 1,
      lastPage: 1,
      error: null,
    );

    try {
      if (categorySlug == null) {
        // "Tous" → retour au flux principal paginé
        final result = await _repo.getProducts(state.slug);
        if (!mounted) return;
        state = state.copyWith(
          products: result.products,
          currentPage: result.currentPage,
          lastPage: result.lastPage,
          isLoadingInitial: false,
        );
      } else {
        // Filtre par catégorie (endpoint 2 avec ?slug=X)
        final products = await _repo.getProductsByCategory(
          state.slug,
          categorySlug,
        );
        if (!mounted) return;
        state = state.copyWith(
          products: products,
          currentPage: 1,
          lastPage: 1,
          isLoadingInitial: false,
        );
      }
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(isLoadingInitial: false);
    }
  }

  Future<void> refresh() => _loadInitial();
}

// ── Provider family ────────────────────────────────────────────────────────────

/// Un provider par slug de restaurant — chaque store a son propre état.
final restaurantProvider = StateNotifierProvider.family<
    RestaurantNotifier, RestaurantState, String>(
  (ref, slug) => RestaurantNotifier(
    slug,
    RestaurantRepository(ref.read(apiClientProvider)),
  ),
);
