import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/app_logger.dart';
import '../services/video_cache_service.dart';

/// Service for pre-fetching video URLs and optimizing video loading
class VideoPrefetchService {
  static final VideoPrefetchService _instance =
      VideoPrefetchService._internal();
  factory VideoPrefetchService() => _instance;
  VideoPrefetchService._internal();

  final VideoCacheService _cacheService = VideoCacheService();
  final Map<String, String> _urlCache = {};
  final Map<String, DateTime> _urlFetchTimes = {};
  Timer? _prefetchTimer;

  static const Duration _urlCacheValidDuration = Duration(hours: 1);
  static const int _maxPrefetchDistance = 3; // Pre-fetch 3 videos ahead

  /// Initialize the prefetch service
  Future<void> initialize() async {
    await _cacheService.initialize();
    _startPrefetchTimer();
  }

  /// Pre-fetch video URLs for a list of posts
  Future<void> prefetchPostVideos(
      List<DocumentSnapshot> posts, int currentIndex) async {
    try {
      final prefetchIndices = _getPrefetchIndices(currentIndex, posts.length);
      final futures = <Future>[];

      for (final index in prefetchIndices) {
        if (index < posts.length) {
          futures.add(_prefetchSinglePost(posts[index]));
        }
      }

      // Execute prefetching in parallel
      await Future.wait(futures, eagerError: false);
    } catch (e) {
      AppLogger.debug('Error prefetching videos: $e');
    }
  }

  /// Pre-fetch a single post's video
  Future<void> _prefetchSinglePost(DocumentSnapshot post) async {
    try {
      final postData = post.data() as Map<String, dynamic>?;
      final videoUrl = postData?['postVideo'] as String?;
      final postId = post.id;

      if (videoUrl == null || videoUrl.isEmpty) return;

      // Check if URL is already cached and valid
      if (_isUrlCacheValid(videoUrl)) return;

      // Get download URL from Firebase Storage if needed
      String downloadUrl = videoUrl;
      if (videoUrl.contains('firebasestorage.googleapis.com')) {
        downloadUrl = await _getOptimizedDownloadUrl(videoUrl);
      }

      // Cache the URL
      _urlCache[videoUrl] = downloadUrl;
      _urlFetchTimes[videoUrl] = DateTime.now();

      // Pre-fetch the video file
      await _cacheService.preFetchVideo(downloadUrl);
    } catch (e) {
      AppLogger.debug('Error prefetching single post: $e');
    }
  }

  /// Get optimized download URL with CDN and compression settings
  Future<String> _getOptimizedDownloadUrl(String videoUrl) async {
    try {
      // If it's already a download URL, return as is
      if (videoUrl.startsWith('http')) {
        return videoUrl;
      }

      // Extract reference path from Firebase Storage URL
      final ref = FirebaseStorage.instance.refFromURL(videoUrl);

      // Get download URL with optimized parameters
      return await ref.getDownloadURL();
    } catch (e) {
      AppLogger.debug('Error getting optimized download URL: $e');
      return videoUrl; // Fallback to original URL
    }
  }

  /// Get indices to prefetch based on current position
  List<int> _getPrefetchIndices(int currentIndex, int totalPosts) {
    final indices = <int>[];

    // Pre-fetch next videos
    for (int i = 1; i <= _maxPrefetchDistance; i++) {
      final nextIndex = currentIndex + i;
      if (nextIndex < totalPosts) {
        indices.add(nextIndex);
      }
    }

    // Also prefetch previous video for smooth backward navigation
    if (currentIndex > 0) {
      indices.add(currentIndex - 1);
    }

    return indices;
  }

  /// Check if URL cache is still valid
  bool _isUrlCacheValid(String videoUrl) {
    final fetchTime = _urlFetchTimes[videoUrl];
    if (fetchTime == null) return false;

    return DateTime.now().difference(fetchTime) < _urlCacheValidDuration;
  }

  /// Get cached video path or download URL
  Future<String?> getVideoPath(String videoUrl, {String? postId}) async {
    try {
      // Check URL cache first
      String downloadUrl = _urlCache[videoUrl] ?? videoUrl;

      // Get cached file path
      final cachedPath = await _cacheService.getVideoPath(downloadUrl);
      if (cachedPath != null) {
        return cachedPath;
      }

      // If not cached, return the download URL for streaming
      return downloadUrl;
    } catch (e) {
      AppLogger.debug('Error getting video path: $e');
      return videoUrl; // Fallback to original URL
    }
  }

  /// Check if video is available locally
  Future<bool> isVideoCached(String videoUrl, {String? postId}) async {
    try {
      String downloadUrl = _urlCache[videoUrl] ?? videoUrl;
      return await _cacheService.isVideoCached(downloadUrl);
    } catch (e) {
      return false;
    }
  }

  /// Start background prefetch timer
  void _startPrefetchTimer() {
    _prefetchTimer?.cancel();
    _prefetchTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => _cleanupExpiredUrls(),
    );
  }

  /// Clean up expired URL cache
  void _cleanupExpiredUrls() {
    final now = DateTime.now();
    final expiredUrls = <String>[];

    for (final entry in _urlFetchTimes.entries) {
      if (now.difference(entry.value) > _urlCacheValidDuration) {
        expiredUrls.add(entry.key);
      }
    }

    for (final url in expiredUrls) {
      _urlCache.remove(url);
      _urlFetchTimes.remove(url);
    }
  }

  /// Dispose resources
  void dispose() {
    _prefetchTimer?.cancel();
    _urlCache.clear();
    _urlFetchTimes.clear();
  }

  /// Get service statistics
  Map<String, dynamic> getStats() {
    return {
      'cachedUrls': _urlCache.length,
      'urlCacheValidDuration': _urlCacheValidDuration.inMinutes,
      'maxPrefetchDistance': _maxPrefetchDistance,
    };
  }
}

/// Riverpod provider for VideoPrefetchService
final videoPrefetchServiceProvider = Provider<VideoPrefetchService>((ref) {
  return VideoPrefetchService();
});

/// Provider for video cache statistics
final videoCacheStatsProvider =
    FutureProvider<Map<String, dynamic>>((ref) async {
  final cacheService = VideoCacheService();
  return await cacheService.getCacheStats();
});
