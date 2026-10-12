import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF1E1E1E),
      colorScheme: const ColorScheme.dark(
        surface: Color(0xFF28282B),
        primary: Color(0xFFE53935),
        secondary: Color(0xFF3B82F6),
        onSurface: Colors.white,
        onSurfaceVariant: Colors.white60,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF181818),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFF353538), width: 1),
        ),
        color: const Color(0xFF28282B),
      ),
      dividerColor: const Color(0xFF333336),
    );
  }

  static ThemeData get lightTheme => darkTheme;
}
