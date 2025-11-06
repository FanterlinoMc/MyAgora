import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import '../helpers/app_logger.dart';
import 'enhanced_video_preloader.dart';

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

    // Check if we have a preloaded controller
    final preloadedController = _preloader.getPreloadedController(videoUrl);
    if (preloadedController != null) {
      AppLogger.debug('Using preloaded controller for: $videoUrl');
      _preloader.removePreloadedController(videoUrl);

      // Configure for active use
      await preloadedController.setVolume(autoPlay ? 1.0 : 0.0);
      if (autoPlay) {
        await preloadedController.play();
      }

      // Track as active controller
      _activeControllers[videoUrl] = VideoControllerWrapper(
        controller: preloadedController,
        videoUrl: videoUrl,
        createdAt: DateTime.now(),
      );
      _lastAccess[videoUrl] = DateTime.now();

      return preloadedController;
    }

    // Check if we already have an active controller
    if (_activeControllers.containsKey(videoUrl)) {
      _lastAccess[videoUrl] = DateTime.now();
      return _activeControllers[videoUrl]!.controller;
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

  /// Create a new video controller
  Future<VideoPlayerController?> _createNewController(
    String videoUrl, {
    bool autoPlay = true,
    bool looping = true,
  }) async {
    try {
      AppLogger.debug('Creating new controller for: $videoUrl');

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
      await controller.setVolume(autoPlay ? 1.0 : 0.0);

      if (autoPlay) {
        await controller.play();
      }

      // Track as active controller
      _activeControllers[videoUrl] = VideoControllerWrapper(
        controller: controller,
        videoUrl: videoUrl,
        createdAt: DateTime.now(),
      );
      _lastAccess[videoUrl] = DateTime.now();

      return controller;
    } catch (e) {
      AppLogger.debug('Failed to create controller for $videoUrl: $e');
      return null;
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
      if (oldestTime == null || entry.value.isBefore(oldestTime)) {
        oldestTime = entry.value;
        oldestKey = entry.key;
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
      try {
        // Check if controller is still valid
        if (!wrapper.controller.value.isInitialized) {
          AppLogger.debug(
              'Controller not initialized, skipping disposal: $videoUrl');
          return;
        }

        // Web-specific disposal handling
        if (kIsWeb) {
          // For web, add a small delay to prevent null reference errors
          Future.delayed(const Duration(milliseconds: 100), () {
            try {
              if (wrapper.controller.value.isInitialized) {
                wrapper.controller.dispose();
                AppLogger.debug('Disposed controller for: $videoUrl');
              }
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
  void clearAll() {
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

  VideoControllerWrapper({
    required this.controller,
    required this.videoUrl,
    required this.createdAt,
  });
}
