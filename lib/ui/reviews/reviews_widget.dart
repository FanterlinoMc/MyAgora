import 'package:Myagoraz/providers/review_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'review_form.dart';
import 'review_item.dart';

class StoreReviewsWidget extends ConsumerWidget {
  final String storeId;
  const StoreReviewsWidget({required this.storeId, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(storeReviewsProvider(storeId));
    final user = FirebaseAuth.instance.currentUser;
    final isOwner = user?.uid == storeId;

    return Column(
      children: [
        // Review submission form
        ReviewForm(storeId: storeId, currentUserId: user?.uid),
        const SizedBox(height: 12),
        reviewsAsync.when(
          data: (reviews) {
            if (reviews.isEmpty)
              return const Center(child: Text('No reviews yet'));
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: reviews.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) => ReviewItem(
                storeId: storeId,
                review: reviews[i],
                isStoreOwner: isOwner,
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) => Center(child: Text('Error loading reviews')),
        ),
      ],
    );
  }
}
