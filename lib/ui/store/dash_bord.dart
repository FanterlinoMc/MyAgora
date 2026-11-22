// DIRECTION CONTRACT — Business dashboard, screen 2h
//
// THESIS: "The dashboard turns the score formula into a growth tool." Rank and
//   score lead because they are what the owner is judged on; the climb panel
//   takes the ranking score apart into the three terms an owner can actually
//   move, each beside the ceiling it is climbing toward; and the action grid
//   is last, because knowing what to do comes before the button that does it.
// OWN-WORLD (redesign 2026-11-22, `docs/design/redesign/screens/
//   owner-insights.html`): the whole screen is on the themed paper page. The
//   identity header is a white card, the KPI tiles and the climb panel are
//   quiet insets, the action grid is white cards with plum glyphs; every
//   colour is a `colorScheme` role and nothing on the phone is a filled plum.
// HONESTY: Nothing on this screen is a number nobody counted.
//   · Rank comes from the board's `top_ranks` rows (`rankingStreamProvider`),
//     which the server writes: `public.ranking_score` rescores a store when its
//     reviews change, and the 15-minute `refresh_top_ranks` job rebuilds every
//     board as a backstop. The client does not recompute scores; the climb
//     panel's `calculateExplainability` only takes a score apart. A store with
//     no ranking row (no category, or not yet scored) gets no rank tile and a
//     panel titled "How ranking works" instead of "How to climb from #3".
//   · Movement is month-over-month, from `get_monthly_movers`' captured
//     snapshot, and degrades to no arrow when that RPC is absent.
//   · Score is the plain mean of the store's own reviews, the same number
//     screens 2b and 2c show. The climb panel's terms sum to the *ranking*
//     score, which is a different number on the same range — the rating-weight
//     row says so in words rather than leaving the owner to spot it.
//   · Orders today are counted from the store's own rows against a *local*
//     midnight, not read from `AnalyticsData.todayOrders`, which compares a
//     UTC-parsed timestamp against a local day string.
//   · The store is the one owned by the signed-in account
//     (`appStoreStreamProvider`), never `resolvedProfileStoreProvider`, which
//     prefers the last store the user looked at.
//
// This replaces a screen of `CloudButton`s in two `Wrap`s whose Analytics and
// Tables were both gated on `cacheState.randomMap == 'Coffee Shops'` — a UI
// cache of the last map viewed, not a fact about the store. `/Dashboard` is
// reached from the You tab's owner-only Business row (screen 2g) and is
// guarded by the router, which bounces a completed customer away from it.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Models/store.dart';
import '../../Widgets/design_tokens.dart';
import '../../config/app_config.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../pages/StoerViews/components/store_profile_data.dart';
import 'components/dashboard_actions.dart';
import 'components/dashboard_climb.dart';
import 'components/dashboard_data.dart';
import 'components/dashboard_header.dart';
import 'components/dashboard_kpis.dart';
import 'components/dashboard_selling.dart';
import 'web/dashboard_desktop_page.dart';

/// Screen 2h — what a store owner sees.
class Dashboard extends ConsumerWidget {
  /// Kept for the router, which passes `state.extra` straight through.
  ///
  /// No longer read: the store is resolved from the signed-in account rather
  /// than from whatever the previous route happened to be holding, so an owner
  /// arriving from a link and an owner arriving from the You tab see the same
  /// store — their own.
  final dynamic storeInfo;

  const Dashboard({super.key, this.storeInfo});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Screen 3c takes over at the web breakpoint, chosen from the width this
    // route was actually given rather than from `MediaQuery`. Below it the
    // mobile composition is exactly what it was — moved into its own widget,
    // not changed, so its providers are watched in a build method and never
    // from inside a layout callback.
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= AgoraTokens.webBreakpoint) {
          return const DashboardDesktopPage();
        }
        return const _MobileDashboard();
      },
    );
  }
}

/// Screen 2h's composition, below the web breakpoint.
class _MobileDashboard extends ConsumerWidget {
  const _MobileDashboard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final storeAsync = ref.watch(dashboardStoreProvider);
    final store = storeAsync.valueOrNull;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        // The header card pads for the status bar itself.
        top: false,
        bottom: false,
        child: Center(
          // The frame the spec was drawn at. `SizedBox` still honours the
          // incoming constraints, so this is min(424, viewport) — a clamp on
          // desktop, a no-op on a 320 phone. Same construction as screen 2g.
          child: SizedBox(
            width: AgoraTokens.mobileFrame.width,
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(appStoreStreamProvider);
                final id = store?.id ?? '';
                if (id.isNotEmpty) ref.invalidate(dashboardOrdersProvider(id));
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: <Widget>[
                  DashboardHeader(store: store),
                  if (storeAsync.hasError && store == null)
                    const _StoreUnavailable()
                  else
                    _DashboardBody(store: store),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Everything below the header card, on the themed page at the 18 inset.
class _DashboardBody extends ConsumerWidget {
  final StoreModel? store;

  const _DashboardBody({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storeId = store?.id ?? '';
    final category = store == null ? '' : storePrimaryCategory(store!);

    final rank = ref.watch(
      storeRankStandingProvider((storeId: storeId, category: category)),
    );
    final standing = rank.valueOrNull;

    // Movement is asked of the board the rank actually came from, not of the
    // store's raw category — the reasoning `store_stat_tiles.dart` sets out. A
    // store that is only globally ranked has its snapshot rows under 'All',
    // and asking for 'Fashion' would leave the arrow silently dead.
    // Behind `AppConfig.showMonthlyRankMovement` (off, founder decision M-15):
    // off means no watch and delta 0 — the rank tile's no-movement rendering.
    final delta = !AppConfig.showMonthlyRankMovement || standing == null
        ? 0
        : ref
                .watch(storeMonthlyMovementProvider((
              storeId: storeId,
              category: standing.category ?? 'All',
            )))
                .valueOrNull ??
            0;

    final score = ref.watch(dashboardStandingProvider(storeId));
    final orders = ref.watch(dashboardOrdersProvider(storeId));
    final orderRows = orders.valueOrNull;

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s16,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          DashboardKpis(
            standing: standing,
            delta: delta,
            // The store row has to land before the ranking stream can be asked
            // anything, so "no store yet" reads as loading rather than as a
            // store nobody ranked.
            rankLoading: storeId.isEmpty || rank.isLoading,
            score: score,
            ordersToday: orders.whenData(dashboardOrdersToday),
          ),
          const SizedBox(height: AgoraTokens.s14),
          DashboardClimbPanel(standing: standing, score: score),
          const SizedBox(height: AgoraTokens.s22),
          DashboardActions(
            store: store,
            openOrders:
                orderRows == null ? null : dashboardOpenOrders(orderRows),
          ),
          // The redesign's Insights section, after the grid as in
          // `owner-insights.html`, from the same order stream.
          const SizedBox(height: AgoraTokens.s26),
          DashboardSelling(orders: orders, storeId: storeId),
        ],
      ),
    );
  }
}

/// The store row failed to load.
///
/// Distinct from a store that does not exist: the router only routes an
/// account whose onboarding reached `completedStoreOwner` here, and that state
/// already guarantees a store profile. So this is a connection that dropped,
/// and it says so rather than offering to create a store the owner has.
class _StoreUnavailable extends ConsumerWidget {
  const _StoreUnavailable();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s26,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s26,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            l10n.dashboardUnavailableTitle,
            style: ref
                .localizedStyle(AgoraTokens.title17)
                .copyWith(color: theme.colorScheme.onSurface),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.dashboardUnavailableBody,
            style: ref.localizedStyle(AgoraTokens.body135).copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: AgoraTokens.s14),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton(
              onPressed: () => ref.invalidate(appStoreStreamProvider),
              child: Text(l10n.retry),
            ),
          ),
        ],
      ),
    );
  }
}
