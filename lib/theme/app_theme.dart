import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryColor = Color(0xFF003B36); // Dark Green
  static const Color accentColor = Color(0xFF008BA3); // Teal
  static const Color backgroundLight = Color(0xFFF7F9F9);
  static const Color textDark = Color(0xFF2C3E50);
  static const Color textLight = Color(0xFF7F8C8D);
  static const Color white = Colors.white;
  static const Color borderLight = Color(0xFFD1D8D8);

  static ThemeData get lightTheme {
    return ThemeData(
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundLight,
      colorScheme: ColorScheme.fromSwatch().copyWith(
        primary: primaryColor,
        secondary: accentColor,
      ),
      fontFamily: 'Inter', // Or whichever font the design uses, defaulting to Roboto
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: primaryColor),
        titleTextStyle: TextStyle(
          color: primaryColor,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
