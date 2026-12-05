import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: brightness,
          surface: isDark ? AppColors.darkCard : AppColors.card,
        ).copyWith(
          primary: isDark ? AppColors.darkPrimary : AppColors.primary,
          onPrimary: isDark ? AppColors.darkBackground : Colors.white,
          primaryContainer: isDark
              ? AppColors.darkSoftBlue
              : AppColors.softBlue,
          onPrimaryContainer: isDark ? AppColors.darkText : AppColors.primary,
          secondary: isDark ? AppColors.darkGreen : AppColors.green,
          onSecondary: isDark ? AppColors.darkBackground : Colors.white,
          secondaryContainer: isDark
              ? AppColors.darkSoftGreen
              : AppColors.softGreen,
          onSecondaryContainer: isDark
              ? const Color(0xFFD8FBE1)
              : AppColors.green,
          onSurface: isDark ? AppColors.darkText : AppColors.navy,
          onSurfaceVariant: isDark
              ? AppColors.darkSecondaryText
              : AppColors.secondaryText,
          outline: isDark ? AppColors.darkBorder : AppColors.border,
          outlineVariant: isDark ? AppColors.darkBorder : AppColors.border,
        );
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.background,
      fontFamily: 'Roboto',
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
      ),
      dividerColor: scheme.outlineVariant,
      iconTheme: IconThemeData(color: scheme.onSurface),
      cardColor: scheme.surface,
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: base.textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outline),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? Colors.white : AppColors.navy,
        contentTextStyle: TextStyle(
          color: isDark ? AppColors.navy : Colors.white,
        ),
      ),
    );
  }
}
