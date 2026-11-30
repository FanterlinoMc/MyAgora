// The fulfilment ladder a store owner can walk an order along.
//
// Shared by screen 3c's order queue and the store-facing `/OrderDetail` page so
// the two surfaces cannot disagree about which step comes next, what the step
// is called, or what the shopper is told when it is taken.
//
// HONESTY — what this file refuses to do:
//   · It never invents a status. The vocabulary is exactly the one
//     `orders.status` documents — pending · confirmed · preparing ·
//     out_for_delivery · delivered · cancelled. The POS also writes `ready`
//     and `completed`, and `orders.dart` falls back to `processing`; for any
//     status outside the documented ladder this file offers **no** next step
//     and the surface shows the stored status, read-only. Guessing the step
//     after a word we did not write is exactly the mistake the house rule
//     exists to stop.
//   · It never offers `out_for_delivery` without positive evidence that the
//     order is a delivery. `order_type` is read three ways rather than two:
//     `'delivery'` is a delivery, `'in_store'`/`'pickup'` is a collection, and
//     anything else — including the `''` a legacy row carries — is
//     *unrecorded*. An unrecorded order gets the ladder both kinds share and
//     the neutral "Delivered" wording; a pickup order is never offered a van.
//   · It never shows a control that cannot write. Every surface gates the
//     ladder on the signed-in account owning the order's store, because
//     `orders_user_access` is `FOR ALL` over `user_id OR store owner` — a
//     shopper reaching this page from the status notification could otherwise
//     mark their own order delivered.
//   · It owns no money. Both surfaces read the goods, the fee and the grand
//     total off `ShopperOrder` — the same object screen 2f shows the shopper —
//     so the store and the shopper cannot be looking at two different totals
//     for one order, and "was a fee recorded?" is asked in exactly one place.
//
// The ladder is deliberately one step at a time. Each rung is a real event a
// human observed; a menu that let an owner jump from "confirmed" to
// "delivered" would be a menu for backfilling a story rather than reporting
// one.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/notification_provider.dart';
import '../../../providers/repository_providers.dart';
import '../../pages/User/orders_data.dart' show settledOrderStatuses;
import '../../pages/User/orders_sections.dart' show orderStatusLabel;
import 'dashboard_data.dart' show dashboardOrdersProvider;

/// The statuses this file knows how to advance, spelled out rather than
/// interpolated so a grep for any one of them finds its every use.
const String orderStatusPending = 'pending';
const String orderStatusConfirmed = 'confirmed';
const String orderStatusPreparing = 'preparing';
const String orderStatusOutForDelivery = 'out_for_delivery';
const String orderStatusDelivered = 'delivered';
const String orderStatusCancelled = 'cancelled';

/// How the order reaches the shopper, as the row actually records it.
///
/// [unrecorded] is a real third case, not a tidy default: the checkout RPCs
/// write `'delivery'` or `'in_store'`, but legacy rows carry `''` and the POS
/// vocabulary is its own. Collapsing it into either of the other two would
/// either offer a van to a collection or deny one to a delivery.
enum OrderFulfilmentType { delivery, pickup, unrecorded }

/// Reads [OrderFulfilmentType] off a raw `orders` row.
OrderFulfilmentType orderFulfilmentTypeOf(Map<String, dynamic> row) {
  final type = (row['order_type'] ?? '').toString().trim().toLowerCase();
  if (type == 'delivery') return OrderFulfilmentType.delivery;
  if (type == 'in_store' || type == 'pickup') return OrderFulfilmentType.pickup;
  return OrderFulfilmentType.unrecorded;
}

/// The one step this order can take next, or `null` when there is none.
///
/// Every step offered here is one `marketplace_set_order_status` accepts
/// (20260912_order_status_ladder.sql:78-295, the only migration that defines
/// it). The function ranks a status with `order_status_rank` (`:59-72`:
/// pending 0, confirmed 1, preparing 2, out_for_delivery 3, delivered 4, any
/// other word NULL), refuses any change to a delivered or cancelled order
/// (`:193-205`), and refuses a forward move from a NULL rank or to a rank not
/// above the current one (`:238-250`). So:
///   · pending → confirmed, confirmed → preparing, and preparing → delivered
///     (2 → 4, a forward jump it allows). For a delivery that last button is
///     "Hand to courier" (CTO, 2026-11-30: "make the delivery process simple
///     cause there is a whole delivery app for agents"; 2026-12-01: "mark
///     delivered at handoff"), so the store's work and the order both end at
///     the hand-off. A row already at out_for_delivery gets the same step;
///   · `shipped` ranks NULL, so the server refuses every move from it
///     (`invalid_transition`). It was offered "Delivered" until 2026-09-16;
///     now it is shown read-only, like `ready`, `completed`, `processing` and
///     every other word outside the ladder;
///   · `''` is a literal empty string, never a missing status:
///     `orders.status` is `NOT NULL DEFAULT 'pending'`
///     (20260314_init_schema.sql:177), so the server's COALESCE never turns
///     it into `pending`. It ranks NULL and is refused, so nothing is offered.
///
/// The server also allows longer forward jumps; this ladder offers one step.
String? storeOrderNextStatus(String status, OrderFulfilmentType type) {
  switch (status) {
    case orderStatusPending:
      return orderStatusConfirmed;
    case orderStatusConfirmed:
      return orderStatusPreparing;
    case orderStatusPreparing:
    case orderStatusOutForDelivery:
      // CTO, 2026-12-01: "mark delivered at handoff". A delivery's
      // "Hand to courier" writes delivered (2 → 4, a forward jump the server
      // allows), so the order is done for the shopper (Completed, review
      // offered) and leaves the store's open count. Rows already sitting at
      // out_for_delivery get the same hand-off, so none is stranded.
      return orderStatusDelivered;
    default:
      // shipped · delivered · completed · cancelled · refunded · returned,
      // a literal '', and every status this file did not write. The server
      // accepts no move from any of them, so none is offered.
      return null;
  }
}

/// True when a delivery has been handed to the courier, so the store has no
/// step left and the courier app takes it to delivered (CTO, 2026-11-30).
/// `shipped`, which older rows carry, counts as the hand-off too; it was never
/// offered a step (the server ranks it NULL), so this only changes the note.
bool storeOrderHandedToCourier(String status, OrderFulfilmentType type) =>
    type == OrderFulfilmentType.delivery &&
    (status == orderStatusOutForDelivery || status == 'shipped');

/// True when the order can still be called off — before it has left the store.
///
/// The rule is the server's, not this file's: `marketplace_set_order_status`
/// refuses `cancelled` once `order_status_rank` of the current status is above
/// `preparing`, or is NULL (20260912_order_status_ladder.sql:207-221), and on
/// a delivered or cancelled order (`:193-205`). So `out_for_delivery`,
/// `shipped` and a literal `''` (rank NULL; see [storeOrderNextStatus]) are
/// not offered: the button would only ever come back as "could not update". A
/// failed doorstep delivery is not something this ladder can record today.
bool storeOrderCanCancel(String status) {
  switch (status) {
    case orderStatusPending:
    case orderStatusConfirmed:
    case orderStatusPreparing:
      return true;
    default:
      return false;
  }
}

/// Every status the owner may write from [status], advance first, cancel last.
List<String> storeOrderTransitions(String status, OrderFulfilmentType type) {
  final next = storeOrderNextStatus(status, type);
  return <String>[
    if (next != null) next,
    if (storeOrderCanCancel(status)) orderStatusCancelled,
  ];
}

/// The status as the *store* reads it.
///
/// Delegates to screen 2f's `orderStatusLabel` — one vocabulary, one owner —
/// and overrides it in the single place the shopper's wording is wrong for a
/// collection: a pickup order that reached `delivered` was collected, not
/// delivered. `ordersStagePickedUp` is the word 2f's own pickup track uses.
String storeOrderStatusLabel(
  AppLocalizations l10n,
  String status,
  OrderFulfilmentType type,
) {
  if (type == OrderFulfilmentType.pickup &&
      (status == orderStatusDelivered || status == 'completed')) {
    return l10n.ordersStagePickedUp;
  }
  return orderStatusLabel(l10n, status);
}

/// What the button that writes [status] says.
String storeOrderActionLabel(
  AppLocalizations l10n,
  String status,
  OrderFulfilmentType type,
) {
  switch (status) {
    case orderStatusConfirmed:
      return l10n.storeOrderMarkConfirmed;
    case orderStatusPreparing:
      return l10n.storeOrderMarkPreparing;
    case orderStatusOutForDelivery:
      // Only a delivery is offered this rung, and for the store it is the
      // hand-off, its last step (CTO, 2026-11-30).
      return l10n.orderHandToCourier;
    case orderStatusDelivered:
      switch (type) {
        case OrderFulfilmentType.pickup:
          return l10n.storeOrderMarkCollected;
        case OrderFulfilmentType.delivery:
          // The hand-off is the delivery's last store step (CTO, 2026-12-01).
          return l10n.orderHandToCourier;
        case OrderFulfilmentType.unrecorded:
          return l10n.storeOrderMarkDelivered;
      }
    case orderStatusCancelled:
      return l10n.storeOrderCancelAction;
    default:
      return storeOrderStatusLabel(l10n, status, type);
  }
}

// ── Writing the change ──────────────────────────────────────────────────────

/// Everything the ladder needs about one order, pulled off the raw row once.
class StoreOrderTarget {
  final String orderId;
  final String storeId;

  /// `orders.user_id` — the shopper to notify. `''` when the row has none, and
  /// the notification is then skipped rather than sent to nobody.
  final String customerId;

  /// `order_number` verbatim, which is what the notification quotes back.
  final String reference;

  final String status;
  final OrderFulfilmentType type;

  const StoreOrderTarget({
    required this.orderId,
    required this.storeId,
    required this.customerId,
    required this.reference,
    required this.status,
    required this.type,
  });

  factory StoreOrderTarget.fromRow(Map<String, dynamic> row) {
    String field(String key) => (row[key] ?? '').toString().trim();
    return StoreOrderTarget(
      orderId: field('id'),
      storeId: field('store_id'),
      customerId: field('user_id'),
      reference: field('order_number'),
      status: (row['status'] ?? row['orderStatus'] ?? '')
          .toString()
          .trim()
          .toLowerCase(),
      type: orderFulfilmentTypeOf(row),
    );
  }

  List<String> get transitions => storeOrderTransitions(status, type);
}

/// Writes [status] onto the order, refreshes what reads it, and tells the
/// shopper.
///
/// The write goes through `OrderRepository.setOrderStatus`, which prefers the
/// `marketplace_set_order_status` RPC and falls back to a direct update when
/// that function is not deployed — so this works whether or not the migration
/// has been applied.
///
/// The notification is deliberately *after* the invalidations and inside its
/// own guard: `marketplace_create_notification` permits a store owner to write
/// an `orderstatusupdate` row for the order's own customer, but a failure
/// there must not be reported as a failed status change or leave the queue
/// showing the old word.
///
/// WHY THIS CLIENT-SIDE WRITE IS STILL HERE (2026-09-24).
/// `20260924_notify_customer_on_order_status.sql` (written, **not applied**)
/// adds an AFTER UPDATE trigger on `orders` that writes the same notification
/// inside the status change itself, for every writer — this screen, the café
/// till's `pos_set_order_status`, `pos_close_tab` / `pos_cancel_tab`, the
/// dashboard, a hand fix. Once it is applied, both writers run and the shopper
/// sees **two** rows for one change: the trigger fires inside the UPDATE, so it
/// always writes first, and its random id cannot collide with the id this path
/// derives from `<orderId>_<status>`, so its own 2-minute dedupe window (which
/// only covers the opposite ordering) cannot suppress the second row.
///
/// That double is not fixed here, because this session cannot honestly tell
/// whether the trigger exists:
///   · **Reading the trigger's row is impossible.** `notifications` carries
///     `notifications_own`, `FOR ALL USING (auth.uid() = user_id)`
///     (20260314_init_schema.sql:584). The owner standing at this screen is not
///     the order's customer, so a probe for a row with
///     `data.source = 'orders_status_trigger'` returns nothing whether or not
///     the trigger wrote one — it would answer "not applied" forever, making
///     the double permanent instead of preserving today's behaviour.
///   · **Probing the function is not honest either.** `EXECUTE` on
///     `notify_customer_on_order_status()` is revoked from `authenticated` and
///     it returns `trigger`, so what PostgREST answers for it is a guess.
///   · **A hand-flipped "the trigger is applied" constant was rejected.** It
///     fails to *no* notification at all whenever a build ships before the
///     migration is applied, and silence is invisible; a double is not. The
///     rule for this path is that the failure mode may be two notifications,
///     never none.
///   · **Writing before the status change was rejected too.** It would fit the
///     trigger's dedupe window, but it tells the shopper about a change that
///     may then fail to commit, and RLS leaves no way to take it back.
///
/// So the collapse has to happen in the database or on the reader's side, and
/// this block may be deleted only once one of those is live (reports/commerce.md
/// and reports/backend.md, 2026-09-24): backend's proposed dedupe arm inside
/// `marketplace_create_notification`, which would return the trigger's row
/// instead of inserting a near-duplicate, or messaging deduping the shopper's
/// list on (type family, `data.order_id`, `data.status`) — `_dedupeRaw` /
/// `_dedupeModels` key on `id` alone today, so they collapse nothing. Either
/// one also covers app builds already in the field, which no edit here can.
///
/// Returns true when the status was written.
Future<bool> applyStoreOrderStatus({
  required BuildContext context,
  required WidgetRef ref,
  required StoreOrderTarget target,
  required String status,
}) async {
  if (target.orderId.isEmpty) return false;

  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);

  if (status == orderStatusCancelled) {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _CancelOrderDialog(),
    );
    if (confirmed != true) return false;
  }

  try {
    final result = await ref.read(orderRepositoryProvider).setOrderStatus(
          orderId: target.orderId,
          status: status,
        );
    if (!result.success) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.storeOrderStatusFailed)),
      );
      return false;
    }
  } catch (_) {
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.storeOrderStatusFailed)),
    );
    return false;
  }

  // The store queue is a realtime stream and the shopper's list is another, so
  // both normally carry the new status by themselves; invalidating covers a
  // session whose realtime channel has dropped. `orderDetailProvider` is a
  // one-shot future and has no choice but to be told.
  if (target.storeId.isNotEmpty) {
    ref.invalidate(dashboardOrdersProvider(target.storeId));
  }
  ref.invalidate(orderDetailProvider(target.orderId));
  ref.invalidate(getStoreOrders);

  messenger.showSnackBar(
    SnackBar(content: Text(l10n.storeOrderStatusUpdated)),
  );

  // The customer's notification. Today this is the only writer; once
  // 20260924_notify_customer_on_order_status.sql is applied it is the second of
  // two, and deleting it needs the database- or read-side collapse the doc
  // comment above names. It stays until then, because the alternative failure
  // mode is no notification at all.
  if (target.customerId.isNotEmpty) {
    try {
      await ref
          .read(notificationActionsProvider)
          .sendOrderStatusUpdateNotification(
            customerId: target.customerId,
            // Legacy rows carry no `order_number`; the id is then the only
            // handle the notification can quote, and an empty one would read
            // as "Order  update".
            orderNumber:
                target.reference.isNotEmpty ? target.reference : target.orderId,
            status: status,
            orderId: target.orderId,
            // `data.store_id` is what messaging routes and groups on. The
            // repository does NOT resolve a name from it, so a client-written
            // row still carries no `store_name` and its body degrades to the
            // order reference alone; the trigger's row carries both.
            storeId: target.storeId,
          );
    } catch (_) {
      // The status is already written and already on screen. A notification
      // that did not land is not a reason to tell the owner their order did
      // not move.
    }
  }

  return true;
}

/// Cancelling is the one step with no way back, so it asks first.
class _CancelOrderDialog extends ConsumerWidget {
  const _CancelOrderDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(
        l10n.storeOrderCancelTitle,
        style: ref
            .localizedStyle(AgoraTokens.title17)
            .copyWith(color: theme.colorScheme.onSurface),
      ),
      content: Text(
        l10n.storeOrderCancelBody,
        style: ref
            .localizedStyle(AgoraTokens.body135)
            .copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            l10n.storeOrderKeepOrder,
            style: ref.localizedStyle(AgoraTokens.label125),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
          child: Text(
            l10n.storeOrderCancelAction,
            style: ref.localizedStyle(AgoraTokens.label125),
          ),
        ),
      ],
    );
  }
}

// ── The two controls ────────────────────────────────────────────────────────

/// The redesign's three status-pill looks (`.od-pill`), the same split the
/// shopper's 2f pill makes: in progress is the plum tint with plum text, a
/// settled order a neutral `outline` edge with muted text, and one that closed
/// without a delivery (cancelled, refunded, returned — `ShopperOrder.isCancelled`'s
/// set) an outline in the error role. Paint only; the word is always
/// `storeOrderStatusLabel`.
({Color? fill, Color? edge, Color ink}) _statusPillPaint(
  ColorScheme scheme,
  String status,
) {
  if (status == 'cancelled' ||
      status == 'canceled' ||
      status == 'refunded' ||
      status == 'returned') {
    return (fill: null, edge: scheme.error, ink: scheme.error);
  }
  if (settledOrderStatuses.contains(status)) {
    return (fill: null, edge: scheme.outline, ink: scheme.onSurfaceVariant);
  }
  return (fill: scheme.primaryContainer, edge: null, ink: scheme.primary);
}

BoxDecoration _statusPillDecoration(ColorScheme scheme, String status) {
  final paint = _statusPillPaint(scheme, status);
  final edge = paint.edge;
  return BoxDecoration(
    color: paint.fill,
    borderRadius: BorderRadius.circular(AgoraTokens.pill),
    border: edge == null
        ? null
        : Border.all(color: edge, width: AgoraTokens.hairlineWidth),
  );
}

/// Screen 3c's trailing control: the order's real status, and — when the
/// signed-in owner can move it — a menu of the steps it can take.
///
/// Deliberately the *same* widget slot the read-only pill occupied, not a
/// fourth child in the row. The 3c panel is 436 wide less 2×18 padding, and
/// the text column already lives on what the amount and this control leave it;
/// adding a control would overflow the row in Arabic at a raised text scale.
class StoreOrderStatusPill extends ConsumerStatefulWidget {
  final StoreOrderTarget target;

  /// False when the signed-in account does not own this order's store. The
  /// pill is then exactly what it was before the ladder existed.
  final bool canManage;

  const StoreOrderStatusPill({
    super.key,
    required this.target,
    required this.canManage,
  });

  @override
  ConsumerState<StoreOrderStatusPill> createState() =>
      _StoreOrderStatusPillState();
}

class _StoreOrderStatusPillState extends ConsumerState<StoreOrderStatusPill> {
  bool _busy = false;

  Future<void> _apply(String status) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await applyStoreOrderStatus(
        context: context,
        ref: ref,
        target: widget.target,
        status: status,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final target = widget.target;
    final transitions =
        widget.canManage ? target.transitions : const <String>[];

    final ink = _statusPillPaint(theme.colorScheme, target.status).ink;
    final pill = Container(
      padding: const EdgeInsetsDirectional.symmetric(
        vertical: AgoraTokens.statusPillPadV,
        horizontal: AgoraTokens.statusPillPadH,
      ),
      decoration: _statusPillDecoration(theme.colorScheme, target.status),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Flexible(
            child: Text(
              storeOrderStatusLabel(l10n, target.status, target.type),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.title115)
                  .copyWith(color: ink),
            ),
          ),
          if (transitions.isNotEmpty) ...<Widget>[
            const SizedBox(width: 2),
            Icon(
              Icons.expand_more_rounded,
              size: AgoraTokens.icon13,
              color: ink.withOpacity(_busy ? 0.4 : 1),
            ),
          ],
        ],
      ),
    );

    if (transitions.isEmpty) return pill;

    return PopupMenuButton<String>(
      enabled: !_busy,
      tooltip: l10n.storeOrderUpdateStatus,
      padding: EdgeInsets.zero,
      position: PopupMenuPosition.under,
      onSelected: _apply,
      itemBuilder: (menuContext) => <PopupMenuEntry<String>>[
        for (final status in transitions)
          PopupMenuItem<String>(
            value: status,
            child: Text(
              storeOrderActionLabel(l10n, status, target.type),
              style: ref.localizedStyle(AgoraTokens.body135).copyWith(
                    color: status == orderStatusCancelled
                        ? theme.colorScheme.error
                        : theme.colorScheme.onSurface,
                  ),
            ),
          ),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
        child: Center(widthFactor: 1, child: pill),
      ),
    );
  }
}

/// The `/OrderDetail` composition: the order's real status, and under it the
/// steps the owner can take, as buttons rather than a menu — this page has the
/// width for them and they are the reason the page exists.
///
/// A `Wrap` rather than a `Row`: at 320 with Arabic at a raised text scale
/// "Hand to courier" and "Cancel order" do not sit side by side, and
/// they drop onto separate lines instead of overflowing.
class StoreOrderLadder extends ConsumerStatefulWidget {
  final StoreOrderTarget target;
  final bool canManage;

  const StoreOrderLadder({
    super.key,
    required this.target,
    required this.canManage,
  });

  @override
  ConsumerState<StoreOrderLadder> createState() => _StoreOrderLadderState();
}

class _StoreOrderLadderState extends ConsumerState<StoreOrderLadder> {
  bool _busy = false;

  Future<void> _apply(String status) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await applyStoreOrderStatus(
        context: context,
        ref: ref,
        target: widget.target,
        status: status,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final target = widget.target;
    final transitions =
        widget.canManage ? target.transitions : const <String>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                l10n.orderStatus,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.eyebrow10)
                    .copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
            const SizedBox(width: AgoraTokens.s10),
            Flexible(
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  vertical: AgoraTokens.statusPillPadV,
                  horizontal: AgoraTokens.statusPillPadH,
                ),
                decoration:
                    _statusPillDecoration(theme.colorScheme, target.status),
                child: Text(
                  storeOrderStatusLabel(l10n, target.status, target.type),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: ref.localizedStyle(AgoraTokens.title115).copyWith(
                        color: _statusPillPaint(
                          theme.colorScheme,
                          target.status,
                        ).ink,
                      ),
                ),
              ),
            ),
          ],
        ),
        if (widget.canManage) ...<Widget>[
          const SizedBox(height: AgoraTokens.s14),
          if (transitions.isEmpty)
            Text(
              // A delivery handed to the courier is not stuck: the courier
              // app finishes it, and the owner is told so instead of "no
              // next step". `shipped` (older rows) reads the same.
              storeOrderHandedToCourier(target.status, target.type)
                  ? l10n.orderCourierTakesOver
                  : l10n.storeOrderNoNextStep,
              style: ref
                  .localizedStyle(AgoraTokens.footnote115)
                  .copyWith(color: theme.colorScheme.onSurfaceVariant),
            )
          else
            Wrap(
              spacing: AgoraTokens.s10,
              runSpacing: AgoraTokens.s10,
              children: <Widget>[
                for (final status in transitions)
                  _LadderButton(
                    label: storeOrderActionLabel(l10n, status, target.type),
                    destructive: status == orderStatusCancelled,
                    onPressed: _busy ? null : () => _apply(status),
                  ),
              ],
            ),
        ],
      ],
    );
  }
}

/// One rung. The advance is the page's one filled primary (plum, `onPrimary`
/// content); cancel is the redesign's danger button — error text on an
/// `outline` edge — so the destructive step never wears the brand.
class _LadderButton extends ConsumerWidget {
  final String label;
  final bool destructive;
  final VoidCallback? onPressed;

  const _LadderButton({
    required this.label,
    required this.destructive,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final style = ref.localizedStyle(AgoraTokens.label125);

    if (destructive) {
      return OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: theme.colorScheme.error,
          minimumSize: const Size(0, AgoraTokens.secondaryButtonMin),
          side: BorderSide(color: theme.colorScheme.outline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AgoraTokens.r9),
          ),
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
        ),
        child: Text(label,
            maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
      );
    }

    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        minimumSize: const Size(0, AgoraTokens.secondaryButtonMin),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r9),
        ),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
      ),
      child: Text(label,
          maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
    );
  }
}
