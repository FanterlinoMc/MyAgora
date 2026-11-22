import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/change_notifiiers.dart';
import '../../../../helpers/media_url_resolver.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/realtime_ranking_providers.dart';
import '../../../../providers/unified_favorites_provider.dart';
import '../../../../ui/Notification/commerce_ui.dart';
import '../category_theme.dart';
import '../discover_providers.dart';
import '../web/ranked_desktop_page.dart' show sortOptionLabel;
import 'ranked_formatting.dart';
import 'storefront.dart' show StorefrontFrontage;

/// "Every store" — the full list under the Ranked board (phone, spec 1a).
///
/// The grid owns its own header: title, a count of the cards actually shown,
/// and the one sort control on this part of the page. It replaced a category
/// card that repeated the pinned chips above it, opened the same sheet as the
/// masthead's filter icon from a second button, and wore pills that looked
/// tappable but were not.
class DiscoverStoresGrid extends ConsumerWidget {
  /// Opens the page's sort & filters sheet. Null hides the sort control — the
  /// desktop page (3a) passes null because its masthead already carries the
  /// sort and service controls.
  final VoidCallback? onOpenControls;

  /// Inset on each side of the header and the grid. 16 on the phone frame; the
  /// desktop page passes 0 so the list lines up with the board's edges.
  final double horizontalPadding;

  /// An optional one-line note under the count, e.g. what the page's controls
  /// apply to. Null renders nothing.
  final String? scopeNote;

  const DiscoverStoresGrid({
    super.key,
    this.onOpenControls,
    this.horizontalPadding = 16,
    this.scopeNote,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final category = ref.watch(selectedDiscoverCategoryProvider);
    final storesAsync = ref.watch(browsingStoresProvider(category));
    final rankingAsync = ref.watch(rankingStreamProvider(category));
    final sort = ref.watch(discoverSortOptionProvider);
    final serviceFilter = ref.watch(discoverServiceFilterProvider);
    final delivery = ref.watch(deliveryFeeNotifierProvider);
    final hasLocation = delivery.customerLat != 0 && delivery.customerLng != 0;
    final isAllCategories = normalizeDiscoverCategory(category) == 'All';

    final title = isAllCategories
        ? l10n.rankedGridEveryStore
        : l10n.rankedGridEveryStoreIn(localizedCategoryTitle(l10n, category));

    return storesAsync.when(
      data: (stores) {
        final ranking = rankingAsync.maybeWhen(
          data: (items) => items,
          orElse: () => const <RankedStoreWithMovement>[],
        );
        final rankingByStoreId = <String, RankedStoreWithMovement>{
          for (final item in ranking) item.id: item,
        };

        final processedStores = _prepareStores(
          l10n: l10n,
          stores: stores,
          rankingByStoreId: rankingByStoreId,
          sort: sort,
          serviceFilter: serviceFilter,
          userLat: hasLocation ? delivery.customerLat : null,
          userLng: hasLocation ? delivery.customerLng : null,
        );

        // The count is the list below it, after the service filter — not the
        // row count `browsingStoresProvider` returned before filtering.
        final header = _GridHeader(
          title: title,
          countLabel: l10n.rankedGridStoreCount(
            processedStores.length,
            localeInt(context, processedStores.length),
          ),
          sortLabel: l10n.rankedSortLabel(sortOptionLabel(l10n, sort)),
          onOpenControls: onOpenControls,
          horizontalPadding: horizontalPadding,
          scopeNote: scopeNote,
        );

        if (processedStores.isEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              header,
              EmptyStateWidget(
                icon: Icons.storefront_outlined,
                title: l10n.rankedGridEmptyTitle,
                message: isAllCategories
                    ? l10n.rankedGridEmptyBodyAll
                    : l10n.rankedGridEmptyBodyCategory,
                actionLabel: l10n.rankedGridResetFilters,
                onAction: () {
                  ref.read(discoverSortOptionProvider.notifier).state =
                      DiscoverSortOption.popularity;
                  ref.read(discoverServiceFilterProvider.notifier).state =
                      DiscoverServiceFilter.all;
                },
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              ),
            ],
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final crossAxisCount = width >= 1280
                ? 4
                : width >= 980
                    ? 3
                    : width >= 620
                        ? 2
                        : 1;
            final compact = width < 420;
            final cardHeight = width >= 980 ? 112.0 : (compact ? 98.0 : 104.0);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // The "Recommended" shelf used to sit here showing the same
                // stores as the ranked street above it, in a second card
                // style. One street of shopfronts, then the full list.
                header,
                const SizedBox(height: 12),
                GridView.builder(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemCount: processedStores.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossAxisCount,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    mainAxisExtent: cardHeight,
                  ),
                  itemBuilder: (context, index) {
                    return _DiscoveryStoreCard(store: processedStores[index]);
                  },
                ),
              ],
            );
          },
        );
      },
      loading: () => _StoresLoadingState(
        horizontalPadding: horizontalPadding,
        showSortPlaceholder: onOpenControls != null,
      ),
      error: (_, __) => EmptyStateWidget(
        icon: Icons.wifi_tethering_error_rounded,
        title: l10n.rankedGridErrorTitle,
        message: l10n.rankedGridErrorBody,
        actionLabel: l10n.retry,
        onAction: () => ref.refresh(browsingStoresProvider(category)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      ),
    );
  }
}

/// Title and count on the leading side, one sort button on the trailing side,
/// on a single row.
///
/// Widths: the row is the frame less 16 a side — 328 at 360, 392 at 424. The
/// button is capped at 45% of that (147 / 176) and ellipsises its label past
/// it; the title is the `Expanded` remainder and wraps to two lines, then
/// ellipsises. Nothing in the row is rigid except the 44 minimum tap box and
/// the 10 gap, so a raised text scale shortens labels instead of overflowing.
class _GridHeader extends StatelessWidget {
  final String title;
  final String countLabel;
  final String sortLabel;
  final VoidCallback? onOpenControls;
  final double horizontalPadding;
  final String? scopeNote;

  const _GridHeader({
    required this.title,
    required this.countLabel,
    required this.sortLabel,
    required this.onOpenControls,
    required this.horizontalPadding,
    required this.scopeNote,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final note = scopeNote?.trim() ?? '';

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxButtonWidth = constraints.maxWidth * 0.45;

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AgoraTokens.localized(context, AgoraTokens.title17)
                          .copyWith(color: colorScheme.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      countLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          AgoraTokens.localized(context, AgoraTokens.label115)
                              .copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                    if (note.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        note,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AgoraTokens.localized(
                          context,
                          AgoraTokens.label115,
                        ).copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
              if (onOpenControls != null) ...<Widget>[
                const SizedBox(width: AgoraTokens.s10),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxButtonWidth),
                  child: OutlinedButton(
                    onPressed: onOpenControls,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      tapTargetSize: MaterialTapTargetSize.padded,
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        10,
                        6,
                        12,
                        6,
                      ),
                      foregroundColor: colorScheme.onSurface,
                      side: BorderSide(color: AgoraTokens.hairlineOn(context)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AgoraTokens.r11),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.tune_rounded,
                          size: AgoraTokens.icon17,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            sortLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AgoraTokens.localized(
                              context,
                              AgoraTokens.label125,
                            ).copyWith(color: colorScheme.onSurface),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ProcessedStore {
  final Map<String, dynamic> data;
  final String storeId;
  final String profileId;
  final String name;
  final String category;
  final String description;
  final String city;
  final String address;
  final String workingHours;
  final String productType;
  final String imageUrl;

  /// The average review rating shown on the card and used by the rating sort.
  /// Taken from the ranking row when the store is on the board (the same
  /// number the board above prints), else from the store row.
  final double rating;

  /// Paired with [rating] from the same source.
  final int reviewCount;
  final DateTime? createdAt;
  final double? distanceKm;
  final RankedStoreWithMovement? ranking;

  const _ProcessedStore({
    required this.data,
    required this.storeId,
    required this.profileId,
    required this.name,
    required this.category,
    required this.description,
    required this.city,
    required this.address,
    required this.workingHours,
    required this.productType,
    required this.imageUrl,
    required this.rating,
    required this.reviewCount,
    required this.createdAt,
    required this.distanceKm,
    required this.ranking,
  });
}

List<_ProcessedStore> _prepareStores({
  required AppLocalizations l10n,
  required List<Map<String, dynamic>> stores,
  required Map<String, RankedStoreWithMovement> rankingByStoreId,
  required DiscoverSortOption sort,
  required DiscoverServiceFilter serviceFilter,
  required double? userLat,
  required double? userLng,
}) {
  final processed = stores.map((store) {
    final storeId = _text(store['id'] ?? store['storeId']);
    final lat = _double(store['latitude']);
    final lng = _double(store['longitude']);
    final distance = userLat != null &&
            userLng != null &&
            lat != null &&
            lng != null &&
            !(lat == 0 && lng == 0)
        ? _distanceKm(userLat, userLng, lat, lng)
        : null;
    final ranking = rankingByStoreId[storeId];

    return _ProcessedStore(
      data: store,
      storeId: storeId,
      // First non-empty, not `??`: `StoreModel.toMap` writes `owner_id` as ''
      // rather than null when it is missing, so `??` never reached the store
      // id and the card's tap did nothing. `/p/:id` accepts either: the
      // resolver tries owners first, then the store id
      // (`_resolveProfileStore`, `streams_providers.dart`).
      profileId: _firstNonEmpty(<dynamic>[
        store['owner_id'],
        store['ownerId'],
        storeId,
      ]),
      name: CommerceFallbacks.storeName(
        _text(
          store['business_name'] ??
              store['businessName'] ??
              store['store_name'] ??
              store['storeName'] ??
              store['name'],
        ),
        localizations: l10n,
      ),
      category: _text(store['category'] ?? store['categories']),
      description: _text(
        store['description'] ?? store['shortDescription'] ?? store['tagline'],
      ),
      city: _text(store['city']),
      address: _text(store['address']),
      workingHours: _text(store['working_hours'] ?? store['workingHours']),
      productType: _text(store['product_type'] ?? store['productType']),
      // Resolved here, at the one point the raw row is read. `AdaptiveRemoteImage`
      // used to call `resolveMediaUrl` itself, but with no bucket candidates,
      // so a bucket-relative path fell through unresolved; these rows are read
      // straight from `stores` rather than through `StoreModel.fromMap`, so
      // this is the only place that resolution can happen for them.
      imageUrl: resolveMediaUrl(
        store['photo_url'] ??
            store['photoUrl'] ??
            store['profilePhoto'] ??
            store['logo'],
        bucketCandidates: storeImageBuckets,
      ),
      // One source per store for both numbers, so the card, the rating sort
      // and the board above can never disagree about the same store.
      rating: ranking?.averageRating ??
          _double(store['rating'] ?? store['averageRating']) ??
          0,
      reviewCount: ranking?.reviewCount ??
          _int(store['review_count'] ?? store['reviewCount']),
      createdAt: _date(store['created_at'] ?? store['createdAt']),
      distanceKm: distance,
      ranking: ranking,
    );
  }).where((store) {
    // Folded the way the server's product-mirror trigger folds it
    // (`upper(replace(product_type, '-', '_'))`), so an "in-store" or
    // "In Store" row is not dropped by both service choices.
    final type = store.productType
        .trim()
        .toUpperCase()
        .replaceAll('-', '_')
        .replaceAll(' ', '_');
    switch (serviceFilter) {
      case DiscoverServiceFilter.delivery:
        return type == 'DELIVERY';
      case DiscoverServiceFilter.inStore:
        return type == 'IN_STORE';
      case DiscoverServiceFilter.all:
        return true;
    }
  }).toList();

  processed.sort((a, b) => _compareStores(a, b, sort));
  return processed;
}

int _compareStores(
  _ProcessedStore a,
  _ProcessedStore b,
  DiscoverSortOption sort,
) {
  switch (sort) {
    case DiscoverSortOption.rating:
      return _compareByRating(a, b);
    case DiscoverSortOption.newest:
      final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final byDate = bDate.compareTo(aDate);
      if (byDate != 0) {
        return byDate;
      }
      return _compareByRating(a, b);
    case DiscoverSortOption.nearest:
      final aDistance = a.distanceKm ?? double.infinity;
      final bDistance = b.distanceKm ?? double.infinity;
      final byDistance = aDistance.compareTo(bDistance);
      if (byDistance != 0) {
        return byDistance;
      }
      return _compareByRating(a, b);
    case DiscoverSortOption.popularity:
      final aScore = a.ranking?.rankingScore ?? 0;
      final bScore = b.ranking?.rankingScore ?? 0;
      final byRank = bScore.compareTo(aScore);
      if (byRank != 0) {
        return byRank;
      }
      return _compareByRating(a, b);
  }
}

int _compareByRating(_ProcessedStore a, _ProcessedStore b) {
  final byRating = b.rating.compareTo(a.rating);
  if (byRating != 0) {
    return byRating;
  }
  final byReviews = b.reviewCount.compareTo(a.reviewCount);
  if (byReviews != 0) {
    return byReviews;
  }
  return a.name.compareTo(b.name);
}

/// The favourite button's tap target: the spec's 44 floor
/// (`AgoraTokens.minTarget` is 38, a control height, not this floor).
const double _favoriteHitTarget = 44;

class _DiscoveryStoreCard extends ConsumerWidget {
  final _ProcessedStore store;

  const _DiscoveryStoreCard({
    required this.store,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final compact = MediaQuery.of(context).size.width < 420;
    final isFavorite = ref.watch(isStoreFavoritedProvider(store.storeId));
    final isPending = ref.watch(isStoreFavoritePendingProvider(store.storeId));
    final colorScheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;

    // The logo fills the card height minus its padding, instead of floating
    // small inside it: 98-20 compact, 104-24 elsewhere.
    final imageSize = compact ? 74.0 : 78.0;

    final labelStyle = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        // A white card on the paper page (redesign `--surface`), flat, with
        // the 1px card edge and no shadow.
        color: colorScheme.surfaceContainerLow,
        border: Border.all(
          color: colorScheme.outlineVariant.withOpacity(isLight ? 1 : 0.9),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openStore(context, store.profileId),
          child: Padding(
            padding: EdgeInsets.all(compact ? 10 : 12),
            child: Row(
              children: <Widget>[
                _DiscoveryLogo(
                  imageUrl: store.imageUrl,
                  category: store.category,
                  size: imageSize,
                  rank: store.ranking?.currentRank,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        store.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w900,
                                ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _cardMetaLine(l10n, store),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurface.withOpacity(
                                isLight ? 0.78 : 0.62,
                              ),
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 6),
                      _RatingLine(
                        store: store,
                        l10n: l10n,
                        labelStyle: labelStyle,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: isPending
                      ? null
                      : () => _toggleFavorite(context, ref, store),
                  // The tooltip is also the button's semantic label.
                  tooltip: isFavorite
                      ? l10n.favouritesRemoveStore
                      : l10n.favouritesSaveStore,
                  icon: Icon(
                    isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: isFavorite
                        ? colorScheme.error
                        : colorScheme.onSurfaceVariant,
                    size: compact ? 20 : 22,
                  ),
                  padding: EdgeInsets.zero,
                  // The 44 × 44 hit-target floor (Design System Tokens); the
                  // icon itself stays 20/22.
                  constraints: const BoxConstraints(
                    minWidth: _favoriteHitTarget,
                    minHeight: _favoriteHitTarget,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleFavorite(
    BuildContext context,
    WidgetRef ref,
    _ProcessedStore store,
  ) async {
    final result =
        await ref.read(unifiedFavoritesProvider.notifier).toggleStore(
              storeId: store.storeId,
              storeName: store.name,
            );

    if (!context.mounted || result.message.isEmpty) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message)),
    );
  }
}

/// "4.3 · 12 reviews", or "No reviews yet".
///
/// The same reading the board gives the same store: the ladder's predicate
/// (`reviewCount > 0 && averageRating > 0`), the rating in Western digits via
/// `latinScore`, the count in the locale's digits. It used to print the
/// ranking formula's output as "Score 3.5", a second number for a store the
/// board above had just shown with its rating.
class _RatingLine extends StatelessWidget {
  final _ProcessedStore store;
  final AppLocalizations l10n;
  final TextStyle? labelStyle;

  const _RatingLine({
    required this.store,
    required this.l10n,
    required this.labelStyle,
  });

  @override
  Widget build(BuildContext context) {
    if (store.reviewCount <= 0) {
      return Text(
        l10n.noReviewsYet,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: labelStyle,
      );
    }

    final hasRating = store.rating > 0;
    final count = l10n.rankedReviewCount(
      store.reviewCount,
      localeInt(context, store.reviewCount),
    );

    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          if (hasRating) ...<InlineSpan>[
            TextSpan(
              text: latinScore(store.rating),
              style: labelStyle?.copyWith(
                color: AgoraTokens.accentOn(context),
                fontWeight: FontWeight.w900,
              ),
            ),
            const TextSpan(text: ' · '),
          ],
          TextSpan(text: count),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: labelStyle,
    );
  }
}

/// The store's photograph, or the mark for its category.
///
/// `StorefrontFrontage` rather than `AdaptiveRemoteImage`: the latter draws a
/// broken-image glyph over the literal English string "Image unavailable"
/// (`commerce_ui.dart:95-108`, hardcoded in both its empty and its error
/// branch), which on this 74–78 tile is both an error message shown to a
/// shopper who can do nothing about it and, in Arabic, English text on an RTL
/// screen — and an icon stacked over a line of text does not fit a 74 box.
/// Every other store tile in this folder already uses the category mark; this
/// one was the exception.
class _DiscoveryLogo extends StatelessWidget {
  final String imageUrl;
  final String category;
  final double size;
  final int? rank;

  const _DiscoveryLogo({
    required this.imageUrl,
    required this.category,
    required this.size,
    this.rank,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        SizedBox(
          width: size,
          height: size,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: StorefrontFrontage(
              imageUrl: imageUrl,
              category: category,
            ),
          ),
        ),
      ],
    );
  }
}

/// The grid's shape while the store list is in flight: the header row, then
/// three cards at the compact card height.
class _StoresLoadingState extends StatelessWidget {
  final double horizontalPadding;

  /// Matches the header: no sort-button block when the grid has no sort
  /// control.
  final bool showSortPlaceholder;

  const _StoresLoadingState({
    required this.horizontalPadding,
    required this.showSortPlaceholder,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        Theme.of(context).colorScheme.surfaceContainer;

    Widget block({
      required double height,
      double? width,
      double radius = 12,
    }) {
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    block(height: 20, width: 140, radius: 8),
                    const SizedBox(height: 6),
                    block(height: 12, width: 70, radius: 6),
                  ],
                ),
              ),
              if (showSortPlaceholder) ...<Widget>[
                const SizedBox(width: AgoraTokens.s10),
                block(height: 44, width: 120, radius: AgoraTokens.r11),
              ],
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < 3; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: 12),
            block(height: 98, radius: 16),
          ],
        ],
      ),
    );
  }
}

void _openStore(BuildContext context, String profileId) {
  if (profileId.isEmpty) {
    // A card with no id at all (both `owner_id` and `id` missing) used to be
    // a silent dead tap. `openStorefront` (`storefront.dart`) faced the same
    // gap and now says so; this grid keeps its own copy of the open call
    // (see the known-issues note on the duplication) so it needs the same fix.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.storeUnavailable),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }

  context.pushNamed(
    'profile_direct',
    pathParameters: <String, String>{'userId': profileId},
  );
}

/// "Coffee Shops · Zamalek", with the category in the reader's language. A
/// store with neither falls back to a localised "Local business".
String _cardMetaLine(AppLocalizations l10n, _ProcessedStore store) {
  // `stores.categories` can be a comma-separated list; the first segment is
  // the only part that can be relied on (as `primaryCategory` does).
  final firstCategory = store.category.split(',').first.trim();
  final parts = <String>[
    if (firstCategory.isNotEmpty && firstCategory != 'All')
      localizedCategoryTitle(l10n, firstCategory),
    if (_locationLabel(store).isNotEmpty) _locationLabel(store),
  ];

  if (parts.isEmpty) {
    return l10n.rankedGridLocalBusiness;
  }

  return parts.join(' · ');
}

String _locationLabel(_ProcessedStore store) {
  if (store.city.isNotEmpty) {
    return store.city;
  }
  return store.address;
}

String _text(dynamic value) => value?.toString().trim() ?? '';

String _firstNonEmpty(List<dynamic> values) {
  for (final value in values) {
    final text = _text(value);
    if (text.isNotEmpty) return text;
  }
  return '';
}

double? _double(dynamic value) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '');
}

int _int(dynamic value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

DateTime? _date(dynamic value) {
  final text = value?.toString();
  if (text == null || text.isEmpty) {
    return null;
  }
  return DateTime.tryParse(text);
}

double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
  const earthRadiusKm = 6371.0;
  final dLat = _toRadians(lat2 - lat1);
  final dLon = _toRadians(lon2 - lon1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_toRadians(lat1)) *
          math.cos(_toRadians(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return earthRadiusKm * c;
}

double _toRadians(double degrees) => degrees * (math.pi / 180.0);
