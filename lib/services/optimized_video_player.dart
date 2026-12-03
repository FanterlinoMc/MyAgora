import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../helpers/app_logger.dart';
import '../services/optimized_video_controller_manager.dart'
    show isAutoplayBlockedError, startPlaybackSafely;
import '../services/video_prefetch_service.dart';

/// Optimized video player with pre-buffering, adaptive streaming, and network handling
class OptimizedVideoPlayer extends ConsumerStatefulWidget {
  final String videoUrl;
  final String? postId;
  final bool autoPlay;
  final bool looping;
  final bool showControls;
  final Widget? loadingWidget;
  final Widget? errorWidget;
  final Function(VideoPlayerController)? onControllerReady;
  final Function(String)? onError;

  const OptimizedVideoPlayer({
    super.key,
    required this.videoUrl,
    this.postId,
    this.autoPlay = true,
    this.looping = true,
    this.showControls = false,
    this.loadingWidget,
    this.errorWidget,
    this.onControllerReady,
    this.onError,
  });

  @override
  ConsumerState<OptimizedVideoPlayer> createState() =>
      _OptimizedVideoPlayerState();
}

class _OptimizedVideoPlayerState extends ConsumerState<OptimizedVideoPlayer>
    with WidgetsBindingObserver, AutomaticKeepAliveClientMixin {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _hasError = false;
  String? _errorMessage;
  bool _isBuffering = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _retryTimer;
  int _retryCount = 0;
  static const int _maxRetries = 3;

  // Performance optimization variables
  bool _isVisible = true;
  bool _shouldRender = true;
  Timer? _visibilityTimer;
  final GlobalKey _videoKey = GlobalKey();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializePlayer();
    _setupConnectivityListener();
    _setupVisibilityOptimization();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectivitySubscription?.cancel();
    _retryTimer?.cancel();
    _visibilityTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  /// Setup visibility optimization to reduce rendering when not visible
  void _setupVisibilityOptimization() {
    _visibilityTimer =
        Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (mounted) {
        _updateVisibility();
      }
    });
  }

  /// Update visibility state for performance optimization
  void _updateVisibility() {
    final RenderBox? renderBox =
        _videoKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null && renderBox.attached && renderBox.hasSize) {
      try {
        final position = renderBox.localToGlobal(Offset.zero);
        final size = renderBox.size;
        final screenSize = MediaQuery.of(context).size;

        final isVisible = position.dy < screenSize.height &&
            position.dy + size.height > 0 &&
            position.dx < screenSize.width &&
            position.dx + size.width > 0;

        if (_isVisible != isVisible) {
          setState(() {
            _isVisible = isVisible;
            _shouldRender = isVisible;
          });

          if (!isVisible && _controller?.value.isPlaying == true) {
            _controller?.pause();
          }
        }
      } catch (e) {
        // Handle layout errors gracefully
        AppLogger.warning('Visibility check error', e);
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused) {
      _controller?.pause();
    } else if (state == AppLifecycleState.resumed && widget.autoPlay) {
      _controller?.play();
    }
  }

  /// Initialize the video player with optimized settings
  Future<void> _initializePlayer() async {
    try {
      setState(() {
        _isInitialized = false;
        _hasError = false;
        _isBuffering = true;
      });

      // Get video path (cached or download URL)
      final prefetchService = VideoPrefetchService();
      final videoPath = await prefetchService.getVideoPath(
        widget.videoUrl,
        postId: widget.postId,
      );

      if (videoPath == null) {
        throw Exception('Failed to get video path');
      }

      // Create controller with optimized settings
      _controller = VideoPlayerController.networkUrl(
        Uri.parse(videoPath),
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true,
          allowBackgroundPlayback: false, // Disabled for better performance
        ),
      );

      // Add buffering listener
      _controller!.addListener(_onPlayerStateChanged);

      // Initialize with timeout
      await _controller!.initialize().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          throw Exception('Video initialization timeout');
        },
      );

      // Configure player settings
      await _controller!.setLooping(widget.looping);
      await _controller!.setVolume(0.0); // Start muted

      setState(() {
        _isInitialized = true;
        _isBuffering = false;
      });

      // Notify parent
      widget.onControllerReady?.call(_controller!);

      // Auto-play if enabled (already muted above, so browsers permit it)
      if (widget.autoPlay && mounted) {
        await startPlaybackSafely(_controller!);
      }
    } catch (e) {
      _handleError('Failed to initialize video: $e');
    }
  }

  /// Handle player state changes
  void _onPlayerStateChanged() {
    if (!mounted || _controller == null) return;

    final value = _controller!.value;

    // Update buffering state
    final isBuffering = value.isBuffering;
    if (_isBuffering != isBuffering) {
      setState(() {
        _isBuffering = isBuffering;
      });
    }

    // Handle errors
    if (value.hasError) {
      _handleError('Video playback error: ${value.errorDescription}');
    }
  }

  /// Handle errors with retry logic
  void _handleError(String error) {
    AppLogger.debug('Video player error: $error');

    // An autoplay-policy rejection means the video is fine and the browser is
    // just waiting for a gesture. Leave the frame visible and paused instead of
    // replacing it with an error card, and don't spend retries on it.
    if (isAutoplayBlockedError(error)) {
      // The listener fires on every tick and the error stays latched, so only
      // rebuild if we were actually showing the error card.
      if (mounted && _hasError) {
        setState(() {
          _hasError = false;
          _errorMessage = null;
          _isBuffering = false;
        });
      }
      return;
    }

    setState(() {
      _hasError = true;
      _errorMessage = error;
      _isBuffering = false;
    });

    widget.onError?.call(error);

    // Retry logic for network errors
    if (_retryCount < _maxRetries && _isNetworkError(error)) {
      _retryCount++;
      _retryTimer = Timer(
        Duration(seconds: _retryCount * 2), // Exponential backoff
        () {
          if (mounted) {
            _initializePlayer();
          }
        },
      );
    }
  }

  /// Check if error is network-related
  bool _isNetworkError(String error) {
    return error.toLowerCase().contains('network') ||
        error.toLowerCase().contains('timeout') ||
        error.toLowerCase().contains('connection');
  }

  /// Setup connectivity listener for network changes
  void _setupConnectivityListener() {
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
      (List<ConnectivityResult> results) {
        final result =
            results.isNotEmpty ? results.first : ConnectivityResult.none;
        if (result != ConnectivityResult.none && _hasError) {
          // Network restored, retry initialization
          _retryCount = 0;
          _initializePlayer();
        }
      },
    );
  }

  /// Retry video loading
  Future<void> retry() async {
    setState(() {
      _hasError = false;
      _errorMessage = null;
      _retryCount = 0;
    });
    await _initializePlayer();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin

    // Performance optimization: Don't render if not visible
    if (!_shouldRender) {
      return Container(
        key: _videoKey,
        color: Colors.black,
        child: const Center(
          child: Text(
            'Video paused (not visible)',
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    if (_hasError) {
      return _buildErrorWidget();
    }

    if (!_isInitialized || _controller == null) {
      return _buildLoadingWidget();
    }

    return _buildVideoWidget();
  }

  /// Build error widget
  Widget _buildErrorWidget() {
    if (widget.errorWidget != null) {
      return widget.errorWidget!;
    }

    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.white,
              size: 48,
            ),
            const SizedBox(height: 16),
            Text(
              'Video failed to load',
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Unknown error',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: retry,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  /// Build loading widget
  Widget _buildLoadingWidget() {
    if (widget.loadingWidget != null) {
      return widget.loadingWidget!;
    }

    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
            const SizedBox(height: 16),
            Text(
              _isBuffering ? 'Buffering...' : 'Loading video...',
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  /// Build video widget with performance optimizations
  Widget _buildVideoWidget() {
    return RepaintBoundary(
      key: _videoKey,
      child: Stack(
        children: [
          // Video player with performance optimizations
          Center(
            child: RepaintBoundary(
              child: SizedBox(
                width: _controller!.value.size.width,
                height: _controller!.value.size.height,
                child: VideoPlayer(_controller!),
              ),
            ),
          ),

          // Buffering overlay with performance optimization
          if (_isBuffering)
            RepaintBoundary(
              child: Container(
                color: Colors.black.withOpacity(0.3),
                child: const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Optimized video controller wrapper with enhanced features
class OptimizedVideoController {
  final VideoPlayerController _controller;
  final String videoUrl;
  final String? postId;
  bool _isDisposed = false;
  Timer? _bufferingTimer;
  DateTime _lastAccess = DateTime.now();

  OptimizedVideoController({
    required VideoPlayerController controller,
    required this.videoUrl,
    this.postId,
  }) : _controller = controller;

  VideoPlayerController get controller => _controller;
  bool get isDisposed => _isDisposed;
  DateTime get lastAccess => _lastAccess;

  /// Play video with optimized buffering
  Future<void> play() async {
    if (_isDisposed) return;

    _lastAccess = DateTime.now();

    // Start buffering timer
    _startBufferingTimer();

    await _controller.play();
  }

  /// Pause video
  Future<void> pause() async {
    if (_isDisposed) return;

    _bufferingTimer?.cancel();
    await _controller.pause();
  }

  /// Seek to position with buffering optimization
  Future<void> seekTo(Duration position) async {
    if (_isDisposed) return;

    _lastAccess = DateTime.now();
    _startBufferingTimer();

    await _controller.seekTo(position);
  }

  /// Set volume with smooth transition
  Future<void> setVolume(double volume) async {
    if (_isDisposed) return;

    await _controller.setVolume(volume);
  }

  /// Set looping
  Future<void> setLooping(bool looping) async {
    if (_isDisposed) return;

    await _controller.setLooping(looping);
  }

  /// Start buffering timer for UI updates
  void _startBufferingTimer() {
    _bufferingTimer?.cancel();
    _bufferingTimer = Timer(const Duration(seconds: 2), () {
      // Handle buffering timeout if needed
    });
  }

  /// Dispose controller
  void dispose() {
    if (_isDisposed) return;

    _isDisposed = true;
    _bufferingTimer?.cancel();
    _controller.dispose();
  }
}

/// Provider for optimized video controllers
final optimizedVideoControllerProvider = StateNotifierProvider.family<
    OptimizedVideoControllerNotifier,
    Map<String, OptimizedVideoController>,
    String>((ref, postId) {
  return OptimizedVideoControllerNotifier();
});

class OptimizedVideoControllerNotifier
    extends StateNotifier<Map<String, OptimizedVideoController>> {
  OptimizedVideoControllerNotifier() : super({});

  /// Get or create controller for a video with proper error handling
  Future<OptimizedVideoController?> getController({
    required String videoUrl,
    String? postId,
    bool autoPlay = true,
    bool looping = true,
  }) async {
    try {
      final key = postId ?? videoUrl;

      // Return existing controller if available and not disposed
      if (state.containsKey(key)) {
        final controller = state[key];
        if (controller != null && !controller.isDisposed) {
          return controller;
        } else {
          // Remove disposed controller
          state = Map.from(state)..remove(key);
        }
      }

      // Create new controller with proper initialization
      final prefetchService = VideoPrefetchService();
      final videoPath = await prefetchService.getVideoPath(
        videoUrl,
        postId: postId,
      );

      if (videoPath == null || videoPath.isEmpty) {
        AppLogger.debug('Video path is null or empty for: $videoUrl');
        return null;
      }

      // Initialize video controller with timeout
      final videoController = VideoPlayerController.networkUrl(
        Uri.parse(videoPath),
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true,
          allowBackgroundPlayback: false,
        ),
      );

      // Initialize with timeout to prevent hanging
      await videoController.initialize().timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Video controller initialization timeout');
        },
      );

      // Configure controller
      await videoController.setLooping(looping);
      await videoController.setVolume(0.0);

      final optimizedController = OptimizedVideoController(
        controller: videoController,
        videoUrl: videoUrl,
        postId: postId,
      );

      // Update state safely
      state = Map.from(state)..[key] = optimizedController;
      return optimizedController;
    } catch (e) {
      AppLogger.debug('Error creating video controller: $e');
      // Return null instead of throwing to prevent crashes
      return null;
    }
  }

  /// Dispose controller
  void disposeController(String key) {
    final controller = state[key];
    if (controller != null) {
      controller.dispose();
      state = Map.from(state)..remove(key);
    }
  }

  /// Clean up old controllers
  void cleanupOldControllers({int maxAge = 5}) {
    final now = DateTime.now();
    final keysToRemove = <String>[];

    for (final entry in state.entries) {
      final age = now.difference(entry.value.lastAccess).inMinutes;
      if (age > maxAge) {
        keysToRemove.add(entry.key);
      }
    }

    for (final key in keysToRemove) {
      disposeController(key);
    }
  }
}
