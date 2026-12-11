import 'package:flutter/material.dart';

import 'package:ai_vlog_app/resources/app_tokens.dart';

class AppTheme {
  static ThemeData light() => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppTokens.canvas,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppTokens.azure,
      surface: AppTokens.canvas,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.cardRadius),
      ),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: AppTokens.ice,
      checkmarkColor: AppTokens.azure,
      side: BorderSide.none,
      shape: StadiumBorder(),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppTokens.box,
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: AppTokens.azure, width: 1.5),
        borderRadius: BorderRadius.circular(16),
      ),
      border: OutlineInputBorder(
        borderSide: BorderSide.none,
        borderRadius: BorderRadius.circular(16),
      ),
    ),
  );
}
