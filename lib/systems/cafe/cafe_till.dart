// CAFÉ TILL — 1b, TABS FIRST. 1194 × 834 (spec §5C, anchor #till-b).
//
// WHICH LAYOUT, AND WHY ONLY ONE. The spec drew two tills and asked Product to
// pick. The CTO picked 1b on 2026-09-20 (`docs/engineering/CAFE_BUILD_PLAN.md`,
// "Decided"): "most till taps are a second round on a table that is already
// open, and 1b starts there". 1a is NOT built and is NOT behind a flag —
// "two till layouts in one build is two sets of muscle memory".
//
// THE SHAPE, LEADING EDGE TO TRAILING (spec §5C):
//   rail          the five fast jobs, on the dark ground
//   296 px        the open tabs, SORTED BY WAIT, the late one in c-alarm
//   the rest      the round assembling in a strip, and the menu grid under it
//
// 296 IS A TARGET, NOT A HARD WIDTH. At the 900 px gate this screen opens at,
// rail + 296 leaves ~530 for the grid; a hard `SizedBox` there has nothing to
// absorb a rounding error and RenderFlex overflow is the defect `flutter
// analyze` cannot see (CLAUDE.md). The column is therefore clamped against the
// pane it is actually in, and the grid takes the remainder — measured by its
// own `LayoutBuilder`, which is exactly what `PosMenuMetrics` asks for.
//
// THE MONEY RULE, TWICE OVER:
//   * The strip's running figure is the MENU price × quantity and is labelled
//     provisional. The client sends no prices: `posSubmitItemsPayload` carries
//     product id, quantity and customisations, and `pos_submit_order` prices
//     every line from `products` (spec §6.1, "price frozen at send").
//   * Every RECORDED figure on this screen — a tab's running total in the
//     column, the slip — comes from `orders.total_price` by way of
//     `CafeTab.totalDue`, never from the menu.
//
// SENDING IS `createOrder`, UNCHANGED. The till is a second caller of the one
// method that writes money for a table: same envelope, same error vocabulary,
// same idempotency key held across a transport failure, same rule that a
// refusal never falls back. `p_qr_token` is null, because the store's owner at
// the counter is exempt from the table's code and the token must never be read
// out of the `tables` row.
//
// OPTIONS AT THE TILL (batch 2A, 2026-09-21). An item with `product_options`
// rows opens `_showOptionPicker` — size / milk / add-on, each kind's default
// preselected, so the default is ONE tap on "Add" — and the choice travels as
// `CafePunch.options` → `CartItem.customizations` → `pos_submit_order`, the
// way the guest sheet sends it. Different options are different lines (the
// server's own key). An item with no options punches straight away, which is
// every item today: `product_options` is not applied. Option PRICES are drawn
// and added only while `cafeOptionPricesChargedProvider` says the server
// charges them (v2); v1 records the options and charges nothing for them.
//
// TAKING PAYMENT (batch 2A). Every tab card and every "No table" card carries
// "Take payment" and the no-table cards "Cancel tab" — the sheets in
// `cafe_till_pay.dart`, the same ones the table detail opens.
//
// WHAT IS NOT OFFERED, BECAUSE THERE IS NOTHING TRUE BEHIND IT:
//   * covers, a tax line.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../Widgets/cafe_palette.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/search_text.dart' show latinDigits;
import '../../l10n/app_localizations.dart';
import '../../ui/Notification/commerce_ui.dart';
import '../../ui/checkout/checkout_data.dart' show latinInt, latinPrice;
import '../../ui/checkout/widgets/money_text.dart';
import '../components/menu_grid.dart';
import '../models.dart' show CartItem, MenuCategory, MenuItem, Order;
import '../providers.dart' hide tablesProvider;
import '../providerstable_providers.dart';
import '../servicescoffee_shop_service.dart' show PosOrderRejected;
import 'cafe_floor_core.dart';
import 'cafe_floor_parts.dart';
import 'cafe_floor_phone.dart' show CafePhoneTab, CafePhoneTabBar;
import 'cafe_floor_providers.dart';
import 'cafe_guest.dart'
    show CafeGuestOption, cafeGuestOptionKindLabel, cafeGuestOptionKinds;
import 'cafe_menu_manager.dart';
import 'cafe_reads.dart' show CafeShopSettings, cafeOptionPricesChargedProvider;
import 'cafe_slip.dart';
import 'cafe_table_detail.dart' show CafeTabStatusStep;
import 'cafe_till_core.dart';
import 'cafe_till_pay.dart'
    show CafeSheetFrame, showCafeCancelTab, showCafePaySheet;
import 'cafe_till_providers.dart';
import 'cafe_trade.dart';

/// The rail's width. Narrow on purpose: it is five icons and five words, and
/// every pixel it takes comes off the menu grid.
const double _railWidth = 84;

/// The counter's till.
class CafeTill extends ConsumerStatefulWidget {
  const CafeTill({super.key});

  @override
  ConsumerState<CafeTill> createState() => _CafeTillState();
}

class _CafeTillState extends ConsumerState<CafeTill> {
  /// One idempotency key per send, per table, kept across a transport failure
  /// so a lost response cannot add the round twice — the same rule the guest
  /// cart follows.
  final Map<String, String> _sendKeys = <String, String>{};
  bool _sending = false;

  @override
  Widget build(BuildContext context) {
    final palette = CafePalette.of(context);
    final floorAsync = ref.watch(cafeFloorProvider);
    final now = ref.watch(cafeNowProvider).value ?? DateTime.now();
    final floor = floorAsync.value;

    final target = ref.watch(cafeTillTargetProvider);
    final storeId = _storeIdFor(floor, target);
    final settings = storeId.isEmpty
        ? null
        : ref.watch(cafeShopSettingsProvider(storeId)).value;

    // Measured by the pane the shell gives the till, never `MediaQuery`, the
    // same rule as the shell's own floor branch.
    return LayoutBuilder(
      builder: (context, outer) {
        final phone = outer.maxWidth.isFinite &&
            outer.maxWidth < AgoraTokens.webBreakpoint;
        return Scaffold(
          backgroundColor: palette.page,
          body: SafeArea(
            bottom: !phone,
            child: floorAsync.when(
              loading: () => Center(
                child: CircularProgressIndicator(color: palette.accent),
              ),
              error: (error, stack) => _TillFailed(
                onRetry: () => ref.invalidate(cafeFloorProvider),
              ),
              data: (floor) => phone
                  ? _PhoneTill(
                      floor: floor,
                      storeId: storeId,
                      tableId: target,
                      lateMinutes: settings?.lateMinutes,
                      now: now,
                      sending: _sending,
                      onSend: _send,
                    )
                  : _wideTill(floor, storeId, target, settings, now),
            ),
          ),
          // The phone's way back to the floor, the menu and Trade: the same
          // four tabs the phone floor carries, with Till selected.
          bottomNavigationBar: phone
              ? CafePhoneTabBar(current: CafePhoneTab.till, storeId: storeId)
              : null,
        );
      },
    );
  }

  /// The ≥ 900 composition, unchanged: rail · open tabs · strip over grid.
  Widget _wideTill(
    CafeFloor floor,
    String storeId,
    String? target,
    CafeShopSettings? settings,
    DateTime now,
  ) {
    return LayoutBuilder(
            builder: (context, constraints) {
              final total = constraints.maxWidth.isFinite
                  ? constraints.maxWidth
                  : AgoraTokens.webBreakpoint;
              final rest = (total - _railWidth).clamp(0.0, total);
              // 296 is the drawing's figure; never more than 45 % of what is
              // left, so the grid keeps a workable pane on a 900 px window.
              var tabWidth = CafeMetrics.tillTabColumnWidth;
              final ceiling = rest * 0.45;
              if (tabWidth > ceiling) tabWidth = ceiling;
              if (tabWidth < 0) tabWidth = 0;

              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _Rail(storeId: storeId),
                  SizedBox(
                    width: tabWidth,
                    child: _TabColumn(
                      floor: floor,
                      lateMinutes: settings?.lateMinutes,
                      now: now,
                      selected: target,
                    ),
                  ),
                  Expanded(
                    child: _OrderPane(
                      floor: floor,
                      storeId: storeId,
                      tableId: target,
                      sending: _sending,
                      onSend: _send,
                    ),
                  ),
                ],
              );
            },
    );
  }

  /// Which store's menu the grid shows: the chosen tab's store, or — before
  /// anything is chosen — the first store on the floor. An owner with two
  /// cafés therefore gets the right menu the moment they touch a tab.
  String _storeIdFor(CafeFloor? floor, String? tableId) {
    final tables = floor?.tables ?? const <CafeFloorTable>[];
    for (final table in tables) {
      if (table.id == tableId && table.storeId.trim().isNotEmpty) {
        return table.storeId.trim();
      }
    }
    for (final table in tables) {
      if (table.storeId.trim().isNotEmpty) return table.storeId.trim();
    }
    return '';
  }

  /// "Send to the bar" (spec §7): creates the round, which stamps `sent_at`,
  /// pushes the ticket to the wall and starts the late clock.
  Future<void> _send(String storeId, String tableId) async {
    final l10n = AppLocalizations.of(context)!;
    final round = ref.read(cafeTillRoundProvider.notifier).of(tableId);
    if (round.isEmpty || _sending) return;

    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      cafeSay(context, ref, l10n.posItemSignInRequired, bad: true);
      return;
    }

    // The tab this round joins, if the table already has one. `createOrder`
    // re-checks that the order is this table's and still open, and starts a
    // new one when it is not — the guard stays where every caller passes it.
    CafeTab? tab;
    for (final table in ref.read(cafeFloorProvider).value?.tables ??
        const <CafeFloorTable>[]) {
      if (table.id == tableId) tab = table.tab;
    }

    final items = <CartItem>[
      for (final line in round)
        CartItem(
          cartItemId: cafePunchKeyOf(line),
          menuItemId: line.productId,
          storeId: storeId,
          tableId: tableId,
          name: line.name,
          basePrice: line.menuPrice,
          quantity: line.quantity,
          customizations: line.options.isEmpty ? null : line.options,
          createdAt: DateTime.now(),
        ),
    ];

    setState(() => _sending = true);
    final key = _sendKeys[tableId] ??= const Uuid().v4();
    try {
      final orderId = await ref.read(coffeeShopServiceProvider).createOrder(
            storeId: storeId,
            tableId: tableId,
            userId: userId,
            items: items,
            existingOrderId: tab?.orderId,
            idempotencyKey: key,
            // The owner at the till is exempt from the table's code, and the
            // token must never be read out of the `tables` row.
            qrToken: null,
          );

      _sendKeys.remove(tableId);
      ref.read(cafeTillRoundProvider.notifier).clear(tableId);

      // A round added to a tab already marked preparing or ready puts it back
      // on the bar (café pass 1). `pos_submit_order` leaves an existing
      // order's status alone, so without this the new round would sit in the
      // wall's Ready column before anyone made it. A separate status write,
      // AFTER the money write and outside `createOrder`; if it fails the
      // round is still sent, and the status step on the tab card is there to
      // correct it, so the failure is logged rather than shown as a failed
      // send.
      final joined = tab;
      if (joined != null &&
          joined.orderId == orderId &&
          cafeRoundReopensTab(joined.status)) {
        try {
          await ref
              .read(coffeeShopServiceProvider)
              .updateOrderStatus(orderId, 'pending');
        } catch (error) {
          debugPrint('cafe till: tab $orderId not put back on the bar: $error');
        }
      }

      ref.invalidate(cafeFloorProvider);
      ref.invalidate(
        cafeTableTabProvider((storeId: storeId, tableId: tableId)),
      );
      ref.invalidate(tablesProvider);

      if (!mounted) return;
      cafeSay(context, ref, l10n.cafeTillSent);
      // The slip prints what the ROUND came back as. It re-reads the tab
      // rather than printing the punches, so every figure on paper is the
      // recorded one.
      showCafeSlip(context, storeId: storeId, tableId: tableId);
    } catch (error) {
      // A refusal rolled back on the server, so the next send is a new
      // request; anything else may have been stored and keeps its key.
      if (error is PosOrderRejected) _sendKeys.remove(tableId);
      if (mounted) {
        cafeSay(
          context,
          ref,
          cafeTillSendErrorMessage(l10n, error, items),
          bad: true,
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }
}

/// `pos_submit_order`'s refusals in the counter's language. The server's own
/// `message` is English only, so the code is what is mapped — the same table
/// the guest cart maps, minus the two codes only a guest can raise.
String cafeTillSendErrorMessage(
  AppLocalizations l10n,
  Object error,
  List<CartItem> sent,
) {
  if (error is! PosOrderRejected) return l10n.posCartSendFailed;
  switch (error.code) {
    case 'unauthorized':
      return l10n.posOrderErrorUnauthorized;
    case 'empty_order':
      return l10n.posOrderErrorEmpty;
    case 'invalid_request':
      return l10n.posOrderErrorInvalidRequest;
    case 'invalid_item':
      final index = error.index;
      if (index != null && index >= 0 && index < sent.length) {
        final name = sent[index].name.trim();
        if (name.isNotEmpty) return l10n.posOrderErrorInvalidItemNamed(name);
      }
      return l10n.posOrderErrorInvalidItem;
    case 'store_not_found':
      return l10n.posOrderErrorStoreNotFound;
    case 'store_closed':
      return l10n.posOrderErrorStoreClosed;
    case 'table_not_found':
      return l10n.posOrderErrorTableNotFound;
    case 'product_unavailable':
      final productId = error.productId?.trim() ?? '';
      for (final line in sent) {
        final name = line.name.trim();
        if (productId.isNotEmpty &&
            line.menuItemId.trim() == productId &&
            name.isNotEmpty) {
          return l10n.posOrderErrorProductUnavailableNamed(name);
        }
      }
      return l10n.posOrderErrorProductUnavailable;
    case 'pos_order_internal_failure':
      return l10n.posOrderErrorInternal;
    default:
      return l10n.posCartSendFailed;
  }
}

// ── The rail ────────────────────────────────────────────────────────────────

/// The five fast jobs (spec §5C: "the same rail and the same five fast jobs").
///
/// §5C names five but does not list them. These five extend the four already
/// shipped on the phone's tab bar (Floor · Till · Slips · Trade) with the wall
/// that exists, and every one of them is a surface in the inventory (§1).
/// "Menu" opens the menu manager (spec §5F) and "Trade" the day figures
/// (spec §5H), both as pushed surfaces since 2026-09-20 and 2026-09-21. All
/// five now lead somewhere; none is routed nowhere. Design confirms the
/// membership.
class _Rail extends ConsumerWidget {
  const _Rail({required this.storeId});

  /// The café the counter is working in. Passed to the menu manager, which
  /// falls back to the owner's own store when it is empty.
  final String storeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Container(
      width: _railWidth,
      color: palette.dark,
      padding: const EdgeInsetsDirectional.symmetric(vertical: AgoraTokens.s14),
      child: SingleChildScrollView(
        child: Column(
          children: <Widget>[
            _RailJob(
              icon: Icons.table_restaurant_outlined,
              label: l10n.cafeFloorTitle,
              onTap: () =>
                  ref.read(cafeTillModeProvider.notifier).state = false,
            ),
            _RailJob(
              icon: Icons.point_of_sale_outlined,
              label: l10n.cafeTabTill,
              selected: true,
            ),
            _RailJob(
              icon: Icons.tv_outlined,
              label: l10n.posWallTitle,
              onTap: () {
                ref.read(cafeTillModeProvider.notifier).state = false;
                ref.read(wallDisplayModeProvider.notifier).state = true;
              },
            ),
            _RailJob(
              icon: Icons.restaurant_menu_outlined,
              label: l10n.cafeTillNavMenu,
              // The menu manager (spec §5F) is a pushed surface, not a fourth
              // mode of this screen: it is somewhere the counter goes and
              // comes back from.
              onTap: () => showCafeMenuManager(context, storeId: storeId),
            ),
            _RailJob(
              icon: Icons.insights_outlined,
              label: l10n.cafeTabTrade,
              // Trade (spec §5H) is a pushed surface for the menu manager's
              // reason: it is somewhere the counter goes and comes back from.
              onTap: () => showCafeTrade(context, storeId: storeId),
            ),
          ],
        ),
      ),
    );
  }
}

class _RailJob extends ConsumerWidget {
  const _RailJob({
    required this.icon,
    required this.label,
    this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final ink = selected ? palette.card : palette.card.withValues(alpha: 0.72);

    return Semantics(
      selected: selected,
      button: true,
      child: Container(
        margin: const EdgeInsetsDirectional.symmetric(
          horizontal: 6,
          vertical: 3,
        ),
        decoration: BoxDecoration(
          color: selected ? palette.accent : null,
          borderRadius: BorderRadius.circular(CafeMetrics.radiusControl),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(CafeMetrics.radiusControl),
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(minHeight: CafeMetrics.minTapTarget),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                vertical: AgoraTokens.s10,
                horizontal: 4,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(icon, size: AgoraTokens.icon19, color: ink),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: ref
                        .localizedStyle(AgoraTokens.label115)
                        .copyWith(color: ink),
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

// ── The open-tab column ─────────────────────────────────────────────────────

/// 296 px of open tabs, sorted by wait, the late one in the alarm colour
/// (spec §5C). Below them, the free tables, so "a second round" and "a new
/// tab" are the same two taps.
class _TabColumn extends ConsumerWidget {
  const _TabColumn({
    required this.floor,
    required this.lateMinutes,
    required this.now,
    required this.selected,
    this.onPicked,
  });

  final CafeFloor floor;
  final int? lateMinutes;
  final DateTime now;
  final String? selected;

  /// Called after a tab or a free table is chosen. The phone's picker sheet
  /// closes itself with it; the wide column leaves it null.
  final VoidCallback? onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    final open =
        cafeTillTabsByWait(floor.tables, lateMinutes: lateMinutes, now: now);
    final free = floor.tables
        .where((table) =>
            !table.hasOpenTab &&
            table.rawStatus.trim().toLowerCase() != 'out_of_order')
        .toList()
      ..sort((a, b) => cafeCompareTableNumbers(a.tableNumber, b.tableNumber));

    return Container(
      decoration: BoxDecoration(
        color: palette.card,
        border: BorderDirectional(
          end: BorderSide(
            color: palette.hairline(0.13),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AgoraTokens.s10,
          AgoraTokens.s14,
          AgoraTokens.s10,
          AgoraTokens.s22,
        ),
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: AgoraTokens.s10),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.cafeOpenTabs,
                    style: ref
                        .localizedStyle(AgoraTokens.title15)
                        .copyWith(color: palette.ink),
                  ),
                ),
                Text(
                  latinInt(open.length),
                  style: cafeNumerals(
                    TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      height: 1.2,
                      color: palette.inkMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (open.isEmpty)
            Padding(
              padding:
                  const EdgeInsetsDirectional.only(bottom: AgoraTokens.s14),
              child: Text(
                l10n.cafeTillNoOpenTabs,
                style: ref
                    .localizedStyle(AgoraTokens.label125)
                    .copyWith(color: palette.inkMuted),
              ),
            ),
          for (final table in open)
            _TabCard(
              table: table,
              now: now,
              isLate: table.isLate(lateMinutes: lateMinutes, now: now),
              selected: table.id == selected,
              onPicked: onPicked,
            ),
          // Tabs that name no table (café pass 1). They cannot take a round —
          // `createOrder` is per table — but they can be moved along, closed
          // or cancelled, which is what stops them haunting the wall.
          if (floor.tabsWithoutTable.isNotEmpty) ...<Widget>[
            const SizedBox(height: AgoraTokens.s14),
            Text(
              l10n.cafeNoTableGroup,
              style: ref
                  .localizedStyle(AgoraTokens.label125)
                  .copyWith(color: palette.inkDim),
            ),
            const SizedBox(height: 2),
            Text(
              l10n.cafeNoTableGroupBody,
              style: cafeProse(ref, AgoraTokens.label115)
                  .copyWith(color: palette.inkMuted),
            ),
            const SizedBox(height: 6),
            for (final order in floor.tabsWithoutTable)
              _StrayTabCard(order: order, now: now),
          ],
          if (free.isNotEmpty) ...<Widget>[
            const SizedBox(height: AgoraTokens.s14),
            Text(
              l10n.cafeNewTab,
              style: ref
                  .localizedStyle(AgoraTokens.label125)
                  .copyWith(color: palette.inkDim),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final table in free)
                  CafeButton(
                    label: cafeTableName(l10n, table),
                    compact: true,
                    onPressed: () {
                      ref.read(cafeTillTargetProvider.notifier).state =
                          table.id;
                      onPicked?.call();
                    },
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// One open tab in the column: the table, what it has been waiting, its
/// recorded total, and — when the counter has punched into it — how many
/// units are waiting to be sent.
class _TabCard extends ConsumerWidget {
  const _TabCard({
    required this.table,
    required this.now,
    required this.isLate,
    required this.selected,
    this.onPicked,
  });

  final CafeFloorTable table;
  final DateTime now;
  final bool isLate;
  final bool selected;
  final VoidCallback? onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final tab = table.tab!;
    final making = cafeTabStatusWord(l10n, tab.status);
    final waited = cafeWaitedMinutes(cafeTabWaitingSince(tab), now);
    final pending = cafePunchUnitCount(
      ref.watch(cafeTillRoundProvider)[table.id] ?? const <CafePunch>[],
    );

    final ground = isLate ? palette.alarm : palette.page;
    final ink = isLate ? palette.onAlarm : palette.ink;
    final meta = isLate ? palette.alarmInkSecondary : palette.inkMuted;

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 6),
      child: Material(
        color: ground,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusControl),
        child: InkWell(
          onTap: () {
            ref.read(cafeTillTargetProvider.notifier).state = table.id;
            onPicked?.call();
          },
          borderRadius: BorderRadius.circular(CafeMetrics.radiusControl),
          child: Container(
            padding: const EdgeInsetsDirectional.all(AgoraTokens.s10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(CafeMetrics.radiusControl),
              border: Border.all(
                color: selected
                    ? (isLate ? palette.onAlarm : palette.accent)
                    : palette.hairline(isLate ? 0.0 : 0.13),
                width: selected ? 2 : AgoraTokens.hairlineWidth,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        cafeTableName(l10n, table),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ref
                            .localizedStyle(AgoraTokens.title15)
                            .copyWith(color: ink),
                      ),
                    ),
                    MoneyText(
                      amount: tab.totalDue,
                      numeralStyle: AgoraTokens.numeral17,
                      currencyStyle: AgoraTokens.label115,
                      color: isLate ? palette.onAlarm : palette.priceInk,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                // A COUNT of what happened, never an estimate (spec §2). The
                // late tab says it in words as well as in colour (§9).
                Text(
                  isLate
                      ? l10n.cafeWaitingMinutes(waited, latinInt(waited))
                      : l10n.cafeOpenedAt(cafeClockTime(context, tab.openedAt)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.label115)
                      .copyWith(color: meta),
                ),
                if (pending > 0) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    l10n.cafeTillPendingUnits(latinInt(pending)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.label115)
                        .copyWith(
                          color: isLate ? palette.onAlarm : palette.accentDeep,
                        ),
                  ),
                ],
                // Where the tab has got to, and its one next step (café
                // pass 1). The step button takes its own tap, so choosing the
                // card and moving the tab stay two different gestures.
                if (making != null) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    making,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: cafeProse(ref, AgoraTokens.label125).copyWith(
                      color: isLate ? palette.onAlarm : palette.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                // Its one next step and "Take payment" (batch 2A), each with
                // its own tap, so choosing the card, moving the tab and
                // settling it stay three different gestures. A Wrap: the
                // column is 296 px at most and both labels grow in Arabic.
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    if (cafeTabNextStatus(tab.status) != null)
                      CafeTabStatusStep(
                        orderId: tab.orderId,
                        status: tab.status,
                        storeId: table.storeId,
                        tableId: table.id,
                      ),
                    CafeButton(
                      label: l10n.cafeTakePayment,
                      icon: Icons.payments_outlined,
                      compact: true,
                      onPressed: () => showCafePaySheet(
                        context,
                        orderId: tab.orderId,
                        storeId: table.storeId,
                        tableId: table.id,
                        title: cafeTableName(l10n, table),
                        due: tab.totalDue,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One open tab with NO table (café pass 1): when it was opened, what it
/// records, where it has got to, its next step, and the two ways to end it.
/// Not selectable for punching — a round needs a table.
class _StrayTabCard extends ConsumerWidget {
  const _StrayTabCard({required this.order, required this.now});

  final Order order;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final making = cafeTabStatusWord(l10n, order.status);

    // A tab like this is often days old (the two on the live data are), so
    // the day is printed whenever it is not today.
    final opened = order.createdAt;
    final clock = cafeClockTime(context, opened);
    final openedText = cafeIsSameLocalDay(opened, now)
        ? clock
        : '${latinDigits(MaterialLocalizations.of(context).formatShortMonthDay(opened.toLocal()))} · $clock';

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 6),
      child: Container(
        padding: const EdgeInsetsDirectional.all(AgoraTokens.s10),
        decoration: BoxDecoration(
          color: palette.page,
          borderRadius: BorderRadius.circular(CafeMetrics.radiusControl),
          border: Border.all(
            color: palette.hairline(0.13),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    l10n.cafeNoTableGroup,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.title15)
                        .copyWith(color: palette.ink),
                  ),
                ),
                MoneyText(
                  amount: order.total,
                  numeralStyle: AgoraTokens.numeral17,
                  currencyStyle: AgoraTokens.label115,
                  color: palette.priceInk,
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              l10n.cafeOpenedAt(openedText),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: cafeProse(ref, AgoraTokens.label115)
                  .copyWith(color: palette.inkMuted),
            ),
            if (making != null) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                making,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: cafeProse(ref, AgoraTokens.label125).copyWith(
                  color: palette.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                CafeTabStatusStep(
                  orderId: order.id,
                  status: order.status,
                  storeId: order.storeId,
                  tableId: '',
                ),
                // The same two sheets the table detail opens (batch 2A).
                CafeButton(
                  label: l10n.cafeTakePayment,
                  icon: Icons.payments_outlined,
                  compact: true,
                  onPressed: () => showCafePaySheet(
                    context,
                    orderId: order.id,
                    storeId: order.storeId,
                    tableId: '',
                    title: l10n.cafeNoTableGroup,
                    due: order.total,
                  ),
                ),
                CafeButton(
                  label: l10n.cafeCancelTab,
                  compact: true,
                  onPressed: () => showCafeCancelTab(
                    context,
                    orderId: order.id,
                    storeId: order.storeId,
                    tableId: '',
                    title: l10n.cafeNoTableGroup,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── The round strip and the menu grid ───────────────────────────────────────

class _OrderPane extends ConsumerWidget {
  const _OrderPane({
    required this.floor,
    required this.storeId,
    required this.tableId,
    required this.sending,
    required this.onSend,
  });

  final CafeFloor floor;
  final String storeId;
  final String? tableId;
  final bool sending;
  final Future<void> Function(String storeId, String tableId) onSend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.s14,
            AgoraTokens.s14,
            AgoraTokens.s14,
            0,
          ),
          child: _RoundStrip(
            floor: floor,
            storeId: storeId,
            tableId: tableId,
            sending: sending,
            onSend: onSend,
          ),
        ),
        const SizedBox(height: AgoraTokens.s10),
        Expanded(
          child: storeId.isEmpty
              ? const _NoStoreHint()
              : _MenuPane(storeId: storeId, tableId: tableId),
        ),
      ],
    );
  }
}

/// The round assembling above the grid (spec §5C: "the round assembled in a
/// 13 px strip above it").
class _RoundStrip extends ConsumerWidget {
  const _RoundStrip({
    required this.floor,
    required this.storeId,
    required this.tableId,
    required this.sending,
    required this.onSend,
  });

  final CafeFloor floor;
  final String storeId;
  final String? tableId;
  final bool sending;
  final Future<void> Function(String storeId, String tableId) onSend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final id = tableId;
    final round = id == null
        ? const <CafePunch>[]
        : (ref.watch(cafeTillRoundProvider)[id] ?? const <CafePunch>[]);

    CafeFloorTable? table;
    for (final candidate in floor.tables) {
      if (candidate.id == id) table = candidate;
    }

    final canSend =
        id != null && storeId.isNotEmpty && round.isNotEmpty && !sending;

    return Container(
      padding: const EdgeInsetsDirectional.all(13),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
        border: Border.all(
          color: palette.hairline(0.13),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // A Wrap, not a Row: the strip carries a title, a figure and two
          // buttons inside a pane that is ~530 px at the 900 px gate this
          // screen opens at, and a Row of non-flex children there is exactly
          // the RenderFlex overflow `flutter analyze` cannot see. A Wrap moves
          // a control to a second run instead, which is also what §10 asks of
          // every height in this suite.
          Wrap(
            spacing: AgoraTokens.s10,
            runSpacing: AgoraTokens.s10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 240),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      table == null
                          ? l10n.cafeTillPickTab
                          : cafeTableName(l10n, table),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      // `cafeProse`, not `localizedStyle`: the strip is the
                      // line a counter reads while both hands are busy, and
                      // `AgoraTokens.arabic` would render the label under it
                      // at 9.5 px (§I asks for the opposite). The `Wrap` and
                      // the 240 px box absorb the extra line box (§10).
                      style: cafeProse(ref, AgoraTokens.title17)
                          .copyWith(color: palette.ink),
                    ),
                    Text(
                      table == null
                          ? l10n.cafeTillPickTabBody
                          : l10n.posMenuThisRoundTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: cafeProse(ref, AgoraTokens.label115)
                          .copyWith(color: palette.inkMuted),
                    ),
                  ],
                ),
              ),
              if (round.isNotEmpty) ...<Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    MoneyText(
                      amount: cafePunchRoundTotal(round),
                      numeralStyle: AgoraTokens.numeral19,
                      currencyStyle: AgoraTokens.label115,
                      color: palette.priceInk,
                    ),
                    // Provisional: the client sends no prices, and the server
                    // prices every line from `products`.
                    Text(
                      l10n.cafeTillProvisionalTotal,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: cafeProse(ref, AgoraTokens.label115)
                          .copyWith(color: palette.inkDim),
                    ),
                  ],
                ),
                CafeButton(
                  label: l10n.cafeTillClearRound,
                  compact: true,
                  onPressed: id == null
                      ? null
                      : () =>
                          ref.read(cafeTillRoundProvider.notifier).clear(id),
                ),
              ],
              CafeButton(
                label: l10n.cafeTillSendToBar,
                icon: Icons.local_cafe_outlined,
                tone: CafeButtonTone.accent,
                onPressed: canSend ? () => onSend(storeId, id) : null,
                disabledReason: id == null
                    ? l10n.cafeTillPickTabBody
                    : round.isEmpty
                        ? l10n.cafeTillRoundEmpty
                        : null,
              ),
            ],
          ),
          if (round.isNotEmpty) ...<Widget>[
            const SizedBox(height: AgoraTokens.s10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final line in round)
                  _PunchChip(tableId: id!, line: line),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// One punched line, with the §9 stepper: drawn at 32 px, tapped at 44.
class _PunchChip extends ConsumerWidget {
  const _PunchChip({required this.tableId, required this.line});

  final String tableId;
  final CafePunch line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final key = cafePunchKeyOf(line);
    final notifier = ref.read(cafeTillRoundProvider.notifier);

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(AgoraTokens.s10, 2, 2, 2),
      decoration: BoxDecoration(
        color: palette.page,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusChip),
        border: Border.all(
          color: palette.hairline(0.15),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 160),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  line.name.trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.label125)
                      .copyWith(color: palette.ink),
                ),
                // The options this line was punched with (batch 2A): two
                // chips of one drink with different options are two lines,
                // and this is how the counter tells them apart.
                if (line.options.isNotEmpty)
                  Text(
                    cafePunchOptionsText(line.options),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: cafeProse(ref, AgoraTokens.label115)
                        .copyWith(color: palette.inkMuted),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          CafeHitArea(
            onTap: () =>
                notifier.setQuantity(tableId, key, line.quantity - 1),
            child: Icon(
              line.quantity <= 1
                  ? Icons.delete_outline
                  : Icons.remove_circle_outline,
              size: AgoraTokens.icon19,
              color: palette.inkSecondary,
            ),
          ),
          Text(
            latinInt(line.quantity),
            style: cafeNumerals(
              TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                height: 1.2,
                color: palette.ink,
              ),
            ),
          ),
          CafeHitArea(
            onTap: () =>
                notifier.setQuantity(tableId, key, line.quantity + 1),
            child: Icon(
              Icons.add_circle_outline,
              size: AgoraTokens.icon19,
              color: palette.accentDeep,
            ),
          ),
        ],
      ),
    );
  }
}

/// The menu: the café's own categories, then the grid the counter punches.
class _MenuPane extends ConsumerWidget {
  const _MenuPane({
    required this.storeId,
    required this.tableId,
    this.isWide = true,
  });

  final String storeId;
  final String? tableId;

  /// False on the phone till: the grid takes the phone's column count and
  /// gap from [PosMenuMetrics], the same arithmetic the QR menu uses.
  final bool isWide;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final itemsAsync = ref.watch(menuItemsProvider(storeId));
    final categoriesAsync = ref.watch(menuCategoriesProvider(storeId));
    final category = ref.watch(cafeTillCategoryProvider);
    // Watched here, in `build` (never inside the `LayoutBuilder` below), so
    // both are ready — and kept alive — by the time a tile is tapped: the
    // store's options (one read, batch 2A) and whether the server charges
    // their prices yet.
    ref.watch(cafeTillOptionsProvider(storeId));
    ref.watch(cafeOptionPricesChargedProvider);

    return itemsAsync.when(
      loading: () =>
          Center(child: CircularProgressIndicator(color: palette.accent)),
      error: (error, stack) => Center(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
          child: Text(
            l10n.posMenuLoadFailed,
            textAlign: TextAlign.center,
            style: ref
                .localizedStyle(AgoraTokens.body135)
                .copyWith(color: palette.inkMuted),
          ),
        ),
      ),
      data: (items) {
        final categories = categoriesAsync.value ?? const <MenuCategory>[];
        // `getCategoriesStream` builds each `MenuCategory.id` from
        // `item.categoryId.trim()`, so the chips and the items are the same
        // strings — matched the way the service matches them
        // (`getMenuItemsByCategoryStream`), trimmed and case-folded, so a row
        // with a stray space or a capital does not fall out of its own chip.
        final wanted = category?.trim().toLowerCase();
        final visible = wanted == null
            ? items
            : items
                .where((item) => item.categoryId.trim().toLowerCase() == wanted)
                .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (categories.isNotEmpty)
              SizedBox(
                height: CafeMetrics.minTapTarget + 6,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AgoraTokens.s14,
                  ),
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: CafeButton(
                        label: l10n.posMenuCategoryAll,
                        compact: true,
                        tone: category == null
                            ? CafeButtonTone.primary
                            : CafeButtonTone.quiet,
                        onPressed: () => ref
                            .read(cafeTillCategoryProvider.notifier)
                            .state = null,
                      ),
                    ),
                    for (final entry in categories)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: CafeButton(
                          label: entry.name,
                          compact: true,
                          tone: category == entry.id
                              ? CafeButtonTone.primary
                              : CafeButtonTone.quiet,
                          onPressed: () => ref
                              .read(cafeTillCategoryProvider.notifier)
                              .state = entry.id,
                        ),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: visible.isEmpty
                  ? Center(
                      child: Padding(
                        padding:
                            const EdgeInsetsDirectional.all(AgoraTokens.s26),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              l10n.posMenuEmptyTitle,
                              textAlign: TextAlign.center,
                              style: ref
                                  .localizedStyle(AgoraTokens.title17)
                                  .copyWith(color: palette.ink),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.posMenuEmptyBody,
                              textAlign: TextAlign.center,
                              style: ref
                                  .localizedStyle(AgoraTokens.body135)
                                  .copyWith(color: palette.inkMuted),
                            ),
                          ],
                        ),
                      ),
                    )
                  : LayoutBuilder(
                      // The grid is measured by the PANE it is in, never by
                      // the window: the rail and the tab column take a third
                      // of the width off, which is how a four-column grid ends
                      // up overflowing a three-column space.
                      builder: (context, constraints) {
                        const inset = AgoraTokens.s14;
                        final paneWidth = (constraints.maxWidth - inset * 2)
                            .clamp(0.0, 4000.0)
                            .toDouble();
                        return GridView.builder(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            inset,
                            0,
                            inset,
                            AgoraTokens.s22,
                          ),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: PosMenuMetrics.columnsFor(
                              paneWidth,
                              isWide: isWide,
                            ),
                            crossAxisSpacing:
                                PosMenuMetrics.gapFor(isWide: isWide),
                            mainAxisSpacing:
                                PosMenuMetrics.gapFor(isWide: isWide),
                            mainAxisExtent: _tileExtent(context),
                          ),
                          itemCount: visible.length,
                          itemBuilder: (context, index) => _PunchTile(
                            item: visible[index],
                            enabled: tableId != null,
                            onPunch: () => _punchItem(
                              context,
                              ref,
                              tableId: tableId!,
                              storeId: storeId,
                              item: visible[index],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  /// A punch tile is shorter than the shopper grid's: no description line, and
  /// a smaller photo, because a counter reads a name and a price. Budgeted the
  /// way [PosMenuMetrics.tileExtent] budgets its own — name (≈19) + price
  /// (≈23) = 42 of type, and only the type scales with the reader's setting.
  double _tileExtent(BuildContext context) =>
      88 + AgoraTokens.s10 + (42 * PosMenuMetrics.textScaleOf(context)) + 20 + 6;
}

/// One item, as a button that punches it onto the round.
///
/// Not [MenuItemCard]: that tile takes its price colour from
/// `AgoraTokens.accentOn` and its border from `AgoraTokens.hairlineOn`, which
/// are the shopper app's blue on a warm café card. Spec §3 is explicit that
/// staff surfaces use the café palette only, and §9 pins which of the two
/// accent inks may carry a price on a light ground. The ARITHMETIC is shared:
/// the column count and the text-scale rule come from [PosMenuMetrics].
class _PunchTile extends ConsumerWidget {
  const _PunchTile({
    required this.item,
    required this.enabled,
    required this.onPunch,
  });

  final MenuItem item;
  final bool enabled;
  final VoidCallback onPunch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    final tile = Material(
      color: palette.card,
      borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onPunch : null,
        child: Container(
          padding: const EdgeInsetsDirectional.all(AgoraTokens.s10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
            border: Border.all(
              color: palette.hairline(0.13),
              width: AgoraTokens.hairlineWidth,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                height: 88,
                width: double.infinity,
                child: AdaptiveRemoteImage(
                  imageUrl: item.imageUrl ?? '',
                  borderRadius: BorderRadius.circular(AgoraTokens.r12),
                  placeholderIcon: Icons.restaurant_menu_outlined,
                  errorIcon: Icons.broken_image_outlined,
                ),
              ),
              const SizedBox(height: AgoraTokens.s10),
              Text(
                item.name.trim(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.title14)
                    .copyWith(color: palette.ink),
              ),
              const Spacer(),
              MoneyText(
                amount: item.price,
                numeralStyle: AgoraTokens.numeral17,
                currencyStyle: AgoraTokens.label115.copyWith(fontSize: 10),
                color: palette.priceInk,
              ),
            ],
          ),
        ),
      ),
    );

    if (enabled) return tile;
    return Tooltip(
      message: l10n.cafeTillPickTabBody,
      child: Opacity(opacity: 0.5, child: tile),
    );
  }
}

// ── Options at the till (batch 2A, 2026-09-21) ──────────────────────────────

/// Punches [item] onto [tableId]'s round: straight away when it has no
/// options (every item until `product_options` is applied), else through the
/// picker with each kind's default preselected.
///
/// The options go on the punch as `{kind: name}`, the shape the guest sheet
/// writes into `CartItem.customizations`, so `posSubmitItemsPayload` sends
/// them the same way and the server keys the line on them. Their price-on-top
/// is added to the provisional figure only while the server charges it.
Future<void> _punchItem(
  BuildContext context,
  WidgetRef ref, {
  required String tableId,
  required String storeId,
  required MenuItem item,
}) async {
  // Everything read off `ref` is read before the first await: the tile's
  // element may be rebuilt away while the picker is open.
  final round = ref.read(cafeTillRoundProvider.notifier);
  final charged = ref.read(cafeOptionPricesChargedProvider).value == true;
  final optionsAsync = ref.read(cafeTillOptionsProvider(storeId));
  final pending = optionsAsync.hasValue
      ? null
      : ref.read(cafeTillOptionsProvider(storeId).future);

  var byProduct = optionsAsync.value;
  if (pending != null) {
    try {
      byProduct = await pending;
    } catch (_) {
      byProduct = const <String, List<CafeGuestOption>>{};
    }
  }
  final options = byProduct?[item.id] ?? const <CafeGuestOption>[];

  if (options.isEmpty) {
    round.punch(
      tableId,
      CafePunch(
        productId: item.id,
        name: item.name,
        menuPrice: item.price,
        imageUrl: item.imageUrl,
      ),
    );
    return;
  }

  if (!context.mounted) return;
  final chosen = await showModalBottomSheet<List<CafeGuestOption>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => CafeSurface(
      child: CafeSheetFrame(
        child: _OptionPicker(item: item, options: options, charged: charged),
      ),
    ),
  );
  if (chosen == null) return;

  final onTop = charged
      ? chosen.fold<double>(0, (sum, option) => sum + option.priceOnTop)
      : 0.0;
  round.punch(
    tableId,
    CafePunch(
      productId: item.id,
      name: item.name,
      menuPrice: item.price + onTop,
      options: <String, String>{
        for (final option in chosen) option.kind: option.name,
      },
      imageUrl: item.imageUrl,
    ),
  );
}

/// The compact picker: one row of choices per kind the item has, each kind's
/// default already chosen, and "Add to the round" — so the default is one tap.
class _OptionPicker extends ConsumerStatefulWidget {
  const _OptionPicker({
    required this.item,
    required this.options,
    required this.charged,
  });

  final MenuItem item;
  final List<CafeGuestOption> options;

  /// Whether the server charges price-on-top (v2). While false no "+10" is
  /// drawn and nothing is added: the line records the option, and costs the
  /// item price.
  final bool charged;

  @override
  ConsumerState<_OptionPicker> createState() => _OptionPickerState();
}

class _OptionPickerState extends ConsumerState<_OptionPicker> {
  /// Taps, by kind. A kind with no tap resolves to its default.
  final Map<String, String> _chosen = <String, String>{};

  List<CafeGuestOption> get _resolved => <CafeGuestOption>[
        for (final kind in cafeGuestOptionKinds)
          if (cafeTillOptionFor(widget.options, kind, _chosen[kind]) != null)
            cafeTillOptionFor(widget.options, kind, _chosen[kind])!,
      ];

  @override
  Widget build(BuildContext context) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final resolved = _resolved;
    final pricedExtras =
        widget.options.any((option) => option.priceOnTop > 0);
    final unit = widget.item.price +
        (widget.charged
            ? resolved.fold<double>(0, (sum, option) => sum + option.priceOnTop)
            : 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                widget.item.name.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: cafeProse(ref, AgoraTokens.title17)
                    .copyWith(color: palette.ink),
              ),
            ),
            const SizedBox(width: AgoraTokens.s10),
            MoneyText(
              amount: unit,
              numeralStyle: AgoraTokens.numeral19,
              currencyStyle: AgoraTokens.label115,
              color: palette.priceInk,
            ),
          ],
        ),
        for (final kind in cafeGuestOptionKinds)
          if (widget.options.any((option) => option.kind == kind)) ...<Widget>[
            const SizedBox(height: AgoraTokens.s14),
            Text(
              cafeGuestOptionKindLabel(l10n, kind),
              style: cafeProse(ref, AgoraTokens.label125)
                  .copyWith(color: palette.inkSecondary),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final option
                    in widget.options.where((option) => option.kind == kind))
                  CafeButton(
                    // "+10" only while the server charges it; the figure is
                    // Western digits (`latinPrice`), the currency word is the
                    // unit figure's above.
                    label: widget.charged && option.priceOnTop > 0
                        ? '${option.name} +${latinPrice(option.priceOnTop)}'
                        : option.name,
                    compact: true,
                    tone: identical(
                      cafeTillOptionFor(widget.options, kind, _chosen[kind]),
                      option,
                    )
                        ? CafeButtonTone.primary
                        : CafeButtonTone.quiet,
                    onPressed: () =>
                        setState(() => _chosen[kind] = option.name),
                  ),
              ],
            ),
          ],
        if (!widget.charged && pricedExtras) ...<Widget>[
          const SizedBox(height: AgoraTokens.s10),
          Text(
            l10n.cafeTillExtrasNotCharged,
            style: cafeProse(ref, AgoraTokens.label115)
                .copyWith(color: palette.inkMuted),
          ),
        ],
        const SizedBox(height: AgoraTokens.s16),
        CafeButton(
          label: l10n.cafeTillOptionAdd,
          icon: Icons.add,
          tone: CafeButtonTone.accent,
          expand: true,
          onPressed: () => Navigator.of(context).pop(resolved),
        ),
      ],
    );
  }
}

// ── The phone till (café pass 1, 2026-09-21) ────────────────────────────────
//
// §5C draws the till at 1194 × 834 only, and until this pass a phone could not
// reach it at all — so "Seat guests" on a phone sent staff through the GUEST
// menu. This is the same till in one column, built from the same parts and
// the same providers, with the same `_send`:
//
//   the tab    which tab is being punched, its status step, and "Open tabs"
//              — a sheet holding the wide screen's whole tab column (open
//              tabs by wait, the "No table" group, the free tables)
//   the grid   `_MenuPane` at the phone's column count
//   the round  `_RoundStrip` pinned under the grid: the punched lines with
//              their steppers, the provisional figure, and "Send to the bar"
//
// The rail's five jobs are the phone tab bar's four (Floor · Till · Menu ·
// Trade) plus the wall toggle in the shell's app bar.

/// The height the round strip may take on a phone before it scrolls, as a
/// share of the screen: enough for four or five punched lines, and never so
/// much that the grid it is punched from disappears.
const double _phoneRoundShare = 0.42;

class _PhoneTill extends ConsumerWidget {
  const _PhoneTill({
    required this.floor,
    required this.storeId,
    required this.tableId,
    required this.lateMinutes,
    required this.now,
    required this.sending,
    required this.onSend,
  });

  final CafeFloor floor;
  final String storeId;
  final String? tableId;
  final int? lateMinutes;
  final DateTime now;
  final bool sending;
  final Future<void> Function(String storeId, String tableId) onSend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final maxRound = MediaQuery.sizeOf(context).height * _phoneRoundShare;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.s14,
            AgoraTokens.s10,
            AgoraTokens.s14,
            0,
          ),
          child: _PhoneTabPicker(
            floor: floor,
            tableId: tableId,
            lateMinutes: lateMinutes,
            now: now,
          ),
        ),
        const SizedBox(height: AgoraTokens.s10),
        Expanded(
          child: storeId.isEmpty
              ? const _NoStoreHint()
              : _MenuPane(storeId: storeId, tableId: tableId, isWide: false),
        ),
        Container(
          decoration: BoxDecoration(
            color: palette.page,
            border: BorderDirectional(
              top: BorderSide(
                color: palette.hairline(0.13),
                width: AgoraTokens.hairlineWidth,
              ),
            ),
          ),
          constraints: BoxConstraints(maxHeight: maxRound),
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.all(AgoraTokens.s10),
            child: _RoundStrip(
              floor: floor,
              storeId: storeId,
              tableId: tableId,
              sending: sending,
              onSend: onSend,
            ),
          ),
        ),
      ],
    );
  }
}

/// The phone's tab line: the chosen table (or "Choose a tab"), where its tab
/// has got to, its one status step, and the button that opens every tab.
class _PhoneTabPicker extends ConsumerWidget {
  const _PhoneTabPicker({
    required this.floor,
    required this.tableId,
    required this.lateMinutes,
    required this.now,
  });

  final CafeFloor floor;
  final String? tableId;
  final int? lateMinutes;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    CafeFloorTable? table;
    for (final candidate in floor.tables) {
      if (candidate.id == tableId) table = candidate;
    }
    final tab = table?.tab;
    final making = tab == null ? null : cafeTabStatusWord(l10n, tab.status);
    final strays = floor.tabsWithoutTable.length;

    final subtitle = table == null
        ? l10n.cafeTillPickTabBody
        : tab == null
            ? l10n.cafeNoTabOpen
            : making ??
                l10n.cafeOpenedAt(cafeClockTime(context, tab.openedAt));

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s10),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
        border: Border.all(
          color: palette.hairline(0.13),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      table == null
                          ? l10n.cafeTillPickTab
                          : cafeTableName(l10n, table),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: cafeProse(ref, AgoraTokens.title17)
                          .copyWith(color: palette.ink),
                    ),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: cafeProse(ref, AgoraTokens.label115)
                          .copyWith(color: palette.inkMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              CafeButton(
                label: strays > 0
                    ? '${l10n.cafeOpenTabs} · ${latinInt(floor.openTabs + strays)}'
                    : '${l10n.cafeOpenTabs} · ${latinInt(floor.openTabs)}',
                icon: Icons.list_alt_outlined,
                compact: true,
                onPressed: () => _showPhoneTabSheet(
                  context,
                  lateMinutes: lateMinutes,
                ),
              ),
            ],
          ),
          if (tab != null && cafeTabNextStatus(tab.status) != null) ...<Widget>[
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: CafeTabStatusStep(
                orderId: tab.orderId,
                status: tab.status,
                storeId: table?.storeId ?? '',
                tableId: tab.tableId,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Every tab, in a sheet: the wide screen's own tab column, re-read live so a
/// status step taken inside the sheet shows at once. Choosing a tab or a free
/// table closes it.
void _showPhoneTabSheet(BuildContext context, {required int? lateMinutes}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => CafeSurface(
      child: Consumer(
        builder: (context, ref, _) {
          final palette = CafePalette.of(context);
          final floor = ref.watch(cafeFloorProvider).value ?? CafeFloor.empty;
          final now = ref.watch(cafeNowProvider).value ?? DateTime.now();
          final selected = ref.watch(cafeTillTargetProvider);
          return SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.8,
            child: ClipRRect(
              borderRadius: const BorderRadiusDirectional.only(
                topStart: Radius.circular(CafeMetrics.radiusShellPhone),
                topEnd: Radius.circular(CafeMetrics.radiusShellPhone),
              ).resolve(Directionality.of(context)),
              child: Material(
                color: palette.card,
                child: _TabColumn(
                  floor: floor,
                  lateMinutes: lateMinutes,
                  now: now,
                  selected: selected,
                  onPicked: () => Navigator.of(sheetContext).pop(),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

// ── States ──────────────────────────────────────────────────────────────────

/// Nothing to punch into: no store, which on this screen means no table.
class _NoStoreHint extends ConsumerWidget {
  const _NoStoreHint();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              l10n.posFloorEmptyTitle,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.title17)
                  .copyWith(color: palette.ink),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.posFloorEmptyBody,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.body135)
                  .copyWith(color: palette.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _TillFailed extends ConsumerWidget {
  const _TillFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              l10n.posFloorLoadFailed,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.title17)
                  .copyWith(color: palette.ink),
            ),
            const SizedBox(height: AgoraTokens.s14),
            CafeButton(label: l10n.retry, onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
