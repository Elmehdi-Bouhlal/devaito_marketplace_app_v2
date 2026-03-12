import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/store_model.dart';
import '../../data/models/category_model.dart';
import '../../data/repositories/home_repository.dart';

// ── Category stack entry (for drill-down back navigation) ─────────────────────

class CategoryStackEntry {
  /// The category we drilled into
  final CategoryModel parent;
  /// The chips that were displayed at this level (to restore on go-back)
  final List<CategoryModel> chips;

  const CategoryStackEntry({required this.parent, required this.chips});
}

// ── State ────────────────────────────────────────────────────────────────────

class HomeState {
  final List<StoreModel> allStores;
  final List<StoreModel> filteredStores;
  /// Root categories — loaded once, never changes
  final List<CategoryModel> categories;
  /// Categories currently shown in the chip row (root or subcategories)
  final List<CategoryModel> displayCategories;
  /// Drill-down history for back navigation
  final List<CategoryStackEntry> categoryStack;
  final int? selectedCategoryId; // null = "Tous" (at current level)
  final bool isLoadingStores;
  final bool isLoadingCategories;
  final String? storesError;
  final String? categoriesError;

  const HomeState({
    this.allStores = const [],
    this.filteredStores = const [],
    this.categories = const [],
    this.displayCategories = const [],
    this.categoryStack = const [],
    this.selectedCategoryId,
    this.isLoadingStores = false,
    this.isLoadingCategories = false,
    this.storesError,
    this.categoriesError,
  });

  bool get isLoading => isLoadingStores || isLoadingCategories;
  bool get hasStoresError => storesError != null;
  bool get hasCategoriesError => categoriesError != null;
  bool get isEmpty => !isLoading && filteredStores.isEmpty;

  /// True when the user has drilled into a subcategory level
  bool get isInsideSubcategory => categoryStack.isNotEmpty;

  /// Breadcrumb path e.g. "Fashion › Chaussures"
  String get breadcrumbPath =>
      categoryStack.map((e) => e.parent.name).join(' › ');

  HomeState copyWith({
    List<StoreModel>? allStores,
    List<StoreModel>? filteredStores,
    List<CategoryModel>? categories,
    List<CategoryModel>? displayCategories,
    List<CategoryStackEntry>? categoryStack,
    int? Function()? selectedCategoryId,
    bool? isLoadingStores,
    bool? isLoadingCategories,
    String? storesError,
    String? categoriesError,
  }) {
    return HomeState(
      allStores: allStores ?? this.allStores,
      filteredStores: filteredStores ?? this.filteredStores,
      categories: categories ?? this.categories,
      displayCategories: displayCategories ?? this.displayCategories,
      categoryStack: categoryStack ?? this.categoryStack,
      selectedCategoryId: selectedCategoryId != null
          ? selectedCategoryId()
          : this.selectedCategoryId,
      isLoadingStores: isLoadingStores ?? this.isLoadingStores,
      isLoadingCategories: isLoadingCategories ?? this.isLoadingCategories,
      storesError: storesError,
      categoriesError: categoriesError,
    );
  }
}

// ── Notifier ─────────────────────────────────────────────────────────────────

class HomeNotifier extends StateNotifier<HomeState> {
  final HomeRepository _repository;

  HomeNotifier(this._repository) : super(const HomeState());

  Future<void> init() async {
    await Future.wait([loadStores(), loadCategories()]);
  }

  Future<void> loadStores() async {
    state = state.copyWith(isLoadingStores: true, storesError: null);
    try {
      final stores = await _repository.getStores();
      state = state.copyWith(
        allStores: stores,
        filteredStores: stores,
        isLoadingStores: false,
      );
    } on HomeException catch (e) {
      state = state.copyWith(
        isLoadingStores: false,
        storesError: e.message,
      );
    }
  }

  Future<void> loadCategories() async {
    state = state.copyWith(isLoadingCategories: true, categoriesError: null);
    try {
      final cats = await _repository.getCategories();
      state = state.copyWith(
        categories: cats,
        displayCategories: cats,
        isLoadingCategories: false,
      );
    } on HomeException catch (e) {
      state = state.copyWith(
        isLoadingCategories: false,
        categoriesError: e.message,
      );
    }
  }

  // ── Category selection ──────────────────────────────────────────────────────

  /// Called when the user taps a chip.
  /// - If category has children → drill into subcategories
  /// - If leaf → filter stores
  /// - null → "Tous" at current level
  void selectCategory(int? categoryId) {
    if (categoryId == null) {
      // "Tous" chip: clear selection, show current-level stores
      state = state.copyWith(
        selectedCategoryId: () => null,
        filteredStores: _currentLevelStores(),
      );
      return;
    }

    // Deselect if same chip tapped again
    if (categoryId == state.selectedCategoryId) {
      state = state.copyWith(
        selectedCategoryId: () => null,
        filteredStores: _currentLevelStores(),
      );
      return;
    }

    final category = state.displayCategories
        .where((c) => c.id == categoryId)
        .firstOrNull;

    if (category == null) return;

    if (category.hasChildren) {
      // Parent category: drill into its subcategories
      drillIntoCategory(category);
    } else {
      // Leaf category: select and filter stores
      state = state.copyWith(selectedCategoryId: () => categoryId);
      if (category.hasStores) {
        final slugSet = category.storeSlugs.toSet();
        final filtered = state.allStores
            .where((s) => slugSet.contains(s.slug))
            .toList();
        state = state.copyWith(filteredStores: filtered);
      } else {
        state = state.copyWith(filteredStores: _currentLevelStores());
      }
    }
  }

  /// Drill into a category with children: load its subcategories from API.
  Future<void> drillIntoCategory(CategoryModel category) async {
    // Push current chips to stack before loading subcategories
    final newStack = [
      ...state.categoryStack,
      CategoryStackEntry(parent: category, chips: state.displayCategories),
    ];

    state = state.copyWith(
      isLoadingCategories: true,
      categoryStack: newStack,
      selectedCategoryId: () => null,
      categoriesError: null,
    );

    try {
      final subcategories =
          await _repository.getCategories(parentId: category.id);

      // Show this category's stores (includes inherited ones from subcategories)
      final filtered = category.hasStores
          ? state.allStores
              .where((s) => category.storeSlugs.toSet().contains(s.slug))
              .toList()
          : state.allStores;

      state = state.copyWith(
        displayCategories: subcategories,
        filteredStores: filtered,
        isLoadingCategories: false,
      );
    } on HomeException catch (e) {
      // On error: pop the stack back and keep previous state
      state = state.copyWith(
        categoryStack: state.categoryStack
            .sublist(0, state.categoryStack.length - 1),
        isLoadingCategories: false,
        categoriesError: e.message,
      );
    }
  }

  /// Go up one level in the category hierarchy.
  void goUpCategory() {
    if (state.categoryStack.isEmpty) return;

    final poppedEntry = state.categoryStack.last;
    final newStack =
        state.categoryStack.sublist(0, state.categoryStack.length - 1);

    // Restore parent-level stores (or all if back at root)
    final parentStores = newStack.isEmpty
        ? state.allStores
        : _storesForCategory(newStack.last.parent);

    state = state.copyWith(
      displayCategories: poppedEntry.chips,
      categoryStack: newStack,
      filteredStores: parentStores,
      selectedCategoryId: () => null,
    );
  }

  Future<void> refresh() async {
    state = const HomeState();
    await init();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  /// Stores visible at the current drill-down level.
  List<StoreModel> _currentLevelStores() {
    if (state.categoryStack.isEmpty) return state.allStores;
    return _storesForCategory(state.categoryStack.last.parent);
  }

  List<StoreModel> _storesForCategory(CategoryModel cat) {
    if (!cat.hasStores) return state.allStores;
    final slugSet = cat.storeSlugs.toSet();
    return state.allStores.where((s) => slugSet.contains(s.slug)).toList();
  }
}

// ── Providers ─────────────────────────────────────────────────────────────────

final homeProvider = StateNotifierProvider<HomeNotifier, HomeState>((ref) {
  final notifier = HomeNotifier(ref.watch(homeRepositoryProvider));
  notifier.init();
  return notifier;
});
