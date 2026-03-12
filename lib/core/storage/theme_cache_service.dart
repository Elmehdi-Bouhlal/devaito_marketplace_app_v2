import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/store_info_model.dart';
import '../models/store_theme_model.dart';

class ThemeCacheService {
  static const _kThemeKey = 'cache_store_theme_v1';
  static const _kInfoKey = 'cache_store_info_v1';

  final SharedPreferences _prefs;
  ThemeCacheService(this._prefs);

  // ── Synchronous reads (called before first frame) ─────────────────────────

  StoreThemeModel? loadTheme() {
    final raw = _prefs.getString(_kThemeKey);
    if (raw == null) return null;
    try {
      return StoreThemeModel.fromJson(
          jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  StoreInfoModel? loadInfo() {
    final raw = _prefs.getString(_kInfoKey);
    if (raw == null) return null;
    try {
      return StoreInfoModel.fromJson(
          jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  // ── Async writes ──────────────────────────────────────────────────────────

  Future<void> saveTheme(StoreThemeModel theme) async {
    await _prefs.setString(_kThemeKey, jsonEncode(theme.toJson()));
  }

  Future<void> saveInfo(StoreInfoModel info) async {
    await _prefs.setString(_kInfoKey, jsonEncode(info.toJson()));
  }

  Future<void> clear() async {
    await _prefs.remove(_kThemeKey);
    await _prefs.remove(_kInfoKey);
  }
}
