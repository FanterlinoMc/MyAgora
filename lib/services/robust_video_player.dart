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
  final double? aspectRatio;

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
    this.aspectRatio,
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
  final bool _hasUserInteracted = false;
  bool _needsUserInteraction = false;

  final VideoCacheService _cacheService = VideoCacheService();
  Timer? _retryTimer;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializePlayer();
  }

  @override
  void didUpdateWidget(RobustVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.videoUrl != oldWidget.videoUrl) {
      AppLogger.debug(
          'RobustVideoPlayer: URL changed from ${oldWidget.videoUrl} to ${widget.videoUrl}');
      // Release old controller
      OptimizedVideoControllerManager().releaseController(oldWidget.videoUrl);

      // Clean up local reference
      if (_controller != null) {
        _controller!.removeListener(_onVideoPlayerUpdate);
        _controller = null;
      }

      // Re-initialize with new URL
      _initializePlayer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _retryTimer?.cancel();

    // Release controller back to manager instead of disposing it directly
    if (_controller != null) {
      _controller!.removeListener(_onVideoPlayerUpdate);
      OptimizedVideoControllerManager().releaseController(widget.videoUrl);
      _controller = null;
    }

    super.dispose();
  }

  /// Initialize video player with robust error handling
  Future<void> _initializePlayer() async {
    try {
      setState(() {
        _isBuffering = true;
        _hasError = false;
        _errorMessage = null;
      });

      // Use OptimizedVideoControllerManager for superior play time performance
      final controllerManager = OptimizedVideoControllerManager();
      _controller = await controllerManager.getController(
        widget.videoUrl,
        autoPlay: widget.autoPlay,
        looping: widget.looping,
      );

      if (_controller == null) {
        throw Exception('Failed to get controller from manager');
      }

      // Sync volume with global state
      final isMuted = ref.read(video_providers.isMutedProvider);
      await _controller!.setVolume(isMuted ? 0.0 : 1.0);

      // Add listener before initialization
      _controller!.addListener(_onVideoPlayerUpdate);

      // Initialize with timeout and retry logic
      await _controller!.initialize().timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          throw Exception('Video initialization timeout after 20 seconds');
        },
      );

      // Configure player settings
      if (widget.looping) {
        _controller!.setLooping(true);
      }

      setState(() {
        _isInitialized = true;
        _isBuffering = false;
      });

      // Auto-play if enabled and user has interacted (web autoplay policy compliance)
      if (widget.autoPlay) {
        final userInteractionService = UserInteractionService();
        if (userInteractionService.hasUserInteracted) {
          try {
            await _controller!.play();
          } catch (e) {
            // If autoplay fails due to browser policy, show play button instead
            if (mounted &&
                (e.toString().contains('user didn\'t interact') ||
                    e.toString().contains('autoplay'))) {
              setState(() {
                _needsUserInteraction = true;
              });
            } else {
              rethrow;
            }
          }
        } else {
          // Show play button for user interaction
          if (mounted) {
            setState(() {
              _needsUserInteraction = true;
            });
          }
        }
      }

      widget.onControllerReady?.call(_controller!);
    } catch (e) {
      if (mounted) {
        _handleError('Failed to initialize video: $e');
      }
    }
  }

  /// Handle user interaction for web autoplay policy compliance
  void _handleUserInteraction() {
    // Mark global user interaction
    UserInteractionService().markUserInteraction();

    if (mounted) {
      setState(() {
        _needsUserInteraction = false;
      });
    }

    // Try to play video after user interaction
    if (_controller != null && _isInitialized && widget.autoPlay) {
      _controller!.play().catchError((e) {
        // Video play error after user interaction: $e
      });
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

    setState(() {
      _hasError = true;
      _errorMessage = error;
      _isBuffering = false;
    });

    widget.onError?.call(error);

    // Intelligent retry logic with format fallback
    if (_retryCount < _maxRetries && _shouldRetry(error)) {
      _retryCount++;
      final retryDelay =
          Duration(seconds: _retryCount * 2); // Exponential backoff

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
        OptimizedVideoControllerManager().releaseController(widget.videoUrl);
        _controller = null;
      }

      // Try different strategies based on retry count
      String videoUrl = widget.videoUrl;

      // Strategy: Try with different headers for better compatibility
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
      if (widget.autoPlay) {
        await _controller!.play();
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

    if (_hasError) {
      return _buildErrorWidget();
    }

    if (!_isInitialized || _controller == null) {
      return _buildLoadingWidget();
    }

    // Show play button if user interaction is needed (web autoplay policy)
    if (_needsUserInteraction) {
      return _buildUserInteractionWidget();
    }

    return _buildVideoWidget();
  }

  /// Build user interaction widget for web autoplay policy
  Widget _buildUserInteractionWidget() {
    return GestureDetector(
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
    if (widget.loadingWidget != null) {
      return widget.loadingWidget!;
    }

    return VideoLoadingIndicator(
      videoUrl: widget.videoUrl,
      statusText: 'Loading video...',
      showProgress: true,
      showThumbnail: true,
      customLoadingWidget: const VideoLoadingIndicator(),
    );
  }

  /// Build video widget
  Widget _buildVideoWidget() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Video player with proper centering
        Center(
          child: AspectRatio(
            aspectRatio: widget.aspectRatio ?? _controller!.value.aspectRatio,
            child: VideoPlayer(_controller!),
          ),
        ),

        // Buffering overlay
        if (_isBuffering)
          Container(
            color: Colors.black.withOpacity(0.3),
            child: const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white70),
              ),
            ),
          ),

        // Premium Controls overlay (if enabled)
        if (widget.showControls) _buildControlsOverlay(),

        // Progress bar at the very bottom
        if (widget.showControls)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _VideoProgressBar(controller: _controller!),
          ),
      ],
    );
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
    return Container(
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
