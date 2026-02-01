import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Models/shopping_feed_model.dart';
import '../../../Widgets/state_builders.dart';
import '../../../Widgets/text_styles.dart';
import '../../../helpers/error_mapper.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';
import '../../../Widgets/empty_states.dart';
import '../../categroise/views/enhanced_feed.dart';

class ProfileFeedSliver extends ConsumerWidget {
  const ProfileFeedSliver({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(getUserPostView);

    return AsyncValueSliverBuilder<QuerySnapshot>(
      value: store,
      isEmpty: (snapshot) => snapshot.docs.isEmpty,
      empty: () => SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Text(
              ref.l((localizations) =>
                  localizations.noPostsFound ?? 'No posts found'),
              style: headingMedium,
            ),
          ),
        ),
      ),
      data: (value) {
        final posts = value.docs
            .map((doc) =>
                ShoppingFeedModel.fromMap(doc.data() as Map<String, dynamic>))
            .toList();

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
        child: EmptyStates.noFeedPosts(
          context,
          onRetry: () => ref.refresh(getUserPostView),
        ),
      ),
    );
  }
}

// Optionally, keep the old ProfileFeedView for compatibility, but mark as deprecated
@Deprecated('Use ProfileFeedSliver inside a CustomScrollView')
class ProfileFeedView extends StatelessWidget {
  const ProfileFeedView({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(); // No-op, use ProfileFeedSliver instead
  }
}
