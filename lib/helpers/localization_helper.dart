import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../Widgets/design_tokens.dart';
import '../l10n/app_localizations.dart';
import '../providers/language_provider.dart';

/// Helper class for easy localization access
class LocalizationHelper {
  /// Get localized string using current language
  static String getString(
      WidgetRef ref, String Function(AppLocalizations) getter) {
    final currentLanguage = ref.watch(currentLanguageProvider);
    final localizations = AppLocalizations(currentLanguage);
    return getter(localizations);
  }

  /// Get localized string with fallback
  static String getStringWithFallback(
    WidgetRef ref,
    String Function(AppLocalizations) getter,
    String fallback,
  ) {
    try {
      return getString(ref, getter);
    } catch (e) {
      return fallback;
    }
  }

  /// Get current language code
  static String getCurrentLanguage(WidgetRef ref) {
    return ref.watch(currentLanguageProvider);
  }

  /// Check if current language is Arabic
  static bool isArabic(WidgetRef ref) {
    return getCurrentLanguage(ref) == 'ar';
  }

  /// Check if current language is English
  static bool isEnglish(WidgetRef ref) {
    return getCurrentLanguage(ref) == 'en';
  }

  /// Get localized string for specific language
  static String getStringForLanguage(
    String languageCode,
    String Function(AppLocalizations) getter,
  ) {
    final localizations = AppLocalizations(languageCode);
    return getter(localizations);
  }
}

/// Extension on WidgetRef for easier localization access
extension LocalizationExtension on WidgetRef {
  /// Get localized string using current language
  String l(String Function(AppLocalizations) getter) {
    return LocalizationHelper.getString(this, getter);
  }

  /// Get localized string with fallback
  String lf(String Function(AppLocalizations) getter, String fallback) {
    return LocalizationHelper.getStringWithFallback(this, getter, fallback);
  }

  /// Get current language code
  String get currentLanguage => LocalizationHelper.getCurrentLanguage(this);

  /// Check if current language is Arabic
  bool get isArabic => LocalizationHelper.isArabic(this);

  /// Check if current language is English
  bool get isEnglish => LocalizationHelper.isEnglish(this);

  /// An [AgoraTokens] text style adjusted for the active locale.
  ///
  /// The redesign spec sets Arabic 2px smaller with 1.4–1.5 leading
  /// (`AgoraTokens.arabic`), because Alexandria runs taller than Roboto at the
  /// same nominal size. Directional insets get RTL *mirroring* right; they do
  /// nothing for type, so every localised label needs this as well.
  ///
  /// Do **not** apply it to rank numerals, prices, or clock values: the spec
  /// keeps those in Western digits at weight 900 in both languages, and
  /// shrinking them would break the alignment they share with the Latin
  /// composition.
  TextStyle localizedStyle(TextStyle base) =>
      isArabic ? AgoraTokens.arabic(base) : base;

  /// An eyebrow's word, cased for the active script.
  ///
  /// `toUpperCase()` is a no-op on Arabic, and the merged screens already drop
  /// it there (1a's tier chip, 1c's promoted eyebrow, 2f's order card). This is
  /// that same call, in the place every localised string already passes
  /// through, so screen 4d does not add a fourth private copy of it.
  ///
  /// The other half of 2f's fix — clearing the eyebrow's caps tracking, which
  /// pulls Arabic's cursive joins apart — now lives inside
  /// [AgoraTokens.arabic] and so comes free with [localizedStyle].
  String eyebrow(String label) => isArabic ? label : label.toUpperCase();
}
