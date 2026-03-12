import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/store_theme_model.dart';

class AppTheme {
  AppTheme._();

  // ── Couleurs de fallback ──────────────────────────────────────────────────
  static const Color _primaryLight = Color(0xFF00A651);
  static const Color _primaryDark = Color(0xFF00C85E);
  static const Color _errorColor = Color(0xFFE53935);

  // ── Build depuis StoreThemeModel (API) ────────────────────────────────────

  static ThemeData buildLight(StoreThemeModel storeTheme) {
    final primary = storeTheme.primaryFor(false) ?? _primaryLight;
    final onPrimary = storeTheme.onPrimaryFor(false) ?? Colors.white;
    final surface = storeTheme.surfaceFor(false) ?? const Color(0xFFF8F9FA);
    final onSurface =
        storeTheme.headingFor(false) ?? const Color(0xFF1A1A2E);
    final onSurfaceVariant =
        storeTheme.textFor(false) ?? const Color(0xFF616161);

    // Hiérarchie surfaces light — les cartes sont blanches (plus claires que la bg)
    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: primary,
      onPrimary: onPrimary,
      secondary: primary.withValues(alpha: 0.75),
      onSecondary: onPrimary,
      error: _errorColor,
      onError: Colors.white,
      surface: surface,
      onSurface: onSurface,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Colors.white,
      surfaceContainer: Color.lerp(Colors.white, Colors.black, 0.04)!,
      surfaceContainerHigh: Color.lerp(Colors.white, Colors.black, 0.07)!,
      surfaceContainerHighest: const Color(0xFFEEEEEE),
      onSurfaceVariant: onSurfaceVariant,
      outline: const Color(0xFFBDBDBD),
      outlineVariant: const Color(0xFFE0E0E0),
      errorContainer: const Color(0xFFFFEBEE),
      onErrorContainer: const Color(0xFFB71C1C),
    );

    return _buildTheme(
      colorScheme: colorScheme,
      isDark: false,
      storeTheme: storeTheme,
    );
  }

  static ThemeData buildDark(StoreThemeModel storeTheme) {
    final primary = storeTheme.primaryFor(true) ?? _primaryDark;
    final onPrimary =
        storeTheme.onPrimaryFor(true) ?? const Color(0xFF1A1A1A);
    final surface = storeTheme.surfaceFor(true) ?? const Color(0xFF121212);
    final onSurface = storeTheme.headingFor(true) ?? Colors.white;
    final onSurfaceVariant =
        storeTheme.textFor(true) ?? const Color(0xFFBDBDBD);

    // Hiérarchie surfaces dark — overlay blanc progressif (Material 3 elevation)
    // Niveau 1 (+3%) → Niveau 2 (+6%) → Niveau 3 (+9%) → Niveau 4 (+12%) → Niveau 5 (+15%)
    final surfContLowest = Color.lerp(surface, Colors.white, 0.03)!;
    final surfContLow = Color.lerp(surface, Colors.white, 0.06)!;
    final surfCont = Color.lerp(surface, Colors.white, 0.09)!;
    final surfContHigh = Color.lerp(surface, Colors.white, 0.12)!;
    final surfContHighest = Color.lerp(surface, Colors.white, 0.15)!;

    final colorScheme = ColorScheme(
      brightness: Brightness.dark,
      primary: primary,
      onPrimary: onPrimary,
      secondary: primary.withValues(alpha: 0.75),
      onSecondary: onPrimary,
      error: const Color(0xFFEF9A9A),
      onError: const Color(0xFF1A1A1A),
      surface: surface,
      onSurface: onSurface,
      surfaceContainerLowest: surfContLowest,
      surfaceContainerLow: surfContLow,
      surfaceContainer: surfCont,
      surfaceContainerHigh: surfContHigh,
      surfaceContainerHighest: surfContHighest,
      onSurfaceVariant: onSurfaceVariant,
      outline: const Color(0xFF616161),
      outlineVariant: const Color(0xFF424242),
      errorContainer: const Color(0xFF4E1010),
      onErrorContainer: const Color(0xFFEF9A9A),
    );

    return _buildTheme(
      colorScheme: colorScheme,
      isDark: true,
      storeTheme: storeTheme,
    );
  }

  // ── Builder principal ─────────────────────────────────────────────────────

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required bool isDark,
    required StoreThemeModel storeTheme,
  }) {
    final font =
        storeTheme.h1.font.isNotEmpty ? storeTheme.h1.font : 'Poppins';

    // AppBar et cartes utilisent surfaceContainerLow en dark, blanc en light
    final appBarBg =
        isDark ? colorScheme.surfaceContainerLow : Colors.white;
    final cardColor =
        isDark ? colorScheme.surfaceContainerLow : Colors.white;

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      textTheme: _buildTextTheme(colorScheme, font),
      appBarTheme: _buildAppBarTheme(colorScheme, appBarBg),
      cardTheme: _buildCardTheme(cardColor),
      elevatedButtonTheme: _buildElevatedButtonTheme(colorScheme, font),
      outlinedButtonTheme: _buildOutlinedButtonTheme(colorScheme, font),
      inputDecorationTheme: _buildInputDecorationTheme(colorScheme, isDark),
      bottomNavigationBarTheme: _buildBottomNavTheme(colorScheme, appBarBg),
      chipTheme: _buildChipTheme(colorScheme),
      // ── Nouveaux : bottom sheet, dialog, drawer ──────────────────────────
      bottomSheetTheme: _buildBottomSheetTheme(colorScheme),
      dialogTheme: _buildDialogTheme(colorScheme),
      drawerTheme: DrawerThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
      ),
      // ── Divider & SnackBar ───────────────────────────────────────────────
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
        backgroundColor: isDark
            ? colorScheme.surfaceContainerHighest
            : const Color(0xFF1A1A2E),
        contentTextStyle: TextStyle(color: colorScheme.onSurface),
      ),
    );
  }

  // ── Sub-builders ──────────────────────────────────────────────────────────

  static TextTheme _buildTextTheme(ColorScheme cs, String font) {
    TextStyle ts(double size, FontWeight weight, Color color,
            {double? spacing}) =>
        GoogleFonts.getFont(
          font,
          fontSize: size,
          fontWeight: weight,
          color: color,
          letterSpacing: spacing,
        );

    return TextTheme(
      displayLarge: ts(32, FontWeight.w700, cs.onSurface),
      displayMedium: ts(28, FontWeight.w600, cs.onSurface),
      headlineLarge: ts(24, FontWeight.w700, cs.onSurface),
      headlineMedium: ts(20, FontWeight.w600, cs.onSurface),
      headlineSmall: ts(18, FontWeight.w600, cs.onSurface),
      titleLarge: ts(16, FontWeight.w600, cs.onSurface),
      titleMedium: ts(14, FontWeight.w500, cs.onSurface),
      titleSmall: ts(13, FontWeight.w500, cs.onSurface),
      bodyLarge: ts(16, FontWeight.w400, cs.onSurface),
      bodyMedium: ts(14, FontWeight.w400, cs.onSurface),
      bodySmall: ts(12, FontWeight.w400, cs.onSurfaceVariant),
      labelLarge: ts(14, FontWeight.w600, cs.onSurface, spacing: 0.4),
      labelMedium: ts(12, FontWeight.w500, cs.onSurfaceVariant),
      labelSmall: ts(11, FontWeight.w500, cs.onSurfaceVariant),
    );
  }

  static AppBarTheme _buildAppBarTheme(ColorScheme cs, Color bg) {
    return AppBarTheme(
      backgroundColor: bg,
      surfaceTintColor: Colors.transparent, // évite le tint bleuté en dark
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: Colors.black12,
      centerTitle: false,
      iconTheme: IconThemeData(color: cs.onSurface),
      actionsIconTheme: IconThemeData(color: cs.onSurface),
      titleTextStyle: GoogleFonts.poppins(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: cs.onSurface,
      ),
    );
  }

  static CardThemeData _buildCardTheme(Color cardColor) {
    return CardThemeData(
      elevation: 0,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: cardColor,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
    );
  }

  static ElevatedButtonThemeData _buildElevatedButtonTheme(
      ColorScheme cs, String font) {
    return ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: cs.primary,
        foregroundColor: cs.onPrimary,
        disabledBackgroundColor: cs.primary.withValues(alpha: 0.4),
        elevation: 0,
        padding:
            const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
        textStyle: GoogleFonts.getFont(font,
            fontSize: 15, fontWeight: FontWeight.w600),
        minimumSize: const Size(double.infinity, 52),
      ),
    );
  }

  static OutlinedButtonThemeData _buildOutlinedButtonTheme(
      ColorScheme cs, String font) {
    return OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: cs.primary,
        side: BorderSide(color: cs.primary, width: 1.5),
        padding:
            const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)),
        textStyle: GoogleFonts.getFont(font,
            fontSize: 15, fontWeight: FontWeight.w600),
        minimumSize: const Size(double.infinity, 52),
      ),
    );
  }

  static InputDecorationTheme _buildInputDecorationTheme(
      ColorScheme cs, bool isDark) {
    // Fill adapté au mode : en dark → surfaceContainerHighest (teinté),
    // en light → gris très clair
    final fillColor = isDark
        ? cs.surfaceContainerHighest
        : const Color(0xFFF1F3F4);

    return InputDecorationTheme(
      filled: true,
      fillColor: fillColor,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: cs.primary, width: 1.5)),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: cs.error, width: 1.5)),
      focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: cs.error, width: 2)),
      hintStyle:
          GoogleFonts.poppins(fontSize: 14, color: cs.onSurfaceVariant),
      labelStyle: GoogleFonts.poppins(fontSize: 14, color: cs.onSurface),
    );
  }

  static BottomNavigationBarThemeData _buildBottomNavTheme(
      ColorScheme cs, Color bg) {
    return BottomNavigationBarThemeData(
      type: BottomNavigationBarType.fixed,
      backgroundColor: bg,
      selectedItemColor: cs.primary,
      unselectedItemColor: cs.onSurfaceVariant,
      elevation: 8,
      selectedLabelStyle:
          GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600),
      unselectedLabelStyle: GoogleFonts.poppins(fontSize: 11),
    );
  }

  static ChipThemeData _buildChipTheme(ColorScheme cs) {
    return ChipThemeData(
      backgroundColor: cs.surfaceContainerHighest,
      selectedColor: cs.primary.withValues(alpha: 0.15),
      labelStyle:
          GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w500),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20)),
      side: BorderSide.none,
    );
  }

  /// Bottom sheet avec bg thémé — s'applique à showModalBottomSheet()
  static BottomSheetThemeData _buildBottomSheetTheme(ColorScheme cs) {
    return BottomSheetThemeData(
      backgroundColor: cs.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    );
  }

  /// Dialog avec bg thémé
  static DialogThemeData _buildDialogTheme(ColorScheme cs) {
    return DialogThemeData(
      backgroundColor: cs.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20)),
    );
  }

  // ── Fallback statique (avant chargement API) ──────────────────────────────

  static ThemeData get lightFallback =>
      buildLight(StoreThemeModel.fallback);
  static ThemeData get darkFallback =>
      buildDark(StoreThemeModel.fallback);
}
