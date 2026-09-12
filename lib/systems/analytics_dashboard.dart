// DIRECTION CONTRACT — Analytics, the café/POS suite's one owner-facing screen
//
// NOT IN THE SPEC. The 26-screen redesign is entirely marketplace: 1a–1f,
// 2a–2i, 3a–3c, 4a–4h contain no analytics surface at all. This screen extends
// the system rather than implementing a drawing, and it borrows its whole
// vocabulary from screen 3c — the same KPI card (eyebrow · numeral plate · up
// to two captions), the same `RankedPanel` shell, the same 6px `r3` bar, the
// same "goods only" money labelling — because 3c is the page this one opens
// from and the two must read as one product. Nothing new is invented that 3c
// already had a shape for.
//
// THESIS: "What the shop took, and when." The numbers an owner can act on are
//   the day's takings, the running total and the shape of the last fortnight;
//   everything else on the old screen was either a duplicate of those or a
//   figure nobody wrote. The chart is the centre of the page because the
//   totals are answered by the cards above it in one sweep.
//
// OWN-WORLD: The page is themed throughout — `colorScheme` roles,
//   `hairlineOn(context)`, `accentOn(context)` — in both light and dark. The
//   only filled accent is the bar mark and the rank chip, and neither carries
//   text; where accent does carry text it is `AgoraTokens.onAccent` navy.
//   This screen is *pushed* (from 2h's action grid and 3c's side nav), not a
//   shell tab, so it takes a back affordance rather than 3c's side rail —
//   see the note on `DashboardDesktopNav` below.
//
// HONESTY — every figure and where it comes from:
//   · Today's takings / today's orders — `orders` rows for this store, bucketed
//     by LOCAL date. The repository used to bucket by the UTC date and compare
//     it against a local "today", so in Cairo every order placed before 03:00
//     fell out of the day; that is fixed at source, which is also what
//     `dashboard_data.dart` was working around.
//   · Total takings / total orders / average order — the same rows, cancelled
//     and refunded orders EXCLUDED. They used to be counted as revenue. The
//     excluded count is printed rather than hidden.
//   · Every money figure is the GOODS SUBTOTAL. `orders.total_price` is
//     SUM(price × quantity); `orders.delivery_fee` does not exist until
//     `20260912_add_order_delivery_fee.sql` is applied. Labelled "goods only",
//     the same words 3c uses for the same column.
//   · The period is read from the rows (`min`/`max` of `created_at`), never
//     assumed. A read that hit the 1,000-row ceiling says "the most recent
//     1,000 orders" instead of claiming an all-time total it does not have.
//   · Busiest hour is the mode of the local order hour across the whole read,
//     and the caption says how many orders sit in it so a "peak" of two is not
//     mistaken for a pattern. It used to be the UTC hour, three hours out.
//   · Most ordered items come from `order_items` (which the store owner can
//     read — `order_items_access`), falling back to the `items` JSON on the
//     order. When neither exists the panel says the breakdown was not recorded
//     rather than showing an empty list that reads as "you sold nothing".
//   · This store's rows are ALL its rows: `getStoreAnalytics` filters on
//     `store_id` alone, so a coffee shop's counter orders and its marketplace
//     delivery orders are in the same totals. The orders card says the mix.
//
// DELIBERATELY NOT DRAWN:
//   · "Avg order time" — `AnalyticsData.averageOrderTime` is hard-coded 0 and
//     always was. The only column that could feed it, `deliveries.actual_time`,
//     is written by nothing in `lib/`, so the card could only ever read "N/A".
//     A KPI slot that can never hold a number is a dead number in a nicer card.
//   · "Orders over time" as a second chart. It plotted `dailyOrders` against
//     the same days as the revenue chart — revenue is orders × average order,
//     so the two curves are the same shape, and the pair invited reading them
//     as a dual-axis chart, which they are not. The per-day order count is in
//     each day's tooltip instead, where it answers "why was that day tall".
//   · The raw `error.toString()` the old error state printed. A PostgREST
//     string is not something to show a shopkeeper in either language.
//
// THE CHART, AND HOW IT MIRRORS
//   Built from `AgoraTokens` — a `Row` of one column per day — rather than
//   from `fl_chart`, which this file used to import. Three reasons, in order:
//   1. RTL. fl_chart lays its axis titles out in drawing order and ignores the
//      ambient `Directionality`; a plain `Row` mirrors for free, so Arabic gets
//      the oldest day at the RIGHT and the newest at the LEFT, which is the
//      correct reading order for the script. The end labels are a
//      `spaceBetween` Row, so "oldest" and "newest" swap with it. Bars grow
//      vertically and carry no reading direction, so they do not mirror.
//      Numerals inside labels are pinned `TextDirection.ltr`, per the spec's
//      rule that figures stay Western in both languages.
//   2. The old charts attributed every bar to the wrong day. `barGroups` used
//      `dailyRevenue.entries` in map-insertion order while the axis labels used
//      `keys.toList()..sort()`, so unless the database happened to return rows
//      already sorted, bar N carried date N of a different ordering. Making a
//      day's bar and a day's label one widget makes that defect impossible.
//      (Both old charts had it.)
//   3. The axis was sparse: only days that had an order existed as keys, drawn
//      equally spaced, so three quiet days rendered as adjacent bars. The axis
//      here is dense over a stated window.
//   Per the dataviz rules: one series so no legend (the panel title names it);
//   one colour for every bar, never a value ramp; marks capped at 24px with the
//   band's leftover left as air; a 4px rounded data-end square at the baseline;
//   solid hairline grid, never dashed; labels selective — the two ends of the
//   axis and the plot ceiling, with the peak named in prose — never a number on
//   every bar; the tooltip enhances and never gates, because the busiest day
//   and its takings are also written in the caption.
//
// WIDTHS THIS WAS BUILT AGAINST (3c's arithmetic)
//   Desktop inner = viewport − 2×32, capped at the 1376 spine and centred.
//   Split = chart column (flex, floor 440) + 436 items panel, gap 28 → 904.
//   KPI goes four-up at 860 and two-up below: money plates are wider than 3c's
//   rank plates, so the floor is 860, not 3c's 720.
//   1440: inner 1376 → KPI 332 (300 inside); chart column 912, panel 876 wide.
//   1280: inner 1216 → KPI 292; chart column 752, panel 716.
//   1272: inner 1208 → KPI 290; chart column 744, panel 708.
//   1024 (POS tablet, landscape): inner 960 → KPI 228 (196 inside); chart
//        column 496, panel interior 460 → 14 slots of 32.9, bars at the 24 cap.
//   900:  inner 836 → under both floors: KPI two-up at 410, panels stacked at
//        836. This is the narrowest desktop composition.
//   899:  the mobile composition, clamped to the 424 frame.
//   424:  interior 388 → KPI two-up 186 (154 inside); panel interior 352 → 14
//        slots of 25.1, bars 22.1 with a 3px gap.
//   320:  interior 284 → KPI 134 (102 inside); panel interior 248 → slots 17.7,
//        bars 14.7. Every numeral plate is inside `withNoTextScaling` +
//        `FittedBox`, so Arabic at 1.3× shrinks the figure rather than bursting
//        the card.
//
// NEEDS A PARAMETER ELSEWHERE (not changed here — `lib/ui/store/**` is shipped
//   2h/3c work): `DashboardDesktopNav` hard-codes `selected: true` on its
//   Overview row, so this screen cannot reuse the rail without lighting the
//   wrong destination. It wants a `selected` field on `_NavRow` lifted to a
//   parameter of `DashboardDesktopNav` before any second desktop business
//   screen can share it.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../Widgets/adaptive_appbar.dart';
import '../Widgets/design_tokens.dart';
import '../helpers/localization_helper.dart';
import '../l10n/app_localizations.dart';
import '../ui/pages/User/orders_data.dart' show orderPriceNumerals;
import '../ui/pages/explore/web/ranked_desktop_kit.dart';
import 'providers.dart';

// ── Measurements ────────────────────────────────────────────────────────────

/// 3c's "KPI row 4 cards pad 16 r16 gap 16".
const double _cardPad = AgoraTokens.s16;
const double _cardGap = AgoraTokens.s16;

/// Four-up floor. 3c uses 720 because its plates hold "#12 ▲2"; a money plate
/// holds "12,345", so this row needs more. At 860 a card is 197 wide and 165
/// inside its padding, which is where a six-figure sum at [AgoraTokens.numeral24]
/// stops needing `FittedBox` to shrink it.
const double _fourUpMinWidth = 860;

/// The narrowest the chart column may be beside the items panel. At 440 the
/// panel is 404 inside `RankedPanel`'s 18 padding, giving the fortnight 28.8px
/// slots — still above the bar cap, so the marks do not thin.
const double _minChartColumn = 440;

const double _itemsColumn = AgoraTokens.webSideColumnMax;

const double _splitFloor =
    _minChartColumn + AgoraTokens.webColumnGapMax + _itemsColumn;

/// The window the chart covers. One fortnight, at every width, so a tablet
/// rotating between 1024 and 768 does not change what the chart is *of*. It
/// also keeps the hit target usable: 14 slots across the 352 mobile panel is
/// 25px a slot, against 12px if the old all-time axis had been made dense.
const int _chartDays = 14;

/// Mark geometry. Capped rather than filling the slot — the leftover is air.
const double _barMaxWidth = 24;
const double _barGap = 3;
const double _barCapRadius = 4;

const double _plotHeightMobile = 140;
const double _plotHeightWide = 184;

/// How many rows the item board shows before it stops. Ten was the old number
/// and made the panel taller than the chart beside it.
const int _topItemCount = 8;

// ── Screen ──────────────────────────────────────────────────────────────────

class AnalyticsDashboard extends StatelessWidget {
  final String storeId;

  const AnalyticsDashboard({
    super.key,
    required this.storeId,
  });

  @override
  Widget build(BuildContext context) {
    // Branched on the constraints this route was handed, not on `MediaQuery`,
    // so the screen composes correctly inside a shell or a split view.
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= AgoraTokens.webBreakpoint;
        return wide
            ? _DesktopAnalytics(storeId: storeId)
            : _MobileAnalytics(storeId: storeId);
      },
    );
  }
}

/// Below the web breakpoint: the 424 frame, an app bar, one column.
class _MobileAnalytics extends ConsumerWidget {
  final String storeId;

  const _MobileAnalytics({required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final analytics = ref.watch(analyticsProvider(storeId));

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AdaptiveAppBar(
        title: Text(l10n.analyticsDashboard),
        automaticallyImplyLeading: true,
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: l10n.refresh,
            onPressed: () => ref.invalidate(analyticsProvider(storeId)),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          // min(424, viewport): a clamp on a tablet, a no-op on a 320 phone.
          child: SizedBox(
            width: AgoraTokens.mobileFrame.width,
            child: _Body(
              storeId: storeId,
              analytics: analytics,
              wide: false,
              padding: EdgeInsetsDirectional.fromSTEB(
                AgoraTokens.mobilePageInset,
                AgoraTokens.s16,
                AgoraTokens.mobilePageInset,
                AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// At and above the web breakpoint: a masthead, the KPI row, and the chart
/// beside the item board once there is room for both.
class _DesktopAnalytics extends ConsumerWidget {
  final String storeId;

  const _DesktopAnalytics({required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final analytics = ref.watch(analyticsProvider(storeId));

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: _Body(
          storeId: storeId,
          analytics: analytics,
          wide: true,
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AgoraTokens.webContentInset,
            vertical: AgoraTokens.s26,
          ),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  final String storeId;
  final AsyncValue<AnalyticsData> analytics;
  final bool wide;
  final EdgeInsetsDirectional padding;

  const _Body({
    required this.storeId,
    required this.analytics,
    required this.wide,
    required this.padding,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = analytics.valueOrNull;

    final Widget content;
    if (analytics.hasError && data == null) {
      content = _Message(
        icon: Icons.wifi_off_rounded,
        title: AppLocalizations.of(context)!.errorLoadingAnalytics,
        body: null,
        onRetry: () => ref.invalidate(analyticsProvider(storeId)),
      );
    } else if (data == null) {
      content = const _Loading();
    } else if (data.totalOrders == 0 && data.cancelledOrders == 0) {
      content = _Message(
        icon: Icons.insights_outlined,
        title: AppLocalizations.of(context)!.noDataAvailable,
        body: AppLocalizations.of(context)!.completeSomeOrdersToSeeAnalytics,
      );
    } else if (data.totalOrders == 0) {
      // Different from "no orders yet", and the owner needs to know which.
      content = _Message(
        icon: Icons.remove_shopping_cart_outlined,
        title: AppLocalizations.of(context)!.analyticsAllCancelledTitle,
        body: AppLocalizations.of(context)!.analyticsAllCancelledBody,
      );
    } else {
      content = _Figures(data: data, wide: wide);
    }

    return SingleChildScrollView(
      padding: padding,
      physics: const AlwaysScrollableScrollPhysics(),
      child: wide
          ? Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final double inner =
                      constraints.maxWidth > AgoraTokens.webSpineMax
                          ? AgoraTokens.webSpineMax
                          : constraints.maxWidth;
                  return ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: inner),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _Masthead(storeId: storeId, data: data),
                        const SizedBox(height: AgoraTokens.s22),
                        content,
                      ],
                    ),
                  );
                },
              ),
            )
          : content,
    );
  }
}

/// Desktop only: the page's name, the period it covers, and the way back.
class _Masthead extends ConsumerWidget {
  final String storeId;
  final AnalyticsData? data;

  const _Masthead({required this.storeId, required this.data});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final subline = data == null ? null : _periodLine(context, l10n, data!);

    final titleStyle = AgoraTokens.isArabic(context)
        ? AgoraTokens.arabic(AgoraTokens.displayMobile30)
        : AgoraTokens.displayMobile30.copyWith(letterSpacing: -0.5);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const _BackButton(),
        const SizedBox(width: AgoraTokens.s14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l10n.analyticsDashboard,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: titleStyle.copyWith(color: theme.colorScheme.onSurface),
              ),
              if (subline != null) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  subline,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref.localizedStyle(AgoraTokens.body135).copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: AgoraTokens.s14),
        Padding(
          padding: const EdgeInsetsDirectional.only(top: 2),
          child: IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: l10n.refresh,
            onPressed: () => ref.invalidate(analyticsProvider(storeId)),
          ),
        ),
      ],
    );
  }
}

/// `Icons.arrow_back` is `matchTextDirection`; it mirrors itself.
class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context)!.back;
    final theme = Theme.of(context);

    // Not `excludeSemantics`: the `InkWell`'s tap action has to survive, or a
    // screen reader gets a button it cannot press. Same shape as 4b's.
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: Material(
          color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
          shape: CircleBorder(
            side: BorderSide(color: AgoraTokens.hairlineOn(context)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              } else {
                context.go('/');
              }
            },
            child: SizedBox(
              width: AgoraTokens.iconButton34,
              height: AgoraTokens.iconButton34,
              child: Icon(
                Icons.arrow_back,
                size: AgoraTokens.icon19,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The KPI row, the chart and the item board.
class _Figures extends StatelessWidget {
  final AnalyticsData data;
  final bool wide;

  const _Figures({required this.data, required this.wide});

  @override
  Widget build(BuildContext context) {
    final chart = _RevenuePanel(data: data, wide: wide);
    final items = _TopItemsPanel(data: data);

    return LayoutBuilder(
      builder: (context, constraints) {
        final split = wide && constraints.maxWidth >= _splitFloor;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (!wide) ...<Widget>[
              _MobilePeriodLine(data: data),
              const SizedBox(height: AgoraTokens.s14),
            ],
            _KpiRow(data: data),
            SizedBox(height: wide ? AgoraTokens.s22 : AgoraTokens.s14),
            if (split)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(child: chart),
                  const SizedBox(width: AgoraTokens.webColumnGapMax),
                  SizedBox(width: _itemsColumn, child: items),
                ],
              )
            else ...<Widget>[
              chart,
              const SizedBox(height: AgoraTokens.s18),
              items,
            ],
          ],
        );
      },
    );
  }
}

/// The period statement, on mobile, where there is no masthead to carry it.
class _MobilePeriodLine extends ConsumerWidget {
  final AnalyticsData data;

  const _MobilePeriodLine({required this.data});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final line = _periodLine(context, l10n, data);
    if (line == null) return const SizedBox.shrink();

    return Text(
      line,
      style: ref.localizedStyle(AgoraTokens.body13).copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
    );
  }
}

// ── KPIs ────────────────────────────────────────────────────────────────────

class _KpiRow extends StatelessWidget {
  final AnalyticsData data;

  const _KpiRow({required this.data});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final money = '${l10n.egp} · ${l10n.dashboardGoodsOnly}';

    final cards = <Widget>[
      _Card(
        eyebrow: l10n.todaysPerformance,
        value: _MoneyPlate(value: data.todayRevenue),
        caption: money,
        secondCaption: l10n.ordersCountSummary(data.todayOrders),
      ),
      _Card(
        eyebrow: l10n.totalRevenueLabel,
        value: _MoneyPlate(value: data.totalRevenue),
        caption: money,
      ),
      _Card(
        eyebrow: l10n.totalOrdersLabel,
        value: _CountPlate(value: data.totalOrders),
        // Two true things about the same count, in order of consequence: what
        // was left out, then what is mixed in.
        caption: data.cancelledOrders > 0
            ? l10n.analyticsCancelledExcluded(data.cancelledOrders.toString())
            : null,
        secondCaption:
            data.inStoreOrders > 0 && data.inStoreOrders < data.totalOrders
                ? l10n.analyticsOrderMix(
                    data.inStoreOrders.toString(),
                    (data.totalOrders - data.inStoreOrders).toString(),
                  )
                : null,
      ),
      _Card(
        eyebrow: l10n.avgOrderValueLabel,
        value: _MoneyPlate(value: data.averageOrderValue),
        caption: money,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= _fourUpMinWidth ? 4 : 2;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var start = 0; start < cards.length; start += columns) ...[
              if (start > 0) const SizedBox(height: _cardGap),
              // Equalised to the tallest card in the row: captions differ in
              // length and a ragged row reads as unrelated boxes.
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (var column = 0; column < columns; column++) ...[
                      if (column > 0) const SizedBox(width: _cardGap),
                      Expanded(
                        child: start + column < cards.length
                            ? cards[start + column]
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// 3c's KPI card, unchanged: eyebrow, a numeral plate, up to two captions.
class _Card extends ConsumerWidget {
  final String eyebrow;
  final Widget value;
  final String? caption;
  final String? secondCaption;

  const _Card({
    required this.eyebrow,
    required this.value,
    this.caption,
    this.secondCaption,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsetsDirectional.all(_cardPad),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withOpacity(
          theme.brightness == Brightness.dark ? 0.35 : 0.5,
        ),
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(
          color: AgoraTokens.hairlineOn(context),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            ref.eyebrow(eyebrow),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref.localizedStyle(AgoraTokens.eyebrow10).copyWith(
                  color: muted,
                ),
          ),
          const SizedBox(height: AgoraTokens.s10),
          value,
          if (caption != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              caption!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.label115)
                  .copyWith(color: muted),
            ),
          ],
          if (secondCaption != null) ...<Widget>[
            // 6 from the plate, 2 from a caption above it — a card that has
            // only a second line must not sit tighter than one that has both.
            SizedBox(height: caption == null ? 6.0 : 2.0),
            Text(
              secondCaption!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.label115)
                  .copyWith(color: muted),
            ),
          ],
        ],
      ),
    );
  }
}

/// A sum of money, bare. The currency and the "goods only" qualifier are in the
/// caption under it rather than on the plate: at the two-up floor a plate
/// carrying "12,345 EGP" is 40% wider than the card that holds it.
///
/// [AgoraTokens.numeral24] rather than 3c's 30 for the same reason — a money
/// plate holds more glyphs than a rank plate.
class _MoneyPlate extends StatelessWidget {
  final double value;

  const _MoneyPlate({required this.value});

  @override
  Widget build(BuildContext context) {
    return _Plate(
      text: orderPriceNumerals(value),
      color: AgoraTokens.accentOn(context),
    );
  }
}

class _CountPlate extends StatelessWidget {
  final int value;

  const _CountPlate({required this.value});

  @override
  Widget build(BuildContext context) {
    return _Plate(
      text: orderPriceNumerals(value.toDouble()),
      color: Theme.of(context).colorScheme.onSurface,
    );
  }
}

/// `withNoTextScaling` keeps a 24/900 figure from bursting its card at 1.3×;
/// `FittedBox` covers the 102px floor at a 320 viewport.
class _Plate extends StatelessWidget {
  final String text;
  final Color color;

  const _Plate({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withNoTextScaling(
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            text,
            textDirection: TextDirection.ltr,
            maxLines: 1,
            style: AgoraTokens.numerals(AgoraTokens.numeral24)
                .copyWith(color: color),
          ),
        ),
      ),
    );
  }
}

// ── The chart ───────────────────────────────────────────────────────────────

/// One day of the window.
class _Day {
  final DateTime date;
  final double revenue;
  final int orders;

  const _Day({
    required this.date,
    required this.revenue,
    required this.orders,
  });
}

/// A dense fortnight ending today, or ending today but starting at the first
/// order when the shop is younger than that.
///
/// Dense is the point: `dailyRevenue` holds a key only for days that had an
/// order, so drawing its entries would put three quiet days side by side and
/// call it a week.
List<_Day> _window(AnalyticsData data, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  var start = today.subtract(const Duration(days: _chartDays - 1));

  final first = data.firstOrderAt;
  if (first != null) {
    final firstDay = DateTime(first.year, first.month, first.day);
    if (firstDay.isAfter(start)) start = firstDay;
  }

  // A row with a future `created_at` — a skewed clock, a seeded row — would
  // otherwise push the window start past today and produce no days at all,
  // so the panel would read "no takings in this window" while the cards above
  // it showed real money. Clamped, the window is never empty, which is also
  // what the axis's end labels depend on.
  if (start.isAfter(today)) start = today;

  final days = <_Day>[];
  for (var day = start;
      !day.isAfter(today);
      day = day.add(const Duration(days: 1))) {
    final key = _dateKey(day);
    days.add(
      _Day(
        date: day,
        revenue: data.dailyRevenue[key] ?? 0,
        orders: data.dailyOrders[key] ?? 0,
      ),
    );
  }
  return days;
}

/// The key shape `AnalyticsRepository` buckets by — a LOCAL calendar date.
String _dateKey(DateTime day) =>
    '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

class _RevenuePanel extends ConsumerWidget {
  final AnalyticsData data;
  final bool wide;

  const _RevenuePanel({required this.data, required this.wide});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;

    final days = _window(data, DateTime.now());
    final covered = days.length >= _chartDays
        ? l10n.analyticsLastDays(days.length.toString())
        : l10n.analyticsSinceFirstOrder;

    var peak = 0.0;
    _Day? peakDay;
    for (final day in days) {
      if (day.revenue > peak) {
        peak = day.revenue;
        peakDay = day;
      }
    }

    final captions = <String>[
      if (peakDay != null)
        l10n.analyticsBusiestDay(
          MaterialLocalizations.of(context).formatMediumDate(peakDay.date),
          '${orderPriceNumerals(peakDay.revenue)} ${l10n.egp}',
        ),
      if (data.peakHour != null)
        l10n.analyticsPeakHourBasis(
          l10n.peakHourValue(data.peakHour!),
          data.peakHourOrders.toString(),
        ),
    ];

    return RankedPanel(
      title: l10n.analyticsRevenueByDay,
      eyebrow: covered,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            // The money the chart is *of*, said once, so no bar needs a label.
            '${l10n.egp} · ${l10n.dashboardGoodsOnly}',
            style:
                ref.localizedStyle(AgoraTokens.label115).copyWith(color: muted),
          ),
          const SizedBox(height: AgoraTokens.s14),
          if (peak <= 0)
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(vertical: 12),
              child: Text(
                l10n.analyticsNoRevenueInWindow,
                style: ref
                    .localizedStyle(AgoraTokens.body135)
                    .copyWith(color: muted),
              ),
            )
          else
            _Plot(days: days, peak: peak, wide: wide),
          if (captions.isNotEmpty) ...<Widget>[
            const SizedBox(height: AgoraTokens.s14),
            for (final caption in captions)
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 2),
                child: Text(
                  caption,
                  style: ref
                      .localizedStyle(AgoraTokens.footnote115)
                      .copyWith(color: muted),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// The plot: a ceiling label, two hairline rules, the columns, the baseline,
/// and the two ends of the date axis.
///
/// The whole block is laid out in the ambient `Directionality`, so in Arabic
/// the oldest day sits at the right, the newest at the left, and the axis's
/// end labels swap with them.
class _Plot extends ConsumerWidget {
  final List<_Day> days;
  final double peak;
  final bool wide;

  const _Plot({required this.days, required this.peak, required this.wide});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final rule = AgoraTokens.hairlineOn(context);
    final plotHeight = wide ? _plotHeightWide : _plotHeightMobile;
    final dates = MaterialLocalizations.of(context);

    final labelStyle =
        ref.localizedStyle(AgoraTokens.label11).copyWith(color: muted);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // The ceiling, labelled once. A tick for every step would be five more
        // numbers on a 248px panel and the chart answers shape, not readings.
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            orderPriceNumerals(peak),
            textDirection: TextDirection.ltr,
            maxLines: 1,
            style: AgoraTokens.numerals(AgoraTokens.label11)
                .copyWith(color: muted),
          ),
        ),
        const SizedBox(height: 5),
        SizedBox(
          height: plotHeight,
          child: Stack(
            // Stated rather than relying on the `SizedBox` above: under the
            // default loose fit, a plot dropped into a `Column` without that
            // box would collapse to the bars' own height and the
            // `Positioned.fill` rules would silently disappear — no error,
            // just a chart with no grid.
            fit: StackFit.expand,
            children: <Widget>[
              // Solid hairlines, never dashed: a dashed rule reads as a
              // threshold when it is only a grid.
              Positioned.fill(
                child: Column(
                  children: <Widget>[
                    Container(height: AgoraTokens.hairlineWidth, color: rule),
                    const Spacer(),
                    Container(height: AgoraTokens.hairlineWidth, color: rule),
                    const Spacer(),
                  ],
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final day in days)
                    Expanded(
                      child: _Column(
                        day: day,
                        peak: peak,
                        plotHeight: plotHeight,
                        message: <String>[
                          dates.formatMediumDate(day.date),
                          '${orderPriceNumerals(day.revenue)} ${l10n.egp}',
                          l10n.ordersCountSummary(day.orders),
                        ].join(' · '),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        Container(height: AgoraTokens.hairlineWidth, color: rule),
        const SizedBox(height: 6),
        // Selective: the two ends only. The busiest day is named in the
        // caption under the panel, so no bar carries a number of its own.
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Flexible(
              child: Text(
                dates.formatMediumDate(days.first.date),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: labelStyle,
              ),
            ),
            if (days.length > 1) ...<Widget>[
              const SizedBox(width: AgoraTokens.s10),
              Flexible(
                child: Text(
                  dates.formatMediumDate(days.last.date),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: labelStyle,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// One day's slot. The tooltip's hit area is the whole column, not the mark,
/// and it enhances rather than gates: the day, its takings and its order count
/// are all also reachable from the captions and the KPI row.
class _Column extends StatelessWidget {
  final _Day day;
  final double peak;
  final double plotHeight;
  final String message;

  const _Column({
    required this.day,
    required this.peak,
    required this.plotHeight,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    // Written out rather than `clamp`, whose return type on `num` is `num`.
    final double factor = peak <= 0 ? 0 : day.revenue / peak;
    final double height =
        factor <= 0 ? 0 : (factor >= 1 ? plotHeight : factor * plotHeight);

    return Tooltip(
      message: message,
      triggerMode: TooltipTriggerMode.tap,
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: _barGap / 2,
        ),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _barMaxWidth),
            child: Container(
              width: double.infinity,
              height: height,
              decoration: BoxDecoration(
                // One colour for every bar. Colouring by height would burn the
                // only free channel on what the bar's length already says.
                color: AgoraTokens.accentOn(context),
                // A rounded data-end, square at the baseline.
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(_barCapRadius),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── The item board ──────────────────────────────────────────────────────────

class _TopItemsPanel extends ConsumerWidget {
  final AnalyticsData data;

  const _TopItemsPanel({required this.data});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final items = data.mostOrderedItems.take(_topItemCount).toList();

    return RankedPanel(
      title: l10n.mostOrderedItems,
      child: items.isEmpty
          // Not an empty list, which would read as "you sold nothing" when the
          // orders above it say otherwise. `order_items` carries no row for
          // these orders and the `items` JSON on them is empty.
          ? Text(
              l10n.analyticsNoItemBreakdown,
              style: ref.localizedStyle(AgoraTokens.body135).copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (var index = 0; index < items.length; index++) ...<Widget>[
                  if (index > 0) const SizedBox(height: 12),
                  _ItemRow(rank: index + 1, item: items[index]),
                ],
              ],
            ),
    );
  }
}

class _ItemRow extends ConsumerWidget {
  final int rank;
  final OrderedItemStats item;

  const _ItemRow({required this.rank, required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final name = item.name.trim();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        // Accent-filled, so its numeral is navy — white on #4FB8F0 is 2.22:1.
        MediaQuery.withNoTextScaling(
          child: Container(
            width: AgoraTokens.avatar32,
            height: AgoraTokens.avatar32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AgoraTokens.accent,
              borderRadius: BorderRadius.circular(AgoraTokens.r10),
            ),
            child: Text(
              rank.toString(),
              textDirection: TextDirection.ltr,
              maxLines: 1,
              style: AgoraTokens.numerals(AgoraTokens.label12)
                  .copyWith(color: AgoraTokens.onAccent),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                // The row never invents a name: an order line that carried
                // none says so, in the reader's language.
                name.isEmpty ? l10n.analyticsUnnamedItem : name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ref.localizedStyle(AgoraTokens.title14).copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                l10n.analyticsSoldCount(item.totalQuantity.toString()),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref.localizedStyle(AgoraTokens.label115).copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AgoraTokens.s10),
        // Capped rather than Flexible: a Flexible here would halve the row and
        // leave the name wrapping beside empty space.
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 140),
          child: MediaQuery.withNoTextScaling(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                '${orderPriceNumerals(item.totalRevenue)} ${l10n.egp}',
                textDirection: TextDirection.ltr,
                maxLines: 1,
                style: AgoraTokens.numerals(AgoraTokens.numeral17)
                    .copyWith(color: theme.colorScheme.onSurface),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── States ──────────────────────────────────────────────────────────────────

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsetsDirectional.symmetric(vertical: 64),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

/// An empty or failed state, in the reader's language and never carrying a
/// PostgREST string.
class _Message extends ConsumerWidget {
  final IconData icon;
  final String title;
  final String? body;
  final VoidCallback? onRetry;

  const _Message({
    required this.icon,
    required this.title,
    required this.body,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: 48),
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                icon,
                size: AgoraTokens.icon24,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: ref
                    .localizedStyle(AgoraTokens.title17)
                    .copyWith(color: theme.colorScheme.onSurface),
              ),
              if (body != null) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  body!,
                  style: ref.localizedStyle(AgoraTokens.body135).copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
              if (onRetry != null) ...<Widget>[
                const SizedBox(height: AgoraTokens.s14),
                OutlinedButton(
                  onPressed: onRetry,
                  child: Text(AppLocalizations.of(context)!.retry),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ── Shared formatting ───────────────────────────────────────────────────────

/// What period every total on this screen covers, taken from the rows rather
/// than asserted.
///
/// A read that hit the row ceiling cannot say "since March" — it can only say
/// how many orders it saw, and it does.
String? _periodLine(
  BuildContext context,
  AppLocalizations l10n,
  AnalyticsData data,
) {
  if (data.truncated) {
    return l10n.analyticsRecentOrdersOnly(
      orderPriceNumerals(AnalyticsData.maxOrderRows.toDouble()),
    );
  }
  final first = data.firstOrderAt;
  if (first == null) return null;
  return l10n.analyticsSincePeriod(
    MaterialLocalizations.of(context).formatMediumDate(first),
  );
}

// ── Data model ──────────────────────────────────────────────────────────────

/// What `AnalyticsRepository.getStoreAnalytics` answers with.
///
/// Every field added in 2026-09 carries a default, because
/// `servicescoffee_shop_service.getAnalyticsStream` also constructs this and
/// that file belongs to another surface.
class AnalyticsData {
  /// The most orders one read accounts for.
  ///
  /// Supabase's PostgREST caps a select at 1,000 rows and returns the cap
  /// silently, so `AnalyticsRepository` asks for one more than this and sets
  /// [truncated] when it gets it. Declared here rather than in the repository
  /// because the screen has to print it, and two copies would drift.
  static const int maxOrderRows = 1000;

  /// Goods subtotal, cancelled orders excluded. Not what the shopper paid:
  /// `orders.delivery_fee` does not exist until the delivery-fee migration is
  /// applied, and `total_price` has never held carriage.
  final double totalRevenue;

  /// Orders that were not cancelled. See [cancelledOrders] for the rest.
  final int totalOrders;
  final double averageOrderValue;

  /// Local calendar date (`YYYY-MM-DD`) → goods taken that day. Sparse: a day
  /// with no orders has no key.
  final Map<String, double> dailyRevenue;

  /// Local calendar date → order count.
  final Map<String, int> dailyOrders;

  final List<OrderedItemStats> mostOrderedItems;
  final double todayRevenue;
  final int todayOrders;

  /// The local hour (0–23) that took the most orders, ties to the earlier
  /// hour, or null when no row carried a readable timestamp.
  final int? peakHour;

  /// How many orders sit in [peakHour] — the basis, so a "peak" of two is not
  /// read as a pattern.
  final int peakHourOrders;

  /// Cancelled, refunded and returned orders. Counted, never in the money.
  final int cancelledOrders;

  /// Of [totalOrders], how many came from the counter rather than delivery.
  final int inStoreOrders;

  /// Of [totalOrders], how many had any line items to read.
  ///
  /// Counted but not yet drawn: the item board's empty state says the
  /// breakdown was not recorded without quantifying it. It is here so that
  /// sentence can name a number ("none of these 40 orders recorded lines")
  /// without another pass over the rows.
  final int itemisedOrders;

  /// The span the figures actually cover, from the rows. [firstOrderAt] is the
  /// earliest order that was NOT cancelled, matching the totals it captions.
  final DateTime? firstOrderAt;

  /// Counted but not yet drawn — the screen's period line is open-ended
  /// ("since X"), because the totals run to now.
  final DateTime? lastOrderAt;

  /// True when the read hit the row ceiling, so the totals are "the most
  /// recent N orders" and not all time.
  final bool truncated;

  /// Never sourced. Nothing in `lib/` writes an order completion time —
  /// `deliveries.actual_time` exists and no code sets it — so this has been 0
  /// since it was written. Kept only so existing call sites compile; the
  /// screen does not draw it.
  final double averageOrderTime;

  AnalyticsData({
    required this.totalRevenue,
    required this.totalOrders,
    required this.averageOrderValue,
    required this.dailyRevenue,
    required this.dailyOrders,
    required this.mostOrderedItems,
    required this.todayRevenue,
    required this.todayOrders,
    this.peakHour,
    this.peakHourOrders = 0,
    this.cancelledOrders = 0,
    this.inStoreOrders = 0,
    this.itemisedOrders = 0,
    this.firstOrderAt,
    this.lastOrderAt,
    this.truncated = false,
    this.averageOrderTime = 0.0,
  });
}

class OrderedItemStats {
  /// May be empty — an order line that carried no product name. The screen
  /// says so rather than printing an English 'Unknown' to an Arabic reader.
  final String name;
  final String menuItemId;
  final int totalQuantity;
  final double totalRevenue;

  OrderedItemStats({
    required this.name,
    required this.menuItemId,
    required this.totalQuantity,
    required this.totalRevenue,
  });
}
