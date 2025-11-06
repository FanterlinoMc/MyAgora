import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../helpers/async_error_handler.dart';
import '../services/video_cache_service.dart';
import '../widgets/video_loading_indicators.dart';

/// Ultra-high performance video player with advanced optimizations
class PerformanceOptimizedVideoPlayer extends ConsumerStatefulWidget {
  final String videoUrl;
  final String? postId;
  final bool autoPlay;
  final bool looping;
  final bool showControls;
  final Widget? loadingWidget;
  final Widget? errorWidget;
  final Function(VideoPlayerController)? onControllerReady;
  final Function(String)? onError;
  final double? aspectRatio;
  final bool enablePreloading;
  final bool enableVisibilityOptimization;

  const PerformanceOptimizedVideoPlayer({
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
    this.aspectRatio,
    this.enablePreloading = true,
    this.enableVisibilityOptimization = true,
  });

  @override
  ConsumerState<PerformanceOptimizedVideoPlayer> createState() =>
      _PerformanceOptimizedVideoPlayerState();
}

class _PerformanceOptimizedVideoPlayerState
    extends ConsumerState<PerformanceOptimizedVideoPlayer>
    with WidgetsBindingObserver, AutomaticKeepAliveClientMixin {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _hasError = false;
  String? _errorMessage;
  bool _isBuffering = false;
  bool _isVisible = true;
  bool _shouldRender = true;

  // Performance optimization variables
  Timer? _visibilityTimer;
  Timer? _preloadTimer;
  final GlobalKey _videoKey = GlobalKey();
  final VideoCacheService _cacheService = VideoCacheService();
  final AsyncErrorHandler _errorHandler = AsyncErrorHandler();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializePlayer();
    if (widget.enableVisibilityOptimization) {
      _setupVisibilityOptimization();
    }
    if (widget.enablePreloading) {
      _preloadVideo();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _errorHandler.cancelTimer(_visibilityTimer, debugName: 'visibility_timer');
    _errorHandler.cancelTimer(_preloadTimer, debugName: 'preload_timer');

    // Remove listener before disposing controller
    if (_controller != null) {
      _controller!.removeListener(_onVideoPlayerUpdate);
      _controller!.dispose();
      _controller = null;
    }

    // Cleanup error handler resources
    _errorHandler.cleanup();

    super.dispose();
  }

  /// Initialize video player with performance optimizations
  Future<void> _initializePlayer() async {
    try {
      setState(() {
        _isBuffering = true;
        _hasError = false;
      });

      // Try to get cached video first
      String? videoPath;
      if (widget.enablePreloading) {
        videoPath = await _cacheService.getVideoPath(
          widget.videoUrl,
        );
      }

      // Initialize controller with cached or network URL
      _controller = VideoPlayerController.networkUrl(
        Uri.parse(videoPath ?? widget.videoUrl),
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true,
          allowBackgroundPlayback: false,
        ),
      );

      await _controller!.initialize();

      if (widget.autoPlay && _isVisible) {
        await _controller!.play();
      }

      if (widget.looping) {
        _controller!.setLooping(true);
      }

      // Setup listener for performance optimization
      _controller!.addListener(_onVideoPlayerUpdate);

      setState(() {
        _isInitialized = true;
        _isBuffering = false;
      });

      widget.onControllerReady?.call(_controller!);
    } catch (e) {
      _handleError('Failed to initialize video: $e');
    }
  }

  /// Preload video for better performance
  void _preloadVideo() {
    _preloadTimer = _errorHandler.createDelayedTimer(
      const Duration(milliseconds: 500),
      () {
        _cacheService.preFetchVideo(
          widget.videoUrl,
        );
      },
      debugName: 'preload_timer',
    );
  }

  /// Setup visibility optimization for performance
  void _setupVisibilityOptimization() {
    _errorHandler.cancelTimer(_visibilityTimer, debugName: 'visibility_timer');
    _visibilityTimer = _errorHandler.createPeriodicTimer(
      const Duration(milliseconds: 100),
      (timer) {
        if (mounted) {
          _updateVisibility();
        } else {
          timer.cancel();
        }
      },
      debugName: 'visibility_timer',
    );
  }

  /// Update visibility state for performance optimization
  void _updateVisibility() {
    final RenderBox? renderBox =
        _videoKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null && renderBox.attached) {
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

        // Pause video when not visible
        if (!isVisible && _controller?.value.isPlaying == true) {
          _controller?.pause();
        } else if (isVisible &&
            widget.autoPlay &&
            _controller?.value.isPlaying == false) {
          _controller?.play();
        }
      }
    }
  }

  /// Handle video player updates with performance optimization
  void _onVideoPlayerUpdate() {
    if (!mounted) return;

    final value = _controller!.value;

    // Update buffering state
    if (value.isBuffering != _isBuffering) {
      setState(() {
        _isBuffering = value.isBuffering;
      });
    }

    // Handle errors
    if (value.hasError) {
      _handleError('Video playback error: ${value.errorDescription}');
    }
  }

  /// Handle errors with retry logic
  void _handleError(String error) {
    setState(() {
      _hasError = true;
      _errorMessage = error;
      _isBuffering = false;
    });

    widget.onError?.call(error);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.paused) {
      _controller?.pause();
    } else if (state == AppLifecycleState.resumed && _isVisible) {
      _controller?.play();
    }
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

  /// Build error widget with performance optimization
  Widget _buildErrorWidget() {
    if (widget.errorWidget != null) {
      return widget.errorWidget!;
    }

    return RepaintBoundary(
      child: Container(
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
                _errorMessage ?? 'Video failed to load',
                style: const TextStyle(color: Colors.white),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _hasError = false;
                    _errorMessage = null;
                  });
                  _initializePlayer();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build loading widget with performance optimization
  Widget _buildLoadingWidget() {
    if (widget.loadingWidget != null) {
      return widget.loadingWidget!;
    }

    return RepaintBoundary(
      child: VideoLoadingIndicator(
        videoUrl: widget.videoUrl,
        statusText: 'Loading optimized video...',
        showProgress: true,
        showThumbnail: true,
        customLoadingWidget: const VideoLoadingIndicator(),
      ),
    );
  }

  /// Build video widget with advanced performance optimizations
  Widget _buildVideoWidget() {
    return RepaintBoundary(
      key: _videoKey,
      child: VisibilityDetector(
        key: Key('video_${widget.videoUrl}'),
        onVisibilityChanged: (VisibilityInfo info) {
          if (widget.enableVisibilityOptimization) {
            final isVisible = info.visibleFraction > 0.1;
            if (_isVisible != isVisible) {
              setState(() {
                _isVisible = isVisible;
              });

              if (!isVisible && _controller?.value.isPlaying == true) {
                _controller?.pause();
              } else if (isVisible &&
                  widget.autoPlay &&
                  _controller?.value.isPlaying == false) {
                _controller?.play();
              }
            }
          }
        },
        child: Stack(
          children: [
            // Video player with performance optimizations
            Center(
              child: AspectRatio(
                aspectRatio:
                    widget.aspectRatio ?? _controller!.value.aspectRatio,
                child: RepaintBoundary(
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

            // Controls overlay (if enabled)
            if (widget.showControls)
              RepaintBoundary(
                child: _buildControlsOverlay(),
              ),
          ],
        ),
      ),
    );
  }

  /// Build controls overlay with performance optimization
  Widget _buildControlsOverlay() {
    return Positioned.fill(
      child: GestureDetector(
        onTap: () {
          if (_controller?.value.isPlaying == true) {
            _controller?.pause();
          } else {
            _controller?.play();
          }
        },
        child: Container(
          color: Colors.transparent,
          child: Center(
            child: Icon(
              _controller?.value.isPlaying == true
                  ? Icons.pause
                  : Icons.play_arrow,
              color: Colors.white,
              size: 64,
            ),
          ),
        ),
      ),
    );
  }
}
