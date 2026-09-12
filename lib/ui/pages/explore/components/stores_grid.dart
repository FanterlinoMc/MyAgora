import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../helpers/change_notifiiers.dart';
import '../../../../helpers/media_url_resolver.dart';
import '../../../../providers/realtime_ranking_providers.dart';
import '../../../../providers/unified_favorites_provider.dart';
import '../../../../ui/Notification/commerce_ui.dart';
import '../discover_providers.dart';
import 'storefront.dart' show StorefrontFrontage;

class DiscoverStoresGrid extends ConsumerWidget {
  const DiscoverStoresGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ref.watch(selectedDiscoverCategoryProvider);
    final storesAsync = ref.watch(browsingStoresProvider(category));
    final rankingAsync = ref.watch(rankingStreamProvider(category));
    final sort = ref.watch(discoverSortOptionProvider);
    final serviceFilter = ref.watch(discoverServiceFilterProvider);
    final delivery = ref.watch(deliveryFeeNotifierProvider);
    final hasLocation = delivery.customerLat != 0 && delivery.customerLng != 0;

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
          stores: stores,
          rankingByStoreId: rankingByStoreId,
          sort: sort,
          serviceFilter: serviceFilter,
          userLat: hasLocation ? delivery.customerLat : null,
          userLng: hasLocation ? delivery.customerLng : null,
        );

        if (processedStores.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.storefront_outlined,
            title: 'No stores match this view',
            message: category == 'All'
                ? 'Try another sort or filter to surface more stores.'
                : 'Try another category or remove a filter to see more businesses.',
            actionLabel: 'Reset filters',
            onAction: () {
              ref.read(discoverSortOptionProvider.notifier).state =
                  DiscoverSortOption.popularity;
              ref.read(discoverServiceFilterProvider.notifier).state =
                  DiscoverServiceFilter.all;
            },
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                // The "Recommended" shelf used to sit here showing the same
                // stores as the ranked street above it, in a second card
                // style. One street of shopfronts, then the full list.
                _SectionText(
                  title: category == 'All'
                      ? 'Every store'
                      : 'Every store in $category',
                  subtitle: compact
                      ? 'The full list.'
                      : 'Everything on the street, not just the ranked ones.',
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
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
      loading: () => const _StoresLoadingState(),
      error: (_, __) => EmptyStateWidget(
        icon: Icons.wifi_tethering_error_rounded,
        title: 'Stores unavailable',
        message:
            'We could not load store recommendations right now. Try again in a moment.',
        actionLabel: 'Retry',
        onAction: () => ref.refresh(browsingStoresProvider(category)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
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
  final double rating;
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

    return _ProcessedStore(
      data: store,
      storeId: storeId,
      profileId: _text(store['owner_id'] ?? store['ownerId'] ?? storeId),
      name: CommerceFallbacks.storeName(
        _text(
          store['business_name'] ??
              store['businessName'] ??
              store['store_name'] ??
              store['storeName'] ??
              store['name'],
        ),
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
      rating: _double(store['rating'] ?? store['averageRating']) ?? 0,
      reviewCount: _int(store['review_count'] ?? store['reviewCount']),
      createdAt: _date(store['created_at'] ?? store['createdAt']),
      distanceKm: distance,
      ranking: rankingByStoreId[storeId],
    );
  }).where((store) {
    switch (serviceFilter) {
      case DiscoverServiceFilter.delivery:
        return store.productType.toUpperCase() == 'DELIVERY';
      case DiscoverServiceFilter.inStore:
        return store.productType.toUpperCase() == 'IN_STORE';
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

class _DiscoveryStoreCard extends ConsumerWidget {
  final _ProcessedStore store;

  const _DiscoveryStoreCard({
    required this.store,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compact = MediaQuery.of(context).size.width < 420;
    final isFavorite = ref.watch(isStoreFavoritedProvider(store.storeId));
    final isPending = ref.watch(isStoreFavoritePendingProvider(store.storeId));
    final colorScheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final accent = store.ranking != null
        ? _rankAccent(store.ranking!.currentRank)
        : colorScheme.primary;

    // The logo fills the card height minus its padding, instead of floating
    // small inside it: 98-20 compact, 104-24 elsewhere.
    final imageSize = compact ? 74.0 : 78.0;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: colorScheme.surface,
        // Elevation is declared once: a hairline border, no shadow.
        border: Border.all(
          color: colorScheme.outlineVariant.withOpacity(isLight ? 0.9 : 0.4),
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
                        _cardMetaLine(store),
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
                      Text(
                        _storeScoreLabel(store.ranking?.rankingScore),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: isPending
                      ? null
                      : () => _toggleFavorite(context, ref, store),
                  icon: Icon(
                    isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: isFavorite
                        ? Colors.redAccent
                        : colorScheme.onSurfaceVariant,
                    size: compact ? 20 : 22,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  visualDensity: VisualDensity.compact,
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

class _SectionText extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionText({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.of(context).size.width < 420;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            maxLines: compact ? 1 : 2,
            overflow: TextOverflow.ellipsis,
            style: (compact
                    ? Theme.of(context).textTheme.titleLarge
                    : Theme.of(context).textTheme.headlineSmall)
                ?.copyWith(
              fontWeight: FontWeight.w900,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            maxLines: compact ? 2 : 3,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.68),
                ),
          ),
        ],
      ),
    );
  }
}

class _StoresLoadingState extends StatelessWidget {
  const _StoresLoadingState();

  @override
  Widget build(BuildContext context) {
    final color =
        Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.45);

    Container block({
      required double height,
      required double width,
      BorderRadius? radius,
    }) {
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: color,
          borderRadius: radius ?? BorderRadius.circular(18),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const SizedBox(height: 6),
        block(height: 28, width: 230),
        const SizedBox(height: 8),
        block(height: 14, width: 360),
        const SizedBox(height: 16),
        SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: 3,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (_, __) => block(
                height: 132, width: 260, radius: BorderRadius.circular(18)),
          ),
        ),
        const SizedBox(height: 24),
        block(height: 28, width: 250),
        const SizedBox(height: 8),
        block(height: 14, width: 380),
        const SizedBox(height: 16),
        ...List<Widget>.generate(
          3,
          (_) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: block(
              height: 320,
              width: double.infinity,
              radius: BorderRadius.circular(16),
            ),
          ),
        ),
      ],
    );
  }
}

void _openStore(BuildContext context, String profileId) {
  if (profileId.isEmpty) {
    return;
  }

  context.pushNamed(
    'profile_direct',
    pathParameters: <String, String>{'userId': profileId},
  );
}

String _spotlightReason(_ProcessedStore store) {
  if (store.ranking != null && store.ranking!.rankDelta > 0) {
    return 'Fast-rising in the ranking';
  }
  if (store.ranking != null && store.ranking!.currentRank <= 3) {
    return 'Top-tier category performer';
  }
  if (store.rating >= 4.5 && store.reviewCount >= 10) {
    return 'Excellent reviews and strong trust';
  }
  if (store.distanceKm != null) {
    return 'Relevant nearby option';
  }
  if (store.createdAt != null &&
      DateTime.now().difference(store.createdAt!).inDays <= 30) {
    return 'Fresh business worth checking';
  }
  return 'Useful local pick for quick comparison';
}

String _cardMetaLine(_ProcessedStore store) {
  final parts = <String>[
    if (store.category.isNotEmpty) store.category,
    if (_locationLabel(store).isNotEmpty) _locationLabel(store),
  ];

  if (parts.isEmpty) {
    return 'Local business';
  }

  return parts.join(' • ');
}

String _storeScoreLabel(double? score) {
  if (score == null || score <= 0) {
    return 'Score not available';
  }

  return 'Score ${score.toStringAsFixed(1)}';
}

String _quickPickMeta(_ProcessedStore store) {
  final parts = <String>[
    if (store.category.isNotEmpty) store.category,
    if (_locationLabel(store).isNotEmpty) _locationLabel(store),
  ];

  if (parts.isEmpty) {
    return 'Discovery pick';
  }

  return parts.join(' • ');
}

class _StoreMiniPill extends StatelessWidget {
  final String label;
  final Color accent;

  const _StoreMiniPill({
    required this.label,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: accent.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: accent.withOpacity(0.18),
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
            ),
      ),
    );
  }
}

String _locationLabel(_ProcessedStore store) {
  if (store.city.isNotEmpty) {
    return store.city;
  }
  return store.address;
}

String _text(dynamic value) => value?.toString().trim() ?? '';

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

String _serviceLabel(String productType) {
  switch (productType.toUpperCase()) {
    case 'DELIVERY':
      return 'Delivery';
    case 'IN_STORE':
      return 'In-store';
    default:
      return '';
  }
}

Color _rankAccent(int rank) {
  switch (rank) {
    case 1:
      return const Color(0xFFF5B642);
    case 2:
      return const Color(0xFF7DD3FC);
    case 3:
      return const Color(0xFFFB7185);
    default:
      return const Color(0xFF8B9AF8);
  }
}
