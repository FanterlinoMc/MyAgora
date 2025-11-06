import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Models/shopping_feed_model.dart';
import '../../../Widgets/text_styles.dart';
import '../../../helpers/streams_providers.dart';
import '../../categroise/views/enhanced_feed.dart';

class ProfileFeedSliver extends ConsumerWidget {
  const ProfileFeedSliver({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(getUserPostView);
    // final likeProviders = ref.watch(likeProvider.notifier); // Not used here

    return store.when(
      data: (value) {
        final posts = value.docs
            .map((doc) => ShoppingFeedModel.fromMap(doc.data()))
            .toList();
        if (posts.isEmpty) {
          return SliverToBoxAdapter(
              child: Center(
                  child: Text(
            'No posts found',
            style: headingMedium,
          )));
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
      loading: () => const SliverToBoxAdapter(child: Text('Loading...')),
      error: (_, __) => const SliverToBoxAdapter(child: Text('_ErrorView')),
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







