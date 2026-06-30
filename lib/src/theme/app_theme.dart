import 'package:flutter/material.dart';

/// Shared visual language for both the kiosk display and the admin dashboard.
class AppTheme {
  AppTheme._();

  // Brand palette: deep teal/green with a warm gold accent (mosque signage).
  static const Color primary = Color(0xFF0E6E63);
  static const Color primaryDark = Color(0xFF073B36);
  static const Color accent = Color(0xFFC9A14A);
  static const Color displayBg = Color(0xFF041B19);
  static const Color paneJamaah = Color(0xFF0C413B);
  static const Color paneAdhan = Color(0xFF0A332E);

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
      scaffoldBackgroundColor: displayBg,
    );
  }
}
