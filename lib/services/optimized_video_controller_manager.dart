import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import '../helpers/app_logger.dart';
import 'enhanced_video_preloader.dart';
import 'user_interaction_service.dart';
import 'video_cache_service.dart';

/// Browsers reject `play()` on an audible element until the user has interacted
/// with the document. Muted playback is always permitted, so autoplay starts
/// silent on web and is unmuted once a real gesture has been recorded.
double initialAutoplayVolume(bool autoPlay) {
  if (!autoPlay) return 0.0;
  if (kIsWeb && !UserInteractionService().hasUserInteracted) return 0.0;
  return 1.0;
}

/// True when [error] is the browser's autoplay-policy rejection rather than a
/// real playback failure. Chrome renders the apostrophe in "didn't" as U+2019,
/// so match on stable substrings only.
bool isAutoplayBlockedError(Object? error) {
  final text = error?.toString().toLowerCase() ?? '';
  if (text.isEmpty) return false;
  return text.contains('notallowederror') ||
      text.contains('autoplay') ||
      (text.contains('play()') && text.contains('interact'));
}

/// Starts playback, swallowing an autoplay-policy rejection.
///
/// Returns false only when `play()` throws. Note that on web `play()` does not
/// throw: `video_player_web` catches the DOMException and re-emits it on the
/// controller's event stream, so a blocked autoplay surfaces later via
/// `value.hasError` with code `NotAllowedError` — see the handling in
/// RobustVideoPlayer._handleVideoError.
Future<bool> startPlaybackSafely(VideoPlayerController controller) async {
  try {
    await controller.play();
    return true;
  } catch (e) {
    if (isAutoplayBlockedError(e)) {
      AppLogger.debug('Autoplay blocked by browser policy; awaiting gesture');
      return false;
    }
    rethrow;
  }
}

/// Optimized video controller manager for reel performance
class OptimizedVideoControllerManager {
  static final OptimizedVideoControllerManager _instance =
      OptimizedVideoControllerManager._internal();
  factory OptimizedVideoControllerManager() => _instance;
  OptimizedVideoControllerManager._internal();

  final EnhancedVideoPreloader _preloader = EnhancedVideoPreloader();

  // Active controllers with LRU tracking
  final Map<String, VideoControllerWrapper> _activeControllers = {};
  final Map<String, DateTime> _lastAccess = {};

  // Performance settings
  static const int _maxActiveControllers = 5;
  static const Duration _controllerTimeout = Duration(minutes: 2);

  Timer? _cleanupTimer;
  bool _isInitialized = false;

  /// Initialize the controller manager
  Future<void> initialize() async {
    if (_isInitialized) return;

    await _preloader.initialize();

    // Start periodic cleanup
    _cleanupTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _cleanupInactiveControllers(),
    );

    _isInitialized = true;
    AppLogger.debug('Optimized video controller manager initialized');
  }

  /// Get or create a video controller with optimization
  Future<VideoPlayerController?> getController(
    String videoUrl, {
    bool autoPlay = true,
    bool looping = true,
  }) async {
    if (!_isInitialized) await initialize();

    // Check if we already have an active controller
    final cached = _activeControllers[videoUrl];
    if (cached != null && cached.disposed) {
      // Never hand out a controller this manager has disposed or scheduled
      // for disposal; drop the entry and create a fresh one below.
      _activeControllers.remove(videoUrl);
      _lastAccess.remove(videoUrl);
    }

    // A cached controller that has failed (a network blip, a bad read) stays
    // failed: handing it out again left the video broken for the session.
    // Unused, it is disposed and dropped, so a fresh one is taken or created
    // below. On screen, it is left to its player, and the checks below give
    // this request an untracked copy, as for any on-screen controller.
    // Checked once per call and never after creating, so a fresh controller
    // that fails again is returned as-is and the player's error UI and Retry
    // take over rather than a loop.
    final failed = _activeControllers[videoUrl];
    if (failed != null &&
        failed.usageCount <= 0 &&
        _hasPlaybackFailure(failed.controller)) {
      AppLogger.debug('Dropping failed cached controller for: $videoUrl');
      _disposeController(videoUrl);
    }

    // Check if we have a preloaded controller. Taken, not removed: the
    // preloader's `removePreloadedController` disposes, and until 2026-09-17
    // this branch called it and then returned the disposed instance.
    // An idle cached controller for the URL is reused first (below), so the
    // preload is only taken when there is none, or when the cached one is on
    // screen, in which case the preloaded copy serves as the concurrent
    // instance and is not tracked (its release disposes it, like a transient).
    // A cached entry is never overwritten, so none is orphaned.
    final existing = _activeControllers[videoUrl];
    final reuseCached = existing != null && existing.usageCount <= 0;
    if (reuseCached) {
      // A redundant preload of the same URL would otherwise hold one of the
      // preloader's three slots for good (its cleanup only drops errors), and
      // three of those stop preloading altogether. Disposing is right here:
      // this instance is not used.
      _preloader.removePreloadedController(videoUrl);
    }
    var preloadedController =
        reuseCached ? null : _preloader.takePreloadedController(videoUrl);
    if (preloadedController != null &&
        _hasPlaybackFailure(preloadedController)) {
      // Already taken out of the preloader, so dispose it here; never hand
      // out a preload that failed.
      AppLogger.debug('Discarding failed preloaded controller for: $videoUrl');
      try {
        preloadedController.dispose();
      } catch (e) {
        AppLogger.debug('Error disposing failed preloaded controller: $e');
      }
      preloadedController = null;
    }
    if (preloadedController != null) {
      AppLogger.debug('Using preloaded controller for: $videoUrl');

      if (existing == null) {
        // Track before any await, so a concurrent request for the same URL
        // sees it in use and takes a transient copy instead.
        _activeControllers[videoUrl] = VideoControllerWrapper(
          controller: preloadedController,
          videoUrl: videoUrl,
          createdAt: DateTime.now(),
          usageCount: 1,
        );
        _lastAccess[videoUrl] = DateTime.now();
      }

      // Configure for active use (the preloader always loops).
      await preloadedController.setLooping(looping);
      await preloadedController.setVolume(initialAutoplayVolume(autoPlay));
      if (autoPlay) {
        await startPlaybackSafely(preloadedController);
      }

      return preloadedController;
    }

    // Check if we already have an active controller
    if (_activeControllers.containsKey(videoUrl)) {
      _lastAccess[videoUrl] = DateTime.now();
      final wrapper = _activeControllers[videoUrl]!;

      // CRITICAL: A VideoPlayerController can only be rendered by one VideoPlayer widget at a time.
      // If it's already in use (usageCount > 0), we must create a new instance to avoid
      // 'Assertion failed: layer.dart:496' when multiple widgets try to attach the same texture layer.
      if (wrapper.usageCount > 0) {
        AppLogger.debug(
            'Controller in use for $videoUrl, creating concurrent instance');
        return await _createTransientController(videoUrl,
            autoPlay: autoPlay, looping: looping);
      }

      wrapper.usageCount++;
      return wrapper.controller;
    }

    // Create new controller if we have space
    if (_activeControllers.length < _maxActiveControllers) {
      return await _createNewController(videoUrl,
          autoPlay: autoPlay, looping: looping);
    }

    // Clean up oldest controller and create new one
    _cleanupOldestController();
    return await _createNewController(videoUrl,
        autoPlay: autoPlay, looping: looping);
  }

  /// True when [controller] has a real playback error. A browser autoplay
  /// rejection is excluded: video_player_web latches `NotAllowedError` on a
  /// controller that is otherwise fine, and a fresh controller would be
  /// refused the same way until a gesture.
  bool _hasPlaybackFailure(VideoPlayerController controller) {
    final value = controller.value;
    return value.hasError && !isAutoplayBlockedError(value.errorDescription);
  }

  /// Create a transient video controller that won't be cached in _activeControllers
  Future<VideoPlayerController?> _createTransientController(
    String videoUrl, {
    bool autoPlay = true,
    bool looping = true,
  }) async {
    try {
      final cacheService = VideoCacheService();
      String? videoPath;
      try {
        videoPath = await cacheService.getVideoPath(videoUrl);
      } catch (_) {}

      final controller = VideoPlayerController.networkUrl(
        Uri.parse(videoPath ?? videoUrl),
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true,
          allowBackgroundPlayback: false,
        ),
      );
      await controller.initialize().timeout(const Duration(seconds: 15));
      await controller.setLooping(looping);
      await controller.setVolume(initialAutoplayVolume(autoPlay));
      if (autoPlay) await startPlaybackSafely(controller);
      return controller;
    } catch (e) {
      AppLogger.debug('Failed to create transient controller: $e');
      return null;
    }
  }

  /// Create a new video controller and cache it
  Future<VideoPlayerController?> _createNewController(
    String videoUrl, {
    bool autoPlay = true,
    bool looping = true,
  }) async {
    try {
      AppLogger.debug('Creating new cached controller for: $videoUrl');

      // Create controller with optimized settings
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(videoUrl),
        videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true,
          allowBackgroundPlayback: false,
        ),
      );

      // Initialize with timeout
      await controller.initialize().timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw Exception('Video controller initialization timeout');
        },
      );

      // Configure controller
      await controller.setLooping(looping);
      await controller.setVolume(initialAutoplayVolume(autoPlay));

      if (autoPlay) {
        await startPlaybackSafely(controller);
      }

      // Track as active controller
      _activeControllers[videoUrl] = VideoControllerWrapper(
        controller: controller,
        videoUrl: videoUrl,
        createdAt: DateTime.now(),
        usageCount: 1, // Start with 1 usage
      );
      _lastAccess[videoUrl] = DateTime.now();

      return controller;
    } catch (e) {
      AppLogger.debug('Failed to create controller for $videoUrl: $e');
      return null;
    }
  }

  /// Release a controller back to the manager
  void releaseController(String videoUrl, VideoPlayerController controller) {
    if (_activeControllers.containsKey(videoUrl)) {
      final wrapper = _activeControllers[videoUrl]!;
      if (wrapper.controller == controller) {
        // Clamped: a double release must not leave a negative count, which
        // would let an on-screen controller be handed out twice or evicted.
        if (wrapper.usageCount > 0) wrapper.usageCount--;
        AppLogger.debug(
            'Released cached controller for $videoUrl (usageCount: ${wrapper.usageCount})');
        if (wrapper.usageCount <= 0) {
          _lastAccess[videoUrl] = DateTime.now();
        }
        return;
      }
    }

    // If we reach here, it was likely a transient/concurrent controller
    // which must be disposed immediately to release resources.
    try {
      controller.dispose();
      AppLogger.debug('Disposed transient controller for: $videoUrl');
    } catch (e) {
      AppLogger.debug('Error disposing transient controller: $e');
    }
  }

  /// Clean up inactive controllers
  void _cleanupInactiveControllers() {
    final now = DateTime.now();
    final keysToRemove = <String>[];

    for (final entry in _activeControllers.entries) {
      final lastAccess = _lastAccess[entry.key];
      if (lastAccess == null ||
          now.difference(lastAccess) > _controllerTimeout) {
        keysToRemove.add(entry.key);
      }
    }

    for (final key in keysToRemove) {
      _disposeController(key);
    }

    if (keysToRemove.isNotEmpty) {
      AppLogger.debug('Cleaned up ${keysToRemove.length} inactive controllers');
    }
  }

  /// Clean up the oldest controller
  void _cleanupOldestController() {
    if (_activeControllers.isEmpty) return;

    String? oldestKey;
    DateTime? oldestTime;

    for (final entry in _lastAccess.entries) {
      final wrapper = _activeControllers[entry.key];
      // Only consider controllers not in use
      if (wrapper != null && wrapper.usageCount <= 0) {
        if (oldestTime == null || entry.value.isBefore(oldestTime)) {
          oldestTime = entry.value;
          oldestKey = entry.key;
        }
      }
    }

    if (oldestKey != null) {
      _disposeController(oldestKey);
    }
  }

  /// Dispose a controller with web-safe handling
  void _disposeController(String videoUrl) {
    final wrapper = _activeControllers.remove(videoUrl);
    _lastAccess.remove(videoUrl);

    if (wrapper != null) {
      // Don't dispose if still in use
      if (wrapper.usageCount > 0) {
        AppLogger.debug(
            'Controller still in use, skipping disposal: $videoUrl');
        _activeControllers[videoUrl] = wrapper; // Put it back
        return;
      }

      // Marked before the (possibly delayed) dispose, so the wrapper reads as
      // gone from this point on.
      wrapper.disposed = true;

      try {
        // Web-specific disposal handling. An uninitialised controller is
        // disposed too: it used to be dropped from the maps undisposed, a
        // leak. `dispose()` waits for a pending create (video_player 2.10.1).
        if (kIsWeb) {
          // For web, add a small delay to prevent null reference errors
          Future.delayed(const Duration(milliseconds: 100), () {
            try {
              wrapper.controller.dispose();
              AppLogger.debug('Disposed controller for: $videoUrl');
            } catch (e) {
              AppLogger.debug('Error disposing controller on web: $e');
            }
          });
        } else {
          // For mobile, dispose immediately
          wrapper.controller.dispose();
          AppLogger.debug('Disposed controller for: $videoUrl');
        }
      } catch (e) {
        AppLogger.debug('Error disposing controller: $e');
      }
    }
  }

  /// Pause all active controllers
  void pauseAllControllers() {
    for (final wrapper in _activeControllers.values) {
      try {
        if (wrapper.controller.value.isPlaying) {
          wrapper.controller.pause();
        }
      } catch (e) {
        AppLogger.debug('Error pausing controller: $e');
      }
    }
  }

  /// Resume a specific controller
  Future<void> resumeController(String videoUrl) async {
    final wrapper = _activeControllers[videoUrl];
    if (wrapper != null && !wrapper.controller.value.isPlaying) {
      try {
        await wrapper.controller.play();
        _lastAccess[videoUrl] = DateTime.now();
      } catch (e) {
        AppLogger.debug('Error resuming controller: $e');
      }
    }
  }

  /// Get controller statistics
  Map<String, dynamic> getControllerStats() {
    return {
      'activeControllers': _activeControllers.length,
      'maxControllers': _maxActiveControllers,
      'preloadStats': _preloader.getPreloadStats(),
    };
  }

  /// Clear all controllers with web-safe handling
  ///
  /// No caller today. It disposes controllers that may still be on screen
  /// (the reason screens must never call it or [dispose]); every wrapper is
  /// marked [VideoControllerWrapper.disposed] so none is handed out again.
  void clearAll() {
    for (final wrapper in _activeControllers.values) {
      wrapper.disposed = true;
    }
    if (kIsWeb) {
      // For web, dispose controllers with staggered delays
      final controllersToDispose =
          List<VideoControllerWrapper>.from(_activeControllers.values);
      for (int i = 0; i < controllersToDispose.length; i++) {
        final wrapper = controllersToDispose[i];
        try {
          if (wrapper.controller.value.isInitialized) {
            Future.delayed(Duration(milliseconds: 50 * i), () {
              try {
                wrapper.controller.dispose();
              } catch (e) {
                AppLogger.debug('Error disposing controller: $e');
              }
            });
          }
        } catch (e) {
          AppLogger.debug('Error disposing controller: $e');
        }
      }
    } else {
      // For mobile, dispose immediately
      for (final wrapper in _activeControllers.values) {
        try {
          wrapper.controller.dispose();
        } catch (e) {
          AppLogger.debug('Error disposing controller: $e');
        }
      }
    }

    _activeControllers.clear();
    _lastAccess.clear();
  }

  /// Dispose the manager
  void dispose() {
    _cleanupTimer?.cancel();
    clearAll();
    _preloader.dispose();
    _isInitialized = false;
  }
}

/// Wrapper class for video controllers with metadata
class VideoControllerWrapper {
  final VideoPlayerController controller;
  final String videoUrl;
  final DateTime createdAt;
  int usageCount;

  /// True once the manager has disposed this controller or scheduled it for
  /// disposal. `value.isInitialized` cannot tell: video_player 2.10.1 leaves
  /// `value` untouched on `dispose()`.
  bool disposed = false;

  VideoControllerWrapper({
    required this.controller,
    required this.videoUrl,
    required this.createdAt,
    this.usageCount = 0,
  });
}
