import 'package:flutter/material.dart';

class AppTheme {
  // Primary Palette
  static const Color primary = Color(0xFF1E3A5F);       // Deep Navy Blue
  static const Color primaryLight = Color(0xFF2D5F8A);  // Medium Blue
  static const Color accent = Color(0xFF00C896);        // Emerald Green
  static const Color accentLight = Color(0xFF00E5A8);   // Light Teal
  static const Color warning = Color(0xFFFF9F1C);       // Amber
  static const Color danger = Color(0xFFE63946);        // Red
  static const Color success = Color(0xFF2EC4B6);       // Teal
  static const Color income = Color(0xFF00C896);        // Green for income
  static const Color expense = Color(0xFFE63946);       // Red for expense

  // Backgrounds
  static const Color background = Color(0xFFF0F4F8);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color sidebarBg = Color(0xFF1E3A5F);

  // Text
  static const Color textPrimary = Color(0xFF1A2B3C);
  static const Color textSecondary = Color(0xFF6B7C93);
  static const Color textLight = Color(0xFFFFFFFF);

  // Chart Colors
  static const List<Color> chartColors = [
    Color(0xFF00C896),
    Color(0xFF2D5F8A),
    Color(0xFFFF9F1C),
    Color(0xFFE63946),
    Color(0xFF9B5DE5),
    Color(0xFF2EC4B6),
    Color(0xFFF72585),
    Color(0xFF4361EE),
  ];

  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: background,
        fontFamily: 'Inter',
        cardTheme: CardThemeData(
          color: cardBg,
          elevation: 2,
          shadowColor: primary.withOpacity(0.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 0,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: background,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: accent, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: danger),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      );
}

class AppSpacing {
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;
}
