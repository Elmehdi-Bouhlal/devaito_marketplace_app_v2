import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Service FCM : permission, token, info appareil.
/// Toutes les méthodes sont statiques (singleton implicite via FirebaseMessaging.instance).
class FcmService {
  FcmService._();

  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  /// Clé VAPID pour le web push
  /// (Web Push certificate → Firebase Console → Cloud Messaging → Web configuration)
  static const _vapidKey =
      'BNEvKt2J246j6Rwm5oZ45cSw-2TS9aEXBLrrxKwEqDq42wEfPzxyr8YbbkiZdXZEWA6uG88HqYV1LCVkDD4v56w';

  // ── Initialisation ────────────────────────────────────────────────────────

  /// Demande la permission de notifications (obligatoire iOS/Web, silencieux Android < 13).
  static Future<void> initialize() async {
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  // ── Token FCM ─────────────────────────────────────────────────────────────

  /// Retourne le token FCM courant, ou `null` en cas d'erreur.
  /// Sur web : passe la clé VAPID (obligatoire pour obtenir un token web push).
  static Future<String?> getToken() async {
    try {
      if (kIsWeb) {
        return await _messaging.getToken(vapidKey: _vapidKey);
      }
      return await _messaging.getToken();
    } catch (e) {
      debugPrint('[FCM] Impossible de récupérer le token: $e');
      return null;
    }
  }

  // ── Infos appareil ────────────────────────────────────────────────────────

  /// Retourne `(deviceType, deviceName)` selon la plateforme.
  /// Utilise `kIsWeb` et `defaultTargetPlatform` (compatibles web)
  /// au lieu de `dart:io Platform` qui n'existe pas sur web.
  static Future<({String deviceType, String deviceName})>
      getDeviceInfo() async {
    if (kIsWeb) {
      return (deviceType: 'web', deviceName: 'Web Browser');
    }

    try {
      final plugin = DeviceInfoPlugin();
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          final info = await plugin.androidInfo;
          return (deviceType: 'android', deviceName: info.model);
        case TargetPlatform.iOS:
          final info = await plugin.iosInfo;
          return (deviceType: 'ios', deviceName: info.name);
        default:
          break;
      }
    } catch (e) {
      debugPrint('[FCM] Impossible de récupérer les infos appareil: $e');
    }
    return (deviceType: 'other', deviceName: 'Unknown');
  }
}
