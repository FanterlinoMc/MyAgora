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
    final favoritesState = ref.watch(getFavorites);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          ref.l((localizations) => localizations.favorite ?? 'Favorites'),
          style: headingSmall.copyWith(
              color: Theme.of(context).colorScheme.onSurface),
        ),
        centerTitle: true,
      ),
      body: AsyncValueBuilder<QuerySnapshot<Map<String, dynamic>>>(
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
