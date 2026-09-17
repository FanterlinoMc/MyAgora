import 'dart:ui';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../services/optimized_video_controller_manager.dart';
import '../services/user_interaction_service.dart';
import '../services/video_cache_service.dart';
import '../widgets/video_loading_indicators.dart';
import '../providers/video_optimization_providers.dart' as video_providers;
import '../helpers/app_logger.dart';

/// Robust video player with comprehensive error handling and performance optimizations
class RobustVideoPlayer extends ConsumerStatefulWidget {
  final String videoUrl;
  final String? postId;
  final bool autoPlay;
  final bool looping;
  final bool showControls;
  final Widget? loadingWidget;
  final Widget? errorWidget;
  final Function(VideoPlayerController)? onControllerReady;
  final Function(String)? onError;
  final VoidCallback? onFullScreenTap;

  const RobustVideoPlayer({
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
    this.onFullScreenTap,
  });

  @override
  ConsumerState<RobustVideoPlayer> createState() => _RobustVideoPlayerState();
}

class _RobustVideoPlayerState extends ConsumerState<RobustVideoPlayer>
    with WidgetsBindingObserver, AutomaticKeepAliveClientMixin {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _hasError = false;
  String? _errorMessage;
  bool _isBuffering = false;
  int _retryCount = 0;
  static const int _maxRetries = 3;

  // Web autoplay policy compliance
  bool _needsUserInteraction = false;

  final VideoCacheService _cacheService = VideoCacheService();
  Timer? _retryTimer;

  // Not kept alive (2026-09-14). Inside the feed's `ListView.builder` a
  // keep-alive player is never disposed once scrolled past, so it never
  // released its controller: every video scrolled through stayed initialised
  // (a decoder and its buffers each), and the manager's cap of 5 cannot evict
  // a controller in use. Now a card beyond the list's cache extent releases
  // its controller and gets it back from the manager's cache on return. This
  // does not touch hidden-tab pausing: a hidden tab is unpainted, not
  // scrolled, and visibility_detector still reports it hidden.
  @override
  bool get wantKeepAlive => false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializePlayer();
  }

  @override
  void didUpdateWidget(RobustVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Handle URL changes
    if (widget.videoUrl != oldWidget.videoUrl) {
      AppLogger.debug(
          'RobustVideoPlayer: URL changed from ${oldWidget.videoUrl} to ${widget.videoUrl}');
      // Release old controller and clean up
      if (_controller != null) {
        OptimizedVideoControllerManager()
            .releaseController(oldWidget.videoUrl, _controller!);
        _controller!.removeListener(_onVideoPlayerUpdate);
        _controller = null;
      }

      // Reset state for new video
      setState(() {
        _isInitialized = false;
      });

      // Re-initialize with new URL
      _initializePlayer();
    }
    // Handle autoPlay property changes (crucial for feed visibility)
    else if (widget.autoPlay && !oldWidget.autoPlay) {
      if (_isInitialized &&
          _controller != null &&
          !_controller!.value.isPlaying) {
        _controller!.play();
      }
    } else if (!widget.autoPlay && oldWidget.autoPlay) {
      if (_isInitialized &&
          _controller != null &&
          _controller!.value.isPlaying) {
        _controller!.pause();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _retryTimer?.cancel();

    // Release controller back to manager instead of disposing it directly.
    // Pause first: a cached controller outlives this widget, and one released
    // mid-play would keep playing (and sounding) with nothing on screen.
    if (_controller != null) {
      try {
        _controller!.pause();
      } catch (_) {}
      _controller!.removeListener(_onVideoPlayerUpdate);
      OptimizedVideoControllerManager()
          .releaseController(widget.videoUrl, _controller!);
      _controller = null;
    }

    super.dispose();
  }

  /// Initialize video player with robust error handling
  Future<void> _initializePlayer() async {
    try {
      // The Retry button lands here still holding the failed controller.
      // Release it first: kept, it was never released, so its cached entry
      // stayed in use and the manager could not replace it. Released, the
      // manager disposes the failed entry and hands out a fresh controller.
      // A no-op from initState and after a URL change (both have none).
      if (_controller != null) {
        _controller!.removeListener(_onVideoPlayerUpdate);
        OptimizedVideoControllerManager()
            .releaseController(widget.videoUrl, _controller!);
        _controller = null;
      }

      setState(() {
        _isBuffering = true;
        _hasError = false;
        _errorMessage = null;
      });

      // Use OptimizedVideoControllerManager for superior play time performance
      final controllerManager = OptimizedVideoControllerManager();
      final requestedUrl = widget.videoUrl;
      final obtained = await controllerManager.getController(
        requestedUrl,
        autoPlay: widget.autoPlay,
        looping: widget.looping,
      );

      // The card was disposed, or given another URL, while the manager was
      // loading: hand this controller straight back. Kept, it would never be
      // released (its usage count stuck at 1) and, with autoPlay, would keep
      // playing with nothing on screen.
      if (!mounted || widget.videoUrl != requestedUrl) {
        if (obtained != null) {
          try {
            obtained.pause();
          } catch (_) {}
          controllerManager.releaseController(requestedUrl, obtained);
        }
        return;
      }
      _controller = obtained;

      if (_controller == null) {
        throw Exception('Failed to get controller from manager');
      }

      // Add listener before initialization so early errors are observed
      _controller!.addListener(_onVideoPlayerUpdate);

      // The manager hands back controllers that are already initialized
      // (preloaded or freshly created). Calling initialize() again re-registers
      // the data source and costs a second network round-trip, so only do it
      // when the controller really is uninitialized.
      if (!_controller!.value.isInitialized) {
        await _controller!.initialize().timeout(
          const Duration(seconds: 20),
          onTimeout: () {
            throw Exception('Video initialization timeout after 20 seconds');
          },
        );
      }

      // Configure player settings
      if (widget.looping) {
        _controller!.setLooping(true);
      }

      // Match the global mute state, but stay silent until the browser has seen
      // a gesture — an audible play() would be rejected outright on web.
      await _syncVolume();

      setState(() {
        _isInitialized = true;
        _isBuffering = false;
      });

      // Muted autoplay is permitted by every browser, so attempt it directly
      // and only fall back to a tap-to-play overlay if it is still refused.
      if (widget.autoPlay) {
        final started = await startPlaybackSafely(_controller!);
        if (!started && mounted) {
          setState(() {
            _needsUserInteraction = true;
          });
        }
      }

      widget.onControllerReady?.call(_controller!);
    } catch (e) {
      if (mounted) {
        _handleError('Failed to initialize video: $e');
      }
    }
  }

  /// Apply the global mute state, keeping the video silent until the browser
  /// has recorded a user gesture (an audible play() is rejected before that).
  Future<void> _syncVolume() async {
    final controller = _controller;
    if (controller == null) return;
    final isMuted = ref.read(video_providers.isMutedProvider);
    final mayBeAudible = !kIsWeb || UserInteractionService().hasUserInteracted;
    await controller.setVolume(isMuted || !mayBeAudible ? 0.0 : 1.0);
  }

  /// Handle user interaction for web autoplay policy compliance
  Future<void> _handleUserInteraction() async {
    // Mark global user interaction — this gesture unblocks audible playback
    UserInteractionService().markUserInteraction();

    if (mounted) {
      setState(() {
        _needsUserInteraction = false;
        _hasError = false;
        _errorMessage = null;
      });
    }

    // Now that a gesture exists, the video may play with sound.
    if (_controller != null && _isInitialized && widget.autoPlay) {
      await _syncVolume();
      await startPlaybackSafely(_controller!);
    }
  }

  /// Handle video player updates
  void _onVideoPlayerUpdate() {
    if (!mounted || _controller == null) return;

    final value = _controller!.value;

    // Update buffering state
    if (value.isBuffering != _isBuffering) {
      setState(() {
        _isBuffering = value.isBuffering;
      });
    }

    // Handle errors with specific FFmpeg error detection
    if (value.hasError) {
      final errorDescription = value.errorDescription ?? 'Unknown error';
      _handleVideoError(errorDescription);
    }
  }

  /// Handle video errors with specific FFmpeg demuxer error handling
  void _handleVideoError(String errorDescription) {
    if (!mounted) return;
    // Video error: $errorDescription

    // An autoplay-policy rejection is not a playback failure — the video is
    // fine, the browser just wants a gesture first. Offer tap-to-play instead
    // of the error card, and do not burn retries on it.
    if (isAutoplayBlockedError(errorDescription)) {
      // video_player_web latches this on the controller and never clears it,
      // so once the user has tapped, ignore the stale error rather than
      // re-showing the overlay over a video that is now playing.
      if (UserInteractionService().hasUserInteracted) return;
      // The listener fires on every tick; only rebuild on the first transition.
      if (_needsUserInteraction) return;
      setState(() {
        _hasError = false;
        _errorMessage = null;
        _isBuffering = false;
        _needsUserInteraction = true;
      });
      return;
    }

    // Check for specific FFmpeg demuxer errors
    if (errorDescription.toLowerCase().contains('pipeline_error_read') ||
        errorDescription.toLowerCase().contains('ffmpegdemuxer') ||
        errorDescription.toLowerCase().contains('data source error') ||
        errorDescription.toLowerCase().contains('demuxer') ||
        errorDescription.toLowerCase().contains('read error')) {
      // For FFmpeg demuxer errors, try immediate retry with different approach
      if (_retryCount == 0) {
        // FFmpeg demuxer error detected, attempting immediate retry...
        _retryCount++;
        _initializePlayerWithFallback();
        return;
      }
    }

    // Check for network-related errors that might cause demuxer issues
    if (errorDescription.toLowerCase().contains('network') ||
        errorDescription.toLowerCase().contains('connection') ||
        errorDescription.toLowerCase().contains('timeout')) {
      // For network errors, try with different headers
      if (_retryCount < 2) {
        // Network error detected, attempting retry with different headers...
        _retryCount++;
        _initializePlayerWithFallback();
        return;
      }
    }

    // For other errors, use standard error handling
    _handleError('Video playback error: $errorDescription');
  }

  /// Handle errors with intelligent retry logic
  void _handleError(String error) {
    // Video error: $error
    if (!mounted) return;

    // Autoplay rejections reach here via the init paths too; they are
    // recoverable with a tap rather than a retry.
    if (isAutoplayBlockedError(error)) {
      setState(() {
        _hasError = false;
        _errorMessage = null;
        _isBuffering = false;
        _needsUserInteraction = true;
      });
      return;
    }

    setState(() {
      _hasError = true;
      _errorMessage = error;
      _isBuffering = false;
    });

    widget.onError?.call(error);

    // Intelligent retry logic with format fallback.
    // On web the three header strategies are byte-identical retries, so the
    // 2s + 4s + 6s ladder only delayed the error by 12s. One fast retry instead.
    final maxRetries = kIsWeb ? 1 : _maxRetries;
    if (_retryCount < maxRetries && _shouldRetry(error)) {
      _retryCount++;
      final retryDelay = kIsWeb
          ? const Duration(milliseconds: 400)
          : Duration(seconds: _retryCount * 2); // Exponential backoff

      _retryTimer = Timer(retryDelay, () {
        if (mounted) {
          // Retrying video initialization (attempt $_retryCount/$_maxRetries)
          _initializePlayerWithFallback();
        }
      });
    }
  }

  /// Initialize player with fallback strategies for FFmpeg errors
  Future<void> _initializePlayerWithFallback() async {
    try {
      if (!mounted) return;
      setState(() {
        _isBuffering = true;
        _hasError = false;
        _errorMessage = null;
      });

      // Release existing controller back to manager
      if (_controller != null) {
        _controller!.removeListener(_onVideoPlayerUpdate);
        OptimizedVideoControllerManager()
            .releaseController(widget.videoUrl, _controller!);
        _controller = null;
      }

      // Try different strategies based on retry count
      String videoUrl = widget.videoUrl;

      // Strategy: Try with different headers for better compatibility.
      // video_player_web ignores httpHeaders entirely, so on web these variants
      // are identical retries — see the shorter backoff in _shouldRetry.
      Map<String, String> headers;

      switch (_retryCount) {
        case 1:
          // First retry: Try with WebM preference
          headers = {
            'User-Agent': 'Mozilla/5.0 (compatible; VideoPlayer/1.0)',
            'Accept': 'video/webm,video/mp4,video/*',
            'Accept-Encoding': 'identity',
          };
          break;
        case 2:
          // Second retry: Try with different headers
          headers = {
            'User-Agent':
                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
            'Accept': 'video/*',
            'Accept-Encoding': 'identity',
            'Cache-Control': 'no-cache',
          };
          break;
        case 3:
          // Third retry: Try with minimal headers
          headers = {
            'User-Agent': 'VideoPlayer/1.0',
            'Accept': 'video/*',
          };
          break;
        default:
          headers = {
            'User-Agent': 'Mozilla/5.0 (compatible; VideoPlayer/1.0)',
            'Accept': 'video/*',
          };
      }

      // Try to get cached video first
      String? videoPath;
      try {
        videoPath = await _cacheService.getVideoPath(videoUrl);
      } catch (e) {
        // Cache error (will use direct URL): $e
      }

      if (!mounted) return;

      // Initialize controller with fallback options
      // Note: Here we are bypasssing the manager for fallback,
      // which is okay for error recovery as it creates a fresh instance.
      _controller = VideoPlayerController.networkUrl(
        Uri.parse(videoPath ?? videoUrl),
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true,
          allowBackgroundPlayback: false,
        ),
        httpHeaders: headers,
      );

      // Add listener before initialization
      _controller!.addListener(_onVideoPlayerUpdate);

      // Initialize with timeout
      await _controller!.initialize().timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Video initialization timeout after 15 seconds');
        },
      );

      if (!mounted) return;

      // Configure player settings
      if (widget.looping) {
        _controller!.setLooping(true);
      }

      setState(() {
        _isInitialized = true;
        _isBuffering = false;
      });

      // Auto-play if enabled
      await _syncVolume();
      if (widget.autoPlay) {
        final started = await startPlaybackSafely(_controller!);
        if (!started && mounted) {
          setState(() {
            _needsUserInteraction = true;
          });
        }
      }

      widget.onControllerReady?.call(_controller!);
    } catch (e) {
      if (mounted) {
        _handleError('Failed to initialize video with fallback: $e');
      }
    }
  }

  /// Determine if error should trigger a retry
  bool _shouldRetry(String error) {
    final retryableErrors = [
      'timeout',
      'network',
      'connection',
      'failed to initialize',
      'http',
      'socket',
      'pipeline_error_read',
      'ffmpegdemuxer',
      'data source error',
      'demuxer',
      'read error',
      'format not supported',
      'codec not supported',
    ];

    return retryableErrors
        .any((retryableError) => error.toLowerCase().contains(retryableError));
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

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin

    // Smooth transition between aspect ratios to avoid layout snaps
    Widget child = RepaintBoundary(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 500),
        child: _hasError
            ? _buildErrorWidget()
            : (!_isInitialized || _controller == null)
                ? _buildLoadingWidget()
                : _needsUserInteraction
                    ? _buildUserInteractionWidget()
                    : _buildVideoWidget(),
      ),
    );

    return child;
  }

  /// Build user interaction widget for web autoplay policy
  Widget _buildUserInteractionWidget() {
    return GestureDetector(
      key: const ValueKey('video_interaction_state'),
      onTap: _handleUserInteraction,
      child: Container(
        color: Colors.black,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 40,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Tap to play video',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Browser requires user interaction to play videos',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Build error widget with retry functionality
  Widget _buildErrorWidget() {
    return Container(
      key: const ValueKey('video_error_state'),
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
            if (_retryCount < _maxRetries) ...[
              const CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
              const SizedBox(height: 8),
              Text(
                'Retrying... (${_retryCount + 1}/$_maxRetries)',
                style: const TextStyle(color: Colors.white70),
              ),
            ] else ...[
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _hasError = false;
                    _errorMessage = null;
                    _retryCount = 0;
                  });
                  _initializePlayer();
                },
                child: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Build loading widget
  Widget _buildLoadingWidget() {
    return VideoLoadingIndicator(
      key: const ValueKey('video_loading_state'),
      videoUrl: widget.videoUrl,
      statusText: 'Loading video...',
      showProgress: true,
      showThumbnail: true,
      customLoadingWidget: const VideoLoadingIndicator(),
    );
  }

  /// Build video widget
  Widget _buildVideoWidget() {
    // Determine the safe aspect ratio to use

    // Build the video content that fills available space while maintaining aspect ratio
    // Use FittedBox with BoxFit.cover to ensure the video "fills the box" as requested
    // This eliminates letterboxing during aspect ratio transitions and when constraints differ
    Widget videoContent = SizedBox(
      width: _controller!.value.size.width,
      height: _controller!.value.size.height,
      child: VideoPlayer(_controller!),
    );

    Widget content = Stack(
      key: const ValueKey('video_content'),
      alignment: Alignment.center,
      children: [
        // Video player centered with original dimensions
        Center(child: videoContent),

        if (_isBuffering)
          Positioned.fill(
            child: Container(
              color: Colors.black.withOpacity(0.1),
              child: const Center(
                child: SizedBox(
                  width: 30,
                  height: 30,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(Colors.white70),
                  ),
                ),
              ),
            ),
          ),

        if (widget.showControls) _buildControlsOverlay(),

        if (widget.showControls)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _VideoProgressBar(controller: _controller!),
          ),
      ],
    );

    return content;
  }

  /// Build controls overlay matching the premium bubble aesthetic
  Widget _buildControlsOverlay() {
    return Positioned.fill(
      child: Stack(
        children: [
          // Center play/pause big toggle (fades out)
          GestureDetector(
            onTap: () {
              if (_controller?.value.isPlaying == true) {
                _controller?.pause();
              } else {
                _controller?.play();
              }
            },
            child: Container(color: Colors.transparent),
          ),

          // Top Left: Full screen indicator bubble
          Positioned(
            top: 16,
            left: 16,
            child: _ControlBubble(
              onTap: widget.onFullScreenTap,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.fullscreen_rounded, color: Colors.white, size: 18),
                  SizedBox(width: 6),
                  Text(
                    'Tap for full screen',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom Right: Combined Play/Pause and Volume bubble
          Positioned(
            bottom: 16,
            right: 16,
            child: _ControlBubble(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _IconButton(
                    icon: _controller?.value.isPlaying == true
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    onTap: () {
                      if (_controller?.value.isPlaying == true) {
                        _controller?.pause();
                      } else {
                        _controller?.play();
                      }
                    },
                  ),
                  Container(
                    width: 1,
                    height: 20,
                    color: Colors.white.withOpacity(0.1),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                  Consumer(
                    builder: (context, ref, child) {
                      final isMuted =
                          ref.watch(video_providers.isMutedProvider);
                      return _IconButton(
                        icon: isMuted
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                        onTap: () {
                          ref
                              .read(video_providers.isMutedProvider.notifier)
                              .state = !isMuted;
                          _controller?.setVolume(isMuted ? 1.0 : 0.0);
                        },
                      );
                    },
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

/// Sleek control bubble with glassmorphism effect
class _ControlBubble extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  const _ControlBubble({
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.7),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withOpacity(0.1),
                width: 0.5,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _IconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}

class _VideoProgressBar extends StatelessWidget {
  final VideoPlayerController controller;

  const _VideoProgressBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 2,
      width: double.infinity,
      child: VideoProgressIndicator(
        controller,
        allowScrubbing: true,
        colors: VideoProgressColors(
          playedColor: Theme.of(context).colorScheme.primary,
          bufferedColor: Colors.white.withOpacity(0.2),
          backgroundColor: Colors.transparent,
        ),
      ),
    );
  }
}
