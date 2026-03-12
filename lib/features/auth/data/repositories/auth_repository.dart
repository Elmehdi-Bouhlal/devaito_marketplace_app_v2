import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/constants/api_constants.dart';
import '../../../../core/storage/secure_storage.dart';
import '../models/user_model.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(apiClientProvider),
    ref.watch(secureStorageProvider),
  );
});

class AuthRepository {
  final ApiClient _api;
  final SecureStorageService _storage;

  AuthRepository(this._api, this._storage);

  Future<AuthResponse> login(LoginRequest request) async {
    try {
      final response = await _api.post(
        ApiConstants.login,
        data: request.toJson(),
      );
      final authResponse = AuthResponse.fromJson(
        response.data as Map<String, dynamic>,
      );
      if (authResponse.token.isNotEmpty) {
        await _storage.saveToken(authResponse.token);
      }
      return authResponse;
    } on DioException catch (e) {
      throw AuthException(e.userMessage);
    }
  }

  Future<AuthResponse> register(RegisterRequest request) async {
    try {
      final response = await _api.post(
        ApiConstants.register,
        data: request.toJson(),
      );
      final authResponse = AuthResponse.fromJson(
        response.data as Map<String, dynamic>,
      );
      if (authResponse.token.isNotEmpty) {
        await _storage.saveToken(authResponse.token);
      }
      return authResponse;
    } on DioException catch (e) {
      throw AuthException(e.userMessage);
    }
  }

  Future<UserModel> getProfile() async {
    try {
      final response = await _api.get(ApiConstants.profile);
      final data = response.data;
      if (data is Map<String, dynamic>) {
        if (data['data'] is Map) {
          return UserModel.fromJson(data['data'] as Map<String, dynamic>);
        }
        if (data['user'] is Map) {
          return UserModel.fromJson(data['user'] as Map<String, dynamic>);
        }
        return UserModel.fromJson(data);
      }
      throw const AuthException('Format de réponse invalide');
    } on DioException catch (e) {
      throw AuthException(e.userMessage);
    }
  }

  /// Met à jour le profil utilisateur.
  /// [imagePath] chemin local du fichier image (null = pas de changement d'image).
  Future<UserModel> updateProfile({
    required String name,
    required String email,
    required String phone,
    String? imagePath,
    String? imageFileName,
  }) async {
    try {
      final Map<String, dynamic> fields = {
        'name': name,
        'email': email,
        'phone': phone,
      };
      if (imagePath != null) {
        fields['image'] = await MultipartFile.fromFile(
          imagePath,
          filename: imageFileName ?? 'avatar.jpg',
        );
      }
      final response = await _api.post(
        ApiConstants.updateProfile,
        data: FormData.fromMap(fields),
      );
      final data = response.data;
      if (data is Map<String, dynamic>) {
        if (data['user'] is Map) {
          return UserModel.fromJson(data['user'] as Map<String, dynamic>);
        }
        if (data['data'] is Map) {
          return UserModel.fromJson(data['data'] as Map<String, dynamic>);
        }
      }
      // Fallback : retourner un user depuis les champs envoyés
      return UserModel(name: name, email: email, phone: phone);
    } on DioException catch (e) {
      throw AuthException(e.userMessage);
    }
  }

  Future<void> logout() async {
    try {
      await _api.post(ApiConstants.logout);
    } catch (_) {
      // Even if the API call fails, we clear the local token
    } finally {
      await _storage.clearAll();
    }
  }
}

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}
