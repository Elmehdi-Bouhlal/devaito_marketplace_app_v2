import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../auth/domain/providers/auth_provider.dart';

// ── State ─────────────────────────────────────────────────────────────────────

class ProfileState {
  final bool isLoading;
  final bool isSaving;
  final UserModel? user;
  final String? error;
  final String? successMessage;

  const ProfileState({
    this.isLoading = false,
    this.isSaving = false,
    this.user,
    this.error,
    this.successMessage,
  });

  ProfileState copyWith({
    bool? isLoading,
    bool? isSaving,
    UserModel? user,
    String? error,
    String? successMessage,
  }) {
    return ProfileState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      user: user ?? this.user,
      error: error,
      successMessage: successMessage,
    );
  }
}

// ── Notifier ──────────────────────────────────────────────────────────────────

class ProfileNotifier extends StateNotifier<ProfileState> {
  final AuthRepository _repo;
  final Ref _ref;

  ProfileNotifier(this._repo, this._ref) : super(const ProfileState()) {
    // Initialise avec l'utilisateur déjà chargé par AuthProvider
    final user = _ref.read(currentUserProvider);
    if (user != null) {
      state = state.copyWith(user: user);
    }
    // Toujours récupérer la version fraîche depuis l'API
    loadProfile();
  }

  // ── Charger le profil ──────────────────────────────────────────────────────

  Future<void> loadProfile() async {
    state = state.copyWith(isLoading: true);
    try {
      final user = await _repo.getProfile();
      state = state.copyWith(isLoading: false, user: user);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  // ── Mettre à jour le profil ────────────────────────────────────────────────

  Future<bool> updateProfile({
    required String name,
    required String email,
    required String phone,
    String? imagePath,
    String? imageFileName,
  }) async {
    state = state.copyWith(isSaving: true);
    try {
      final updated = await _repo.updateProfile(
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        imagePath: imagePath,
        imageFileName: imageFileName,
      );
      state = state.copyWith(
        isSaving: false,
        user: updated,
        successMessage: 'Profil mis à jour avec succès',
      );
      // Synchronise le authProvider avec le nouvel utilisateur
      _ref.read(authProvider.notifier).updateUser(updated);
      return true;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        error: e.toString(),
      );
      return false;
    }
  }

  void clearMessages() {
    state = state.copyWith();
  }
}

// ── Provider ──────────────────────────────────────────────────────────────────

final profileProvider =
    StateNotifierProvider.autoDispose<ProfileNotifier, ProfileState>((ref) {
  return ProfileNotifier(ref.read(authRepositoryProvider), ref);
});
