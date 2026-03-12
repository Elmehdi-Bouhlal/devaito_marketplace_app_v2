import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/providers/app_config_provider.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialisation Firebase avec les options par plateforme (Android / iOS / Web)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // ── Pré-chargement SharedPreferences ─────────────────────────────────────
  // Chargé avant runApp → les providers lisent le cache de façon synchrone
  // → zéro flash de thème au démarrage, même hors connexion.
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        // Injection de l'instance SharedPreferences dans l'arbre des providers
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const MarketplaceApp(),
    ),
  );
}

class MarketplaceApp extends ConsumerWidget {
  const MarketplaceApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final storeTheme = ref.watch(currentStoreThemeProvider);
    final storeInfo = ref.watch(currentStoreInfoProvider);

    // Adapte la barre système au mode courant
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor:
            isDark ? const Color(0xFF121212) : Colors.white,
        systemNavigationBarIconBrightness:
            isDark ? Brightness.light : Brightness.dark,
      ),
    );

    return MaterialApp.router(
      title: storeInfo.displayName,
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: AppTheme.buildLight(storeTheme),
      darkTheme: AppTheme.buildDark(storeTheme),
      routerConfig: router,
    );
  }
}
