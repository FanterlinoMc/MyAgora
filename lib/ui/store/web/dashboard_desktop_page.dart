// DIRECTION CONTRACT — Business dashboard, desktop (spec 3c)
//
// THESIS: "Growth signal and day's work on one screen." The score breakdown
//   with its headroom sits beside the orders queue, with the newest review
//   underneath it, so the owner reads why the rank is what it is and what is
//   waiting for them without switching screens.
// OWN-WORLD: The side nav is 2h's header card turned on its side — a white
//   rail on the paper page since the 2026-11-22 redesign. Everything to its
//   end is on the themed page and follows the theme, using 3a's "pad 18 r18" panel so the business side and the public
//   board are visibly one product.
// HONESTY: Every figure is sourced exactly as 2h sources it — the same
//   providers, the same helpers — and the desktop additions (board size,
//   queue, newest review, Accept) are documented where they are built. Where
//   the spec draws something the data does not back, the substitution is
//   written into the file that makes it.
//
// WIDTHS THIS WAS BUILT AGAINST
//   Content = viewport − 236 nav. Inner = content − 2×32, capped at the 1376
//   spine and centred. Split = main flex + 436 queue, gap 28, taken only when
//   the main column keeps 440 — inner ≥ 904, i.e. a viewport of 1204 and up.
//   1440 (the canvas): inner 1140 → KPI cards 273 each (241 inside); main
//        column 676, queue 436.
//   1272: inner 972 → cards 231 (199 inside); main 508, queue 436.
//   1024: inner 724 < 904, so the queue drops below the breakdown, both at
//        724. Cards stay four-up at 169 (137 inside) — `_fourUpMinWidth` 720.
//   900 (the `webBreakpoint`, where this composition first engages): inner
//        600 → cards go two-up at 292; breakdown and queue stacked at 600.
//   899: the mobile 2h composition, untouched, clamped to 424.
//   1920: inner 1620 → capped at 1376; main 912, queue 436.
//   None of these constants exceed `webSpineMin` — the split floor is 904,
//   not another 1208-style overshoot of the 1200 spine.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Models/store.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../config/app_config.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/auth_provider.dart';
import '../../pages/StoerViews/components/store_profile_data.dart';
import '../components/dashboard_data.dart';
import '../components/dashboard_selling.dart';
import '../components/owner_chrome.dart';
import 'dashboard_desktop_climb.dart';
import 'dashboard_desktop_kpis.dart';
import 'dashboard_desktop_nav.dart';
import 'dashboard_desktop_orders.dart';

/// The narrowest the breakdown column may be beside the queue. At 440 a term
/// row is 404 inside the panel's padding and gives its label 230 even with the
/// figure at its 160 cap — "Rating weight — maxed at 23 reviews" sits beside
/// the 80px "full strength", so in practice it has 310 and one line.
const double _minMainColumn = 440;

/// "Orders panel 436 w" — the open end of the spec's side-column band.
const double _queueWidth = AgoraTokens.webSideColumnMax;

const double _splitFloor =
    _minMainColumn + AgoraTokens.webColumnGapMax + _queueWidth;

class DashboardDesktopPage extends ConsumerWidget {
  const DashboardDesktopPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final storeAsync = ref.watch(dashboardStoreProvider);
    final store = storeAsync.valueOrNull;
    final storeId = store?.id ?? '';

    final orders = ref.watch(dashboardOrdersProvider(storeId));
    final openOrders = orders.valueOrNull == null
        ? null
        : dashboardOpenOrders(orders.valueOrNull!);

    // In owner mode the shell's side nav is drawn around this page
    // (`OwnerChrome`), so the dashboard's own rail would be a second nav
    // beside it. The rows only the rail had (Reviews, Analytics, Tables) move
    // to the masthead then. Outside owner mode the rail stays: it is this
    // screen's only navigation there.
    final bool inOwnerChrome = OwnerChromeScope.isActive(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (!inOwnerChrome)
              DashboardDesktopNav(store: store, openOrders: openOrders),
            Expanded(
              child: storeAsync.hasError && store == null
                  ? const _StoreUnavailable()
                  : _Content(store: store, orders: orders),
            ),
          ],
        ),
      ),
    );
  }
}

class _Content extends ConsumerWidget {
  final StoreModel? store;
  final AsyncValue<List<Map<String, dynamic>>> orders;

  const _Content({required this.store, required this.orders});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storeId = store?.id ?? '';
    final category = store == null ? '' : storePrimaryCategory(store!);

    final rank = ref.watch(
      storeRankStandingProvider((storeId: storeId, category: category)),
    );
    final standing = rank.valueOrNull;

    // Asked of the board the rank came from, not the store's raw category —
    // the reasoning `dash_bord.dart` and `store_stat_tiles.dart` set out.
    // Behind `AppConfig.showMonthlyRankMovement` (off, founder decision M-15):
    // off means no watch, delta 0, and no arrow or "since last month" caption.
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

    return LayoutBuilder(
      builder: (context, constraints) {
        // Written out rather than `clamp`, which returns `num`.
        final double available =
            constraints.maxWidth - AgoraTokens.webContentInset * 2;
        final double inner = available <= 0
            ? 0
            : (available > AgoraTokens.webSpineMax
                ? AgoraTokens.webSpineMax
                : available);
        final bool split = inner >= _splitFloor;

        final climb = DashboardDesktopClimb(standing: standing, score: score);
        final queue = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            DashboardDesktopOrders(storeId: storeId, orders: orders),
            const SizedBox(height: AgoraTokens.s18),
            DashboardDesktopNewestReview(storeId: storeId),
          ],
        );

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AgoraTokens.webContentInset,
            vertical: AgoraTokens.s26,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: inner),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _Masthead(
                    ranked: standing != null,
                    // The rail's rows the owner nav does not carry.
                    store: OwnerChromeScope.isActive(context) ? store : null,
                  ),
                  const SizedBox(height: AgoraTokens.s22),
                  DashboardDesktopKpis(
                    standing: standing,
                    // The store row has to land before the ranking stream can
                    // be asked anything, so "no store yet" reads as loading.
                    rankLoading: storeId.isEmpty || rank.isLoading,
                    delta: delta,
                    score: score,
                    orders: orders,
                  ),
                  const SizedBox(height: AgoraTokens.s22),
                  if (split)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(child: climb),
                        const SizedBox(width: AgoraTokens.webColumnGapMax),
                        SizedBox(width: _queueWidth, child: queue),
                      ],
                    )
                  else ...<Widget>[
                    climb,
                    const SizedBox(height: AgoraTokens.s18),
                    queue,
                  ],
                  // The redesign's Insights section, full width under the
                  // split, from the same order stream as the queue.
                  const SizedBox(height: AgoraTokens.s26),
                  DashboardSelling(orders: orders, storeId: storeId),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// "Overview", today's date, and the two things an owner makes; inside the
/// owner navigation also the places only the rail used to reach.
class _Masthead extends ConsumerWidget {
  /// Only a ranked store gets "rank updates as reviews land" — there is no
  /// rank on the page for an unranked one to update.
  final bool ranked;

  /// The owner's store when this page is inside `OwnerChrome`, which hides
  /// the rail: Reviews, Analytics and (counter service only) Tables are then
  /// drawn here. Null otherwise, and while the store is resolving, because
  /// all three need its id or category.
  final StoreModel? store;

  const _Masthead({required this.ranked, this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    // `formatFullDate` rather than a hand-built `DateFormat`: it is already
    // loaded for both locales by the Material delegates, where a raw
    // `DateFormat('EEEE…', 'ar')` would throw if nobody had initialised it.
    final date = MaterialLocalizations.of(context).formatFullDate(
      DateTime.now(),
    );
    final subline = ranked ? '$date · ${l10n.dashboardRankLive}' : date;

    final titleStyle = AgoraTokens.isArabic(context)
        ? AgoraTokens.arabic(AgoraTokens.displayMobile30)
        : AgoraTokens.displayMobile30.copyWith(letterSpacing: -0.5);

    return Wrap(
      // A Wrap, not a Row: at the narrow end the buttons drop under the title
      // instead of crushing it, and neither side can overflow.
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AgoraTokens.s26,
      runSpacing: AgoraTokens.s14,
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l10n.dashboardOverview,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: titleStyle.copyWith(color: theme.colorScheme.onSurface),
              ),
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
          ),
        ),
        Wrap(
          spacing: AgoraTokens.s10,
          runSpacing: AgoraTokens.s10,
          children: <Widget>[
            if (store != null) ...<Widget>[
              _MastheadButton(
                icon: Icons.reviews_outlined,
                label: l10n.reviews,
                filled: false,
                onTap: () => context.pushNamed(
                  'storeReviews',
                  pathParameters: <String, String>{'storeId': store!.id},
                ),
              ),
              _MastheadButton(
                icon: Icons.bar_chart_rounded,
                label: l10n.dashboardAnalytics,
                filled: false,
                onTap: () =>
                    context.push('/AnalyticsDashboard', extra: store!.id),
              ),
              if (dashboardHasInStoreService(store!))
                _MastheadButton(
                  icon: Icons.table_restaurant_outlined,
                  label: l10n.dashboardTables,
                  filled: false,
                  onTap: () => context.push('/ManageTables'),
                ),
            ],
            _MastheadButton(
              icon: Icons.post_add_outlined,
              label: l10n.dashboardNewPost,
              filled: false,
              onTap: () => context.push('/AddPost'),
            ),
            _MastheadButton(
              icon: Icons.add_rounded,
              label: l10n.dashboardAddProduct,
              filled: true,
              // The add form, as the label says; see dashboard_actions.dart.
              onTap: () => context.push('/AddProduct'),
            ),
          ],
        ),
      ],
    );
  }
}

/// A masthead action. The filled one is the page's one plum button
/// (`primary` / `onPrimary`, redesign `.ma-btn--primary`); the other is the
/// outlined secondary (white card, `outline` edge, plum label).
class _MastheadButton extends ConsumerWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback onTap;

  const _MastheadButton({
    required this.icon,
    required this.label,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final ink =
        filled ? theme.colorScheme.onPrimary : theme.colorScheme.primary;

    return Material(
      color: filled
          ? theme.colorScheme.primary
          : theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        side: filled
            ? BorderSide.none
            : BorderSide(color: theme.colorScheme.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AgoraTokens.secondaryButtonMin,
          ),
          padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 16, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: AgoraTokens.icon19, color: ink),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.label13)
                      .copyWith(color: ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The store row failed to load — a dropped connection, not a missing store:
/// the router only sends an account whose onboarding completed as an owner
/// here, and that state guarantees a store profile.
class _StoreUnavailable extends ConsumerWidget {
  const _StoreUnavailable();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Align(
      alignment: AlignmentDirectional.topStart,
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AgoraTokens.webContentInset),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l10n.dashboardUnavailableTitle,
                style: ref
                    .localizedStyle(AgoraTokens.title20)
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
              OutlinedButton(
                onPressed: () => ref.invalidate(appStoreStreamProvider),
                child: Text(l10n.retry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
