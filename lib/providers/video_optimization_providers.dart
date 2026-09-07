import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../services/video_cache_service.dart';
import '../services/video_prefetch_service.dart';
import '../services/network_handling_service.dart';
import '../services/cdn_integration_service.dart';
import '../services/optimized_video_player.dart';

/// Video optimization state management with Riverpod providers

// =============================================================================
// CORE SERVICE PROVIDERS
// =============================================================================

/// Video cache service provider
final videoCacheServiceProvider = Provider<VideoCacheService>((ref) {
  return VideoCacheService();
});

/// Video prefetch service provider
final videoPrefetchServiceProvider = Provider<VideoPrefetchService>((ref) {
  return VideoPrefetchService();
});

/// Network handling service provider
final networkHandlingServiceProvider =
    ChangeNotifierProvider<NetworkHandlingService>((ref) {
  return NetworkHandlingService();
});

/// CDN integration service provider
final cdnIntegrationServiceProvider = Provider<CDNIntegrationService>((ref) {
  return CDNIntegrationService();
});

// =============================================================================
// VIDEO STATE PROVIDERS
// =============================================================================

/// Current video index provider
final currentVideoIndexProvider = StateProvider<int>((ref) => 0);

/// Video playback state provider
final videoPlaybackStateProvider =
    StateProvider<VideoPlaybackState?>((ref) => null);

/// Video mute state provider.
///
/// Web starts muted: browsers only allow autoplay on silent media, so feed
/// videos must begin silent for playback to start at all. The mute toggle is
/// itself a user gesture, so tapping it both unmutes and unblocks audio.
final isMutedProvider = StateProvider<bool>((ref) => kIsWeb);

/// Video pause state provider
final videoPausedProvider = StateProvider<bool>((ref) => false);

/// Video buffering state provider
final isVideoBufferingProvider = StateProvider<bool>((ref) => false);

/// Video error state provider
final videoErrorProvider = StateProvider<String?>((ref) => null);

/// Video loading progress provider
final videoLoadingProgressProvider = StateProvider<double>((ref) => 0.0);

// =============================================================================
// VIDEO CONTROLLER PROVIDERS
// =============================================================================

/// Optimized video controller provider for specific video
final optimizedVideoControllerProvider = StateNotifierProvider.family<
    OptimizedVideoControllerNotifier,
    Map<String, OptimizedVideoController>,
    String>((ref, postId) {
  return OptimizedVideoControllerNotifier();
});

/// Video controller provider for current video
final currentVideoControllerProvider =
    StateProvider<VideoPlayerController?>((ref) => null);

/// Video controllers map provider
final videoControllersProvider = StateNotifierProvider<VideoControllersNotifier,
    Map<int, VideoPlayerController?>>((ref) {
  return VideoControllersNotifier();
});

// =============================================================================
// NETWORK AND PERFORMANCE PROVIDERS
// =============================================================================

/// Network status provider
final networkStatusProvider = StreamProvider<List<ConnectivityResult>>((ref) {
  // Use connectivity_plus directly but also watch service for initialization
  return Connectivity().onConnectivityChanged;
});

/// Network quality provider
final networkQualityProvider = Provider<String>((ref) {
  final networkService = ref.watch(networkHandlingServiceProvider);
  return networkService.networkQuality;
});

/// Online status provider
final isOnlineProvider = Provider<bool>((ref) {
  final networkService = ref.watch(networkHandlingServiceProvider);
  return networkService.isOnline;
});

/// Video cache statistics provider
final videoCacheStatsProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  final cacheService = ref.watch(videoCacheServiceProvider);
  return await cacheService.getCacheStats();
});

/// CDN performance metrics provider
final cdnPerformanceProvider = StateProvider<Map<String, dynamic>>((ref) {
  final cdnService = ref.watch(cdnIntegrationServiceProvider);
  return cdnService.getPerformanceMetrics();
});

// =============================================================================
// VIDEO PREFETCHING PROVIDERS
// =============================================================================

/// Video prefetch status provider
final videoPrefetchStatusProvider =
    StateProvider<Map<String, String>>((ref) => {});

/// Prefetch progress provider
final prefetchProgressProvider =
    StateProvider<Map<String, double>>((ref) => {});

/// Prefetch queue provider
final prefetchQueueProvider =
    StateNotifierProvider<PrefetchQueueNotifier, List<String>>((ref) {
  return PrefetchQueueNotifier();
});

// =============================================================================
// VIDEO QUALITY AND ADAPTIVE STREAMING PROVIDERS
// =============================================================================

/// Video quality settings provider
final videoQualityProvider = StateProvider<String>((ref) => 'auto');

/// Adaptive streaming enabled provider
final adaptiveStreamingProvider = StateProvider<bool>((ref) => true);

/// Video compression settings provider
final videoCompressionProvider = StateProvider<Map<String, dynamic>>((ref) => {
      'enabled': true,
      'quality': 'medium',
      'format': 'h264',
    });

// =============================================================================
// VIDEO PLAYBACK CONTROL PROVIDERS
// =============================================================================

/// Video playback speed provider
final playbackSpeedProvider = StateProvider<double>((ref) => 1.0);

/// Video volume provider
final videoVolumeProvider = StateProvider<double>((ref) => 0.0);

/// Video looping provider
final videoLoopingProvider = StateProvider<bool>((ref) => true);

/// Auto-play provider
final autoPlayProvider = StateProvider<bool>((ref) => true);

/// Video controls visibility provider
final videoControlsVisibleProvider = StateProvider<bool>((ref) => true);

// =============================================================================
// VIDEO ANALYTICS AND MONITORING PROVIDERS
// =============================================================================

/// Video performance metrics provider
final videoPerformanceProvider = StateProvider<Map<String, dynamic>>((ref) => {
      'bufferHealth': 0.0,
      'droppedFrames': 0,
      'playbackStalls': 0,
      'averageBitrate': 0.0,
      'resolution': 'unknown',
    });

/// Video error tracking provider
final videoErrorTrackingProvider =
    StateNotifierProvider<VideoErrorTrackingNotifier, List<VideoError>>((ref) {
  return VideoErrorTrackingNotifier();
});

/// Video usage analytics provider
final videoAnalyticsProvider = StateProvider<Map<String, dynamic>>((ref) => {
      'totalVideosWatched': 0,
      'totalWatchTime': 0,
      'averageWatchTime': 0.0,
      'completionRate': 0.0,
    });

// =============================================================================
// NOTIFIER CLASSES
// =============================================================================

/// Video controllers notifier
class VideoControllersNotifier
    extends StateNotifier<Map<int, VideoPlayerController?>> {
  VideoControllersNotifier() : super({});

  void setController(int index, VideoPlayerController? controller) {
    state = Map.from(state)..[index] = controller;
  }

  void removeController(int index) {
    final controller = state[index];
    controller?.dispose();
    state = Map.from(state)..remove(index);
  }

  void clearAll() {
    for (final controller in state.values) {
      controller?.dispose();
    }
    state = {};
  }
}

/// Prefetch queue notifier
class PrefetchQueueNotifier extends StateNotifier<List<String>> {
  PrefetchQueueNotifier() : super([]);

  void addToQueue(String videoUrl) {
    if (!state.contains(videoUrl)) {
      state = [...state, videoUrl];
    }
  }

  void removeFromQueue(String videoUrl) {
    state = state.where((url) => url != videoUrl).toList();
  }

  void clearQueue() {
    state = [];
  }

  void reorderQueue(List<String> newOrder) {
    state = newOrder;
  }
}

/// Video error tracking notifier
class VideoErrorTrackingNotifier extends StateNotifier<List<VideoError>> {
  VideoErrorTrackingNotifier() : super([]);

  void addError(VideoError error) {
    state = [...state, error];
  }

  void clearErrors() {
    state = [];
  }

  List<VideoError> getErrorsByType(String type) {
    return state.where((error) => error.type == type).toList();
  }
}

// =============================================================================
// DATA CLASSES
// =============================================================================

/// Video playback state data class
class VideoPlaybackState {
  final int index;
  final Duration position;
  final bool isPlaying;
  final String videoUrl;
  final DateTime timestamp;

  VideoPlaybackState({
    required this.index,
    required this.position,
    required this.isPlaying,
    required this.videoUrl,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'index': index,
      'position': position.inMilliseconds,
      'isPlaying': isPlaying,
      'videoUrl': videoUrl,
      'timestamp': timestamp.millisecondsSinceEpoch,
    };
  }

  factory VideoPlaybackState.fromMap(Map<String, dynamic> map) {
    return VideoPlaybackState(
      index: map['index'] ?? 0,
      position: Duration(milliseconds: map['position'] ?? 0),
      isPlaying: map['isPlaying'] ?? false,
      videoUrl: map['videoUrl'] ?? '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] ?? 0),
    );
  }
}

/// Video error data class
class VideoError {
  final String type;
  final String message;
  final String videoUrl;
  final DateTime timestamp;
  final Map<String, dynamic>? metadata;

  VideoError({
    required this.type,
    required this.message,
    required this.videoUrl,
    required this.timestamp,
    this.metadata,
  });

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'message': message,
      'videoUrl': videoUrl,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'metadata': metadata,
    };
  }

  factory VideoError.fromMap(Map<String, dynamic> map) {
    return VideoError(
      type: map['type'] ?? 'unknown',
      message: map['message'] ?? '',
      videoUrl: map['videoUrl'] ?? '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] ?? 0),
      metadata: map['metadata'],
    );
  }
}

// =============================================================================
// UTILITY PROVIDERS
// =============================================================================

/// Video optimization settings provider
final videoOptimizationSettingsProvider =
    StateProvider<Map<String, dynamic>>((ref) => {
          'enablePreloading': true,
          'enableCaching': true,
          'enableCDN': true,
          'enableAdaptiveQuality': true,
          'maxCacheSize': 500 * 1024 * 1024, // 500MB
          'preloadDistance': 3,
          'bufferSize': 5,
          'retryAttempts': 3,
          'networkQualityThreshold': 'good',
        });

/// Video performance monitoring provider
final videoPerformanceMonitoringProvider = StateProvider<bool>((ref) => true);

/// Video analytics enabled provider
final videoAnalyticsEnabledProvider = StateProvider<bool>((ref) => true);
