import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/app_logger.dart';

/// Initialize and manage Supabase client connection
/// This is a singleton that should be initialized once in main.dart
class SupabaseClientManager {
  static SupabaseClientManager? _instance;
  late SupabaseClient _client;
  bool _initialized = false;

  // Private constructor for singleton pattern
  SupabaseClientManager._();

  // Singleton accessor
  factory SupabaseClientManager() {
    _instance ??= SupabaseClientManager._();
    return _instance!;
  }

  // Get the Supabase client
  SupabaseClient get client {
    if (!_initialized) {
      throw Exception(
        'SupabaseClientManager must be initialized with initialize() before use',
      );
    }
    return _client;
  }

  // Get the auth session
  Session? get session => _client.auth.currentSession;

  // Get the current user ID
  String? get userId => _client.auth.currentUser?.id;

  // Get the current user
  User? get user => _client.auth.currentUser;

  // Check if user is authenticated
  bool get isAuthenticated => _client.auth.currentSession != null;

  /// Initialize Supabase with your project credentials
  /// Call this ONCE in main.dart before runApp()
  static Future<void> initialize({
    required String supabaseUrl,
    required String supabaseAnonKey,
  }) async {
    if (_instance?._initialized ?? false) {
      AppLogger.info('SupabaseClientManager already initialized, skipping...');
      return;
    }

    try {
      await Supabase.initialize(
        url: supabaseUrl,
        anonKey: supabaseAnonKey,
        // Enable debug mode in development
        debug: kDebugMode,
      );

      _instance ??= SupabaseClientManager._();
      _instance!._client = Supabase.instance.client;
      _instance!._initialized = true;

      AppLogger.info('SupabaseClientManager initialized successfully');

      // Listen to auth state changes
      _instance!._setupAuthListener();
    } catch (e) {
      AppLogger.error('Failed to initialize SupabaseClientManager: $e');
      rethrow;
    }
  }

  /// Reset the singleton (useful for testing)
  static void reset() {
    _instance = null;
  }

  /// Listen to auth state changes
  void _setupAuthListener() {
    _client.auth.onAuthStateChange.listen((data) {
      final event = data.event;
      AppLogger.debug('Auth state changed: $event');
    });
  }

  /// Get the PostgREST client for database operations
  PostgrestClient get rest => _client.rest;

  /// Get the Storage client for file uploads
  SupabaseStorageClient get storage => _client.storage;

  /// Get the Auth client for authentication operations
  GoTrueClient get auth => _client.auth;

  /// Check if the system is ready (tables exist)
  Future<bool> checkSystemReadiness() async {
    try {
      // Check for 'users' table specifically
      await _client.rest.from('users').select('id').limit(1);
      return true;
    } catch (e) {
      if (e is PostgrestException && e.code == 'PGRST205') {
        return false;
      }
      return true; // Other errors don't necessarily mean the table is missing
    }
  }

  /// Test the connection
  Future<bool> testConnection() async {
    try {
      await _client.rest.from('users').select().limit(1);
      return true;
    } catch (e) {
      AppLogger.error('Connection test failed: $e');
      return false;
    }
  }

  /// Sign out and reset
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
      AppLogger.info('User signed out');
    } catch (e) {
      AppLogger.error('Error signing out: $e');
      rethrow;
    }
  }
}
