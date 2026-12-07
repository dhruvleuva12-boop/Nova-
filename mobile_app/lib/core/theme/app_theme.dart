import 'package:flutter/material.dart';

class NovaColors {
  static const bg = Color(0xFF05060F);
  static const navy = Color(0xFF0B1030);
  static const card = Color(0xFF111735);
  static const blue = Color(0xFF2EA8FF);
  static const purple = Color(0xFF8B5CF6);
  static const danger = Color(0xFFFF5C7A);
  static const ok = Color(0xFF34D399);
  static const gradient = LinearGradient(colors: [blue, purple], begin: Alignment.topLeft, end: Alignment.bottomRight);
}

class AppTheme {
  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(seedColor: NovaColors.purple, brightness: Brightness.dark).copyWith(
      primary: NovaColors.blue,
      secondary: NovaColors.purple,
      surface: NovaColors.navy,
      error: NovaColors.danger,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: NovaColors.bg,
      appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent, elevation: 0, scrolledUnderElevation: 0),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: NovaColors.navy,
        indicatorColor: NovaColors.purple.withValues(alpha: 0.35),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: NovaColors.card,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      ),
    );
  }

  static ThemeData light() => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: NovaColors.purple),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      );
}
