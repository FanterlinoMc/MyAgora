import 'dart:async';
import 'dart:collection';

import 'package:video_player/video_player.dart';

import '../helpers/app_logger.dart';
import 'video_cache_service.dart';

/// Enhanced video preloading service for optimal reel performance
class EnhancedVideoPreloader {
  static final EnhancedVideoPreloader _instance =
      EnhancedVideoPreloader._internal();
  factory EnhancedVideoPreloader() => _instance;
  EnhancedVideoPreloader._internal();

  final VideoCacheService _cacheService = VideoCacheService();

  // Preloaded video controllers
  final Map<String, VideoPlayerController> _preloadedControllers = {};
  final Queue<String> _preloadQueue = Queue<String>();
  final Set<String> _preloadingVideos = {};

  // Performance settings
  static const int _maxPreloadedVideos = 3;
  static const Duration _preloadTimeout = Duration(seconds: 10);
  static const Duration _cacheExpiry = Duration(hours: 24);

  Timer? _cleanupTimer;
  bool _isInitialized = false;

  /// Initialize the preloader
  Future<void> initialize() async {
    if (_isInitialized) return;

    await _cacheService.initialize();

    // Start periodic cleanup
    _cleanupTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => _cleanupExpiredVideos(),
    );

    _isInitialized = true;
    AppLogger.debug('Enhanced video preloader initialized');
  }

  /// Preload videos for smooth reel experience
  Future<void> preloadVideos(List<String> videoUrls, int currentIndex) async {
    if (!_isInitialized) await initialize();

    // Clear old preload queue
    _preloadQueue.clear();

    // Add videos to preload queue (current + next 2)
    for (int i = 0; i < 3; i++) {
      final index = currentIndex + i;
      if (index < videoUrls.length && videoUrls[index].isNotEmpty) {
        _preloadQueue.add(videoUrls[index]);
      }
    }

    // Start preloading
    _processPreloadQueue();
  }

  /// Process the preload queue
  Future<void> _processPreloadQueue() async {
    while (_preloadQueue.isNotEmpty &&
        _preloadedControllers.length < _maxPreloadedVideos) {
      final videoUrl = _preloadQueue.removeFirst();

      if (!_preloadedControllers.containsKey(videoUrl) &&
          !_preloadingVideos.contains(videoUrl)) {
        _preloadVideo(videoUrl);
      }
    }
  }

  /// Preload a single video
  Future<void> _preloadVideo(String videoUrl) async {
    if (_preloadedControllers.containsKey(videoUrl) ||
        _preloadingVideos.contains(videoUrl)) {
      return;
    }

    _preloadingVideos.add(videoUrl);

    try {
      // Get cached video path or download URL
      String? videoPath;
      try {
        videoPath = await _cacheService.getVideoPath(videoUrl);
      } catch (e) {
        AppLogger.debug('Cache miss for video: $videoUrl');
      }

      // Create controller with optimized settings
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(videoPath ?? videoUrl),
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true,
          allowBackgroundPlayback: false,
        ),
      );

      // Initialize with timeout
      await controller.initialize().timeout(
        _preloadTimeout,
        onTimeout: () {
          throw Exception('Video preload timeout');
        },
      );

      // Configure for preloading (muted, paused)
      await controller.setVolume(0.0);
      await controller.setLooping(true);

      // `clearAll` ran while this was initialising (it empties
      // `_preloadingVideos`), or another preload already stored this URL:
      // don't cache a controller nobody will release.
      if (!_preloadingVideos.contains(videoUrl) ||
          _preloadedControllers.containsKey(videoUrl)) {
        controller.dispose();
        return;
      }

      // Store the preloaded controller
      _preloadedControllers[videoUrl] = controller;

      AppLogger.debug('Successfully preloaded video: $videoUrl');
    } catch (e) {
      AppLogger.debug('Failed to preload video $videoUrl: $e');
    } finally {
      _preloadingVideos.remove(videoUrl);
    }
  }

  /// Get preloaded controller for a video
  VideoPlayerController? getPreloadedController(String videoUrl) {
    return _preloadedControllers[videoUrl];
  }

  /// Hands the preloaded controller for [videoUrl] over to the caller, who
  /// owns it from then on. It is removed from this cache and **not** disposed.
  ///
  /// Use this, not [removePreloadedController], when the controller is going
  /// to be played: until 2026-09-17 the manager called the disposing method
  /// and then returned the same instance, so every preloaded video reached
  /// its player already disposed (`value.isInitialized` stays true after
  /// `dispose()` in video_player 2.10.1, so nothing noticed).
  VideoPlayerController? takePreloadedController(String videoUrl) {
    return _preloadedControllers.remove(videoUrl);
  }

  /// Check if video is preloaded
  bool isVideoPreloaded(String videoUrl) {
    return _preloadedControllers.containsKey(videoUrl);
  }

  /// Remove and dispose a preloaded controller
  void removePreloadedController(String videoUrl) {
    final controller = _preloadedControllers.remove(videoUrl);
    if (controller != null) {
      try {
        controller.dispose();
        AppLogger.debug('Disposed preloaded controller for: $videoUrl');
      } catch (e) {
        AppLogger.debug('Error disposing preloaded controller: $e');
      }
    }
  }

  /// Clean up expired videos
  void _cleanupExpiredVideos() {
    final now = DateTime.now();
    final keysToRemove = <String>[];

    for (final entry in _preloadedControllers.entries) {
      // Remove controllers that haven't been used recently
      // This is a simple cleanup - can be enhanced with usage tracking
      if (entry.value.value.hasError) {
        keysToRemove.add(entry.key);
      }
    }

    for (final key in keysToRemove) {
      removePreloadedController(key);
    }

    AppLogger.debug('Cleaned up ${keysToRemove.length} expired videos');
  }

  /// Get preload statistics
  Map<String, dynamic> getPreloadStats() {
    return {
      'preloadedCount': _preloadedControllers.length,
      'preloadingCount': _preloadingVideos.length,
      'queueLength': _preloadQueue.length,
      'maxPreloaded': _maxPreloadedVideos,
    };
  }

  /// Clear all preloaded videos
  void clearAll() {
    for (final controller in _preloadedControllers.values) {
      try {
        controller.dispose();
      } catch (e) {
        AppLogger.debug('Error disposing controller: $e');
      }
    }
    _preloadedControllers.clear();
    _preloadQueue.clear();
    _preloadingVideos.clear();
  }

  /// Dispose the preloader
  void dispose() {
    _cleanupTimer?.cancel();
    clearAll();
    _isInitialized = false;
  }
}
