import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Models/shopping_feedModel.dart';
import '../../../helpers/streams_providers.dart';
import '../../categroise/views/feed.dart';

class ProfileFeed extends ConsumerWidget {
  const ProfileFeed({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(getUserPost);
    // final likeProviders = ref.watch(likeProvider.notifier); // Not used here

    return store.when(
      data: (value) {
        final posts = value.docs
            .map((doc) => ShoppingFeedModel.fromMap(doc.data()))
            .toList();
        if (posts.isEmpty) {
        return const SliverToBoxAdapter(child: Text('No posts found'));
        }
        return SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => FeedPost(
              post: posts[index],
              allPosts: posts,
              currentIndex: index,
            ),
            childCount: posts.length,
          ),
        );
      },
      loading: () => const SliverToBoxAdapter(child: Text('Loading...')),
      error: (error, _) => SliverToBoxAdapter(
        child: Text('Error: $error', style: const TextStyle(color: Colors.red)),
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
