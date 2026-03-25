import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Models/store.dart';
import '../../../../Widgets/shimmer_loading.dart';
import '../../../../Widgets/spacing.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/router.dart';
import '../../../../helpers/streams_providers.dart';
import '../../../Notification/commerce_ui.dart';

class StoreCarousel extends ConsumerWidget {
  const StoreCarousel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storesAsync = ref.watch(getStores);

    return storesAsync.when(
      data: (stores) {
        if (stores.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.storefront_outlined,
            title: ref.l((localizations) => localizations.noStoresFound ?? 'No stores found'),
            message: 'Fresh recommendations will appear here as new stores go live.',
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.base),
              child: SectionHeader(
                title: 'Discover stores',
                subtitle: 'Browse nearby brands and standout storefronts',
                actionLabel: 'See All',
                onAction: () {
                  if (context.mounted) {
                    context.push('/SearchScreen');
                  }
                },
              ),
            ),
            const SizedBox(height: AppSpacing.base),
            SizedBox(
              height: 288,
              child: PageView.builder(
                controller: PageController(viewportFraction: 0.62),
                padEnds: false,
                physics: const BouncingScrollPhysics(
                  parent: PageScrollPhysics(),
                ),
                itemCount: stores.length,
                itemBuilder: (context, index) {
                  final store = stores[index];
                  return Padding(
                    padding: EdgeInsets.only(
                      left: index == 0 ? AppSpacing.base : AppSpacing.small,
                      right: AppSpacing.small,
                      bottom: AppSpacing.small,
                    ),
                    child: _StoreCarouselCard(store: store),
                  );
                },
              ),
            ),
          ],
        );
      },
      loading: () => SizedBox(
        height: 280,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.base),
          itemCount: 3,
          separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.base),
          itemBuilder: (_, __) => const SizedBox(
            width: 220,
            child: ShimmerProductCard(height: 260, isCompact: true),
          ),
        ),
      ),
      error: (_, __) => const EmptyStateWidget(
        icon: Icons.store_mall_directory_outlined,
        title: 'Store feed unavailable',
        message: 'We could not load store recommendations right now.',
      ),
    );
  }
}

class _StoreCarouselCard extends ConsumerWidget {
  const _StoreCarouselCard({required this.store});

  final StoreModel store;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return StoreCard(
      name: store.businessName,
      category: store.categories.isNotEmpty
          ? store.categories
          : store.description,
      imageUrl: store.photoUrl,
      rating: store.rating > 0 ? store.rating : null,
      onTap: () {
        if (context.mounted) {
          context.push(profileLocation(store.ownerId));
        }
      },
    );
  }
}
