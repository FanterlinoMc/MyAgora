import 'dart:async';
import 'dart:ui' as ui;

import 'package:myagoraz/Widgets/card.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../../Models/shopping_feed_model.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/mobile_network_helper.dart';
import '../../../helpers/remote_image_decode.dart';
import '../../../helpers/router.dart';
import '../../../helpers/text_normalizer.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/feed_providers.dart';
import '../../../providers/language_provider.dart';
import '../../../providers/post_likes_provider.dart';
import '../../../providers/shoppingfeed_pro.dart';
import '../../../providers/video_optimization_providers.dart'
    as video_providers;
import '../../../services/cdn_integration_service.dart';
import '../../../services/enhanced_video_preloader.dart';
import '../../../services/network_handling_service.dart';
import '../../../services/optimized_video_controller_manager.dart';
import '../../../services/robust_video_player.dart';
import '../../../services/video_cache_service.dart';
import '../../../services/video_prefetch_service.dart';
import '../../../services/video_state_sync_service.dart';
import '../../../widgets/video_loading_indicators.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../Widgets/follow_store_button.dart';
import '../../../Widgets/spacing.dart';
import '../../../Widgets/store_rank_chip.dart';
import '../../pages/explore/category_theme.dart'
    show categoryTintOf, localizedCategoryTitle;
import '../../reviews/earned_page.dart' show openEarned;
import 'post_actions_row.dart';

final videoPlaybackStateProvider =
    StateProvider<VideoPlaybackState?>((ref) => null);

class VideoPlaybackState {
  final int index;
  final Duration position;
  final bool isPlaying;
  VideoPlaybackState(
      {required this.index, required this.position, required this.isPlaying});
}

/// The two compositions a post is drawn in.
///
/// [stream] is spec 2a, the mobile feed: full-bleed media, no surface of its
/// own, posts separated by a rule. [card] is spec 4d, the desktop feed: the
/// same post inside a 620-wide r20 card, where the surface *is* the separator
/// and the rule would be a second one.
enum FeedPostVariant { stream, card }

/// A single post in the scrolling feed, to spec screen 2a.
///
/// The post is no longer a card. The spec's "media full-bleed at 392h" and
/// "1px divider inset 18 between posts" are mutually exclusive with a rounded,
/// inset card: the media has to run edge to edge, and posts are separated by a
/// rule rather than by a gap between two surfaces. `CloudCard`, the hover
/// scale, and the debug network/cache chips that used to sit inside it are all
/// gone.
///
/// Screen 4d re-cards it for the desktop feed column ([FeedPostVariant.card]),
/// which is the one composition where a card is right: three columns need a
/// surface to tell the feed apart from the rails. The card chrome itself —
/// radius, hairline, the clip that rounds the media's top corners — belongs to
/// the caller, so this widget still only knows about its own contents.
class EnhancedFeedPost extends ConsumerStatefulWidget {
  final ShoppingFeedModel post;
  final List<ShoppingFeedModel> allPosts;
  final int currentIndex;

  /// Which composition to draw. Changes the avatar (38 → 40), the media height
  /// (392/420 → a fixed 420) and the CTA's padding; nothing else.
  final FeedPostVariant variant;

  /// The rule that separates this post from the next one. The last post in a
  /// list passes false — a trailing rule under the final post divides it from
  /// nothing.
  final bool showDivider;

  /// False on the store's own Posts tab: the header drops the rank chip, the
  /// "How it earned its place" link and Follow, and the actions row drops Chat
  /// and "See what it offers" — the store page around it already shows all
  /// of them. True (the feed) keeps everything.
  final bool showStoreLinks;

  const EnhancedFeedPost(
      {super.key,
      required this.post,
      required this.allPosts,
      required this.currentIndex,
      this.showDivider = true,
      this.showStoreLinks = true,
      this.variant = FeedPostVariant.stream});

  @override
  ConsumerState<EnhancedFeedPost> createState() => _EnhancedFeedPostState();
}

class _EnhancedFeedPostState extends ConsumerState<EnhancedFeedPost>
    with TickerProviderStateMixin {
  VideoPlayerController? _videoController;
  bool _isVideoVisible = false;
  bool _showHeart = false;
  String? _videoError;

  /// Set once the controller reports a real duration. Null keeps the duration
  /// chip off the media rather than showing a placeholder.
  Duration? _videoDuration;

  @override
  void dispose() {
    // The controller itself belongs to RobustVideoPlayer, which disposes it.
    // Only the duration listener added here is ours to remove — leaving it
    // attached would fire setState on a dead State.
    try {
      _videoController?.removeListener(_syncDuration);
    } catch (_) {
      // Already disposed by the player; nothing to detach from.
    }
    super.dispose();
  }

  void _onVisibilityChanged(VisibilityInfo info) {
    if (_videoController == null) return;

    try {
      final isVisible = info.visibleFraction > 0.6;

      // PRO-ACTIVE PRELOADING: When current post is visible, preload the next
      // posts' videos. The preloader only ever looks at three URLs from the
      // index it is given, so hand it just that window: `allPosts` grows with
      // every feed page, and mapping the whole list on every visibility event
      // would cost more the further the shopper scrolls.
      if (isVisible) {
        final preloader = EnhancedVideoPreloader();
        final posts = widget.allPosts;
        final next = widget.currentIndex + 1;
        final start = next < 0 ? 0 : (next > posts.length ? posts.length : next);
        final end = start + 3 > posts.length ? posts.length : start + 3;
        final videoUrls =
            posts.sublist(start, end).map((p) => p.postVideo).toList();
        preloader.preloadVideos(videoUrls, 0);
      }

      if (!_videoController!.value.isInitialized) return;

      if (isVisible && !_videoController!.value.isPlaying) {
        _videoController!.play();
      } else if (!isVisible && _videoController!.value.isPlaying) {
        _videoController!.pause();
      }

      if (mounted && _isVideoVisible != isVisible) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _isVideoVisible = isVisible);
        });
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error in _onVisibilityChanged: $e');
      }
      if (e.toString().contains('disposed')) {
        _videoController = null;
      }
    }
  }

  /// Double-tap means *like*, never unlike — so this calls the idempotent
  /// `like()` rather than `toggle()`. Double-tapping an already-liked post
  /// replays the heart flourish and leaves the like in place.
  void _onDoubleTapLike() {
    if (context.mounted) setState(() => _showHeart = true);
    Future.delayed(const Duration(milliseconds: 800), () {
      if (context.mounted) setState(() => _showHeart = false);
    });
    _handleLikeResult(
      ref.read(postLikesProvider.notifier).like(widget.post.id),
    );
  }

  /// Tap-the-heart action.
  void _toggleLike() {
    _handleLikeResult(
      ref.read(postLikesProvider.notifier).toggle(widget.post.id),
    );
  }

  Future<void> _handleLikeResult(Future<LikeAttempt> pending) async {
    final result = await pending;
    if (!mounted) return;
    switch (result) {
      case LikeAttempt.requiresSignIn:
        // Consistent with the rest of the app: send the user to sign in
        // rather than failing silently on an RLS rejection.
        context.push('/SignInPage');
      case LikeAttempt.failed:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ref.l((l) => l.somethingWentWrong)),
            behavior: SnackBarBehavior.floating,
          ),
        );
      case LikeAttempt.applied:
      case LikeAttempt.unchanged:
        break;
    }
  }

  void _navigateToReelScreen() {
    if (context.mounted) {
      // Update navigation state before navigating
      final stateSyncService = VideoStateSyncService();
      stateSyncService.setNavigationState(
          isInReelPage: true, isInFeedPage: false);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => EnhancedReelsFeedScreen(
            posts: widget.allPosts,
            initialIndex: widget.currentIndex,
          ),
        ),
      );
    }
  }

  bool get _isCard => widget.variant == FeedPostVariant.card;

  /// Header avatar: 38 in the stream (spec 2a), 40 in the card (spec 4d).
  double get _avatarSize =>
      _isCard ? AgoraTokens.avatar40 : AgoraTokens.avatar38;

  void _navigateToImageFullScreen() {
    if (context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ImageFullScreenViewer(
            imageUrl: widget.post.postImage,
            post: widget.post,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOnline = ref.watch(video_providers.isOnlineProvider);

    // Spec 2a: media is full-bleed, so the media block gets no horizontal
    // padding at all and only the header and body are inset by the page's 18.
    //
    // The card variant is always the web 420: it is only ever built inside
    // screen 4d's 620 column, so the viewport question `isWeb` asks has already
    // been answered by the composition that chose it.
    final mediaHeight = _isCard
        ? AgoraTokens.postMediaWeb
        : (AgoraTokens.isWeb(context)
            ? AgoraTokens.postMediaWeb
            : AgoraTokens.postMediaMobile);

    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _buildHeader(theme),
          if (!_hasMedia)
            // Text-only post. Offline or not, there is no media box to fill.
            const SizedBox.shrink()
          else if (isOnline)
            _buildMedia(mediaHeight)
          else
            _buildOfflinePlaceholder(theme, mediaHeight),
          _buildBody(theme),
          if (widget.showDivider)
            // The theme's `outlineVariant`: the bare `hairline` constant is
            // the dark-signage rule and all but vanished on the light page.
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AgoraTokens.mobilePageInset,
              ),
              child: Divider(
                height: AgoraTokens.hairlineWidth,
                thickness: AgoraTokens.hairlineWidth,
                color: theme.colorScheme.outlineVariant,
              ),
            ),
        ],
      ),
    );
  }

  // ── Header ─────────────────────────────────────────────────────────────────

  /// Avatar 38 · store name with the store's rank chip · follow control.
  ///
  /// Exactly one child flexes — the name/meta column. The rank chip and the
  /// follow button are intrinsically sized: making either of them flexible
  /// would let them fight the name for space and produce a different, worse
  /// truncation on every card.
  /// Feature 13: the post was published by the signed-in owner's store. The
  /// owner gets the post menu where everyone else gets the follow button, and
  /// no Chat button (a chat with your own store is a room with yourself).
  bool _watchIsOwnPost() {
    final ownedStoreId = ref.watch(ownedStoreIdProvider);
    return ownedStoreId != null &&
        ownedStoreId.isNotEmpty &&
        ownedStoreId == widget.post.storeId;
  }

  Widget _buildHeader(ThemeData theme) {
    final onSurface = theme.colorScheme.onSurface;
    final meta = _metaLine();
    final isOwnPost = _watchIsOwnPost();

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s14,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // At the 424 frame the row is 388 wide and everything fits with the
          // store name ellipsizing. Below roughly 340 the fixed children —
          // avatar 38, rank chip, labelled follow button — stop fitting at
          // all, and no amount of ellipsis on the name recovers it. Dropping
          // the follow button's label there buys back about 60dp and moves the
          // limit under 280, which is narrower than any phone this ships to.
          final compactFollow = constraints.maxWidth < 340;

          return Row(
            children: <Widget>[
              _buildAvatar(theme),
              const SizedBox(width: AgoraTokens.s10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            widget.post.storeName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ref
                                .localizedStyle(AgoraTokens.title15)
                                .copyWith(color: onSurface),
                          ),
                        ),
                        if (widget.showStoreLinks) ...<Widget>[
                          const SizedBox(width: 7),
                          StoreRankChip(storeId: widget.post.storeId),
                        ],
                      ],
                    ),
                    if (meta.isNotEmpty)
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ref
                            .localizedStyle(AgoraTokens.body125)
                            .copyWith(
                                color: theme.colorScheme.onSurfaceVariant),
                      ),
                    // The redesign's one-tap "How it earned its place", shown
                    // only beside a real rank.
                    if (widget.showStoreLinks)
                      _HowEarnedLink(storeId: widget.post.storeId),
                  ],
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              if (isOwnPost)
                _PostOwnerMenu(post: widget.post)
              else if (widget.showStoreLinks)
                FollowStoreButton(
                  storeId: widget.post.storeId,
                  compact: compactFollow,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAvatar(ThemeData theme) {
    // The redesign's business avatar (`.ma-avatar--biz`): the store's own
    // initial on its category's tint, never a stand-in logo. No name, the
    // storefront glyph.
    final name = widget.post.storeName.trim();
    final monogram = name.isEmpty ? '' : name.characters.first.toUpperCase();
    final fallback = Container(
      color: categoryTintOf(context, widget.post.category),
      alignment: Alignment.center,
      child: monogram.isEmpty
          ? Icon(
              Icons.storefront_outlined,
              size: AgoraTokens.icon19,
              color: theme.colorScheme.onSurface,
            )
          : Text(
              monogram,
              textScaler: TextScaler.noScaling,
              style: AgoraTokens.title15
                  .copyWith(color: theme.colorScheme.onSurface),
            ),
    );

    return ClipOval(
      child: SizedBox(
        width: _avatarSize,
        height: _avatarSize,
        child: widget.post.storeProfile.isEmpty
            ? fallback
            // The store's photo, often a full camera image: decoded at the
            // avatar. See `remote_image_decode.dart`.
            : CachedNetworkImage(
                imageUrl: widget.post.storeProfile,
                width: _avatarSize,
                height: _avatarSize,
                fit: BoxFit.cover,
                memCacheWidth:
                    coverDecodeWidth(context, _avatarSize, _avatarSize),
                imageRenderMethodForWeb: remoteImageWebRender,
                placeholder: (context, url) => fallback,
                errorWidget: (context, url, error) => fallback,
              ),
      ),
    );
  }

  /// "Fashion · 2h ago". Each part is dropped when it is not known, rather
  /// than padded out with a separator that leads nowhere.
  ///
  /// The old header printed `DateFormat('MMM d, y').format(DateTime.now())` —
  /// today's date, on every post, regardless of when it was written.
  String _metaLine() {
    final parts = <String>[];
    final category = widget.post.category.trim();
    // Rendered through the category glossary, so an Arabic reader no longer
    // sees the database's English spelling. Display only: the stored value is
    // untouched.
    if (category.isNotEmpty) {
      parts.add(ref.l((l) => localizedCategoryTitle(l, category)));
    }
    final age = _relativeTime(widget.post.createdAt);
    if (age.isNotEmpty) parts.add(age);
    return parts.join(' · ');
  }

  String _relativeTime(DateTime created) {
    final elapsed = DateTime.now().difference(created);
    if (elapsed.inMinutes < 1) return ref.l((l) => l.justNow);
    if (elapsed.inHours < 1) {
      return ref
          .l((l) => l.minutesAgo)
          .replaceAll('{minutes}', '${elapsed.inMinutes}');
    }
    if (elapsed.inDays < 1) {
      return ref
          .l((l) => l.hoursAgo)
          .replaceAll('{hours}', '${elapsed.inHours}');
    }
    return ref.l((l) => l.daysAgo).replaceAll('{days}', '${elapsed.inDays}');
  }

  // ── Media ──────────────────────────────────────────────────────────────────

  bool get _hasMedia =>
      widget.post.postVideo.isNotEmpty || widget.post.postImage.isNotEmpty;

  Widget _buildMedia(double height) {
    if (widget.post.postVideo.isNotEmpty) return _buildVideo(height);
    return _buildImage(height);
  }

  Widget _buildVideo(double height) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: VisibilityDetector(
        key: Key('video_${widget.post.postId}'),
        onVisibilityChanged: _onVisibilityChanged,
        child: GestureDetector(
          onDoubleTap: _onDoubleTapLike,
          onTap: _navigateToReelScreen,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              RobustVideoPlayer(
                key: ValueKey('player_${widget.post.postId}'),
                videoUrl: widget.post.postVideo,
                postId: widget.post.postId,
                autoPlay: _isVideoVisible,
                looping: true,
                showControls: false,
                onFullScreenTap: _navigateToReelScreen,
                loadingWidget: VideoLoadingIndicator(
                  thumbnailUrl: widget.post.postImage.isNotEmpty
                      ? widget.post.postImage
                      : null,
                  videoUrl: widget.post.postVideo,
                  showThumbnail: true,
                  showProgress: true,
                ),
                errorWidget: _mediaFailure(_videoError),
                onControllerReady: _attachController,
                onError: (error) {
                  if (mounted) setState(() => _videoError = error);
                },
              ),
              // Duration chip, 4×9 r999. Rendered only once the controller has
              // actually reported a duration — never as a placeholder "0:00".
              if (_videoDuration != null)
                PositionedDirectional(
                  start: AgoraTokens.s14,
                  bottom: AgoraTokens.s14,
                  child: _DurationChip(duration: _videoDuration!),
                ),
              if (_showHeart)
                Center(
                  child: Lottie.asset(
                    'assets/heart_animation.json',
                    width: 100,
                    height: 100,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImage(double height) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: GestureDetector(
        onDoubleTap: _onDoubleTapLike,
        onTap: _navigateToImageFullScreen,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            // Decoded at the post's box. See `remote_image_decode.dart`.
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                return CachedNetworkImage(
                  imageUrl: widget.post.postImage,
                  fit: BoxFit.cover,
                  memCacheWidth: coverDecodeWidth(
                    context,
                    constraints.maxWidth,
                    constraints.maxHeight,
                  ),
                  imageRenderMethodForWeb: remoteImageWebRender,
                  fadeInDuration: const Duration(milliseconds: 220),
                  placeholder: (context, url) => ColoredBox(
                    color: Theme.of(context).colorScheme.surfaceContainer,
                  ),
                  errorWidget: (context, url, error) => _mediaFailure(null),
                );
              },
            ),
            if (_showHeart)
              Center(
                child: Lottie.asset(
                  'assets/heart_animation.json',
                  width: 100,
                  height: 100,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Shared failure surface for both media types. Says what happened and
  /// offers the one action that can change it.
  Widget _mediaFailure(String? detail) {
    return Builder(
      builder: (context) {
        final theme = Theme.of(context);
        return ColoredBox(
          color: theme.colorScheme.surfaceContainer,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AgoraTokens.s18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.broken_image_outlined,
                    size: AgoraTokens.icon24,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: AgoraTokens.s10),
                  Text(
                    detail ?? ref.l((l) => l.somethingWentWrong),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ref.localizedStyle(AgoraTokens.body125).copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                  const SizedBox(height: AgoraTokens.s10),
                  TextButton(
                    onPressed: () => setState(() => _videoError = null),
                    child: Text(ref.l((l) => l.retry)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Offline stand-in, sized to the media box so a post does not change height
  /// when connectivity drops mid-scroll.
  Widget _buildOfflinePlaceholder(ThemeData theme, double height) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: ColoredBox(
        color: theme.colorScheme.surfaceContainer,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.wifi_off_rounded,
                size: AgoraTokens.icon24,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: AgoraTokens.s10),
              Text(
                ref.l((l) => l.youAreOffline),
                textAlign: TextAlign.center,
                style: ref.localizedStyle(AgoraTokens.body125).copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
              const SizedBox(height: AgoraTokens.s10),
              TextButton(
                onPressed: () => ref
                    .read(video_providers.networkHandlingServiceProvider)
                    .checkConnection(),
                child: Text(ref.l((l) => l.retry)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The controller is handed over before it has finished initialising, so the
  /// duration is not readable yet. Listening is the only way to catch it; a
  /// one-shot read here would leave the chip permanently absent.
  void _attachController(VideoPlayerController controller) {
    if (identical(_videoController, controller)) return;
    _videoController?.removeListener(_syncDuration);
    _videoController = controller;
    controller.addListener(_syncDuration);
    _syncDuration();
  }

  void _syncDuration() {
    final controller = _videoController;
    if (controller == null || !mounted) return;

    final Duration duration;
    try {
      if (!controller.value.isInitialized) return;
      duration = controller.value.duration;
    } catch (_) {
      // The player owns this controller and may have disposed it between the
      // notification and this read.
      return;
    }

    if (duration <= Duration.zero || _videoDuration == duration) return;
    setState(() => _videoDuration = duration);
  }

  // ── Body ───────────────────────────────────────────────────────────────────

  Widget _buildBody(ThemeData theme) {
    final caption = widget.post.postContent.trim();

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s14,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s18,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (caption.isNotEmpty) ...<Widget>[
            _ExpandableCaption(text: caption),
            const SizedBox(height: AgoraTokens.s10),
          ],
          PostActionsRow(
            post: widget.post,
            onLike: _toggleLike,
            wideCta: _isCard,
            showChat: widget.showStoreLinks && !_watchIsOwnPost(),
            showOffer: widget.showStoreLinks,
          ),
        ],
      ),
    );
  }
}

// ── Owner's post menu (feature 13) ───────────────────────────────────────────

enum _OwnerPostAction { editCaption, delete }

/// The strings and type the owner's menu and its two dialogs use, resolved in
/// the menu's build so no menu or dialog builder reads the language itself.
class _OwnerMenuCopy {
  final String moreOptions;
  final String editCaption;
  final String delete;
  final String deleteTitle;
  final String deleteBody;
  final String cancel;
  final String save;
  final String deleted;
  final String deleteFailed;
  final String captionSaved;
  final String captionSaveFailed;
  final String captionTooShort;
  final TextStyle titleStyle;
  final TextStyle bodyStyle;
  final TextStyle labelStyle;

  const _OwnerMenuCopy({
    required this.moreOptions,
    required this.editCaption,
    required this.delete,
    required this.deleteTitle,
    required this.deleteBody,
    required this.cancel,
    required this.save,
    required this.deleted,
    required this.deleteFailed,
    required this.captionSaved,
    required this.captionSaveFailed,
    required this.captionTooShort,
    required this.titleStyle,
    required this.bodyStyle,
    required this.labelStyle,
  });
}

/// The three-dot menu on a post published by the signed-in user's store:
/// Edit caption and Delete.
///
/// It takes the follow button's slot (following your own store means
/// nothing), at 40 wide, no wider than the compact follow button's budget, so
/// the fit arithmetic in `_buildHeader` holds. Every place an
/// [EnhancedFeedPost] is drawn shows it: the phone feed, the desktop feed and
/// the storefront's post lists. There is no post detail page to carry it: no
/// `/post/:id` route exists (see `sharePost`).
class _PostOwnerMenu extends ConsumerStatefulWidget {
  final ShoppingFeedModel post;

  const _PostOwnerMenu({required this.post});

  @override
  ConsumerState<_PostOwnerMenu> createState() => _PostOwnerMenuState();
}

class _PostOwnerMenuState extends ConsumerState<_PostOwnerMenu> {
  static const double _slot = 40;

  /// A delete is in flight: the slot shows progress instead of the menu, so
  /// the same post cannot be deleted twice.
  bool _deleting = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));
    final theme = Theme.of(context);
    final copy = _OwnerMenuCopy(
      moreOptions: l10n.moreOptions,
      editCaption: l10n.postEditCaption,
      delete: l10n.delete,
      deleteTitle: l10n.deletePost,
      deleteBody: l10n.postDeleteConfirmBody,
      cancel: l10n.cancel,
      save: l10n.save,
      deleted: l10n.postDeleted,
      deleteFailed: l10n.postDeleteFailed,
      captionSaved: l10n.postCaptionSaved,
      captionSaveFailed: l10n.postCaptionSaveFailed,
      captionTooShort: l10n.pleaseEnterDescription,
      titleStyle: ref.localizedStyle(AgoraTokens.title15),
      bodyStyle: ref.localizedStyle(AgoraTokens.body135),
      labelStyle: ref.localizedStyle(AgoraTokens.label125),
    );

    if (_deleting) {
      return const SizedBox(
        width: _slot,
        height: _slot,
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    final onSurface = theme.colorScheme.onSurface;
    final itemStyle = copy.labelStyle.copyWith(color: onSurface);
    final dangerStyle = copy.labelStyle.copyWith(color: theme.colorScheme.error);

    return SizedBox(
      width: _slot,
      height: _slot,
      child: PopupMenuButton<_OwnerPostAction>(
        tooltip: copy.moreOptions,
        padding: EdgeInsets.zero,
        icon: Icon(
          Icons.more_horiz_rounded,
          size: AgoraTokens.icon22,
          color: onSurface.withOpacity(0.72),
        ),
        onSelected: (_OwnerPostAction action) {
          switch (action) {
            case _OwnerPostAction.editCaption:
              _editCaption(copy);
            case _OwnerPostAction.delete:
              _confirmDelete(copy);
          }
        },
        itemBuilder: (_) => <PopupMenuEntry<_OwnerPostAction>>[
          PopupMenuItem<_OwnerPostAction>(
            value: _OwnerPostAction.editCaption,
            child: _OwnerMenuRow(
              icon: Icons.edit_outlined,
              label: copy.editCaption,
              style: itemStyle,
            ),
          ),
          PopupMenuItem<_OwnerPostAction>(
            value: _OwnerPostAction.delete,
            child: _OwnerMenuRow(
              icon: Icons.delete_outline_rounded,
              label: copy.delete,
              style: dangerStyle,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(_OwnerMenuCopy copy) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final theme = Theme.of(dialogContext);
        return AlertDialog(
          title: Text(
            copy.deleteTitle,
            style: copy.titleStyle.copyWith(color: theme.colorScheme.onSurface),
          ),
          content: Text(
            copy.deleteBody,
            style: copy.bodyStyle.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.72),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(copy.cancel, style: copy.labelStyle),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                copy.delete,
                style: copy.labelStyle.copyWith(color: theme.colorScheme.error),
              ),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    // Captured before the await: on success this card leaves the list, and
    // its context with it, before the result is known.
    final messenger = ScaffoldMessenger.of(context);
    final actions = ref.read(postOwnerActionsProvider);
    setState(() => _deleting = true);
    final deleted = await actions.deletePost(widget.post);
    if (mounted) setState(() => _deleting = false);
    messenger.showSnackBar(
      SnackBar(
        content: Text(deleted ? copy.deleted : copy.deleteFailed),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _editCaption(_OwnerMenuCopy copy) async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await showDialog<bool>(
      context: context,
      // Only Cancel or a finished save closes it, so a save in flight is
      // never orphaned by a stray tap outside.
      barrierDismissible: false,
      builder: (_) => _CaptionEditDialog(post: widget.post, copy: copy),
    );
    if (saved == true) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(copy.captionSaved),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

class _OwnerMenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final TextStyle style;

  const _OwnerMenuRow({
    required this.icon,
    required this.label,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: AgoraTokens.icon19, color: style.color),
        const SizedBox(width: AgoraTokens.s10),
        Flexible(child: Text(label, style: style)),
      ],
    );
  }
}

/// The caption editor: the current caption, the composer's rule, Save.
///
/// A failed save keeps the dialog open with the typed text and says so; it
/// closes only on success (or Cancel). Nothing but the caption is written.
class _CaptionEditDialog extends ConsumerStatefulWidget {
  final ShoppingFeedModel post;
  final _OwnerMenuCopy copy;

  const _CaptionEditDialog({required this.post, required this.copy});

  @override
  ConsumerState<_CaptionEditDialog> createState() => _CaptionEditDialogState();
}

class _CaptionEditDialogState extends ConsumerState<_CaptionEditDialog> {
  /// The composer's caption rule: at least this many characters once trimmed
  /// (`ValidatorProvider._minLength`, applied by `validateDescription`, which
  /// `AddPost` calls). The composer sets no maximum, so neither does this.
  /// Repeated rather than calling that validator: its `description` state is
  /// shared with the product forms, and a dialog over the feed must not
  /// change what those forms show.
  static const int _minCaptionLength = 4;

  late final TextEditingController _caption =
      TextEditingController(text: widget.post.content);
  bool _saving = false;
  bool _submitted = false;
  String? _failure;

  bool get _valid => _caption.text.trim().length >= _minCaptionLength;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _submitted = true;
      _failure = null;
    });
    if (!_valid) return;

    final text = _caption.text;
    if (TextNormalizer.normalizeForStorage(text) == widget.post.content) {
      // Nothing changed: no write, and no "saved" for a save that did not
      // happen.
      Navigator.of(context).pop(false);
      return;
    }

    setState(() => _saving = true);
    final saved = await ref
        .read(postOwnerActionsProvider)
        .updateCaption(widget.post, text);
    if (!mounted) return;
    if (saved == null) {
      setState(() {
        _saving = false;
        _failure = widget.copy.captionSaveFailed;
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final copy = widget.copy;
    final error = (_submitted && !_valid) ? copy.captionTooShort : _failure;

    return AlertDialog(
      title: Text(
        copy.editCaption,
        style: copy.titleStyle.copyWith(color: theme.colorScheme.onSurface),
      ),
      content: SizedBox(
        width: 420,
        child: TextField(
          controller: _caption,
          autofocus: true,
          enabled: !_saving,
          minLines: 3,
          maxLines: 6,
          keyboardType: TextInputType.multiline,
          style: copy.bodyStyle.copyWith(color: theme.colorScheme.onSurface),
          decoration: InputDecoration(
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AgoraTokens.r13),
            ),
            errorText: error,
            errorMaxLines: 3,
          ),
          onChanged: (_) => setState(() => _failure = null),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: Text(copy.cancel, style: copy.labelStyle),
        ),
        // The dialog's one filled primary button (plum, white label).
        FilledButton(
          onPressed: _saving ? null : _save,
          style: FilledButton.styleFrom(
            backgroundColor: theme.colorScheme.primary,
            foregroundColor: theme.colorScheme.onPrimary,
          ),
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(copy.save, style: copy.labelStyle),
        ),
      ],
    );
  }
}

/// Caption that shows two lines and a "more" affordance — but only when the
/// text really does overflow two lines.
///
/// The overflow is measured with a [TextPainter] against the actual width
/// rather than guessed from a character count, because the same 90 characters
/// wrap differently in Arabic, at 360dp, and at the user's text scale.
class _ExpandableCaption extends ConsumerStatefulWidget {
  final String text;

  const _ExpandableCaption({required this.text});

  @override
  ConsumerState<_ExpandableCaption> createState() => _ExpandableCaptionState();
}

class _ExpandableCaptionState extends ConsumerState<_ExpandableCaption> {
  static const int _collapsedLines = 2;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Localised before it reaches the TextPainter below: measuring the Latin
    // metrics and then rendering the Arabic ones would make the "more" link
    // appear on captions that do not overflow, and hide it on ones that do.
    final style = ref
        .localizedStyle(AgoraTokens.body135)
        .copyWith(color: theme.colorScheme.onSurface);

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          maxLines: _collapsedLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final overflows = painter.didExceedMaxLines;
        painter.dispose();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              widget.text,
              style: style,
              maxLines: _expanded ? null : _collapsedLines,
              overflow: _expanded ? TextOverflow.clip : TextOverflow.ellipsis,
            ),
            if (overflows)
              GestureDetector(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(top: 2),
                  child: Text(
                    ref.l((l) => _expanded ? l.captionLess : l.captionMore),
                    // The prototype's "more" (`.ma-post__more`): a primary,
                    // underlined text button.
                    style: ref.localizedStyle(AgoraTokens.label12).copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                      decorationColor: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Video length, 4×9 r999, over the media.
class _DurationChip extends StatelessWidget {
  final Duration duration;

  const _DurationChip({required this.duration});

  @override
  Widget build(BuildContext context) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');

    final scheme = Theme.of(context).colorScheme;

    // The prototype's ink pill (`.fd-dur`: `--text` on `--bg`): the inverse
    // surface roles, so it holds on any frame in both themes.
    return Container(
      decoration: BoxDecoration(
        color: scheme.inverseSurface,
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
      ),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 9,
        vertical: 4,
      ),
      child: Text(
        '$minutes:$seconds',
        // Fixed LTR: a clock value is not mirrored in Arabic. Prefixed because
        // `package:intl` also exports a `TextDirection` and shadows the one
        // from `dart:ui` in this file.
        textDirection: ui.TextDirection.ltr,
        style: AgoraTokens.numerals(AgoraTokens.label115)
            .copyWith(color: scheme.onInverseSurface),
      ),
    );
  }
}

/// "How it earned its place ›" under the post's business line: the redesign's
/// one-tap link from a rank to its explanation (BRIEF 1b, `.ma-whylink`).
///
/// It opens the store's score page (spec 2c, `/store/:storeId/reviews`), the
/// one screen that shows what the score is made of — the same target the
/// store page's Reviews pill opens. Rendered only when the store has a row in
/// the rank index, i.e. exactly when the rank chip beside the name shows: a
/// link explaining a place the store does not hold would be a false claim.
///
/// Selects a bool from the one shared [storeRankIndexProvider] subscription,
/// so a card rebuilds only when its own store gains or loses a rank.
class _HowEarnedLink extends ConsumerWidget {
  final String storeId;

  const _HowEarnedLink({required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = storeId.trim();
    if (id.isEmpty) return const SizedBox.shrink();

    final ranked = ref.watch(
      storeRankIndexProvider.select(
        (async) => async.value?.containsKey(id) ?? false,
      ),
    );
    if (!ranked) return const SizedBox.shrink();

    final primary = Theme.of(context).colorScheme.primary;
    final label = ref.l((l) => l.feedHowEarned);
    void open() => openEarned(context, storeId: id);

    return Semantics(
      link: true,
      label: label,
      excludeSemantics: true,
      onTap: open,
      child: InkWell(
        onTap: open,
        borderRadius: BorderRadius.circular(AgoraTokens.r8),
        child: Padding(
          // Pads the hit area towards 44 without growing the header much.
          padding: const EdgeInsetsDirectional.symmetric(vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref.localizedStyle(AgoraTokens.label12).copyWith(
                        color: primary,
                        fontWeight: FontWeight.w500,
                        decoration: TextDecoration.underline,
                        decorationColor: primary,
                      ),
                ),
              ),
              const SizedBox(width: 2),
              // `chevron_right` declares matchTextDirection: it points the
              // way the page reads, in Arabic too.
              Icon(
                Icons.chevron_right_rounded,
                size: AgoraTokens.icon15,
                color: primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Enhanced Reels Feed Screen with optimizations
class EnhancedReelsFeedScreen extends ConsumerStatefulWidget {
  final List<ShoppingFeedModel> posts;
  final int initialIndex;

  const EnhancedReelsFeedScreen({
    super.key,
    required this.posts,
    required this.initialIndex,
  });

  @override
  ConsumerState<EnhancedReelsFeedScreen> createState() =>
      _EnhancedReelsFeedScreenState();
}

class _EnhancedReelsFeedScreenState
    extends ConsumerState<EnhancedReelsFeedScreen>
    with WidgetsBindingObserver, AutomaticKeepAliveClientMixin {
  late final PageController pageController;
  late List<ShoppingFeedModel> _videoOnlyPosts;
  late int _initialVideoIndex;
  final Map<int, VideoPlayerController?> controllers = {};
  final Map<int, String> controllerUrls = {}; // Track URLs for releasing
  // Track controllers that are currently initializing to avoid disposing them
  // while they're still being created.
  final Set<int> _initializingControllers = {};
  final Map<int, StreamSubscription> positionSubscriptions = {};
  final Map<int, VoidCallback> controllerListeners = {};
  // Return a controller only if it's non-null and its value isn't disposed.
  VideoPlayerController? _safeControllerAt(int index) {
    try {
      final c = controllers[index];
      if (c == null) return null;
      // If the controller throws when accessing value, consider it invalid
      final initialized = c.value.isInitialized;
      return c;
    } catch (_) {
      return null;
    }
  }

  Timer? doubleTapTimer;
  int? lastTapIndex;
  Timer? prefetchTimer;
  // Lock to prevent rapid page-change race conditions
  bool _pageChangeLocked = false;

  // Services. Every one is a process singleton (`factory => _instance`), so
  // taking the reference is free and happens here, not in `initializeServices`.
  // They used to be `late` and assigned there, in a post-frame callback that
  // ran *after* the one loading the tapped video, so `cdnService` threw
  // LateInitializationError and the first video never loaded until a swipe.
  // Shared with the feed: this screen must never dispose them.
  final VideoPrefetchService prefetchService = VideoPrefetchService();
  final NetworkHandlingService networkService = NetworkHandlingService();
  final CDNIntegrationService cdnService = CDNIntegrationService();
  final VideoCacheService cacheService = VideoCacheService();
  final OptimizedVideoControllerManager controllerManager =
      OptimizedVideoControllerManager();
  final EnhancedVideoPreloader videoPreloader = EnhancedVideoPreloader();
  final VideoStateSyncService stateSyncService = VideoStateSyncService();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Prepare a filtered list containing only posts that have videos.
    _videoOnlyPosts =
        widget.posts.where((p) => p.postVideo.isNotEmpty).toList();
    if (_videoOnlyPosts.isEmpty) {
      // If there are no videos, fall back to original list to avoid empty UI.
      _videoOnlyPosts = widget.posts;
    }

    // Map original initialIndex to the index within the filtered list.
    final original =
        widget.posts[widget.initialIndex.clamp(0, widget.posts.length - 1)];
    _initialVideoIndex =
        _videoOnlyPosts.indexWhere((p) => p.postId == original.postId);
    if (_initialVideoIndex < 0) _initialVideoIndex = 0;

    setupPageController();

    // One post-frame callback, in order. Providers cannot be written during
    // initState, so the index is set here; it must be, because the controller
    // is fetched with `autoPlay: false` and only plays when its index equals
    // `currentVideoIndexProvider`, which otherwise still holds the previous
    // visit's value. `PageView` does not call `onPageChanged` for its initial
    // page, so this is the only path that loads the tapped video.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      ref.read(video_providers.currentVideoIndexProvider.notifier).state =
          _initialVideoIndex;
      try {
        await initializeServices();
      } catch (_) {
        // Each service also works uninitialised for what this screen uses;
        // a failure here must not stop the tapped video from loading.
      }
      if (!mounted) return;
      initializeInitialVideo();
      startPrefetching();
      setupKeyboardNavigation();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cleanupResources();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused) {
      pauseAllVideos();
    } else if (state == AppLifecycleState.resumed) {
      resumeCurrentVideo();
    }
  }

  /// Initialize optimization services
  Future<void> initializeServices() async {
    await prefetchService.initialize();
    await networkService.initialize();
    await cdnService.initialize();
    await cacheService.initialize();
    await controllerManager.initialize();
    await videoPreloader.initialize();
    await stateSyncService.initialize();

    // Set initial navigation state
    stateSyncService.setNavigationState(
        isInReelPage: true, isInFeedPage: false);
  }

  /// Setup page controller with optimized settings and smooth transitions
  void setupPageController() {
    // Initialize PageController with the mapped initial index for video-only list
    pageController = PageController(
      initialPage: _initialVideoIndex,
      viewportFraction: 1.0,
    );
    // The initial video is loaded by the post-frame callback in initState,
    // after the index is set. It used to be scheduled here, ahead of that.
  }

  /// Initialize the initial video controller after the widget tree is built
  void initializeInitialVideo() {
    try {
      final playbackState = ref.read(videoPlaybackStateProvider);
      final post = _videoOnlyPosts[_initialVideoIndex];
      if (post.postVideo.isNotEmpty) {
        initOptimizedController(
            _initialVideoIndex, post.postVideo, playbackState);
      }
    } catch (e) {
      // Handle any errors during initialization
      // Error initializing initial video: $e
    }
  }

  /// Start enhanced video prefetching
  void startPrefetching() {
    prefetchTimer = Timer.periodic(
      const Duration(seconds: 15), // More frequent prefetching
      (_) => prefetchNearbyVideos(),
    );
  }

  /// Enhanced prefetching with optimized video preloader
  Future<void> prefetchNearbyVideos() async {
    final currentIndex = ref.read(video_providers.currentVideoIndexProvider);
    final posts = widget.posts;

    // Extract video URLs for preloading
    final videoUrls = <String>[];
    for (int i = 0; i < 3; i++) {
      final index = currentIndex + i;
      if (index < posts.length && posts[index].postVideo.isNotEmpty) {
        videoUrls.add(posts[index].postVideo);
      }
    }

    // Use enhanced preloader for better performance
    if (videoUrls.isNotEmpty) {
      // Fire-and-forget preloading; don't block the UI thread.
      unawaited(videoPreloader.preloadVideos(videoUrls, currentIndex));
    }
  }

  /// Handle page changes with optimization and smooth transitions
  void onPageChanged(int index, List<ShoppingFeedModel> posts) {
    // Prevent handling multiple rapid page changes at once
    if (_pageChangeLocked) return;
    _pageChangeLocked = true;
    try {
      // Update video state sync service
      stateSyncService.setCurrentVideoIndex(index);

      ref.read(video_providers.currentVideoIndexProvider.notifier).state =
          index;
      ref.read(video_providers.videoPausedProvider.notifier).state = false;

      // Smooth transition: pause all videos first
      pauseAllVideos();

      // Clean up distant controllers to prevent memory issues
      cleanupDistantControllers(index);

      // Add a small delay for smooth transition
      // Give a short debounce window for fast swipes, then preload and play
      Future.delayed(const Duration(milliseconds: 120), () async {
        if (!mounted) return;
        // Preload current, previous, and next videos (async-safe)
        preloadNearbyVideos(index, posts);

        if (!mounted) return;
        // Play current video with fade-in effect
        playCurrentVideoWithTransition(index);
        // unlock after actions complete
        _pageChangeLocked = false;
      });
    } catch (e) {
      // Error in _onPageChanged: $e
      // Fallback: just play the current video
      playCurrentVideo(index);
      _pageChangeLocked = false;
    }
  }

  /// Clean up distant controllers to prevent memory issues
  void cleanupDistantControllers(int currentIndex) {
    final keysToRemove = <int>[];

    controllers.forEach((index, controller) {
      // Keep only current, previous, and next videos
      if ((index - currentIndex).abs() > 2) {
        keysToRemove.add(index);
      }
    });

    for (final index in keysToRemove) {
      disposeController(index);
    }
  }

  /// Preload nearby videos for smooth experience
  void preloadNearbyVideos(int currentIndex, List<ShoppingFeedModel> posts) {
    // Prefetch previous, current, and next indices only (bounded)
    final targets = <int>{};
    if (currentIndex - 1 >= 0) targets.add(currentIndex - 1);
    targets.add(currentIndex);
    if (currentIndex + 1 < posts.length) targets.add(currentIndex + 1);

    // Initialize targets and dispose others
    for (int i = 0; i < posts.length; i++) {
      if (targets.contains(i) && posts[i].postVideo.isNotEmpty) {
        // Initialize but don't await here to keep UI responsive
        unawaited(initOptimizedController(i, posts[i].postVideo));
      } else {
        // Dispose distant controllers to free memory
        disposeController(i);
      }
    }
  }

  /// Play current video
  void playCurrentVideo(int index) {
    final controller = controllers[index];
    if (controller != null && controller.value.isInitialized) {
      controller.play();
    }
  }

  /// Play current video with smooth transition
  void playCurrentVideoWithTransition(int index) {
    final controller = controllers[index];
    if (controller != null && controller.value.isInitialized) {
      // Fade in effect
      controller.setVolume(0.0);
      controller.play();

      // Gradually increase volume for smooth transition
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted && controller.value.isInitialized) {
          controller.setVolume(1.0);
        }
      });
    }
  }

  /// Initialize optimized video controller using the controller manager
  Future<void> initOptimizedController(int index, String url,
      [VideoPlaybackState? playbackState]) async {
    // Prevent duplicate initialization
    if (controllers[index] != null && controllers[index]!.value.isInitialized) {
      return;
    }

    // Clean up existing controller if it exists but is not initialized
    if (controllers[index] != null) {
      disposeController(index);
    }

    try {
      // Mark as initializing to avoid race with dispose
      _initializingControllers.add(index);
      // Get optimized video URL with CDN
      final optimizedUrl = await cdnService.getAdaptiveQualityUrl(
        url,
        networkQuality: ref.read(video_providers.networkQualityProvider),
      );

      // Use optimized controller manager for better performance
      final controller = await controllerManager.getController(
        optimizedUrl,
        autoPlay: false, // We'll control playback manually
        looping: true,
      );

      if (controller == null) {
        _initializingControllers.remove(index);
        throw Exception('Failed to get video controller');
      }

      // If a dispose happened while we were initializing, bail out
      if (!_initializingControllers.contains(index)) {
        controllerManager.releaseController(optimizedUrl, controller);
        return;
      }

      // Register with network service
      networkService.registerController('video_$index', controller);

      // Register with state sync service
      stateSyncService.registerController('video_$index', controller);

      // Add controller to map
      controllers[index] = controller;
      controllerUrls[index] = optimizedUrl;

      // Add listener with error handling
      listener() {
        if (!mounted) return;
        try {
          setState(() {});
        } catch (e) {
          // Error in video listener: $e
        }
      }

      controller.addListener(listener);
      controllerListeners[index] = listener;

      if (!mounted) return;

      // Set volume based on mute state
      final isMuted = ref.read(video_providers.isMutedProvider);
      controller.setVolume(isMuted ? 0.0 : 1.0);

      // Handle playback state if available
      if (playbackState != null && playbackState.index == index) {
        await controller.seekTo(playbackState.position);
        if (playbackState.isPlaying && mounted) {
          controller.play();
        }
      }

      // Play if this is the current video with smooth transition
      if (mounted &&
          index == ref.read(video_providers.currentVideoIndexProvider)) {
        playCurrentVideoWithTransition(index);
      }

      if (mounted) setState(() {});
      // Initialization complete
      _initializingControllers.remove(index);
    } catch (error) {
      // Error initializing optimized video controller: $error
      // Detach the shared services first: registration may have happened
      // before the failure, and their listeners would stay on a controller
      // the manager hands on. Both calls are no-ops for an unknown id.
      try {
        networkService.unregisterController('video_$index');
      } catch (_) {}
      try {
        stateSyncService.unregisterController('video_$index');
      } catch (_) {}
      final listener = controllerListeners[index];
      // Release failed controller
      final optimizedUrl = controllerUrls[index];
      final controller = controllers[index];
      if (listener != null && controller != null) {
        try {
          controller.removeListener(listener);
        } catch (_) {}
      }
      if (optimizedUrl != null && controller != null) {
        controllerManager.releaseController(optimizedUrl, controller);
      }
      controllers[index] = null;
      controllerUrls.remove(index);
      controllerListeners.remove(index);
      _initializingControllers.remove(index);
      if (mounted) setState(() {});
    }
  }

  /// Pause all videos
  void pauseAllVideos() {
    controllers.forEach((_, controller) {
      if (controller != null && controller.value.isPlaying) {
        controller.pause();
      }
    });

    // Update state sync service
    stateSyncService.pauseAllVideos();
  }

  /// Resume current video
  void resumeCurrentVideo() {
    final currentIndex = ref.read(video_providers.currentVideoIndexProvider);
    final controller = controllers[currentIndex];
    if (controller != null && controller.value.isInitialized) {
      controller.play();

      // Update state sync service
      stateSyncService.resumeCurrentVideo();
    }
  }

  /// Handle exiting reel page - stop all videos and sync state
  void handleExitReelPage() {
    // Stop all videos
    stateSyncService.stopAllVideos();

    // Update navigation state
    stateSyncService.setNavigationState(
        isInReelPage: false, isInFeedPage: true);

    // Sync state between pages
    stateSyncService.syncStateBetweenPages();

    // Pause all controllers
    pauseAllVideos();
  }

  /// Dispose controller with cleanup
  void disposeController(int index) {
    try {
      // If controller is initializing, mark it as canceled so init can bail out
      if (_initializingControllers.contains(index)) {
        _initializingControllers.remove(index);
      }
      final controller = controllers[index];
      if (controller == null) return;

      // Pause and reset controller before disposal
      if (controller.value.isInitialized) {
        controller.pause();
        controller.setVolume(0.0);
      }

      // Unregister from network service
      try {
        networkService.unregisterController('video_$index');
      } catch (e) {
        // Error unregistering controller: $e
      }
      // And from the state sync service, which is shared with the feed and
      // would otherwise keep pausing a controller the manager has handed on.
      try {
        stateSyncService.unregisterController('video_$index');
      } catch (_) {}

      // Remove listener safely
      final listener = controllerListeners[index];
      // No `isInitialized` guard: `VideoPlayerController.removeListener` is a
      // no-op once disposed (video_player 2.10.1), and the guard left this
      // screen's listener on any controller that was not initialised.
      if (listener != null) {
        try {
          controller.removeListener(listener);
        } catch (e) {
          // Error removing listener: $e
        }
        controllerListeners.remove(index);
      }

      // Cancel position subscription
      if (positionSubscriptions[index] != null) {
        try {
          positionSubscriptions[index]?.cancel();
        } catch (e) {
          // Error canceling subscription: $e
        }
        positionSubscriptions.remove(index);
      }

      // Release controller safely via manager
      final url = controllerUrls[index];
      if (url != null) {
        controllerManager.releaseController(url, controller);
        controllerUrls.remove(index);
      }
      controllers[index] = null;
    } catch (e) {
      // Error in _disposeController: $e
      // Force cleanup even if disposal fails
      controllers[index] = null;
      controllerListeners.remove(index);
      positionSubscriptions.remove(index);
    }
  }

  /// Cleanup all resources with enhanced error handling
  void cleanupResources() {
    // Release only what this screen claimed, one index at a time: pause it,
    // detach this screen's listener, unregister it from the shared services
    // and hand it back to the manager (which disposes it if it was a transient
    // copy). Before 2026-09-14 the listeners were dropped from the map without
    // `removeListener`, so each stayed on a controller the feed reuses.
    for (final index in controllers.keys.toList()) {
      disposeController(index);
    }
    // Any init still in flight sees its index gone and releases what it gets.
    _initializingControllers.clear();

    // Clear all maps and collections
    controllers.clear();
    controllerUrls.clear();
    controllerListeners.clear();

    // Cancel all subscriptions
    positionSubscriptions.forEach((_, subscription) {
      try {
        subscription.cancel();
      } catch (e) {
        // Ignore cancellation errors
      }
    });
    positionSubscriptions.clear();

    // Dispose page controller
    try {
      pageController.dispose();
    } catch (e) {
      // Ignore disposal errors
    }

    // Cancel timers
    doubleTapTimer?.cancel();
    prefetchTimer?.cancel();

    // Clear all references
    doubleTapTimer = null;
    prefetchTimer = null;

    // The controller manager, the preloader and the state sync service are
    // NOT disposed here. They are process singletons that the feed cards and
    // `RobustVideoPlayer` use too: disposing the manager disposed every cached
    // controller, including ones the feed under this route was still
    // rendering, and disposing the preloader killed the feed's preloads.
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin
    final size = MediaQuery.of(context).size.width;
    final desktop = size < 1200;
    final isWeb = kIsWeb;
    final isOnline = ref.watch(video_providers.isOnlineProvider);

    // Enhanced mobile network detection for reels
    final mobileNetworkHelper = MobileNetworkHelper();
    final isMobileOnline = mobileNetworkHelper.isOnline;
    final effectiveIsOnline = isOnline || isMobileOnline;

    // Handle offline state in reels screen
    if (!effectiveIsOnline) {
      return buildOfflineReelsScreen();
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: KeyboardListener(
        focusNode: FocusNode(),
        onKeyEvent: handleKeyEvent,
        child: Center(
          child: SizedBox(
            //  width: desktop ? MediaQuery.of(context).size.width : 600,
            height: MediaQuery.of(context).size.height,
            child: Stack(
              children: [
                PageView.builder(
                  controller: pageController,
                  scrollDirection: Axis.vertical,
                  itemCount: _videoOnlyPosts.length,
                  onPageChanged: (index) =>
                      onPageChanged(index, _videoOnlyPosts),
                  physics: const BouncingScrollPhysics(),
                  itemBuilder: (context, index) {
                    final post = _videoOnlyPosts[index];
                    final controller = _safeControllerAt(index);

                    return EnhancedReelItem(
                      post: post,
                      controller: controller,
                      isActive: index ==
                          ref.watch(video_providers.currentVideoIndexProvider),
                      onMuteToggle: () {
                        final isMuted =
                            ref.read(video_providers.isMutedProvider);
                        ref
                            .read(video_providers.isMutedProvider.notifier)
                            .state = !isMuted;
                        controllers.forEach((_, c) {
                          c?.setVolume(!isMuted ? 0.0 : 1.0);
                        });
                      },
                      // Same notifier the scrolling feed card uses, so a like
                      // made here is already applied when the user scrolls
                      // back to the card (and vice versa).
                      onLike: () async {
                        final result = await ref
                            .read(postLikesProvider.notifier)
                            .toggle(post.id);
                        if (!context.mounted) return;
                        if (result == LikeAttempt.requiresSignIn) {
                          context.push('/SignInPage');
                        } else if (result == LikeAttempt.failed) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                                  Text(ref.l((l) => l.somethingWentWrong)),
                            ),
                          );
                        }
                      },
                      onShare: () => sharePost(context, ref, post),
                      onPlayPauseToggle: () {
                        final isPaused =
                            ref.read(video_providers.videoPausedProvider);
                        ref
                            .read(video_providers.videoPausedProvider.notifier)
                            .state = !isPaused;
                        if (controller != null &&
                            controller.value.isInitialized) {
                          if (isPaused) {
                            controller.play();
                          } else {
                            controller.pause();
                          }
                        }
                      },
                    );
                  },
                ),

                // Arrow Navigation for Web Performance
                if (isWeb) buildArrowNavigation() else const SizedBox.shrink(),

                // Exit Button for Web
                if (isWeb) buildExitButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Build arrow navigation for web performance
  Widget buildArrowNavigation() {
    final currentIndex = ref.watch(video_providers.currentVideoIndexProvider);
    final canGoUp = currentIndex > 0;
    final canGoDown = currentIndex < widget.posts.length - 1;

    return Positioned(
      right: 20,
      top: 0,
      bottom: 20,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Up Arrow
          if (canGoUp)
            buildArrowButton(
              icon: Icons.keyboard_arrow_up,
              onTap: () => navigateToIndex(currentIndex - 1),
              enabled: canGoUp,
            ),

          const SizedBox(height: 20),

          // Down Arrow
          if (canGoDown)
            buildArrowButton(
              icon: Icons.keyboard_arrow_down,
              onTap: () => navigateToIndex(currentIndex + 1),
              enabled: canGoDown,
            ),
        ],
      ),
    );
  }

  /// Build individual arrow button
  Widget buildArrowButton({
    required IconData icon,
    required VoidCallback onTap,
    required bool enabled,
  }) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: enabled
              ? Colors.black.withOpacity(0.6)
              : Colors.grey.withOpacity(0.3),
          shape: BoxShape.circle,
          border: Border.all(
            color: enabled ? Colors.white : Colors.grey,
            width: 2,
          ),
        ),
        child: Icon(
          icon,
          color: enabled ? Colors.white : Colors.grey,
          size: 30,
        ),
      ),
    );
  }

  /// Build exit button for web
  Widget buildExitButton() {
    return PositionedDirectional(
      top: 20,
      start: 20,
      child: GestureDetector(
        onTap: () {
          handleExitReelPage();
          Navigator.of(context).pop();
        },
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.6),
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white,
              width: 2,
            ),
          ),
          child: const Icon(
            Icons.close,
            color: Colors.white,
            size: 24,
          ),
        ),
      ),
    );
  }

  /// Navigate to specific index with smooth animation
  void navigateToIndex(int index) {
    if (index >= 0 && index < widget.posts.length) {
      pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  /// Setup keyboard navigation for web
  void setupKeyboardNavigation() {
    if (kIsWeb) {
      // Focus node for keyboard events
      FocusScope.of(context).requestFocus();
    }
  }

  /// Build offline reels screen
  Widget buildOfflineReelsScreen() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.signal_wifi_off,
                size: 80,
                color: Colors.white,
              ),
              const SizedBox(height: 24),
              Text(
                ref.l((l) => l.youAreOffline),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                ref.l((l) => l.offlineConnectMessage),
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () {
                  // Trigger network check
                  ref.invalidate(video_providers.isOnlineProvider);
                },
                icon: const Icon(Icons.refresh),
                label: Text(ref.l((l) => l.retryConnection)),
                style: ElevatedButton.styleFrom(
                  // Fixed dark viewer: the light-plum accent with its navy
                  // content, as on the other dark signage surfaces.
                  backgroundColor: AgoraTokens.accent,
                  foregroundColor: AgoraTokens.onAccent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  ref.l((l) => l.backToFeed),
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Handle keyboard navigation
  bool handleKeyEvent(KeyEvent event) {
    if (!kIsWeb) return false;

    if (event is KeyDownEvent) {
      if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
        navigateToIndex(
            ref.read(video_providers.currentVideoIndexProvider) - 1);
        return true;
      } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
        navigateToIndex(
            ref.read(video_providers.currentVideoIndexProvider) + 1);
        return true;
      } else if (event.logicalKey == LogicalKeyboardKey.space) {
        // Toggle play/pause
        final isPaused = ref.read(video_providers.videoPausedProvider);
        ref.read(video_providers.videoPausedProvider.notifier).state =
            !isPaused;
        return true;
      } else if (event.logicalKey == LogicalKeyboardKey.keyM) {
        // Toggle mute
        final isMuted = ref.read(video_providers.isMutedProvider);
        ref.read(video_providers.isMutedProvider.notifier).state = !isMuted;
        return true;
      } else if (event.logicalKey == LogicalKeyboardKey.escape) {
        // Exit reels view
        handleExitReelPage();
        Navigator.of(context).pop();
        return true;
      }
    }
    return false;
  }
}

/// Enhanced Reel Item with optimized video loading
class EnhancedReelItem extends ConsumerStatefulWidget {
  final ShoppingFeedModel post;
  final VideoPlayerController? controller;
  final bool isActive;
  final VoidCallback onMuteToggle;
  final VoidCallback onLike;
  final VoidCallback onShare;
  final VoidCallback onPlayPauseToggle;

  const EnhancedReelItem({
    super.key,
    required this.post,
    required this.controller,
    required this.isActive,
    required this.onMuteToggle,
    required this.onLike,
    required this.onShare,
    required this.onPlayPauseToggle,
  });

  @override
  ConsumerState<EnhancedReelItem> createState() => _EnhancedReelItemState();
}

class _EnhancedReelItemState extends ConsumerState<EnhancedReelItem>
    with TickerProviderStateMixin {
  late AnimationController likeAnimationController;
  late AnimationController muteAnimationController;
  late AnimationController playPauseAnimationController;
  late Animation<double> likeScaleAnimation;
  late Animation<double> muteScaleAnimation;
  late Animation<double> playPauseScaleAnimation;

  /// Liked state is read from `postLikesProvider`, never held locally — the
  /// same post is also rendered by the scrolling feed card, and a local flag
  /// here would let the two surfaces disagree about the same post.
  bool get isLiked =>
      ref.watch(postLikesProvider.select((s) => s.isLiked(widget.post.id)));

  @override
  void initState() {
    super.initState();
    initializeAnimations();
  }

  @override
  void dispose() {
    likeAnimationController.dispose();
    muteAnimationController.dispose();
    playPauseAnimationController.dispose();
    super.dispose();
  }

  void initializeAnimations() {
    likeAnimationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    muteAnimationController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    playPauseAnimationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    likeScaleAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(
          parent: likeAnimationController, curve: Curves.elasticOut),
    );
    muteScaleAnimation = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(
          parent: muteAnimationController, curve: Curves.elasticOut),
    );
    playPauseScaleAnimation = Tween<double>(begin: 1.0, end: 1.5).animate(
      CurvedAnimation(
          parent: playPauseAnimationController, curve: Curves.elasticOut),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMuted = ref.watch(video_providers.isMutedProvider);
    final isPaused = ref.watch(video_providers.videoPausedProvider);
    final router = ref.read(cacheState);
    final size = MediaQuery.of(context).size;
    // Resolved here, in build: the LayoutBuilder callback below is not this
    // element's build, and `ref.l` watches the language provider.
    final loadingVideoText = ref.l((l) => l.loadingOptimizedVideo);
    final videoFailedText = ref.l((l) => l.videoFailedToPlay);

    return RepaintBoundary(
      child: Container(
        color: Theme.of(context).colorScheme.surface,
        child: Stack(
          children: [
            // Video/Image Content with optimized loading
            GestureDetector(
              onTap: widget.onPlayPauseToggle,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (widget.controller == null ||
                      !widget.controller!.value.isInitialized) {
                    return VideoLoadingIndicator(
                      height: constraints.maxHeight.isFinite
                          ? constraints.maxHeight
                          : 400.0,
                      thumbnailUrl: widget.post.postImage.isNotEmpty
                          ? widget.post.postImage
                          : null,
                      videoUrl: widget.post.postVideo,
                      statusText: loadingVideoText,
                      showThumbnail: true,
                      showProgress: true,
                    );
                  }

                  return SizedBox.expand(
                    child: widget.controller!.value.hasError
                        ? buildErrorWidget(videoFailedText)
                        : FittedBox(
                            fit: BoxFit.cover,
                            child: SizedBox(
                              width: widget.controller!.value.size.width > 0
                                  ? widget.controller!.value.size.width
                                  : 100,
                              height: widget.controller!.value.size.height > 0
                                  ? widget.controller!.value.size.height
                                  : 100,
                              child: VideoPlayer(widget.controller!),
                            ),
                          ),
                  );
                },
              ),
            ),

            // Progress Bar
            if (widget.isActive && widget.controller != null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: VideoProgressBar(controller: widget.controller!),
              ),

            // Play/Pause Overlay
            Center(
              child: (widget.isActive && widget.controller != null)
                  ? AnimatedOpacity(
                      opacity: isPaused ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 300),
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surface
                              .withOpacity(0.6),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.3),
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          Icons.play_arrow,
                          color: Theme.of(context).colorScheme.onSurface,
                          size: 40,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),

            // End-side action buttons (mirror to the left in Arabic)
            PositionedDirectional(
              end: 16,
              bottom: 100,
              child: Column(
                children: [
                  // Like Button
                  _ActionButton(
                    icon: isLiked ? Icons.favorite : Icons.favorite_border,
                    // The reel is drawn over black in both themes, so the
                    // themed `onSurface` (dark ink in light) vanished here.
                    color: isLiked ? AgoraTokens.accent : Colors.white,
                    onTap: () {
                      // No local setState: the provider owns liked state and
                      // rebuilds this widget when it changes.
                      widget.onLike();
                      likeAnimationController.forward().then((_) {
                        likeAnimationController.reverse();
                      });
                    },
                    animation: likeScaleAnimation,
                  ),
                  const SizedBox(height: 16),

                  // No comment button: there is no comments backend, and it
                  // only ever opened a "coming soon" snackbar. Same ruling as
                  // the feed card's action row (post_actions_row.dart).

                  // Share Button
                  _ActionButton(
                    icon: Icons.share,
                    onTap: widget.onShare,
                  ),
                  const SizedBox(height: 16),

                  // Mute Button
                  _ActionButton(
                    icon: isMuted ? Icons.volume_off : Icons.volume_up,
                    onTap: () {
                      widget.onMuteToggle();
                      muteAnimationController.forward().then((_) {
                        muteAnimationController.reverse();
                      });
                    },
                    animation: muteScaleAnimation,
                  ),
                ],
              ),
            ),

            // Bottom Content Overlay
            PositionedDirectional(
              start: 16,
              bottom: 32,
              end: 80,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Store Info
                  InkWell(
                    onTap: () {
                      widget.controller?.pause();
                      if (context.mounted) {
                        context.push(profileLocation(widget.post.userpostId));
                      }
                    },
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          // Decoded at the 40px avatar, not the camera.
                          backgroundImage: ResizeImage.resizeIfNeeded(
                            coverDecodeWidth(context, 40, 40),
                            null,
                            NetworkImage(
                              widget.post.storeProfile,
                              headers: kIsWeb
                                  ? null
                                  : {'Cache-Control': 'max-age=3600'},
                            ),
                          ),
                          onBackgroundImageError: (_, __) {},
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.post.storeName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                ref.l((l) => l.follow),
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withOpacity(0.7),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Caption
                  Text(
                    widget.post.postContent,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),

                  // Music Info
                  Row(
                    children: [
                      Icon(Icons.music_note,
                          color: Theme.of(context).colorScheme.onSurface,
                          size: 16),
                      const SizedBox(width: 8),
                      Text(
                        ref.l((l) => l.originalAudio),
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurface,
                            fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildErrorWidget(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error,
              color: Theme.of(context).colorScheme.error, size: 48),
          const SizedBox(height: 8),
          Text(
            message,
            style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
          ),
        ],
      ),
    );
  }

  /// Build Android-optimized video player to fix rendering issues
  Widget buildAndroidOptimizedVideoPlayer() {
    return RepaintBoundary(
      child: VideoPlayer(widget.controller!),
    );
  }
}

// Include the existing helper classes from the original file
class _ActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;
  final Animation<double>? animation;

  const _ActionButton({
    required this.icon,
    required this.onTap,
    this.color,
    this.animation,
  });

  @override
  Widget build(BuildContext context) {
    Widget button = GestureDetector(
      onTap: onTap,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface.withOpacity(0.3),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: color ?? Theme.of(context).colorScheme.onSurface,
          size: 24,
        ),
      ),
    );

    return button;
  }
}

class VideoProgressBar extends StatelessWidget {
  final VideoPlayerController controller;

  const VideoProgressBar({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ValueListenableBuilder(
        valueListenable: controller,
        builder: (context, VideoPlayerValue value, child) {
          if (!value.isInitialized) return const SizedBox.shrink();

          final progress = value.duration.inMilliseconds > 0
              ? value.position.inMilliseconds / value.duration.inMilliseconds
              : 0.0;

          return SizedBox(
            height: 3,
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.white.withOpacity(0.2),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
              minHeight: 3,
            ),
          );
        },
      ),
    );
  }
}

/// Full-screen image viewer with zoom and pan capabilities
class ImageFullScreenViewer extends ConsumerStatefulWidget {
  final String imageUrl;
  final ShoppingFeedModel post;

  const ImageFullScreenViewer({
    super.key,
    required this.imageUrl,
    required this.post,
  });

  @override
  ConsumerState<ImageFullScreenViewer> createState() => _ImageFullScreenViewerState();
}

class _ImageFullScreenViewerState extends ConsumerState<ImageFullScreenViewer> {
  final TransformationController transformationController =
      TransformationController();
  bool showControls = true;
  Timer? controlsTimer;

  @override
  void initState() {
    super.initState();
    startControlsTimer();
  }

  @override
  void dispose() {
    controlsTimer?.cancel();
    transformationController.dispose();
    super.dispose();
  }

  void startControlsTimer() {
    controlsTimer?.cancel();
    controlsTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          showControls = false;
        });
      }
    });
  }

  void toggleControls() {
    setState(() {
      showControls = !showControls;
    });
    if (showControls) {
      startControlsTimer();
    }
  }

  void resetZoom() {
    transformationController.value = Matrix4.identity();
  }

  @override
  Widget build(BuildContext context) {
    // Resolved in build: the image's loading/error builders run inside the
    // Image element, not this one, and `ref.l` watches the language provider.
    final loadingImageText = ref.l((l) => l.arFixBLoadingImage);
    final failedImageText = ref.l((l) => l.arFixBFailedToLoadImage);
    final retryText = ref.l((l) => l.retry);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Full-screen image with zoom/pan
          Center(
            child: InteractiveViewer(
              transformationController: transformationController,
              minScale: 0.5,
              maxScale: 4.0,
              child: GestureDetector(
                onTap: toggleControls,
                child: Image.network(
                  widget.imageUrl,
                  fit: BoxFit.contain,
                  headers: kIsWeb ? null : {'Cache-Control': 'max-age=3600'},
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(
                            value: loadingProgress.expectedTotalBytes != null
                                ? loadingProgress.cumulativeBytesLoaded /
                                    loadingProgress.expectedTotalBytes!
                                : null,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            loadingImageText,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.broken_image,
                            size: 64,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            failedImageText,
                            style: const TextStyle(color: Colors.white),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              setState(() {});
                            },
                            child: Text(retryText),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          // Top controls
          if (showControls)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).padding.top + 16,
                  left: 16,
                  right: 16,
                  bottom: 16,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.7),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.arrow_back,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.post.storeName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Tap to zoom • Double tap to reset',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.7),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: resetZoom,
                      icon: const Icon(
                        Icons.zoom_out_map,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Bottom controls
          if (showControls)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.only(
                  top: 16,
                  left: 16,
                  right: 16,
                  bottom: MediaQuery.of(context).padding.bottom + 16,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withOpacity(0.7),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    // Same notifier as the feed card and the reel, so this
                    // full-screen view can never contradict them.
                    // Consumer, not Builder: a nested Builder builds in its own
                    // element scope, so watching the enclosing ConsumerState's
                    // `ref` there is out of scope. Consumer supplies its own.
                    Consumer(builder: (context, ref, _) {
                      final liked = ref.watch(postLikesProvider
                          .select((s) => s.isLiked(widget.post.id)));
                      return IconButton(
                        onPressed: () async {
                          final result = await ref
                              .read(postLikesProvider.notifier)
                              .toggle(widget.post.id);
                          if (!context.mounted) return;
                          if (result == LikeAttempt.requiresSignIn) {
                            context.push('/SignInPage');
                          } else if (result == LikeAttempt.failed) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content:
                                    Text(ref.l((l) => l.somethingWentWrong)),
                              ),
                            );
                          }
                        },
                        icon: Icon(
                          liked
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: liked ? AgoraTokens.accent : Colors.white,
                        ),
                      );
                    }),
                    // The comment and "more" (⋮) icons that sat either side of
                    // share are gone: both only opened a "coming soon"
                    // snackbar. There is no comments backend, and the only
                    // real action ⋮ could have offered is share, which is
                    // already this button.
                    IconButton(
                      onPressed: () => sharePost(context, ref, widget.post),
                      icon: const Icon(
                        Icons.share,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
