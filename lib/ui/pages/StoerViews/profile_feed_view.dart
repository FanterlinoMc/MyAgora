import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Models/store.dart';
import '../../../Widgets/empty_states.dart';
import '../../../helpers/streams_providers.dart';
import '../../categroise/views/enhanced_feed.dart';

/// The feed half of the store profile (spec 2b).
///
/// The posts are the same `EnhancedFeedPost` the main feed renders — full
/// bleed, card-less, separated by a rule since screen 2a. A profile does not
/// get its own smaller copy of a post: the shopper has already learned what a
/// post looks like, and two dialects of the same object is how a design system
/// starts to drift.
///
/// Takes the store it belongs to rather than resolving one. The page above it
/// already holds a `StoreModel`; asking a provider to work out which store this
/// is a second time is how the feed half of a storefront ends up showing a
/// different store from the products half — see [getStorePostsFamily].
class ProfileFeedSliver extends ConsumerWidget {
  final StoreModel store;

  const ProfileFeedSliver({super.key, required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postsKey = (storeId: store.id, ownerId: store.ownerId);
    final postsAsync = ref.watch(getStorePostsFamily(postsKey));

    return postsAsync.when(
      // These three states sit under a *pinned* section bar. In a plain
      // `SliverToBoxAdapter` they would size to their content and leave the bar
      // floating over blank space; `SliverFillRemaining` hands them the rest of
      // the viewport, which is what makes them read as the page's state rather
      // than as a stray paragraph.
      loading: () => const SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: CircularProgressIndicator()),
      ),
      // Not `noFeedPosts`: the provider surfaces its failures now, so this
      // branch means the request failed, not that the store is quiet.
      error: (_, __) => SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyStates.feedLoadFailed(
          context,
          onRetry: () => ref.invalidate(getStorePostsFamily(postsKey)),
        ),
      ),
      data: (posts) {
        if (posts.isEmpty) {
          return SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyStates.noFeedPosts(context),
          );
        }

        // Every row is keyed by post id, and this maps a key back to its row,
        // as feed's `feed_post_list.dart` does. After a delete, the rows below
        // keep their elements (and their video players) instead of being
        // handed the next post by position and restarting.
        final indexById = <String, int>{
          for (var i = 0; i < posts.length; i++) posts[i].id: i,
        };

        return SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => EnhancedFeedPost(
              // On the outermost widget of the row: keyed any deeper, the row
              // would still be matched by position.
              key: ValueKey<String>(posts[index].id),
              post: posts[index],
              allPosts: posts,
              currentIndex: index,
              // No rule under the last post: it separates it from nothing.
              showDivider: index < posts.length - 1,
              // The reader is already on this store's page: no rank chip,
              // earned link, Follow, Chat or "See what it offers" repeated on
              // every row (the owner's post menu stays).
              showStoreLinks: false,
            ),
            childCount: posts.length,
            findChildIndexCallback: (key) =>
                key is ValueKey<String> ? indexById[key.value] : null,
          ),
        );
      },
    );
  }
}
