# Localization Guide for Myagoraz

This guide explains how to use the new localization system that automatically detects device language and allows users to change languages dynamically.

## Overview

The new localization system provides:

- **Automatic device language detection** with fallback to English
- **Dynamic language switching** without app restart
- **Persistent language preferences** stored locally
- **Easy-to-use helper functions** for accessing localized strings
- **Consistent language usage** throughout the app

## How It Works

### 1. Language Detection

- On first launch, the app detects the device language
- If the device language is supported (English or Arabic), it's used
- If not supported, English is used as fallback
- User's language choice is saved and persists across app launches

### 2. Language Switching

- Users can change language through the language selector
- Language changes take effect immediately
- Users can reset to device language if needed

## Usage Examples

### Basic Localization

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../helpers/localization_helper.dart';

class MyWidget extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Text(
      ref.l((localizations) => localizations.welcomeTitle),
    );
  }
}
```

### With Fallback

```dart
Text(
  ref.lf(
    (localizations) => localizations.someKey,
    'Fallback text if key not found',
  ),
);
```

### Language-Specific Logic

```dart
if (ref.isArabic) {
  // Arabic-specific logic
} else if (ref.isEnglish) {
  // English-specific logic
}

// Get current language code
String currentLang = ref.currentLanguage;
```

### Direct Language Access

```dart
// Get string for specific language
String arabicText = LocalizationHelper.getStringForLanguage(
  'ar',
  (localizations) => localizations.welcomeTitle,
);
```

## Adding Language Selector to Your App

### Option 1: Full Language Selector (Recommended)

```dart
import '../ui/widgets/language_selector.dart';

AppBar(
  actions: [
    const LanguageSelector(),
  ],
)
```

### Option 2: Simple Toggle Button

```dart
import '../ui/widgets/language_selector.dart';

AppBar(
  actions: [
    const LanguageToggleButton(),
  ],
)
```

## Migration from Old System

### Before (Hardcoded Language)

```dart
// OLD - Don't do this
final localizations = AppLocalizations('ar');
Text(localizations.welcomeTitle)
```

### After (Dynamic Language)

```dart
// NEW - Do this
Text(ref.l((localizations) => localizations.welcomeTitle))
```

## Supported Languages

- **English (en)**: Default fallback language
- **Arabic (ar)**: Full RTL support

## Adding New Languages

1. Add new language to `LanguageProvider.supportedLanguages`
2. Add language name to `LanguageProvider.languageNames`
3. Add new language section to `_localizedValues` in `app_localizations.dart`
4. Update `supportedLocales` in `main.dart`

## Best Practices

1. **Always use the helper functions** instead of hardcoded language codes
2. **Provide fallbacks** for critical text using `ref.lf()`
3. **Test both languages** during development
4. **Use the language selector** in your app bar or settings
5. **Handle RTL layouts** properly for Arabic text

## Troubleshooting

### Language Not Changing

- Ensure you're using `ConsumerWidget` or `Consumer`
- Check that `WidgetRef ref` is properly passed
- Verify the language provider is imported

### Strings Not Found

- Check that the key exists in both language sections
- Use `ref.lf()` with fallback for missing keys
- Verify the localization file structure

### Performance Issues

- The language provider is optimized for performance
- Language changes only rebuild necessary widgets
- Shared preferences are used for persistence

## Example Implementation

Here's a complete example of a localized widget:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../helpers/localization_helper.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(ref.l((localizations) => localizations.welcomeTitle)),
        actions: [
          const LanguageSelector(), // Add language selector
        ],
      ),
      body: Column(
        children: [
          Text(ref.l((localizations) => localizations.welcomeSubtitle1)),
          Text(ref.l((localizations) => localizations.welcomeSubtitle2)),
          ElevatedButton(
            onPressed: () {
              // Language-specific logic
              if (ref.isArabic) {
                // Arabic button logic
              } else {
                // English button logic
              }
            },
            child: Text(ref.l((localizations) => localizations.welcomeSignUp)),
          ),
        ],
      ),
    );
  }
}
```

## Dependencies

Make sure these dependencies are in your `pubspec.yaml`:

```yaml
dependencies:
  shared_preferences: ^2.0.18
  flutter_riverpod: ^2.6.1
```

## Testing

Test your localization by:

1. Changing device language in system settings
2. Using the language selector in the app
3. Verifying RTL layout for Arabic
4. Checking that all text is properly localized

## Support

If you encounter issues:

1. Check the console for error messages
2. Verify all imports are correct
3. Ensure the language provider is properly initialized
4. Check that the localization file has no duplicate keys
