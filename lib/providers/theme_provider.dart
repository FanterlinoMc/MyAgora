import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../Widgets/app_palettes.dart';

export '../Widgets/app_palettes.dart';

class ThemeProvider extends StateNotifier<ThemeMode> {
  static const String _themeKey = 'theme_mode';

  ThemeProvider() : super(ThemeMode.system) {
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_themeKey);
      if (saved != null) {
        state = _stringToThemeMode(saved);
      }
    } catch (_) {}
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themeKey, _themeModeToString(mode));
    } catch (_) {}
  }

  String _themeModeToString(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }

  ThemeMode _stringToThemeMode(String value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }
}

final themeProvider = StateNotifierProvider<ThemeProvider, ThemeMode>((ref) {
  return ThemeProvider();
});

/// The colour theme chosen in Settings: a palette id from `app_palettes.dart`
/// and, for the custom one, its seed colour. Kept on the device.
class PaletteChoice {
  final String id;
  final Color? customSeed;

  const PaletteChoice({required this.id, this.customSeed});

  AppPalette get palette => resolvePalette(id, customSeed);
}

class PaletteNotifier extends StateNotifier<PaletteChoice> {
  static const String _idKey = 'theme_palette';
  static const String _seedKey = 'theme_custom_seed';

  PaletteNotifier() : super(const PaletteChoice(id: defaultPaletteId)) {
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString(_idKey);
      final seed = prefs.getInt(_seedKey);
      if (id != null || seed != null) {
        state = PaletteChoice(
          id: id ?? defaultPaletteId,
          customSeed: seed == null ? null : Color(seed),
        );
      }
    } catch (_) {}
  }

  /// Picks a ready-made palette. The custom colour is remembered, so going
  /// back to Custom later restores it.
  Future<void> choose(String id) async {
    state = PaletteChoice(id: id, customSeed: state.customSeed);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_idKey, id);
    } catch (_) {}
  }

  /// Picks the shopper's own colour.
  Future<void> chooseCustom(Color seed) async {
    state = PaletteChoice(id: customPaletteId, customSeed: seed);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_idKey, customPaletteId);
      await prefs.setInt(_seedKey, seed.toARGB32());
    } catch (_) {}
  }
}

final paletteProvider =
    StateNotifierProvider<PaletteNotifier, PaletteChoice>((ref) {
  return PaletteNotifier();
});
