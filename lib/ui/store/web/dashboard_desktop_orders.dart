// The orders queue and the newest review — spec 3c, "Orders panel 436 w ·
// row 14 pad · Accept 7×12 r9".
//
// HONESTY:
//   · Accept is real and it is rare. It writes `status = 'confirmed'` through
//     `OrderRepository.setOrderStatus`, which the `orders_user_access` RLS
//     policy (FOR ALL, store owner) permits. But both checkout RPCs insert a
//     row as `pending` and move it to `confirmed` inside the same transaction,
//     so a marketplace order is already accepted by the time the owner sees
//     it. The button is drawn only on a row still `pending` — which is exactly
//     when there is something to accept — and every other open row carries its
//     real status instead. A queue of three Accept buttons, as drawn, would be
//     three buttons for orders the platform had already accepted.
//   · Every other open row's status pill is now the fulfilment ladder's
//     trigger: preparing, out for delivery (deliveries only), delivered, and
//     cancel. It is the *same* slot the read-only pill occupied — a fourth
//     child in this row would overflow it in Arabic at a raised text scale —
//     and the ladder itself lives in `components/order_fulfilment.dart`, which
//     the `/OrderDetail` page shares, so the two cannot disagree.
//   · The amount is the goods (`orders.total_price`, which checkout writes as
//     `SUM(price × quantity)`) plus whatever `delivery_fee` the row actually
//     records. When nothing was recorded the figure is the goods and the line
//     under it says "goods only"; when a fee was, the figure is what the
//     shopper paid and the line says so. A fee of zero is never invented.
//   · "Delivery to Maadi" is the order type and `delivery_address` verbatim;
//     nothing parses a district out of free text. `order_type` is read as
//     delivery-or-not for that *label*, because checkout writes `'in_store'`
//     and 2f's parser tests for `'pickup'`, which nothing writes. The ladder
//     reads it more strictly — `orderFulfilmentTypeOf` has a third answer for
//     an unrecorded type — so an order can be labelled Delivery here and still
//     never be offered "out for delivery".
//   · The newest review is the review with the latest `createdAt`, not the
//     first row of an unsorted stream.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Models/review.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/review_providers.dart';
import '../../pages/StoerViews/components/store_profile_data.dart';
import '../../pages/User/orders_data.dart';
import '../components/order_fulfilment.dart';
import 'dashboard_desktop_data.dart';

/// Spec 3c: "row 14 pad" — vertical, on top of the hairline between rows.
const double _rowPad = AgoraTokens.listRowPadMax;

/// Spec 3c: "Accept 7×12 r9".
const double _acceptPadVertical = 7;
const double _acceptPadHorizontal = 12;

/// How many open orders the panel lists before "View all" takes over. Enough
/// for a morning's queue beside the breakdown without the panel outgrowing it.
const int _queueLimit = 5;

/// The trailing status or Accept control is capped so a long status word in
/// Arabic, or a raised text scale, ellipsises instead of taking the row.
const double _trailingMaxWidth = 120;

/// The panel shell both cards here share: the 3a "pad 18 r18" panel, with a
/// trailing action where 3a's has an eyebrow.
class _Panel extends ConsumerWidget {
  final String title;
  final bool titleIsEyebrow;
  final Widget? trailing;
  final Widget child;

  const _Panel({
    required this.title,
    required this.child,
    this.trailing,
    this.titleIsEyebrow = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s18),
      // Redesign `.oi-panel`: a flat white card with a 1px line.
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  // Sentence case, as the redesign's `.oi-eyebrow`.
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: titleIsEyebrow
                      ? ref.localizedStyle(AgoraTokens.label12).copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          )
                      : ref.localizedStyle(AgoraTokens.title17).copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: AgoraTokens.s10),
                Flexible(child: trailing!),
              ],
            ],
          ),
          SizedBox(height: titleIsEyebrow ? AgoraTokens.s10 : 6),
          child,
        ],
      ),
    );
  }
}

/// A quiet text link in a panel header.
class _HeaderLink extends ConsumerWidget {
  final String label;
  final VoidCallback? onTap;

  const _HeaderLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          minimumSize: const Size(0, AgoraTokens.minTarget),
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
          foregroundColor: Theme.of(context).colorScheme.primary,
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref.localizedStyle(AgoraTokens.label125),
        ),
      ),
    );
  }
}

/// "Open orders · View all", then up to five rows.
class DashboardDesktopOrders extends ConsumerWidget {
  final String storeId;
  final AsyncValue<List<Map<String, dynamic>>> orders;

  const DashboardDesktopOrders({
    super.key,
    required this.storeId,
    required this.orders,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final rows = orders.valueOrNull;

    Widget message(String text) => Padding(
          padding: const EdgeInsetsDirectional.only(top: 8),
          child: Text(
            text,
            style: ref
                .localizedStyle(AgoraTokens.body135)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        );

    final Widget body;
    if (rows == null) {
      body = orders.hasError
          ? message(l10n.dashboardOrdersUnavailable)
          : const Padding(
              padding: EdgeInsets.symmetric(vertical: AgoraTokens.s18),
              child: Center(
                child: SizedBox.square(
                  dimension: AgoraTokens.icon19,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
    } else {
      final queue = dashboardQueue(rows);
      body = queue.isEmpty
          ? message(l10n.dashboardNoOpenOrders)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (var i = 0; i < queue.length && i < _queueLimit; i++) ...[
                  if (i > 0)
                    Divider(
                      height: AgoraTokens.hairlineWidth,
                      thickness: AgoraTokens.hairlineWidth,
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  _OrderRow(storeId: storeId, row: queue[i]),
                ],
              ],
            );
    }

    return _Panel(
      title: l10n.dashboardOpenOrdersTitle,
      trailing: _HeaderLink(
        label: l10n.viewAll,
        onTap: () => context.push('/OrderPage'),
      ),
      child: body,
    );
  }
}

/// "#3F9A21 · 2 items" over "Delivery · 12 Road 9, Maadi", the goods amount,
/// and Accept or the order's real status.
class _OrderRow extends ConsumerWidget {
  final String storeId;
  final DashboardQueueOrder row;

  const _OrderRow({required this.storeId, required this.row});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final order = row.order;
    final muted = theme.colorScheme.onSurfaceVariant;

    final reference = order.shortReference;
    final items = l10n.checkoutItemCount(
      order.itemCount,
      localeInt(context, order.itemCount),
    );
    final type = row.isDelivery ? l10n.delivery : l10n.pickup;
    final where = row.isDelivery && order.address.isNotEmpty
        ? '$type · ${order.address}'
        : type;

    // A transparent Material of its own, so the ripple paints above the
    // panel's fill rather than on the Scaffold underneath it.
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: order.id.isEmpty
            ? null
            : () => context.push('/OrderDetail', extra: order.id),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(vertical: _rowPad),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text.rich(
                      TextSpan(
                        children: <InlineSpan>[
                          if (reference != null) ...<InlineSpan>[
                            // A left-to-right mark keeps "#3F9A21" reading as
                            // one token when the line around it is Arabic.
                            TextSpan(
                              text: '‎#$reference',
                              style: AgoraTokens.numerals(AgoraTokens.title14)
                                  .copyWith(color: theme.colorScheme.onSurface),
                            ),
                            const TextSpan(text: ' · '),
                          ],
                          TextSpan(text: items),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.title14)
                          .copyWith(color: theme.colorScheme.onSurface),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      where,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.label115)
                          .copyWith(color: muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              _Amount(total: row.grandTotal, fee: row.deliveryFee),
              const SizedBox(width: AgoraTokens.s10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _trailingMaxWidth),
                // `storeId` is the signed-in owner's own store — the desktop
                // page resolves it from `dashboardStoreProvider` and this
                // queue only ever holds that store's rows — so an empty id is
                // the one case where nothing here may be written.
                child: row.awaitsAcceptance
                    ? _AcceptButton(target: row.target)
                    : StoreOrderStatusPill(
                        target: row.target,
                        canManage: storeId.isNotEmpty,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "1,175 EGP" over what the figure is.
///
/// The caption is the honest half of this tile:
///   · no fee recorded  → the figure is the goods alone, and it says
///                        "goods only" exactly as it always has;
///   · a fee recorded   → the figure is what the shopper paid, and it says
///                        "incl. delivery".
///
/// "Recorded" is `ShopperOrder.deliveryFee`'s question, not a second one: the
/// column is `NOT NULL DEFAULT 0`, so a zero is the default speaking and reads
/// here as no fee at all — which is also the truth for a collection.
///
/// The pair is pinned LTR while its position follows the locale, as on 2f's
/// price line: a number and its currency read digits-first in both languages.
class _Amount extends ConsumerWidget {
  final double total;
  final double? fee;

  const _Amount({required this.total, required this.fee});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        MediaQuery.withNoTextScaling(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: <Widget>[
                Text(
                  orderPriceNumerals(total),
                  maxLines: 1,
                  style: AgoraTokens.numerals(AgoraTokens.numeral17).copyWith(
                    fontSize: AgoraTokens.title15.fontSize,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(width: 3),
                Text(
                  l10n.egp,
                  maxLines: 1,
                  style: ref
                      .localizedStyle(AgoraTokens.label115)
                      .copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 2),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _trailingMaxWidth),
          child: Text(
            fee == null ? l10n.dashboardGoodsOnly : l10n.dashboardInclDelivery,
            maxLines: 1,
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

/// Accept — "7×12 r9", accent-filled with navy content.
///
/// The painted pill is the spec's size; the hit area around it is
/// [AgoraTokens.minTarget] tall, the arrangement `iconButton30` documents for
/// 1c's add-to-cart control.
class _AcceptButton extends ConsumerStatefulWidget {
  final StoreOrderTarget target;

  const _AcceptButton({required this.target});

  @override
  ConsumerState<_AcceptButton> createState() => _AcceptButtonState();
}

class _AcceptButtonState extends ConsumerState<_AcceptButton> {
  bool _busy = false;

  /// Accept is the first rung of the same ladder every other row now offers,
  /// written through the same path — one writer, one set of invalidations, one
  /// notification to the shopper — rather than a second update of its own.
  Future<void> _accept() async {
    if (_busy || widget.target.orderId.isEmpty) return;

    setState(() => _busy = true);
    try {
      await applyStoreOrderStatus(
        context: context,
        ref: ref,
        target: widget.target,
        status: dashboardAcceptedStatus,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    // Redesign: Accept is the outlined secondary (`.ma-btn--secondary`), so
    // a queue of pending orders never adds filled plums beside the masthead's
    // Add product.
    return Semantics(
      button: true,
      enabled: !_busy,
      label: l10n.dashboardAccept,
      excludeSemantics: true,
      // `Ink` rather than a decorated Container, on a transparent Material of
      // its own, so the ripple paints over the pill instead of beneath it.
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: _busy ? null : _accept,
          borderRadius: BorderRadius.circular(AgoraTokens.r9),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
            child: Center(
              widthFactor: 1,
              child: Ink(
                padding: const EdgeInsetsDirectional.symmetric(
                  vertical: _acceptPadVertical,
                  horizontal: _acceptPadHorizontal,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(AgoraTokens.r9),
                  border: Border.all(
                    color: _busy
                        ? colorScheme.outlineVariant
                        : colorScheme.outline,
                  ),
                ),
                child: Text(
                  l10n.dashboardAccept,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref.localizedStyle(AgoraTokens.label12).copyWith(
                        color: _busy
                            ? colorScheme.onSurfaceVariant
                            : colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// NEWEST REVIEW · 2h ago, the stars, and the words.
///
/// Read-only on purpose. 2c's `ReviewItem` carries the Helpful reaction, and
/// an owner marking their own reviews helpful from their own dashboard would
/// be the one vote the helpfulness term should never count.
class DashboardDesktopNewestReview extends ConsumerWidget {
  final String storeId;

  const DashboardDesktopNewestReview({super.key, required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (storeId.isEmpty) return const SizedBox.shrink();

    final reviews = ref.watch(storeReviewsProvider(storeId)).valueOrNull;
    final newest = reviews == null ? null : dashboardNewestReview(reviews);
    // No reviews is already said, once, by the breakdown panel beside this.
    if (newest == null) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final text = newest.text.trim();

    return _Panel(
      title: l10n.dashboardNewestReview,
      titleIsEyebrow: true,
      trailing: Text(
        _relativeTime(ref, newest.createdAt),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.end,
        style: ref
            .localizedStyle(AgoraTokens.label115)
            .copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AgoraTokens.r8),
          onTap: () => context.pushNamed(
            'storeReviews',
            pathParameters: <String, String>{'storeId': storeId},
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _Stars(review: newest),
              if (text.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  '“$text”',
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.body135)
                      .copyWith(color: theme.colorScheme.onSurface),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// The feed's and 2c's relative-time vocabulary, not a third one.
  String _relativeTime(WidgetRef ref, DateTime created) {
    final elapsed = DateTime.now().difference(created);
    if (elapsed.inMinutes < 1) return ref.l((l) => l.justNow);
    if (elapsed.inHours < 1) {
      return ref
          .l((l) => l.minutesAgo)
          .replaceAll('{minutes}', '${elapsed.inMinutes}');
    }
    if (elapsed.inDays < 1) {
      return ref
          .l((l) => l.hoursAgo)
          .replaceAll('{hours}', '${elapsed.inHours}');
    }
    return ref.l((l) => l.daysAgo).replaceAll('{days}', '${elapsed.inDays}');
  }
}

class _Stars extends StatelessWidget {
  final Review review;

  const _Stars({required this.review});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Redesign `--star`, carried by the schemes as `tertiary`.
    final filled = theme.colorScheme.tertiary;
    final empty = theme.colorScheme.onSurface.withOpacity(0.2);

    return Semantics(
      label: '${review.rating}/5',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < 5; i++)
            Icon(
              i < review.rating
                  ? Icons.star_rounded
                  : Icons.star_outline_rounded,
              size: AgoraTokens.icon15,
              color: i < review.rating ? filled : empty,
            ),
        ],
      ),
    );
  }
}
