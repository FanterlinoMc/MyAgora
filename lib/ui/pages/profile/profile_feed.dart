import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Models/shopping_feed_model.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';
import '../../categroise/views/enhanced_feed.dart';

class ProfileFeed extends ConsumerWidget {
  const ProfileFeed({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(getUserPost);

    return store.when(
      data: (value) {
        final posts = value.docs
            .map((doc) => ShoppingFeedModel.fromMap(doc.data()))
            .toList();
        if (posts.isEmpty) {
          return SliverToBoxAdapter(
              child: Text(ref.l((localizations) =>
                  localizations.noPostsFound ?? 'No posts found')));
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
      loading: () => SliverToBoxAdapter(
          child: Text(
              ref.l((localizations) => localizations.loading ?? 'Loading...'))),
      error: (error, _) => SliverToBoxAdapter(
        child: Text(
            ref
                .l((localizations) => localizations.error ?? 'Error')
                .replaceAll('{error}', error.toString()),
            style: TextStyle(color: Theme.of(context).colorScheme.error)),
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
