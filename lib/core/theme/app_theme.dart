import 'package:flutter/material.dart';

abstract final class AppColors {
  static const background = Color(0xFF1C1E22);
  static const surface = Color(0xFF26292F);
  static const border = Color(0xFF353941);
  static const outline = Color(0xFF444A55);
  static const text = Color(0xFFECEEF2);
  static const muted = Color(0xFFA3A9B5);
  static const prussian = Color(0xFF0B4F7C); // buttons, selected states
  static const accent = Color(0xFF2F86C0); // bars, charts
  static const accentText = Color(0xFF6DB3E3); // links, active labels
  static const warning = Color(0xFFE0A84F);
}

ThemeData buildAppTheme() {
  const outline = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(10)),
    borderSide: BorderSide(color: AppColors.outline),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.accent,
      onPrimary: Colors.white,
      secondary: AppColors.accentText,
      surface: AppColors.surface,
      onSurface: AppColors.text,
      outline: AppColors.outline,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: AppColors.background,
      border: outline,
      enabledBorder: outline,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.prussian,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(48),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        side: const BorderSide(color: AppColors.outline),
        minimumSize: const Size(0, 48),
      ),
    ),
  );
}
