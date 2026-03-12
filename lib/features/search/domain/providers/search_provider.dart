import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../data/models/search_result_model.dart';
import '../../data/repositories/search_repository.dart';

// ── State ─────────────────────────────────────────────────────────────────────

class SearchState {
  final String query;
  final bool isLoading;
  final List<StoreSearchResult> results;
  final String? error;

  const SearchState({
    this.query = '',
    this.isLoading = false,
    this.results = const [],
    this.error,
  });

  bool get hasNoQuery => query.isEmpty;
  bool get hasResults => results.isNotEmpty;
  bool get noResults => results.isEmpty && !isLoading && query.isNotEmpty;

  SearchState copyWith({
    String? query,
    bool? isLoading,
    List<StoreSearchResult>? results,
    String? error,
    bool clearError = false,
  }) {
    return SearchState(
      query: query ?? this.query,
      isLoading: isLoading ?? this.isLoading,
      results: results ?? this.results,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class SearchNotifier extends StateNotifier<SearchState> {
  final SearchRepository _repo;
  final String? _storeSlug; // null = recherche globale

  SearchNotifier(this._repo, this._storeSlug) : super(const SearchState());

  Future<void> search(String query) async {
    final q = query.trim();

    if (q.isEmpty) {
      state = const SearchState();
      return;
    }

    state = state.copyWith(
      query: q,
      isLoading: true,
      results: const [],
      clearError: true,
    );

    try {
      if (_storeSlug != null) {
        // Recherche dans un store spécifique
        final result = await _repo.searchInStore(slug: _storeSlug, query: q);
        if (!mounted) return;
        state = state.copyWith(
          results: result.isNotEmpty ? [result] : [],
          isLoading: false,
        );
      } else {
        // Recherche globale
        final results = await _repo.searchGlobal(query: q);
        if (!mounted) return;
        state = state.copyWith(results: results, isLoading: false);
      }
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceFirst('Exception: ', ''),
        results: const [],
      );
    }
  }

  void clear() {
    state = const SearchState();
  }
}

// ── Provider (autoDispose.family : null = global, String = slug store) ────────

/// Paramètre :
/// - `null`   → recherche globale (tous les stores)
/// - `"slug"` → recherche dans un store spécifique
final searchProvider = StateNotifierProvider.autoDispose
    .family<SearchNotifier, SearchState, String?>(
  (ref, slug) => SearchNotifier(
    SearchRepository(ref.read(apiClientProvider)),
    slug,
  ),
);
