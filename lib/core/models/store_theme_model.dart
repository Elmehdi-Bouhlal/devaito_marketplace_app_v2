import 'package:flutter/material.dart';

// ── Helper: Color ↔ hex string ───────────────────────────────────────────────

Color? _parseColor(dynamic raw) {
  if (raw == null) return null;
  try {
    var hex = raw.toString().trim().replaceFirst('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    if (hex.length == 8) return Color(int.parse(hex, radix: 16));
    return null;
  } catch (_) {
    return null;
  }
}

String? _colorToHex(Color? color) {
  if (color == null) return null;
  final r = color.r.round().toRadixString(16).padLeft(2, '0');
  final g = color.g.round().toRadixString(16).padLeft(2, '0');
  final b = color.b.round().toRadixString(16).padLeft(2, '0');
  return '#$r$g$b'.toUpperCase();
}

// ── ThemeTextEntry ────────────────────────────────────────────────────────────

class ThemeTextEntry {
  final String font;
  final Color? lightColor;
  final Color? darkColor;
  final Color? lightBg;   // button only
  final Color? darkBg;    // button only

  const ThemeTextEntry({
    required this.font,
    this.lightColor,
    this.darkColor,
    this.lightBg,
    this.darkBg,
  });

  factory ThemeTextEntry.fromJson(Map<String, dynamic> json) {
    return ThemeTextEntry(
      font: (json['font'] ?? 'Poppins') as String,
      lightColor: _parseColor(json['light_color']),
      darkColor: _parseColor(json['dark_color']),
      lightBg: _parseColor(json['light_bg']),
      darkBg: _parseColor(json['dark_bg']),
    );
  }

  Map<String, dynamic> toJson() => {
    'font': font,
    if (lightColor != null) 'light_color': _colorToHex(lightColor),
    if (darkColor != null) 'dark_color': _colorToHex(darkColor),
    if (lightBg != null) 'light_bg': _colorToHex(lightBg),
    if (darkBg != null) 'dark_bg': _colorToHex(darkBg),
  };

  Color? colorFor(bool isDark) => isDark ? darkColor : lightColor;
  Color? bgFor(bool isDark) => isDark ? darkBg : lightBg;
}

// ── ThemeBodyEntry ────────────────────────────────────────────────────────────

class ThemeBodyEntry {
  final Color? lightBg;
  final Color? darkBg;

  const ThemeBodyEntry({this.lightBg, this.darkBg});

  factory ThemeBodyEntry.fromJson(Map<String, dynamic> json) {
    return ThemeBodyEntry(
      lightBg: _parseColor(json['light_bg']),
      darkBg: _parseColor(json['dark_bg']),
    );
  }

  Map<String, dynamic> toJson() => {
    if (lightBg != null) 'light_bg': _colorToHex(lightBg),
    if (darkBg != null) 'dark_bg': _colorToHex(darkBg),
  };

  Color? bgFor(bool isDark) => isDark ? darkBg : lightBg;
}

// ── StoreThemeModel ───────────────────────────────────────────────────────────

class StoreThemeModel {
  final ThemeTextEntry h1;
  final ThemeTextEntry h2;
  final ThemeTextEntry h3;
  final ThemeTextEntry h4;
  final ThemeTextEntry paragraph;
  final ThemeTextEntry button;
  final ThemeBodyEntry body;

  const StoreThemeModel({
    required this.h1,
    required this.h2,
    required this.h3,
    required this.h4,
    required this.paragraph,
    required this.button,
    required this.body,
  });

  factory StoreThemeModel.fromJson(Map<String, dynamic> json) {
    ThemeTextEntry entry(String key) => json[key] is Map
        ? ThemeTextEntry.fromJson(json[key] as Map<String, dynamic>)
        : const ThemeTextEntry(font: 'Poppins');

    return StoreThemeModel(
      h1: entry('h1'),
      h2: entry('h2'),
      h3: entry('h3'),
      h4: entry('h4'),
      paragraph: entry('paragraph'),
      button: entry('button'),
      body: json['body'] is Map
          ? ThemeBodyEntry.fromJson(json['body'] as Map<String, dynamic>)
          : const ThemeBodyEntry(),
    );
  }

  Map<String, dynamic> toJson() => {
    'h1': h1.toJson(),
    'h2': h2.toJson(),
    'h3': h3.toJson(),
    'h4': h4.toJson(),
    'paragraph': paragraph.toJson(),
    'button': button.toJson(),
    'body': body.toJson(),
  };

  Color? primaryFor(bool isDark) => button.bgFor(isDark);
  Color? onPrimaryFor(bool isDark) => button.colorFor(isDark);
  Color? surfaceFor(bool isDark) => body.bgFor(isDark);
  Color? textFor(bool isDark) => paragraph.colorFor(isDark);
  Color? headingFor(bool isDark) => h1.colorFor(isDark);

  static StoreThemeModel get fallback => StoreThemeModel(
        h1: ThemeTextEntry(font: 'Poppins',
            lightColor: const Color(0xFF1A1A2E), darkColor: Colors.white),
        h2: ThemeTextEntry(font: 'Poppins',
            lightColor: const Color(0xFF1A1A2E), darkColor: Colors.white),
        h3: ThemeTextEntry(font: 'Poppins',
            lightColor: const Color(0xFF1A1A2E), darkColor: Colors.white),
        h4: ThemeTextEntry(font: 'Poppins',
            lightColor: const Color(0xFF1A1A2E), darkColor: Colors.white),
        paragraph: ThemeTextEntry(font: 'Poppins',
            lightColor: const Color(0xFF424242),
            darkColor: const Color(0xFFE0E0E0)),
        button: ThemeTextEntry(
            font: 'Poppins',
            lightColor: Colors.white,
            darkColor: Colors.white,
            lightBg: const Color(0xFF00A651),
            darkBg: const Color(0xFF00C85E)),
        body: ThemeBodyEntry(
            lightBg: const Color(0xFFF8F9FA),
            darkBg: const Color(0xFF121212)),
      );
}
