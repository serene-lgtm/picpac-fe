import 'package:flutter/material.dart';

import 'typography.dart';

class PicpacTheme {
  const PicpacTheme._();

  static ThemeData light() {
    const seed = Color(0xFF48B3AF);
    const error = Color(0xFFCE472A);
    final scheme = ColorScheme.fromSeed(seedColor: seed);
    return ThemeData(
      useMaterial3: true,
      textTheme: PicpacTypography.textTheme,
      colorScheme: scheme.copyWith(
        primary: seed,
        secondary: const Color(0xFFA7E399),
        surface: const Color(0xFFFCF8F5),
        error: error,
      ),
      scaffoldBackgroundColor: const Color(0xFFFCF8F5),
      appBarTheme: AppBarTheme(
        titleTextStyle: PicpacTypography.pageTitle,
        centerTitle: true,
        elevation: 0,
        backgroundColor: const Color(0xFFFCF8F5),
        foregroundColor: PicpacTypography.heading,
      ),
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: PicpacTypography.hint,
        counterStyle: PicpacTypography.caption,
        errorStyle: PicpacTypography.caption.copyWith(color: error),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
