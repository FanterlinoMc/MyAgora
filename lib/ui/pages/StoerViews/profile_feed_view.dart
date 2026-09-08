import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
class ProfileFeedSliver extends ConsumerWidget {
  const ProfileFeedSliver({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postsAsync = ref.watch(getUserPostView);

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
      error: (_, __) => SliverFillRemaining(
        hasScrollBody: false,
        child: EmptyStates.noFeedPosts(
          context,
          onRetry: () => ref.invalidate(getUserPostView),
        ),
      ),
      data: (posts) {
        if (posts.isEmpty) {
          return SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyStates.noFeedPosts(context),
          );
        }

        return SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) => EnhancedFeedPost(
              post: posts[index],
              allPosts: posts,
              currentIndex: index,
              // No rule under the last post: it separates it from nothing.
              showDivider: index < posts.length - 1,
            ),
            childCount: posts.length,
          ),
        );
      },
    );
  }
}
