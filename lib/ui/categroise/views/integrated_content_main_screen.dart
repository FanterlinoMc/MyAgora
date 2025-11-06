import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';

import '../../../Models/shopping_feed_model.dart';
import '../../../helpers/app_logger.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';
import '../../../helpers/video_integration_helper.dart';
import '../../../widgets/video_loading_indicators.dart';
// import 'feed.dart' show videoPlaybackStateProvider, VideoPlaybackState;

// Local VideoPlaybackState class
class VideoPlaybackState {
  final int index;
  final Duration position;
  final bool isPlaying;

  VideoPlaybackState({
    required this.index,
    required this.position,
    required this.isPlaying,
  });
}

// Local provider
final videoPlaybackStateProvider =
    StateProvider<VideoPlaybackState?>((ref) => null);

// State management for video player
final currentVideoIndexProvider = StateProvider<int>((ref) => 0);
final isMutedProvider = StateProvider<bool>((ref) => false);
final likedPostsProvider =
    StateNotifierProvider<LikedPostsNotifier, Set<String>>(
        (ref) => LikedPostsNotifier());
final videoPausedProvider = StateProvider<bool>((ref) => false);
// New provider for dynamic colors
final dominantColorProvider = StateProvider<Color?>((ref) => null);

class LikedPostsNotifier extends StateNotifier<Set<String>> {
  LikedPostsNotifier() : super({});

  void toggleLike(String postId) {
    if (state.contains(postId)) {
      state = Set.from(state)..remove(postId);
    } else {
      state = Set.from(state)..add(postId);
    }
  }

  bool isLiked(String postId) => state.contains(postId);
}

/// Integrated ReelsFeedScreen with video optimizations
class IntegratedReelsFeedScreen extends ConsumerStatefulWidget {
  final List<ShoppingFeedModel> posts;
  final int initialIndex;

  const IntegratedReelsFeedScreen({
    super.key,
    required this.posts,
    required this.initialIndex,
  });

  @override
  ConsumerState<IntegratedReelsFeedScreen> createState() =>
      _IntegratedReelsFeedScreenState();
}

class _IntegratedReelsFeedScreenState
    extends ConsumerState<IntegratedReelsFeedScreen> {
  late final PageController _pageController;
  final Map<int, VideoPlayerController?> _controllers = {};
  final Map<int, StreamSubscription> _positionSubscriptions = {};
  final Map<int, VoidCallback> _controllerListeners = {};
  Timer? _doubleTapTimer;
  int? _lastTapIndex;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: widget.initialIndex);
    // Check for saved playback state
    final playbackState = ref.read(videoPlaybackStateProvider);
    final post = widget.posts[widget.initialIndex];
    if (post.postVideo.isNotEmpty) {
      _initOptimizedController(
          widget.initialIndex, post.postVideo, playbackState);
    }
  }

  @override
  void dispose() {
    // Remove all listeners before disposing controllers
    _controllers.forEach((index, controller) {
      final listener = _controllerListeners[index];
      if (listener != null) {
        controller?.removeListener(listener);
      }
      controller?.dispose();
    });
    _controllerListeners.clear();
    _positionSubscriptions.forEach((_, s) => s.cancel());
    _pageController.dispose();
    _doubleTapTimer?.cancel();
    super.dispose();
  }

  void _onPageChanged(int index, List<ShoppingFeedModel> posts) {
    ref.read(currentVideoIndexProvider.notifier).state = index;
    ref.read(videoPausedProvider.notifier).state = false;

    // Pause all videos
    _controllers.forEach((_, controller) {
      if (controller != null && controller.value.isPlaying) {
        controller.pause();
      }
    });

    // Preload current, previous, and next
    for (int i = 0; i < posts.length; i++) {
      if ((i - index).abs() <= 1 && posts[i].postVideo.isNotEmpty) {
        _initOptimizedController(i, posts[i].postVideo);
      } else {
        _disposeController(i);
      }
    }

    // Play current video
    if (_controllers[index] != null &&
        _controllers[index]!.value.isInitialized) {
      _controllers[index]!.play();
    }
  }

  /// Initialize controller with video optimization
  Future<void> _initOptimizedController(int index, String url,
      [VideoPlaybackState? playbackState]) async {
    if (_controllers[index] != null) return;

    try {
      // Get optimized video URL
      final optimizedUrl =
          await VideoIntegrationHelper.instance.getOptimizedVideoUrl(
        url,
        postId: widget.posts[index].postId,
      );

      final controller =
          VideoPlayerController.networkUrl(Uri.parse(optimizedUrl));
      // Set initial properties like in feed.dart
      controller.setLooping(true);
      controller.setVolume(0.0); // Start muted like feed

      // Add controller to map immediately for shimmer
      _controllers[index] = controller;

      // Add listener with proper null safety
      listener() {
        if (!mounted) return;
        setState(() {});
      }

      controller.addListener(listener);
      _controllerListeners[index] = listener;

      // Trigger UI update immediately
      if (context.mounted) setState(() {});

      // Initialize asynchronously like feed.dart
      controller.initialize().then((_) {
        if (!mounted) return;

        // Set volume based on mute state
        final isMuted = ref.read(isMutedProvider);
        controller.setVolume(isMuted ? 0.0 : 1.0);

        // Handle playback state if available
        if (playbackState != null && playbackState.index == index) {
          controller.seekTo(playbackState.position).then((_) {
            if (playbackState.isPlaying && mounted) {
              controller.play();
            }
          });
        }

        // Play if this is the current video
        if (mounted && index == ref.read(currentVideoIndexProvider)) {
          controller.play();
        }

        if (context.mounted) setState(() {});
      }).catchError((error) {
        AppLogger.debug('Error initializing video controller: $error');
        if (context.mounted) setState(() {});
      });
    } catch (e) {
      AppLogger.debug('Error getting optimized URL: $e');
      // Fallback to original URL
      _initFallbackController(index, url, playbackState);
    }
  }

  /// Fallback controller initialization
  Future<void> _initFallbackController(int index, String url,
      [VideoPlaybackState? playbackState]) async {
    if (_controllers[index] != null) return;

    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    controller.setLooping(true);
    controller.setVolume(0.0);

    _controllers[index] = controller;

    listener() {
      if (!mounted) return;
      setState(() {});
    }

    controller.addListener(listener);
    _controllerListeners[index] = listener;

    if (context.mounted) setState(() {});

    controller.initialize().then((_) {
      if (!mounted) return;

      final isMuted = ref.read(isMutedProvider);
      controller.setVolume(isMuted ? 0.0 : 1.0);

      if (playbackState != null && playbackState.index == index) {
        controller.seekTo(playbackState.position).then((_) {
          if (playbackState.isPlaying && mounted) {
            controller.play();
          }
        });
      }

      if (mounted && index == ref.read(currentVideoIndexProvider)) {
        controller.play();
      }

      if (context.mounted) setState(() {});
    }).catchError((error) {
      AppLogger.debug('Error initializing fallback video controller: $error');
      if (context.mounted) setState(() {});
    });
  }

  Future<void> _extractDominantColor(VideoPlayerController controller) async {
    try {
      // Extract dominant color from the current video frame
      // Since copyFrame is not available, we'll use a simpler approach
      // by sampling colors from the video's current state
      final color = await _getDominantColorFromVideo(controller);
      if (!mounted) return;
      if (color != null) {
        ref.read(dominantColorProvider.notifier).state = color;
      }
    } catch (e) {
      // Fallback to a default color if extraction fails
      if (context.mounted) {
        ref.read(dominantColorProvider.notifier).state =
            Theme.of(context).colorScheme.surface.withValues(alpha: 0.3);
      }
    }
  }

  Future<Color?> _getDominantColorFromVideo(
      VideoPlayerController controller) async {
    try {
      // For now, we'll use a fallback approach since direct frame capture
      // is not available in the current video_player version
      // This will extract a color based on the video's metadata or use a default

      // Try to get a color based on the video's current state
      if (controller.value.isInitialized) {
        // Use a default color scheme based on video duration or other properties
        final duration = controller.value.duration.inSeconds;
        final position = controller.value.position.inSeconds;

        // Create a color based on video progress (simple approach)
        final progress = position / duration;
        final hue = (progress * 360).toInt();

        return HSVColor.fromAHSV(1.0, hue.toDouble(), 0.8, 0.6).toColor();
      }
    } catch (e) {
      AppLogger.debug('Error extracting dominant color: $e');
    }
    return null;
  }

  void _disposeController(int index) {
    // Set to null before disposing like feed.dart
    final controller = _controllers[index];
    _controllers[index] = null;

    final listener = _controllerListeners[index];
    if (listener != null) {
      controller?.removeListener(listener);
      _controllerListeners.remove(index);
    }

    if (_positionSubscriptions[index] != null) {
      _positionSubscriptions[index]!.cancel();
      _positionSubscriptions.remove(index);
    }

    controller?.dispose();
  }

  void _toggleMute() {
    if (!mounted) return;
    final isMuted = ref.read(isMutedProvider);
    ref.read(isMutedProvider.notifier).state = !isMuted;

    _controllers.forEach((_, controller) {
      controller?.setVolume(!isMuted ? 0.0 : 1.0);
    });
  }

  void _togglePlayPause() {
    if (!mounted) return;
    final currentIndex = ref.read(currentVideoIndexProvider);
    final controller = _controllers[currentIndex];

    if (controller != null && controller.value.isInitialized) {
      final isPaused = ref.read(videoPausedProvider);
      ref.read(videoPausedProvider.notifier).state = !isPaused;

      if (isPaused) {
        controller.play();
      } else {
        controller.pause();
      }
    }
  }

  void _handleDoubleTap(int index, ShoppingFeedModel post) {
    if (_lastTapIndex == index) {
      // Double tap detected
      ref.read(likedPostsProvider.notifier).toggleLike(post.postId);
      _showHeartAnimation();
      _doubleTapTimer?.cancel();
      _lastTapIndex = null;
    } else {
      _lastTapIndex = index;
      _doubleTapTimer?.cancel();
      _doubleTapTimer = Timer(const Duration(milliseconds: 300), () {
        _lastTapIndex = null;
      });
    }
  }

  void _showHeartAnimation() {
    // Heart animation overlay
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      builder: (context) => const HeartAnimation(),
    );

    Future.delayed(const Duration(milliseconds: 800), () {
      if (context.mounted) Navigator.of(context).pop();
    });
  }

  void savePlaybackState() {
    final currentIndex = _pageController.hasClients
        ? _pageController.page?.round() ?? widget.initialIndex
        : widget.initialIndex;
    final controller = _controllers[currentIndex];
    if (controller != null && controller.value.isInitialized) {
      final playbackState = VideoPlaybackState(
        index: currentIndex,
        position: controller.value.position,
        isPlaying: controller.value.isPlaying,
      );
      ref.read(videoPlaybackStateProvider.notifier).state = playbackState;
    }
  }

  @override
  Widget build(BuildContext context) {
    final postsAsync = ref.watch(getPosts);
    final size = MediaQuery.of(context).size.width;
    final desktop = size < 1200;

    return postsAsync.when(
      data: (snapshot) {
        final posts = snapshot.docs
            .map((doc) => ShoppingFeedModel.fromMap(doc.data()))
            .toList();

        if (posts.isEmpty) {
          return const Center(child: Text('No posts found.'));
        }

        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          body: Center(
            child: SizedBox(
              width: desktop ? double.infinity : 600,
              height: double.infinity,
              child: PageView.builder(
                controller: _pageController,
                scrollDirection: Axis.vertical,
                itemCount: posts.length,
                onPageChanged: (index) => _onPageChanged(index, posts),
                itemBuilder: (context, index) {
                  final post = posts[index];
                  final controller = _controllers[index];

                  return IntegratedReelItem(
                    post: post,
                    controller: controller,
                    isActive: index == ref.watch(currentVideoIndexProvider),
                    onMuteToggle: _toggleMute,
                    onLike: () => ref
                        .read(likedPostsProvider.notifier)
                        .toggleLike(post.postId),
                    onComment: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Comments coming soon')),
                      );
                    },
                    onShare: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Share coming soon')),
                      );
                    },
                    onPlayPauseToggle: _togglePlayPause,
                  );
                },
              ),
            ),
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}

/// Integrated Reel Item with optimized video loading
class IntegratedReelItem extends ConsumerStatefulWidget {
  final ShoppingFeedModel post;
  final VideoPlayerController? controller;
  final bool isActive;
  final VoidCallback onMuteToggle;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;
  final VoidCallback onPlayPauseToggle;

  const IntegratedReelItem({
    super.key,
    required this.post,
    required this.controller,
    required this.isActive,
    required this.onMuteToggle,
    required this.onLike,
    required this.onComment,
    required this.onShare,
    required this.onPlayPauseToggle,
  });

  @override
  ConsumerState<IntegratedReelItem> createState() => _IntegratedReelItemState();
}

class _IntegratedReelItemState extends ConsumerState<IntegratedReelItem>
    with TickerProviderStateMixin {
  late AnimationController _likeAnimationController;
  late AnimationController _muteAnimationController;
  late AnimationController _playPauseAnimationController;
  late Animation<double> _likeScaleAnimation;
  late Animation<double> _muteScaleAnimation;
  late Animation<double> _playPauseScaleAnimation;

  @override
  void initState() {
    super.initState();
    _likeAnimationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _muteAnimationController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _playPauseAnimationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _likeScaleAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(
          parent: _likeAnimationController, curve: Curves.elasticOut),
    );
    _muteScaleAnimation = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(
          parent: _muteAnimationController, curve: Curves.elasticOut),
    );
    _playPauseScaleAnimation = Tween<double>(begin: 1.0, end: 1.5).animate(
      CurvedAnimation(
          parent: _playPauseAnimationController, curve: Curves.elasticOut),
    );
  }

  @override
  void dispose() {
    _likeAnimationController.dispose();
    _muteAnimationController.dispose();
    _playPauseAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLiked =
        ref.watch(likedPostsProvider.notifier).isLiked(widget.post.postId);
    final isMuted = ref.watch(isMutedProvider);
    final isPaused = ref.watch(videoPausedProvider);
    final router = ref.read(cacheState);

    return Container(
      color: Theme.of(context).colorScheme.surface,
      child: Stack(
        children: [
          // Video/Image Content with optimized loading
          GestureDetector(
              onTap: widget.onPlayPauseToggle,
              child: Stack(
                children: [
                  // Media Display (Video or Image)
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final hasVideo = widget.post.postVideo.isNotEmpty;
                      final hasImage = widget.post.postImage.isNotEmpty;

                      if (hasVideo) {
                        // Display video
                        if (widget.controller == null ||
                            !widget.controller!.value.isInitialized) {
                          return VideoLoadingIndicator(
                            thumbnailUrl:
                                hasImage ? widget.post.postImage : null,
                            videoUrl: widget.post.postVideo,
                            statusText: 'Loading optimized video...',
                            showThumbnail: true,
                            showProgress: true,
                          );
                        }

                        final videoAspectRatio =
                            widget.controller!.value.aspectRatio;
                        final width = constraints.maxWidth;
                        final height = width / videoAspectRatio;

                        return Center(
                          child: Stack(
                            children: [
                              SizedBox(
                                  width: width,
                                  height: height,
                                  child: widget.controller!.value.hasError
                                      ? Center(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(Icons.error,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .error,
                                                  size: 48),
                                              SizedBox(height: 8),
                                              Text(
                                                'Video failed to play',
                                                style: TextStyle(
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .onSurface),
                                              ),
                                            ],
                                          ),
                                        )
                                      : VideoPlayer(widget.controller!)),
                            ],
                          ),
                        );
                      } else if (hasImage) {
                        // Display image when no video
                        return _buildImageDisplay(constraints);
                      } else {
                        // No media available
                        return _buildNoMediaWidget();
                      }
                    },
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
                  if (widget.isActive && widget.controller != null)
                    Center(
                      child: AnimatedOpacity(
                        opacity: isPaused ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 300),
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surface
                                .withValues(alpha: 0.6),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.3),
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            Icons.play_arrow,
                            color: Theme.of(context).colorScheme.onSurface,
                            size: 40,
                          ),
                        ),
                      ),
                    ),
                  // Loading Indicator
                ],
              )),

          // Right Side Action Buttons
          Positioned(
            right: 16,
            bottom: 100,
            child: Column(
              children: [
                // Like Button
                _ActionButton(
                  icon: isLiked ? Icons.favorite : Icons.favorite_border,
                  color: isLiked
                      ? Theme.of(context).colorScheme.error
                      : Theme.of(context).colorScheme.onSurface,
                  onTap: () {
                    widget.onLike();
                    _likeAnimationController.forward().then((_) {
                      _likeAnimationController.reverse();
                    });
                  },
                  animation: _likeScaleAnimation,
                ),
                const SizedBox(height: 16),

                // Comment Button
                _ActionButton(
                  icon: Icons.comment,
                  onTap: widget.onComment,
                ),
                const SizedBox(height: 16),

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
                    _muteAnimationController.forward().then((_) {
                      _muteAnimationController.reverse();
                    });
                  },
                  animation: _muteScaleAnimation,
                ),
              ],
            ),
          ),

          // Bottom Content Overlay
          Positioned(
            left: 16,
            bottom: 32,
            right: 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Store Info
                InkWell(
                  onTap: () {
                    widget.controller!.pause();
                    router.chanageRandomString(
                      widget.post.userpostId,
                    );
                    router.routeSates();
                    if (context.mounted) {
                      context.push('/ProfileView');
                    }
                  },
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundImage: NetworkImage(widget.post.storeProfile),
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
                              'Follow',
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.7),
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
                    SizedBox(width: 8),
                    Text(
                      'Original Audio',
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
    );
  }

  /// Build image display widget
  Widget _buildImageDisplay(BoxConstraints constraints) {
    return Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          child: CachedNetworkImage(
            imageUrl: widget.post.postImage,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              color: Colors.grey[300],
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
            errorWidget: (context, url, error) => Container(
              color: Colors.grey[300],
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.broken_image, size: 48, color: Colors.grey),
                    SizedBox(height: 8),
                    Text('Failed to load image'),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Build no media widget
  Widget _buildNoMediaWidget() {
    return Container(
      color: Colors.grey[300],
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_not_supported, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No media available',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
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
          color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.3),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: color ?? Theme.of(context).colorScheme.onSurface,
          size: 24,
        ),
      ),
    );

    if (animation != null) {
      button = AnimatedBuilder(
        animation: animation!,
        builder: (context, child) => Transform.scale(
          scale: animation!.value,
          child: child,
        ),
        child: button,
      );
    }

    return button;
  }
}

class VideoProgressBar extends StatelessWidget {
  final VideoPlayerController controller;

  const VideoProgressBar({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, VideoPlayerValue value, child) {
        if (!value.isInitialized) return const SizedBox.shrink();

        final progress =
            value.position.inMilliseconds / value.duration.inMilliseconds;

        return Container(
          height: 3,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.white, Colors.white.withValues(alpha: 0.5)],
              stops: [progress, progress],
            ),
          ),
        );
      },
    );
  }
}

class HeartAnimation extends StatefulWidget {
  const HeartAnimation({super.key});

  @override
  State<HeartAnimation> createState() => _HeartAnimationState();
}

class _HeartAnimationState extends State<HeartAnimation>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.0, end: 1.5).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );

    _opacityAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Opacity(
              opacity: _opacityAnimation.value,
              child: const Icon(
                Icons.favorite,
                color: Colors.red,
                size: 100,
              ),
            ),
          );
        },
      ),
    );
  }
}
