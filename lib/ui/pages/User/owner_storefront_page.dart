// DIRECTION CONTRACT — the account destination for a store owner.
//
// THESIS: The user's decision, in their words: "I want the storefront to be
//   the main profile for business owners", and, asked to be precise, "the
//   account tab — owners land on their storefront". So the fourth tab of the
//   mobile shell and the trailing control of the web shell — the one that
//   already says *Business* for an owner — open screen 2b/4b for the owner's
//   own store instead of screen 2g/4f. Nothing else moves: the app still opens
//   on Ranked, and a shopper's account destination is untouched.
// NOBODY LOSES ANYTHING: the other half of the instruction was "I don't want
//   the users to feel lost or overwhelmed". An owner who lands on a public
//   page with no way back to orders, favourites, cart, chats, settings or sign
//   out is worse off than before this change. So the storefront is preceded by
//   an owner's header that is always on screen — never scrolled away — and it
//   carries the three things the old destination held and this one does not:
//   the business dashboard, editing the store, and **Account**, which opens
//   the very page this destination used to be, with every tile on it intact.
//   One tap, from a control that is always visible. That is the whole design.
// HONESTY: the header names the store from `business_name` and shows nothing
//   when that is blank, rather than inventing "My store". An owner whose store
//   row has not arrived, or fails to arrive, is not left on a blank storefront
//   — they get the account page they had before, which still carries the
//   Business row. A spinner is only ever shown with a way out beside it.
// WHICH STORE: `dashboardStoreProvider`, not `resolvedProfileStoreProvider`.
//   The latter prefers `cacheState.randomString` — the id of the last store
//   the reader *looked at* — so an owner who browsed a rival and then opened
//   this tab would be shown the rival's shop as their own. The resolved store
//   is handed to `ProfileView` explicitly, and threaded on into the posts
//   provider, so every half of the page is the same store.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Models/store.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/auth_provider.dart' show appStoreStreamProvider;
import '../../../providers/onboarding_providers.dart';
import '../../store/components/dashboard_data.dart' show dashboardStoreProvider;
import '../StoerViews/profile_view.dart';
import 'you_page.dart';

/// The account destination, for both shells.
///
/// Const, because both shells hold their pages in a `static const List<Widget>`
/// and build them once.
class OwnerStorefrontPage extends ConsumerWidget {
  const OwnerStorefrontPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboarding = ref.watch(onboardingStateProvider);

    // Everyone who is not a signed-in owner gets exactly what they got before:
    // [YouPage] owns sign-in, the three "needs" states, the load failure and
    // both completed-account compositions (2g below the breakpoint, 4f above).
    // None of that is re-implemented here, so none of it can drift.
    if (onboarding != AppOnboardingStep.completedStoreOwner) {
      return const YouPage();
    }

    final storeAsync = ref.watch(dashboardStoreProvider);
    final store = storeAsync.valueOrNull;

    if (store != null) {
      return _OwnerStorefront(store: store);
    }

    // Still waiting on the first row of the owner's store stream. Brief in
    // practice; a spinner with no exit would not be, so the exit is drawn.
    if (storeAsync.isLoading) {
      return const _OwnerStorefrontPending();
    }

    // No store row, or the stream failed. `onboardingStateProvider` said this
    // account has a store profile, so this is a race or an outage rather than
    // a shopper — either way the account page is the useful place to be, and
    // its Business row still reaches the dashboard.
    return const YouPage();
  }
}

/// The header, then the storefront.
///
/// A `Column` rather than a sliver inside 2b: the two compositions underneath
/// (2b's single scrollable, 4b's two sibling columns) would each need their
/// own copy of the header, and the header has to stay on screen in both. This
/// way there is one of it, it never scrolls away, and the storefront files are
/// left to render the storefront.
class _OwnerStorefront extends ConsumerWidget {
  final StoreModel store;

  const _OwnerStorefront({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Column(
        children: <Widget>[
          // The header clears the status bar, because the cover no longer can.
          SafeArea(bottom: false, child: _OwnerHeader(store: store)),
          Expanded(
            // The status bar is this header's to clear, not the cover's. The
            // header above has already cleared it, so the subtree below must
            // not count it a second time: 2b's cover positions anything it
            // overlays at `MediaQuery.paddingOf(context).top + 10`, which
            // under this header would leave a notch-sized gap.
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              // No back affordance here. This storefront is the owner's
              // Business TAB, not a pushed page: `canPop()` is false, so the
              // button's fallback would navigate to the location already
              // showing — a prominent control that does nothing. The way back
              // out of a tab is the tab bar.
              // Pull-to-refresh has to re-read the row this page was built
              // from, and the profile's own resolver is not where it came
              // from. Nor is `dashboardStoreProvider` the thing to invalidate:
              // it is a plain `Provider` over `appStoreStreamProvider`, so
              // rebuilding it just re-reads the stream's cached last value.
              // Invalidating the stream is what resubscribes and re-fetches.
              child: ProfileView(
                store: store,
                showBackButton: false,
                onRefreshStore: () => ref.invalidate(appStoreStreamProvider),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Your store" · the store's name · Insights · Edit store · Account.
///
/// WHY IT CANNOT OVERFLOW. Three nested [Wrap]s and no fixed-width anything.
/// The outer one holds two blocks — identity and actions — with
/// `spaceBetween`, so they sit at the two ends of one line while both fit and
/// fall onto separate lines when they do not. The identity block is itself a
/// Wrap, so the badge and the name separate before either is squeezed, and the
/// name ellipsises at the line width. The actions block is a Wrap, so three
/// buttons become two lines and then three. Every label is `maxLines: 1` with
/// an ellipsis inside a bounded box. Raised text scale and Arabic therefore
/// make this header taller, never wider — and taller is absorbed by the
/// `Expanded` beneath it.
class _OwnerHeader extends ConsumerWidget {
  final StoreModel store;

  const _OwnerHeader({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final bool web = width >= AgoraTokens.webBreakpoint;

        // The header is aligned to the composition it sits above, or it reads
        // as a different page. 4b centres a spine of at most 1376 inside 32
        // insets; 2b centres the 424 mobile frame and insets 18 within it.
        //   1440 → 1376 · 1272 → 1208 · 1024 → 960 · 900 → 836
        //    899 → 388 (424 − 36) · 424 → 388 · 390 → 354 · 320 → 284
        final double spine = width - AgoraTokens.webContentInset * 2;
        final double contentWidth = web
            ? (spine > AgoraTokens.webSpineMax ? AgoraTokens.webSpineMax : spine)
            : (width > AgoraTokens.mobileFrame.width
                    ? AgoraTokens.mobileFrame.width
                    : width) -
                AgoraTokens.mobilePageInset * 2;

        return Container(
          width: double.infinity,
          decoration: BoxDecoration(
            // Redesign top bar: white (surfaceContainerLow) over the paper
            // page, a 1px line under it.
            color: theme.colorScheme.surfaceContainerLow,
            border: Border(
              bottom: BorderSide(
                color: theme.colorScheme.outlineVariant,
                width: AgoraTokens.hairlineWidth,
              ),
            ),
          ),
          padding: const EdgeInsets.symmetric(vertical: AgoraTokens.s10),
          child: Center(
            child: SizedBox(
              width: contentWidth > 0 ? contentWidth : 0,
              child: Wrap(
                spacing: AgoraTokens.s14,
                runSpacing: AgoraTokens.s10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  _OwnerIdentity(store: store),
                  _OwnerActions(l10n: l10n),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The badge and the store's name.
class _OwnerIdentity extends ConsumerWidget {
  final StoreModel store;

  const _OwnerIdentity({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final name = store.businessName.trim();

    return Wrap(
      spacing: AgoraTokens.s10,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Container(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AgoraTokens.statusPillPadH,
            vertical: AgoraTokens.statusPillPadV,
          ),
          decoration: BoxDecoration(
            // Redesign: a status word is a tint pill (`.ma-pill`), here the
            // mint tint with ink on it, never a filled colour.
            color: theme.colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(AgoraTokens.pill),
          ),
          child: Text(
            ref.l((l) => l.ownerStorefrontBadge),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.label115)
                .copyWith(color: theme.colorScheme.onSecondaryContainer),
          ),
        ),
        // No name, no line. `business_name` is the store's own word for
        // itself; there is nothing true to print in its place.
        if (name.isNotEmpty)
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.title135)
                .copyWith(color: theme.colorScheme.onSurface),
          ),
      ],
    );
  }
}

/// The owner's tools: the dashboard, the store's own form, and the account.
///
/// Account is deliberately the last and plainest of the three, and it is the
/// one that must exist: it opens `/Account`, which is screen 2g/4f — orders,
/// favourites, cart, reviews, chats, settings, edit profile, sign out and the
/// Business row, all still one tap from wherever an owner now lands.
class _OwnerActions extends StatelessWidget {
  final AppLocalizations l10n;

  const _OwnerActions({required this.l10n});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AgoraTokens.s10,
      runSpacing: AgoraTokens.s10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        // "Insights", the owner nav's name for `/Dashboard` (audit C1: one
        // name per destination; it said "Dashboard").
        _OwnerAction(
          icon: Icons.insights_outlined,
          label: l10n.ownerNavInsights,
          filled: true,
          onTap: () => context.push('/Dashboard'),
        ),
        _OwnerAction(
          icon: Icons.edit_rounded,
          label: l10n.ownerEditStore,
          filled: false,
          onTap: () => context.push('/EditStoreProfilePage'),
        ),
        _OwnerAction(
          icon: Icons.person_rounded,
          label: l10n.ownerAccount,
          filled: false,
          onTap: () => context.push('/Account'),
        ),
      ],
    );
  }
}

/// One control: a 17 glyph, a 12.5/600 label, [AgoraTokens.minTarget] tall at
/// 1× and taller with the reader's text scale rather than clipped.
class _OwnerAction extends ConsumerWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback onTap;

  const _OwnerAction({
    required this.icon,
    required this.label,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    // Filled: the page's one plum button (redesign `.ma-btn--primary`).
    // Outlined: the secondary — white card, `outline` edge, plum label.
    final Color foreground =
        filled ? theme.colorScheme.onPrimary : theme.colorScheme.primary;

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: filled
            ? theme.colorScheme.primary
            : theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: AgoraTokens.minTarget,
            ),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s14,
              vertical: 8,
            ),
            decoration: filled
                ? null
                : BoxDecoration(
                    borderRadius: BorderRadius.circular(AgoraTokens.r11),
                    border: Border.all(
                      color: theme.colorScheme.outline,
                      width: AgoraTokens.hairlineWidth,
                    ),
                  ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: AgoraTokens.icon17, color: foreground),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.label125)
                        .copyWith(color: foreground),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Waiting on the owner's store row.
///
/// The spinner is not alone. This destination has no back affordance — it is a
/// tab — so a stream that never yields would otherwise be a dead end, and the
/// one rule this whole change answers to is that an owner is never stranded.
class _OwnerStorefrontPending extends ConsumerWidget {
  const _OwnerStorefrontPending();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const CircularProgressIndicator(),
              const SizedBox(height: AgoraTokens.s18),
              TextButton(
                onPressed: () => context.push('/Account'),
                child: Text(
                  ref.l((l) => l.ownerAccount),
                  textAlign: TextAlign.center,
                  style: ref.localizedStyle(AgoraTokens.label13).copyWith(
                        color: theme.colorScheme.onSurface,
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
