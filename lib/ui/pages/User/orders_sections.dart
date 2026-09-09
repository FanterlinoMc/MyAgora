// The order card and its details sheet — spec 2f.
//
// OWN-WORLD: this is the account's order history inside the app's chrome, so
//   it is theme-driven throughout — `colorScheme` roles, `hairlineOn(context)`,
//   `accentOn(context)`. Nothing here is signage.
// HONESTY: the three-stage track is drawn from `status` and nothing else (see
//   `orders_data.dart`), a cancelled order gets a sentence instead of a row of
//   grey dots, and both store-dependent actions disappear on a row whose
//   `store_id` is not real — the 2b precedent, where the map pill is absent
//   rather than apologetic.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/app_logger.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/media_url_resolver.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../reviews/write_review_sheet.dart';
import '../chat_screen.dart';
import 'orders_data.dart';

/// Spec 2f: "Order card r18 · header pad 14/16 · 1px rule".
const double _cardPadVertical = AgoraTokens.s14;
const double _cardPadHorizontal = AgoraTokens.s16;

/// Spec 2f: "Buttons 40 h r11 gap 10".
const double _actionGap = AgoraTokens.s10;

/// Spec 2f: "labels 10.5/500" sit under the dots with this much air.
const double _timelineLabelGap = 6;

/// One order.
///
/// A `Column` of bands rather than a fixed-height card: the name wraps to two
/// lines in Arabic, the address to two at 320, and every band here is sized by
/// its content so none of them can burst.
class OrderCard2f extends ConsumerWidget {
  final ShopperOrder order;

  const OrderCard2f({super.key, required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AgoraTokens.r18),
        border: Border.all(
          color: AgoraTokens.hairlineOn(context),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _CardHeader(order: order),
          Divider(
            height: AgoraTokens.hairlineWidth,
            thickness: AgoraTokens.hairlineWidth,
            color: AgoraTokens.hairlineOn(context),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: _cardPadHorizontal,
              vertical: _cardPadVertical,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _CardBody(order: order),
                const SizedBox(height: AgoraTokens.s10),
                _PriceLine(order: order),
                _Track(order: order),
                const SizedBox(height: AgoraTokens.s14),
                _CardActions(order: order),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "ORDER", the reference, and the status — the three things that let a
/// shopper find one order in a list of nine.
class _CardHeader extends ConsumerWidget {
  final ShopperOrder order;

  const _CardHeader({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final reference = order.shortReference;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: _cardPadHorizontal,
        vertical: _cardPadVertical,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          // 3:2 rather than "identity flexible, pill natural". A pill sized by
          // its content is a non-flexible child, and `orderStatusLabel` prints
          // an unrecognised status verbatim — so one long value in the column
          // would push the row past its width. Capped at two fifths, the pill
          // ellipsises instead: 141 at the 424 frame, 100 at 320, against the
          // 85 "On the way" actually needs.
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  eyebrowText(context, l10n.order),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: eyebrowStyle(context, ref)
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                // No `#` line at all when the row carries no reference — the
                // column default is `''`, and a lone hash is not an identifier.
                if (reference != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    '#$reference',
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.start,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AgoraTokens.numerals(AgoraTokens.title15)
                        .copyWith(color: theme.colorScheme.onSurface),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          Flexible(
            flex: 2,
            // The slot is two fifths wide; `Align` fills it and puts the pill
            // against the trailing edge, so a short status does not leave the
            // pill floating in the middle of the header.
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _StatusPill(order: order),
            ),
          ),
        ],
      ),
    );
  }
}

/// The status, in the shopper's words.
///
/// An order still in flight wears the accent; one that arrived or was called
/// off wears an outline, because its status is a fact rather than a thing to
/// watch. Cancelled borrows `colorScheme.error` — a theme role, contrast-safe
/// in both themes — rather than a red invented here.
class _StatusPill extends ConsumerWidget {
  final ShopperOrder order;

  const _StatusPill({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final label = orderStatusLabel(l10n, order.status);
    final isCancelled = order.isCancelled;

    final Color foreground;
    final Color? fill;
    if (!order.settled) {
      foreground = AgoraTokens.onAccent;
      fill = AgoraTokens.accent;
    } else if (isCancelled) {
      foreground = theme.colorScheme.error;
      fill = null;
    } else {
      foreground = theme.colorScheme.onSurfaceVariant;
      fill = null;
    }

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.statusPillPadH,
        vertical: AgoraTokens.statusPillPadV,
      ),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
        border: fill == null
            ? Border.all(color: foreground, width: AgoraTokens.hairlineWidth)
            : null,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ref
            .localizedStyle(AgoraTokens.title115)
            .copyWith(color: foreground),
      ),
    );
  }
}

/// What was bought, from whom, and where it is going.
class _CardBody extends ConsumerWidget {
  final ShopperOrder order;

  const _CardBody({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final meta = <String>[
      if (order.storeName.isNotEmpty) order.storeName,
      if (order.itemCount > 0)
        l10n.ordersItemsCount(
          order.itemCount,
          orderLocaleInt(ref.currentLanguage, order.itemCount),
        ),
    ].join(' · ');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _Thumb(imageUrl: order.imageUrl),
        const SizedBox(width: AgoraTokens.s14),
        // The only flexible child in the row, against one fixed 56 box: the
        // text absorbs every width from 320 up and the row cannot overflow.
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (order.productName.isNotEmpty)
                Text(
                  order.productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: theme.colorScheme.onSurface),
                ),
              if (meta.isNotEmpty) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.body125)
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
              // Dropped rather than blanked when the column is empty, which is
              // normal for a pickup order.
              if (order.address.isNotEmpty) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  order.address,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.body125)
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// 56 square, r13, and the product's photograph when there is one.
///
/// No photograph is a glyph on the theme's own container, not a broken image
/// and not a monogram: a product has no initial that means anything.
class _Thumb extends StatelessWidget {
  final String imageUrl;

  const _Thumb({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final resolved =
        resolveMediaUrl(imageUrl, bucketCandidates: productImageBuckets);

    Widget fallback() => Container(
          width: AgoraTokens.logoTile56,
          height: AgoraTokens.logoTile56,
          alignment: Alignment.center,
          color: theme.colorScheme.surfaceContainerHighest,
          child: Icon(
            Icons.shopping_bag_outlined,
            size: AgoraTokens.icon21,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        );

    return ClipRRect(
      borderRadius: BorderRadius.circular(AgoraTokens.r13),
      child: SizedBox(
        width: AgoraTokens.logoTile56,
        height: AgoraTokens.logoTile56,
        child: resolved.isEmpty
            ? fallback()
            : CachedNetworkImage(
                imageUrl: resolved,
                width: AgoraTokens.logoTile56,
                height: AgoraTokens.logoTile56,
                fit: BoxFit.cover,
                placeholder: (_, __) => fallback(),
                errorWidget: (_, __, ___) => fallback(),
              ),
      ),
    );
  }
}

/// What it cost, on its own line.
///
/// Not in the row above it: a price and a product name competing for one line
/// is how a 320 frame ends up with an ellipsis in the middle of both.
class _PriceLine extends ConsumerWidget {
  final ShopperOrder order;

  const _PriceLine({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Align(
      // The block sits at the trailing edge, which mirrors; the amount inside
      // it does not. A number and its currency read digits-first in both
      // languages — "1,175 EGP", "1,175 ج.م" — so the pair is pinned LTR while
      // its position on the card follows the locale.
      alignment: AlignmentDirectional.centerEnd,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            Text(
              orderPriceNumerals(order.totalPrice),
              style: AgoraTokens.numerals(AgoraTokens.numeral17)
                  .copyWith(color: theme.colorScheme.onSurface),
            ),
            const SizedBox(width: 4),
            Text(
              l10n.egp,
              style: ref
                  .localizedStyle(AgoraTokens.label12)
                  .copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

/// Placed · Shipped · Delivered — or Placed · Picked up, or nothing at all.
///
/// Three `Expanded` columns, each a dot between two connector stubs with its
/// label underneath. No child is unbounded and no width is assumed, so the
/// band behaves identically at 424 and at 320.
class _Track extends ConsumerWidget {
  final ShopperOrder order;

  const _Track({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final progress = order.progress;

    // A cancelled order says so in a sentence. A row of unlit dots would put
    // it back in a pipeline it has left.
    if (progress == null) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(top: AgoraTokens.s10),
        child: Text(
          l10n.ordersNoTimelineForCancelled,
          style: ref
              .localizedStyle(AgoraTokens.body125)
              .copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AgoraTokens.s14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (var index = 0; index < progress.stages.length; index++)
            Expanded(
              child: _TrackStage(
                label: orderStageLabel(l10n, progress.stages[index]),
                isFirst: index == 0,
                isLast: index == progress.stages.length - 1,
                isReached: index <= progress.reachedIndex,
                isBefore: index < progress.reachedIndex,
              ),
            ),
        ],
      ),
    );
  }
}

class _TrackStage extends ConsumerWidget {
  final String label;
  final bool isFirst;
  final bool isLast;

  /// This stage has happened.
  final bool isReached;

  /// The stage *after* this one has happened, so the connector leaving it is
  /// lit as well.
  final bool isBefore;

  const _TrackStage({
    required this.label,
    required this.isFirst,
    required this.isLast,
    required this.isReached,
    required this.isBefore,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final lit = AgoraTokens.accentOn(context);
    final unlit = AgoraTokens.hairlineOn(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          height: AgoraTokens.timelineDot,
          child: Row(
            children: <Widget>[
              Expanded(
                child: _connector(
                  visible: !isFirst,
                  color: isReached ? lit : unlit,
                ),
              ),
              Container(
                width: AgoraTokens.timelineDot,
                height: AgoraTokens.timelineDot,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isReached ? lit : Colors.transparent,
                  border: isReached
                      ? null
                      : Border.all(
                          color: unlit,
                          width: AgoraTokens.hairlineWidth,
                        ),
                ),
              ),
              Expanded(
                child: _connector(
                  visible: !isLast,
                  color: isBefore ? lit : unlit,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: _timelineLabelGap),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: ref.localizedStyle(AgoraTokens.timelineLabel105).copyWith(
                color: isReached
                    ? theme.colorScheme.onSurface
                    : theme.colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }

  Widget _connector({required bool visible, required Color color}) => Center(
        child: Container(
          height: AgoraTokens.timelineConnector,
          color: visible ? color : Colors.transparent,
        ),
      );
}

/// Two actions, both of which go somewhere real.
///
/// The spec's pair is "Track order · Details". There is no tracking in this
/// backend — no courier, no per-status timestamps, and `orderTrackingComingSoon`
/// in `app_localizations.dart` is the admission — so the track above this row
/// *is* the tracking, and the button that would have opened it is replaced by
/// the thing a shopper actually does when they want to know where an order is:
/// ask the store. Chat is a real conversation through `MessagesPro.saveRoom`,
/// the same call screen 2b's chat pill makes.
///
/// A delivered order swaps chat for "Write a review", which is the moment the
/// ranking gets fed — and keeps Details, because a receipt is most of the
/// reason anyone opens a finished order.
class _CardActions extends ConsumerWidget {
  final ShopperOrder order;

  const _CardActions({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    final leading = order.canReview
        ? _OrderAction(
            label: l10n.writeReview,
            isPrimary: true,
            onTap: () => _openReview(context),
          )
        : (order.hasStore
            ? _OrderAction(
                icon: Icons.chat_bubble_outline_rounded,
                label: l10n.storeChatAction,
                onTap: () => _openChat(context, ref),
              )
            : null);

    final details = _OrderAction(
      icon: Icons.receipt_long_outlined,
      label: l10n.details,
      onTap: () => showOrderDetailsSheet(context: context, order: order),
    );

    // A row with no store behind it is Details alone, full width — not a
    // disabled button and not one that apologises when tapped.
    if (leading == null) return details;

    return Row(
      children: <Widget>[
        Expanded(child: leading),
        const SizedBox(width: _actionGap),
        Expanded(child: details),
      ],
    );
  }

  void _openReview(BuildContext context) {
    final theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: theme.colorScheme.surface,
      isScrollControlled: true,
      builder: (_) => WriteReviewSheet(storeId: order.storeId),
    );
  }

  /// Opens this store's conversation, creating it on first message — the same
  /// call, and the same signed-out behaviour, as screen 2b's chat pill.
  Future<void> _openChat(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context)!;
    final user = ref.read(authStateStraem).valueOrNull;

    if (user == null) {
      context.push('/SignInPage');
      return;
    }

    final photoUrl = resolveMediaUrl(
      order.storePhotoUrl,
      bucketCandidates: storeImageBuckets,
    );
    final messages = ref.read(sendMessageNotifer);

    try {
      final room = await messages.saveRoom(
        senderId: order.storeId,
        roomId: order.storeId,
        photoUrl: photoUrl,
        userName: messages.name,
        storeName: order.storeName,
      );

      if (!context.mounted) return;

      context.pushNamed(
        'chatPage',
        extra: ChatPageArgs(
          title: order.storeName,
          roomId: room['roomId']?.toString() ?? '',
          storeId: order.storeId,
          photoUrl: photoUrl,
          userId: room['userId']?.toString() ?? '',
          showFavoriteAction: true,
        ).toMap(),
      );
    } catch (error) {
      AppLogger.error('Could not open chat for order ${order.id}: $error');
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.storeChatUnavailable),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

/// Spec 2f: "Buttons 40 h r11". The primary is filled accent with navy
/// content — see [AgoraTokens.onAccent] — and everything else is an outline.
class _OrderAction extends ConsumerWidget {
  final IconData? icon;
  final String label;
  final bool isPrimary;
  final VoidCallback onTap;

  const _OrderAction({
    this.icon,
    required this.label,
    this.isPrimary = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final foreground =
        isPrimary ? AgoraTokens.onAccent : AgoraTokens.accentOn(context);

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: isPrimary ? AgoraTokens.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r11),
          child: ExcludeSemantics(
            child: Container(
              height: AgoraTokens.secondaryButtonMin,
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AgoraTokens.s10,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AgoraTokens.r11),
                border: isPrimary
                    ? null
                    : Border.all(
                        color: foreground,
                        width: AgoraTokens.hairlineWidth,
                      ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(icon, size: AgoraTokens.icon15, color: foreground),
                    const SizedBox(width: 6),
                  ],
                  // Flexible, so a long label at a large text scale ellipsises
                  // instead of overflowing a 120-wide half-card at 320.
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: ref
                          .localizedStyle(AgoraTokens.title14)
                          .copyWith(color: foreground),
                    ),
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

// ── Details ─────────────────────────────────────────────────────────────────

/// The receipt: every line of the order, what it cost, where it went, how it
/// was paid, and when it was placed.
///
/// A sheet rather than an expansion of the card. The card already carries a
/// track and two buttons inside a scrolling list; growing it in place would
/// multiply the ways it can burst, and a sheet is a fresh constraint context
/// that scrolls on its own.
///
/// Everything below is read off the row that is already in memory — opening
/// this costs no fetch, and it cannot show a field the list did not have.
Future<void> showOrderDetailsSheet({
  required BuildContext context,
  required ShopperOrder order,
}) {
  final theme = Theme.of(context);

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: theme.colorScheme.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AgoraTokens.sheetTopRadius),
      ),
    ),
    builder: (sheetContext) => _OrderDetailsSheet(order: order),
  );
}

class _OrderDetailsSheet extends ConsumerWidget {
  final ShopperOrder order;

  const _OrderDetailsSheet({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final placed = orderPlacedLabel(order.placedAt);

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        // Bounded before it is filled: an unbounded sheet with a long order in
        // it would run off the top of the screen.
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AgoraTokens.mobilePageInset,
            vertical: AgoraTokens.s18,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l10n.ordersDetailsTitle,
                style: ref
                    .localizedStyle(AgoraTokens.title17)
                    .copyWith(color: theme.colorScheme.onSurface),
              ),
              const SizedBox(height: AgoraTokens.s14),
              // The full reference, verbatim — the card's short handle is a
              // tail of this string, and this is the one to read back to a
              // store.
              if (order.reference.isNotEmpty)
                _DetailRow(
                  label: l10n.ordersReferenceLabel,
                  value: order.reference,
                  isLatin: true,
                ),
              if (placed != null)
                _DetailRow(label: l10n.ordersStagePlaced, value: placed),
              _DetailRow(
                label: l10n.orderStatus,
                value: orderStatusLabel(l10n, order.status),
              ),
              // Only when there is one. A pickup order has no delivery
              // address, and an empty row would read as a missing one.
              if (order.address.isNotEmpty)
                // Not forced LTR: an address is free text the shopper typed,
                // and it is as likely to be Arabic as Latin.
                _DetailRow(label: l10n.deliveryAddress, value: order.address),
              _DetailRow(
                label: l10n.ordersPaymentLabel,
                value: orderPaymentLabel(l10n, order.paymentMethod),
              ),
              if (order.items.isNotEmpty) ...<Widget>[
                const SizedBox(height: AgoraTokens.s14),
                Text(
                  eyebrowText(context, l10n.items),
                  style: eyebrowStyle(context, ref)
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: AgoraTokens.s10),
                for (final item in order.items)
                  _ItemRow(item: item, language: ref.currentLanguage),
              ],
              const SizedBox(height: AgoraTokens.s14),
              Divider(
                height: AgoraTokens.hairlineWidth,
                thickness: AgoraTokens.hairlineWidth,
                color: AgoraTokens.hairlineOn(context),
              ),
              const SizedBox(height: AgoraTokens.s14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.total,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.title15)
                          .copyWith(color: theme.colorScheme.onSurface),
                    ),
                  ),
                  const SizedBox(width: AgoraTokens.s10),
                  Text(
                    '${orderPriceNumerals(order.totalPrice)} ${l10n.egp}',
                    textDirection: TextDirection.ltr,
                    style: AgoraTokens.numerals(AgoraTokens.numeral17)
                        .copyWith(color: theme.colorScheme.onSurface),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends ConsumerWidget {
  final String label;
  final String value;

  /// The order reference is a machine string — `ORD-1757…`, or a UUID.
  /// Mirroring it corrupts it, so it is rendered LTR whatever the locale.
  final bool isLatin;

  const _DetailRow({
    required this.label,
    required this.value,
    this.isLatin = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AgoraTokens.s10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Fixed proportions rather than a fixed width: the label column has
          // to hold "عنوان التوصيل" as well as "Payment".
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: ref
                  .localizedStyle(AgoraTokens.body125)
                  .copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              textDirection: isLatin ? TextDirection.ltr : null,
              style: ref
                  .localizedStyle(AgoraTokens.body125)
                  .copyWith(color: theme.colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemRow extends ConsumerWidget {
  final ShopperOrderItem item;
  final String language;

  const _ItemRow({required this.item, required this.language});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AgoraTokens.s10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.body135)
                      .copyWith(color: theme.colorScheme.onSurface),
                ),
                Text(
                  '× ${orderLocaleInt(language, item.quantity)}',
                  style: ref
                      .localizedStyle(AgoraTokens.body125)
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          Text(
            '${orderPriceNumerals(item.subtotal)} ${l10n.egp}',
            textDirection: TextDirection.ltr,
            style: AgoraTokens.numerals(AgoraTokens.label13)
                .copyWith(color: theme.colorScheme.onSurface),
          ),
        ],
      ),
    );
  }
}

// ── Copy ────────────────────────────────────────────────────────────────────

/// An eyebrow's word, cased for the active script.
///
/// `toUpperCase()` is a no-op on Arabic, so the merged screens already drop it
/// there (1a's tier chip, 1c's promoted eyebrow). This is the same call.
String eyebrowText(BuildContext context, String label) =>
    AgoraTokens.isArabic(context) ? label : label.toUpperCase();

/// [AgoraTokens.eyebrow10] with its caps tracking removed in Arabic.
///
/// The other half of the same fix, and not cosmetic: the eyebrow carries
/// `letterSpacing: 1.2`, and positive tracking on Arabic pulls apart the
/// cursive joins — the word renders as disconnected letterforms rather than a
/// word. `localizedStyle` resizes and re-leads for Alexandria but does not
/// touch tracking, so it cannot catch this on its own.
TextStyle eyebrowStyle(BuildContext context, WidgetRef ref) {
  final base = ref.localizedStyle(AgoraTokens.eyebrow10);
  return AgoraTokens.isArabic(context) ? base.copyWith(letterSpacing: 0) : base;
}

/// The status, in the vocabulary the schema actually writes.
///
/// An unrecognised value is printed as it was stored rather than mapped to a
/// friendly guess: a status this screen has never heard of is exactly the case
/// where inventing a word would mislead.
String orderStatusLabel(AppLocalizations l10n, String status) {
  switch (status) {
    case 'pending':
      return l10n.pending;
    case 'confirmed':
      return l10n.confirmed;
    case 'preparing':
      return l10n.ordersStatusPreparing;
    case 'out_for_delivery':
    case 'shipped':
      return l10n.ordersStatusOnTheWay;
    case 'delivered':
    case 'completed':
      return l10n.delivered;
    case 'cancelled':
    case 'canceled':
      return l10n.cancelled;
    case '':
      return l10n.pending;
    default:
      return status;
  }
}

String orderStageLabel(AppLocalizations l10n, OrderStage stage) {
  switch (stage) {
    case OrderStage.placed:
      return l10n.ordersStagePlaced;
    case OrderStage.shipped:
      return l10n.ordersStatusOnTheWay;
    case OrderStage.delivered:
      return l10n.delivered;
    case OrderStage.pickedUp:
      return l10n.ordersStagePickedUp;
  }
}

String orderPaymentLabel(AppLocalizations l10n, String method) {
  switch (method) {
    case 'card':
      return l10n.card;
    case 'online':
      return l10n.online;
    case 'wallet':
      return l10n.wallet;
    case 'cash':
    case '':
      return l10n.cash;
    default:
      return method;
  }
}
