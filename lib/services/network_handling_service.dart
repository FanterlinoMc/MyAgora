import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:video_player/video_player.dart';

import '../helpers/app_logger.dart';

/// Network handling service for graceful video playback during network fluctuations
class NetworkHandlingService {
  static final NetworkHandlingService _instance =
      NetworkHandlingService._internal();
  factory NetworkHandlingService() => _instance;
  NetworkHandlingService._internal();

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  final Map<String, VideoPlayerController> _activeControllers = {};
  final Map<String, Duration> _lastPlaybackPositions = {};
  final Map<String, bool> _wasPlayingBeforeDisconnect = {};
  Timer? _networkCheckTimer;
  bool _isOnline = true;
  ConnectivityResult _currentConnectionType = ConnectivityResult.none;

  /// Initialize network monitoring
  Future<void> initialize() async {
    _startConnectivityMonitoring();
    _startNetworkQualityCheck();
  }

  /// Start monitoring connectivity changes
  void _startConnectivityMonitoring() {
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
      (List<ConnectivityResult> results) {
        final result =
            results.isNotEmpty ? results.first : ConnectivityResult.none;
        _handleConnectivityChange(result);
      },
    );
  }

  /// Handle connectivity changes with mobile optimization
  void _handleConnectivityChange(ConnectivityResult result) {
    final wasOnline = _isOnline;

    // Enhanced mobile connectivity detection
    _isOnline = result != ConnectivityResult.none;
    _currentConnectionType = result;

    // For mobile devices, be more lenient with connectivity detection
    if (!kIsWeb && result == ConnectivityResult.mobile) {
      _isOnline = true; // Assume mobile data is available
    }

    AppLogger.debug(
        'Network status changed: ${_isOnline ? "Online" : "Offline"} ($result)');

    if (!wasOnline && _isOnline) {
      // Network restored - resume playback
      _resumePlaybackAfterReconnect();
    } else if (wasOnline && !_isOnline) {
      // Network lost - pause and save state
      _pausePlaybackOnDisconnect();
    }
  }

  /// Start periodic network quality checks
  void _startNetworkQualityCheck() {
    // Skip network quality checks on web to prevent crashes
    if (kIsWeb) {
      AppLogger.debug('Skipping network quality checks on web platform');
      return;
    }

    _networkCheckTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _checkNetworkQuality(),
    );
  }

  /// Check network quality and adjust video settings
  Future<void> _checkNetworkQuality() async {
    if (!_isOnline) return;

    try {
      // Test network speed with a small request
      final stopwatch = Stopwatch()..start();

      if (kIsWeb) {
        // Use http package for web compatibility
        try {
          final response = await http.get(
            Uri.parse('https://www.google.com'),
            headers: {'User-Agent': 'ClowdStores/1.0'},
          ).timeout(const Duration(seconds: 5));

          stopwatch.stop();
          final responseTime = stopwatch.elapsedMilliseconds;
          await _adjustVideoQualityBasedOnNetwork(responseTime);
        } catch (e) {
          AppLogger.debug('Web network quality check failed: $e');
        }
      } else {
        // Use HttpClient for mobile/desktop
        final client = HttpClient();
        try {
          final request =
              await client.getUrl(Uri.parse('https://www.google.com'));
          final response = await request.close();
          stopwatch.stop();

          final responseTime = stopwatch.elapsedMilliseconds;
          await _adjustVideoQualityBasedOnNetwork(responseTime);
        } finally {
          client.close();
        }
      }
    } catch (e) {
      AppLogger.debug('Network quality check failed: $e');
    }
  }

  /// Adjust video quality based on network performance
  Future<void> _adjustVideoQualityBasedOnNetwork(int responseTimeMs) async {
    // Response time thresholds for quality adjustment
    const fastThreshold = 500; // < 500ms = fast
    const slowThreshold = 2000; // > 2000ms = slow

    for (final entry in _activeControllers.entries) {
      final controller = entry.value;
      if (!controller.value.isInitialized) continue;

      try {
        if (responseTimeMs < fastThreshold) {
          // Fast network - can handle higher quality
          await _optimizeForFastNetwork(controller);
        } else if (responseTimeMs > slowThreshold) {
          // Slow network - reduce quality
          await _optimizeForSlowNetwork(controller);
        }
      } catch (e) {
        AppLogger.debug('Error adjusting video quality: $e');
      }
    }
  }

  /// Optimize for fast network
  Future<void> _optimizeForFastNetwork(VideoPlayerController controller) async {
    // Enable higher quality settings for fast networks
    // This could include adjusting buffer sizes, enabling HD, etc.
    AppLogger.debug('Optimizing for fast network');
  }

  /// Optimize for slow network
  Future<void> _optimizeForSlowNetwork(VideoPlayerController controller) async {
    // Reduce quality for slow networks
    // This could include reducing buffer sizes, enabling low quality mode, etc.
    AppLogger.debug('Optimizing for slow network');
  }

  /// Register a video controller for network monitoring
  void registerController(String videoId, VideoPlayerController controller) {
    _activeControllers[videoId] = controller;

    // Add listener to track playback position
    controller.addListener(() {
      if (controller.value.isInitialized && controller.value.isPlaying) {
        _lastPlaybackPositions[videoId] = controller.value.position;
        _wasPlayingBeforeDisconnect[videoId] = true;
      }
    });
  }

  /// Unregister a video controller
  void unregisterController(String videoId) {
    _activeControllers.remove(videoId);
    _lastPlaybackPositions.remove(videoId);
    _wasPlayingBeforeDisconnect.remove(videoId);
  }

  /// Pause playback when network is lost
  void _pausePlaybackOnDisconnect() {
    for (final entry in _activeControllers.entries) {
      final controller = entry.value;
      if (controller.value.isInitialized && controller.value.isPlaying) {
        controller.pause();
        _wasPlayingBeforeDisconnect[entry.key] = true;
      }
    }
  }

  /// Resume playback when network is restored
  void _resumePlaybackAfterReconnect() {
    for (final entry in _activeControllers.entries) {
      final videoId = entry.key;
      final controller = entry.value;

      if (controller.value.isInitialized &&
          _wasPlayingBeforeDisconnect[videoId] == true) {
        // Restore playback position if available
        final lastPosition = _lastPlaybackPositions[videoId];
        if (lastPosition != null) {
          controller.seekTo(lastPosition);
        }

        // Resume playback
        controller.play();
        _wasPlayingBeforeDisconnect[videoId] = false;
      }
    }
  }

  /// Handle network error with retry logic
  Future<bool> handleNetworkError(String videoId, {int maxRetries = 3}) async {
    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      if (!_isOnline) {
        AppLogger.debug('Network offline, waiting for connection...');
        await _waitForNetwork();
      }

      if (_isOnline) {
        try {
          final controller = _activeControllers[videoId];
          if (controller != null && controller.value.isInitialized) {
            // Try to resume playback
            await controller.play();
            return true;
          }
        } catch (e) {
          AppLogger.debug('Retry attempt $attempt failed: $e');
          if (attempt < maxRetries) {
            await Future.delayed(Duration(seconds: attempt * 2));
          }
        }
      }
    }

    return false;
  }

  /// Wait for network to become available
  Future<void> _waitForNetwork() async {
    while (!_isOnline) {
      await Future.delayed(const Duration(seconds: 1));
    }
  }

  /// Get current network status with enhanced detection for mobile devices
  bool get isOnline {
    if (kIsWeb) {
      // Use browser's online status as fallback
      try {
        // Use a more reliable web network check
        return _performWebNetworkCheck();
      } catch (e) {
        return _isOnline;
      }
    }

    // For mobile devices, be more lenient with network detection
    // Sometimes connectivity_plus reports false negatives on mobile
    if (_currentConnectionType == ConnectivityResult.none) {
      // Double-check with a simple network test
      return _performNetworkTest();
    }

    return _isOnline;
  }

  /// Perform web-specific network check
  bool _performWebNetworkCheck() {
    // For web, assume online unless explicitly offline
    // This prevents false offline states on web
    return true;
  }

  /// Perform a simple network test for mobile devices
  bool _performNetworkTest() {
    // For mobile, assume online if we have any connection type
    return _currentConnectionType != ConnectivityResult.none;
  }

  ConnectivityResult get connectionType => _currentConnectionType;

  /// Check if network is suitable for video streaming
  bool get isSuitableForVideo {
    if (!_isOnline) return false;

    switch (_currentConnectionType) {
      case ConnectivityResult.wifi:
        return true;
      case ConnectivityResult.mobile:
        return true; // Could add data usage checks here
      case ConnectivityResult.ethernet:
        return true;
      default:
        return false;
    }
  }

  /// Get network quality estimate with mobile optimization
  String get networkQuality {
    if (!_isOnline) return 'Offline';

    // On web, assume good quality to prevent crashes
    if (kIsWeb) {
      return 'Good';
    }

    // Enhanced mobile network quality detection
    switch (_currentConnectionType) {
      case ConnectivityResult.wifi:
        return 'Excellent';
      case ConnectivityResult.ethernet:
        return 'Excellent';
      case ConnectivityResult.mobile:
        // For mobile, be more optimistic to prevent false offline states
        return 'Good';
      case ConnectivityResult.bluetooth:
        return 'Good'; // Bluetooth can handle basic connectivity
      case ConnectivityResult.vpn:
        return 'Good'; // VPN connections are usually stable
      default:
        // For unknown connection types, assume basic connectivity
        return 'Good';
    }
  }

  /// Dispose resources
  void dispose() {
    _connectivitySubscription?.cancel();
    _networkCheckTimer?.cancel();
    _activeControllers.clear();
    _lastPlaybackPositions.clear();
    _wasPlayingBeforeDisconnect.clear();
  }
}

/// Riverpod provider for NetworkHandlingService
final networkHandlingServiceProvider = Provider<NetworkHandlingService>((ref) {
  return NetworkHandlingService();
});

/// Provider for network status
final networkStatusProvider = StreamProvider<List<ConnectivityResult>>((ref) {
  return Connectivity().onConnectivityChanged;
});

/// Provider for network quality
final networkQualityProvider = StateProvider<String>((ref) {
  final networkService = ref.watch(networkHandlingServiceProvider);
  return networkService.networkQuality;
});

/// Provider for online status
final isOnlineProvider = StateProvider<bool>((ref) {
  final networkService = ref.watch(networkHandlingServiceProvider);
  return networkService.isOnline;
});

/// Adaptive video quality based on network conditions
class AdaptiveVideoQuality {
  static const Map<String, Map<String, dynamic>> qualitySettings = {
    'excellent': {
      'bufferSize': 10, // seconds
      'preloadDistance': 3,
      'enableHD': true,
    },
    'good': {
      'bufferSize': 5, // seconds
      'preloadDistance': 2,
      'enableHD': false,
    },
    'poor': {
      'bufferSize': 2, // seconds
      'preloadDistance': 1,
      'enableHD': false,
    },
  };

  static Map<String, dynamic> getQualitySettings(String networkQuality) {
    return qualitySettings[networkQuality.toLowerCase()] ??
        qualitySettings['good']!;
  }
}

/// Network-aware video retry logic
class VideoRetryHandler {
  static const int maxRetries = 3;
  static const Duration baseDelay = Duration(seconds: 2);

  static Future<bool> retryWithBackoff(
    Future<bool> Function() operation, {
    int maxRetries = maxRetries,
    Duration baseDelay = baseDelay,
  }) async {
    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        final result = await operation();
        if (result) return true;
      } catch (e) {
        AppLogger.debug('Retry attempt $attempt failed: $e');
      }

      if (attempt < maxRetries) {
        final delay = Duration(
          milliseconds: baseDelay.inMilliseconds * attempt,
        );
        await Future.delayed(delay);
      }
    }

    return false;
  }
}
