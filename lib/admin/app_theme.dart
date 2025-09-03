import 'package:flutter/material.dart';

ThemeData adminTheme() {
  const primary = Color(0xFF082032);
  final base = ThemeData(
    colorScheme:
        ColorScheme.fromSeed(seedColor: primary, brightness: Brightness.light),
    useMaterial3: true,
  );
  return base.copyWith(
    colorScheme: base.colorScheme.copyWith(
      primary: primary,
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFF0F2A40),
    ),
    scaffoldBackgroundColor: const Color(0xFFF7F9FC),
    cardTheme: const CardThemeData(
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      surfaceTintColor: Colors.transparent,
    ),
  );
}
