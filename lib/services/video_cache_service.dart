import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/app_logger.dart';

/// Enhanced video cache service with improved performance
class VideoCacheService {
  static final VideoCacheService _instance = VideoCacheService._internal();
  factory VideoCacheService() => _instance;
  VideoCacheService._internal();

  // Cache directory and settings
  Directory? _cacheDirectory;
  static const int _maxCacheSize = 500 * 1024 * 1024; // 500MB
  static const Duration _cacheExpiry = Duration(hours: 24);

  // Cache metadata
  final Map<String, DateTime> _cacheTimestamps = {};
  final Map<String, int> _cacheSizes = {};

  /// Initialize the enhanced cache service
  Future<void> initialize() async {
    try {
      if (kIsWeb) {
        AppLogger.debug(
            'VideoCacheService: Skipping directory initialization on web');
        return;
      }

      // Get cache directory
      _cacheDirectory = await getTemporaryDirectory();
      final videoCacheDir = Directory('${_cacheDirectory!.path}/video_cache');
      if (!await videoCacheDir.exists()) {
        await videoCacheDir.create(recursive: true);
      }
      _cacheDirectory = videoCacheDir;

      // Load cache metadata
      await _loadCacheMetadata();

      // Clean up expired cache
      await _cleanupExpiredCache();

      AppLogger.debug('Enhanced video cache service initialized');
    } catch (e) {
      AppLogger.debug('Error initializing video cache service: $e');
    }
  }

  /// Get optimized Firebase Storage download URL with caching
  Future<String> getOptimizedFirebaseUrl(String firebasePath) async {
    try {
      // Check if URL is already cached in SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final cachedUrlKey = 'firebase_url_$firebasePath';
      final cachedUrl = prefs.getString(cachedUrlKey);

      if (cachedUrl != null) {
        // Check if cached URL is still valid (not expired)
        final cachedTimeKey = 'firebase_url_time_$firebasePath';
        final cachedTime = prefs.getInt(cachedTimeKey);
        if (cachedTime != null) {
          final cacheAge = DateTime.now().millisecondsSinceEpoch - cachedTime;
          // Cache for 24 hours
          if (cacheAge < 24 * 60 * 60 * 1000) {
            return cachedUrl;
          }
        }
      }

      // Get fresh URL from Firebase Storage
      final ref = FirebaseStorage.instance.ref(firebasePath);
      final downloadUrl = await ref.getDownloadURL();

      // Cache the URL
      await prefs.setString(cachedUrlKey, downloadUrl);
      await prefs.setInt('firebase_url_time_$firebasePath',
          DateTime.now().millisecondsSinceEpoch);

      return downloadUrl;
    } catch (e) {
      AppLogger.warning('Error getting Firebase URL', e);
      rethrow;
    }
  }

  /// Pre-fetch video (simplified version)
  Future<String?> preFetchVideo(String videoUrl) async {
    try {
      // For now, just return the URL - can be expanded with actual caching later
      return videoUrl;
    } catch (e) {
      AppLogger.warning('Error pre-fetching video', e);
      return null;
    }
  }

  /// Check if video is cached
  Future<bool> isVideoCached(String videoUrl) async {
    try {
      // For now, always return false - can be expanded later
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Clear cache
  Future<void> clearCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      for (final key in keys) {
        if (key.startsWith('firebase_url_')) {
          await prefs.remove(key);
        }
      }
    } catch (e) {
      AppLogger.warning('Error clearing cache', e);
    }
  }

  /// Get video path (simplified version)
  Future<String?> getVideoPath(String videoUrl) async {
    try {
      // For now, just return the URL - can be expanded with actual caching later
      return videoUrl;
    } catch (e) {
      AppLogger.warning('Error getting video path', e);
      return null;
    }
  }

  /// Get cache statistics (simplified version)
  Future<Map<String, dynamic>> getCacheStats() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = prefs.getKeys();
      final cacheKeys =
          keys.where((key) => key.startsWith('firebase_url_')).toList();

      return {
        'cacheSize': cacheKeys.length,
        'cacheFileCount': cacheKeys.length,
        'cacheHitRate': 0.0,
      };
    } catch (e) {
      AppLogger.warning('Error getting cache stats', e);
      return {
        'cacheSize': 0,
        'cacheFileCount': 0,
        'cacheHitRate': 0.0,
      };
    }
  }

  /// Load cache metadata from SharedPreferences
  Future<void> _loadCacheMetadata() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final timestamps = prefs.getString('cache_timestamps');
      final sizes = prefs.getString('cache_sizes');

      if (timestamps != null) {
        // Parse timestamps (simplified implementation)
        // In a real implementation, you'd parse the JSON properly
      }

      if (sizes != null) {
        // Parse sizes (simplified implementation)
        // In a real implementation, you'd parse the JSON properly
      }
    } catch (e) {
      AppLogger.debug('Error loading cache metadata: $e');
    }
  }

  /// Clean up expired cache files
  Future<void> _cleanupExpiredCache() async {
    if (_cacheDirectory == null) return;

    try {
      final now = DateTime.now();
      final files = await _cacheDirectory!.list().toList();

      for (final file in files) {
        if (file is File) {
          final stat = await file.stat();
          final age = now.difference(stat.modified);

          if (age > _cacheExpiry) {
            await file.delete();
            AppLogger.debug('Deleted expired cache file: ${file.path}');
          }
        }
      }
    } catch (e) {
      AppLogger.debug('Error cleaning up expired cache: $e');
    }
  }

  /// Get cache size in bytes
  Future<int> getCacheSize() async {
    if (_cacheDirectory == null) return 0;

    try {
      int totalSize = 0;
      final files = await _cacheDirectory!.list().toList();

      for (final file in files) {
        if (file is File) {
          final stat = await file.stat();
          totalSize += stat.size;
        }
      }

      return totalSize;
    } catch (e) {
      AppLogger.debug('Error calculating cache size: $e');
      return 0;
    }
  }

  /// Get number of cached files
  Future<int> getCacheFileCount() async {
    if (_cacheDirectory == null) return 0;

    try {
      final files = await _cacheDirectory!.list().toList();
      return files.whereType<File>().length;
    } catch (e) {
      AppLogger.debug('Error counting cache files: $e');
      return 0;
    }
  }
}
