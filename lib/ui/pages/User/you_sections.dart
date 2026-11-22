// The three bands below the profile card on screen 2g: the tile grid, the
// reviews callout, and the settings list.
//
// OWN-WORLD: this is the account's page inside the app's chrome, not signage.
//   Nothing here is a fixed navy or dark surface — every colour comes from the
//   active theme, and the rules use `AgoraTokens.hairlineOn(context)` so they
//   are a real line in light rather than the ghost the raw `hairline` computes
//   to there.
// HONESTY: a tile is a door, so it keeps its label even when its count has not
//   arrived — only the subtitle waits. The reviews callout drops the helpful
//   clause rather than printing a zero, and the Business row appears only for
//   an account that actually has a store behind it. "Open a store" appears
//   only for a completed shopper with no store, and asks before it writes.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/snackbar_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/auth_user_state.dart';
import '../../../providers/onboarding_providers.dart';
import 'you_data.dart';

/// Spec 2g: "Tile grid 2-col gap 11 pad 14 r15 · icon 21".
const double _tileGap = 11;
const double _tilePad = AgoraTokens.s14;

/// Spec 2g: "Reviews callout pad 14/16 r15 · numeral 17/900".
const double _calloutPadVertical = AgoraTokens.s14;
const double _calloutPadHorizontal = AgoraTokens.s16;

/// Spec 2g: "Settings rows 13 pad · icon 20 · 1px rules".
const double _settingsRowPad = 13;

/// A chevron that means "onward", which is leftward in Arabic.
///
/// Unlike the rank arrows on screens 1a and 2b, this glyph carries reading
/// direction, so it must mirror. The glyph declares `matchTextDirection`, so
/// `Icon` mirrors it in RTL itself; swapping it by hand as well would flip it
/// back.
IconData _forwardChevron(BuildContext context) => Icons.chevron_right_rounded;

// ── Tile grid ───────────────────────────────────────────────────────────────

/// Orders · Chats · Favourites · Cart — the four places the old Discover menu
/// used to hide, promoted to the first thing under your name.
///
/// Built as two `Row`s of `Expanded` tiles rather than a `GridView`: a grid
/// wants a fixed aspect ratio, and a fixed-height tile is exactly what bursts
/// when Arabic wraps a label to two lines or the text scale goes to 1.3.
/// Here the tallest tile in a row sets the row's height and nothing clips.
class YouTileGrid extends ConsumerWidget {
  const YouTileGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final language = ref.currentLanguage;

    String? subtitle(int? count, String Function(int, String) form) =>
        count == null ? null : form(count, youLocaleInt(language, count));

    final saved = ref.watch(youSavedCountProvider);
    final orders = ref.watch(youActiveOrderCountProvider);
    final cart = ref.watch(youCartItemCountProvider);
    final chats = ref.watch(youUnreadChatCountProvider);

    // Redesign (BRIEF Part 1b): Orders lives in Account and leads it, with
    // Chats beside it — the prototype's first two doors. Favourites and Cart
    // stay (no working feature is removed) as the second row.
    return Column(
      children: <Widget>[
        _TileRow(
          start: _YouTile(
            icon: Icons.receipt_long_outlined,
            label: l10n.orders,
            subtitle: subtitle(orders, l10n.youOrdersActiveCount),
            route: '/UserOrders',
          ),
          end: _YouTile(
            icon: Icons.chat_bubble_outline_rounded,
            label: l10n.chats,
            subtitle: subtitle(chats, l10n.youChatsCount),
            route: '/ChatList',
          ),
        ),
        const SizedBox(height: _tileGap),
        _TileRow(
          start: _YouTile(
            icon: Icons.favorite_outline_rounded,
            label: l10n.youFavouritesLabel,
            subtitle: subtitle(saved, l10n.youSavedCount),
            route: '/FavoritePage',
          ),
          end: _YouTile(
            icon: Icons.shopping_bag_outlined,
            label: l10n.cart,
            subtitle: subtitle(cart, l10n.youCartCount),
            route: '/CartPage',
          ),
        ),
      ],
    );
  }
}

/// Two tiles of equal height, whichever of them is taller.
///
/// `IntrinsicHeight` rather than `CrossAxisAlignment.stretch`: this row sits
/// in a `ListView`, so its incoming height is unbounded, and stretch would ask
/// its children to be infinitely tall. Measuring first costs one extra layout
/// pass over two children, and buys a pair that still matches when one label
/// wraps in Arabic and the other does not.
class _TileRow extends StatelessWidget {
  final Widget start;
  final Widget end;

  const _TileRow({required this.start, required this.end});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(child: start),
          const SizedBox(width: _tileGap),
          Expanded(child: end),
        ],
      ),
    );
  }
}

/// One door, and what is behind it right now.
///
/// The subtitle is nullable on purpose. A tile whose count has not resolved
/// shows its label alone rather than a placeholder zero — the destination is
/// still worth offering, and "Cart is empty" is a claim this screen should
/// only make once it is true.
class _YouTile extends ConsumerWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final String route;

  const _YouTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.route,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final line = subtitle;

    return Semantics(
      button: true,
      label: line == null ? label : '$label, $line',
      // Redesign: a flat `surface` tile (white on paper) with a 1px
      // `outlineVariant` border. The fill sits on the Material so the ink
      // splash draws above it.
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r15),
        child: InkWell(
          onTap: () => context.push(route),
          borderRadius: BorderRadius.circular(AgoraTokens.r15),
          // The label and the count are already in the Semantics label above;
          // announcing them a second time as separate nodes is noise. The
          // InkWell's tap action sits outside this and survives.
          child: ExcludeSemantics(
            child: Container(
              padding: const EdgeInsets.all(_tilePad),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AgoraTokens.r15),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant,
                  width: AgoraTokens.hairlineWidth,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    icon,
                    size: AgoraTokens.icon21,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: AgoraTokens.s10),
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.title15)
                        .copyWith(color: theme.colorScheme.onSurface),
                  ),
                  const SizedBox(height: 2),
                  // The line is reserved whether or not a count has landed, so
                  // the grid does not jump a row taller the moment one does.
                  Text(
                    line ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.body125)
                        .copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Reviews callout ─────────────────────────────────────────────────────────

/// What your reviews did to the board.
///
/// This is the one place in the shopper's app that closes the loop the product
/// is built on: a review is not a comment, it is an input to a store's rank.
/// The numeral plate carries the review count in Western digits at 17/900, as
/// the spec sets every numeral; the sentence beside it uses the locale's
/// digits, because it is prose.
class YouReviewsCallout extends ConsumerWidget {
  const YouReviewsCallout({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final impact = ref.watch(youReviewImpactProvider).valueOrNull;

    // Nothing is claimed until the figures land, and nothing is claimed if
    // they could not be read: the callout simply is not there. It carries its
    // own leading gap rather than taking one from the page, so "not there"
    // means zero height and not a band of orphaned whitespace.
    if (impact == null) return const SizedBox.shrink();

    final hasReviews = impact.reviewCount > 0;
    final language = ref.currentLanguage;

    final title =
        hasReviews ? l10n.youReviewsTitle : l10n.youReviewsEmptyTitle;
    final body = hasReviews
        ? l10n.youReviewsImpact(
            l10n.youReviewsWritten(
              impact.reviewCount,
              youLocaleInt(language, impact.reviewCount),
            ),
            impact.helpfulCount,
            youLocaleInt(language, impact.helpfulCount),
          )
        : l10n.youReviewsEmptyBody;

    return Container(
      margin: const EdgeInsets.only(top: AgoraTokens.s14),
      padding: const EdgeInsets.symmetric(
        vertical: _calloutPadVertical,
        horizontal: _calloutPadHorizontal,
      ),
      // Redesign: the prototype's `.ac-callout` — a `surface-2` inset with
      // a 1px `outlineVariant` border.
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.r15),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text(
                  title,
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: theme.colorScheme.onSurface),
                ),
              ),
              if (hasReviews) ...<Widget>[
                const SizedBox(width: AgoraTokens.s10),
                // A rank-family numeral: Western digits, Roboto 900, and
                // exempt from text scaling so it cannot push the title's line
                // out of the callout at 1.3×.
                MediaQuery.withNoTextScaling(
                  child: Text(
                    youLatinInt(impact.reviewCount),
                    textDirection: TextDirection.ltr,
                    maxLines: 1,
                    style: AgoraTokens.numerals(AgoraTokens.numeral17)
                        .copyWith(color: theme.colorScheme.primary),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: ref
                .localizedStyle(AgoraTokens.body125)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

// ── Settings list ───────────────────────────────────────────────────────────

/// A settings row: a glyph, a label, the value it currently holds, and a
/// chevron when tapping it goes somewhere.
///
/// The label takes the remaining width and the value ellipsizes, which is the
/// tight case at 320: "التبديل إلى وضع الأعمال" beside a store name beside a
/// chevron has no room to spare.
class YouSettingsRow extends ConsumerWidget {
  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback onTap;

  /// Terminal actions — sign out — wear the error role and carry no chevron,
  /// because nothing further opens.
  final bool isDestructive;

  const YouSettingsRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.value,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final foreground =
        isDestructive ? theme.colorScheme.error : theme.colorScheme.onSurface;
    final currentValue = value;

    return Semantics(
      button: true,
      label: currentValue == null ? label : '$label, $currentValue',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          // Redesign: rows wash `primary-tint` under the pointer, and sign out
          // `danger-tint`.
          hoverColor: isDestructive
              ? theme.colorScheme.errorContainer
              : theme.colorScheme.primaryContainer,
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: _settingsRowPad,
              ),
              child: Row(
                children: <Widget>[
                  Icon(icon, size: AgoraTokens.icon20, color: foreground),
                  const SizedBox(width: AgoraTokens.s14),
                  // The label and its value share one tight box so the chevron
                  // is pinned to the trailing edge. Putting them straight in
                  // the outer row instead leaves whatever the value did not
                  // use as dead space *after* the chevron, which walks the
                  // glyph inward on every short value.
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        // Both sides are loose and equally weighted: each may
                        // take what it needs up to half, and past that both
                        // ellipsize rather than one shoving the other out.
                        // The tight case at 320 is Arabic — "التبديل إلى وضع
                        // الأعمال" beside a store name.
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: ref
                                .localizedStyle(AgoraTokens.label13)
                                .copyWith(color: foreground),
                          ),
                        ),
                        if (currentValue != null &&
                            currentValue.isNotEmpty) ...<Widget>[
                          const SizedBox(width: AgoraTokens.s10),
                          Flexible(
                            child: Text(
                              currentValue,
                              maxLines: 1,
                              textAlign: TextAlign.end,
                              overflow: TextOverflow.ellipsis,
                              style: ref
                                  .localizedStyle(AgoraTokens.body135)
                                  .copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!isDestructive) ...<Widget>[
                    const SizedBox(width: 4),
                    Icon(
                      _forwardChevron(context),
                      size: AgoraTokens.icon20,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The 1px rule between settings rows.
class YouSettingsRule extends StatelessWidget {
  const YouSettingsRule({super.key});

  @override
  Widget build(BuildContext context) {
    // Redesign: the prototype's `--line`, at full strength in both themes.
    return Divider(
      height: AgoraTokens.hairlineWidth,
      thickness: AgoraTokens.hairlineWidth,
      color: Theme.of(context).colorScheme.outlineVariant,
    );
  }
}

// ── Open a store ────────────────────────────────────────────────────────────

/// "Open a store": a completed shopper with no store becomes a store owner
/// (CTO feature 15). Offered only where [youCanOpenStoreProvider] is true: 2g's
/// settings band, 4f's rail foot and `/Settings`.
///
/// It is onboarding's own store path, not a second one:
///   1. The role write is `AuthNotifier.switchRole(true)`: `FirestoreService.
///      changeUser` -> `RoleRepository.setUserRole` (the write role selection
///      makes, upserting `user_roles` and `users.role`), then the onboarding
///      profile is refreshed. The setup form's "Not a business owner?" link
///      makes the same call with `false`.
///   2. The account now reads `completedCustomer` with
///      [storeSetupPendingProvider] true, which the router lets onto
///      `/onboarding/business-setup`, where merchant's `AddBusiness` creates
///      the store and asserts `store_owner` plus a store row, exactly as at
///      first run.
///   3. Leaving setup before the store exists is not a trap (fix pass C): the
///      account is still a shopper everywhere, the entry reads "Continue
///      store setup", and tapping it again goes straight back to setup with
///      no dialog and no second role write.
/// Orders, favourites, cart, the `customers` row and `users.metadata` are keyed
/// on the user id, and nothing here writes them.
///
/// Cancelling is that setup form's "Not a business owner?" link. It writes the
/// role back to `customer`, and because the `customers` row is still there the
/// account resolves to a completed shopper again and the router sends it home.
///
/// Access (no migration): `user_roles` insert and update own row
/// (20260318_fix_auth_role_persistence.sql), `users` insert and update own row
/// and `stores` insert where `owner_id` is the caller
/// (20260314_init_schema.sql). No policy, trigger or function checks the role.
Future<void> confirmAndOpenStore(BuildContext context) async {
  final l10n = AppLocalizations.of(context)!;

  final container = ProviderScope.containerOf(context, listen: false);
  if (container.read(storeSetupPendingProvider)) {
    // Resuming: the role is already `store_owner`, only the store is missing.
    GoRouter.of(context).go('/onboarding/business-setup');
    return;
  }

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      // The body is several sentences; scrollable so a 320 phone in landscape
      // or at a raised text scale scrolls it instead of overflowing.
      scrollable: true,
      title: Text(l10n.youOpenStoreConfirmTitle),
      content: Text(l10n.youOpenStoreConfirmBody),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(l10n.youOpenStoreAction),
        ),
      ],
    ),
  );

  if (confirmed != true || !context.mounted) return;

  // Taken before the await: the router moves this page away as soon as the new
  // role resolves, and a disposed widget's context cannot be used after that.
  final router = GoRouter.of(context);
  final failedMessage = l10n.storeSetupSwitchFailed;

  final switched =
      await container.read(authProvider.notifier).switchRole(true);

  if (!switched) {
    // `setUserRole` writes two tables and one may have landed. Re-read the
    // profile so the shell and the router follow what is stored.
    final userId = container.read(currentUserIdProvider);
    if (userId != null) {
      container.invalidate(authUserProfileProvider(userId));
    }
    if (context.mounted) SnackBarHelper.error(context, failedMessage);
    return;
  }

  router.go('/onboarding/business-setup');
}

/// The sheet a settings row opens to change one value.
///
/// A sheet rather than a `DropdownButton`: the options are few and named, the
/// choice is worth seeing all of at once, and a dropdown anchored to the end
/// of a row is the control most likely to render off-frame at 320.
///
/// It takes no `WidgetRef`. The builder runs long after the calling widget's
/// build has returned, and `ref.watch` outside build — which every one of the
/// `localizedStyle` helpers does underneath — is not allowed there. The sheet
/// opens its own `Consumer` instead.
Future<T?> showYouChoiceSheet<T>({
  required BuildContext context,
  required String title,
  required List<({T value, String label})> options,
  required T selected,
}) {
  final theme = Theme.of(context);

  return showModalBottomSheet<T>(
    context: context,
    // Redesign: sheets sit on `surface` (white in light), the card role.
    backgroundColor: theme.colorScheme.surfaceContainerLow,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AgoraTokens.sheetTopRadius),
      ),
    ),
    builder: (sheetContext) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AgoraTokens.mobilePageInset,
            vertical: AgoraTokens.s18,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Consumer(
                builder: (consumerContext, sheetRef, _) => Text(
                  title,
                  style: sheetRef
                      .localizedStyle(AgoraTokens.title17)
                      .copyWith(
                        color: Theme.of(consumerContext).colorScheme.onSurface,
                      ),
                ),
              ),
              const SizedBox(height: AgoraTokens.s10),
              for (final option in options)
                _ChoiceRow<T>(
                  label: option.label,
                  isSelected: option.value == selected,
                  onTap: () => Navigator.of(sheetContext).pop(option.value),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _ChoiceRow<T> extends ConsumerWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ChoiceRow({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r11),
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: _settingsRowPad,
                horizontal: AgoraTokens.s10,
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      // The prototype's current option: `primary`, semibold.
                      style: ref.localizedStyle(AgoraTokens.body145).copyWith(
                            color: isSelected
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurface,
                            fontWeight: isSelected ? FontWeight.w600 : null,
                          ),
                    ),
                  ),
                  if (isSelected)
                    Icon(
                      Icons.check_rounded,
                      size: AgoraTokens.icon19,
                      color: theme.colorScheme.primary,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
