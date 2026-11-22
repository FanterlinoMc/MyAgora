// DIRECTION CONTRACT — Settings (`/Settings`)
//
// NO SPEC PAGE. The 26-screen redesign has no settings screen; 2g draws the
// language and theme rows and then defers the rest here with a gear glyph. So
// this screen EXTENDS the system rather than following a drawing, and the
// thing it extends is 2g itself.
//
// THESIS: settings is 2g's settings band on its own page — the same rows, the
//   same rules, the same sheets. It is imported, not copied: `YouSettingsRow`,
//   `YouSettingsRule` and `showYouChoiceSheet` are public in `you_sections.dart`
//   and are used here verbatim. Two account surfaces that "look alike" because
//   two agents each wrote a row is how a design system rots; one widget in two
//   places is how it holds.
// OWN-WORLD: themed, never signage — 2g's rule for the account's own pages.
//   Colours are `colorScheme` roles (the 2026-11-22 redesign palette); the
//   page has no filled primary button.
// HONESTY:
//   · "Reset language to device" is an ACTION, not a state, and is drawn as a
//     row rather than as a label with a button beside it. `LanguageProvider`
//     exposes no "following the device" flag — `resetToDeviceLanguage` clears
//     the stored preference and re-reads the platform locale — so there is no
//     truthful value to print next to it, and the row says so by carrying
//     none. It confirms with a snackbar because otherwise a reset to the
//     language you were already in looks like nothing happened.
//   · Language options are endonyms ("English", "العربية"), so each is legible
//     to the person who would pick it whichever language is active — 2g's
//     choice.
//   · No signed-out branch: `/Settings` is absent from `isPublicAppPath`, so
//     the router sends a signed-out visitor to sign-in before this builds.
//   · Delete my account (2026-09-21, Google Play's requirement) is the last
//     band on the page, separated by a gap, and it is the only control here
//     that is offered conditionally: `DeleteAccountBand` renders nothing until
//     `delete_my_account` answers, because a dead destructive button is worse
//     than no button. It is not repeated on 2g or 4f — both reach this page.
//
// TWO BUGS THIS FIXES
//   · The page set `automaticallyImplyLeading: false` and is reached only by
//     `context.push` (2g's gear, 4f's rail). On web there is no back gesture,
//     so it was a dead end with no way out but the URL bar. It now carries 4f's
//     back button, `canPop` guarded because the route is reachable by URL.
//   · Sign out had no confirmation here while the identical action on 2g did.
//     Guarding one entrance and not the other is worse than either choice, so
//     this now shows 2g's dialog, with 2g's strings. THIS IS AN ADDED
//     BEHAVIOUR, not a preserved one — the path itself (`signOut()` then
//     `go('/SignInPage')`) is unchanged.
//
// WIDTHS THIS WAS BUILT AGAINST
//   A settings list is prose, so it never spreads: below 900 it is clamped to
//   the 424 the mobile spec was drawn at, inset 18 a side; at 900 and up it
//   keeps `AgoraTokens.webReadingColumnMax` (720) centred in the viewport.
//     320 → column 284. The tight case is Arabic: "إعادة تعيين اللغة إلى
//          الجهاز" is the longest label on the page, and it sits in
//          `YouSettingsRow`'s `Flexible` at `maxLines: 2` with a 20px glyph,
//          a 14 gap and a 20 chevron beside it — 284 − 58 = 226 for the label,
//          which wraps to two lines and cannot overflow. Nothing on this page
//          puts a fixed-width control beside a label.
//     424 → column 388.  899 → still the mobile branch, still 424.
//     900 → 720 centred, side 90.   1024 → 720, side 152.
//     1272 → 720, side 276.  1440 → 720, side 360.  1920 → 720, side 600.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/language_provider.dart';
import '../../../providers/onboarding_providers.dart';
import '../../../providers/theme_provider.dart';
import 'color_theme_sheet.dart';
import 'delete_account.dart';
import 'you_data.dart';
import 'you_sections.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        bottom: false,
        // Constraints, not MediaQuery: this route can be pushed over either
        // shell, and the width it is actually given is what decides.
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isDesktop =
                constraints.maxWidth >= AgoraTokens.webBreakpoint;
            final double column = isDesktop
                ? AgoraTokens.webReadingColumnMax
                : AgoraTokens.mobileFrame.width;

            return Center(
              // `SizedBox` still honours a narrower incoming constraint, so
              // this is min(column, viewport) — a clamp on desktop, a no-op on
              // a 320 phone. 2g's arrangement.
              child: SizedBox(
                width: column,
                child: _SettingsBody(isDesktop: isDesktop),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SettingsBody extends ConsumerWidget {
  final bool isDesktop;

  const _SettingsBody({required this.isDesktop});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = ref.watch(currentLanguageProvider);
    final themeMode = ref.watch(themeProvider);
    final onboarding = ref.watch(onboardingStateProvider);
    final canOpenStore = ref.watch(youCanOpenStoreProvider);

    // An owner has two things to edit and sees both, each named for what it
    // opens (CTO decision, 2026-09-15): the storefront form and the person.
    // This row used to send an owner to the storefront under "Edit profile",
    // while 2g and 4f sent the same owner to the person. Everybody else edits
    // the person, under the label they always had.
    final isStoreOwner = onboarding == AppOnboardingStep.completedStoreOwner;

    return ListView(
      padding: EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        isDesktop ? AgoraTokens.s26 : AgoraTokens.s10,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
      ),
      children: <Widget>[
        _Masthead(isDesktop: isDesktop),
        const SizedBox(height: AgoraTokens.s18),
        const YouSettingsRule(),
        if (isStoreOwner) ...<Widget>[
          YouSettingsRow(
            icon: Icons.storefront_outlined,
            label: l10n.youEditStoreAction,
            onTap: () => context.push('/EditStoreProfilePage'),
          ),
          const YouSettingsRule(),
          YouSettingsRow(
            icon: Icons.person_outline_rounded,
            label: l10n.youEditPersonalAction,
            onTap: () => context.push('/EditProfilePage'),
          ),
        ] else
          YouSettingsRow(
            icon: Icons.person_outline_rounded,
            label: l10n.editProfile,
            onTap: () => context.push('/EditProfilePage'),
          ),
        const YouSettingsRule(),
        YouSettingsRow(
          icon: Icons.translate_rounded,
          label: l10n.language,
          value: LanguageProvider.languageNames[languageCode] ?? languageCode,
          onTap: () => _pickLanguage(context, ref, languageCode),
        ),
        const YouSettingsRule(),
        YouSettingsRow(
          icon: Icons.restart_alt_rounded,
          label: l10n.resetLanguageToDevice,
          onTap: () => _resetLanguage(context, ref),
        ),
        const YouSettingsRule(),
        YouSettingsRow(
          icon: Icons.contrast_rounded,
          label: l10n.theme,
          value: _themeLabel(l10n, themeMode),
          onTap: () => _pickTheme(context, ref, themeMode),
        ),
        const YouSettingsRule(),
        // The colour theme: ready-made palettes and the shopper's own colour
        // (`color_theme_sheet.dart`); applies live, in light and dark.
        YouSettingsRow(
          icon: Icons.palette_outlined,
          label: l10n.settingsColorTheme,
          value: colorThemeName(l10n, ref.watch(paletteProvider)),
          onTap: () => showColorThemeSheet(context),
        ),
        const YouSettingsRule(),
        // What we tell you about: per-kind switches and quiet hours
        // (messaging's `/NotificationSettings`). The inbox itself stays on the
        // bell; this row is only the choice of what may interrupt.
        YouSettingsRow(
          icon: Icons.notifications_none_rounded,
          label: l10n.notificationSettings,
          onTap: () => context.push('/NotificationSettings'),
        ),
        const YouSettingsRule(),
        // 2g's row, for the same account: a completed shopper with no store.
        if (canOpenStore) ...<Widget>[
          YouSettingsRow(
            icon: Icons.add_business_outlined,
            label: ref.watch(storeSetupPendingProvider)
                ? l10n.youResumeStoreAction
                : l10n.youOpenStoreAction,
            onTap: () => confirmAndOpenStore(context),
          ),
          const YouSettingsRule(),
        ],
        YouSettingsRow(
          icon: Icons.logout_rounded,
          label: l10n.signOut,
          isDestructive: true,
          onTap: () => _confirmSignOut(context, ref),
        ),
        const YouSettingsRule(),
        // The account's one irreversible action, in its own band below a gap
        // (`delete_account.dart`). It draws nothing at all until the
        // `delete_my_account` probe answers, so an unmigrated database shows
        // no trace of it. This page is the account's settings on both shells —
        // 2g's gear reaches it on a phone, 4f's rail row on desktop — so it is
        // the one place the entry point needs to be.
        const DeleteAccountBand(),
      ],
    );
  }

  static String _themeLabel(AppLocalizations l10n, ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return l10n.light;
      case ThemeMode.dark:
        return l10n.dark;
      case ThemeMode.system:
        return l10n.system;
    }
  }

  Future<void> _pickLanguage(
    BuildContext context,
    WidgetRef ref,
    String current,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final choice = await showYouChoiceSheet<String>(
      context: context,
      title: l10n.language,
      selected: current,
      options: <({String value, String label})>[
        for (final code in LanguageProvider.supportedLanguages)
          (value: code, label: LanguageProvider.languageNames[code] ?? code),
      ],
    );

    if (choice != null && choice != current) {
      // The shipped call, unchanged: it persists to SharedPreferences and
      // moves the notifier.
      await ref.read(languageProviderInstance).changeLanguage(choice);
    }
  }

  Future<void> _pickTheme(
    BuildContext context,
    WidgetRef ref,
    ThemeMode current,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final choice = await showYouChoiceSheet<ThemeMode>(
      context: context,
      title: l10n.theme,
      selected: current,
      options: <({ThemeMode value, String label})>[
        (value: ThemeMode.system, label: l10n.system),
        (value: ThemeMode.light, label: l10n.light),
        (value: ThemeMode.dark, label: l10n.dark),
      ],
    );

    if (choice != null && choice != current) {
      await ref.read(themeProvider.notifier).setThemeMode(choice);
    }
  }

  /// Clears the stored preference and re-reads the platform locale — the
  /// shipped `resetToDeviceLanguage`, untouched. It reports, because a reset
  /// to the language already showing changes nothing visible and would
  /// otherwise look like a dead control.
  Future<void> _resetLanguage(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = AppLocalizations.of(context)!.settingsLanguageResetDone;

    await ref.read(languageProviderInstance).resetToDeviceLanguage();

    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r12),
        ),
      ),
    );
  }

  /// 2g's confirmation, with 2g's strings. Signing out is cheap to do and
  /// expensive to undo on a slow connection, so it asks — and the question
  /// says what survives, because the fear it answers is losing the cart.
  ///
  /// The sign-out path itself is the shipped one: `signOut()`, then
  /// `go('/SignInPage')`.
  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.youSignOutConfirmTitle),
        content: Text(l10n.youSignOutConfirmBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.signOut),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await ref.read(authProvider.notifier).signOut();
    if (context.mounted) context.go('/SignInPage');
  }
}

/// "Settings", and a way back out of a pushed route.
class _Masthead extends ConsumerWidget {
  final bool isDesktop;

  const _Masthead({required this.isDesktop});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final TextStyle titleStyle = isDesktop
        ? (AgoraTokens.isArabic(context)
            ? AgoraTokens.arabic(AgoraTokens.displayMobile30)
            : AgoraTokens.displayMobile30.copyWith(letterSpacing: -0.5))
        : ref.localizedStyle(AgoraTokens.displayMobile22);

    return Row(
      children: <Widget>[
        const _BackButton(),
        const SizedBox(width: AgoraTokens.s14),
        Expanded(
          child: Text(
            l10n.settings,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: titleStyle.copyWith(color: theme.colorScheme.onSurface),
          ),
        ),
      ],
    );
  }
}

/// 4f's back button, restated because 4f keeps it private.
///
/// Pops only when there is something beneath: this route is reachable by URL
/// on web, where popping would leave a blank history entry.
class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    // A back chevron carries reading direction, so it mirrors: the glyph
    // declares `matchTextDirection`, and `Icon` flips it in RTL itself.
    const icon = Icons.chevron_left_rounded;

    return Semantics(
      button: true,
      label: l10n.back,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
          borderRadius: BorderRadius.circular(AgoraTokens.r10),
          child: Container(
            width: AgoraTokens.iconButton34,
            height: AgoraTokens.iconButton34,
            // Redesign: a control on the paper page — `surface` fill and a
            // control edge (`outline`).
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AgoraTokens.r10),
              border: Border.all(
                color: theme.colorScheme.outline,
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            child: Icon(
              icon,
              size: AgoraTokens.icon19,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
