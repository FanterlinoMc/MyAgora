import 'dart:async';
import 'dart:collection';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:chewie/chewie.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../../helpers/app_logger.dart';

// =============================================================================
// LIGHTWEIGHT REELS VIDEO PLAYER ARCHITECTURE
// =============================================================================

/// Lightweight, high-performance Reels-style vertical video player
/// Optimized for data usage and memory efficiency
class VideoReelsPlayer extends ConsumerStatefulWidget {
  final List<DocumentSnapshot> posts;
  final int initialIndex;
  final bool enableAutoPlay;
  final bool enableLooping;
  final bool enablePreloading;

  const VideoReelsPlayer({
    super.key,
    required this.posts,
    this.initialIndex = 0,
    this.enableAutoPlay = true,
    this.enableLooping = true,
    this.enablePreloading = true,
  });

  @override
  ConsumerState<VideoReelsPlayer> createState() => _VideoReelsPlayerState();
}

class _VideoReelsPlayerState extends ConsumerState<VideoReelsPlayer>
    with WidgetsBindingObserver, AutomaticKeepAliveClientMixin {
  PageController? _pageController;
  int _currentIndex = 0;
  bool _isLoading = true;
  bool _isPlaying = false;
  bool _showControls = true;
  String? _error;

  // Memory-efficient controller management
  final Map<int, VideoControllerWrapper> _activeControllers = {};
  final Queue<int> _controllerQueue = Queue<int>();
  static const int _maxActiveControllers = 2; // Only current + next
  static const Duration _controllerTimeout = Duration(minutes: 1);

  // UI state
  Timer? _controlsTimer;
  Timer? _cleanupTimer;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializePlayer();
    _startCleanupTimer();
  }

  void _initializePlayer() {
    _currentIndex = widget.initialIndex.clamp(0, widget.posts.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
    _loadCurrentVideo();
    if (widget.enablePreloading) {
      _preloadNextVideo();
    }
  }

  void _startCleanupTimer() {
    _cleanupTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      _cleanupInactiveControllers();
    });
  }

  void _cleanupInactiveControllers() {
    final now = DateTime.now();
    final keysToRemove = <int>[];

    for (final entry in _activeControllers.entries) {
      final wrapper = entry.value;
      if (now.difference(wrapper.lastAccess) > _controllerTimeout) {
        keysToRemove.add(entry.key);
      }
    }

    for (final key in keysToRemove) {
      final wrapper = _activeControllers.remove(key);
      wrapper?.dispose();
      _controllerQueue.remove(key);
    }
  }

  Future<void> _loadCurrentVideo() async {
    if (_currentIndex >= widget.posts.length) return;

    final post = widget.posts[_currentIndex];
    final postData = post.data() as Map<String, dynamic>?;
    final videoUrl = postData?['postVideo'] as String?;

    if (videoUrl == null || videoUrl.isEmpty) {
      setState(() {
        _error = 'Video not available';
        _isLoading = false;
      });
      return;
    }

    try {
      final controllerWrapper =
          await _getControllerWrapper(_currentIndex, videoUrl);

      if (controllerWrapper.isValid) {
        setState(() {
          _isLoading = false;
          _error = null;
        });

        if (widget.enableAutoPlay) {
          await controllerWrapper.play();
          setState(() {
            _isPlaying = true;
          });
        }

        _showControlsTemporarily();
      } else {
        setState(() {
          _error = 'Failed to initialize video';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error loading video: $e';
        _isLoading = false;
      });
    }
  }

  Future<VideoControllerWrapper> _getControllerWrapper(
      int index, String videoUrl) async {
    // Check if controller already exists
    if (_activeControllers.containsKey(index)) {
      final wrapper = _activeControllers[index]!;
      if (wrapper.isValid) {
        wrapper.updateAccess();
        return wrapper;
      } else {
        // Remove invalid wrapper
        _activeControllers.remove(index);
        _controllerQueue.remove(index);
      }
    }

    // Create new controller with timeout
    final wrapper = VideoControllerWrapper(
      videoUrl: videoUrl,
      postId: widget.posts[index].id,
      enableLooping: widget.enableLooping,
    );

    await wrapper.initialize().timeout(
      const Duration(seconds: 8),
      onTimeout: () {
        throw Exception('Video initialization timeout');
      },
    );

    // Manage active controllers
    _activeControllers[index] = wrapper;
    _controllerQueue.addLast(index);
    _maintainControllerLimit();

    return wrapper;
  }

  void _maintainControllerLimit() {
    while (_activeControllers.length > _maxActiveControllers) {
      final oldestIndex = _controllerQueue.removeFirst();
      final wrapper = _activeControllers.remove(oldestIndex);
      wrapper?.dispose();
    }
  }

  void _preloadNextVideo() {
    final nextIndex = _currentIndex + 1;
    if (nextIndex < widget.posts.length) {
      _preloadVideo(nextIndex);
    }
  }

  Future<void> _preloadVideo(int index) async {
    if (_activeControllers.containsKey(index)) return;

    final post = widget.posts[index];
    final postData = post.data() as Map<String, dynamic>?;
    final videoUrl = postData?['postVideo'] as String?;

    if (videoUrl != null && videoUrl.isNotEmpty) {
      try {
        final wrapper = VideoControllerWrapper(
          videoUrl: videoUrl,
          postId: post.id,
          enableLooping: widget.enableLooping,
          preloadOnly: true,
        );

        await wrapper.initialize().timeout(const Duration(seconds: 5));

        _activeControllers[index] = wrapper;
        _controllerQueue.addLast(index);
        _maintainControllerLimit();
      } catch (e) {
        // Silently handle preload errors
        AppLogger.debug('Preload failed for index $index: $e');
      }
    }
  }

  void _showControlsTemporarily() {
    setState(() {
      _showControls = true;
    });
    _controlsTimer?.cancel();
    _controlsTimer = Timer(const Duration(seconds: 3), () {
      if (context.mounted) {
        setState(() {
          _showControls = false;
        });
      }
    });
  }

  void _togglePlayPause() async {
    final currentWrapper = _activeControllers[_currentIndex];
    if (currentWrapper?.isValid == true) {
      if (_isPlaying) {
        await currentWrapper!.pause();
        setState(() {
          _isPlaying = false;
        });
      } else {
        await currentWrapper!.play();
        setState(() {
          _isPlaying = true;
        });
      }
    }
  }

  void _onPageChanged(int index) {
    // Pause current video
    final currentWrapper = _activeControllers[_currentIndex];
    currentWrapper?.pause();

    setState(() {
      _currentIndex = index;
      _isLoading = true;
      _isPlaying = false;
    });

    _loadCurrentVideo();

    if (widget.enablePreloading) {
      _preloadNextVideo();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
        final currentWrapper = _activeControllers[_currentIndex];
        currentWrapper?.pause();
        break;
      case AppLifecycleState.resumed:
        if (widget.enableAutoPlay) {
          final currentWrapper = _activeControllers[_currentIndex];
          currentWrapper?.play();
        }
        break;
      default:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controlsTimer?.cancel();
    _cleanupTimer?.cancel();
    _pageController?.dispose();

    // Dispose all active controllers
    for (final wrapper in _activeControllers.values) {
      wrapper.dispose();
    }
    _activeControllers.clear();
    _controllerQueue.clear();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Scaffold(
backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Stack(
          children: [
            // Video PageView
            if (_pageController != null)
              PageView.builder(
                controller: _pageController!,
                scrollDirection: Axis.vertical,
                physics: const ClampingScrollPhysics(),
                onPageChanged: _onPageChanged,
                itemCount: widget.posts.length,
                itemBuilder: (context, index) {
                  return _buildVideoPage(index);
                },
              ),

            // Controls overlay
            if (_showControls) _buildControlsOverlay(),

            // Loading indicator
            if (_isLoading) _buildLoadingIndicator(),

            // Error overlay
            if (_error != null) _buildErrorOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoPage(int index) {
    final post = widget.posts[index];
    final postData = post.data() as Map<String, dynamic>?;
    // Removed unused videoUrl variable
    final thumbnailUrl = postData?['postImage'] as String?;

    // Check if we have an active controller for this index
    final controllerWrapper = _activeControllers[index];

    if (controllerWrapper?.isValid == true &&
        controllerWrapper!.chewieController != null) {
      return GestureDetector(
        onTap: _togglePlayPause,
        child: SizedBox.expand(
          child: Chewie(controller: controllerWrapper.chewieController!),
        ),
      );
    } else {
      // Show thumbnail while loading
      return _buildThumbnailView(thumbnailUrl, postData);
    }
  }

  Widget _buildThumbnailView(
      String? thumbnailUrl, Map<String, dynamic>? postData) {
    return Container(
      color: Colors.black,
      child: Stack(
        children: [
          // Thumbnail image
          if (thumbnailUrl != null && thumbnailUrl.isNotEmpty)
            CachedNetworkImage(
              imageUrl: thumbnailUrl,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              placeholder: (context, url) => Container(
                color: Colors.grey[900],
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
              errorWidget: (context, url, error) => Container(
                color: Colors.grey[900],
                child: const Center(
                  child:
                      Icon(Icons.videocam_off, color: Colors.white, size: 64),
                ),
              ),
            )
          else
            Container(
              color: Colors.grey[900],
              child: const Center(
                child: Icon(Icons.videocam_off, color: Colors.white, size: 64),
              ),
            ),

          // Play button overlay
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.6),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.play_arrow,
                color: Colors.white,
                size: 32,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlsOverlay() {
    final post = widget.posts[_currentIndex];
    final postData = post.data() as Map<String, dynamic>?;

    return AnimatedOpacity(
      opacity: _showControls ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 300),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.3),
              Colors.transparent,
              Colors.transparent,
              Colors.black.withValues(alpha: 0.5),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top controls
              _buildTopControls(),
              const Spacer(),
              // Bottom controls
              _buildBottomControls(postData),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopControls() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
          const Spacer(),
          IconButton(
            icon: Icon(
              _isPlaying ? Icons.pause : Icons.play_arrow,
              color: Colors.white,
            ),
            onPressed: _togglePlayPause,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControls(Map<String, dynamic>? postData) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          // Left side - post info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildProfileSection(postData),
                const SizedBox(height: 16),
                _buildPostContent(postData),
              ],
            ),
          ),

          // Right side - social interactions
          Column(
            children: [
              _buildSocialButton(
                icon: Icons.favorite_border,
                label: '${postData?['likeCount'] ?? 0}',
                onTap: () {
                  // Handle like action
                },
              ),
              const SizedBox(height: 16),
              _buildSocialButton(
                icon: Icons.comment,
                label: '0',
                onTap: () {
                  // Handle comment action
                },
              ),
              const SizedBox(height: 16),
              _buildSocialButton(
                icon: Icons.share,
                label: 'Share',
                onTap: () {
                  // Handle share action
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSection(Map<String, dynamic>? postData) {
    return Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundImage: CachedNetworkImageProvider(
            postData?['stroreProfile'] ?? '',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                postData?['storeName'] ?? 'Unknown',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                postData?['postCategory'] ?? '',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPostContent(Map<String, dynamic>? postData) {
    return Text(
      postData?['postContent'] ?? '',
      style: const TextStyle(
        color: Colors.white,
        fontSize: 14,
      ),
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildSocialButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 28),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Container(
      color: Colors.black.withValues(alpha: 0.5),
      child: const Center(
        child: CircularProgressIndicator(color: Colors.white),
      ),
    );
  }

  Widget _buildErrorOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.8),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.white,
              size: 64,
            ),
            const SizedBox(height: 16),
            Text(
              _error ?? 'Unknown error',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadCurrentVideo,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// LIGHTWEIGHT VIDEO CONTROLLER WRAPPER
// =============================================================================

class VideoControllerWrapper {
  final String videoUrl;
  final String postId;
  final bool enableLooping;
  final bool preloadOnly;

  VideoPlayerController? _controller;
  ChewieController? _chewieController;
  bool _isDisposed = false;
  bool _isInitialized = false;
  String? _error;

  // Performance tracking
  DateTime _lastAccess = DateTime.now();
  // Removed unused _accessCount field
  Completer<void>? _initializationCompleter;

  VideoControllerWrapper({
    required this.videoUrl,
    required this.postId,
    this.enableLooping = true,
    this.preloadOnly = false,
  });

  bool get isValid => !_isDisposed && _isInitialized && _controller != null;
  bool get isPlaying => _controller?.value.isPlaying ?? false;
  String? get error => _error;
  VideoPlayerController? get controller => _controller;
  ChewieController? get chewieController => _chewieController;
  DateTime get lastAccess => _lastAccess;

  Future<void> initialize() async {
    if (_isDisposed || _initializationCompleter != null) {
      return;
    }

    _initializationCompleter = Completer<void>();

    try {
      _controller = VideoPlayerController.networkUrl(
        Uri.parse(videoUrl),
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true,
          allowBackgroundPlayback: false, // Disabled for memory efficiency
        ),
      );

      await _controller!.initialize().timeout(
        const Duration(seconds: 8),
        onTimeout: () {
          _error = 'Video initialization timeout';
          _isInitialized = false;
          _initializationCompleter?.complete();
        },
      );

      if (!_isDisposed) {
        _isInitialized = true;

        if (!preloadOnly) {
          _chewieController = ChewieController(
            videoPlayerController: _controller!,
            aspectRatio: 9 / 16, // Vertical video aspect ratio
            autoPlay: false, // Manual control for memory efficiency
            looping: enableLooping,
            allowFullScreen: false, // Disabled for memory efficiency
            allowMuting: true,
            showControls: false,
            errorBuilder: (context, errorMessage) {
              return _buildErrorWidget(errorMessage);
            },
          );
        }

        _initializationCompleter?.complete();
      }
    } catch (e) {
      _error = 'Failed to initialize video: $e';
      _isInitialized = false;
      _initializationCompleter?.complete();
    }
  }

  Widget _buildErrorWidget(String errorMessage) {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 48),
            const SizedBox(height: 16),
            const Text(
              'Video Error',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              errorMessage,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> play() async {
    if (isValid) {
      await _controller!.play();
    }
  }

  Future<void> pause() async {
    if (isValid) {
      await _controller!.pause();
    }
  }

  void updateAccess() {
    _lastAccess = DateTime.now();
    // Removed _accessCount increment
  }

  void dispose() {
    if (_isDisposed) return;

    _isDisposed = true;

    try {
      // Dispose Chewie controller first
      _chewieController?.dispose();
      _chewieController = null;

      // Then dispose video controller
      _controller?.dispose();
      _controller = null;
    } catch (e) {
      AppLogger.debug('Error disposing video controller: $e');
    }
  }
}

// =============================================================================
// RIVERPOD PROVIDERS
// =============================================================================

final videoReelsProvider =
    StateNotifierProvider<VideoReelsNotifier, VideoReelsState>((ref) {
  return VideoReelsNotifier();
});

class VideoReelsState {
  final int currentIndex;
  final bool isPlaying;
  final bool showControls;
  final String? error;
  final bool isLoading;

  const VideoReelsState({
    this.currentIndex = 0,
    this.isPlaying = false,
    this.showControls = true,
    this.error,
    this.isLoading = true,
  });

  VideoReelsState copyWith({
    int? currentIndex,
    bool? isPlaying,
    bool? showControls,
    String? error,
    bool? isLoading,
  }) {
    return VideoReelsState(
      currentIndex: currentIndex ?? this.currentIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      showControls: showControls ?? this.showControls,
      error: error ?? this.error,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class VideoReelsNotifier extends StateNotifier<VideoReelsState> {
  VideoReelsNotifier() : super(const VideoReelsState());

  void setCurrentIndex(int index) {
    state = state.copyWith(currentIndex: index);
  }

  void togglePlayPause() {
    state = state.copyWith(isPlaying: !state.isPlaying);
  }

  void toggleControls() {
    state = state.copyWith(showControls: !state.showControls);
  }

  void setError(String? error) {
    state = state.copyWith(error: error);
  }

  void setLoading(bool isLoading) {
    state = state.copyWith(isLoading: isLoading);
  }
}

// =============================================================================
// PUBLIC VIDEO REELS WIDGET
// =============================================================================

/// Public video reels widget for use in shopping feed
class VideoReelsWidget extends ConsumerWidget {
  final String videoUrl;
  final String postId;
  final List<DocumentSnapshot>? allPosts;
  final int initialIndex;

  const VideoReelsWidget({
    super.key,
    required this.videoUrl,
    required this.postId,
    this.allPosts,
    this.initialIndex = 0,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return VideoReelsPlayer(
      posts: allPosts ?? [],
      initialIndex: initialIndex,
      enableAutoPlay: true,
      enableLooping: true,
      enablePreloading: true,
    );
  }
}
