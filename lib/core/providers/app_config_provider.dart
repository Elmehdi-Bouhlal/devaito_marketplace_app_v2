import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api/api_client.dart';
import '../constants/api_constants.dart';
import '../models/store_info_model.dart';
import '../models/store_theme_model.dart';
import '../storage/theme_cache_service.dart';

// ── SharedPreferences injection ───────────────────────────────────────────────

/// Injecté dans main.dart via ProviderScope override.
/// Permet des lectures synchrones depuis le cache avant le premier frame.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider doit être overridé dans ProviderScope',
  );
});

// ── Theme Cache Service ───────────────────────────────────────────────────────

final themeCacheServiceProvider = Provider<ThemeCacheService>((ref) {
  return ThemeCacheService(ref.watch(sharedPreferencesProvider));
});

// ── Theme Mode ────────────────────────────────────────────────────────────────

const _kThemeModeKey = 'theme_mode';

/// Persisté dans SharedPreferences — lecture synchrone au démarrage, zéro flash.
final themeModeProvider = StateNotifierProvider<ThemeModeNotifier, ThemeMode>(
  (ref) => ThemeModeNotifier(ref.watch(sharedPreferencesProvider)),
);

class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  final SharedPreferences _prefs;

  ThemeModeNotifier(this._prefs)
      : super(
          _prefs.getString(_kThemeModeKey) == 'dark'
              ? ThemeMode.dark
              : ThemeMode.light,
        );

  Future<void> toggle() async {
    final next =
        state == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    state = next;
    await _prefs.setString(
        _kThemeModeKey, next == ThemeMode.dark ? 'dark' : 'light');
  }

  bool get isDark => state == ThemeMode.dark;
}

// ── Store Theme ───────────────────────────────────────────────────────────────

/// Cache-first : démarre avec la valeur cachée (instantané), rafraîchit depuis
/// l'API en arrière-plan, puis sauvegarde le résultat dans le cache.
final storeThemeDataProvider =
    StateNotifierProvider<StoreThemeNotifier, StoreThemeModel>(
  (ref) => StoreThemeNotifier(ref),
);

class StoreThemeNotifier extends StateNotifier<StoreThemeModel> {
  final Ref _ref;

  StoreThemeNotifier(this._ref)
      : super(
          _ref.read(themeCacheServiceProvider).loadTheme() ??
              StoreThemeModel.fallback,
        ) {
    // Rafraîchissement silencieux en background
    _refreshFromApi();
  }

  Future<void> _refreshFromApi() async {
    try {
      final api = _ref.read(apiClientProvider);
      final response = await api.get(ApiConstants.storeThemeGlobal);
      final body = response.data as Map<String, dynamic>;
      if (body['success'] == true && body['data'] is Map) {
        final fresh =
            StoreThemeModel.fromJson(body['data'] as Map<String, dynamic>);
        if (mounted) state = fresh;
        await _ref.read(themeCacheServiceProvider).saveTheme(fresh);
      }
    } catch (_) {
      // Silencieux : la valeur cachée/fallback est déjà affichée
    }
  }

  Future<void> refresh() => _refreshFromApi();
}

// ── Store Info ────────────────────────────────────────────────────────────────

/// Cache-first : démarre avec la valeur cachée (instantané), rafraîchit depuis
/// l'API en arrière-plan, puis sauvegarde le résultat dans le cache.
final storeInfoProvider =
    StateNotifierProvider<StoreInfoNotifier, StoreInfoModel>(
  (ref) => StoreInfoNotifier(ref),
);

class StoreInfoNotifier extends StateNotifier<StoreInfoModel> {
  final Ref _ref;

  StoreInfoNotifier(this._ref)
      : super(
          _ref.read(themeCacheServiceProvider).loadInfo() ??
              StoreInfoModel.fallback,
        ) {
    _refreshFromApi();
  }

  Future<void> _refreshFromApi() async {
    try {
      final api = _ref.read(apiClientProvider);
      final response = await api.get(ApiConstants.storeInfo);
      final body = response.data as Map<String, dynamic>;
      if (body['success'] == true && body['data'] is Map) {
        final fresh =
            StoreInfoModel.fromJson(body['data'] as Map<String, dynamic>);
        if (mounted) state = fresh;
        await _ref.read(themeCacheServiceProvider).saveInfo(fresh);
      }
    } catch (_) {
      // Silencieux : la valeur cachée/fallback est déjà affichée
    }
  }

  Future<void> refresh() => _refreshFromApi();
}

// ── Convenience selectors ─────────────────────────────────────────────────────

/// StoreThemeModel courant (jamais null, fallback si pas de cache/API)
final currentStoreThemeProvider = Provider<StoreThemeModel>((ref) {
  return ref.watch(storeThemeDataProvider);
});

/// StoreInfoModel courant (jamais null, fallback si pas de cache/API)
final currentStoreInfoProvider = Provider<StoreInfoModel>((ref) {
  return ref.watch(storeInfoProvider);
});

/// Est-ce que le dark mode est actif ?
final isDarkModeProvider = Provider<bool>((ref) {
  return ref.watch(themeModeProvider) == ThemeMode.dark;
});
