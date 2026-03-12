import '../../../../core/api/api_client.dart';
import '../../../../core/constants/api_constants.dart';

/// Repository : enregistrement du token FCM côté backend.
class NotificationRepository {
  final ApiClient _api;

  const NotificationRepository(this._api);

  /// POST /marketplace/save-token-app-controller
  /// Headers : Authorization: Bearer {token}  (géré par AuthInterceptor)
  /// Body    : { device_type, device_name, fcm_token }
  Future<void> saveToken({
    required String deviceType,
    required String deviceName,
    required String fcmToken,
  }) async {
    await _api.post(
      ApiConstants.saveToken,
      data: {
        'device_type': deviceType,
        'device_name': deviceName,
        'fcm_token': fcmToken,
      },
    );
  }
}
