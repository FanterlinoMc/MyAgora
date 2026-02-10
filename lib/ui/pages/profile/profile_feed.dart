import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Models/shopping_feed_model.dart';
import '../../../Widgets/empty_states.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';
import '../../../Widgets/state_builders.dart';
import '../../../helpers/error_mapper.dart';
import '../../categroise/views/enhanced_feed.dart';

class ProfileFeed extends ConsumerWidget {
  const ProfileFeed({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storeAsync = ref.watch(getUserPost);

    return AsyncValueSliverBuilder<QuerySnapshot<Map<String, dynamic>>>(
      value: storeAsync,
      isEmpty: (snapshot) => snapshot.docs.isEmpty,
      empty: () => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Center(
            child: Text(
              ref.l((localizations) =>
                  localizations.noPostsFound ?? 'No posts found'),
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
        ),
      ),
      data: (value) {
        final posts = value.docs
            .map((doc) => ShoppingFeedModel.fromMap(doc.data()))
            .toList();
        if (posts.isEmpty) {
          return SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Center(child: EmptyStates.noFeedPosts(context)),
            ),
          );
        }

        return SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => EnhancedFeedPost(
              post: posts[index],
              allPosts: posts,
              currentIndex: index,
            ),
            childCount: posts.length,
          ),
        );
      },
      error: (error, stack) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: EmptyStates.noFeedPosts(context),
        ),
      ),
    );
  }
}

// Optionally, keep the old ProfileFeedView for compatibility, but mark as deprecated
@Deprecated('Use ProfileFeed inside a CustomScrollView')
class ProfileFeedView extends StatelessWidget {
  const ProfileFeedView({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(); // No-op, use ProfileFeed instead
  }
}
