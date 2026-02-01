import 'dart:async';
import 'dart:ui' as ui;

import 'package:Myagoraz/Widgets/card.dart';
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
import '../../../Widgets/spacing.dart';

final videoPlaybackStateProvider =
    StateProvider<VideoPlaybackState?>((ref) => null);

class VideoPlaybackState {
  final int index;
  final Duration position;
  final bool isPlaying;
  VideoPlaybackState(
      {required this.index, required this.position, required this.isPlaying});
}

/// Enhanced FeedPost with optimized video loading
class EnhancedFeedPost extends ConsumerStatefulWidget {
  final ShoppingFeedModel post;
  final List<ShoppingFeedModel> allPosts;
  final int currentIndex;
  const EnhancedFeedPost(
      {super.key,
      required this.post,
      required this.allPosts,
      required this.currentIndex});

  @override
  ConsumerState<EnhancedFeedPost> createState() => _EnhancedFeedPostState();
}

class _EnhancedFeedPostState extends ConsumerState<EnhancedFeedPost>
    with TickerProviderStateMixin {
  VideoPlayerController? _videoController;
  bool _isVideoVisible = false;
  bool _isHovered = false;
  bool _showHeart = false;
  String? _videoError;

  // Animation for full-screen indicator
  late AnimationController _indicatorAnimationController;
  late Animation<double> _indicatorAnimation;

  @override
  void initState() {
    super.initState();
    // Video initialization is now handled by OptimizedVideoPlayer

    // Initialize animation for full-screen indicator
    _indicatorAnimationController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    );
    _indicatorAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _indicatorAnimationController,
      curve: Curves.easeInOut,
    ));

    // Start pulsing animation
    _indicatorAnimationController.repeat(reverse: true);
  }

  @override
  void dispose() {
    // Controller disposal is handled by OptimizedVideoPlayer
    _indicatorAnimationController.dispose();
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
    if (context.mounted) setState(() => _showHeart = true);
    Future.delayed(const Duration(milliseconds: 800), () {
      if (context.mounted) setState(() => _showHeart = false);
    });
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
    final router = ref.read(cacheState);
    final size = MediaQuery.of(context).size;
    final isOnline = ref.watch(video_providers.isOnlineProvider);
    final networkQuality = ref.watch(video_providers.networkQualityProvider);

    // Enhanced mobile network detection
    final mobileNetworkHelper = MobileNetworkHelper();
    final isMobileOnline = mobileNetworkHelper.isOnline;
    final effectiveIsOnline = isOnline || isMobileOnline;

    // Handle offline state with proper fallback
    if (!effectiveIsOnline) {
      return _buildOfflineWidget(size);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // Calculate responsive padding based on screen size
        final screenWidth = constraints.maxWidth;
        final isSmallScreen = screenWidth < 600;
        final isMediumScreen = screenWidth >= 600 && screenWidth < 1200;
        final isLargeScreen = screenWidth >= 1200;

        // Responsive padding
        final horizontalPadding = isSmallScreen
            ? 4.0
            : isMediumScreen
                ? 8.0
                : 12.0;
        final verticalPadding = isSmallScreen ? 20.0 : 30.0;

        return MouseRegion(
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: AnimatedScale(
            scale: _isHovered ? 1.01 : 1.0,
            duration: AppDuration.standard,
            curve: AppCurves.stateChange,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: verticalPadding,
              ),
              child: CloudCard(
                height: size.height * 0.9,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Network Status Indicator (for debugging)
                    if (kDebugMode)
                      Container(
                        padding: const EdgeInsets.all(8),
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: isOnline
                              ? Colors.green.shade100
                              : Colors.red.shade100,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isOnline ? Icons.wifi : Icons.wifi_off,
                              color: isOnline ? Colors.green : Colors.red,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              isOnline ? networkQuality : 'Offline',
                              style: TextStyle(
                                color: isOnline
                                    ? Colors.green.shade800
                                    : Colors.red.shade800,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Store Info Header - Responsive
                    Padding(
                      padding: EdgeInsets.all(isSmallScreen ? 8 : 12),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: isSmallScreen ? 16 : 18,
                            backgroundImage: NetworkImage(
                              widget.post.storeProfile,
                              headers: kIsWeb
                                  ? null
                                  : {'Cache-Control': 'max-age=3600'},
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
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: isSmallScreen ? 14 : 16,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  maxLines: 1,
                                ),
                                Text(
                                  DateFormat('MMM d, y').format(DateTime.now()),
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: isSmallScreen ? 10 : 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Network Quality Indicator
                          // Container(
                          // padding:
                          // const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          // decoration: BoxDecoration(
                          // color: _getNetworkQualityColor(networkQuality),
                          // borderRadius: BorderRadius.circular(12),
                          // ),
                          // child: Text(
                          // networkQuality.toUpperCase(),
                          // style: const TextStyle(
                          // color: Colors.white,
                          // fontSize: 10,
                          // fontWeight: FontWeight.bold,
                          // ),
                          // ),
                          // ),
                        ],
                      ),
                    ),

                    // Media Content (Video or Image) - Responsive
                    if (widget.post.postVideo.isNotEmpty)
                      // Video Content
                      Flexible(
                        child: Center(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: VisibilityDetector(
                              key: Key('video_${widget.post.postId}'),
                              onVisibilityChanged: _onVisibilityChanged,
                              child: GestureDetector(
                                onDoubleTap: _onDoubleTapLike,
                                onTap: _navigateToReelScreen,
                                child: Stack(
                                  children: [
                                    // Robust Video Player
                                    RobustVideoPlayer(
                                      videoUrl: widget.post.postVideo,
                                      postId: widget.post.postId,
                                      autoPlay: _isVideoVisible,
                                      looping: true,
                                      showControls: false,
                                      loadingWidget: VideoLoadingIndicator(
                                        thumbnailUrl:
                                            widget.post.postImage.isNotEmpty
                                                ? widget.post.postImage
                                                : null,
                                        videoUrl: widget.post.postVideo,
                                        //  statusText: 'Loading optimized video...',
                                        showThumbnail: true,
                                        showProgress: true,
                                      ),
                                      errorWidget: Container(
                                        height: size.height * 0.8,
                                        color: Colors.grey[900],
                                        child: Center(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons.error_outline,
                                                color: Colors.white,
                                                size: 48,
                                              ),
                                              const SizedBox(height: 16),
                                              Text(
                                                'Video failed to load',
                                                style: TextStyle(
                                                    color: Colors.white),
                                              ),
                                              const SizedBox(height: 8),
                                              Text(
                                                _videoError ?? 'Unknown error',
                                                style: TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: 12),
                                              ),
                                              const SizedBox(height: 16),
                                              ElevatedButton(
                                                onPressed: () {
                                                  setState(() {
                                                    _videoError = null;
                                                  });
                                                },
                                                child: const Text('Retry'),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      onControllerReady: (controller) {
                                        _videoController = controller;
                                      },
                                      onError: (error) {
                                        setState(() {
                                          _videoError = error;
                                        });
                                      },
                                    ),

                                    // Heart Animation Overlay
                                    if (_showHeart)
                                      Center(
                                        child: Lottie.asset(
                                          'assets/heart_animation.json', // Add your heart animation
                                          width: 100,
                                          height: 100,
                                        ),
                                      ),

                                    // Full-screen navigation overlay
                                    Positioned(
                                      top: 10,
                                      left: 16,
                                      child: (_isVideoVisible &&
                                              _videoController != null)
                                          ? AnimatedBuilder(
                                              animation: _indicatorAnimation,
                                              builder: (context, child) {
                                                return Transform.scale(
                                                  scale:
                                                      _indicatorAnimation.value,
                                                  child: Container(
                                                    padding:
                                                        const EdgeInsets.all(
                                                            12),
                                                    decoration: BoxDecoration(
                                                      color: Colors.black
                                                          .withOpacity(0.6),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              20),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          Icons.fullscreen,
                                                          color: Colors.white,
                                                          size: 16,
                                                        ),
                                                        const SizedBox(
                                                            width: 4),
                                                        Text(
                                                          'Tap for full screen',
                                                          style: TextStyle(
                                                            color: Colors.white,
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                );
                                              },
                                            )
                                          : const SizedBox.shrink(),
                                    ),

                                    // Video Controls Overlay - Responsive
                                    Positioned(
                                      bottom: isSmallScreen ? 8 : 16,
                                      right: isSmallScreen ? 8 : 16,
                                      child: (_isVideoVisible &&
                                              _videoController != null)
                                          ? Container(
                                              padding: EdgeInsets.all(
                                                  isSmallScreen ? 6 : 8),
                                              decoration: BoxDecoration(
                                                color: Colors.black
                                                    .withOpacity(0.5),
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        isSmallScreen
                                                            ? 16
                                                            : 20),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  IconButton(
                                                    onPressed: () {
                                                      if (_videoController !=
                                                          null) {
                                                        if (_videoController!
                                                            .value.isPlaying) {
                                                          _videoController!
                                                              .pause();
                                                        } else {
                                                          _videoController!
                                                              .play();
                                                        }
                                                      }
                                                    },
                                                    icon: Icon(
                                                      _videoController?.value
                                                                  .isPlaying ==
                                                              true
                                                          ? Icons.pause
                                                          : Icons.play_arrow,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                  IconButton(
                                                    onPressed: () {
                                                      // Toggle mute
                                                      final isMuted = ref.read(
                                                          video_providers
                                                              .isMutedProvider);
                                                      ref
                                                          .read(video_providers
                                                              .isMutedProvider
                                                              .notifier)
                                                          .state = !isMuted;
                                                      _videoController
                                                          ?.setVolume(isMuted
                                                              ? 1.0
                                                              : 0.0);
                                                    },
                                                    icon: Icon(
                                                      ref.watch(video_providers
                                                              .isMutedProvider)
                                                          ? Icons.volume_off
                                                          : Icons.volume_up,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            )
                                          : const SizedBox.shrink(),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                    if (widget.post.postImage.isNotEmpty)
                      // Image Content - Responsive
                      Flexible(
                        child: GestureDetector(
                          onDoubleTap: _onDoubleTapLike,
                          onTap: _navigateToImageFullScreen,
                          child: Stack(
                            children: [
                              // Optimized Image Display
                              Center(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(
                                    widget.post.postImage,
                                    fit: BoxFit.fill,
                                    headers: kIsWeb
                                        ? null
                                        : {'Cache-Control': 'max-age=3600'},
                                    loadingBuilder:
                                        (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return Container(
                                        color: Colors.grey[200],
                                        child: Center(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              CircularProgressIndicator(
                                                value: loadingProgress
                                                            .expectedTotalBytes !=
                                                        null
                                                    ? loadingProgress
                                                            .cumulativeBytesLoaded /
                                                        loadingProgress
                                                            .expectedTotalBytes!
                                                    : null,
                                              ),
                                              const SizedBox(height: 16),
                                              Text(
                                                'Loading image...',
                                                style: TextStyle(
                                                  color: Colors.grey[600],
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                    errorBuilder: (context, error, stackTrace) {
                                      return Container(
                                        color: Colors.grey[200],
                                        child: Center(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons.broken_image,
                                                size: 48,
                                                color: Colors.grey[400],
                                              ),
                                              const SizedBox(height: 16),
                                              const Text(
                                                'Failed to load image',
                                                style: TextStyle(
                                                  color: Colors.grey,
                                                  fontSize: 14,
                                                ),
                                              ),
                                              const SizedBox(height: 8),
                                              ElevatedButton(
                                                onPressed: () {
                                                  setState(() {
                                                    // Trigger rebuild to retry loading
                                                  });
                                                },
                                                child: const Text('Retry'),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),

                              // Heart Animation Overlay
                              if (_showHeart)
                                Center(
                                  child: Lottie.asset(
                                    'assets/heart_animation.json',
                                    width: 100,
                                    height: 100,
                                  ),
                                ),

                              // Full-screen indicator for images
                              Positioned(
                                top: 10,
                                left: 16,
                                child: AnimatedBuilder(
                                  animation: _indicatorAnimation,
                                  builder: (context, child) {
                                    return Transform.scale(
                                      scale: _indicatorAnimation.value,
                                      child: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.6),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.zoom_in,
                                              color: Colors.white,
                                              size: 16,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Tap to view full size',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Post Content - Responsive
                    Padding(
                      padding: EdgeInsets.all(isSmallScreen ? 8 : 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Post Caption - Responsive text
                          Text(
                            widget.post.postContent,
                            style: TextStyle(
                              fontSize: isSmallScreen ? 13 : 14,
                              height: isSmallScreen ? 1.3 : 1.4,
                            ),
                            maxLines: isSmallScreen ? 2 : 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 12),

                          // Post Stats - Responsive layout
                          LayoutBuilder(
                            builder: (context, constraints) {
                              return constraints.maxWidth < 300
                                  ? Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // Stats row
                                        Row(
                                          children: [
                                            Icon(Icons.favorite_border_rounded,
                                                size: 18,
                                                color: Colors.grey[600]),
                                            const SizedBox(width: 6),
                                            Text('0',
                                                style: TextStyle(
                                                    color: Colors.grey[600],
                                                    fontSize: 12)),
                                            const SizedBox(width: 12),
                                            Icon(Icons.comment_outlined,
                                                size: 18,
                                                color: Colors.grey[600]),
                                            const SizedBox(width: 6),
                                            Text('0',
                                                style: TextStyle(
                                                    color: Colors.grey[600],
                                                    fontSize: 12)),
                                            const SizedBox(width: 12),
                                            Icon(Icons.share_rounded,
                                                size: 18,
                                                color: Colors.grey[600]),
                                          ],
                                        ),
                                        // Debug indicator on new line for small screens
                                        if (kDebugMode) ...[
                                          const SizedBox(height: 8),
                                          Consumer(
                                            builder: (context, ref, child) {
                                              final cacheStats = ref.watch(
                                                  video_providers
                                                      .videoCacheStatsProvider);
                                              return cacheStats.when(
                                                data: (stats) => Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 6,
                                                      vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: Colors.blue.shade100,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                  child: Text(
                                                    'C: ${stats['files'] ?? 0}',
                                                    style: TextStyle(
                                                      color:
                                                          Colors.blue.shade800,
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                                loading: () =>
                                                    const SizedBox.shrink(),
                                                error: (_, __) =>
                                                    const SizedBox.shrink(),
                                              );
                                            },
                                          ),
                                        ],
                                      ],
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        // Left side stats
                                        Flexible(
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                  Icons.favorite_border_rounded,
                                                  size: 20,
                                                  color: Colors.grey[600]),
                                              const SizedBox(width: 8),
                                              Text('0',
                                                  style: TextStyle(
                                                      color: Colors.grey[600])),
                                              const SizedBox(width: 16),
                                              Icon(Icons.comment_outlined,
                                                  size: 20,
                                                  color: Colors.grey[600]),
                                              const SizedBox(width: 8),
                                              Text('0',
                                                  style: TextStyle(
                                                      color: Colors.grey[600])),
                                              const SizedBox(width: 16),
                                              Icon(Icons.share_rounded,
                                                  size: 20,
                                                  color: Colors.grey[600]),
                                            ],
                                          ),
                                        ),
                                        // Right side - Cache Status Indicator (for debugging)
                                        if (kDebugMode)
                                          Flexible(
                                            child: Consumer(
                                              builder: (context, ref, child) {
                                                final cacheStats = ref.watch(
                                                    video_providers
                                                        .videoCacheStatsProvider);
                                                return cacheStats.when(
                                                  data: (stats) => Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 6,
                                                        vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color:
                                                          Colors.blue.shade100,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              8),
                                                    ),
                                                    child: Text(
                                                      'C: ${stats['files'] ?? 0}',
                                                      style: TextStyle(
                                                        color: Colors
                                                            .blue.shade800,
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                  loading: () =>
                                                      const SizedBox.shrink(),
                                                  error: (_, __) =>
                                                      const SizedBox.shrink(),
                                                );
                                              },
                                            ),
                                          ),
                                      ],
                                    );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Calculate responsive media height based on screen size
  double _calculateMediaHeight(
      Size size, bool isSmallScreen, bool isMediumScreen, bool isLargeScreen) {
    if (isSmallScreen) {
      // Small screens: use more height for better visibility
      return size.height * 0.6;
    } else if (isMediumScreen) {
      // Medium screens: balanced height
      return size.height * 0.6;
    } else {
      // Large screens: optimized height
      return size.height * 0.6;
    }
  }

  /// Build offline widget for when network is unavailable
  Widget _buildOfflineWidget(Size size) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isSmallScreen = screenWidth < 600;
        final horizontalPadding = isSmallScreen ? 4.0 : 8.0;

        return Padding(
          padding:
              EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 8),
          child: CloudCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Offline indicator
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.wifi_off, color: Colors.red.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'You are offline. Some features may be unavailable.',
                          style: TextStyle(
                            color: Colors.red.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Store info (cached)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundImage: NetworkImage(
                          widget.post.storeProfile,
                          headers:
                              kIsWeb ? null : {'Cache-Control': 'max-age=3600'},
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
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: isSmallScreen ? 14 : 16,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                            Text(
                              'Offline Mode',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Content placeholder
                Container(
                  width: double.infinity,
                  height: size.height * 0.4,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.signal_wifi_off,
                          size: 48,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Content unavailable offline',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Connect to the internet to view this content',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Post content (cached)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.post.postContent,
                        style: const TextStyle(fontSize: 14),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 12),

                      // Retry button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            // Trigger network check
                            ref.invalidate(video_providers.isOnlineProvider);
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry Connection'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Color _getNetworkQualityColor(String quality) {
    switch (quality.toLowerCase()) {
      case 'excellent':
        return Colors.green;
      case 'good':
        return Colors.blue;
      case 'poor':
        return Colors.orange;
      default:
        return Colors.grey;
    }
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

  // Services
  late VideoPrefetchService prefetchService;
  late NetworkHandlingService networkService;
  late CDNIntegrationService cdnService;
  late VideoCacheService cacheService;
  late OptimizedVideoControllerManager controllerManager;
  late EnhancedVideoPreloader videoPreloader;
  late VideoStateSyncService stateSyncService;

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

    // Defer provider-dependent initialization to after the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        initializeServices();
        startPrefetching();
        setupKeyboardNavigation();
      }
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
    prefetchService = VideoPrefetchService();
    networkService = NetworkHandlingService();
    cdnService = CDNIntegrationService();
    cacheService = VideoCacheService();
    controllerManager = OptimizedVideoControllerManager();
    videoPreloader = EnhancedVideoPreloader();
    stateSyncService = VideoStateSyncService();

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

    // Initialize video controller after the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        initializeInitialVideo();
      }
    });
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
        try {
          controller.dispose();
        } catch (_) {}
        return;
      }

      // Register with network service
      networkService.registerController('video_$index', controller);

      // Register with state sync service
      stateSyncService.registerController('video_$index', controller);

      // Add controller to map
      controllers[index] = controller;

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
      // Clean up failed controller
      controllers[index]?.dispose();
      controllers[index] = null;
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

      // Remove listener safely
      final listener = controllerListeners[index];
      if (listener != null && controller.value.isInitialized) {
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

      // Dispose controller safely
      try {
        controller.dispose();
      } catch (e) {
        // Error disposing controller: $e
      } finally {
        controllers[index] = null;
      }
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
    // Dispose all controllers safely
    controllers.forEach((index, controller) {
      if (controller != null) {
        try {
          final listener = controllerListeners[index];
          if (listener != null) {
            controller.removeListener(listener);
          }
          controller.dispose();
        } catch (e) {
          // Force cleanup even if disposal fails
        } finally {
          controllers[index] = null;
        }
      }
    });

    // Clear all maps and collections
    controllers.clear();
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

    // Dispose optimized services
    try {
      controllerManager.dispose();
    } catch (_) {}
    try {
      videoPreloader.dispose();
    } catch (_) {}
    try {
      stateSyncService.dispose();
    } catch (_) {}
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
            width: desktop ? MediaQuery.of(context).size.width : 600,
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
                      onLike: () {
                        // Handle like functionality
                        // Liked post: ${post.postId}
                      },
                      onComment: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(
                                  ref.l((l) => l.commentsComingSoon) ??
                                      'Comments coming soon')),
                        );
                      },
                      onShare: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(ref.l((l) => l.shareComingSoon) ??
                                  'Share coming soon')),
                        );
                      },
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
    return Positioned(
      top: 20,
      left: 20,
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
                'You are offline',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Connect to the internet to view videos',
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
                label: const Text('Retry Connection'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 12,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'Back to Feed',
                  style: TextStyle(color: Colors.white70),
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
  final VoidCallback onComment;
  final VoidCallback onShare;
  final VoidCallback onPlayPauseToggle;

  const EnhancedReelItem({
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

  bool isLiked = false; // Local like state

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

    return Container(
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
                    statusText: 'Loading optimized video...',
                    showThumbnail: true,
                    showProgress: true,
                  );
                }

                final videoAspectRatio = widget.controller!.value.aspectRatio;
                final width = constraints.maxWidth;
                final height = videoAspectRatio > 0
                    ? (width / videoAspectRatio)
                        .clamp(0.0, constraints.maxHeight)
                    : constraints.maxHeight;

                return Center(
                  child: SizedBox(
                    width: width,
                    height: height,
                    child: widget.controller!.value.hasError
                        ? buildErrorWidget()
                        : kIsWeb
                            ? VideoPlayer(widget.controller!)
                            : buildAndroidOptimizedVideoPlayer(),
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
                  )
                : const SizedBox.shrink(),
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
                  color: isLiked
                      ? Theme.of(context).colorScheme.error
                      : Theme.of(context).colorScheme.onSurface,
                  onTap: () {
                    setState(() {
                      isLiked = !isLiked;
                    });
                    widget.onLike();
                    likeAnimationController.forward().then((_) {
                      likeAnimationController.reverse();
                    });
                  },
                  animation: likeScaleAnimation,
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
                    widget.controller?.pause();
                    router.chanageRandomString(widget.post.userpostId);
                    router.routeSates();
                    if (context.mounted) {
                      context.push('/ProfileView');
                    }
                  },
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundImage: NetworkImage(
                          widget.post.storeProfile,
                          headers:
                              kIsWeb ? null : {'Cache-Control': 'max-age=3600'},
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
                    const SizedBox(width: 8),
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

  Widget buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error,
              color: Theme.of(context).colorScheme.error, size: 48),
          const SizedBox(height: 8),
          Text(
            'Video failed to play',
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

/// Full-screen image viewer with zoom and pan capabilities
class ImageFullScreenViewer extends StatefulWidget {
  final String imageUrl;
  final ShoppingFeedModel post;

  const ImageFullScreenViewer({
    super.key,
    required this.imageUrl,
    required this.post,
  });

  @override
  State<ImageFullScreenViewer> createState() => _ImageFullScreenViewerState();
}

class _ImageFullScreenViewerState extends State<ImageFullScreenViewer> {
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
                          const Text(
                            'Loading image...',
                            style: TextStyle(color: Colors.white),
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
                          const Text(
                            'Failed to load image',
                            style: TextStyle(color: Colors.white),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              setState(() {});
                            },
                            child: const Text('Retry'),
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
                    IconButton(
                      onPressed: () {
                        // Like functionality
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(
                                  LocalizationHelper.getStringForLanguage(
                                      ui.PlatformDispatcher.instance.locale
                                          .languageCode,
                                      (l) => l.liked))),
                        );
                      },
                      icon: const Icon(
                        Icons.favorite_border,
                        color: Colors.white,
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        // Comment functionality
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(
                                  LocalizationHelper.getStringForLanguage(
                                      ui.PlatformDispatcher.instance.locale
                                          .languageCode,
                                      (l) => l.commentsComingSoon))),
                        );
                      },
                      icon: const Icon(
                        Icons.comment_outlined,
                        color: Colors.white,
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        // Share functionality
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(
                                  LocalizationHelper.getStringForLanguage(
                                      ui.PlatformDispatcher.instance.locale
                                          .languageCode,
                                      (l) => l.shareComingSoon))),
                        );
                      },
                      icon: const Icon(
                        Icons.share,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () {
                        // More options
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text(
                                  LocalizationHelper.getStringForLanguage(
                                      ui.PlatformDispatcher.instance.locale
                                          .languageCode,
                                      (l) => l.moreOptionsComingSoon))),
                        );
                      },
                      icon: const Icon(
                        Icons.more_vert,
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
