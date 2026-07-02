import 'package:flutter/material.dart';

/// Shared visual language for both the kiosk display and the admin dashboard.
class AppTheme {
  AppTheme._();

  // Brand palette: deep maroon/burgundy signage (IDS-style prayer board).
  static const Color primary = Color(0xFF7A3340);
  static const Color primaryDark = Color(0xFF7A3340);
  static const Color accent = Color(0xFFC9A14A);

  // Display (kiosk) maroon field + the two alternating sidebar bands.
  static const Color displayBg = Color(0xFF551E28);
  static const Color displayBgTop = Color(0xFF652835);
  static const Color paneJamaah = Color(0xFF6E2C38);
  static const Color paneAdhan = Color(0xFF4A1B24);

  /// Warm off-white used for prayer name labels on the display.
  static const Color displayCream = Color(0xFFF1E2CF);

  /// Hairline used for the engraved frame separators on the display (a pale
  /// line over the maroon reads as a soft pink groove, as on the reference
  /// board). Pair with [displayDividerShadow] for the bevel.
  static const Color displayDivider = Color(0x59FFFFFF);
  static const Color displayDividerShadow = Color(0x40000000);

  /// Stroke for the hand-drawn ornamental curl at the panel's bottom-left
  /// corner (a touch brighter than the frame lines so it reads as ink).
  static const Color displayFlourish = Color(0x99F1E2CF);

  /// Signage typeface. The reference board uses Tahoma (the classic Windows
  /// Latin+Arabic UI font); it's installed on the Windows kiosk and on dev
  /// machines, so we reference it by name with humanist sans fallbacks rather
  /// than bundling it (Tahoma isn't redistributable).
  static const String fontFamily = 'Tahoma';
  static const List<String> fontFallback = <String>[
    'Verdana',
    'Segoe UI',
    'Arial',
    'sans-serif',
  ];

  /// Light theme used by the admin web dashboard.
  static ThemeData admin() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      secondary: accent,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFallback,
      scaffoldBackgroundColor: const Color(0xFFF4F6F5),
      appBarTheme: const AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.black.withValues(alpha: 0.06)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        isDense: true,
      ),
    );
  }

  /// Dark, high-contrast theme used by the kiosk display.
  static ThemeData display() {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.dark,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFallback,
      scaffoldBackgroundColor: displayBg,
    );
  }
}
