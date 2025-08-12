import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import '../../helpers/app_logger.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../../Models/shopping_feed_model.dart';
import '../../../helpers/streams_providers.dart';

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

class ReelsFeedScreen extends ConsumerStatefulWidget {
  const ReelsFeedScreen({super.key});

  @override
  ConsumerState<ReelsFeedScreen> createState() => _ReelsFeedScreenState();
}

class _ReelsFeedScreenState extends ConsumerState<ReelsFeedScreen> {
  final PageController _pageController = PageController();
  final Map<int, VideoPlayerController> _controllers = {};
  final Map<int, StreamSubscription> _positionSubscriptions = {};
  Timer? _doubleTapTimer;
  int? _lastTapIndex;

  @override
  void dispose() {
    _controllers.forEach((_, c) => c.dispose());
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
      if (controller.value.isPlaying) {
        controller.pause();
      }
    });

    // Preload current, previous, and next
    for (int i = 0; i < posts.length; i++) {
      if ((i - index).abs() <= 1 && posts[i].postVideo.isNotEmpty) {
        _initController(i, posts[i].postVideo);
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

  Future<void> _initController(int index, String url) async {
    if (_controllers[index] != null) return;

    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    await controller.initialize();
    controller.setLooping(true);

    // Set volume based on mute state
    final isMuted = ref.read(isMutedProvider);
    controller.setVolume(isMuted ? 0.0 : 1.0);

    _controllers[index] = controller;

    // Listen to position changes for progress bar and color extraction
    controller.addListener(() {
      if (context.mounted) {
        setState(() {});
        // Extract dominant color periodically
        if (controller.value.isPlaying &&
            controller.value.position.inSeconds % 2 == 0) {
          _extractDominantColor(controller);
        }
      }
    });

    // Play if this is the current video
    if (index == ref.read(currentVideoIndexProvider)) {
      controller.play();
    }

    setState(() {});
  }

  Future<void> _extractDominantColor(VideoPlayerController controller) async {
    try {
      // Extract dominant color from the current video frame
      // Since copyFrame is not available, we'll use a simpler approach
      // by sampling colors from the video's current state
      final color = await _getDominantColorFromVideo(controller);
      if (color != null) {
        ref.read(dominantColorProvider.notifier).state = color;
      }
    } catch (e) {
      // Fallback to a default color if extraction fails
      ref.read(dominantColorProvider.notifier).state =
          Colors.black.withValues(alpha: 0.3);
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

  Future<Color?> _getDominantColorFromImage(ui.Image image) async {
    try {
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return null;

      final bytes = byteData.buffer.asUint8List();

      // Simple color extraction: sample pixels from the center area
      final width = image.width;
      final height = image.height;
      final centerX = width ~/ 2;
      final centerY = height ~/ 2;

      // Sample a 10x10 area from the center
      const sampleSize = 10;
      int totalR = 0, totalG = 0, totalB = 0;
      int sampleCount = 0;

      for (int x = centerX - sampleSize ~/ 2;
          x < centerX + sampleSize ~/ 2;
          x++) {
        for (int y = centerY - sampleSize ~/ 2;
            y < centerY + sampleSize ~/ 2;
            y++) {
          if (x >= 0 && x < width && y >= 0 && y < height) {
            final pixel = await _getPixelColor(image, x, y);
            if (pixel != null) {
              totalR += pixel.red;
              totalG += pixel.green;
              totalB += pixel.blue;
              sampleCount++;
            }
          }
        }
      }

      if (sampleCount > 0) {
        final avgR = totalR ~/ sampleCount;
        final avgG = totalG ~/ sampleCount;
        final avgB = totalB ~/ sampleCount;
        return Color.fromARGB(255, avgR, avgG, avgB);
      }
    } catch (e) {
      AppLogger.debug('Error extracting dominant color: $e');
    }
    return null;
  }

  Future<Color?> _getPixelColor(ui.Image image, int x, int y) async {
    try {
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (byteData == null) return null;

      final bytes = byteData.buffer.asUint8List();
      final pixelIndex = (y * image.width + x) * 4;

      if (pixelIndex + 3 < bytes.length) {
        final r = bytes[pixelIndex];
        final g = bytes[pixelIndex + 1];
        final b = bytes[pixelIndex + 2];
        return Color.fromARGB(255, r, g, b);
      }
    } catch (e) {
      AppLogger.debug('Error getting pixel color: $e');
    }
    return null;
  }

  void _disposeController(int index) {
    if (_positionSubscriptions[index] != null) {
      _positionSubscriptions[index]!.cancel();
      _positionSubscriptions.remove(index);
    }

    if (_controllers[index] != null) {
      _controllers[index]!.dispose();
      _controllers.remove(index);
    }
  }

  void _toggleMute() {
    final isMuted = ref.read(isMutedProvider);
    ref.read(isMutedProvider.notifier).state = !isMuted;

    _controllers.forEach((_, controller) {
      controller.setVolume(!isMuted ? 0.0 : 1.0);
    });
  }

  void _togglePlayPause() {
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

  @override
  Widget build(BuildContext context) {
    final postsAsync = ref.watch(getPosts);

    return postsAsync.when(
      data: (snapshot) {
        final posts = snapshot.docs
            .map((doc) => ShoppingFeedModel.fromMap(doc.data()))
            .toList();

        if (posts.isEmpty) {
          return const Center(child: Text('No posts found.'));
        }

        return PageView.builder(
          controller: _pageController,
          scrollDirection: Axis.vertical,
          itemCount: posts.length,
          onPageChanged: (index) => _onPageChanged(index, posts),
          itemBuilder: (context, index) {
            final post = posts[index];
            final controller = _controllers[index];

            return ReelItem(
              post: post,
              controller: controller,
              isActive: index == ref.watch(currentVideoIndexProvider),
              onTap: _togglePlayPause,
              onDoubleTap: () => _handleDoubleTap(index, post),
              onMuteToggle: _toggleMute,
              onLike: () =>
                  ref.read(likedPostsProvider.notifier).toggleLike(post.postId),
              onComment: () {
                // TODO: Implement comment functionality
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Comment feature coming soon!')),
                );
              },
              onShare: () {
                // TODO: Implement share functionality
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Share feature coming soon!')),
                );
              },
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }
}

class ReelItem extends ConsumerStatefulWidget {
  final ShoppingFeedModel post;
  final VideoPlayerController? controller;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback onDoubleTap;
  final VoidCallback onMuteToggle;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;

  const ReelItem({
    super.key,
    required this.post,
    required this.controller,
    required this.isActive,
    required this.onTap,
    required this.onDoubleTap,
    required this.onMuteToggle,
    required this.onLike,
    required this.onComment,
    required this.onShare,
  });

  @override
  ConsumerState<ReelItem> createState() => _ReelItemState();
}

class _ReelItemState extends ConsumerState<ReelItem>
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
    final dominantColor = ref.watch(dominantColorProvider);

    return Container(
      color: Colors.black,
      child: Stack(
        children: [
          // Video/Image Content
          GestureDetector(
            onTap: widget.onTap,
            onDoubleTap: widget.onDoubleTap,
            child: SizedBox.expand(
              child: widget.post.postVideo.isNotEmpty &&
                      widget.controller != null &&
                      widget.controller!.value.isInitialized
                  ? Stack(
                      children: [
                        // Video Player
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final videoAspectRatio =
                                widget.controller!.value.aspectRatio;
                            final width = constraints.maxWidth;
                            final height = width / videoAspectRatio;

                            final isLoading =
                                (!widget.controller!.value.isInitialized ||
                                        widget.controller!.value.isBuffering) &&
                                    !widget.controller!.value.hasError;

                            return Center(
                              child: Stack(
                                children: [
                                  SizedBox(
                                    width: width,
                                    height: height,
                                    child: widget.controller!.value.hasError
                                        ? const Center(
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(Icons.error,
                                                    color: Colors.red,
                                                    size: 48),
                                                SizedBox(height: 8),
                                                Text(
                                                  'Video failed to play',
                                                  style: TextStyle(
                                                      color: Colors.white),
                                                ),
                                              ],
                                            ),
                                          )
                                        : (widget
                                                .controller!.value.isInitialized
                                            ? VideoPlayer(widget.controller!)
                                            : const SizedBox.shrink()),
                                  ),
                                  if (isLoading)
                                    Container(
                                      width: width,
                                      height: height,
                                      color: Colors.black.withValues(alpha: 0.35),
                                      child: const Center(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            CircularProgressIndicator(
                                                color: Colors.blue),
                                            SizedBox(height: 16),
                                            Text(
                                              'Loading video...',
                                              style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 16),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                        // Progress Bar
                        if (widget.isActive && widget.controller != null)
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            child: VideoProgressBar(
                                controller: widget.controller!),
                          ),
                        // Play/Pause Overlay
                        if (widget.isActive && widget.controller != null)
                          Center(
                            child: AnimatedOpacity(
                              opacity: isPaused ? 1.0 : 0.0,
                              duration: const Duration(milliseconds: 300),
                              child: GestureDetector(
                                onTap: widget.onTap,
                                child: Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.6),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white.withValues(alpha: 0.3),
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.play_arrow,
                                    color: Colors.white,
                                    size: 40,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        // Loading Indicator
                        if (widget.controller != null &&
                            !widget.controller!.value.isInitialized)
                          const Center(
                            child:
                                CircularProgressIndicator(color: Colors.white),
                          ),
                      ],
                    )
                  : // Fallback to image
                  Image.network(
                      widget.post.postImage,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Center(
                          child: Icon(Icons.broken_image, color: Colors.white)),
                    ),
            ),
          ),

          // Right Side Action Buttons
          Positioned(
            right: 16,
            bottom: 100,
            child: Column(
              children: [
                // Like Button
                _ActionButton(
                  icon: isLiked ? Icons.favorite : Icons.favorite_border,
                  color: isLiked ? Colors.red : Colors.white,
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
                Row(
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
                          const Text(
                            'Follow',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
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
                const Row(
                  children: [
                    Icon(Icons.music_note, color: Colors.white, size: 16),
                    SizedBox(width: 8),
                    Text(
                      'Original Audio',
                      style: TextStyle(color: Colors.white, fontSize: 12),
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
}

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
          color: Colors.black.withValues(alpha: 0.3),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: color ?? Colors.white,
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








