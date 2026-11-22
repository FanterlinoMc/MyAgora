// WHAT IS SELLING — the redesign's Insights section
// (`docs/design/redesign/screens/owner-insights.html`, `.oi-sellsec`), on the
// phone dashboard (2h, under "Run the store") and the desktop one (3c, under
// the breakdown and the queue).
//
// HONESTY:
//   · Every figure is counted from the store's own order rows, the stream both
//     dashboards already watch (`dashboardOrdersProvider`), through
//     `dashboardSellingFrom`. No new query, column or RPC.
//   · The window is stated: the last 30 days (`dashboardSellingDays`), and the
//     note says cancelled orders are left out.
//   · The prototype says "pickup orders". This store's rows are delivery and
//     counter orders alike, so the note says "your orders".
//   · Revenue is the lines' recorded subtotals, goods only, and the footnote
//     says so, as 3c's queue says "goods only" for the same money.
//   · Four states, never a zero nobody counted: the stream has not answered
//     (nothing drawn); it failed (one line and Retry); no orders in the window
//     (an empty state); orders but no line breakdown recorded (said so,
//     rather than an empty list that reads as "you sold nothing").
//   · No visitor or customer analytics: nothing in the schema counts visits.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../../pages/User/orders_data.dart' show orderPriceNumerals;
import '../../pages/User/orders_sections.dart' show orderProductNameLabel;
import 'dashboard_data.dart';

/// The section: a title, the note naming the window, then the list or its
/// honest absence.
class DashboardSelling extends ConsumerWidget {
  /// The same stream value the dashboard's other order figures read.
  final AsyncValue<List<Map<String, dynamic>>> orders;

  /// The store whose stream [orders] is, for Retry.
  final String storeId;

  const DashboardSelling({
    super.key,
    required this.orders,
    required this.storeId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final rows = orders.valueOrNull;

    final Widget body;
    if (rows == null) {
      if (!orders.hasError) return const SizedBox.shrink();
      body = _Note(
        title: l10n.somethingWentWrong,
        actionLabel: l10n.retry,
        onAction: storeId.isEmpty
            ? null
            : () => ref.invalidate(dashboardOrdersProvider(storeId)),
      );
    } else {
      final summary = dashboardSellingFrom(rows, DateTime.now());
      if (summary.ordersInWindow == 0) {
        body = _Note(
          title: l10n.dashboardSellingEmptyTitle,
          body: l10n.dashboardSellingEmptyBody,
        );
      } else if (summary.top.isEmpty) {
        body = _Note(title: l10n.dashboardSellingNoItems);
      } else {
        body = _SellerList(sellers: summary.top);
      }
    }

    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              l10n.dashboardSellingTitle,
              style: ref
                  .localizedStyle(AgoraTokens.title17)
                  .copyWith(color: colorScheme.onSurface),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.dashboardSellingNote,
            style: ref
                .localizedStyle(AgoraTokens.body125)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: AgoraTokens.s14),
          body,
        ],
      ),
    );
  }
}

/// The ranked list in one white card, a rule between rows (`.oi-sell`).
class _SellerList extends ConsumerWidget {
  final List<DashboardSeller> sellers;

  const _SellerList({required this.sellers});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final topUnits = sellers.first.units;
    final showRevenue = sellers.any((seller) => seller.revenue > 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        DecoratedBox(
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AgoraTokens.r14),
            border: Border.all(
              color: colorScheme.outlineVariant,
              width: AgoraTokens.hairlineWidth,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (var i = 0; i < sellers.length; i++) ...<Widget>[
                if (i > 0)
                  Divider(
                    height: AgoraTokens.hairlineWidth,
                    thickness: AgoraTokens.hairlineWidth,
                    color: colorScheme.outlineVariant,
                  ),
                _SellerRow(
                  place: i + 1,
                  seller: sellers[i],
                  fill: topUnits <= 0 ? 0 : sellers[i].units / topUnits,
                  showRevenue: showRevenue,
                ),
              ],
            ],
          ),
        ),
        if (showRevenue) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            l10n.dashboardSellingRevenueNote,
            style: ref
                .localizedStyle(AgoraTokens.footnote115)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

/// Place · name · "24 ordered" · revenue, over a bar relative to the top item.
class _SellerRow extends ConsumerWidget {
  final int place;
  final DashboardSeller seller;
  final double fill;
  final bool showRevenue;

  const _SellerRow({
    required this.place,
    required this.seller,
    required this.fill,
    required this.showRevenue,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final name = orderProductNameLabel(l10n, seller.rawName);
    final unitsLabel =
        l10n.dashboardSellingUnits(seller.units, dashboardCount(seller.units));
    final money = orderPriceNumerals(seller.revenue);

    return Semantics(
      container: true,
      label: showRevenue
          ? '$place. $name, $unitsLabel, $money ${l10n.egp}'
          : '$place. $name, $unitsLabel',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AgoraTokens.s14,
          vertical: 12,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            _PlaceDisc(place: place),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  // A Wrap, so a long name or a raised text scale puts the
                  // count under the name instead of overflowing beside it.
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AgoraTokens.s10,
                    runSpacing: 2,
                    children: <Widget>[
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: ref
                            .localizedStyle(AgoraTokens.label13)
                            .copyWith(
                              color: colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      Text(
                        unitsLabel,
                        maxLines: 1,
                        style: ref
                            .localizedStyle(AgoraTokens.label115)
                            .copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AgoraTokens.pill),
                    child: LinearProgressIndicator(
                      value: fill.clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: colorScheme.surfaceContainer,
                      color: colorScheme.primary,
                    ),
                  ),
                  if (showRevenue) ...<Widget>[
                    const SizedBox(height: 6),
                    // Digits and currency pinned LTR, as 3c's amounts.
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          '$money ${l10n.egp}',
                          maxLines: 1,
                          style: AgoraTokens.numerals(AgoraTokens.label12)
                              .copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The place number in a quiet disc (`.oi-sell__n`).
class _PlaceDisc extends StatelessWidget {
  final int place;

  const _PlaceDisc({required this.place});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return MediaQuery.withNoTextScaling(
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainer,
          shape: BoxShape.circle,
        ),
        child: Text(
          dashboardCount(place),
          textDirection: TextDirection.ltr,
          style: AgoraTokens.numerals(AgoraTokens.label13)
              .copyWith(color: colorScheme.onSurface),
        ),
      ),
    );
  }
}

/// An empty, unrecorded or failed state: a quiet inset (`.oi-mini`).
class _Note extends ConsumerWidget {
  final String title;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _Note({
    required this.title,
    this.body,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final text = body;
    final label = actionLabel;
    final action = onAction;

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.r14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            title,
            style: ref
                .localizedStyle(AgoraTokens.title15)
                .copyWith(color: colorScheme.onSurface),
          ),
          if (text != null) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              text,
              style: ref
                  .localizedStyle(AgoraTokens.body125)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ],
          if (label != null && action != null) ...<Widget>[
            const SizedBox(height: AgoraTokens.s10),
            OutlinedButton(onPressed: action, child: Text(label)),
          ],
        ],
      ),
    );
  }
}
