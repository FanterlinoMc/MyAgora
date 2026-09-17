import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import '../helpers/app_logger.dart';

/// Service to synchronize video state between feed and reel pages
class VideoStateSyncService {
  static final VideoStateSyncService _instance =
      VideoStateSyncService._internal();
  factory VideoStateSyncService() => _instance;
  VideoStateSyncService._internal();

  // Current video state
  int _currentVideoIndex = 0;
  Duration _currentPosition = Duration.zero;
  bool _isPlaying = false;
  bool _isMuted = false;
  double _volume = 1.0;

  // Video controllers tracking
  final Map<String, VideoPlayerController> _activeControllers = {};
  final Map<String, StreamSubscription> _positionSubscriptions = {};

  // The listener this service attached for each id, kept with the controller
  // it was attached to. The reels screen reuses an id (`video_<index>`) with a
  // different controller on every visit, and the manager hands the same cached
  // controller to the feed, so a listener that is never removed stays on it
  // for good (the leak fixed 2026-09-17).
  final Map<String, _AttachedListener> _attachedListeners = {};

  // Listeners for state changes
  final List<VoidCallback> _stateListeners = [];
  final List<VoidCallback> _playbackListeners = [];

  // Navigation state
  bool _isInReelPage = false;
  bool _isInFeedPage = false;

  // State preservation
  final Map<int, VideoPlaybackState> _preservedStates = {};

  /// Initialize the sync service
  Future<void> initialize() async {
    AppLogger.debug('Video state sync service initialized');
  }

  /// Register a video controller for tracking
  void registerController(
      String controllerId, VideoPlayerController controller) {
    final existing = _attachedListeners[controllerId];
    if (existing != null && identical(existing.controller, controller)) {
      // Already registered: adding again would put a second listener on it.
      _activeControllers[controllerId] = controller;
      return;
    }
    // A different controller under a reused id: detach from the old one first.
    _detachListener(controllerId);
    _positionSubscriptions.remove(controllerId)?.cancel();

    _activeControllers[controllerId] = controller;

    // Listen to position changes
    void listener() {
      if (controller.value.isInitialized) {
        _currentPosition = controller.value.position;
        _isPlaying = controller.value.isPlaying;
        _notifyStateListeners();
      }
    }

    controller.addListener(listener);
    _attachedListeners[controllerId] = _AttachedListener(controller, listener);

    // Create a dummy subscription placeholder for tracking.
    // Use Stream.empty().listen(...) instead of creating a StreamController
    // to avoid allocating a controller that would need explicit closing.
    final subscription = Stream<void>.empty().listen((_) {});
    _positionSubscriptions[controllerId] = subscription;

    AppLogger.debug('Registered controller: $controllerId');
  }

  /// Unregister a video controller
  void unregisterController(String controllerId) {
    _detachListener(controllerId);
    _activeControllers.remove(controllerId);
    _positionSubscriptions[controllerId]?.cancel();
    _positionSubscriptions.remove(controllerId);

    AppLogger.debug('Unregistered controller: $controllerId');
  }

  /// Removes the listener this service attached under [controllerId], from the
  /// controller it was attached to. `removeListener` is a no-op on a disposed
  /// controller (video_player 2.10.1), so no guard is needed.
  void _detachListener(String controllerId) {
    final attached = _attachedListeners.remove(controllerId);
    if (attached == null) return;
    try {
      attached.controller.removeListener(attached.listener);
    } catch (e) {
      AppLogger.debug('Error removing sync listener for $controllerId: $e');
    }
  }

  /// Set current video index
  void setCurrentVideoIndex(int index) {
    _currentVideoIndex = index;
    _notifyStateListeners();
    AppLogger.debug('Current video index set to: $index');
  }

  /// Get current video index
  int get currentVideoIndex => _currentVideoIndex;

  /// Set playback state
  void setPlaybackState(bool isPlaying, {Duration? position, double? volume}) {
    _isPlaying = isPlaying;
    if (position != null) _currentPosition = position;
    if (volume != null) _volume = volume;

    _notifyPlaybackListeners();
    AppLogger.debug(
        'Playback state set: playing=$isPlaying, position=${position?.inSeconds}s');
  }

  /// Get current playback state
  bool get isPlaying => _isPlaying;
  Duration get currentPosition => _currentPosition;
  double get volume => _volume;

  /// Set mute state
  void setMuteState(bool isMuted) {
    _isMuted = isMuted;
    _volume = isMuted ? 0.0 : 1.0;
    _notifyPlaybackListeners();
    AppLogger.debug('Mute state set: $isMuted');
  }

  /// Get mute state
  bool get isMuted => _isMuted;

  /// Set navigation state
  void setNavigationState({bool? isInReelPage, bool? isInFeedPage}) {
    if (isInReelPage != null) _isInReelPage = isInReelPage;
    if (isInFeedPage != null) _isInFeedPage = isInFeedPage;

    AppLogger.debug(
        'Navigation state: reel=$_isInReelPage, feed=$_isInFeedPage');
  }

  /// Get navigation state
  bool get isInReelPage => _isInReelPage;
  bool get isInFeedPage => _isInFeedPage;

  /// Preserve video state for a specific index
  void preserveVideoState(int index, VideoPlaybackState state) {
    _preservedStates[index] = state;
    AppLogger.debug(
        'Preserved state for video $index: position=${state.position.inSeconds}s, playing=${state.isPlaying}');
  }

  /// Get preserved video state
  VideoPlaybackState? getPreservedVideoState(int index) {
    return _preservedStates[index];
  }

  /// Clear preserved state for a video
  void clearPreservedState(int index) {
    _preservedStates.remove(index);
    AppLogger.debug('Cleared preserved state for video $index');
  }

  /// Pause all active videos
  void pauseAllVideos() {
    for (final controller in _activeControllers.values) {
      if (controller.value.isInitialized && controller.value.isPlaying) {
        controller.pause();
      }
    }
    _isPlaying = false;
    _notifyPlaybackListeners();
    AppLogger.debug('Paused all videos');
  }

  /// Resume current video
  void resumeCurrentVideo() {
    final currentController = _getCurrentController();
    if (currentController != null && currentController.value.isInitialized) {
      currentController.play();
      _isPlaying = true;
      _notifyPlaybackListeners();
      AppLogger.debug('Resumed current video');
    }
  }

  /// Stop all videos (used when exiting reel page)
  void stopAllVideos() {
    for (final controller in _activeControllers.values) {
      if (controller.value.isInitialized) {
        controller.pause();
        controller.setVolume(0.0);
      }
    }
    _isPlaying = false;
    _isInReelPage = false;
    _notifyPlaybackListeners();
    AppLogger.debug('Stopped all videos');
  }

  /// Get current video controller
  VideoPlayerController? _getCurrentController() {
    // Try to find controller for current index
    final controllerId = 'video_$_currentVideoIndex';
    return _activeControllers[controllerId];
  }

  /// Sync state when navigating between pages
  void syncStateBetweenPages() {
    if (_isInReelPage && !_isInFeedPage) {
      // Coming from feed to reel - preserve feed state
      _preserveCurrentState();
    } else if (!_isInReelPage && _isInFeedPage) {
      // Coming from reel to feed - restore feed state
      _restoreCurrentState();
    }
  }

  /// Preserve current state
  void _preserveCurrentState() {
    final currentController = _getCurrentController();
    if (currentController != null && currentController.value.isInitialized) {
      final state = VideoPlaybackState(
        index: _currentVideoIndex,
        position: currentController.value.position,
        isPlaying: currentController.value.isPlaying,
        volume: currentController.value.volume,
      );
      preserveVideoState(_currentVideoIndex, state);
    }
  }

  /// Restore current state
  void _restoreCurrentState() {
    final preservedState = getPreservedVideoState(_currentVideoIndex);
    if (preservedState != null) {
      final currentController = _getCurrentController();
      if (currentController != null && currentController.value.isInitialized) {
        currentController.seekTo(preservedState.position);
        currentController.setVolume(preservedState.volume);
        if (preservedState.isPlaying) {
          currentController.play();
        }
      }
    }
  }

  /// Add state change listener
  void addStateListener(VoidCallback listener) {
    _stateListeners.add(listener);
  }

  /// Remove state change listener
  void removeStateListener(VoidCallback listener) {
    _stateListeners.remove(listener);
  }

  /// Add playback change listener
  void addPlaybackListener(VoidCallback listener) {
    _playbackListeners.add(listener);
  }

  /// Remove playback change listener
  void removePlaybackListener(VoidCallback listener) {
    _playbackListeners.remove(listener);
  }

  /// Notify state listeners
  void _notifyStateListeners() {
    for (final listener in _stateListeners) {
      try {
        listener();
      } catch (e) {
        AppLogger.debug('Error in state listener: $e');
      }
    }
  }

  /// Notify playback listeners
  void _notifyPlaybackListeners() {
    for (final listener in _playbackListeners) {
      try {
        listener();
      } catch (e) {
        AppLogger.debug('Error in playback listener: $e');
      }
    }
  }

  /// Get sync service statistics
  Map<String, dynamic> getSyncStats() {
    return {
      'currentVideoIndex': _currentVideoIndex,
      'isPlaying': _isPlaying,
      'isMuted': _isMuted,
      'currentPosition': _currentPosition.inSeconds,
      'activeControllers': _activeControllers.length,
      'preservedStates': _preservedStates.length,
      'isInReelPage': _isInReelPage,
      'isInFeedPage': _isInFeedPage,
    };
  }

  /// Clear all state
  void clearAllState() {
    for (final id in _attachedListeners.keys.toList()) {
      _detachListener(id);
    }
    _activeControllers.clear();
    _positionSubscriptions.forEach((_, subscription) => subscription.cancel());
    _positionSubscriptions.clear();
    _preservedStates.clear();
    _stateListeners.clear();
    _playbackListeners.clear();

    _currentVideoIndex = 0;
    _currentPosition = Duration.zero;
    _isPlaying = false;
    _isMuted = false;
    _volume = 1.0;
    _isInReelPage = false;
    _isInFeedPage = false;

    AppLogger.debug('Cleared all video state');
  }

  /// Dispose the service
  void dispose() {
    clearAllState();
  }
}

/// A listener and the controller it was added to.
class _AttachedListener {
  final VideoPlayerController controller;
  final VoidCallback listener;

  const _AttachedListener(this.controller, this.listener);
}

/// Video playback state data class
class VideoPlaybackState {
  final int index;
  final Duration position;
  final bool isPlaying;
  final double volume;

  VideoPlaybackState({
    required this.index,
    required this.position,
    required this.isPlaying,
    required this.volume,
  });
}
