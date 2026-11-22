// DIRECTION CONTRACT — Orders, the shopper's history (spec 2f)
//
// THESIS: status leads. A card opens with the state of the order, not with the
//   product, because the question that brings anyone here is "where is it" —
//   and the answer is a three-stage track on the card itself rather than a
//   screen behind a button. A finished order swaps its actions for "Write a
//   review", which is the moment the ranking actually gets fed.
// OWN-WORLD: this is the account's history inside the app's chrome, so it is
//   theme-driven throughout — `colorScheme` roles, `hairlineOn(context)`,
//   `accentOn(context)`. Nothing here is signage.
// HONESTY: there is still no courier and no per-status timestamp history in
//   this backend. `orders` carries one `status`, a `created_at`, and an
//   `updated_at` that moves on any write. So the track is drawn from `status`
//   alone and no stage carries a time — but it now carries the whole ladder
//   the status column can hold: Placed · Confirmed · Preparing · On the way ·
//   Delivered, and the same without the carriage for a pickup order, which
//   gets no "On the way" dot it can never light. An order that ended without a
//   delivery gets a sentence instead of a row of grey dots, and the sentence
//   distinguishes a cancellation from a refund or a return. The spec's "Track
//   order" button is not a snackbar apology — it is replaced by chat with the
//   store, which is how a shopper actually finds out where an order is here.
//   The card's money follows one rule, `OrderMoney` in `orders_sections.dart`:
//   a recorded delivery fee buys a real breakdown, and no recorded fee buys
//   the goods subtotal and the admission that it is only half of what was
//   paid.
//
// The tabs' counts and the You tab's "2 active" ask the same predicate,
// `orderIsSettled` in `orders_data.dart`, so the two surfaces cannot disagree.
// `Completed` means "not active", so a cancelled order lands there rather than
// disappearing from the account entirely.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';
import 'orders_data.dart';
import 'orders_sections.dart';
import 'web/account_desktop_page.dart';

/// Spec 2f: the segmented switcher is the system control — "34 h buttons in a
/// 3px tray, r8 in r11" (spec page 3).
const double _tabTrayPad = AgoraTokens.segmentedTrayPad;

/// Screen 2f — Orders. Reached from the You tab's Orders tile, `/UserOrders`.
class UserOrders extends ConsumerStatefulWidget {
  const UserOrders({super.key, this.focusOrderId});

  /// `/UserOrders?orderId=…` — the order a notification (or the Discover
  /// banner) was about. The list pushes that order's page
  /// (`/UserOrders/:orderId`, `ShopperOrderPage`) once, as soon as the
  /// snapshot holds it, so the tap lands on the order and back lands on the
  /// list. An id the
  /// snapshot does not hold (another account's, or a deleted row) leaves the
  /// list exactly as it was: the shopper is never shown an error for a tap
  /// that was meant to be a shortcut.
  final String? focusOrderId;

  @override
  ConsumerState<UserOrders> createState() => _UserOrdersState();
}

class _UserOrdersState extends ConsumerState<UserOrders> {
  OrdersTab _tab = OrdersTab.active;

  /// The order page opens once per visit, never on every rebuild the stream
  /// causes.
  bool _focusHandled = false;

  /// Opens [UserOrders.focusOrderId]'s page after this frame, and switches to
  /// the tab that holds it so the list under the page shows the same order.
  void _openFocusedOrder(OrdersPartition partition) {
    if (_focusHandled) return;
    final String id = widget.focusOrderId?.trim() ?? '';
    if (id.isEmpty) return;

    ShopperOrder? match;
    OrdersTab? tab;
    for (final entry in <MapEntry<OrdersTab, List<ShopperOrder>>>[
      MapEntry(OrdersTab.active, partition.active),
      MapEntry(OrdersTab.completed, partition.completed),
    ]) {
      for (final order in entry.value) {
        if (order.id == id) {
          match = order;
          tab = entry.key;
          break;
        }
      }
      if (match != null) break;
    }
    if (match == null || tab == null) return;

    _focusHandled = true;
    final ShopperOrder order = match;
    final OrdersTab holder = tab;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_tab != holder) setState(() => _tab = holder);
      openShopperOrderPage(context, order);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Above the web breakpoint this route is screen 4f: the account rail with
    // Orders open beside it, and 2f's back button because nothing sits above
    // it here (`web/account_desktop_page.dart`). Below it, 2f unchanged.
    //
    // The mobile tree is described here, in `build`, and only *chosen* inside
    // the layout callback: every `ref.watch` / `ref.l` it makes must run while
    // this element is building, not later during layout, when its
    // subscriptions have already been settled. A widget description is cheap;
    // nothing below is laid out unless it is returned.
    final ordersState = ref.watch(getUserOrders);
    final mobile = _buildMobile(context, ordersState);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= AgoraTokens.webBreakpoint) {
          return const AccountDesktopPage(showBack: true);
        }
        return mobile;
      },
    );
  }

  Widget _buildMobile(
    BuildContext context,
    AsyncValue<QuerySnapshot<Map<String, dynamic>>> ordersState,
  ) {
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const _OrdersHeader(),
                Expanded(
                  child: ordersState.when(
                    loading: () => const _OrdersPending(),
                    error: (error, _) => _OrdersMessage(
                      title: ref.l((l) => l.unableToLoadOrders),
                      body: error.toString(),
                      actionLabel: ref.l((l) => l.tryAgain),
                      onAction: () => ref.invalidate(getUserOrders),
                    ),
                    data: (snapshot) {
                      final partition = OrdersPartition.of(
                        snapshot.docs.map((doc) => doc.data()),
                      );
                      _openFocusedOrder(partition);
                      return _OrdersBody(
                        partition: partition,
                        tab: _tab,
                        onTabChanged: (tab) => setState(() => _tab = tab),
                      );
                    },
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

/// The title, and the way back to the tab that opened this page.
class _OrdersHeader extends ConsumerWidget {
  const _OrdersHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    // A back chevron carries reading direction, so unlike the vertical rank
    // arrows on 1a it is one of the glyphs that must mirror. The glyph declares
    // `matchTextDirection`, so `Icon` mirrors it in RTL itself.
    const backIcon = Icons.chevron_left_rounded;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
        AgoraTokens.mobilePageInset,
        0,
      ),
      child: Row(
        children: <Widget>[
          Semantics(
            button: true,
            label: l10n.back,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  // `pop` only when there is something to pop back to: this
                  // route is reachable by URL on web, where popping would
                  // leave a blank history entry.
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
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AgoraTokens.r10),
                    border: Border.all(
                      color: AgoraTokens.hairlineOn(context),
                      width: AgoraTokens.hairlineWidth,
                    ),
                  ),
                  child: Icon(
                    backIcon,
                    size: AgoraTokens.icon19,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AgoraTokens.s14),
          Expanded(
            child: Text(
              l10n.myOrders,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.displayMobile22)
                  .copyWith(color: theme.colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

/// The switcher and the list under it — or, for an account that has never
/// ordered, one empty state and no switcher to divide nothing in two.
class _OrdersBody extends ConsumerWidget {
  final OrdersPartition partition;
  final OrdersTab tab;
  final ValueChanged<OrdersTab> onTabChanged;

  const _OrdersBody({
    required this.partition,
    required this.tab,
    required this.onTabChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    if (partition.isEmpty) {
      return _OrdersMessage(
        title: l10n.noOrdersYet,
        body: l10n.customerOrderHistoryHint,
      );
    }

    final orders = partition.forTab(tab);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.mobilePageInset,
            AgoraTokens.s16,
            AgoraTokens.mobilePageInset,
            0,
          ),
          child: _OrdersTabs(
            selected: tab,
            activeCount: partition.active.length,
            completedCount: partition.completed.length,
            onChanged: onTabChanged,
          ),
        ),
        Expanded(
          child: orders.isEmpty
              // A shopper with nine finished orders and none in flight must
              // not be told they have never ordered.
              ? _OrdersMessage(
                  title: tab == OrdersTab.active
                      ? l10n.ordersActiveEmptyTitle
                      : l10n.ordersCompletedEmptyTitle,
                  body: tab == OrdersTab.active
                      ? l10n.ordersActiveEmptyBody
                      : l10n.ordersCompletedEmptyBody,
                )
              : RefreshIndicator(
                  onRefresh: () async => ref.invalidate(getUserOrders),
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsetsDirectional.fromSTEB(
                      AgoraTokens.mobilePageInset,
                      AgoraTokens.s16,
                      AgoraTokens.mobilePageInset,
                      AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
                    ),
                    itemCount: orders.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AgoraTokens.s14),
                    itemBuilder: (context, index) =>
                        OrderCard2f(order: orders[index]),
                  ),
                ),
        ),
      ],
    );
  }
}

/// "Active 2 · Completed 9" — the system's segmented control.
///
/// Both counts come from one partition of one snapshot, so they cannot
/// disagree with each other, and both are real: an account with nothing
/// finished shows a 0 rather than a hidden tab, because the tab is where the
/// finished orders will appear.
class _OrdersTabs extends ConsumerWidget {
  final OrdersTab selected;
  final int activeCount;
  final int completedCount;
  final ValueChanged<OrdersTab> onChanged;

  const _OrdersTabs({
    required this.selected,
    required this.activeCount,
    required this.completedCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final language = ref.currentLanguage;

    return Container(
      padding: const EdgeInsets.all(_tabTrayPad),
      // The redesign's `.od-tray`: a `--surface-2` well.
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _TabButton(
              label: l10n.ordersTabActive,
              count: orderLocaleInt(language, activeCount),
              isSelected: selected == OrdersTab.active,
              onTap: () => onChanged(OrdersTab.active),
            ),
          ),
          Expanded(
            child: _TabButton(
              label: l10n.ordersTabCompleted,
              count: orderLocaleInt(language, completedCount),
              isSelected: selected == OrdersTab.completed,
              onTap: () => onChanged(OrdersTab.completed),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends ConsumerWidget {
  final String label;
  final String count;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabButton({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    // The selected segment is the card surface with a 1px plum ring and plum
    // text (`.od-tray a[aria-current]`), not a plum fill: the screen keeps its
    // one filled primary for an action.
    final foreground = isSelected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AgoraTokens.r8),
      side: isSelected
          ? BorderSide(
              color: theme.colorScheme.primary,
              width: AgoraTokens.hairlineWidth,
            )
          : BorderSide.none,
    );

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label $count',
      child: Material(
        color: isSelected
            ? theme.colorScheme.surfaceContainerLow
            : Colors.transparent,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: ExcludeSemantics(
            child: SizedBox(
              height: AgoraTokens.segmentedButtonHeight,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  // Flexible so a long label at a large text scale ellipsises
                  // rather than overflowing a 139-wide half-tray at 320.
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.label13)
                          .copyWith(color: foreground),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    count,
                    style: ref
                        .localizedStyle(AgoraTokens.label13)
                        .copyWith(color: foreground),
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

/// The page's shape while the first snapshot is in flight. Same surface as the
/// page it becomes, so the transition is not a flash of a different screen.
class _OrdersPending extends StatelessWidget {
  const _OrdersPending();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SizedBox(
        width: AgoraTokens.icon24,
        height: AgoraTokens.icon24,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    );
  }
}

/// An empty state, or a failure — one shape for both, because the difference
/// that matters to a reader is the sentence, not the furniture.
class _OrdersMessage extends ConsumerWidget {
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _OrdersMessage({
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AgoraTokens.s22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // The redesign's `.ma-empty__icon`: a 64 mint-tint disc
            // (`--brand-tint`) with the glyph in ink.
            Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.secondaryContainer,
              ),
              child: Icon(
                Icons.receipt_long_outlined,
                size: 32,
                color: theme.colorScheme.onSecondaryContainer,
              ),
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
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: AgoraTokens.s18),
              SizedBox(
                height: AgoraTokens.primaryButtonMin,
                child: ElevatedButton(
                  onPressed: onAction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AgoraTokens.r14),
                    ),
                  ),
                  child: Text(
                    actionLabel!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref.localizedStyle(AgoraTokens.title15),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
