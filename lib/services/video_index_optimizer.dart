import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../helpers/async_error_handler.dart';

/// Optimized video indexing service to manage video loading and memory usage
class VideoIndexOptimizer {
  static final VideoIndexOptimizer _instance = VideoIndexOptimizer._internal();
  factory VideoIndexOptimizer() => _instance;
  VideoIndexOptimizer._internal();

  // Video management
  final Map<String, VideoIndex> _videoIndexes = {};
  final Queue<String> _loadingQueue = Queue<String>();
  final Set<String> _currentlyLoading = {};

  // Performance settings
  static const int _maxConcurrentVideos = 2;
  static const int _maxCachedVideos = 5;
  static const Duration _videoTimeout = Duration(seconds: 30);

  // Memory management
  Timer? _cleanupTimer;
  int _totalMemoryUsage = 0;
  static const int _maxMemoryUsage = 100 * 1024 * 1024; // 100MB

  /// Initialize the optimizer
  void initialize() {
    _startCleanupTimer();
  }

  /// Start periodic cleanup timer
  void _startCleanupTimer() {
    _cleanupTimer?.cancel();
    _cleanupTimer = Timer.periodic(const Duration(minutes: 2), (timer) {
      _cleanupOldVideos();
    });
  }

  /// Get video index for a URL
  VideoIndex? getVideoIndex(String videoUrl) {
    return _videoIndexes[videoUrl];
  }

  /// Add video to loading queue
  Future<VideoIndex> loadVideo(String videoUrl, {String? postId}) async {
    // Check if already loaded
    if (_videoIndexes.containsKey(videoUrl)) {
      _videoIndexes[videoUrl]!.lastAccessed = DateTime.now();
      return _videoIndexes[videoUrl]!;
    }

    // Check if already loading
    if (_currentlyLoading.contains(videoUrl)) {
      // Wait for existing load to complete
      return _waitForVideoLoad(videoUrl);
    }

    // Add to queue
    _loadingQueue.add(videoUrl);
    _processLoadingQueue();

    return _waitForVideoLoad(videoUrl);
  }

  /// Wait for video to finish loading
  Future<VideoIndex> _waitForVideoLoad(String videoUrl) async {
    final errorHandler = AsyncErrorHandler();
    final completer = errorHandler.createCompleter<VideoIndex>(
        debugName: 'video_load_$videoUrl');
    Timer? pollTimer;

    try {
      // Poll until video is loaded
      pollTimer = errorHandler.createPeriodicTimer(
        const Duration(milliseconds: 100),
        (timer) {
          if (_videoIndexes.containsKey(videoUrl)) {
            timer.cancel();
            errorHandler.completeCompleter(completer, _videoIndexes[videoUrl]!,
                debugName: 'video_load_$videoUrl');
          } else if (!_currentlyLoading.contains(videoUrl) &&
              !_loadingQueue.contains(videoUrl)) {
            timer.cancel();
            errorHandler.completeCompleterError(
                completer, 'Video failed to load',
                debugName: 'video_load_$videoUrl');
          }
        },
        debugName: 'video_poll_$videoUrl',
      );

      return await errorHandler.safeExecute(
        () => completer.future,
        timeout: _videoTimeout,
        debugName: 'video_load_$videoUrl',
      );
    } catch (e) {
      errorHandler.cancelTimer(pollTimer, debugName: 'video_poll_$videoUrl');
      errorHandler.completeCompleterError(completer, e,
          debugName: 'video_load_$videoUrl');
      rethrow;
    }
  }

  /// Process loading queue
  void _processLoadingQueue() {
    while (_loadingQueue.isNotEmpty &&
        _currentlyLoading.length < _maxConcurrentVideos) {
      final videoUrl = _loadingQueue.removeFirst();
      _loadVideoAsync(videoUrl);
    }
  }

  /// Load video asynchronously
  Future<void> _loadVideoAsync(String videoUrl) async {
    if (_currentlyLoading.contains(videoUrl)) return;

    _currentlyLoading.add(videoUrl);

    try {
      // Simulate video loading with timeout
      await Future.delayed(const Duration(seconds: 2));

      // Create video index
      final videoIndex = VideoIndex(
        url: videoUrl,
        isLoaded: true,
        loadTime: DateTime.now(),
        lastAccessed: DateTime.now(),
        memoryUsage: _estimateMemoryUsage(videoUrl),
      );

      _videoIndexes[videoUrl] = videoIndex;
      _totalMemoryUsage += videoIndex.memoryUsage;

      // Cleanup if memory usage is too high
      if (_totalMemoryUsage > _maxMemoryUsage) {
        _cleanupOldVideos();
      }
    } catch (e) {
      print('Failed to load video $videoUrl: $e');
    } finally {
      _currentlyLoading.remove(videoUrl);
      _processLoadingQueue(); // Process next in queue
    }
  }

  /// Estimate memory usage for video
  int _estimateMemoryUsage(String videoUrl) {
    // Simple estimation based on URL length and typical video sizes
    return videoUrl.length * 1024; // 1KB per character (rough estimate)
  }

  /// Cleanup old videos to free memory
  void _cleanupOldVideos() {
    if (_videoIndexes.length <= _maxCachedVideos) return;

    // Sort by last accessed time
    final sortedVideos = _videoIndexes.entries.toList()
      ..sort((a, b) => a.value.lastAccessed.compareTo(b.value.lastAccessed));

    // Remove oldest videos
    final videosToRemove =
        sortedVideos.take(_videoIndexes.length - _maxCachedVideos);

    for (final entry in videosToRemove) {
      _totalMemoryUsage -= entry.value.memoryUsage;
      _videoIndexes.remove(entry.key);
    }

    if (kDebugMode) {
      print(
          'Cleaned up ${videosToRemove.length} videos. Memory usage: ${_totalMemoryUsage ~/ 1024}KB');
    }
  }

  /// Get loading statistics
  VideoLoadingStats getStats() {
    return VideoLoadingStats(
      totalVideos: _videoIndexes.length,
      loadingVideos: _currentlyLoading.length,
      queuedVideos: _loadingQueue.length,
      memoryUsage: _totalMemoryUsage,
      maxMemoryUsage: _maxMemoryUsage,
    );
  }

  /// Dispose resources
  void dispose() {
    _cleanupTimer?.cancel();
    _videoIndexes.clear();
    _loadingQueue.clear();
    _currentlyLoading.clear();
    _totalMemoryUsage = 0;
  }
}

/// Video index data structure
class VideoIndex {
  final String url;
  final bool isLoaded;
  final DateTime loadTime;
  DateTime lastAccessed;
  final int memoryUsage;

  VideoIndex({
    required this.url,
    required this.isLoaded,
    required this.loadTime,
    required this.lastAccessed,
    required this.memoryUsage,
  });
}

/// Video loading statistics
class VideoLoadingStats {
  final int totalVideos;
  final int loadingVideos;
  final int queuedVideos;
  final int memoryUsage;
  final int maxMemoryUsage;

  VideoLoadingStats({
    required this.totalVideos,
    required this.loadingVideos,
    required this.queuedVideos,
    required this.memoryUsage,
    required this.maxMemoryUsage,
  });

  double get memoryUsagePercentage => (memoryUsage / maxMemoryUsage) * 100;
}
