// DIRECTION CONTRACT — the store profile (spec 2b)
//
// THESIS: This is where every inbound tap lands — the feed's CTA, the ranked
//   board, a shared link. So it answers, in order, the three questions that
//   decide whether the visit continues: where this store ranks and which way
//   it is moving, what its score is built on, and how far away it is. Then it
//   shows the goods. Products lead over Feed because that is what a shopper
//   came for.
// OWN-WORLD: Unlike screen 1a's signage band, nothing here is a fixed navy
//   surface. A profile is the store's page inside the app's chrome, not a shop
//   sign, so it is theme-driven throughout and reads correctly in both.
// HONESTY: Every tile and every pill is dropped rather than faked. No ranking
//   row means no rank tile — never "#—". No location signal means no distance
//   tile and no map pill. No reviews means an em dash and "No reviews yet",
//   not a zero. The cover spends the store's one photograph, so the logo tile
//   is a monogram rather than the same image printed twice.

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Models/store.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../explore/compare_widgets.dart' show CompareTray;
import '../explore/recently_viewed.dart' show recordStoreViewed;
import 'components/store_action_pills.dart';
import 'components/store_opening_hours.dart';
import 'components/store_order.dart';
import 'components/store_products_grid.dart';
import 'components/store_profile_header.dart';
import 'components/store_profile_sections.dart';
import 'components/store_stat_tiles.dart';
import 'profile_feed_view.dart';
import 'web/store_profile_desktop.dart';

class ProfileView extends ConsumerWidget {
  /// The store to show, when the caller already holds one.
  ///
  /// Null on every path this screen has always been reached by — a tap on the
  /// board, the feed's CTA, `/p/:id` — and there the store is resolved exactly
  /// as before. It is given only by a caller that knows *which* store it wants
  /// and must not be handed the last one the reader looked at:
  /// `resolvedProfileStoreProvider` prefers `cacheState.randomString`, so an
  /// owner opening their own storefront from the account destination would
  /// otherwise be shown a rival's shop. See `OwnerStorefrontPage`.
  final StoreModel? store;

  /// Whether the storefront draws its own back affordance.
  ///
  /// False when this page is a TAB rather than a pushed route — the owner's
  /// Business destination, which lands here. There `canPop()` is false and the
  /// button's fallback navigates to the location already showing, so it read
  /// as a prominent control that did nothing. A cold shared `/p/` link reports
  /// `canPop()` false too, which is why this is a parameter and not a
  /// `canPop()` check inside the button: only the caller knows which of the
  /// two cases it is.
  final bool showBackButton;

  /// What pull-to-refresh should re-fetch for the store row itself.
  ///
  /// Null on the resolved paths, where invalidating
  /// `resolvedProfileStoreProvider` is exactly right. When [store] was handed
  /// in, invalidating that resolver refreshes nothing the page is showing —
  /// the store did not come from it — so the gesture would silently leave the
  /// name, photograph and hours stale while the catalogue under them updated.
  /// The caller that owns the row supplies its own invalidation here.
  ///
  /// Consumed by the mobile composition only: screen 4b is a card beside a
  /// catalogue, with no pull-to-refresh to hang this on. On web the store row
  /// is live anyway — `appStoreStreamProvider` is a Supabase realtime stream.
  final VoidCallback? onRefreshStore;

  const ProfileView({
    super.key,
    this.store,
    this.showBackButton = true,
    this.onRefreshStore,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final given = store;
    final storeAsync = given != null
        ? AsyncValue<StoreModel?>.data(given)
        : ref.watch(resolvedProfileStoreProvider);

    Widget resolved(Widget Function(StoreModel store) builder) {
      return storeAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        // The lookup itself failed — a network error, not a missing row. Said
        // as a load failure, not "this store is not available", or a signal
        // worth fixing reads as a store that was taken down.
        error: (_, __) => _ProfileMessage(
          showBackButton: showBackButton,
          failed: true,
          onRetry: () => ref.invalidate(resolvedProfileStoreProvider),
        ),
        data: (store) => store == null
            ? _ProfileMessage(
                showBackButton: showBackButton,
                onRetry: () => ref.invalidate(resolvedProfileStoreProvider),
              )
            : _recordViewed(ref, store, builder),
      );
    }

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      // The shared compare picks; draws nothing while there are none.
      bottomNavigationBar: const CompareTray(),
      // Constraints, not MediaQuery: the page is measured by the room it is
      // given. At and above the 900 breakpoint it is screen 4b — a card
      // beside the catalogue, a different composition rather than a wider
      // one. Below it, everything is 2b and is reached unchanged.
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= AgoraTokens.webBreakpoint) {
            return resolved(
              (store) => StoreProfileDesktop(
                store: store,
                showBackButton: showBackButton,
              ),
            );
          }

          return Center(
            // The frame the spec was drawn at. A SizedBox still honours the
            // incoming constraints, so this is min(424, viewport) — a no-op
            // on a 320 phone.
            child: SizedBox(
              width: AgoraTokens.mobileFrame.width,
              child: resolved(
                (store) => _StoreProfile(
                  store: store,
                  showBackButton: showBackButton,
                  onRefreshStore: onRefreshStore,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Notes the visit for Discover's "Recently viewed" (written after the frame,
/// repeat visits skipped), then builds the page.
Widget _recordViewed(
  WidgetRef ref,
  StoreModel store,
  Widget Function(StoreModel store) builder,
) {
  recordStoreViewed(ref, store);
  return builder(store);
}

class _StoreProfile extends ConsumerWidget {
  final StoreModel store;
  final bool showBackButton;

  final VoidCallback? onRefreshStore;

  const _StoreProfile({
    required this.store,
    required this.showBackButton,
    required this.onRefreshStore,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final section = ref.watch(storeProfileSectionProvider);

    // Both counts are watched regardless of which section is showing: the tab
    // labels carry them, and a count that only appears once you have opened
    // the tab is a count that arrives too late to be useful.
    final products = ref.watch(storeProfileProductsProvider(store.id));
    // Keyed on this store, not resolved a second time: the tab label's count
    // and the tab's contents have to be the same store as the identity above
    // them.
    final postsKey = (storeId: store.id, ownerId: store.ownerId);
    final posts = ref.watch(getStorePostsFamily(postsKey));

    // The category tabs draw exactly when the grid under them draws its data:
    // `.when` with the grid's own defaults, so a loading or failed fetch gets
    // no tab row. Fewer than two categories is a row that filters nothing.
    final categories = section == StoreProfileSection.products
        ? products.when(
            data: storeCatalogueCategories,
            loading: () => const <String>[],
            error: (_, __) => const <String>[],
          )
        : const <String>[];
    final showCategories = categories.length >= 2;
    final barHeight = _sectionBarHeight(context);
    final bandHeight =
        showCategories ? StoreCategoryTabs.bandHeight(context, ref) : 0.0;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    // business.html's ordering pieces: an Add on each tile, and "Your order"
    // once this store's goods are in the cart. Neither for the owner.
    final ordering = storeTakesTileOrders(ref, store);
    final orderSummary = storeOrderStripSummary(ref, store);
    // While the strip shows, it sits under the scroll view and owns the
    // safe area, so the scroll view must not pay the inset a second time.
    final bottomInset = orderSummary == null ? safeBottom : 0.0;

    final scrollView = LayoutBuilder(
      builder: (context, constraints) {
        // With the tabs showing, the grid is at least the viewport less the
        // pinned header, so changing category never drags the header off
        // the top (see `StoreProductsSliver.minExtent`).
        final gridMinExtent = showCategories && constraints.hasBoundedHeight
            ? math.max(
                0.0,
                constraints.maxHeight - barHeight - bandHeight - bottomInset,
              )
            : 0.0;

        return RefreshIndicator(
          onRefresh: () async {
            final refreshStore = onRefreshStore;
            if (refreshStore != null) {
              refreshStore();
            } else {
              ref.invalidate(resolvedProfileStoreProvider);
            }
            ref.invalidate(getStorePostsFamily(postsKey));
            ref.invalidate(
              getProductsFamily((storeId: store.id, productType: '')),
            );
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: <Widget>[
              SliverToBoxAdapter(
                child: StoreProfileCover(
                  store: store,
                  showBackButton: showBackButton,
                ),
              ),
              SliverToBoxAdapter(child: StoreIdentityRow(store: store)),
              // The description and structured hours; nothing when neither.
              SliverToBoxAdapter(child: StoreProfileAboutBlock(store: store)),
              const SliverToBoxAdapter(
                child: SizedBox(height: AgoraTokens.s16),
              ),
              SliverToBoxAdapter(child: StoreStatTiles(store: store)),
              // "How it earned its place", under the rank it explains; absent
              // (with its padding) when the store holds no rank.
              SliverToBoxAdapter(
                child: StoreEarnedLink(
                  store: store,
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AgoraTokens.mobilePageInset,
                    6,
                    AgoraTokens.mobilePageInset,
                    0,
                  ),
                ),
              ),
              const SliverToBoxAdapter(
                child: SizedBox(height: AgoraTokens.s14),
              ),
              SliverToBoxAdapter(child: StoreActionPills(store: store)),
              const SliverToBoxAdapter(
                child: SizedBox(height: AgoraTokens.s16),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _SectionBarDelegate(
                  storeId: store.id,
                  barHeight: barHeight,
                  bandHeight: bandHeight,
                  categories: showCategories ? categories : const <String>[],
                  productCount: products.valueOrNull?.length,
                  postCount: posts.valueOrNull?.length,
                ),
              ),
              if (section == StoreProfileSection.products)
                StoreProductsSliver(
                  storeId: store.id,
                  minExtent: gridMinExtent,
                  ordering: ordering,
                )
              else
                ProfileFeedSliver(store: store),
              SliverToBoxAdapter(
                child: SizedBox(height: bottomInset),
              ),
            ],
          ),
        );
      },
    );

    // Always this Column, so the scroll view stays the same element (and
    // keeps its offset) when the strip comes or goes. The strip sits below it
    // inside the 424 frame, not in the Scaffold's bottom bar (which would run
    // the full width up to 899). The LayoutBuilder is inside the Expanded, so
    // `gridMinExtent` measures the real viewport.
    return Column(
      children: <Widget>[
        Expanded(child: scrollView),
        if (orderSummary != null)
          StoreOrderStrip(
            summary: orderSummary,
            bottomPadding: 8 + safeBottom,
          ),
      ],
    );
  }

  /// The pinned section bar's extent, which a sliver delegate has to state up
  /// front and cannot measure.
  ///
  /// 12 above the label, 9 below it, then the 3px rule. The label's own line is
  /// derived from the active text scale so the bar grows with it instead of
  /// clipping — the same reason the action-pill strip sizes itself.
  static double _sectionBarHeight(BuildContext context) {
    final labelLine = MediaQuery.textScalerOf(context)
        .scale(AgoraTokens.title14.fontSize ?? 14) *
        1.35;
    return 12 + labelLine + 9 + AgoraTokens.tabUnderline;
  }
}

/// The pinned header: the section bar, and under it the category tabs when
/// [bandHeight] is above zero. Both heights are stated by the page, which
/// draws the tabs under the same condition it sizes them.
class _SectionBarDelegate extends SliverPersistentHeaderDelegate {
  final String storeId;
  final double barHeight;

  /// Zero when the category tabs are not drawn.
  final double bandHeight;
  final List<String> categories;
  final int? productCount;
  final int? postCount;

  const _SectionBarDelegate({
    required this.storeId,
    required this.barHeight,
    required this.bandHeight,
    required this.categories,
    required this.productCount,
    required this.postCount,
  });

  @override
  double get minExtent => barHeight + bandHeight;

  @override
  double get maxExtent => barHeight + bandHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final bar = StoreProfileSectionBar(
      productCount: productCount,
      postCount: postCount,
    );
    if (bandHeight <= 0) return bar;

    return Column(
      children: <Widget>[
        SizedBox(height: barHeight, child: bar),
        SizedBox(
          height: bandHeight,
          child: StoreCategoryTabs(storeId: storeId, categories: categories),
        ),
      ],
    );
  }

  @override
  bool shouldRebuild(_SectionBarDelegate oldDelegate) {
    // The selected category is not compared: the tabs watch it themselves.
    return oldDelegate.storeId != storeId ||
        oldDelegate.barHeight != barHeight ||
        oldDelegate.bandHeight != bandHeight ||
        !listEquals(oldDelegate.categories, categories) ||
        oldDelegate.productCount != productCount ||
        oldDelegate.postCount != postCount;
  }
}

/// What a profile shows when the store behind the link cannot be resolved.
///
/// One state for "not found" and "lookup failed" on purpose: from the
/// shopper's side they are the same event, and retry covers both.
class _ProfileMessage extends ConsumerWidget {
  final VoidCallback onRetry;

  /// The profile's own back affordance lives on the cover, which this state
  /// does not draw. Without this a missing store from a shared link was a
  /// page with no way out but the browser. False on the owner's tab.
  final bool showBackButton;

  /// The lookup failed, rather than genuinely finding no store behind the id.
  /// A failed fetch must not claim the store "is not available" — that reads
  /// as taken down, when a retry might well succeed.
  final bool failed;

  const _ProfileMessage({
    required this.onRetry,
    required this.showBackButton,
    this.failed = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AgoraTokens.s26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              failed ? Icons.cloud_off_rounded : Icons.storefront_outlined,
              size: 44,
              color: theme.colorScheme.onSurface.withOpacity(0.35),
            ),
            const SizedBox(height: AgoraTokens.s16),
            Text(
              failed ? l10n.somethingWentWrong : l10n.storeProfileMissingTitle,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.title17)
                  .copyWith(color: theme.colorScheme.onSurface),
            ),
            // A failed lookup says so and stops there, exactly as `_MissingState`
            // does on the product page: no second sentence is true yet, since
            // a retry might still find the store.
            if (!failed) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                l10n.storeProfileMissingBody,
                textAlign: TextAlign.center,
                style: ref.localizedStyle(AgoraTokens.body135).copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
            const SizedBox(height: AgoraTokens.s18),
            SizedBox(
              height: AgoraTokens.primaryButtonMin,
              child: FilledButton(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  // The state's one primary action: plum with its own ink.
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AgoraTokens.r13),
                  ),
                ),
                child: Text(ref.l((l) => l.retry)),
              ),
            ),
            if (showBackButton) ...<Widget>[
              const SizedBox(height: AgoraTokens.s10),
              TextButton(
                // The cover's rule: pop when there is a page beneath, go home
                // from a cold link.
                onPressed: () {
                  if (Navigator.of(context).canPop()) {
                    Navigator.of(context).pop();
                  } else {
                    context.go('/');
                  }
                },
                child: Text(l10n.back),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
