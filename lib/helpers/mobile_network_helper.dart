import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Mobile-specific network helper for better connectivity detection on smaller screens
class MobileNetworkHelper {
  static final MobileNetworkHelper _instance = MobileNetworkHelper._internal();
  factory MobileNetworkHelper() => _instance;
  MobileNetworkHelper._internal();

  bool _isOnline = true;
  ConnectivityResult _lastKnownResult = ConnectivityResult.none;
  Timer? _networkTestTimer;
  bool _isInitialized = false;

  /// Initialize mobile network monitoring
  Future<void> initialize() async {
    if (_isInitialized) {
      debugPrint('MobileNetworkHelper already initialized');
      return;
    }

    // Start periodic network tests for mobile devices
    if (!kIsWeb) {
      _networkTestTimer = Timer.periodic(
        const Duration(seconds: 30),
        (_) => _performNetworkTest(),
      );
    }

    _isInitialized = true;
    debugPrint('MobileNetworkHelper initialized');
  }

  /// Get current network status with mobile optimization
  bool get isOnline => _isOnline;

  /// Perform a simple network test for mobile devices
  Future<void> _performNetworkTest() async {
    try {
      // Test with a lightweight endpoint
      final response = await http.get(
        Uri.parse('https://www.google.com'),
        headers: {'User-Agent': 'myagoraz/1.0'},
      ).timeout(const Duration(seconds: 5));

      _isOnline = response.statusCode == 200;
    } catch (e) {
      // If network test fails, check connectivity result
      final results = await Connectivity().checkConnectivity();
      final result =
          results.isNotEmpty ? results.first : ConnectivityResult.none;

      // For mobile, be more optimistic about connectivity
      _isOnline = result != ConnectivityResult.none;
      _lastKnownResult = result;
    }
  }

  /// Check if network is suitable for mobile video streaming
  bool get isSuitableForVideo {
    if (!_isOnline) return false;

    // For mobile, be more lenient with video streaming requirements
    switch (_lastKnownResult) {
      case ConnectivityResult.wifi:
      case ConnectivityResult.ethernet:
        return true;
      case ConnectivityResult.mobile:
        return true; // Allow video on mobile data
      case ConnectivityResult.bluetooth:
        return false; // Bluetooth usually not suitable for video
      case ConnectivityResult.vpn:
        return true; // VPN connections can handle video
      default:
        return _isOnline; // Use basic online status
    }
  }

  /// Get network quality for mobile devices
  String get networkQuality {
    if (!_isOnline) return 'Offline';

    switch (_lastKnownResult) {
      case ConnectivityResult.wifi:
        return 'Excellent';
      case ConnectivityResult.ethernet:
        return 'Excellent';
      case ConnectivityResult.mobile:
        return 'Good'; // Mobile data is usually good enough
      case ConnectivityResult.vpn:
        return 'Good'; // VPN connections are usually stable
      default:
        return 'Good'; // Be optimistic for mobile
    }
  }

  /// Dispose resources
  void dispose() {
    _networkTestTimer?.cancel();
    _networkTestTimer = null;
  }
}
