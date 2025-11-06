import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

import '../providers/video_optimization_providers.dart' as video_providers;
import '../services/cdn_integration_service.dart';
import '../services/network_handling_service.dart';
import '../services/video_cache_service.dart';
import '../services/video_prefetch_service.dart';

/// Helper class to simplify video optimization integration
class VideoIntegrationHelper {
  static VideoIntegrationHelper? _instance;
  static VideoIntegrationHelper get instance =>
      _instance ??= VideoIntegrationHelper._();

  VideoIntegrationHelper._();

  late VideoCacheService _cacheService;
  late VideoPrefetchService _prefetchService;
  late NetworkHandlingService _networkService;
  late CDNIntegrationService _cdnService;

  bool _isInitialized = false;

  /// Initialize all video optimization services
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      _cacheService = VideoCacheService();
      _prefetchService = VideoPrefetchService();
      _networkService = NetworkHandlingService();
      _cdnService = CDNIntegrationService();

      await _cacheService.initialize();
      await _prefetchService.initialize();
      await _networkService.initialize();
      await _cdnService.initialize();

      _isInitialized = true;
      print('✅ Video optimization services initialized successfully');
    } catch (e) {
      print('❌ Error initializing video optimizations: $e');
      rethrow;
    }
  }

  /// Get optimized video URL with CDN
  Future<String> getOptimizedVideoUrl(String videoUrl, {String? postId}) async {
    if (!_isInitialized) await initialize();

    try {
      return await _cdnService.getAdaptiveQualityUrl(
        videoUrl,
        networkQuality: _networkService.networkQuality,
      );
    } catch (e) {
      print('Error getting optimized URL: $e');
      return videoUrl; // Fallback to original URL
    }
  }

  /// Pre-fetch video for instant playback
  Future<String?> preFetchVideo(String videoUrl, {String? postId}) async {
    if (!_isInitialized) await initialize();

    try {
      return await _cacheService.preFetchVideo(videoUrl);
    } catch (e) {
      print('Error pre-fetching video: $e');
      return null;
    }
  }

  /// Get cached video path or download URL
  Future<String?> getVideoPath(String videoUrl, {String? postId}) async {
    if (!_isInitialized) await initialize();

    try {
      return await _prefetchService.getVideoPath(videoUrl, postId: postId);
    } catch (e) {
      print('Error getting video path: $e');
      return videoUrl; // Fallback to original URL
    }
  }

  /// Check if video is cached
  Future<bool> isVideoCached(String videoUrl, {String? postId}) async {
    if (!_isInitialized) await initialize();

    try {
      return await _prefetchService.isVideoCached(videoUrl, postId: postId);
    } catch (e) {
      return false;
    }
  }

  /// Get cache statistics
  Future<Map<String, dynamic>> getCacheStats() async {
    if (!_isInitialized) await initialize();

    try {
      return await _cacheService.getCacheStats();
    } catch (e) {
      return {'error': e.toString()};
    }
  }

  /// Clear cache
  Future<void> clearCache() async {
    if (!_isInitialized) await initialize();

    try {
      await _cacheService.clearCache();
      print('✅ Cache cleared successfully');
    } catch (e) {
      print('❌ Error clearing cache: $e');
    }
  }

  /// Get network status
  bool get isOnline => _networkService.isOnline;
  String get networkQuality => _networkService.networkQuality;

  /// Dispose resources
  void dispose() {
    _networkService.dispose();
    _isInitialized = false;
  }
}

/// Widget to show video optimization status
class VideoOptimizationStatus extends ConsumerWidget {
  const VideoOptimizationStatus({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(video_providers.isOnlineProvider);
    final networkQuality = ref.watch(video_providers.networkQualityProvider);
    final cacheStats = ref.watch(video_providers.videoCacheStatsProvider);

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isOnline ? Colors.green.shade100 : Colors.red.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isOnline ? Colors.green : Colors.red,
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isOnline ? Icons.wifi : Icons.wifi_off,
                color: isOnline ? Colors.green : Colors.red,
                size: 16,
              ),
              const SizedBox(width: 4),
              Text(
                isOnline ? networkQuality.toUpperCase() : 'OFFLINE',
                style: TextStyle(
                  color: isOnline ? Colors.green.shade800 : Colors.red.shade800,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          cacheStats.when(
            data: (stats) => Text(
              'Cache: ${stats['files'] ?? 0} files, ${(stats['size'] ?? 0) ~/ 1024 ~/ 1024}MB',
              style: TextStyle(
                color: isOnline ? Colors.green.shade700 : Colors.red.shade700,
                fontSize: 10,
              ),
            ),
            loading: () => const SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            error: (_, __) =>
                const Text('Cache Error', style: TextStyle(fontSize: 10)),
          ),
        ],
      ),
    );
  }
}

/// Simple video optimization widget for easy integration
class OptimizedVideoWidget extends ConsumerStatefulWidget {
  final String videoUrl;
  final String? postId;
  final bool autoPlay;
  final bool looping;
  final Widget? loadingWidget;
  final Widget? errorWidget;
  final Function(VideoPlayerController)? onControllerReady;
  final Function(String)? onError;

  const OptimizedVideoWidget({
    super.key,
    required this.videoUrl,
    this.postId,
    this.autoPlay = true,
    this.looping = true,
    this.loadingWidget,
    this.errorWidget,
    this.onControllerReady,
    this.onError,
  });

  @override
  ConsumerState<OptimizedVideoWidget> createState() =>
      _OptimizedVideoWidgetState();
}

class _OptimizedVideoWidgetState extends ConsumerState<OptimizedVideoWidget> {
  String? _optimizedUrl;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    try {
      setState(() {
        _isLoading = true;
        _error = null;
      });

      // Get optimized URL
      _optimizedUrl =
          await VideoIntegrationHelper.instance.getOptimizedVideoUrl(
        widget.videoUrl,
        postId: widget.postId,
      );

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
      widget.onError?.call(e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return widget.loadingWidget ??
          Container(
            color: Colors.black,
            child: const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
          );
    }

    if (_error != null) {
      return widget.errorWidget ??
          Container(
            color: Colors.black,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, color: Colors.white, size: 48),
                  const SizedBox(height: 16),
                  Text('Video Error: $_error',
                      style: const TextStyle(color: Colors.white)),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _initializeVideo,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
    }

    // Return a simple container with the optimized URL
    return Container(
      color: Colors.black,
      child: Center(
        child: Text(
          'Optimized URL: ${_optimizedUrl!.substring(0, 50)}...',
          style: const TextStyle(color: Colors.white),
        ),
      ),
    );
  }
}

/// Extension to add video optimization to existing VideoPlayerController
extension VideoPlayerControllerExtension on VideoPlayerController {
  /// Initialize with video optimization
  static Future<VideoPlayerController> optimizedNetworkUrl(
    String videoUrl, {
    String? postId,
    bool autoPlay = true,
    bool looping = true,
  }) async {
    try {
      // Get optimized URL
      final optimizedUrl =
          await VideoIntegrationHelper.instance.getOptimizedVideoUrl(
        videoUrl,
        postId: postId,
      );

      // Create controller with optimized URL
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(optimizedUrl),
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true,
          allowBackgroundPlayback: false,
        ),
      );

      // Initialize and configure
      await controller.initialize();
      await controller.setLooping(looping);
      await controller.setVolume(0.0);

      if (autoPlay) {
        await controller.play();
      }

      return controller;
    } catch (e) {
      // Fallback to original URL
      final controller = VideoPlayerController.networkUrl(Uri.parse(videoUrl));
      await controller.initialize();
      await controller.setLooping(looping);
      await controller.setVolume(0.0);

      if (autoPlay) {
        await controller.play();
      }

      return controller;
    }
  }
}

/// Provider for video integration helper
final videoIntegrationHelperProvider = Provider<VideoIntegrationHelper>((ref) {
  return VideoIntegrationHelper.instance;
});

/// Provider for video optimization status
final videoOptimizationStatusProvider =
    StateProvider<Map<String, dynamic>>((ref) {
  return {
    'isOnline': true,
    'networkQuality': 'good',
    'cacheFiles': 0,
    'cacheSize': 0,
  };
});
