// DIRECTION CONTRACT — You, the fourth tab (spec 2g)
//
// THESIS: You absorbs the old Discover menu. The four things a shopper came
//   back for — favourites, orders, cart, chats — are tiles under their name
//   rather than rows behind a hamburger, and between them and the settings
//   list sits the one sentence that closes the product's loop: what your
//   reviews did to the board. The Business switch is the last row of settings,
//   not a tab, because it is a mode of one account rather than a place.
// OWN-WORLD: this is the account's page inside the app's chrome, so it is
//   theme-driven throughout — `colorScheme` roles, `hairlineOn(context)`,
//   `accentOn(context)`. The fixed navy and dark canvases belong to signage
//   (1a) and to onboarding (2i); nothing here is signage.
// HONESTY: every count comes from the provider that backs the page it opens
//   (see `you_data.dart`), and "not loaded yet" renders as no subtitle rather
//   than as a zero. The reviews callout drops its helpful clause instead of
//   claiming nought found them useful, and disappears entirely rather than
//   guess. The Business row exists only for an account that has a store. A
//   shopper with no store gets "Open a store" in its place: not a toggle, but
//   an action that asks first, says what stays, and runs onboarding's own store
//   setup (`confirmAndOpenStore` in `you_sections.dart`).
//
// This replaces `More`, which returned `DiscoverPage()` — correct when Ranked
// lived behind the old "More" tab, a duplicate of Ranked under the four-tab
// shell. `UserProfile` in `user_profile.dart` is deliberately left alone:
// `web_profile.dart` still uses it as a column of the desktop composition,
// which is screen 4-series work and has not been redesigned yet.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/Froms/sign_in_page.dart';
import '../../../Widgets/adaptive_appbar.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/media_url_resolver.dart';
import '../../../helpers/remote_image_decode.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/auth_user_state.dart';
import '../../../providers/language_provider.dart';
import '../../../providers/onboarding_providers.dart';
import '../../../providers/theme_provider.dart';
import 'web/account_desktop_page.dart';
import 'you_data.dart';
import 'you_sections.dart';
import '../../../providers/owner_mode_provider.dart';

/// Spec 2g: "Profile card pad 16 r18 · avatar 62 · Edit 7×11 r9".
const double _profileCardPad = AgoraTokens.s16;
const double _editChipPadVertical = 7;
const double _editChipPadHorizontal = 11;

/// Screen 2g — You.
///
/// Wire this to tab index 3 of `navigation_bar.dart`; it has a const
/// constructor so it can sit in that file's `static const List<Widget>`.
/// [YouPage] as a pushed route, with a way back out.
///
/// `/Account` exists because a store owner's account destination now opens
/// their storefront (see `owner_storefront_page.dart`), and everything on this
/// page — orders, favourites, cart, reviews, chats, settings, sign out — had to
/// stay one tap away. But this page is built to BE a tab: it carries no app bar
/// and no back affordance, because a tab needs neither. Pushed bare it was a
/// dead end on web, where there is no back gesture — the same fault the
/// favourites, settings and edit-profile screens were given back buttons for.
///
/// So the route gets this wrapper rather than the page itself changing: the tab
/// keeps its own composition, and only the pushed copy wears a bar.
class AccountRoutePage extends ConsumerWidget {
  const AccountRoutePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AdaptiveAppBar(
        centerTitle: false,
        automaticallyImplyLeading: true,
        title: Text(ref.l((l) => l.ownerAccount)),
      ),
      body: const YouPage(),
    );
  }
}

class YouPage extends ConsumerWidget {
  const YouPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboarding = ref.watch(onboardingStateProvider);

    switch (onboarding) {
      case AppOnboardingStep.notAuthenticated:
        // Not a redirect: You is a tab, and bouncing the whole shell to a
        // route because one tab needs an account would take the other three
        // with it.
        return const SignInPage(redirectAfterSignIn: false);

      case AppOnboardingStep.loading:
      case AppOnboardingStep.needsRoleSelection:
      case AppOnboardingStep.needsCustomerProfileSetup:
      case AppOnboardingStep.needsStoreProfileSetup:
        // The router's redirect owns all three "needs" states; this is the
        // frame or two before it lands.
        return const _YouPending();

      case AppOnboardingStep.error:
        return _YouMessage(
          title: ref.l((l) => l.youLoadFailedTitle),
          body: ref.l((l) => l.youLoadFailedBody),
          actionLabel: ref.l((l) => l.retry),
          onAction: () {
            final user = ref.read(supabaseUserStreamProvider).value;
            if (user != null) {
              ref.invalidate(authUserProfileProvider(user.id));
            }
            ref.invalidate(authUserStateProvider);
          },
        );

      case AppOnboardingStep.completedStoreOwner:
      case AppOnboardingStep.completedCustomer:
        // Above the web breakpoint the account becomes screen 4f's shell — a
        // rail with Orders open beside it (`web/account_desktop_page.dart`).
        // Constraints, not MediaQuery: this page is also a tab inside the web
        // shell, and the width it is given is what decides.
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= AgoraTokens.webBreakpoint) {
              return const AccountDesktopPage();
            }
            return _YouBody(
              isStoreOwner: onboarding == AppOnboardingStep.completedStoreOwner,
            );
          },
        );
    }
  }
}

class _YouBody extends ConsumerWidget {
  final bool isStoreOwner;

  const _YouBody({required this.isStoreOwner});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        bottom: false,
        child: Center(
          // The frame the spec was drawn at. `SizedBox` still honours the
          // incoming constraints, so this is min(424, viewport) — a clamp on
          // desktop, a no-op on a 320 phone.
          child: SizedBox(
            width: AgoraTokens.mobileFrame.width,
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(appUserStreamProvider);
                ref.invalidate(appStoreStreamProvider);
                ref.invalidate(youReviewImpactProvider);
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsetsDirectional.fromSTEB(
                  AgoraTokens.mobilePageInset,
                  AgoraTokens.s10,
                  AgoraTokens.mobilePageInset,
                  AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
                ),
                children: <Widget>[
                  const _YouHeader(),
                  const SizedBox(height: AgoraTokens.s16),
                  _YouProfileCard(isStoreOwner: isStoreOwner),
                  const SizedBox(height: AgoraTokens.s14),
                  const YouTileGrid(),
                  const YouReviewsCallout(),
                  const SizedBox(height: AgoraTokens.s18),
                  _YouSettings(isStoreOwner: isStoreOwner),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "You", and the way to the settings this screen does not surface inline.
///
/// One glyph, not two. The notifications bell the old profile carried is not
/// part of screen 2g and `/NotificationsPage` is still routable; the gear is
/// here because without it `/Settings` — and the "reset language to device"
/// control that only lives there — would be reachable by URL alone.
class _YouHeader extends ConsumerWidget {
  const _YouHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            l10n.navYou,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.displayMobile22)
                .copyWith(color: theme.colorScheme.onSurface),
          ),
        ),
        const SizedBox(width: AgoraTokens.s10),
        Semantics(
          button: true,
          label: l10n.settings,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => context.push('/Settings'),
              borderRadius: BorderRadius.circular(AgoraTokens.r10),
              child: Container(
                width: AgoraTokens.iconButton34,
                height: AgoraTokens.iconButton34,
                // Redesign: a control on the paper page — a white (`surface`)
                // fill and a control edge (`outline`, 3:1), not a ghost rule.
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AgoraTokens.r10),
                  border: Border.all(
                    color: theme.colorScheme.outline,
                    width: AgoraTokens.hairlineWidth,
                  ),
                ),
                child: Icon(
                  Icons.tune_rounded,
                  size: AgoraTokens.icon19,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Who you are, from the `users` row — and nothing else.
///
/// Email and phone are dropped when the column is empty rather than filled
/// with "Not provided", which the old profile printed into a pill as though it
/// were a value. Both are rendered LTR whatever the locale: an address and a
/// number are Latin strings, and mirroring them corrupts them.
class _YouProfileCard extends ConsumerWidget {
  /// An owner's card carries "Edit store" and "Edit personal details" under
  /// the identity; a shopper's keeps the single Edit chip beside it.
  final bool isStoreOwner;

  const _YouProfileCard({required this.isStoreOwner});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final userDoc = ref.watch(appUserStreamProvider).valueOrNull;
    // `DocumentSnapshot.data()` casts its payload unconditionally, so it is
    // only safe to call once `exists` says there is one.
    final data = userDoc != null && userDoc.exists
        ? userDoc.data()
        : const <String, dynamic>{};

    final name = ((data['name'] ?? data['userName']) as String? ?? '').trim();
    final email = (data['email'] as String? ?? '').trim();
    final phone = (data['phone'] as String? ?? '').trim();
    final photoUrl = resolveMediaUrl(
      (data['photo_url'] ?? data['photoUrl']) as String? ?? '',
      bucketCandidates: profileImageBuckets,
    );

    // A row with no name is not anonymous, it is incomplete — and the Edit
    // chip beside it is the fix. Saying so beats printing "User".
    final headline = name.isNotEmpty
        ? name
        : (email.isNotEmpty ? email : l10n.youAddYourName);

    final secondaries = <String>[
      if (name.isNotEmpty && email.isNotEmpty) email,
      if (phone.isNotEmpty) phone,
    ];

    final Widget identityRow = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        _YouAvatar(photoUrl: photoUrl, name: name),
        const SizedBox(width: AgoraTokens.s14),
        // Expanded against the fixed-width siblings: the identity absorbs
        // every width from 320 up, so the row cannot overflow.
        Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  headline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.title17)
                      .copyWith(color: theme.colorScheme.onSurface),
                ),
                for (final line in secondaries) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    line,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.start,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref.localizedStyle(AgoraTokens.body125).copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ],
            ),
          ),
        if (!isStoreOwner) ...<Widget>[
          const SizedBox(width: AgoraTokens.s10),
          _EditChip(
            // A shopper's card shows the person, so Edit edits the person.
            label: l10n.youEditAction,
            onTap: () => context.push('/EditProfilePage'),
          ),
        ],
      ],
    );

    // Redesign: a flat card — `surface` (white on paper) with a 1px
    // `outlineVariant` border, no shadow.
    final decoration = BoxDecoration(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AgoraTokens.r18),
      border: Border.all(
        color: theme.colorScheme.outlineVariant,
        width: AgoraTokens.hairlineWidth,
      ),
    );

    if (!isStoreOwner) {
      return Container(
        padding: const EdgeInsets.all(_profileCardPad),
        decoration: decoration,
        child: identityRow,
      );
    }

    // An owner has two things to edit, the storefront and the person, and
    // each chip names which (CTO decision, 2026-09-15). They sit under the
    // identity in a Wrap rather than beside it: two labelled chips beside a
    // 62 avatar do not fit at 320 (card content 252), and the Wrap moves the
    // second chip to its own line instead of overflowing.
    return Container(
      padding: const EdgeInsets.all(_profileCardPad),
      decoration: decoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          identityRow,
          const SizedBox(height: AgoraTokens.s14),
          Wrap(
            spacing: AgoraTokens.s10,
            runSpacing: AgoraTokens.s10,
            children: <Widget>[
              _EditChip(
                label: l10n.youEditStoreAction,
                onTap: () => context.push('/EditStoreProfilePage'),
              ),
              _EditChip(
                label: l10n.youEditPersonalAction,
                onTap: () => context.push('/EditProfilePage'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 62px, circular, and a monogram when there is no photograph — the same
/// choice screen 2b makes for a store with no logo. A generic person glyph
/// says "we have nothing"; an initial says "this is you".
class _YouAvatar extends StatelessWidget {
  final String photoUrl;
  final String name;

  const _YouAvatar({required this.photoUrl, required this.name});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initial = name.isEmpty ? '' : name.characters.first.toUpperCase();

    Widget fallback() => Container(
          width: AgoraTokens.avatar62,
          height: AgoraTokens.avatar62,
          alignment: Alignment.center,
          // The prototype's avatar: a `surface-2` disc.
          color: theme.colorScheme.surfaceContainer,
          child: initial.isEmpty
              ? Icon(
                  Icons.person_outline_rounded,
                  size: AgoraTokens.icon24,
                  color: theme.colorScheme.onSurfaceVariant,
                )
              : Text(
                  initial,
                  style: AgoraTokens.title22
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
        );

    return ClipOval(
      child: SizedBox(
        width: AgoraTokens.avatar62,
        height: AgoraTokens.avatar62,
        child: photoUrl.isEmpty
            ? fallback()
            : CachedNetworkImage(
                imageUrl: photoUrl,
                width: AgoraTokens.avatar62,
                height: AgoraTokens.avatar62,
                fit: BoxFit.cover,
                // Decoded at the avatar. See `remote_image_decode.dart`.
                memCacheWidth: coverDecodeWidth(
                  context,
                  AgoraTokens.avatar62,
                  AgoraTokens.avatar62,
                ),
                imageRenderMethodForWeb: remoteImageWebRender,
                placeholder: (_, __) => fallback(),
                errorWidget: (_, __, ___) => fallback(),
              ),
      ),
    );
  }
}

/// "Edit" — 7×11 padding, r9, an outline rather than a fill.
///
/// It is the card's secondary action, not the page's primary one; a filled
/// accent chip here would outrank the four tiles below it.
class _EditChip extends ConsumerWidget {
  final String label;
  final VoidCallback onTap;

  const _EditChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Redesign: the prototype's `.ac-chip` — a `primary` outline and label,
    // `primary-tint` under the press, never a fill.
    final primary = Theme.of(context).colorScheme.primary;

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r9),
          highlightColor: Theme.of(context).colorScheme.primaryContainer,
          child: ExcludeSemantics(
            child: Container(
              padding: const EdgeInsets.symmetric(
                vertical: _editChipPadVertical,
                horizontal: _editChipPadHorizontal,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AgoraTokens.r9),
                border: Border.all(
                  color: primary,
                  width: AgoraTokens.hairlineWidth,
                ),
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.label12)
                    .copyWith(color: primary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Language, Theme, and — for an account that has a store — the Business
/// switch, with sign out as the last thing on the page.
class _YouSettings extends ConsumerWidget {
  final bool isStoreOwner;

  const _YouSettings({required this.isStoreOwner});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final languageCode = ref.watch(currentLanguageProvider);
    final themeMode = ref.watch(themeProvider);
    final canOpenStore = ref.watch(youCanOpenStoreProvider);

    return Column(
      children: <Widget>[
        const YouSettingsRule(),
        YouSettingsRow(
          icon: Icons.translate_rounded,
          label: l10n.language,
          // Endonyms — "English", "العربية" — so each option is legible to the
          // person who would choose it, whichever language is active.
          value: LanguageProvider.languageNames[languageCode] ?? languageCode,
          onTap: () => _pickLanguage(context, ref, languageCode),
        ),
        const YouSettingsRule(),
        YouSettingsRow(
          icon: Icons.contrast_rounded,
          label: l10n.theme,
          value: _themeLabel(l10n, themeMode),
          onTap: () => _pickTheme(context, ref, themeMode),
        ),
        const YouSettingsRule(),
        if (isStoreOwner) ...<Widget>[
          const _BusinessRow(),
          const YouSettingsRule(),
        ] else if (canOpenStore) ...<Widget>[
          // The Business row's place, for a completed shopper with no store.
          // Once setup has been started and left, the same row resumes it.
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

  /// Signing out is cheap to do and expensive to undo on a slow connection, so
  /// it asks — and the question says what survives, because the fear it
  /// answers is losing the cart.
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

/// The Business switch — the last row of settings, per the spec, rather than a
/// tab of its own.
///
/// It carries the store's own name once that row arrives, and the label alone
/// until then, so the row does not reflow under the finger. Only an account
/// whose onboarding reached `completedStoreOwner` ever sees it, and that state
/// already guarantees the store profile exists.
class _BusinessRow extends ConsumerWidget {
  const _BusinessRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storeDoc = ref.watch(appStoreStreamProvider).valueOrNull;
    final storeName = storeDoc != null && storeDoc.exists
        ? (storeDoc.data()['business_name'] as String? ?? '')
        : '';

    return YouSettingsRow(
      icon: Icons.storefront_outlined,
      label: ref.l((l) => l.youSwitchToBusiness),
      value: storeName.trim().isEmpty ? null : storeName.trim(),
      onTap: () {
        // MyAgora redesign: owners switch into "My business" (the shells'
        // owner nav: Page · What you offer · Orders · Posts & chat · Insights).
        ProviderScope.containerOf(context, listen: false)
            .read(ownerModeProvider.notifier)
            .state = true;
        context.go('/?tab=you');
      },
    );
  }
}

/// The tab's shape while onboarding is still resolving. Same surface as the
/// page it becomes, so the transition is not a flash of a different screen.
class _YouPending extends StatelessWidget {
  const _YouPending();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: const Center(
        child: SizedBox(
          width: AgoraTokens.icon24,
          height: AgoraTokens.icon24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

class _YouMessage extends ConsumerWidget {
  final String title;
  final String body;
  final String actionLabel;
  final VoidCallback onAction;

  const _YouMessage({
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AgoraTokens.s22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.error_outline_rounded,
                size: AgoraTokens.icon24,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: AgoraTokens.s18),
              Text(
                title,
                textAlign: TextAlign.center,
                style: ref
                    .localizedStyle(AgoraTokens.title17)
                    .copyWith(color: theme.colorScheme.onSurface),
              ),
              const SizedBox(height: AgoraTokens.s10),
              Text(
                body,
                textAlign: TextAlign.center,
                style: ref
                    .localizedStyle(AgoraTokens.body135)
                    .copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: AgoraTokens.s18),
              SizedBox(
                height: AgoraTokens.primaryButtonMin,
                child: ElevatedButton(
                  onPressed: onAction,
                  // The state's one primary action: filled plum.
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AgoraTokens.r14),
                    ),
                  ),
                  child: Text(
                    actionLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref.localizedStyle(AgoraTokens.title15),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
