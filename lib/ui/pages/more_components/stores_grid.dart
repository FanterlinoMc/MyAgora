import 'package:Myagoraz/helpers/firestore_utils.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../helpers/streams_providers.dart';

class StoresGrid extends ConsumerWidget {
  const StoresGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storesAsync = ref.watch(storeMapFiltered);

    return storesAsync.when(
      data: (stores) {
        // normalize various snapshot shapes (QuerySnapshot on mobile, JS array on web, or plain List)
        final List<Map<String, dynamic>> docsData = snapshotToMapList(stores);

        if (docsData.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.store, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                    'No stores found',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.75,
          ),
          itemCount: docsData.length,
          itemBuilder: (context, index) {
            final data = docsData[index];
            final storeName = data['storeName'] ??
                data['businessName'] ??
                data['name'] ??
                'Unknown';
            final photoUrl =
                data['photoUrl'] ?? data['imageUrl'] ?? data['photo'];
            final averageRating = data['averageRating'] ?? 0.0;
            String ratingText;
            try {
              if (averageRating is num) {
                ratingText = (averageRating).toDouble().toStringAsFixed(1);
              } else {
                final s = averageRating.toString();
                ratingText = s.isEmpty ? '0.0' : s;
              }
            } catch (_) {
              ratingText = '0.0';
            }

            return Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: InkWell(
                onTap: () {},
                borderRadius: BorderRadius.circular(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(12),
                        topRight: Radius.circular(12),
                      ),
                      child: Container(
                        height: 120,
                        color: Colors.grey.withOpacity(0.1),
                        child: photoUrl != null && photoUrl.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: photoUrl,
                                fit: BoxFit.cover,
                                errorWidget: (_, __, ___) => Center(
                                  child: Icon(Icons.store,
                                      size: 48, color: Colors.grey.shade400),
                                ),
                              )
                            : Center(
                                child: Icon(Icons.store,
                                    size: 48, color: Colors.grey.shade400),
                              ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              storeName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                const Icon(Icons.star,
                                    size: 14, color: Colors.amber),
                                const SizedBox(width: 4),
                                Text(
                                  ratingText,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator.adaptive()),
      error: (e, _) => Center(child: Text('Error loading stores: $e')),
    );
  }
}
