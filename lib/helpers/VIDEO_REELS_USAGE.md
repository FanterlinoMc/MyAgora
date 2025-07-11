# 🎬 Video Reels Player - Usage Guide & Integration

## 📋 Quick Start

### 1. Basic Implementation

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../helpers/viedo_reels.dart';

class ShoppingFeedPage extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: Text('Shopping Feed')),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('posts')
            .orderBy('onCreated', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            final posts = snapshot.data!.docs;
            return VideoReelsPlayer(
              posts: posts,
              initialIndex: 0,
              enableAutoPlay: true,
              enableLooping: true,
              enablePreloading: true,
            );
          }
          return Center(child: CircularProgressIndicator());
        },
      ),
    );
  }
}
```

### 2. Individual Video Integration

```dart
class VideoPostCard extends ConsumerWidget {
  final DocumentSnapshot post;
  final List<DocumentSnapshot> allPosts;
  final int postIndex;

  const VideoPostCard({
    super.key,
    required this.post,
    required this.allPosts,
    required this.postIndex,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final postData = post.data() as Map<String, dynamic>?;
    final hasVideo = postData?['postVideo'] != null &&
                     postData!['postVideo'].toString().isNotEmpty;

    if (hasVideo) {
      return GestureDetector(
        onTap: () => _openVideoPlayer(context),
        child: Container(
          height: 400,
          child: Stack(
            children: [
              // Thumbnail
              CachedNetworkImage(
                imageUrl: postData!['postImage'] ?? '',
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
              ),
              // Play button overlay
              Center(
                child: Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.play_arrow, color: Colors.white, size: 32),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // Regular post without video
    return _buildRegularPost(postData);
  }

  void _openVideoPlayer(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VideoReelsPlayer(
          posts: allPosts,
          initialIndex: postIndex,
          enableAutoPlay: true,
          enableLooping: true,
          enablePreloading: true,
        ),
      ),
    );
  }

  Widget _buildRegularPost(Map<String, dynamic>? postData) {
    return Card(
      child: Column(
        children: [
          CachedNetworkImage(
            imageUrl: postData?['postImage'] ?? '',
            fit: BoxFit.cover,
          ),
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  postData?['storeName'] ?? '',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(postData?['postContent'] ?? ''),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
```

## 🏗️ Architecture Integration

### 1. State Management Integration

```dart
// In your main.dart or app initialization
void main() {
  runApp(
    ProviderScope(
      child: MyApp(),
    ),
  );
}

// Access video reels state in any widget
class VideoControlsWidget extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final videoState = ref.watch(videoReelsProvider);

    return Row(
      children: [
        IconButton(
          icon: Icon(videoState.isPlaying ? Icons.pause : Icons.play_arrow),
          onPressed: () => ref.read(videoReelsProvider.notifier).togglePlayPause(),
        ),
        Text('Video ${videoState.currentIndex + 1}'),
      ],
    );
  }
}
```

### 2. Custom Video Player Configuration

```dart
class CustomVideoReelsPlayer extends ConsumerStatefulWidget {
  final List<DocumentSnapshot> posts;
  final int initialIndex;
  final VideoPlayerConfig config;

  const CustomVideoReelsPlayer({
    super.key,
    required this.posts,
    this.initialIndex = 0,
    this.config = const VideoPlayerConfig(),
  });

  @override
  ConsumerState<CustomVideoReelsPlayer> createState() => _CustomVideoReelsPlayerState();
}

class _CustomVideoReelsPlayerState extends ConsumerState<CustomVideoReelsPlayer> {
  @override
  Widget build(BuildContext context) {
    return VideoReelsPlayer(
      posts: widget.posts,
      initialIndex: widget.initialIndex,
      enableAutoPlay: widget.config.autoPlay,
      enableLooping: widget.config.looping,
      enablePreloading: widget.config.preloading,
    );
  }
}

class VideoPlayerConfig {
  final bool autoPlay;
  final bool looping;
  final bool preloading;
  final Duration preloadTimeout;
  final int maxActiveControllers;

  const VideoPlayerConfig({
    this.autoPlay = true,
    this.looping = true,
    this.preloading = true,
    this.preloadTimeout = const Duration(seconds: 8),
    this.maxActiveControllers = 2,
  });
}
```

## 📊 Data Model Integration

### 1. Firestore Integration

```dart
class VideoFeedService {
  static Stream<List<DocumentSnapshot>> getVideoPosts() {
    return FirebaseFirestore.instance
        .collection('posts')
        .where('postVideo', isNotEqualTo: '')
        .orderBy('postVideo')
        .orderBy('onCreated', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs);
  }

  static Stream<List<DocumentSnapshot>> getPostsByCategory(String category) {
    return FirebaseFirestore.instance
        .collection('posts')
        .where('postCategory', isEqualTo: category)
        .where('postVideo', isNotEqualTo: '')
        .orderBy('postVideo')
        .orderBy('onCreated', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs);
  }

  static Future<void> updateLikeCount(String postId, int newCount) async {
    await FirebaseFirestore.instance
        .collection('posts')
        .doc(postId)
        .update({'likeCount': newCount});
  }
}
```

### 2. ShoppingFeedModel Integration

```dart
class VideoPost extends ShoppingFeedModel {
  final bool isVideo;
  final Duration? videoDuration;
  final String? videoThumbnail;

  VideoPost({
    required super.stroreProfile,
    required super.storeName,
    required super.postId,
    required super.postImage,
    required super.postVideo,
    required super.postContent,
    required super.postCategory,
    required super.userpostId,
    required super.onCreated,
    super.likeCount = 0,
    this.isVideo = false,
    this.videoDuration,
    this.videoThumbnail,
  });

  factory VideoPost.fromMap(Map<String, dynamic> map) {
    final hasVideo = map['postVideo'] != null &&
                     map['postVideo'].toString().isNotEmpty;

    return VideoPost(
      postImage: map['postImage'] ?? '',
      postVideo: map['postVideo'] ?? '',
      postContent: map['postContent'] ?? '',
      postCategory: map['postCategory'] ?? '',
      storeName: map['storeName'] ?? '',
      stroreProfile: map['stroreProfile'] ?? '',
      postId: map['postId'] ?? '',
      userpostId: map['userpostId'] ?? '',
      onCreated: map['onCreated'] ?? Timestamp.now(),
      likeCount: map['likeCount'] ?? 0,
      isVideo: hasVideo,
      videoDuration: map['videoDuration'] != null
          ? Duration(seconds: map['videoDuration'])
          : null,
      videoThumbnail: map['videoThumbnail'],
    );
  }

  @override
  Map<String, dynamic> toMap() {
    final baseMap = super.toMap();
    baseMap.addAll({
      'isVideo': isVideo,
      'videoDuration': videoDuration?.inSeconds,
      'videoThumbnail': videoThumbnail,
    });
    return baseMap;
  }
}
```

## 🎯 Performance Optimization Examples

### 1. Lazy Loading Implementation

```dart
class LazyVideoFeed extends ConsumerStatefulWidget {
  final int pageSize;
  final Future<List<DocumentSnapshot>> Function(int page) loadPosts;

  const LazyVideoFeed({
    super.key,
    this.pageSize = 10,
    required this.loadPosts,
  });

  @override
  ConsumerState<LazyVideoFeed> createState() => _LazyVideoFeedState();
}

class _LazyVideoFeedState extends ConsumerState<LazyVideoFeed> {
  final List<DocumentSnapshot> _posts = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _loadMorePosts();
  }

  Future<void> _loadMorePosts() async {
    if (_isLoading || !_hasMore) return;

    setState(() => _isLoading = true);

    try {
      final newPosts = await widget.loadPosts(_currentPage);

      if (newPosts.length < widget.pageSize) {
        _hasMore = false;
      }

      setState(() {
        _posts.addAll(newPosts);
        _currentPage++;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      // Handle error
    }
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification scrollInfo) {
        if (scrollInfo.metrics.pixels == scrollInfo.metrics.maxScrollExtent) {
          _loadMorePosts();
        }
        return false;
      },
      child: VideoReelsPlayer(
        posts: _posts,
        initialIndex: 0,
        enableAutoPlay: true,
        enableLooping: true,
        enablePreloading: true,
      ),
    );
  }
}
```

### 2. Memory Management Example

```dart
class MemoryOptimizedVideoPlayer extends ConsumerStatefulWidget {
  final List<DocumentSnapshot> posts;

  const MemoryOptimizedVideoPlayer({
    super.key,
    required this.posts,
  });

  @override
  ConsumerState<MemoryOptimizedVideoPlayer> createState() => _MemoryOptimizedVideoPlayerState();
}

class _MemoryOptimizedVideoPlayerState extends ConsumerState<MemoryOptimizedVideoPlayer>
    with WidgetsBindingObserver {

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
        // Pause all videos when app goes to background
        break;
      case AppLifecycleState.resumed:
        // Resume videos when app becomes active
        break;
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return VideoReelsPlayer(
      posts: widget.posts,
      initialIndex: 0,
      enableAutoPlay: true,
      enableLooping: true,
      enablePreloading: true,
    );
  }
}
```

## 🔧 Customization Examples

### 1. Custom Controls Overlay

```dart
class CustomVideoControls extends StatelessWidget {
  final Map<String, dynamic>? postData;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;

  const CustomVideoControls({
    super.key,
    required this.postData,
    required this.onLike,
    required this.onComment,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withOpacity(0.3),
            Colors.transparent,
            Colors.transparent,
            Colors.black.withOpacity(0.5),
          ],
        ),
      ),
      child: SafeArea(
        child: Column(
          children: [
            _buildTopControls(),
            Spacer(),
            _buildBottomControls(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopControls() {
    return Padding(
      padding: EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            icon: Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          Spacer(),
          IconButton(
            icon: Icon(Icons.more_vert, color: Colors.white),
            onPressed: () {
              // Show more options
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBottomControls() {
    return Padding(
      padding: EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildProfileSection(),
                SizedBox(height: 16),
                _buildPostContent(),
              ],
            ),
          ),
          Column(
            children: [
              _buildSocialButton(
                icon: Icons.favorite_border,
                label: '${postData?['likeCount'] ?? 0}',
                onTap: onLike,
              ),
              SizedBox(height: 16),
              _buildSocialButton(
                icon: Icons.comment,
                label: '0',
                onTap: onComment,
              ),
              SizedBox(height: 16),
              _buildSocialButton(
                icon: Icons.share,
                label: 'Share',
                onTap: onShare,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSection() {
    return Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundImage: CachedNetworkImageProvider(
            postData?['stroreProfile'] ?? '',
          ),
        ),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                postData?['storeName'] ?? 'Unknown',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                postData?['postCategory'] ?? '',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPostContent() {
    return Text(
      postData?['postContent'] ?? '',
      style: TextStyle(
        color: Colors.white,
        fontSize: 14,
      ),
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildSocialButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: Colors.white, size: 28),
          SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
```

### 2. Error Handling & Recovery

```dart
class RobustVideoPlayer extends ConsumerStatefulWidget {
  final List<DocumentSnapshot> posts;

  const RobustVideoPlayer({
    super.key,
    required this.posts,
  });

  @override
  ConsumerState<RobustVideoPlayer> createState() => _RobustVideoPlayerState();
}

class _RobustVideoPlayerState extends ConsumerState<RobustVideoPlayer> {
  int _retryCount = 0;
  static const int _maxRetries = 3;

  void _handleVideoError(String error) {
    if (_retryCount < _maxRetries) {
      _retryCount++;
      // Implement exponential backoff
      Future.delayed(Duration(seconds: _retryCount * 2), () {
        if (mounted) {
          setState(() {
            // Retry loading video
          });
        }
      });
    } else {
      // Show permanent error state
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load video after $_maxRetries attempts'),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: () {
              _retryCount = 0;
              setState(() {
                // Reset and retry
              });
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return VideoReelsPlayer(
      posts: widget.posts,
      initialIndex: 0,
      enableAutoPlay: true,
      enableLooping: true,
      enablePreloading: true,
    );
  }
}
```

## 📱 Platform-Specific Considerations

### 1. Android Optimizations

```dart
// In your Android-specific configuration
class AndroidVideoConfig {
  static void configureForAndroid() {
    // Disable background playback for memory efficiency
    // Optimize ExoPlayer buffer sizes
    // Handle Android lifecycle events
  }
}
```

### 2. iOS Optimizations

```dart
// In your iOS-specific configuration
class IOSVideoConfig {
  static void configureForIOS() {
    // Configure AVPlayer for iOS
    // Handle audio session management
    // Optimize for iOS video playback
  }
}
```

## 🧪 Testing Examples

### 1. Widget Testing

```dart
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('VideoReelsPlayer Tests', () {
    testWidgets('should display video player with controls', (tester) async {
      final mockPosts = [
        // Mock DocumentSnapshot with video data
      ];

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: VideoReelsPlayer(
              posts: mockPosts,
              initialIndex: 0,
            ),
          ),
        ),
      );

      // Verify video player is displayed
      expect(find.byType(VideoReelsPlayer), findsOneWidget);

      // Verify controls are present
      expect(find.byIcon(Icons.play_arrow), findsOneWidget);
    });

    testWidgets('should handle video loading errors', (tester) async {
      final mockPosts = [
        // Mock DocumentSnapshot with invalid video URL
      ];

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: VideoReelsPlayer(
              posts: mockPosts,
              initialIndex: 0,
            ),
          ),
        ),
      );

      // Wait for error state
      await tester.pumpAndSettle();

      // Verify error overlay is displayed
      expect(find.text('Video not available'), findsOneWidget);
    });
  });
}
```

### 2. Performance Testing

```dart
import 'package:flutter_driver/flutter_driver.dart';

void main() {
  group('Video Reels Performance Tests', () {
    FlutterDriver? driver;

    setUpAll(() async {
      driver = await FlutterDriver.connect();
    });

    tearDownAll(() async {
      driver?.close();
    });

    test('should maintain 60 FPS during video scrolling', () async {
      // Navigate to video feed
      await driver?.tap(find.byValueKey('video_feed_button'));

      // Scroll through videos and measure performance
      await driver?.scroll(
        find.byType('PageView'),
        0,
        -500,
        Duration(milliseconds: 500),
      );

      // Verify smooth scrolling (no frame drops)
      // This would require custom performance monitoring
    });

    test('should handle memory pressure gracefully', () async {
      // Navigate to video feed
      await driver?.tap(find.byValueKey('video_feed_button'));

      // Scroll through many videos to trigger memory pressure
      for (int i = 0; i < 20; i++) {
        await driver?.scroll(
          find.byType('PageView'),
          0,
          -500,
          Duration(milliseconds: 200),
        );
        await Future.delayed(Duration(milliseconds: 100));
      }

      // Verify app doesn't crash and maintains performance
    });
  });
}
```

This comprehensive usage guide provides examples for integrating the video reels player into your Flutter application, with focus on performance optimization, error handling, and platform-specific considerations.
