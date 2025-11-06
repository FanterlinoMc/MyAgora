import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../services/user_interaction_service.dart';
import '../services/video_cache_service.dart';
import '../widgets/video_loading_indicators.dart';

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
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _retryTimer?.cancel();

    // Enhanced disposal for web compatibility
    if (_controller != null) {
      try {
        // Pause and reset before disposal
        if (_controller!.value.isInitialized && !_controller!.value.hasError) {
          _controller!.pause();
          _controller!.setVolume(0.0);
        }

        // Web-specific disposal handling
        if (kIsWeb) {
          // For web, add a small delay to prevent null reference errors
          Future.delayed(const Duration(milliseconds: 50), () {
            try {
              if (_controller != null && _controller!.value.isInitialized) {
                _controller!.dispose();
              }
            } catch (e) {
              // Ignore disposal errors on web
            }
          });
        } else {
          // For mobile, dispose immediately
          _controller!.dispose();
        }
      } catch (e) {
        // Ignore disposal errors
      } finally {
        _controller = null;
      }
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

      // Try to get cached video first
      String? videoPath;
      try {
        videoPath = await _cacheService.getVideoPath(
          widget.videoUrl,
        );
      } catch (e) {
        // Cache error (will use direct URL): $e
        // Continue with direct URL if cache fails
      }

      // Initialize controller with cached or network URL
      _controller = VideoPlayerController.networkUrl(
        Uri.parse(videoPath ?? widget.videoUrl),
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true,
          allowBackgroundPlayback: false,
        ),
        httpHeaders: {
          'User-Agent': 'Mozilla/5.0 (compatible; VideoPlayer/1.0)',
          'Accept': 'video/mp4,video/webm,video/*',
          'Cache-Control': 'no-cache',
        },
      );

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
            if (e.toString().contains('user didn\'t interact') ||
                e.toString().contains('autoplay')) {
              setState(() {
                _needsUserInteraction = true;
              });
            } else {
              rethrow;
            }
          }
        } else {
          // Show play button for user interaction
          setState(() {
            _needsUserInteraction = true;
          });
        }
      }

      widget.onControllerReady?.call(_controller!);
    } catch (e) {
      _handleError('Failed to initialize video: $e');
    }
  }

  /// Handle user interaction for web autoplay policy compliance
  void _handleUserInteraction() {
    // Mark global user interaction
    UserInteractionService().markUserInteraction();

    setState(() {
      _needsUserInteraction = false;
    });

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
      setState(() {
        _isBuffering = true;
        _hasError = false;
        _errorMessage = null;
      });

      // Dispose existing controller
      _controller?.dispose();
      _controller = null;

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

      // Initialize controller with fallback options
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
      _handleError('Failed to initialize video with fallback: $e');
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
        VideoPlayer(_controller!),

        // Buffering overlay
        if (_isBuffering)
          Container(
            color: Colors.black.withOpacity(0.3),
            child: const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
          ),

        // Controls overlay (if enabled)
        if (widget.showControls) _buildControlsOverlay(),
      ],
    );
  }

  /// Build controls overlay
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
