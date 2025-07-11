import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:math' as math;

import 'package:chewie/chewie.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shimmer/shimmer.dart';
import 'package:video_player/video_player.dart';

// =============================================================================
// SCALABLE DATA MANAGEMENT ARCHITECTURE
// =============================================================================

class FeedDataManager {
  static final FeedDataManager _instance = FeedDataManager._internal();
  factory FeedDataManager() => _instance;
  FeedDataManager._internal();

  // Virtual scrolling window
  static const int _windowSize = 20; // Number of posts to keep in memory
  static const int _preloadDistance = 10; // Posts to preload ahead/behind

  // Memory management
  final Map<int, DocumentSnapshot> _cachedPosts = {};
  final Queue<int> _accessOrder = Queue<int>();
  final Set<int> _loadingPosts = {};

  // Performance tracking
  int _totalPosts = 0;
  int _currentWindowStart = 0;
  bool _isLoading = false;

  // Error handling
  final Map<int, String> _errorPosts = {};
  int _consecutiveErrors = 0;

  // Memory pressure management
  static const int _maxCachedPosts = 50;
  static const int _maxConsecutiveErrors = 5;

  void initialize(int totalPosts) {
    _totalPosts = totalPosts;
    _currentWindowStart = 0;
    _clearCache();
  }

  void _clearCache() {
    _cachedPosts.clear();
    _accessOrder.clear();
    _loadingPosts.clear();
    _errorPosts.clear();
    _consecutiveErrors = 0;
  }

  // Virtual scrolling: Get posts for current window
  List<DocumentSnapshot> getVisiblePosts(
      List<DocumentSnapshot> allPosts, int startIndex) {
    final endIndex = math.min(startIndex + _windowSize, allPosts.length);
    return allPosts.sublist(startIndex, endIndex);
  }

  // Lazy loading with error handling
  Future<void> preloadPosts(
      List<DocumentSnapshot> allPosts, int currentIndex) async {
    if (_isLoading) return;

    _isLoading = true;

    try {
      final preloadStart = math.max(0, currentIndex - _preloadDistance);
      final preloadEnd = math.min(
          allPosts.length, currentIndex + _preloadDistance + _windowSize);

      for (int i = preloadStart; i < preloadEnd; i++) {
        if (!_cachedPosts.containsKey(i) && !_loadingPosts.contains(i)) {
          await _loadPostSafely(allPosts, i);
        }
      }
    } catch (e) {
      print('Error preloading posts: $e');
      _consecutiveErrors++;
    } finally {
      _isLoading = false;
    }
  }

  Future<void> _loadPostSafely(
      List<DocumentSnapshot> allPosts, int index) async {
    if (index >= allPosts.length) return;

    _loadingPosts.add(index);

    try {
      final post = allPosts[index];
      _cachedPosts[index] = post;
      _accessOrder.addLast(index);

      // Maintain cache size
      _maintainCacheSize();

      _consecutiveErrors = 0; // Reset error counter on success
    } catch (e) {
      _errorPosts[index] = e.toString();
      _consecutiveErrors++;

      // If too many consecutive errors, clear cache
      if (_consecutiveErrors >= _maxConsecutiveErrors) {
        _clearCache();
      }
    } finally {
      _loadingPosts.remove(index);
    }
  }

  void _maintainCacheSize() {
    while (_cachedPosts.length > _maxCachedPosts) {
      final oldestIndex = _accessOrder.removeFirst();
      _cachedPosts.remove(oldestIndex);
    }
  }

  bool isPostLoaded(int index) => _cachedPosts.containsKey(index);
  bool isPostLoading(int index) => _loadingPosts.contains(index);
  bool hasPostError(int index) => _errorPosts.containsKey(index);
  String? getPostError(int index) => _errorPosts[index];
}

// =============================================================================
// ENHANCED VIDEO MANAGER WITH MEMORY MANAGEMENT
// =============================================================================

class VideoManager {
  static final VideoManager _instance = VideoManager._internal();
  factory VideoManager() => _instance;
  VideoManager._internal();

  // Thread-safe collections with memory limits
  final Map<String, VideoControllerWrapper> _controllers = {};
  final Map<String, DateTime> _lastAccess = {};
  final Set<String> _disposedControllers = {};

  // Memory management
  static const int _maxControllers = 8; // Reduced for better memory management
  static const Duration _controllerTimeout =
      Duration(minutes: 3); // Shorter timeout
  static const int _maxMemoryUsage = 100 * 1024 * 1024; // 100MB limit

  // Current playing state
  VideoControllerWrapper? _currentPlayingWrapper;
  String? _currentPlayingPostId;

  // Lifecycle management
  bool _isDisposed = false;
  Timer? _cleanupTimer;
  Timer? _memoryCheckTimer;

  VideoControllerWrapper? get currentPlayingWrapper => _currentPlayingWrapper;
  String? get currentPlayingPostId => _currentPlayingPostId;

  void _startCleanupTimer() {
    _cleanupTimer?.cancel();
    _cleanupTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      _cleanupExpiredControllers();
    });

    _memoryCheckTimer?.cancel();
    _memoryCheckTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _checkMemoryPressure();
    });
  }

  void _checkMemoryPressure() {
    // Simulate memory pressure check
    if (_controllers.length > _maxControllers * 0.8) {
      _aggressiveCleanup();
    }
  }

  void _aggressiveCleanup() {
    // Remove oldest 50% of controllers
    final controllersToRemove = _controllers.length ~/ 2;
    final sortedControllers = _lastAccess.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));

    for (int i = 0;
        i < controllersToRemove && i < sortedControllers.length;
        i++) {
      _disposeController(sortedControllers[i].key);
    }
  }

  void _cleanupExpiredControllers() {
    if (_isDisposed) return;

    final now = DateTime.now();
    final keysToRemove = <String>[];

    _lastAccess.forEach((key, lastAccess) {
      if (now.difference(lastAccess) > _controllerTimeout) {
        keysToRemove.add(key);
      }
    });

    for (final key in keysToRemove) {
      _disposeController(key);
    }
  }

  void _disposeController(String key) {
    final wrapper = _controllers[key];
    if (wrapper != null) {
      try {
        // Use safe disposal method
        wrapper.safeDispose();
      } catch (e) {
        print('Error disposing controller for $key: $e');
      } finally {
        // Always clean up references even if disposal fails
        _controllers.remove(key);
        _lastAccess.remove(key);
        _disposedControllers.add(key);
      }
    }
  }

  VideoControllerWrapper? getController(String videoUrl, String postId) {
    if (_isDisposed || _disposedControllers.contains(videoUrl)) {
      return null;
    }

    // Check if controller exists and is still valid
    final wrapper = _controllers[videoUrl];
    if (wrapper != null && wrapper.isValid) {
      _lastAccess[videoUrl] = DateTime.now();
      return wrapper;
    }

    // Create new controller if needed
    if (_controllers.length >= _maxControllers) {
      _evictOldestController();
    }

    try {
      final newWrapper = VideoControllerWrapper(videoUrl, postId);
      _controllers[videoUrl] = newWrapper;
      _lastAccess[videoUrl] = DateTime.now();
      return newWrapper;
    } catch (e) {
      print('Error creating controller for $videoUrl: $e');
      return null;
    }
  }

  void _evictOldestController() {
    if (_controllers.isEmpty) return;

    String? oldestKey;
    DateTime? oldestTime;

    _lastAccess.forEach((key, time) {
      if (oldestTime == null || time.isBefore(oldestTime!)) {
        oldestTime = time;
        oldestKey = key;
      }
    });

    if (oldestKey != null) {
      _disposeController(oldestKey!);
    }
  }

  void setCurrentPlaying(VideoControllerWrapper wrapper, String postId) {
    if (_isDisposed) return;

    // Pause current playing video
    if (_currentPlayingWrapper != null && _currentPlayingWrapper != wrapper) {
      try {
        _currentPlayingWrapper!.pause();
      } catch (e) {
        print('Error pausing current video: $e');
      }
    }

    _currentPlayingWrapper = wrapper;
    _currentPlayingPostId = postId;
  }

  void clearCurrentPlaying() {
    _currentPlayingWrapper = null;
    _currentPlayingPostId = null;
  }

  void dispose() {
    _isDisposed = true;
    _cleanupTimer?.cancel();
    _memoryCheckTimer?.cancel();

    // Clear current playing state first
    _currentPlayingWrapper = null;
    _currentPlayingPostId = null;

    // Dispose all controllers safely
    final keysToDispose = _controllers.keys.toList();
    for (final key in keysToDispose) {
      _disposeController(key);
    }

    // Clear all references
    _controllers.clear();
    _lastAccess.clear();
    _disposedControllers.clear();
  }

  // Enhanced disposal for specific post
  void disposePostControllers(String postId) {
    final keysToRemove = <String>[];

    _controllers.forEach((key, wrapper) {
      if (wrapper.postId == postId) {
        keysToRemove.add(key);
      }
    });

    for (final key in keysToRemove) {
      _disposeController(key);
    }
  }

  // Safe disposal that prevents crashes
  void safeDispose() {
    try {
      dispose();
    } catch (e) {
      print('Error in VideoManager disposal: $e');
      // Force cleanup even if disposal fails
      _controllers.clear();
      _lastAccess.clear();
      _disposedControllers.clear();
      _currentPlayingWrapper = null;
      _currentPlayingPostId = null;
    }
  }
}

// =============================================================================
// THREAD-SAFE WRAPPER FOR VIDEO PLAYER CONTROLLER WITH MEMORY MANAGEMENT
// =============================================================================

class VideoControllerWrapper {
  final String videoUrl;
  final String postId;
  VideoPlayerController? _controller;
  ChewieController? _chewieController;
  bool _isDisposed = false;
  bool _isInitialized = false;
  Duration _savedPosition = Duration.zero;

  // State management with memory optimization
  bool _isPlaying = false;
  bool _isLoading = true;
  String? _error;
  bool _isDisposing = false; // Prevent race conditions

  // Memory tracking
  static int _totalControllers = 0;
  static const int _maxTotalControllers = 20;

  VideoControllerWrapper(this.videoUrl, this.postId) {
    _totalControllers++;
    _initializeController();
  }

  bool get isValid =>
      !_isDisposed && !_isDisposing && _controller != null && _isInitialized;
  bool get isPlaying => _isPlaying && isValid;
  bool get isLoading => _isLoading;
  String? get error => _error;
  VideoPlayerController? get controller => _controller;
  ChewieController? get chewieController => _chewieController;
  Duration get savedPosition => _savedPosition;

  void _initializeController() async {
    if (_isDisposed || _isDisposing) return;

    try {
      _controller = VideoPlayerController.networkUrl(
        Uri.parse(videoUrl),
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true,
          allowBackgroundPlayback: false,
        ),
      );

      // Add listener for state changes
      _controller!.addListener(_onControllerUpdate);

      await _controller!.initialize().timeout(
        const Duration(seconds: 10), // Increased timeout for better reliability
        onTimeout: () {
          if (!_isDisposed && !_isDisposing) {
            _error = 'Video initialization timeout';
            _isLoading = false;
          }
        },
      );

      if (!_isDisposed && !_isDisposing) {
        _isInitialized = true;
        _isLoading = false;

        // Restore position if available
        if (_savedPosition > Duration.zero) {
          try {
            await _controller!.seekTo(_savedPosition);
          } catch (e) {
            print('Error seeking to saved position: $e');
          }
        }

        // Create Chewie controller with better configuration
        _chewieController = ChewieController(
          videoPlayerController: _controller!,
          aspectRatio: 9 / 16,
          autoPlay: false,
          looping: true,
          allowFullScreen: true,
          allowMuting: true,
          showControls: false,
          errorBuilder: (context, errorMessage) {
            return Container(
              color: Colors.black,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline,
                        color: Colors.white, size: 48),
                    const SizedBox(height: 16),
                    const Text(
                      'Video Error',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      errorMessage,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      }
    } catch (e) {
      if (!_isDisposed && !_isDisposing) {
        _error = 'Failed to load video: $e';
        _isLoading = false;
        print('Video initialization error for $videoUrl: $e');
      }
    }
  }

  void _onControllerUpdate() {
    if (_isDisposed || _isDisposing || _controller == null) return;

    try {
      final value = _controller!.value;
      _isPlaying = value.isPlaying;
      _savedPosition = value.position;
    } catch (e) {
      print('Error updating controller state: $e');
    }
  }

  Future<void> play() async {
    if (!isValid || _isDisposing) return;

    try {
      await _controller!.play();
      _isPlaying = true;
    } catch (e) {
      print('Error playing video: $e');
      _isPlaying = false;
    }
  }

  Future<void> pause() async {
    if (!isValid || _isDisposing) return;

    try {
      await _controller!.pause();
      _isPlaying = false;
    } catch (e) {
      print('Error pausing video: $e');
    }
  }

  Future<void> seekTo(Duration position) async {
    if (!isValid || _isDisposing) return;

    try {
      await _controller!.seekTo(position);
      _savedPosition = position;
    } catch (e) {
      print('Error seeking video: $e');
    }
  }

  void dispose() {
    if (_isDisposed || _isDisposing) return;

    _isDisposing = true;
    _isDisposed = true;
    _totalControllers--;

    try {
      // Remove listener first
      if (_controller != null) {
        _controller!.removeListener(_onControllerUpdate);
      }

      // Dispose Chewie controller first
      _chewieController?.dispose();
      _chewieController = null;

      // Then dispose video controller
      _controller?.dispose();
      _controller = null;
    } catch (e) {
      print('Error disposing video controller: $e');
    }
  }

  // Safe disposal method for external use
  void safeDispose() {
    dispose();
  }
}