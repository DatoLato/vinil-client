import 'package:flutter/material.dart';

/// Палитра «тёплый янтарь на графите»: чёрный винил + цвет этикеток лейбла.
/// Все константы в одном месте, чтобы легко подкрутить оттенки.
class VinylPalette {
  const VinylPalette._();

  /// AMOLED-режим: чистый чёрный вместо графита. Переключается в «Профиле»,
  /// тема перестраивается через [themeChanged].
  static bool amoled = false;
  static final ValueNotifier<bool> themeChanged = ValueNotifier(false);

  static void setAmoled(bool value) {
    if (value == amoled) return;
    amoled = value;
    themeChanged.value = value;
  }

  static const background = Color(0xFF121212);
  static const surface = Color(0xFF1E1C1A);
  static const surfaceVariant = Color(0xFF2A2622);
  static const accent = Color(0xFFF2A65A);
  static const accentDim = Color(0xFF8C5A2B);
  static const textPrimary = Color(0xFFEDE6DD);
  static const textSecondary = Color(0xFFB7AC9E);
  static const success = Color(0xFF7BC47F);
  static const error = Color(0xFFE57373);
}

/// Тёмная тема приложения. Стили карточек и полей задаются в виджетах
/// через VinylPalette — так не зависим от переименований в ThemeData
/// между версиями Flutter.
ThemeData buildVinylTheme({bool amoled = false}) {
  // В AMOLED-режиме чёрный фон экономит батарею OLED-экранов: поверхности
  // едва подсвечены, чтобы карточки читались на чистом чёрном.
  final background =
      amoled ? const Color(0xFF000000) : VinylPalette.background;
  final surface = amoled ? const Color(0xFF0C0A09) : VinylPalette.surface;
  final surfaceVariant =
      amoled ? const Color(0xFF1A1613) : VinylPalette.surfaceVariant;

  final scheme = ColorScheme.fromSeed(
    seedColor: VinylPalette.accent,
    brightness: Brightness.dark,
    primary: VinylPalette.accent,
    onPrimary: const Color(0xFF201409),
    secondary: VinylPalette.accentDim,
    onSecondary: VinylPalette.textPrimary,
    surface: surface,
    onSurface: VinylPalette.textPrimary,
    surfaceVariant: surfaceVariant,
    onSurfaceVariant: VinylPalette.textSecondary,
    error: VinylPalette.error,
    onError: const Color(0xFF2A0E0E),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    cardTheme: CardThemeData(color: surface, elevation: 0),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: VinylPalette.textPrimary,
      elevation: 0,
      centerTitle: false,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: surfaceVariant,
      contentTextStyle: const TextStyle(color: VinylPalette.textPrimary),
      behavior: SnackBarBehavior.floating,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: VinylPalette.accent,
    ),
  );
}

/// Единое оформление полей ввода: залитые тёмные поля со скруглением,
/// без рамок — как в современных Material 3 приложениях.
InputDecoration vinylField(String hint, {IconData? icon, Widget? suffix}) {
  return InputDecoration(
    hintText: hint,
    prefixIcon: icon == null ? null : Icon(icon, color: VinylPalette.accentDim),
    suffixIcon: suffix,
    filled: true,
    fillColor: VinylPalette.surfaceVariant,
    isDense: true,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
  );
}
