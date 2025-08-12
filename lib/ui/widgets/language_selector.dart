import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/language_provider.dart';

class LanguageSelector extends ConsumerWidget {
  const LanguageSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLanguage = ref.watch(currentLanguageProvider);
    final languageNotifier = ref.read(languageProviderInstance);

    return PopupMenuButton<String>(
      icon: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.language,
            color: Theme.of(context).iconTheme.color,
          ),
          const SizedBox(width: 4),
          Text(
            _getLanguageDisplayName(currentLanguage),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
      onSelected: (String languageCode) {
        if (languageCode == 'reset') {
          languageNotifier.resetToDeviceLanguage();
        } else {
          languageNotifier.changeLanguage(languageCode);
        }
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        ...LanguageProvider.supportedLanguages.map((languageCode) {
          return PopupMenuItem<String>(
            value: languageCode,
            child: Row(
              children: [
                Text(
                  LanguageProvider.languageNames[languageCode]!,
                  style: TextStyle(
                    fontWeight: currentLanguage == languageCode
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
                if (currentLanguage == languageCode) ...[
                  const SizedBox(width: 8),
                  Icon(
                    Icons.check,
                    size: 16,
                    color: Theme.of(context).primaryColor,
                  ),
                ],
              ],
            ),
          );
        }),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: 'reset',
          child: Row(
            children: [
              Icon(Icons.refresh, size: 16),
              SizedBox(width: 8),
              Text(
                'Reset to Device Language',
                style: TextStyle(fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _getLanguageDisplayName(String languageCode) {
    return LanguageProvider.languageNames[languageCode] ??
        languageCode.toUpperCase();
  }
}

// Alternative: Simple language toggle button
class LanguageToggleButton extends ConsumerWidget {
  const LanguageToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLanguage = ref.watch(currentLanguageProvider);
    final languageNotifier = ref.read(languageProviderInstance);

    return IconButton(
      icon: Icon(
        currentLanguage == 'ar' ? Icons.language : Icons.language,
        color: Theme.of(context).iconTheme.color,
      ),
      onPressed: () {
        // Toggle between English and Arabic
        final newLanguage = currentLanguage == 'ar' ? 'en' : 'ar';
        languageNotifier.changeLanguage(newLanguage);
      },
      tooltip:
          currentLanguage == 'ar' ? 'Switch to English' : 'التبديل إلى العربية',
    );
  }
}
