// DIRECTION CONTRACT — screen "POS · Order", routed `/cloudehub/order`.
//
// THE DESIGN SPEC DOES NOT COVER THIS SCREEN. `docs/design/SCREEN_SPECS.txt`
// is 29 pages and exactly 26 marketplace screens; there is no till in it. This
// file EXTENDS the design system: measurements from `AgoraTokens`, money
// through the marketplace checkout's `MoneyText` / `latinPrice`, and the
// composition borrowed from screens 2f / 4f — a status ladder, a detail card,
// a line list, one recorded total.
//
// A POS RUNS ON A COUNTER TABLET IN LANDSCAPE. Below
// `AgoraTokens.webBreakpoint` (900) this is one scrolling column. At and above
// it the status and the details sit beside the lines and the total, so a
// barista reading the ticket does not scroll past the money. Branched on this
// screen's own `LayoutBuilder` constraints, not `MediaQuery`.
//
// ── WHAT THIS FILE DID NOT CHANGE ──────────────────────────────────────────
//
//   * It still reads `orderStreamProvider(orderId)` and
//     `storeStreamProvider(storeId)`. Both resolve through `CoffeeShopService`
//     to SUPABASE — `orders` (plus `items_detail` when present, else the
//     `items` jsonb) and `stores`. No Firestore read happens here.
//   * The status ladder maps the same statuses to the same rungs
//     (`preparing` → 2, `ready` → 3, `completed` → 4, everything else → 1) and
//     stamps the same two times: `created_at` against the first rung and
//     `updated_at ?? created_at` against the current one.
//   * "Open in Google Maps" builds the same `maps/search/?api=1&query=` URI.
//
// ── THREE THINGS THIS SCREEN USED TO SAY AND CANNOT SOURCE ─────────────────
//
//   1. "PROMISED TIME". It was `order.createdAt.add(Duration(minutes: 25))` —
//      a constant, presented as a promise to a customer in a box styled like a
//      receipt. Nothing in `orders`, `table_orders` or `stores` records a prep
//      time. Removed. (This is the 1e "fabricated Cairo centre" precedent: a
//      plausible number is the dangerous kind.)
//   2. "RATE THIS ORDER" — five stars, every one of which answered
//      "Ratings will be available soon". There is no review path from a
//      `table_orders` row; `reviews` hangs off stores and marketplace orders.
//      Removed rather than restyled.
//   3. "Add More Items". Tapping it returns to the menu with this order's id,
//      and sending the next cart calls `createOrder` with that id — which
//      upserts `orders.items` and `orders.total_price` from the NEW cart alone,
//      deletes and re-inserts `order_items`, and overwrites the `table_orders`
//      mirror. Round one's lines do not survive. The button now says only what
//      it does — it opens the menu — and the cart screen carries the warning
//      about what sending will do. The defect itself is reported, not patched.
//
// ── MONEY ──────────────────────────────────────────────────────────────────
//
// The bottom figure is `orders.total_price`, and it is labelled as the total
// the order RECORDS rather than as a bare "Total:". It is not always the sum of
// the lines above it: `createOrder` retries the upsert WITHOUT the `items`
// payload when `order_items` is behind RLS, which leaves `total_price` current
// and the rendered lines stale. When the two disagree by more than half a
// piastre this screen says so, because a till that quietly shows two different
// numbers is worse than one that admits it has two.
//
// Status words are the till's own (`posStatus*`), not the marketplace's. The
// old code borrowed them and so printed `ready` as "Confirmed" and `completed`
// as "Delivered" — on an order that is eaten at the table.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../Widgets/adaptive_appbar.dart';
import '../Widgets/design_tokens.dart';
import '../helpers/localization_helper.dart';
import '../helpers/search_text.dart' show latinDigits;
import '../l10n/app_localizations.dart';
import '../ui/checkout/checkout_data.dart' show latinInt;
import '../ui/checkout/widgets/money_text.dart';
import 'cafe/cafe_guest.dart';
import 'models.dart';
import 'pos/pos_table_number.dart';
import 'providers.dart';

class InStoreOrderPage extends ConsumerWidget {
  const InStoreOrderPage({
    super.key,
    required this.orderId,
    required this.storeId,
    required this.tableId,
    this.qrToken,
  });

  final String orderId;
  final String storeId;
  final String tableId;

  /// The table's code from the link (`qr=`). The router does not pass it yet;
  /// until it does, the token remembered for this table is used, so "Order
  /// more" returns to the menu with it.
  final String? qrToken;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;

    if (orderId.trim().isEmpty) {
      return CafeGuestSurface(
          child: Scaffold(
        backgroundColor: cafeGuestPalette.page,
        appBar: AdaptiveAppBar(
          centerTitle: false,
          automaticallyImplyLeading: true,
          title: Text(l.inStoreOrder),
        ),
        body: Center(
          child: _PosEmptyState(
            icon: Icons.receipt_long_outlined,
            title: l.orderInformationIsMissing,
            body: l.posOrderNoIdBody,
            isError: true,
          ),
        ),
      ));
    }

    final orderAsync = ref.watch(orderStreamProvider(orderId));
    final storeAsync = ref.watch(storeStreamProvider(storeId));
    // The router does not pass `qr` here yet, so this page's own URL (the cart
    // puts `qr` in it) backs up the in-memory token across a reload.
    String? linkCode = qrToken;
    if (linkCode == null || linkCode.trim().isEmpty) {
      try {
        linkCode = GoRouterState.of(context).uri.queryParameters['qr'];
      } catch (_) {
        linkCode = null;
      }
    }
    final tableCode = posResolveQrToken(
      ref.watch(posTableQrTokensProvider),
      tableId,
      linkCode,
    );

    return CafeGuestSurface(
      child: LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= AgoraTokens.webBreakpoint;

        return Scaffold(
          backgroundColor: cafeGuestPalette.page,
          appBar: AdaptiveAppBar(
            centerTitle: false,
            automaticallyImplyLeading: true,
            title: _OrderTitle(orderId: orderId, tableId: tableId),
          ),
          body: orderAsync.when(
            data: (order) {
              if (order == null) return _buildEmptyState(context, tableCode);
              return _OrderContent(
                order: order,
                storeId: storeId,
                tableId: tableId,
                qrToken: tableCode,
                store: storeAsync.asData?.value,
                isWide: isWide,
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => Center(
              child: _PosEmptyState(
                icon: Icons.error_outline,
                title: l.couldNotLoadThisOrder,
                body: error.toString(),
                isError: true,
              ),
            ),
          ),
        );
      },
    ));
  }

  Widget _buildEmptyState(BuildContext context, String? tableCode) {
    final l = AppLocalizations.of(context)!;
    return Center(
      child: _PosEmptyState(
        icon: Icons.receipt_long_outlined,
        title: l.thisOrderIsNoLongerAvailable,
        body: l.posOrderGoneBody,
        action: FilledButton(
          onPressed: () =>
              context.go(_menuUri(storeId, tableId, orderId, tableCode)),
          child: Text(l.backToMenu),
        ),
      ),
    );
  }
}

class _OrderContent extends ConsumerWidget {
  const _OrderContent({
    required this.order,
    required this.storeId,
    required this.tableId,
    required this.qrToken,
    required this.store,
    required this.isWide,
  });

  final Order order;
  final String storeId;
  final String tableId;
  final String? qrToken;
  final CoffeeShop? store;
  final bool isWide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final inset =
        isWide ? AgoraTokens.webContentInset : AgoraTokens.mobilePageInset;
    final cancelled = _isCancelled(order.status);
    // Café pass 1 (2026-09-21): once the counter has closed or cancelled the
    // tab, "Open the menu" is gone. It used to stay, carrying this page's
    // order id, and `createOrder`'s guard then opened a NEW tab for the round
    // while the guest believed they were adding to the one the counter had
    // already settled.
    final closed = _isClosed(order.status);

    final statusColumn = <Widget>[
      // Spec §5G: the table number is the first thing on a guest surface, here
      // too — a guest reading the ladder is still reading a tab that belongs
      // to a table, not to them.
      CafeGuestTableBanner(
        tableId: tableId,
        storeName: store?.name.trim() ?? '',
      ),
      const SizedBox(height: AgoraTokens.s16),
      _HeroCard(order: order),
      if (cancelled) ...<Widget>[
        const SizedBox(height: AgoraTokens.s16),
        const _CancelledBanner(),
      ],
      const SizedBox(height: AgoraTokens.s26),
      _SectionHeading(title: l.orderStatus),
      const SizedBox(height: AgoraTokens.s14),
      _StatusTimelineCard(order: order),
      const SizedBox(height: AgoraTokens.s26),
      _SectionHeading(title: l.posOrderDetailsHeading),
      const SizedBox(height: AgoraTokens.s14),
      _OrderDetailsCard(order: order, store: store, tableId: tableId),
    ];

    final itemsColumn = <Widget>[
      _SectionHeading(title: l.posOrderItemsHeading),
      const SizedBox(height: AgoraTokens.s14),
      _OrderItemsCard(order: order),
      const SizedBox(height: AgoraTokens.s14),
      // Spec §2: money is cash at the counter, on every guest surface. It sits
      // under the recorded total, which is the figure the counter will ask for.
      const CafeGuestCashLine(),
      const SizedBox(height: AgoraTokens.s22),
      if (closed)
        // Said once, plainly, in place of the button.
        _TabClosedNote(cancelled: cancelled)
      else
      SizedBox(
        height: AgoraTokens.primaryButtonMax,
        child: FilledButton.icon(
          onPressed: () =>
              context.go(_menuUri(storeId, tableId, order.id, qrToken)),
          icon: const Icon(Icons.restaurant_menu),
          label: Text(
            l.posOrderOpenMenu,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          style: FilledButton.styleFrom(
            backgroundColor: cafeGuestPalette.accent,
            foregroundColor: cafeGuestPalette.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AgoraTokens.r14),
            ),
          ),
        ),
      ),
    ];

    if (!isWide) {
      return ListView(
        padding: EdgeInsetsDirectional.fromSTEB(
          inset,
          AgoraTokens.s16,
          inset,
          AgoraTokens.s26,
        ),
        children: <Widget>[
          ...statusColumn,
          const SizedBox(height: AgoraTokens.s26),
          ...itemsColumn,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          child: ListView(
            padding: EdgeInsetsDirectional.fromSTEB(
              inset,
              AgoraTokens.s16,
              inset,
              AgoraTokens.s26,
            ),
            children: statusColumn,
          ),
        ),
        Container(
          width: AgoraTokens.webSideColumn400,
          decoration: BoxDecoration(
            border: BorderDirectional(
              start: BorderSide(color: cafeGuestPalette.hairline()),
            ),
          ),
          child: ListView(
            padding: const EdgeInsetsDirectional.all(
              AgoraTokens.webContentInset,
            ),
            children: itemsColumn,
          ),
        ),
      ],
    );
  }
}

/// "Order #1a2b3c4d" over "Table 4".
class _OrderTitle extends ConsumerWidget {
  const _OrderTitle({required this.orderId, required this.tableId});

  final String orderId;
  final String tableId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final tableLabel = posTableLabel(ref, l, tableId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          orderId.trim().isEmpty
              ? l.inStoreOrder
              : l.orderLabelWithNumber(_shortOrderId(orderId)),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref
              .localizedStyle(AgoraTokens.title17)
              .copyWith(color: cafeGuestPalette.ink),
        ),
        if (tableLabel.isNotEmpty)
          Text(
            tableLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.label115)
                .copyWith(color: cafeGuestPalette.inkMuted),
          ),
      ],
    );
  }
}

/// Where the tab has got to, when it was placed, and who it is for.
///
/// The store and the table live in [CafeGuestTableBanner] above this card
/// since 2026-09-20; repeating them here would be two table numbers on the
/// one surface whose whole job is to carry exactly one.
class _HeroCard extends ConsumerWidget {
  const _HeroCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final customer = order.customerName?.trim() ?? '';

    return _PosPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // The table and the shop moved to `CafeGuestTableBanner` above, so
          // they are not repeated here: one table number on a guest surface,
          // and it is the largest thing on the screen.
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              _StatusChip(status: order.status),
            ],
          ),
          const SizedBox(height: AgoraTokens.s14),
          Text(
            // Placed at — a real timestamp on the row, not a promise about the
            // future. Formatted through `MaterialLocalizations`, which the
            // Material delegates have already loaded for both locales, so it
            // cannot drift from the locale this tree is rendering in.
            // (`DateFormat('…', 'ar')` would also work — the Material delegate
            // initialises date symbols per locale — contrary to an earlier
            // comment here; `MaterialLocalizations` is simply the closer
            // source.)
            l.posOrderPlacedAt(_placedStamp(context, order.createdAt)),
            style: ref
                .localizedStyle(AgoraTokens.label115)
                .copyWith(color: cafeGuestPalette.inkMuted),
          ),
          if (customer.isNotEmpty) ...<Widget>[
            const SizedBox(height: AgoraTokens.s10),
            Text(
              customer,
              style: ref
                  .localizedStyle(AgoraTokens.title135)
                  .copyWith(color: cafeGuestPalette.ink),
            ),
          ],
        ],
      ),
    );
  }
}

class _CancelledBanner extends ConsumerWidget {
  const _CancelledBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
      decoration: BoxDecoration(
        color: cafeGuestPalette.fill.withOpacity(0.45),
        borderRadius: BorderRadius.circular(AgoraTokens.r14),
        border: Border.all(color: cafeGuestPalette.alarm.withOpacity(0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.error_outline,
            size: AgoraTokens.icon20,
            color: cafeGuestPalette.alarm,
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Text(
              l.posOrderCancelledBanner,
              style: ref
                  .localizedStyle(AgoraTokens.label125)
                  .copyWith(color: cafeGuestPalette.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// "This tab is closed", where "Open the menu" was (café pass 1). The way to
/// order again is the table's code, which starts a new tab — so that is what
/// it says, rather than offering a button that would quietly do the same.
class _TabClosedNote extends ConsumerWidget {
  const _TabClosedNote({required this.cancelled});

  final bool cancelled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
      decoration: BoxDecoration(
        color: cafeGuestPalette.fill.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(AgoraTokens.r14),
        border: Border.all(color: cafeGuestPalette.hairline()),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            cancelled ? Icons.block : Icons.check_circle_outline,
            size: AgoraTokens.icon20,
            color: cafeGuestPalette.inkMuted,
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  l.posOrderTabClosedTitle,
                  style: ref
                      .localizedStyle(AgoraTokens.title135)
                      .copyWith(color: cafeGuestPalette.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  l.posOrderTabClosedBody,
                  style: ref
                      .localizedStyle(AgoraTokens.label125)
                      .copyWith(color: cafeGuestPalette.inkMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusTimelineCard extends ConsumerWidget {
  const _StatusTimelineCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final stages = _timelineStages(l);
    // −1 for a cancelled order: it did not reach a rung, it left the ladder.
    // The old code returned 1, so a cancelled order rendered "Order Received"
    // as its live stage beside a banner saying it had been cancelled.
    final activeIndex = _stageIndex(order.status);
    final doneAll = order.status.trim().toLowerCase() == 'completed';

    return _PosPanel(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (int i = 0; i < stages.length; i++)
            _TimelineStageTile(
              label: stages[i],
              timeLabel: _stageTimeLabel(context, order, i, activeIndex),
              isComplete:
                  activeIndex >= 0 && (i < activeIndex || (doneAll && i == activeIndex)),
              isCurrent: activeIndex >= 0 && !doneAll && i == activeIndex,
              isLast: i == stages.length - 1,
            ),
        ],
      ),
    );
  }
}

class _OrderDetailsCard extends ConsumerWidget {
  const _OrderDetailsCard({
    required this.order,
    required this.store,
    required this.tableId,
  });

  final Order order;
  final CoffeeShop? store;
  final String tableId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final storeName = store?.name.trim() ?? '';
    final address = store?.address?.trim() ?? '';
    final waiter = order.waiterName?.trim() ?? '';
    final notes = order.notes?.trim() ?? '';
    // NO TABLE ROW. `CafeGuestTableBanner` carries the table number at the top
    // of this screen since 2026-09-20, and the app bar carries it again while
    // the page scrolls; a third copy in a detail list is repetition, not
    // detail. (It used to live here because the hero's pill was the only
    // other place it appeared. Known issue 23's fix — look the number up
    // rather than cut it out of the label — now lives in the banner.)
    final rows = <Widget>[
      if (storeName.isNotEmpty)
        _DetailRow(label: l.posOrderBranch, value: storeName),
      _DetailRow(label: l.posOrderType, value: l.posEatIn),
      _DetailRow(label: l.orderStatus, value: _statusText(l, order.status)),
      if (waiter.isNotEmpty)
        _DetailRow(label: l.posOrderWaiter, value: waiter),
    ];

    return _PosPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < rows.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: AgoraTokens.s14),
            rows[i],
          ],
          if (address.isNotEmpty) ...<Widget>[
            const SizedBox(height: AgoraTokens.s16),
            SizedBox(
              height: AgoraTokens.secondaryButtonMax,
              child: OutlinedButton.icon(
                onPressed: () => _openStoreInGoogleMaps(context, store),
                icon: const Icon(Icons.map_outlined, size: AgoraTokens.icon18),
                label: Text(
                  l.posOrderOpenInMaps,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: cafeGuestPalette.ink,
                  side: BorderSide(color: cafeGuestPalette.hairline()),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AgoraTokens.r14),
                  ),
                ),
              ),
            ),
          ],
          if (notes.isNotEmpty) ...<Widget>[
            const SizedBox(height: AgoraTokens.s16),
            Text(
              ref.eyebrow(l.notes),
              style: ref
                  .localizedStyle(AgoraTokens.eyebrow11)
                  .copyWith(color: cafeGuestPalette.inkMuted),
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
              decoration: BoxDecoration(
                color: cafeGuestPalette.fill.withOpacity(0.32),
                borderRadius: BorderRadius.circular(AgoraTokens.r12),
              ),
              child: Text(
                notes,
                style: ref
                    .localizedStyle(AgoraTokens.body135)
                    .copyWith(color: cafeGuestPalette.ink),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OrderItemsCard extends ConsumerWidget {
  const _OrderItemsCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;

    final lineSum =
        order.items.fold<double>(0, (sum, item) => sum + item.total);
    // Half a piastre. Two doubles that came from the same arithmetic will not
    // differ by this much; a stale `items` payload will.
    final mismatched = order.items.isNotEmpty &&
        (lineSum - order.total).abs() > 0.005;

    return _PosPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  ref.eyebrow(l.posOrderItemsColumn),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.eyebrow11)
                      .copyWith(color: cafeGuestPalette.inkMuted),
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              Text(
                ref.eyebrow(l.price),
                style: ref
                    .localizedStyle(AgoraTokens.eyebrow11)
                    .copyWith(color: cafeGuestPalette.inkMuted),
              ),
            ],
          ),
          const SizedBox(height: AgoraTokens.s14),
          if (order.items.isEmpty)
            Text(
              l.posOrderNoLines,
              style: ref
                  .localizedStyle(AgoraTokens.body135)
                  .copyWith(color: cafeGuestPalette.inkMuted),
            ),
          for (var i = 0; i < order.items.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: AgoraTokens.s14),
            _OrderItemRow(item: order.items[i]),
          ],
          const SizedBox(height: AgoraTokens.s16),
          Divider(
            height: AgoraTokens.hairlineWidth,
            thickness: AgoraTokens.hairlineWidth,
            color: cafeGuestPalette.hairline(),
          ),
          const SizedBox(height: AgoraTokens.s16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text(
                  l.posOrderRecordedTotal,
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: cafeGuestPalette.ink),
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 170),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: MoneyText(
                    // `orders.total_price`, verbatim. Not recomputed from the
                    // lines — this is the figure the row holds and the store
                    // will read.
                    amount: order.total,
                    numeralStyle: AgoraTokens.numeral24,
                    color: cafeGuestPalette.ink,
                  ),
                ),
              ),
            ],
          ),
          if (mismatched) ...<Widget>[
            const SizedBox(height: AgoraTokens.s10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.warning_amber_rounded,
                  size: AgoraTokens.icon15,
                  color: cafeGuestPalette.alarm,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l.posOrderTotalMismatch,
                    style: ref
                        .localizedStyle(AgoraTokens.label115)
                        .copyWith(color: cafeGuestPalette.alarm),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _OrderItemRow extends ConsumerWidget {
  const _OrderItemRow({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final extras = _posCustomizationLine(item.customizations);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                item.name.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.title135)
                    .copyWith(color: cafeGuestPalette.ink),
              ),
              if (extras != null) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  extras,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.label115)
                      .copyWith(color: cafeGuestPalette.inkMuted),
                ),
              ],
              const SizedBox(height: 2),
              Text(
                l.checkoutLineQuantity(latinInt(item.quantity)),
                textDirection: TextDirection.ltr,
                style: AgoraTokens.numerals(AgoraTokens.label12)
                    .copyWith(color: cafeGuestPalette.inkMuted),
              ),
            ],
          ),
        ),
        const SizedBox(width: AgoraTokens.s10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 130),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerEnd,
            child: MoneyText(
              amount: item.total,
              numeralStyle: AgoraTokens.numeral17,
              currencyStyle: AgoraTokens.label115.copyWith(fontSize: 10),
              color: cafeGuestPalette.priceInk,
            ),
          ),
        ),
      ],
    );
  }
}

class _TimelineStageTile extends ConsumerWidget {
  const _TimelineStageTile({
    required this.label,
    required this.timeLabel,
    required this.isComplete,
    required this.isCurrent,
    required this.isLast,
  });

  final String label;
  final String timeLabel;
  final bool isComplete;
  final bool isCurrent;
  final bool isLast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = cafeGuestPalette.priceInk;
    final lineColor = (isComplete || isCurrent)
        ? active.withOpacity(0.35)
        : cafeGuestPalette.hairline();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          // Wide enough for "10:45 PM" in either script at the label style.
          width: 62,
          child: Text(
            timeLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.start,
            style: AgoraTokens.numerals(AgoraTokens.label115)
                .copyWith(color: cafeGuestPalette.inkMuted),
          ),
        ),
        const SizedBox(width: AgoraTokens.s10),
        SizedBox(
          width: 18,
          child: Column(
            children: <Widget>[
              Container(
                width: AgoraTokens.checkBadge22 - 6,
                height: AgoraTokens.checkBadge22 - 6,
                decoration: BoxDecoration(
                  color: isComplete
                      ? active
                      : isCurrent
                          ? active.withOpacity(0.18)
                          : cafeGuestPalette.card,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isCurrent || isComplete
                        ? active
                        : cafeGuestPalette.hairline(),
                    width: 1.5,
                  ),
                ),
                child: isComplete
                    ? Icon(
                        Icons.check,
                        size: 11,
                        color: cafeGuestPalette.card,
                      )
                    : null,
              ),
              if (!isLast)
                Container(
                  width: AgoraTokens.timelineConnector,
                  height: 34,
                  margin: const EdgeInsetsDirectional.symmetric(vertical: 4),
                  color: lineColor,
                ),
            ],
          ),
        ),
        const SizedBox(width: AgoraTokens.s14),
        Expanded(
          child: Padding(
            padding: const EdgeInsetsDirectional.only(bottom: AgoraTokens.s10),
            child: Text(
              label,
              style: ref.localizedStyle(AgoraTokens.title135).copyWith(
                    color: isComplete || isCurrent
                        ? cafeGuestPalette.ink
                        : cafeGuestPalette.inkMuted.withOpacity(0.7),
                  ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends ConsumerWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Text(
            ref.eyebrow(label),
            style: ref
                .localizedStyle(AgoraTokens.eyebrow11)
                .copyWith(color: cafeGuestPalette.inkMuted),
          ),
        ),
        const SizedBox(width: AgoraTokens.s10),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: ref
                .localizedStyle(AgoraTokens.title135)
                .copyWith(color: cafeGuestPalette.ink),
          ),
        ),
      ],
    );
  }
}

class _SectionHeading extends ConsumerWidget {
  const _SectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Text(
      ref.eyebrow(title),
      style: ref.localizedStyle(AgoraTokens.title17).copyWith(
            color: cafeGuestPalette.ink,
          ),
    );
  }
}

enum _PillTone { neutral, accent }

class _Pill extends ConsumerWidget {
  const _Pill({required this.label, required this.tone});

  final String label;
  final _PillTone tone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filled = tone == _PillTone.accent;

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.statusPillPadH,
        vertical: AgoraTokens.statusPillPadV,
      ),
      decoration: BoxDecoration(
        color: filled ? cafeGuestPalette.accent : cafeGuestPalette.fill.withOpacity(0.4),
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
      ),
      child: Text(
        label,
        style: ref.localizedStyle(AgoraTokens.label125).copyWith(
              color: filled ? cafeGuestPalette.card : cafeGuestPalette.ink,
            ),
      ),
    );
  }
}

/// Where the order has got to.
///
/// "Ready" is the one a counter has to spot across a room, so it is the one
/// that gets a filled chip. Every other live status is an outline, cancelled is
/// the theme's error and a finished order is muted. No new colour role is
/// invented for this screen — reusing `movementUp` would make "ready to
/// collect" read as "this store climbed the ranking".
class _StatusChip extends ConsumerWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final normalized = status.trim().toLowerCase();
    final label = _statusText(l, status);

    if (normalized == 'ready') {
      return _Pill(label: label, tone: _PillTone.accent);
    }

    final Color tone = normalized == 'cancelled'
        ? cafeGuestPalette.alarm
        : normalized == 'completed'
            ? cafeGuestPalette.inkMuted
            : cafeGuestPalette.priceInk;

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.statusPillPadH,
        vertical: AgoraTokens.statusPillPadV,
      ),
      decoration: BoxDecoration(
        color: tone.withOpacity(0.12),
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
        border: Border.all(color: tone.withOpacity(0.32)),
      ),
      child: Text(
        label,
        style: ref.localizedStyle(AgoraTokens.label125).copyWith(color: tone),
      ),
    );
  }
}

// ── Shared POS presentation ─────────────────────────────────────────────────
// File-local on purpose — see the note in `In_store_cart.dart`.

class _PosPanel extends StatelessWidget {
  const _PosPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s16),
      decoration: BoxDecoration(
        color: cafeGuestPalette.card,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(color: cafeGuestPalette.hairline()),
      ),
      child: child,
    );
  }
}

class _PosEmptyState extends ConsumerWidget {
  const _PosEmptyState({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.isError = false,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;
  final bool isError;

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 56,
              color: isError ? cafeGuestPalette.alarm : cafeGuestPalette.inkMuted,
            ),
            const SizedBox(height: AgoraTokens.s16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.title17)
                  .copyWith(color: cafeGuestPalette.ink),
            ),
            const SizedBox(height: AgoraTokens.s10),
            Text(
              body,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.body135)
                  .copyWith(color: cafeGuestPalette.inkMuted),
            ),
            if (action != null) ...<Widget>[
              const SizedBox(height: AgoraTokens.s22),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

// ── Plain functions ─────────────────────────────────────────────────────────

String _menuUri(
  String storeId,
  String tableId,
  String orderId, [
  String? qrToken,
]) =>
    Uri(
      path: '/cloudehub/menu',
      queryParameters: {
        'storeId': storeId,
        'tableId': tableId,
        'orderId': orderId,
        // The menu route reads `qr`: the table's code rides back for round 2.
        if (qrToken != null && qrToken.trim().isNotEmpty) 'qr': qrToken.trim(),
      },
    ).toString();

/// "Wed, Sep 12 · 4:05 PM", in the reader's language — and in WESTERN DIGITS.
///
/// intl's `ar` DATE symbols are Arabic-Indic, so `MaterialLocalizations` hands
/// back "١٢ سبتمبر" here where `NumberFormat` would have given Western digits
/// (CLAUDE.md, Digits). Spec §I keeps every figure on a café surface Western,
/// and the staff side already does it — `cafeClockTime` / `cafeFullDate` both
/// fold through [latinDigits]. This is the guest side of the same rule.
String _placedStamp(BuildContext context, DateTime at) {
  final material = MaterialLocalizations.of(context);
  final local = at.toLocal();
  return latinDigits(
    '${material.formatMediumDate(local)} · '
    '${material.formatTimeOfDay(TimeOfDay.fromDateTime(local))}',
  );
}

/// A clock value alone, in the reader's language, Western digits (as above).
String _clock(BuildContext context, DateTime at) => latinDigits(
      MaterialLocalizations.of(context)
          .formatTimeOfDay(TimeOfDay.fromDateTime(at.toLocal())),
    );

Future<void> _openStoreInGoogleMaps(
  BuildContext context,
  CoffeeShop? store,
) async {
  final l = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  final address = store?.address?.trim();
  if (address == null || address.isEmpty) {
    messenger.showSnackBar(
      SnackBar(content: Text(l.posOrderMapsNoAddress)),
    );
    return;
  }

  final uri = Uri.https(
    'www.google.com',
    '/maps/search/',
    {'api': '1', 'query': address},
  );

  final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!launched) {
    messenger.showSnackBar(
      SnackBar(content: Text(l.posOrderMapsFailed)),
    );
  }
}

List<String> _timelineStages(AppLocalizations l) => <String>[
      l.posOrderStageSent,
      l.posOrderStageReceived,
      l.posOrderStagePreparing,
      l.posOrderStageReady,
      l.posOrderStageCollected,
    ];

/// The rung this status sits on, or −1 when the order left the ladder.
///
/// Same mapping as before for every live status; the change is that
/// `cancelled` no longer answers 1.
int _stageIndex(String status) {
  switch (status.trim().toLowerCase()) {
    case 'preparing':
      return 2;
    case 'ready':
      return 3;
    case 'completed':
      return 4;
    case 'cancelled':
      return -1;
    case 'pending':
    case 'confirmed':
    default:
      return 1;
  }
}

String _stageTimeLabel(
  BuildContext context,
  Order order,
  int stageIndex,
  int activeIndex,
) {
  if (stageIndex == 0) return _clock(context, order.createdAt);
  if (activeIndex >= 0 && stageIndex == activeIndex) {
    return _clock(context, order.updatedAt ?? order.createdAt);
  }
  return '';
}

bool _isCancelled(String status) => status.trim().toLowerCase() == 'cancelled';

/// The tab is over: the counter closed it, or it was cancelled. The service
/// already folds `delivered` into `completed`.
bool _isClosed(String status) {
  final value = status.trim().toLowerCase();
  return value == 'completed' || value == 'cancelled';
}

/// The till's own status words.
///
/// `CoffeeShopService._normalizeStatus` emits exactly these six. The screen
/// used to borrow the marketplace's delivery vocabulary for them, so `ready`
/// printed as "Confirmed" and `completed` as "Delivered" — on an order eaten at
/// the table.
String _statusText(AppLocalizations l, String status) {
  switch (status.trim().toLowerCase()) {
    case 'preparing':
      return l.posStatusPreparing;
    case 'ready':
      return l.posStatusReady;
    case 'completed':
      return l.posStatusCompleted;
    case 'cancelled':
      return l.cancelled;
    case 'confirmed':
      return l.posStatusReceived;
    case 'pending':
    default:
      return l.posStatusPending;
  }
}

String _shortOrderId(String orderId) =>
    orderId.length > 8 ? orderId.substring(0, 8) : orderId;

// The table's number is `pos/pos_table_number.dart`'s `posTableNumber` /
// `posTableLabel` now, looked up from `tables.id` instead of guessed from
// the id's shape.

/// "Large · Almond", or null when nothing was chosen.
String? _posCustomizationLine(Map<String, String>? customizations) {
  if (customizations == null || customizations.isEmpty) return null;
  final parts = customizations.values
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toList();
  if (parts.isEmpty) return null;
  return parts.join(' · ');
}
