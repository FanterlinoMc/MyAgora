import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:myagoraz/systems/providers.dart';

import '../../../../helpers/media_url_resolver.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../Notification/commerce_ui.dart';
import '../discover_providers.dart';

String _normalizedValue(dynamic value) {
  return value?.toString().trim() ?? '';
}

String _storeNameFromMap(Map<String, dynamic> data) {
  return CommerceFallbacks.storeName(
    _normalizedValue(
      data['business_name'] ??
          data['businessName'] ??
          data['store_name'] ??
          data['storeName'] ??
          data['name'],
    ),
  );
}

String _storeCategoryFromMap(
  Map<String, dynamic> data,
  AppLocalizations localizations,
) {
  final raw = _normalizedValue(data['category'] ?? data['categories']);
  if (raw.isEmpty) {
    return localizations.browseCuratedPicksNearby;
  }
  return raw
      .split(',')
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .join(' • ');
}

String _storePhotoFromMap(Map<String, dynamic> data) {
  return resolveMediaUrl(
    data['photo_url'] ??
        data['photoUrl'] ??
        data['profilePhoto'] ??
        data['logo'],
    bucketCandidates: storeImageBuckets,
  );
}

String _storeDescriptionFromMap(Map<String, dynamic> data) {
  return _normalizedValue(
    data['description'] ?? data['shortDescription'] ?? data['tagline'],
  );
}

double _storeRatingFromMap(Map<String, dynamic> data) {
  final value = data['rating'] ?? data['averageRating'];
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '') ?? 0.0;
}

String _storeNavigationId(Map<String, dynamic> data) {
  final ownerId = _normalizedValue(data['owner_id'] ?? data['ownerId']);
  if (ownerId.isNotEmpty) {
    return ownerId;
  }
  return _normalizedValue(data['id'] ?? data['storeId'] ?? data['userId']);
}

void _openStorePreview(BuildContext context, Map<String, dynamic> data) {
  final theme = Theme.of(context);
  final l = AppLocalizations.of(context)!;
  final storeId = _storeNavigationId(data);
  final photo = _storePhotoFromMap(data);
  final name = _storeNameFromMap(data);
  final rating = _storeRatingFromMap(data);
  final category = _storeCategoryFromMap(data, l);
  final excerpt = _storeDescriptionFromMap(data);

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: theme.colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 56,
                  height: 5,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outline.withOpacity(0.24),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AdaptiveRemoteImage(
                imageUrl: photo,
                height: 180,
                width: double.infinity,
                borderRadius: BorderRadius.circular(20),
                placeholderIcon: Icons.storefront_outlined,
                errorIcon: Icons.store_mall_directory_outlined,
              ),
              const SizedBox(height: 16),
              Text(
                name,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (rating > 0) RatingBadge(rating: rating),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceVariant.withOpacity(0.45),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      category,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              if (excerpt.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  excerpt,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.76),
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: storeId.isEmpty
                          ? null
                          : () {
                              Navigator.of(ctx).pop();
                              context.pushNamed(
                                'profile_direct',
                                pathParameters: {'userId': storeId},
                              );
                            },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(l.visitStore),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(l.close),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class DiscoverStoresGrid extends ConsumerWidget {
  final int columns;
  const DiscoverStoresGrid({this.columns = 2, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ref.watch(selectedCategoryProvider);
    final storesAsync = ref.watch(browsingStoresProvider(category));
    final l = AppLocalizations.of(context)!;

    return storesAsync.when(
      data: (stores) {
        if (stores.isEmpty) {
          return _buildEmptyState(context, category ?? 'All');
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final crossAxisCount = width >= 1100
                ? 5
                : width >= 820
                    ? 4
                    : width >= 560
                        ? 3
                        : 2;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Text(
                    l.recommendationForYou,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemCount: stores.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      childAspectRatio: width < 560 ? 0.9 : 0.9,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      mainAxisExtent: width < 560 ? 250 : 260),
                  itemBuilder: (context, index) {
                    final store = stores[index];
                    return _StoreGridItem(
                      store: store,
                      onTap: () => _openStorePreview(context, store),
                    );
                  },
                ),
              ],
            );
          },
        );
      },
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: LoadingSkeleton.grid(itemCount: 4),
      ),
      error: (err, stack) => _buildErrorState(context, ref, category),
    );
  }

  Widget _buildEmptyState(BuildContext context, String category) {
    final l = AppLocalizations.of(context)!;
    return EmptyStateWidget(
      icon: Icons.storefront_outlined,
      title: l.noStoresAvailable,
      message: category == 'All'
          ? l.freshRecommendationsWillAppearHereAsNearbyStoresGoLive
          : l.noStoresMatchYourSearch,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
    );
  }

  Widget _buildErrorState(
    BuildContext context,
    WidgetRef ref,
    String? category,
  ) {
    final l = AppLocalizations.of(context)!;
    return EmptyStateWidget(
      icon: Icons.wifi_tethering_error_rounded,
      title: l.storesUnavailable,
      message: l.couldNotLoadStoreRecommendationsRightNow,
      actionLabel: l.tryAgain,
      onAction: () => ref.refresh(browsingStoresProvider(category)),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
    );
  }
}

class _StoreGridItem extends StatelessWidget {
  final Map<String, dynamic> store;
  final VoidCallback onTap;

  const _StoreGridItem({required this.store, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return StoreCard(
      width: double.infinity,
      name: _storeNameFromMap(store),
      category: _storeCategoryFromMap(store, l),
      imageUrl: _storePhotoFromMap(store),
      rating:
          _storeRatingFromMap(store) > 0 ? _storeRatingFromMap(store) : null,
      ctaLabel: l.preview,
      onTap: onTap,
    );
  }
}
