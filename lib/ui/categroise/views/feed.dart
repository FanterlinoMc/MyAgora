import 'package:cached_network_image/cached_network_image.dart';
import 'package:clowdstores/Widgets/card.dart';
import 'package:clowdstores/Widgets/shimmer_loading.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../../Models/shopping_feed_model.dart';
import '../../../helpers/change_notifiiers.dart';
import 'content_main_screen.dart';

final videoPlaybackStateProvider =
    StateProvider<VideoPlaybackState?>((ref) => null);

class VideoPlaybackState {
  final int index;
  final Duration position;
  final bool isPlaying;
  VideoPlaybackState(
      {required this.index, required this.position, required this.isPlaying});
}

class FeedPost extends ConsumerStatefulWidget {
  final ShoppingFeedModel post;
  final List<ShoppingFeedModel> allPosts;
  final int currentIndex;
  const FeedPost(
      {super.key,
      required this.post,
      required this.allPosts,
      required this.currentIndex});

  @override
  ConsumerState<FeedPost> createState() => _FeedPostState();
}

class _FeedPostState extends ConsumerState<FeedPost> {
  VideoPlayerController? _videoController;
  bool _isVideoVisible = false;
  bool _showHeart = false;

  @override
  void initState() {
    super.initState();
    if (widget.post.postVideo.isNotEmpty) {
      _videoController =
          VideoPlayerController.networkUrl(Uri.parse(widget.post.postVideo))
            ..setLooping(true)
            ..setVolume(1.0)
            ..initialize().then((_) {
              if (context.mounted) setState(() {});
            });
    }
  }

  @override
  void dispose() {
    // Set to null before disposing to prevent async/callback access after dispose
    final controller = _videoController;
    _videoController = null;
    controller?.dispose();
    super.dispose();
  }

  void _onVisibilityChanged(VisibilityInfo info) {
    if (_videoController == null || !_videoController!.value.isInitialized)
      return;
    final isVisible = info.visibleFraction > 0.6;
    if (isVisible && !_videoController!.value.isPlaying) {
      _videoController!.play();
    } else if (!isVisible && _videoController!.value.isPlaying) {
      _videoController!.pause();
    }
    if (context.mounted) setState(() => _isVideoVisible = isVisible);
  }

  void _onDoubleTapLike() {
    //  ref.read(likeProvider(widget.post.postId).notifier).state = true;
    if (context.mounted) setState(() => _showHeart = true);
    Future.delayed(const Duration(milliseconds: 800), () {
      if (context.mounted) setState(() => _showHeart = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    // final isLiked = ref.watch(likeProvider(widget.post.postId));
    // final isSaved = ref.watch(saveProvider(widget.post.postId));
    final router = ref.read(cacheState);
    final size = MediaQuery.of(context).size;

    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: CloudCard(
        // decoration: BoxDecoration(
        // borderRadius: BorderRadius.circular(16),
        // gradient: LinearGradient(
        // colors: [
        // lightGreenBackground.withValues(alpha: 0.05),
        // Colors.white,
        // ],
        // begin: Alignment.topLeft,
        // end: Alignment.bottomRight,
        // ),
        // border: Border.all(color: lightGreenBackground, width: 1),
        // boxShadow: [
        // BoxShadow(
        // color: Colors.black.withValues(alpha: 0.04),
        // blurRadius: 8,
        // offset: const Offset(0, 2),
        // ),
        // ]),

        // margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 0),
        // shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        // elevation: 2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            ListTile(
              leading: GestureDetector(
                onTap: () {
                  router.chanageRandomString(
                    widget.post.userpostId,
                  );
                  router.routeSates();
                  if (context.mounted) {
                    context.push('/ProfileView');
                  }
                  // Safely pause video controller if it exists and is initialized
                  if (_videoController != null &&
                      _videoController!.value.isInitialized) {
                    _videoController!.pause();
                  }
                },
                child: Hero(
                  tag: 'profile-${widget.post.postId}',
                  child: CircleAvatar(
                    backgroundImage:
                        CachedNetworkImageProvider(widget.post.storeProfile),
                  ),
                ),
              ),
              title: Text(
                widget.post.storeName,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              subtitle: Text(
                DateFormat('MMM d, yyyy')
                    .format(widget.post.onCreated.toDate()),
                style: TextStyle(
                  color:
                      Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                ),
              ),
              trailing: IconButton(
                icon: Icon(
                  Icons.more_horiz,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                onPressed: () {},
              ),
            ),
            // Media
            Stack(
              alignment: Alignment.center,
              children: [
                widget.post.postVideo.isNotEmpty
                    ? InkWell(
                        onTap: () {
                          // Save current video state before navigation
                          if (_videoController != null &&
                              _videoController!.value.isInitialized) {
                            final playbackState = VideoPlaybackState(
                              index: widget.currentIndex,
                              position: _videoController!.value.position,
                              isPlaying: _videoController!.value.isPlaying,
                            );
                            ref
                                .read(videoPlaybackStateProvider.notifier)
                                .state = playbackState;
                            _videoController!.pause();
                          }
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ReelsFeedScreen(
                                posts: widget.allPosts,
                                initialIndex: widget.currentIndex,
                              ),
                            ),
                          );
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: VisibilityDetector(
                            key: Key('video-${widget.post.postId}'),
                            onVisibilityChanged: _onVisibilityChanged,
                            child: SizedBox(
                              width: size.width,
                              height: size.height / 1.5,
                              child: (_videoController != null &&
                                      _videoController!.value.isInitialized)
                                  ? VideoPlayer(_videoController!)
                                  : ThemedShimmer(
                                      child: Container(
                                        width: double.infinity,
                                        height: double.infinity,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .surfaceVariant,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: size.width,
                          height: size.height / 1.5,
                          child: CachedNetworkImage(
                            imageUrl: widget.post.postImage,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => ThemedShimmer(
                              child: Container(
                                width: double.infinity,
                                height: size.height / 1.5,
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceVariant,
                              ),
                            ),
                            errorWidget: (context, url, error) =>
                                const Icon(Icons.broken_image),
                          ),
                        ),
                      ),
                // Heart animation
                if (_showHeart)
                  Center(
                    child: Lottie.asset(
                      'assets/heart.json', // Use a Lottie heart animation
                      width: 120,
                      repeat: false,
                    ),
                  ),
                // Video mute icon
                if (widget.post.postVideo.isNotEmpty && _isVideoVisible)
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: IconButton(
                      icon: Icon(
                        (_videoController != null &&
                                _videoController!.value.isInitialized &&
                                _videoController!.value.volume == 0.0)
                            ? Icons.volume_off
                            : Icons.volume_up,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      onPressed: () {
                        if (_videoController != null &&
                            _videoController!.value.isInitialized) {
                          final isMuted = _videoController!.value.volume == 0.0;
                          _videoController!.setVolume(isMuted ? 1.0 : 0.0);
                          if (context.mounted) setState(() {});
                        }
                      },
                    ),
                  ),
                // Buffering indicator
                if (_videoController != null &&
                    _videoController!.value.isInitialized &&
                    _videoController!.value.isBuffering)
                  const Center(child: CircularProgressIndicator()),
              ],
            ),
            // Action bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.favorite_border,
                        color: Theme.of(context).colorScheme.error),
                    onPressed: () {
                      // ref.read(likeProvider(widget.post.postId).notifier).
                      // !isLiked;
                    },
                  ),
                  IconButton(
                    icon: Icon(Icons.comment_outlined,
                        color: Theme.of(context).colorScheme.onSurface),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Comments coming soon')),
                      );
                    },
                  ),
                  IconButton(
                    icon: Icon(Icons.send_outlined,
                        color: Theme.of(context).colorScheme.onSurface),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Share coming soon')),
                      );
                    },
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(Icons.bookmark,
                        color: Theme.of(context).colorScheme.onSurface),
                    onPressed: () {
                      // ref.read(saveProvider(widget.post.postId).notifier).
                      // !isSaved;
                    },
                  ),
                ],
              ),
            ),
            // Like count
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('Liked by 123 people',
                    style: TextStyle(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.7),
                        fontWeight: FontWeight.w500))),
            // Caption
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: ExpandableText(
                text: widget.post.postContent,
                maxLines: 2,
              ),
            ),
            // Comments preview
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: GestureDetector(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('All comments coming soon')),
                  );
                },
                child: Text('View all 12 comments',
                    style: TextStyle(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.6))),
              ),
            ),
            // Timestamp
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text('2 hours ago',
                  style: TextStyle(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.5),
                      fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }
}

// Expandable caption widget
class ExpandableText extends StatefulWidget {
  final String text;
  final int maxLines;
  const ExpandableText({super.key, required this.text, this.maxLines = 2});

  @override
  State<ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<ExpandableText> {
  bool expanded = false;
  @override
  Widget build(BuildContext context) {
    final textSpan = TextSpan(
        text: widget.text,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurface));
    final tp = TextPainter(
      text: textSpan,
      maxLines: widget.maxLines,
      textDirection: Directionality.of(context),
    )..layout(maxWidth: MediaQuery.of(context).size.width - 32);
    final isOverflow = tp.didExceedMaxLines;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.text,
            maxLines: expanded ? null : widget.maxLines,
            overflow: expanded ? TextOverflow.visible : TextOverflow.ellipsis),
        if (isOverflow)
          GestureDetector(
            onTap: () {
              if (context.mounted) setState(() => expanded = !expanded);
            },
            child: Text(
              expanded ? 'See less' : 'See more',
              style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.bold),
            ),
          ),
      ],
    );
  }
}
