import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends StateNotifier<Locale> {
  static const String _languageKey = 'selected_language';

  LanguageProvider() : super(const Locale('en')) {
    _initializeLanguage();
  }

  /// Initialize language from device settings or saved preference
  Future<void> _initializeLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLanguage = prefs.getString(_languageKey);

      if (savedLanguage != null) {
        // Use saved language preference
        state = Locale(savedLanguage);
      } else {
        // Use device language with fallback
        final deviceLanguage =
            ui.PlatformDispatcher.instance.locale.languageCode;
        final supportedLanguages = ['en', 'ar'];

        if (supportedLanguages.contains(deviceLanguage)) {
          state = Locale(deviceLanguage);
        } else {
          // Fallback to English if device language is not supported
          state = const Locale('en');
        }
      }
    } catch (e) {
      // Fallback to English on error
      state = const Locale('en');
    }
  }

  /// Change the app language
  Future<void> changeLanguage(String languageCode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_languageKey, languageCode);
      state = Locale(languageCode);
    } catch (e) {
      // Handle error silently
      debugPrint('Error changing language: $e');
    }
  }

  /// Get current language code
  String get currentLanguage => state.languageCode;

  /// Check if current language is Arabic
  bool get isArabic => currentLanguage == 'ar';

  /// Check if current language is English
  bool get isEnglish => currentLanguage == 'en';

  /// Get supported languages
  static List<String> get supportedLanguages => ['en', 'ar'];

  /// Get language display names
  static Map<String, String> get languageNames => {
        'en': 'English',
        'ar': 'العربية',
      };

  /// Reset to device language
  Future<void> resetToDeviceLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_languageKey);
      await _initializeLanguage();
    } catch (e) {
      debugPrint('Error resetting to device language: $e');
    }
  }
}

// Provider for language state
final languageProvider = StateNotifierProvider<LanguageProvider, Locale>((ref) {
  return LanguageProvider();
});

// Provider for current language code
final currentLanguageProvider = Provider<String>((ref) {
  return ref.watch(languageProvider).languageCode;
});

// Provider for language provider instance
final languageProviderInstance = Provider<LanguageProvider>((ref) {
  return ref.read(languageProvider.notifier);
});
