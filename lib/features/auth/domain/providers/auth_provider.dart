import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';
import '../../../notifications/domain/providers/notification_provider.dart';

// ── Auth State ──────────────────────────────────────────────────────────────

enum AuthStatus { initial, loading, authenticated, unauthenticated }

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final String? error;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.error,
  });

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isLoading => status == AuthStatus.loading;
  bool get hasError => error != null;

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    String? error,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      error: error,
    );
  }

  AuthState loading() => AuthState(
    status: AuthStatus.loading,
    user: user,
  );

  AuthState authenticated(UserModel? u) => AuthState(
    status: AuthStatus.authenticated,
    user: u ?? user,
  );

  AuthState unauthenticated([String? message]) => AuthState(
    status: AuthStatus.unauthenticated,
    error: message,
  );
}

// ── Auth Notifier ───────────────────────────────────────────────────────────

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;
  final Ref _ref;

  AuthNotifier(this._repository, this._ref) : super(const AuthState());

  // Déclenche l'enregistrement FCM de façon non-bloquante
  void _triggerFcmRegistration() {
    _ref.read(fcmNotifierProvider.notifier).registerToken();
  }

  Future<void> login(String email, String password) async {
    state = state.loading();
    try {
      final response = await _repository.login(
        LoginRequest(email: email.trim(), password: password),
      );
      // Try to fetch full profile after login
      UserModel? user = response.user;
      if (user == null) {
        try {
          user = await _repository.getProfile();
        } catch (_) {}
      }
      state = state.authenticated(user);
      _triggerFcmRegistration(); // 🔔 Non-bloquant
    } on AuthException catch (e) {
      state = state.unauthenticated(e.message);
    } catch (_) {
      state = state.unauthenticated('Une erreur inattendue est survenue');
    }
  }

  Future<void> register(String name, String email, String password) async {
    state = state.loading();
    try {
      final response = await _repository.register(
        RegisterRequest(name: name.trim(), email: email.trim(), password: password),
      );
      UserModel? user = response.user;
      if (user == null) {
        try {
          user = await _repository.getProfile();
        } catch (_) {}
      }
      state = state.authenticated(user);
      _triggerFcmRegistration(); // 🔔 Non-bloquant
    } on AuthException catch (e) {
      state = state.unauthenticated(e.message);
    } catch (_) {
      state = state.unauthenticated('Une erreur inattendue est survenue');
    }
  }

  Future<void> checkAuth() async {
    state = state.loading();
    try {
      final user = await _repository.getProfile();
      state = state.authenticated(user);
      _triggerFcmRegistration(); // 🔔 Non-bloquant (déjà connecté)
    } catch (_) {
      state = state.unauthenticated();
    }
  }

  Future<void> logout() async {
    state = state.loading();
    await _repository.logout();
    state = state.unauthenticated();
  }

  /// Appelé après un updateProfile réussi pour synchroniser l'état local.
  void updateUser(UserModel user) {
    if (state.isAuthenticated) {
      state = state.authenticated(user);
    }
  }

  void clearError() {
    if (state.hasError) {
      state = state.copyWith(status: AuthStatus.unauthenticated);
    }
  }
}

// ── Providers ───────────────────────────────────────────────────────────────

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(authRepositoryProvider), ref);
});

// Convenient selectors
final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(authProvider).isAuthenticated;
});

final currentUserProvider = Provider<UserModel?>((ref) {
  return ref.watch(authProvider).user;
});
