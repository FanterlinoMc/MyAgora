import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/video_optimization_providers.dart' as video_providers;
import '../services/cdn_integration_service.dart';
import '../services/network_handling_service.dart';
import '../services/optimized_video_player.dart';
import '../services/video_cache_service.dart';
import '../services/video_prefetch_service.dart';
import '../widgets/video_loading_indicators.dart';

/// Comprehensive example showing optimized video loading implementation
class OptimizedVideoExample extends ConsumerStatefulWidget {
  const OptimizedVideoExample({super.key});

  @override
  ConsumerState<OptimizedVideoExample> createState() =>
      _OptimizedVideoExampleState();
}

class _OptimizedVideoExampleState extends ConsumerState<OptimizedVideoExample> {
  late VideoCacheService _cacheService;
  late VideoPrefetchService _prefetchService;
  late NetworkHandlingService _networkService;
  late CDNIntegrationService _cdnService;

  String? _currentVideoUrl;
  String? _cachedVideoPath;
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initializeServices();
  }

  @override
  void dispose() {
    _networkService.dispose();
    _cacheService.clearCache();
    super.dispose();
  }

  /// Initialize all optimization services
  Future<void> _initializeServices() async {
    try {
      setState(() => _isLoading = true);

      // Initialize services
      _cacheService = VideoCacheService();
      _prefetchService = VideoPrefetchService();
      _networkService = NetworkHandlingService();
      _cdnService = CDNIntegrationService();

      await _cacheService.initialize();
      await _prefetchService.initialize();
      await _networkService.initialize();
      await _cdnService.initialize();

      setState(() => _isLoading = false);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = 'Failed to initialize services: $e';
      });
    }
  }

  /// Example: Pre-fetch video for instant playback
  Future<void> _prefetchVideo(String videoUrl) async {
    try {
      setState(() => _isLoading = true);

      // Get optimized CDN URL
      final optimizedUrl = await _cdnService.getOptimizedVideoUrl(
        videoUrl,
        enableCompression: true,
        quality: 'auto',
      );

      // Pre-fetch and cache the video
      final cachedPath = await _cacheService.preFetchVideo(optimizedUrl);

      if (cachedPath != null) {
        setState(() {
          _currentVideoUrl = videoUrl;
          _cachedVideoPath = cachedPath;
          _isLoading = false;
        });
      } else {
        throw Exception('Failed to cache video');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = 'Failed to prefetch video: $e';
      });
    }
  }

  /// Example: Load video with adaptive quality
  Future<void> _loadVideoWithAdaptiveQuality(String videoUrl) async {
    try {
      setState(() => _isLoading = true);

      // Get network quality
      final networkQuality = _networkService.networkQuality;

      // Get adaptive quality URL
      final adaptiveUrl = await _cdnService.getAdaptiveQualityUrl(
        videoUrl,
        networkQuality: networkQuality,
      );

      // Get cached path or download
      final videoPath = await _prefetchService.getVideoPath(adaptiveUrl);

      setState(() {
        _currentVideoUrl = videoUrl;
        _cachedVideoPath = videoPath;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = 'Failed to load video: $e';
      });
    }
  }

  /// Example: Batch pre-fetch multiple videos
  Future<void> _batchPrefetchVideos(List<String> videoUrls) async {
    try {
      setState(() => _isLoading = true);

      // Convert to DocumentSnapshot format for prefetch service
      final documents = videoUrls.asMap().entries.map((entry) {
        final index = entry.key;
        final url = entry.value;
        // For now, skip prefetching to avoid DocumentSnapshot complexity
        // TODO: Implement proper DocumentSnapshot creation
        throw UnimplementedError('DocumentSnapshot creation not implemented');
      }).toList();

      // Batch prefetch
      await _prefetchService.prefetchPostVideos(documents, 0);

      setState(() => _isLoading = false);
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = 'Failed to batch prefetch: $e';
      });
    }
  }

  /// Example: Handle network errors with retry
  Future<void> _handleNetworkError() async {
    if (_currentVideoUrl != null) {
      final success = await _networkService.handleNetworkError(
        'current_video',
        maxRetries: 3,
      );

      if (!success) {
        setState(() {
          _error = 'Network error: Unable to resume playback';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Optimized Video Example'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Service Status
            _buildServiceStatus(),

            const SizedBox(height: 20),

            // Network Status
            _buildNetworkStatus(),

            const SizedBox(height: 20),

            // Cache Statistics
            _buildCacheStatistics(),

            const SizedBox(height: 20),

            // Video Controls
            _buildVideoControls(),

            const SizedBox(height: 20),

            // Error Display
            if (_error != null) _buildErrorDisplay(),

            const SizedBox(height: 20),

            // Loading Indicator
            if (_isLoading) _buildLoadingIndicator(),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceStatus() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Service Status',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: Colors.green,
                ),
                const SizedBox(width: 8),
                const Text('Cache Service'),
              ],
            ),
            Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: Colors.green,
                ),
                const SizedBox(width: 8),
                const Text('Prefetch Service'),
              ],
            ),
            Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: Colors.green,
                ),
                const SizedBox(width: 8),
                const Text('Network Service'),
              ],
            ),
            Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: Colors.green,
                ),
                const SizedBox(width: 8),
                const Text('CDN Service'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNetworkStatus() {
    return Consumer(
      builder: (context, ref, child) {
        final isOnline = ref.watch(video_providers.isOnlineProvider);
        final networkQuality =
            ref.watch(video_providers.networkQualityProvider);

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Network Status',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      isOnline ? Icons.wifi : Icons.wifi_off,
                      color: isOnline ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 8),
                    Text(isOnline ? 'Online' : 'Offline'),
                  ],
                ),
                Row(
                  children: [
                    const Icon(Icons.speed),
                    const SizedBox(width: 8),
                    Text('Quality: $networkQuality'),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCacheStatistics() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _cacheService.getCacheStats(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16.0),
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }

        if (snapshot.hasError) {
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text('Error: ${snapshot.error}'),
            ),
          );
        }

        final stats = snapshot.data ?? {};
        final size = stats['size'] ?? 0;
        final files = stats['files'] ?? 0;
        final maxSize = stats['maxSize'] ?? 0;

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cache Statistics',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text('Files: $files'),
                Text('Size: ${(size / 1024 / 1024).toStringAsFixed(1)} MB'),
                Text(
                    'Max Size: ${(maxSize / 1024 / 1024).toStringAsFixed(1)} MB'),
                LinearProgressIndicator(
                  value: maxSize > 0 ? size / maxSize : 0,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildVideoControls() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Video Controls',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ElevatedButton(
                  onPressed: () =>
                      _prefetchVideo('https://example.com/video1.mp4'),
                  child: const Text('Prefetch Video'),
                ),
                ElevatedButton(
                  onPressed: () => _loadVideoWithAdaptiveQuality(
                      'https://example.com/video2.mp4'),
                  child: const Text('Adaptive Quality'),
                ),
                ElevatedButton(
                  onPressed: () => _batchPrefetchVideos([
                    'https://example.com/video1.mp4',
                    'https://example.com/video2.mp4',
                    'https://example.com/video3.mp4',
                  ]),
                  child: const Text('Batch Prefetch'),
                ),
                ElevatedButton(
                  onPressed: _handleNetworkError,
                  child: const Text('Handle Network Error'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    await _cacheService.clearCache();
                    setState(() {});
                  },
                  child: const Text('Clear Cache'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorDisplay() {
    return Card(
      color: Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            const Icon(Icons.error, color: Colors.red),
            const SizedBox(width: 8),
            Expanded(child: Text(_error!)),
            IconButton(
              onPressed: () => setState(() => _error = null),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Loading...',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
      ),
    );
  }
}

/// Example widget showing optimized video player usage
class OptimizedVideoPlayerExample extends ConsumerWidget {
  final String videoUrl;
  final String? postId;

  const OptimizedVideoPlayerExample({
    super.key,
    required this.videoUrl,
    this.postId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OptimizedVideoPlayer(
      videoUrl: videoUrl,
      postId: postId,
      autoPlay: true,
      looping: true,
      showControls: false,
      loadingWidget: VideoLoadingIndicator(
        videoUrl: videoUrl,
        statusText: 'Loading optimized video...',
        showThumbnail: true,
        showProgress: true,
      ),
      errorWidget: Container(
        color: Colors.black,
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error, color: Colors.white, size: 48),
              SizedBox(height: 16),
              Text(
                'Video failed to load',
                style: TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
      onControllerReady: (controller) {
        // Handle controller ready
        // Store controller reference
        print('Video controller ready: ${controller.dataSource}');
      },
      onError: (error) {
        // Handle video error
        // Handle video error
        print('Video error: $error');
      },
    );
  }
}

/// Example showing video thumbnail with loading states
class VideoThumbnailExample extends StatelessWidget {
  final String thumbnailUrl;
  final String videoUrl;
  final VoidCallback? onTap;

  const VideoThumbnailExample({
    super.key,
    required this.thumbnailUrl,
    required this.videoUrl,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return VideoThumbnail(
      thumbnailUrl: thumbnailUrl,
      videoUrl: videoUrl,
      width: 200,
      height: 200,
      onTap: onTap,
      showPlayButton: true,
      showLoadingOverlay: true,
    );
  }
}
