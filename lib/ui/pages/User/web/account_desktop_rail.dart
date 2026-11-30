// The account rail — spec 4f, "Account rail 256 w · rows pad 10/11 r10 ·
// Profile card pad 16 r18 · avatar 48".
//
// OWN-WORLD: themed, not navy. 3c's rail is navy because the business side is
//   signage; 2g's contract says the shopper's account is the account's page
//   inside the app's chrome, so every colour here is a `colorScheme` role
//   (plum `primary` for the edit glyph and the selected row's ink, 2026-11-30;
//   the old `accentOn(context)` helper is gone from this file).
// HONESTY: every row opens a page that exists today, and every number is the
//   provider 2g already counts with — or no number:
//   · Orders — every order on the account (the spec's 11 = 2 active + 9
//     completed), from the same `getUserOrders` stream the list reads.
//   · Favourites, Cart — 2g's `youSavedCountProvider` and
//     `youCartItemCountProvider`, the figures its tiles print.
//   · Chats — reachable from 2g today (its fourth tile opens `/ChatList`), so
//     it stays. The spec draws it with no count; the count shown here is 2g's
//     *unread messages* figure, only when above zero, and its semantics label
//     says "unread" so a bare "3" is not heard as "three conversations".
//   · "Your reviews 6" is not a row. No route lists an account's own reviews —
//     `/ReviewPage` falls back to a profile view — so a row labelled "Your
//     reviews" would be a door onto someone else's page. The real count, and
//     what those reviews did to the board, is 2g's reviews callout, placed
//     here instead.
//   · Switch to Business is 2g's row: only for an account that has a store,
//     opening `/Dashboard`; the caption under it says what is on the other
//     side. A completed shopper with no store gets "Open a store" in the same
//     place instead (`_OpenStoreSwitch`), which is where the spec's "Run a
//     store?" pitch is finally true of the reader. It asks first and runs
//     onboarding's store setup (`confirmAndOpenStore`).
//   · The profile card edits the person for a shopper. An owner's card carries
//     two named links instead, "Edit store" and "Edit personal details"
//     (CTO decision, 2026-09-15), so it is not itself a tap target.
//   Sign out, language and theme live behind Settings (`/Settings` carries all
//   three), which is where the spec puts them.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/media_url_resolver.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/auth_provider.dart';
import '../../../../providers/onboarding_providers.dart';
import '../you_data.dart';
import '../you_sections.dart' show YouReviewsCallout, confirmAndOpenStore;
import 'account_desktop_data.dart';
import '../../../../providers/owner_mode_provider.dart';

/// Spec 4f: "rows pad 10/11" — 10 vertical, 11 horizontal, the reading 3c's
/// side nav gives the same figure.
const double _rowPadVertical = AgoraTokens.s10;
const double _rowPadHorizontal = 11;

/// Gap between a row's glyph and its label, as on 3c's rail.
const double _rowGlyphGap = 11;

/// Spec 4f: "Profile card pad 16 r18 · avatar 48".
const double _profilePad = AgoraTokens.s16;
const double _avatar = AgoraTokens.avatar48;

/// The rail's own inset. At 16 the column inside is 224 — the profile card's
/// text gets 224 − 32 pad − 48 avatar − 12 gap − 21 edit glyph = 111, which
/// holds a first name and ellipsises an email, and the reviews callout's
/// sentence wraps at 190 rather than one word to a line.
const double _railPad = AgoraTokens.s16;

class AccountDesktopRail extends ConsumerWidget {
  final bool isStoreOwner;

  const AccountDesktopRail({super.key, required this.isStoreOwner});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    final orders = ref.watch(accountOrderTotalProvider);
    final saved = ref.watch(youSavedCountProvider);
    final cart = ref.watch(youCartItemCountProvider);
    final unread = ref.watch(youUnreadChatCountProvider);
    final canOpenStore = ref.watch(youCanOpenStoreProvider);
    final language = ref.currentLanguage;

    // Zero and "not loaded" both render as no number: a row is a door, and a
    // "0" beside it is noise rather than information.
    int? shown(int? count) => (count ?? 0) > 0 ? count : null;

    final rows = <Widget>[
      _RailRow(
        icon: Icons.receipt_long_outlined,
        label: l10n.orders,
        count: shown(orders),
        selected: true,
      ),
      _RailRow(
        icon: Icons.favorite_outline_rounded,
        label: l10n.youFavouritesLabel,
        count: shown(saved),
        countSemantics: saved == null
            ? null
            : l10n.youSavedCount(saved, youLocaleInt(language, saved)),
        onTap: () => context.push('/FavoritePage'),
      ),
      _RailRow(
        icon: Icons.shopping_bag_outlined,
        label: l10n.cart,
        count: shown(cart),
        countSemantics: cart == null
            ? null
            : l10n.youCartCount(cart, youLocaleInt(language, cart)),
        onTap: () => context.push('/CartPage'),
      ),
      _RailRow(
        icon: Icons.chat_bubble_outline_rounded,
        label: l10n.chats,
        count: shown(unread),
        countSemantics: unread == null
            ? null
            : l10n.youChatsCount(unread, youLocaleInt(language, unread)),
        onTap: () => context.push('/ChatList'),
      ),
      _RailRow(
        icon: Icons.tune_rounded,
        label: l10n.settings,
        onTap: () => context.push('/Settings'),
      ),
    ];

    return SizedBox(
      width: AgoraTokens.webAccountRailWidth,
      // A column that holds the Business row at the foot of the viewport, and
      // scrolls instead of overflowing when a raised text scale or a short
      // window makes the rail taller than the screen — 3c's arrangement.
      child: CustomScrollView(
        slivers: <Widget>[
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsetsDirectional.all(_railPad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _ProfileCard(isStoreOwner: isStoreOwner),
                  const SizedBox(height: AgoraTokens.s16),
                  for (final row in rows) ...<Widget>[
                    row,
                    const SizedBox(height: 4),
                  ],
                  // Carries its own 14 top margin, and is zero height until
                  // the figures land — 2g's own rule.
                  const YouReviewsCallout(),
                  const Spacer(),
                  if (isStoreOwner) ...<Widget>[
                    const SizedBox(height: AgoraTokens.s18),
                    const _BusinessSwitch(),
                  ] else if (canOpenStore) ...<Widget>[
                    const SizedBox(height: AgoraTokens.s18),
                    const _OpenStoreSwitch(),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Avatar · name · email, from the `users` row — the fields 2g's profile card
/// reads, with 2g's fallbacks. The whole card edits the person, as 2g's Edit
/// chip does; the pencil says so without spending 60px on a chip.
class _ProfileCard extends ConsumerWidget {
  /// An owner's card carries "Edit store" and "Edit personal details"; a
  /// shopper's whole card opens the person, as before.
  final bool isStoreOwner;

  const _ProfileCard({required this.isStoreOwner});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final userDoc = ref.watch(appUserStreamProvider).valueOrNull;
    // `DocumentSnapshot.data()` casts unconditionally; only call it once
    // `exists` says there is a payload.
    final data = userDoc != null && userDoc.exists
        ? userDoc.data()
        : const <String, dynamic>{};

    final name = ((data['name'] ?? data['userName']) as String? ?? '').trim();
    final email = (data['email'] as String? ?? '').trim();
    final photoUrl = resolveMediaUrl(
      (data['photo_url'] ?? data['photoUrl']) as String? ?? '',
      bucketCandidates: profileImageBuckets,
    );

    final headline = name.isNotEmpty
        ? name
        : (email.isNotEmpty ? email : l10n.youAddYourName);
    final secondary = name.isNotEmpty && email.isNotEmpty ? email : null;

    final Widget identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          headline,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref
              .localizedStyle(AgoraTokens.title14)
              .copyWith(color: theme.colorScheme.onSurface),
        ),
        if (secondary != null) ...<Widget>[
          const SizedBox(height: 2),
          // An address is a Latin string; mirroring it corrupts it. 2g
          // renders it LTR for the same reason.
          Text(
            secondary,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.start,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref.localizedStyle(AgoraTokens.label115).copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ],
    );

    // Redesign: a flat `surface` card with a 1px `outlineVariant` border.
    final decoration = BoxDecoration(
      color: theme.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(AgoraTokens.r18),
      border: Border.all(
        color: theme.colorScheme.outlineVariant,
        width: AgoraTokens.hairlineWidth,
      ),
    );

    if (isStoreOwner) {
      // Two named edits, so the card itself is not a tap target: one door
      // over the whole card could only lead to one of them. The card column
      // is 224 − 32 = 192, which holds "Edit personal details" on one line
      // and wraps it to two in Arabic at a raised scale.
      return Container(
        padding: const EdgeInsetsDirectional.all(_profilePad),
        decoration: decoration,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                _Avatar(photoUrl: photoUrl, name: name),
                const SizedBox(width: 12),
                Expanded(child: identity),
              ],
            ),
            const SizedBox(height: AgoraTokens.s10),
            _ProfileEditLink(
              icon: Icons.storefront_outlined,
              label: l10n.youEditStoreAction,
              onTap: () => context.push('/EditStoreProfilePage'),
            ),
            _ProfileEditLink(
              icon: Icons.person_outline_rounded,
              label: l10n.youEditPersonalAction,
              onTap: () => context.push('/EditProfilePage'),
            ),
          ],
        ),
      );
    }

    return Semantics(
      button: true,
      label: '$headline, ${l10n.youEditAction}',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push('/EditProfilePage'),
          // `Ink`, not `Container`: the card now has a fill, and `Ink` paints
          // it on the Material so the press splash still shows above it.
          child: Ink(
            padding: const EdgeInsetsDirectional.all(_profilePad),
            decoration: decoration,
            child: Row(
              children: <Widget>[
                _Avatar(photoUrl: photoUrl, name: name),
                const SizedBox(width: 12),
                // The only flexible child, against 48 + 12 + 21 fixed: it
                // absorbs whatever the rail leaves and ellipsises.
                Expanded(child: identity),
                const SizedBox(width: 6),
                Icon(
                  Icons.edit_outlined,
                  size: AgoraTokens.icon15,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 48px, circular, and a monogram when there is no photograph — 2g's choice.
class _Avatar extends StatelessWidget {
  final String photoUrl;
  final String name;

  const _Avatar({required this.photoUrl, required this.name});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initial = name.isEmpty ? '' : name.characters.first.toUpperCase();

    final Widget fallback = Container(
      alignment: Alignment.center,
      // The prototype's avatar: a `surface-2` disc.
      color: theme.colorScheme.surfaceContainer,
      child: initial.isEmpty
          ? Icon(
              Icons.person_outline_rounded,
              size: AgoraTokens.icon20,
              color: theme.colorScheme.onSurfaceVariant,
            )
          : Text(
              initial,
              // A mark, not prose: it cannot burst a 48px circle at any scale.
              textScaler: TextScaler.noScaling,
              style: AgoraTokens.title17
                  .copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
    );

    return ClipOval(
      child: SizedBox.square(
        dimension: _avatar,
        child: photoUrl.isEmpty
            ? fallback
            : CachedNetworkImage(
                imageUrl: photoUrl,
                fit: BoxFit.cover,
                placeholder: (_, __) => fallback,
                errorWidget: (_, __, ___) => fallback,
              ),
      ),
    );
  }
}

/// One rail row: a 19px glyph, the label, and an optional count.
///
/// The selected row is a plum wash with the theme's `primary` on top — the
/// same treatment 3c's rail uses, here on the themed surface.
class _RailRow extends ConsumerWidget {
  final IconData icon;
  final String label;
  final int? count;

  /// What the count means, in words, for a screen reader — "3 unread" rather
  /// than a bare "3". Falls back to the number.
  final String? countSemantics;
  final bool selected;
  final VoidCallback? onTap;

  const _RailRow({
    required this.icon,
    required this.label,
    this.count,
    this.countSemantics,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    // Redesign: the selected row is the prototype's `aria-current` row —
    // `primary-tint` fill with `primary` content; the rest are ink.
    final ink =
        selected ? theme.colorScheme.primary : theme.colorScheme.onSurface;
    final value = count;

    final spoken = value == null
        ? label
        : '$label, ${countSemantics ?? youLatinInt(value)}';

    return Semantics(
      button: !selected,
      selected: selected,
      label: spoken,
      excludeSemantics: true,
      child: Material(
        color: selected
            ? theme.colorScheme.primaryContainer
            : Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: selected ? null : onTap,
          // The prototype's rail-row hover: `surface-2`.
          hoverColor: theme.colorScheme.surfaceContainer,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              vertical: _rowPadVertical,
              horizontal: _rowPadHorizontal,
            ),
            child: Row(
              children: <Widget>[
                Icon(icon, size: AgoraTokens.icon19, color: ink),
                const SizedBox(width: _rowGlyphGap),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref.localizedStyle(AgoraTokens.label13).copyWith(
                          color: ink,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w600,
                        ),
                  ),
                ),
                if (value != null) ...<Widget>[
                  const SizedBox(width: 8),
                  // A count beside a label is a numeral: Western digits, and
                  // exempt from text scaling so it cannot shove the label out.
                  MediaQuery.withNoTextScaling(
                    child: Text(
                      youLatinInt(value),
                      textDirection: TextDirection.ltr,
                      maxLines: 1,
                      style: AgoraTokens.numerals(AgoraTokens.label12).copyWith(
                        color: selected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 2g's Business row, at the foot of the rail, with the one sentence that
/// says what it opens. Only built for an account whose onboarding completed
/// as a store owner — the state that guarantees a store exists.
class _BusinessSwitch extends ConsumerWidget {
  const _BusinessSwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final storeDoc = ref.watch(appStoreStreamProvider).valueOrNull;
    final storeName = storeDoc != null && storeDoc.exists
        ? (storeDoc.data()['business_name'] as String? ?? '').trim()
        : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Divider(
          height: AgoraTokens.hairlineWidth,
          thickness: AgoraTokens.hairlineWidth,
          color: theme.colorScheme.outlineVariant,
        ),
        const SizedBox(height: AgoraTokens.s10),
        _RailRow(
          icon: Icons.storefront_outlined,
          label: l10n.youSwitchToBusiness,
          onTap: () {
                // MyAgora redesign: owners switch into "My business" (the shells'
                // owner nav: Page · What you offer · Orders · Posts & chat · Insights).
                ProviderScope.containerOf(context, listen: false)
                    .read(ownerModeProvider.notifier)
                    .state = true;
                context.go('/?tab=you');
              },
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            _rowPadHorizontal,
            2,
            _rowPadHorizontal,
            0,
          ),
          child: Text(
            storeName.isEmpty
                ? l10n.accountBusinessCaption
                : '$storeName · ${l10n.accountBusinessCaption}',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.footnote115)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

/// "Open a store" at the foot of the rail, where an owner's Business switch
/// sits. Built only for a completed shopper with no store
/// (`youCanOpenStoreProvider`). The caption says what stays, because that is
/// the worry the action raises.
class _OpenStoreSwitch extends ConsumerWidget {
  const _OpenStoreSwitch();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    // Setup started and left (fix pass C): the same slot resumes it.
    final resuming = ref.watch(storeSetupPendingProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Divider(
          height: AgoraTokens.hairlineWidth,
          thickness: AgoraTokens.hairlineWidth,
          color: theme.colorScheme.outlineVariant,
        ),
        const SizedBox(height: AgoraTokens.s10),
        _RailRow(
          icon: Icons.add_business_outlined,
          label: resuming ? l10n.youResumeStoreAction : l10n.youOpenStoreAction,
          onTap: () => confirmAndOpenStore(context),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            _rowPadHorizontal,
            2,
            _rowPadHorizontal,
            0,
          ),
          child: Text(
            resuming ? l10n.youResumeStoreCaption : l10n.youOpenStoreCaption,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.footnote115)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

/// One of an owner's two edit actions inside the profile card: a glyph and
/// its label in the accent, as the shopper card's pencil is. The label is
/// `Expanded` at two lines, so Arabic at a raised scale wraps rather than
/// overflowing the 192 column.
class _ProfileEditLink extends ConsumerWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ProfileEditLink({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ink = Theme.of(context).colorScheme.primary;

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              vertical: 8,
              horizontal: 4,
            ),
            child: Row(
              children: <Widget>[
                Icon(icon, size: AgoraTokens.icon15, color: ink),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.label125)
                        .copyWith(color: ink),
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
