# Video Optimization Integration Guide

This guide will help you integrate the optimized video components into your existing ClowdStores app.

## 🚀 Step-by-Step Integration

### Step 1: Add Dependencies

First, add these dependencies to your `pubspec.yaml`:

```yaml
dependencies:
  flutter_cache_manager: ^3.3.1
  connectivity_plus: ^5.0.2
  cached_network_image: ^3.3.0
  lottie: ^2.7.0
  path_provider: ^2.1.1
  shared_preferences: ^2.2.2
```

### Step 2: Initialize Services in Main App

Update your `main.dart` to initialize the optimization services:

```dart
import 'services/video_cache_service.dart';
import 'services/video_prefetch_service.dart';
import 'services/network_handling_service.dart';
import 'services/cdn_integration_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize video optimization services
  await _initializeVideoOptimizations();

  runApp(MyApp());
}

Future<void> _initializeVideoOptimizations() async {
  try {
    // Initialize all optimization services
    final cacheService = VideoCacheService();
    final prefetchService = VideoPrefetchService();
    final networkService = NetworkHandlingService();
    final cdnService = CDNIntegrationService();

    await cacheService.initialize();
    await prefetchService.initialize();
    await networkService.initialize();
    await cdnService.initialize();

    print('Video optimization services initialized successfully');
  } catch (e) {
    print('Error initializing video optimizations: $e');
  }
}
```

### Step 3: Update Your Existing ReelsFeedScreen

Replace your current `ReelsFeedScreen` with the optimized version:

```dart
// In your routing or navigation
Navigator.of(context).push(
  MaterialPageRoute(
    builder: (_) => OptimizedReelsFeedScreen(
      posts: posts,
       initialIndex: index,
    ),
  ),
);
```

### Step 4: Update FeedPost Component

Update your `FeedPost` widget to use optimized video loading:

```dart
import '../services/optimized_video_player.dart';
import '../widgets/video_loading_indicators.dart';

class FeedPost extends ConsumerStatefulWidget {
  // ... existing code ...
}

class _FeedPostState extends ConsumerState<FeedPost> {
  // Replace VideoPlayerController with OptimizedVideoPlayer

  @override
  Widget build(BuildContext context) {
    return CloudCard(
      child: Column(
        children: [
          // Replace your existing video player with:
          if (widget.post.postVideo.isNotEmpty)
            OptimizedVideoPlayer(
              videoUrl: widget.post.postVideo,
              postId: widget.post.postId,
              autoPlay: _isVideoVisible,
              looping: true,
              showControls: false,
              loadingWidget: VideoLoadingIndicator(
                thumbnailUrl: widget.post.postImage.isNotEmpty
                    ? widget.post.postImage
                    : null,
                videoUrl: widget.post.postVideo,
                statusText: 'Loading video...',
                showThumbnail: true,
                showProgress: true,
              ),
              onControllerReady: (controller) {
                // Handle controller ready
                _videoController = controller;
              },
              onError: (error) {
                // Handle video error
                print('Video error: $error');
              },
            ),
          // ... rest of your existing UI
        ],
      ),
    );
  }
}
```

### Step 5: Add Network Status Indicator

Add a network status indicator to your app:

```dart
import 'providers/video_optimization_providers.dart';

class NetworkStatusIndicator extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(isOnlineProvider);
    final networkQuality = ref.watch(networkQualityProvider);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isOnline ? Colors.green : Colors.red,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOnline ? Icons.wifi : Icons.wifi_off,
            color: Colors.white,
            size: 16,
          ),
          SizedBox(width: 4),
          Text(
            isOnline ? networkQuality : 'Offline',
            style: TextStyle(color: Colors.white, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
```

### Step 6: Update Your App Bar

Add the network status indicator to your app bar:

```dart
AppBar(
  title: Text('ClowdStores'),
  actions: [
    NetworkStatusIndicator(),
    SizedBox(width: 8),
  ],
)
```

### Step 7: Pre-fetch Videos in Background

Add pre-fetching to your feed loading:

```dart
import 'services/video_prefetch_service.dart';

class YourFeedWidget extends ConsumerStatefulWidget {
  @override
  ConsumerState<YourFeedWidget> createState() => _YourFeedWidgetState();
}

class _YourFeedWidgetState extends ConsumerState<YourFeedWidget> {
  late VideoPrefetchService _prefetchService;

  @override
  void initState() {
    super.initState();
    _prefetchService = VideoPrefetchService();
  }

  void _loadPosts() async {
    // Your existing post loading logic
    final posts = await loadPosts();

    // Pre-fetch videos for better performance
    if (posts.isNotEmpty) {
      final documents = posts.asMap().entries.map((entry) {
        final index = entry.key;
        final post = entry.value;
        return DocumentSnapshot.fromMap({
          'id': post.postId,
          'data': post.toMap(),
        }, DocumentReference.fromMap({
          'path': 'posts/${post.postId}',
        }));
      }).toList();

      // Pre-fetch first 5 videos
      await _prefetchService.prefetchPostVideos(documents, 0);
    }
  }
}
```

## 🔧 Configuration Options

### Cache Settings
You can customize cache behavior by modifying the constants in `video_cache_service.dart`:

```dart
static const int _maxCacheSize = 500 * 1024 * 1024; // 500MB
static const Duration _cacheValidDuration = Duration(days: 7);
static const int _maxCacheFiles = 50;
```

### Network Quality Thresholds
Adjust network quality detection in `network_handling_service.dart`:

```dart
static const int fastThreshold = 500; // < 500ms = fast
static const int slowThreshold = 2000; // > 2000ms = slow
```

### CDN Settings
Configure CDN optimization in `cdn_integration_service.dart`:

```dart
static const Map<String, Map<String, dynamic>> qualityProfiles = {
  'high': {
    'resolution': '1080p',
    'bitrate': '5000k',
    'codec': 'h264',
  },
  // ... other quality profiles
};
```

## 📊 Monitoring and Analytics

### Add Performance Monitoring
```dart
import 'providers/video_optimization_providers.dart';

class VideoPerformanceMonitor extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cacheStats = ref.watch(videoCacheStatsProvider);
    final networkQuality = ref.watch(networkQualityProvider);

    return cacheStats.when(
      data: (stats) => Column(
        children: [
          Text('Cache: ${stats['files']} files'),
          Text('Size: ${(stats['size'] / 1024 / 1024).toStringAsFixed(1)} MB'),
          Text('Network: $networkQuality'),
        ],
      ),
      loading: () => CircularProgressIndicator(),
      error: (error, _) => Text('Error: $error'),
    );
  }
}
```

## 🎯 Migration Checklist

- [ ] Add required dependencies to `pubspec.yaml`
- [ ] Initialize services in `main.dart`
- [ ] Replace `ReelsFeedScreen` with `OptimizedReelsFeedScreen`
- [ ] Update `FeedPost` to use `OptimizedVideoPlayer`
- [ ] Add network status indicator
- [ ] Implement pre-fetching in feed loading
- [ ] Test on different network conditions
- [ ] Monitor cache performance
- [ ] Configure quality settings for your needs

## 🚨 Important Notes

1. **Backward Compatibility**: The optimized components are designed to work alongside your existing code
2. **Gradual Migration**: You can migrate components one by one
3. **Performance Monitoring**: Keep an eye on cache usage and network performance
4. **Testing**: Test on various network conditions (WiFi, 4G, 3G)
5. **Error Handling**: The optimized components include comprehensive error handling

## 🔍 Troubleshooting

### Common Issues:

1. **Videos not loading**
   - Check network connectivity
   - Verify Firebase Storage URLs
   - Check cache storage space

2. **Slow performance**
   - Enable pre-fetching
   - Check CDN configuration
   - Monitor network quality

3. **Memory issues**
   - Reduce cache size
   - Enable automatic cleanup
   - Monitor controller lifecycle

### Debug Information:
```dart
// Add this to your debug menu
void _showDebugInfo() {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Video Optimization Debug'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Cache Status: ${cacheService.getCacheStats()}'),
          Text('Network Quality: ${networkService.networkQuality}'),
          Text('CDN Performance: ${cdnService.getPerformanceMetrics()}'),
        ],
      ),
    ),
  );
}
```

This integration will significantly improve your video loading performance and user experience!
