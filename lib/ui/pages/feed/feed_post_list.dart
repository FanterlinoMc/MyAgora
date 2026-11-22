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
///
/// For you and Following page: when the shopper is within
/// [_loadAheadPosts] posts of the end, the next page is requested, and a
/// footer row shows it loading, offers a retry if it failed, or says the feed
/// has ended.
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

  /// How close to the last post the next page is requested. A post is
  /// 400–520 tall, so three is well over a screen of warning.
  static const int _loadAheadPosts = 3;

  static const Key _footerKey = ValueKey<String>('feed-footer');

  bool get _isCard => variant == FeedPostVariant.card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postsState = ref.watch(feedPostsProvider(tab));
    // Captured here, not read inside the post-frame callback: by the time the
    // callback runs this widget may be gone, and a dead WidgetRef throws.
    // `loadMore` itself is a no-op once its provider is disposed.
    final notifier = ref.read(feedPostsProvider(tab).notifier);

    return postsState.when(
      // The Following tab's future depends on the follow set, and Top ranked
      // reloads its only page when a post changes, so both re-run while
      // posts are on screen. Without this the whole list would blink back
      // to a spinner each time. The first load still shows one, because there
      // is no previous data to keep.
      skipLoadingOnReload: true,
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => EmptyStates.noFeedPosts(
        context,
        onRetry: () => ref.invalidate(feedPostsProvider(tab)),
      ),
      data: (feed) {
        final posts = feed.posts;

        // The empty and error states are returned bare, without the
        // RefreshIndicator. `EmptyStates.noFeedPosts` already contains a
        // SingleChildScrollView, and nesting it inside another vertical
        // scrollable to give the indicator something to pull on hands it an
        // unbounded height — which throws rather than degrades. Each of these
        // states carries its own retry or CTA, so nothing is lost.
        if (posts.isEmpty) return _emptyState(context, ref);

        final showFooter =
            feed.hasMore || feed.loadMoreError != null || feed.reachedEnd;
        final canAutoLoad =
            feed.hasMore && !feed.isLoadingMore && feed.loadMoreError == null;

        // Built once per list, so finding a post's new index after a page
        // lands on top is a lookup rather than a scan per visible child.
        final indexById = <String, int>{
          for (var i = 0; i < posts.length; i++) posts[i].id: i,
        };

        void requestNextPage() {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            notifier.loadMore();
          });
        }

        return RefreshIndicator(
          // Starts again from the first page. A failure lands on the
          // provider, where `error:` above renders it; it is caught here only
          // so the indicator's future completes instead of throwing.
          onRefresh: () async {
            try {
              await ref.refresh(feedPostsProvider(tab).future);
            } catch (_) {}
          },
          child: ListView.builder(
            // The card composition breathes: one rhythm step between cards,
            // and the same step under the last one so it does not sit against
            // the bottom of the viewport. The stream composition is edge to
            // edge and separates posts with a rule instead.
            padding: _isCard
                ? const EdgeInsets.only(bottom: AgoraTokens.s18)
                : EdgeInsets.zero,
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: posts.length + (showFooter ? 1 : 0),
            // Every row is keyed by post id, and this maps a key back to its
            // row. When a refresh puts new posts above, a row's element (and
            // the video player State inside it) follows its post to the new
            // index instead of being handed a different post and restarting.
            // An appended page moves nobody.
            findChildIndexCallback: (key) {
              if (key == _footerKey) return showFooter ? posts.length : null;
              if (key is ValueKey<String>) return indexById[key.value];
              return null;
            },
            itemBuilder: (context, index) {
              if (index >= posts.length) {
                if (canAutoLoad) requestNextPage();
                return _FeedFooter(
                  key: _footerKey,
                  isCard: _isCard,
                  failed: feed.loadMoreError != null,
                  ended: feed.reachedEnd,
                  onRetry: notifier.loadMore,
                );
              }

              if (canAutoLoad && index >= posts.length - _loadAheadPosts) {
                requestNextPage();
              }

              final data = posts[index];
              final rowKey = ValueKey<String>(data.id);
              final post = EnhancedFeedPost(
                // The key sits on the outermost widget of the row: keyed any
                // deeper, the wrapper would still be matched by position.
                key: _isCard ? null : rowKey,
                post: data,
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
                key: rowKey,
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

/// The row under the last post: a spinner while the next page loads, a
/// sentence and a retry if it failed, or a quiet line once the feed has ended.
class _FeedFooter extends ConsumerWidget {
  final bool isCard;
  final bool failed;
  final bool ended;
  final VoidCallback onRetry;

  const _FeedFooter({
    super.key,
    required this.isCard,
    required this.failed,
    required this.ended,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final textStyle = ref.localizedStyle(AgoraTokens.body13).copyWith(
          color: muted,
        );

    final Widget child;
    if (failed) {
      child = Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            ref.l((l) => l.feedLoadMoreFailed),
            textAlign: TextAlign.center,
            style: textStyle,
          ),
          const SizedBox(height: AgoraTokens.s10),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(ref.l((l) => l.retry)),
          ),
        ],
      );
    } else if (ended) {
      child = Text(
        ref.l((l) => l.feedEndOfFeed),
        textAlign: TextAlign.center,
        style: textStyle,
      );
    } else {
      child = SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          semanticsLabel: ref.l((l) => l.loading),
        ),
      );
    }

    return Padding(
      // The card column already leaves one rhythm step under each card; the
      // stream composition has no such gap, so the row brings its own.
      padding: EdgeInsets.fromLTRB(
        AgoraTokens.s18,
        isCard ? 0 : AgoraTokens.s22,
        AgoraTokens.s18,
        AgoraTokens.s26,
      ),
      child: Center(child: child),
    );
  }
}

/// Spec 4d's post card, in the redesign's flat card: the card surface, a 1px
/// `outlineVariant` rule, r16, no shadow.
///
/// `clipBehavior` is what rounds the media's top corners: the post's media is
/// full-bleed by design, so without a clip it would paint square over the
/// card's radius.
class _PostCard extends StatelessWidget {
  final Widget child;

  const _PostCard({required this.child});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        // The redesign's flat card (`.ma-post`): the card surface (white on
        // the light paper page), a 1px `outlineVariant` rule, r16, no shadow.
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(
          color: scheme.outlineVariant,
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
              // The screen's one filled primary button while this state shows.
              child: FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AgoraTokens.r12),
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
