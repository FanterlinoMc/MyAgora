import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';
import 'push/push_token_service.dart';

class FirebaseService {
  static bool _isInitialized = false;
  static bool _isInitializing = false;

  /// Initialize Firebase with proper error handling
  static Future<void> initialize() async {
    // Prevent multiple simultaneous initialization attempts
    if (_isInitializing) {
      debugPrint('Firebase initialization already in progress, waiting...');
      while (_isInitializing) {
        await Future.delayed(const Duration(milliseconds: 100));
      }
      return;
    }

    if (_isInitialized) {
      debugPrint('Firebase already initialized');
      return;
    }

    _isInitializing = true;

    try {
      // Check if Firebase is already initialized
      if (Firebase.apps.isNotEmpty) {
        // Get the existing app
        Firebase.app();
        _isInitialized = true;
        debugPrint('Firebase already initialized, using existing app');
        return;
      }

      // Initialize Firebase
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _isInitialized = true;
      debugPrint('Firebase initialized successfully');
    } catch (e) {
      if (e.toString().contains('duplicate-app')) {
        // Handle duplicate app error
        try {
          Firebase.app();
          _isInitialized = true;
          debugPrint(
              'Firebase duplicate app error handled, using existing app');
        } catch (appError) {
          debugPrint('Failed to get existing Firebase app: $appError');
          _isInitialized = false;
        }
      } else {
        debugPrint('Firebase initialization error: $e');
        _isInitialized = false;
      }
    } finally {
      _isInitializing = false;
      if (_isInitialized) {
        // FCM needs Firebase, so this is the first moment a device can ask for
        // its push token. Started here rather than from `main.dart` (the lead's
        // file) because every path that leaves Firebase initialised runs this
        // `finally`, including the "already initialised" and "duplicate-app"
        // ones. `start()` is idempotent, never throws, and returns at once in
        // the FCM background isolate, where Supabase does not exist.
        PushTokenService.instance.start();
      }
    }
  }

  /// Get Firebase app instance
  static FirebaseApp getApp() {
    try {
      return Firebase.app();
    } catch (e) {
      debugPrint('Error getting Firebase app: $e');
      rethrow;
    }
  }

  /// Check if Firebase is initialized
  static bool get isInitialized => _isInitialized;

  /// Reset initialization state (useful for testing)
  static void reset() {
    _isInitialized = false;
    _isInitializing = false;
  }
}
