// The docked actions — spec 1d, "actions dock to the bottom so they survive a
// long description".
//
// The dock is outside the scroll view, not pinned inside it: a description of
// any length scrolls under a bar that never leaves. "CTA dock: primary 50 h r13
// · secondary 118×50", which is why the two are not equal columns — the
// secondary takes 118 and the primary takes the rest.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Models/store.dart';
import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/localization_helper.dart';

/// Add to cart · Buy now, docked above the safe area.
class ProductActionDock extends ConsumerWidget {
  /// Null disables the action for real — not merely in appearance.
  final VoidCallback? onAddToCart;
  final VoidCallback? onBuyNow;

  /// What the primary says when there is nothing to buy.
  final bool soldOut;

  /// An Add to cart write is in flight: the primary shows progress and
  /// ignores taps, so it cannot be tapped into a second write.
  final bool busy;

  /// A sentence shown above the buttons, or null. Used when the store is not
  /// taking orders: the caller passes null callbacks too, so the note says
  /// why the buttons do nothing.
  final String? note;

  const ProductActionDock({
    super.key,
    required this.onAddToCart,
    required this.onBuyNow,
    required this.soldOut,
    this.busy = false,
    this.note,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    // `viewPadding`, not `padding`: the dock clears the home indicator whether
    // or not a keyboard is up. Nothing on this page takes text input, but
    // `padding` collapses to zero behind an open keyboard on any page that
    // does, and the two are easy to confuse.
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Container(
      // A bar is the card fill (`--surface`) over the paper page, with a
      // 1px `--line` rule above it.
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        border: BorderDirectional(
          top: BorderSide(
            color: theme.colorScheme.outlineVariant,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      padding: EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s14,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s14 + bottomInset,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (note != null) ...<Widget>[
            ProductOrderingNote(text: note!),
            const SizedBox(height: AgoraTokens.s10),
          ],
          Row(
            children: <Widget>[
              Expanded(
                child: _DockButton(
                  label: ref.l((l) => soldOut ? l.outOfStock : l.addToCart),
                  onTap: onAddToCart,
                  filled: true,
                  busy: busy,
                ),
              ),
              const SizedBox(width: AgoraTokens.s14),
              SizedBox(
                width: AgoraTokens.dockedSecondaryWidth,
                child: _DockButton(
                  label: ref.l((l) => l.productBuyNow),
                  onTap: onBuyNow,
                  filled: false,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Why the actions under it are disabled, in one quiet line with an icon.
/// Shared by 1d's dock and 4a's buy column.
class ProductOrderingNote extends ConsumerWidget {
  final String text;

  const ProductOrderingNote({super.key, required this.text});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colour = Theme.of(context).colorScheme.onSurfaceVariant;

    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 1),
            child: Icon(
              Icons.storefront_outlined,
              size: AgoraTokens.icon17,
              color: colour,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: ref
                  .localizedStyle(AgoraTokens.label13)
                  .copyWith(color: colour),
            ),
          ),
        ],
      ),
    );
  }
}

/// Whether [store] is known to be refusing orders.
///
/// Commerce's rule, and only that: `marketplace_add_to_cart`
/// (20260318_marketplace_reliability.sql, `IF NOT FOUND OR
/// v_store.is_active = FALSE` → `store_unavailable`),
/// `marketplace_checkout_single_product` (20260320, same test) and
/// `CartRepository.getCartItemsSnapshot` (`store['is_active'] != false`).
/// None of them reads opening hours, so a store closed by its hours is not
/// treated as refusing. A null store is unknown (`selectedStoreStream` turns a
/// failed lookup into null), never inactive: the server still decides.
bool productStoreRefusesOrders(Object? store) =>
    store is StoreModel && !store.isActive;

/// One docked action: 50 high, r13.
///
/// The box height is fixed and the *label* is what gives way — `FittedBox`
/// scales it down rather than letting Arabic at a raised text scale burst a bar
/// the whole page is laid out around.
class _DockButton extends ConsumerWidget {
  final String label;
  final VoidCallback? onTap;
  final bool filled;

  /// Progress in place of the label, taps ignored, colours kept: the button
  /// is working, not disabled.
  final bool busy;

  const _DockButton({
    required this.label,
    required this.onTap,
    required this.filled,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final enabled = onTap != null;

    final Color background;
    final Color foreground;
    // The redesign's buttons: filled is the page's one primary action (plum
    // with `onPrimary`); the other is the secondary (card fill, control edge,
    // plum label). Disabled, both take the inset fill and muted ink.
    if (filled) {
      background =
          enabled ? theme.colorScheme.primary : theme.colorScheme.surfaceContainer;
      foreground = enabled
          ? theme.colorScheme.onPrimary
          : theme.colorScheme.onSurfaceVariant;
    } else {
      background = enabled
          ? theme.colorScheme.surfaceContainerLow
          : theme.colorScheme.surfaceContainer;
      foreground = enabled
          ? theme.colorScheme.primary
          : theme.colorScheme.onSurfaceVariant;
    }

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(AgoraTokens.r13),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          // A disabled control must not merely look disabled.
          onTap: busy ? null : onTap,
          child: Container(
            height: AgoraTokens.dockedActionHeight,
            alignment: Alignment.center,
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
            decoration: filled && enabled
                ? null
                : BoxDecoration(
                    borderRadius: BorderRadius.circular(AgoraTokens.r13),
                    border: Border.all(
                      color: enabled
                          ? theme.colorScheme.outline
                          : theme.colorScheme.outlineVariant,
                      width: AgoraTokens.hairlineWidth,
                    ),
                  ),
            child: busy
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: foreground,
                    ),
                  )
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: ref
                          .localizedStyle(AgoraTokens.title15)
                          .copyWith(color: foreground),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
