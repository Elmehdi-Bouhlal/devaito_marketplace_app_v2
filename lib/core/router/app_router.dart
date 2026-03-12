import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/domain/providers/auth_provider.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/restaurant/presentation/screens/restaurant_screen.dart';
import '../../features/product/presentation/screens/product_detail_screen.dart';
import '../../features/cart/presentation/screens/cart_screen.dart';
import '../../features/cart/presentation/screens/global_cart_screen.dart';
import '../../features/search/presentation/screens/search_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/checkout/presentation/screens/checkout_screen.dart';
import '../../features/orders/presentation/screens/orders_screen.dart';
import '../../features/orders/presentation/screens/order_detail_screen.dart';

// ── Router notifier ───────────────────────────────────────────────────────────
// Listens to auth changes and triggers go_router redirect re-evaluation.

class _RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  _RouterNotifier(this._ref) {
    _ref.listen<AuthState>(authProvider, (_, __) => notifyListeners());
  }

  /// Routes that require the user to be authenticated.
  static const _protectedPaths = ['/profile', '/checkout', '/orders'];

  String? redirect(BuildContext context, GoRouterState state) {
    final isAuthenticated = _ref.read(isAuthenticatedProvider);
    final isProtected = _protectedPaths.any(
      (p) => state.matchedLocation.startsWith(p),
    );

    if (isProtected && !isAuthenticated) {
      // Encode the original destination so we can restore it after login.
      final from = Uri.encodeComponent(state.uri.toString());
      return '/login?from=$from';
    }
    return null;
  }
}

final _routerNotifierProvider = Provider<_RouterNotifier>((ref) {
  return _RouterNotifier(ref);
});

// ── Router ───────────────────────────────────────────────────────────────────

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = ref.watch(_routerNotifierProvider);

  return GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: true,
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      // ── Splash ──────────────────────────────────────────────────────────
      GoRoute(
        path: '/',
        builder: (context, state) => const SplashScreen(),
      ),

      // ── Auth ─────────────────────────────────────────────────────────────
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) => _fadePage(
          state: state,
          child: LoginScreen(
            // Restore the intended destination after login (if any)
            redirectTo: state.uri.queryParameters['from'] != null
                ? Uri.decodeComponent(state.uri.queryParameters['from']!)
                : null,
          ),
        ),
      ),
      GoRoute(
        path: '/register',
        pageBuilder: (context, state) => _slidePage(
          state: state,
          child: const RegisterScreen(),
        ),
      ),

      // ── Main app ─────────────────────────────────────────────────────────
      GoRoute(
        path: '/home',
        pageBuilder: (context, state) => _fadePage(
          state: state,
          child: const HomeScreen(),
        ),
      ),

      // ── Restaurant (store detail + produits) ──────────────────────────────
      GoRoute(
        path: '/restaurant/:slug',
        pageBuilder: (context, state) {
          final slug = state.pathParameters['slug']!;
          return _slidePage(
            state: state,
            child: RestaurantScreen(slug: slug),
          );
        },
      ),

      // ── Product detail ────────────────────────────────────────────────
      GoRoute(
        path: '/product/:slug/:id',
        pageBuilder: (context, state) {
          final slug = state.pathParameters['slug']!;
          final id = int.parse(state.pathParameters['id']!);
          return _slidePage(
            state: state,
            child: ProductDetailScreen(slug: slug, id: id),
          );
        },
      ),

      // ── Panier (par store) ────────────────────────────────────────────
      GoRoute(
        path: '/cart/:slug',
        pageBuilder: (context, state) {
          final slug = state.pathParameters['slug']!;
          return _slidePage(
            state: state,
            child: CartScreen(slug: slug),
          );
        },
      ),

      // ── Panier global (tous les stores) ──────────────────────────
      GoRoute(
        path: '/global-cart',
        pageBuilder: (context, state) => _slidePage(
          state: state,
          child: const GlobalCartScreen(),
        ),
      ),

      // ── Recherche globale ─────────────────────────────────────────
      GoRoute(
        path: '/search',
        pageBuilder: (context, state) => _slidePage(
          state: state,
          child: const SearchScreen(),
        ),
      ),

      // ── Recherche in-store ────────────────────────────────────────
      GoRoute(
        path: '/search/:slug',
        pageBuilder: (context, state) {
          final slug = state.pathParameters['slug']!;
          return _slidePage(
            state: state,
            child: SearchScreen(slug: slug),
          );
        },
      ),

      // ── Checkout (protégé) ───────────────────────────────────────
      GoRoute(
        path: '/checkout/:slug',
        pageBuilder: (context, state) {
          final slug = state.pathParameters['slug']!;
          return _slidePage(
            state: state,
            child: CheckoutScreen(slug: slug),
          );
        },
      ),

      // ── Profil utilisateur (protégé) ─────────────────────────────
      GoRoute(
        path: '/profile',
        pageBuilder: (context, state) => _slidePage(
          state: state,
          child: const ProfileScreen(),
        ),
      ),

      // ── Mes commandes (protégé) ──────────────────────────────────
      GoRoute(
        path: '/orders',
        pageBuilder: (context, state) => _slidePage(
          state: state,
          child: const OrdersScreen(),
        ),
      ),

      // ── Détail commande (protégé) ────────────────────────────────
      GoRoute(
        path: '/orders/:store/:id',
        pageBuilder: (context, state) {
          final store = state.pathParameters['store']!;
          final id = int.parse(state.pathParameters['id']!);
          return _slidePage(
            state: state,
            child: OrderDetailScreen(storeName: store, orderId: id),
          );
        },
      ),
    ],
    errorBuilder: (context, state) => const LoginScreen(),
  );
});

CustomTransitionPage<void> _fadePage({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 280),
    transitionsBuilder: (context, animation, _, child) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      );
    },
  );
}

CustomTransitionPage<void> _slidePage({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 300),
    transitionsBuilder: (context, animation, _, child) {
      final tween = Tween(
        begin: const Offset(1, 0),
        end: Offset.zero,
      ).chain(CurveTween(curve: Curves.easeOutCubic));
      return SlideTransition(
        position: animation.drive(tween),
        child: child,
      );
    },
  );
}
