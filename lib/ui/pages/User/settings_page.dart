import 'package:myagoraz/Widgets/button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../helpers/localization_helper.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/language_provider.dart';
import '../../../providers/onboarding_providers.dart';
import '../../../providers/theme_provider.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeProvider);
    final languageCode = ref.watch(currentLanguageProvider);
    final onboardingStep = ref.watch(onboardingStateProvider);
    final themeNotifier = ref.read(themeProvider.notifier);
    final languageNotifier = ref.read(languageProviderInstance);
    final editProfileRoute =
        onboardingStep == AppOnboardingStep.completedStoreOwner
            ? '/EditStoreProfilePage'
            : '/EditProfilePage';

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(ref.l((l) => l.settings) ?? 'Settings'),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        children: [
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.person_outline_rounded),
            title: Text(ref.l((l) => l.editProfile) ?? 'Edit Profile'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push(editProfileRoute),
          ),
          const Divider(height: 0),
          ListTile(
            title: Text(ref.l((l) => l.theme) ?? 'Theme'),
            subtitle: Text(_themeModeLabel(themeMode, ref)),
            trailing: DropdownButton<ThemeMode>(
              value: themeMode,
              onChanged: (mode) {
                if (mode != null) themeNotifier.setThemeMode(mode);
              },
              items: [
                DropdownMenuItem(
                  value: ThemeMode.system,
                  child: Text(ref.l((l) => l.system) ?? 'System'),
                ),
                DropdownMenuItem(
                  value: ThemeMode.light,
                  child: Text(ref.l((l) => l.light) ?? 'Light'),
                ),
                DropdownMenuItem(
                  value: ThemeMode.dark,
                  child: Text(ref.l((l) => l.dark) ?? 'Dark'),
                ),
              ],
            ),
          ),
          const Divider(height: 0),
          ListTile(
            title: Text(ref.l((l) => l.language) ?? 'Language'),
            subtitle: Text(
                LanguageProvider.languageNames[languageCode] ?? languageCode),
            trailing: DropdownButton<String>(
              value: languageCode,
              onChanged: (code) {
                if (code != null) languageNotifier.changeLanguage(code);
              },
              items: [
                ...LanguageProvider.supportedLanguages.map((code) =>
                    DropdownMenuItem(
                      value: code,
                      child: Text(LanguageProvider.languageNames[code] ?? code),
                    )),
              ],
            ),
          ),
          const Divider(height: 0),
          ListTile(
            title: Text(ref.l((l) => l.resetLanguageToDevice) ??
                'Reset Language to Device'),
            trailing: ElevatedButton(
              onPressed: () => languageNotifier.resetToDeviceLanguage(),
              child: Text(ref.l((l) => l.reset) ?? 'Reset'),
            ),
          ),
          Consumer(
            builder: (context, ref, _) {
              final authNotifier = ref.read(authProvider.notifier);
              return Padding(
                padding: EdgeInsets.only(top: 24.0, left: 16, right: 16),
                child: CloudButton(
                    name: ref.l((l) => l.signOut) ?? 'Sign Out',
                    onPressed: () async {
                      await authNotifier.signOut();
                      if (context.mounted) {
                        context.go('/SignInPage');
                      }
                    }),
              );
            },
          ),
        ],
      ),
    );
  }

  String _themeModeLabel(ThemeMode mode, WidgetRef ref) {
    switch (mode) {
      case ThemeMode.light:
        return ref.l((l) => l.light) ?? 'Light';
      case ThemeMode.dark:
        return ref.l((l) => l.dark) ?? 'Dark';
      case ThemeMode.system:
        return ref.l((l) => l.system) ?? 'System';
    }
  }
}
