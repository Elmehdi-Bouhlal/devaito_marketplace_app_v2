import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/services/fcm_service.dart';
import '../../data/repositories/notification_repository.dart';

// ── State ─────────────────────────────────────────────────────────────────────

enum FcmStatus { idle, loading, success, error }

class FcmState {
  final FcmStatus status;
  final String? error;

  const FcmState({this.status = FcmStatus.idle, this.error});

  bool get isLoading => status == FcmStatus.loading;
  bool get isSuccess => status == FcmStatus.success;
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class FcmNotifier extends StateNotifier<FcmState> {
  final NotificationRepository _repo;

  FcmNotifier(this._repo) : super(const FcmState());

  /// Enregistre le token FCM côté backend.
  /// Non-fatal : en cas d'erreur, on log silencieusement sans bloquer l'UX.
  Future<void> registerToken() async {
    if (state.isLoading || state.isSuccess) return; // déjà en cours / fait

    state = const FcmState(status: FcmStatus.loading);

    try {
      // 1. Permission + token
      await FcmService.initialize();
      final token = await FcmService.getToken();

      if (token == null) {
        debugPrint('[FCM] Token nul, enregistrement annulé');
        state = const FcmState(status: FcmStatus.error, error: 'Token nul');
        return;
      }

      // 2. Infos appareil
      final deviceInfo = await FcmService.getDeviceInfo();

      // 3. Envoi au backend (avec le JWT Bearer géré par AuthInterceptor)
      await _repo.saveToken(
        deviceType: deviceInfo.deviceType,
        deviceName: deviceInfo.deviceName,
        fcmToken: token,
      );

      debugPrint('[FCM] Token enregistré avec succès');
      state = const FcmState(status: FcmStatus.success);
    } catch (e) {
      // Non-fatal : on ne bloque pas l'UX si le token ne peut pas être enregistré
      debugPrint('[FCM] Erreur enregistrement token: $e');
      state = FcmState(status: FcmStatus.error, error: e.toString());
    }
  }
}

// ── Provider ──────────────────────────────────────────────────────────────────

final fcmNotifierProvider =
    StateNotifierProvider<FcmNotifier, FcmState>((ref) {
  return FcmNotifier(
    NotificationRepository(ref.read(apiClientProvider)),
  );
});
