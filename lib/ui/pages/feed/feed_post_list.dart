import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../Widgets/empty_states.dart';
import '../../../helpers/localization_helper.dart';
import '../../../providers/feed_providers.dart';
import '../../../providers/store_follows_provider.dart';
import '../../categroise/views/enhanced_feed.dart';

/// The posts for one feed tab, in either composition.
///
/// Lifted out of `shopping_feed.dart` when screen 4d landed, unchanged in
/// behaviour: the mobile page (2a) and the desktop page (4d) show the same
/// posts with the same three empty states, and the only honest way to keep
/// those in step is for there to be one of them.
class FeedPostList extends ConsumerWidget {
  final FeedTab tab;

  /// [FeedPostVariant.stream] is 2a's full-bleed run of posts separated by a
  /// rule; [FeedPostVariant.card] is 4d's column of 620-wide r20 cards.
  final FeedPostVariant variant;

  const FeedPostList({
    super.key,
    required this.tab,
    this.variant = FeedPostVariant.stream,
  });

  bool get _isCard => variant == FeedPostVariant.card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postsState = ref.watch(feedPostsProvider(tab));

    return postsState.when(
      // The Following tab's future depends on the follow set and Top ranked's
      // on the rank stream, so both re-run whenever those change — every follow
      // tap, every ranking tick. Without this the whole list would blink back
      // to a spinner each time. The first load still shows one, because there
      // is no previous data to keep.
      skipLoadingOnReload: true,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => EmptyStates.noFeedPosts(
        context,
        onRetry: () => ref.invalidate(feedPostsProvider(tab)),
      ),
      data: (posts) {
        // The empty and error states are returned bare, without the
        // RefreshIndicator. `EmptyStates.noFeedPosts` already contains a
        // SingleChildScrollView, and nesting it inside another vertical
        // scrollable to give the indicator something to pull on hands it an
        // unbounded height — which throws rather than degrades. Each of these
        // states carries its own retry or CTA, so nothing is lost.
        if (posts.isEmpty) return _emptyState(context, ref);

        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(feedPostsProvider(tab)),
          child: ListView.builder(
            // The card composition breathes: one rhythm step between cards,
            // and the same step under the last one so it does not sit against
            // the bottom of the viewport. The stream composition is edge to
            // edge and separates posts with a rule instead.
            padding: _isCard
                ? const EdgeInsets.only(bottom: AgoraTokens.s18)
                : EdgeInsets.zero,
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: posts.length,
            itemBuilder: (context, index) {
              final post = EnhancedFeedPost(
                post: posts[index],
                allPosts: posts,
                currentIndex: index,
                variant: variant,
                // No rule under the last post: it separates it from nothing.
                // In the card composition there is no rule at all — the card's
                // own edge already separates it from the next one.
                showDivider: !_isCard && index < posts.length - 1,
              );

              if (!_isCard) return post;

              return Padding(
                padding: const EdgeInsets.only(bottom: AgoraTokens.s18),
                child: _PostCard(child: post),
              );
            },
          ),
        );
      },
    );
  }

  /// The Following tab distinguishes three empties that mean different things:
  /// signed out, following nobody, and following stores that have not posted.
  /// The other two tabs have only one.
  Widget _emptyState(BuildContext context, WidgetRef ref) {
    if (tab != FeedTab.following) return EmptyStates.noFeedPosts(context);

    final follows = ref.watch(storeFollowsProvider);

    // Signed in but the follow set has not arrived yet. An empty set at this
    // point means "not loaded", not "follows nobody", and telling a user who
    // follows twelve stores that they follow none would be a lie that lasts
    // until the stream fires.
    if (follows.isSignedIn && !follows.isHydrated) {
      return const Center(child: CircularProgressIndicator());
    }

    if (!follows.isSignedIn) {
      return FeedFollowingEmpty(
        message: ref.l((l) => l.followingFeedSignedOut),
        actionLabel: ref.l((l) => l.signIn),
        onAction: () => context.push('/SignInPage'),
      );
    }

    if (follows.storeIds.isEmpty) {
      return FeedFollowingEmpty(
        message: ref.l((l) => l.followingFeedEmpty),
        actionLabel: ref.l((l) => l.exploreAction),
        onAction: () => context.push('/SearchScreen'),
      );
    }

    // Following stores, none of which has posted.
    return EmptyStates.noFeedPosts(context);
  }
}

/// Spec 4d: "Post card r20". Hairline and no fill, like every other card in the
/// redesign — the page's own surface shows through, and the rule is what says
/// where the card ends.
///
/// `clipBehavior` is what rounds the media's top corners: the post's media is
/// full-bleed by design, so without a clip it would paint square over the
/// card's radius.
class _PostCard extends StatelessWidget {
  final Widget child;

  const _PostCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AgoraTokens.r20),
        border: Border.all(
          color: AgoraTokens.hairlineOn(context),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: child,
    );
  }
}

/// The Following tab's signed-out and follows-nobody states: a sentence and
/// one action that resolves it.
class FeedFollowingEmpty extends ConsumerWidget {
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const FeedFollowingEmpty({
    super.key,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AgoraTokens.s26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.storefront_outlined,
              size: 44,
              color: theme.colorScheme.onSurface.withOpacity(0.35),
            ),
            const SizedBox(height: AgoraTokens.s16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: ref.localizedStyle(AgoraTokens.body135).copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.65),
                  ),
            ),
            const SizedBox(height: AgoraTokens.s18),
            SizedBox(
              height: AgoraTokens.primaryButtonMin,
              child: FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: AgoraTokens.accent,
                  // Navy on accent, never white.
                  foregroundColor: AgoraTokens.onAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AgoraTokens.r13),
                  ),
                ),
                child: Text(actionLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
