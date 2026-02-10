import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/text_styles.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';
import '../../../helpers/localization_helper.dart';
import '../../pages/profile/product_row.dart';

import '../../../Widgets/empty_states.dart';
import '../../../Widgets/state_builders.dart';
import '../../../helpers/error_mapper.dart';

class FavoritePage extends ConsumerWidget {
  const FavoritePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: theme.colorScheme.surface,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          elevation: 0,
          backgroundColor: theme.colorScheme.surface,
          title: Text(
            ref.l((localizations) => localizations.favorite ?? 'Favorites'),
            style: headingSmall.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
          bottom: TabBar(
            indicatorColor: theme.colorScheme.primary,
            indicatorWeight: 3,
            labelColor: theme.colorScheme.primary,
            unselectedLabelColor: theme.colorScheme.onSurface.withOpacity(0.6),
            labelStyle: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold),
            tabs: [
              Tab(text: ref.l((l) => l.products ?? 'Products')),
              Tab(text: ref.l((l) => 'Stores')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Products Tab
            _buildProductsTab(context, ref),

            // Stores Tab
            _buildStoresTab(context, ref),
          ],
        ),
      ),
    );
  }

  Widget _buildProductsTab(BuildContext context, WidgetRef ref) {
    final favoritesState = ref.watch(getFavorites);

    return AsyncValueBuilder<QuerySnapshot<Map<String, dynamic>>>(
      value: favoritesState,
      isEmpty: (snapshot) => snapshot.docs.isEmpty,
      empty: () => EmptyStates.emptyFavorites(context),
      data: (snapshot) {
        final docs = snapshot.docs;
        final cards = docs.map((doc) => _FavoriteCard(doc: doc)).toList();
        return ResponsiveCardGrid(cards: cards);
      },
      error: (err, stack) => ActionableErrorWidget(
        error: err,
        onRetry: () => ref.refresh(getFavorites),
      ),
    );
  }

  Widget _buildStoresTab(BuildContext context, WidgetRef ref) {
    final favoritesState = ref.watch(getFavoriteStores);

    return AsyncValueBuilder<QuerySnapshot<Map<String, dynamic>>>(
      value: favoritesState,
      isEmpty: (snapshot) => snapshot.docs.isEmpty,
      empty: () => EmptyStates.emptyFavorites(
          context), // Could use a specific empty state for stores if exists
      data: (snapshot) {
        final docs = snapshot.docs;
        final cards = docs.map((doc) => _FavoriteStoreCard(doc: doc)).toList();
        return ResponsiveCardGrid(cards: cards);
      },
      error: (err, stack) => ActionableErrorWidget(
        error: err,
        onRetry: () => ref.refresh(getFavoriteStores),
      ),
    );
  }
}

class _FavoriteCard extends ConsumerWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const _FavoriteCard({required this.doc});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = doc.data();
    final photoUrl = (data['photoUrl'] ?? '').toString();
    final name = (data['name'] ?? '').toString();
    final price = data['price'];
    final storeId = (data['storeId'] ?? '').toString();
    final productId = (data['productId'] ?? '').toString();
    final theme = Theme.of(context);

    return InkWell(
      onTap: () {
        final router = ref.read(cacheState);
        router.chanageCollectionName(storeId);
        router.chanageDocId(productId);
        router.routeSates();
        if (context.mounted) {
          context.push('/DetaliPage');
        }
      },
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 1.0,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: photoUrl.isNotEmpty
                    ? Image.network(
                        photoUrl,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        color: theme.colorScheme.surfaceVariant,
                        child: Icon(Icons.image,
                            size: 48,
                            color: theme.colorScheme.onSurfaceVariant),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              name.isNotEmpty ? name : 'Unnamed Product',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  price != null ? '$price EGP' : '—',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.favorite, size: 20),
                  color: theme.colorScheme.error,
                  onPressed: () {
                    final userId = ref.read(authStateStraem).asData?.value?.uid;
                    if (userId != null) {
                      ref.read(favoritesProvider).toggle(
                            userId: userId,
                            productId: productId,
                            name: name,
                            price: price ?? 0,
                            photoUrl: photoUrl,
                            storeId: storeId,
                          );
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FavoriteStoreCard extends ConsumerWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const _FavoriteStoreCard({required this.doc});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = doc.data();
    final photoUrl = (data['photoUrl'] ?? '').toString();
    final businessName = (data['businessName'] ?? '').toString();
    final storeId = (data['storeId'] ?? '').toString();
    final theme = Theme.of(context);

    return InkWell(
      onTap: () {
        final router = ref.read(cacheState);
        router.chanageRandomString(storeId);
        router.routeSates();
        if (context.mounted) {
          context.push('/ProfileView');
        }
      },
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 1.0,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: photoUrl.isNotEmpty
                    ? Image.network(
                        photoUrl,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        color: theme.colorScheme.surfaceVariant,
                        child: Icon(Icons.store,
                            size: 48,
                            color: theme.colorScheme.onSurfaceVariant),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              businessName.isNotEmpty ? businessName : 'Unnamed Store',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    ref.l((l) => l.visitStore ?? 'Visit Store'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.favorite, size: 20),
                  color: theme.colorScheme.error,
                  onPressed: () {
                    final userId = ref.read(authStateStraem).asData?.value?.uid;
                    if (userId != null) {
                      ref.read(favoritesProvider).toggleStore(
                            userId: userId,
                            storeData: data,
                          );
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
