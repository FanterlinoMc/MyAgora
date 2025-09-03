import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/text_styles.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';
import '../../pages/profile/product_row.dart';

class FavoritePage extends ConsumerWidget {
  const FavoritePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favorites = ref.watch(getFavorites);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        leading: SizedBox.shrink(),
        title: Text(
          'Favorites',
          style: headingSmall.copyWith(
              color: Theme.of(context).colorScheme.onSurface),
        ),
        centerTitle: true,
      ),
      body: favorites.when(
        data: (snapshot) {
          final docs = snapshot.docs;
          if (docs.isEmpty) {
            return const _EmptyFavorites();
          }

          final cards = docs.map((doc) => _FavoriteCard(doc: doc)).toList();
          return ResponsiveCardGrid(cards: cards);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(
          child: Text(
            'Failed to load favorites',
            style: bodySmall.copyWith(
                color: Theme.of(context).colorScheme.onSurface),
          ),
        ),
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
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 10,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: photoUrl.isNotEmpty
                    ? Image.network(
                        photoUrl,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: 200,
                      )
                    : Container(
                        color: Colors.grey[200],
                        child: const Icon(Icons.image,
                            size: 48, color: Colors.grey),
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              name.isNotEmpty ? name : 'Unnamed Product',
              style: bodyMedium.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              price != null ? '$price EGP' : '—',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyFavorites extends StatelessWidget {
  const _EmptyFavorites();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_border,
              size: 56, color: Theme.of(context).colorScheme.onSurface),
          SizedBox(height: 12),
          Text('No favorites yet',
              style: bodySmall.copyWith(
                  color: Theme.of(context).colorScheme.onSurface)),
        ],
      ),
    );
  }
}
