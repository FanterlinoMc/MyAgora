# High-Performance Flutter Video Player Architecture

## Overview

This document outlines the architecture for a high-performance Flutter video player package that replicates Facebook/Instagram Reels functionality with enterprise-grade optimizations.

## Core Architecture

### 1. Performance Optimization

#### GPU-Accelerated Playback

- Uses `video_player` package with ExoPlayer backend (Android) and AVPlayer backend (iOS)
- Hardware acceleration enabled by default
- Optimized for 60 FPS playback on mid-range devices

#### Preloading Strategy

```dart
// LRU Cache with 3-video preload window
final Map<int, VideoControllerWrapper> _controllerCache = {};
final Queue<int> _lruQueue = Queue<int>();
static const int _maxCachedControllers = 5;
static const int _preloadDistance = 3;
```

#### Memory Management

- Automatic disposal of unused controllers
- LRU (Least Recently Used) eviction policy
- Memory pressure detection and cleanup
- Background audio player management

### 2. Video Controller Wrapper

```dart
class VideoControllerWrapper {
  final String videoUrl;
  final String postId;
  final VideoPlayerSettings settings;
  final bool preloadOnly;

  VideoPlayerController? _controller;
  ChewieController? _chewieController;
  bool _isDisposed = false;
  bool _isInitialized = false;
  String? _error;
}
```

**Features:**

- Thread-safe initialization
- Error handling with timeout
- Performance tracking
- Safe disposal

### 3. Playback Features

#### Vertical Swipe Navigation

```dart
PageView.builder(
  controller: _pageController,
  scrollDirection: Axis.vertical,
  physics: const ClampingScrollPhysics(),
  onPageChanged: _onPageChanged,
  itemCount: widget.posts.length,
  itemBuilder: (context, index) {
    return _buildVideoPage(index);
  },
)
```

#### Auto-Play on Viewport Entry

- Automatic play when video enters viewport
- Pause when leaving viewport
- Background playback support

#### Seekable Controls

- 10-second rewind/forward
- Progress bar with drag support
- Playback speed control (0.5x-3x)

### 4. Social Interaction Layer

#### Overlay UI Components

```dart
// Profile section with follow button
_buildProfileSection()

// Social interaction buttons
_buildSocialButtons()

// Video controls
_buildVideoControls()
```

#### Real-time Engagement Tracking

- View count increment
- Like animations with haptic feedback
- Comment and share functionality
- Firestore integration for persistence

### 5. Advanced Features

#### Picture-in-Picture (PiP) Support

- Platform-specific PiP implementation
- Background audio playback
- State preservation

#### Adaptive Bitrate Streaming

- HLS/DASH support
- Dynamic resolution switching
- Bandwidth optimization

#### Accessibility

- Screen reader labels
- Caption support
- RTL language support

## Data Flow Architecture

### 1. Firestore Integration

```dart
// ShoppingFeedModel structure
class ShoppingFeedModel {
  final String postImage;
  final String postVideo;
  final String postContent;
  final String postCategory;
  final String stroreProfile;
  final String storeName;
  final String postId;
  final String userpostId;
  final int likeCount;
  final Timestamp onCreated;
}
```

### 2. State Management (Riverpod)

```dart
final reelsVideoPlayerProvider = StateNotifierProvider<
  ReelsVideoPlayerNotifier,
  ReelsVideoPlayerState
>((ref) {
  return ReelsVideoPlayerNotifier();
});
```

### 3. Performance Benchmarks

#### Target Performance Metrics

- **Startup Time**: < 500ms
- **Video Load Time**: < 2s on 4G
- **Memory Usage**: < 100MB for 5 cached videos
- **Battery Impact**: < 5% per hour of playback
- **Frame Rate**: Stable 60 FPS

#### Optimization Strategies

1. **Lazy Loading**: Videos loaded only when needed
2. **Preloading**: 3 videos ahead in queue
3. **Caching**: LRU cache with 5 video limit
4. **Memory Management**: Automatic disposal
5. **Background Processing**: Isolate for video decoding

## Widget Tree Structure

```
ReelsVideoPlayer
├── Scaffold
│   └── SafeArea
│       └── Stack
│           ├── PageView.builder (Video Pages)
│           │   └── GestureDetector
│           │       └── Chewie (Video Player)
│           ├── AnimatedOpacity (Controls Overlay)
│           │   ├── _buildTopControls()
│           │   └── _buildBottomControls()
│           ├── _buildSocialOverlay()
│           ├── _buildLoadingIndicator()
│           └── _buildErrorOverlay()
```

## Critical BLoC Events/States

### Events

```dart
enum VideoPlayerEvent {
  play,
  pause,
  seek,
  nextVideo,
  previousVideo,
  toggleLike,
  toggleFollow,
  share,
  report,
  download,
}
```

### States

```dart
class ReelsVideoPlayerState {
  final int currentIndex;
  final bool isPlaying;
  final bool showControls;
  final bool isLiked;
  final bool isFollowing;
  final double playbackSpeed;
  final bool isMuted;
  final String? error;
  final int viewCount;
  final int likeCount;
  final int commentCount;
  final int shareCount;
}
```

## Swipe Gesture Handler

```dart
void _handleDoubleTap() {
  _hapticFeedback.heavyImpact();
  _likeAnimationController.forward().then((_) {
    _likeAnimationController.reverse();
  });

  if (!_isLiked) {
    _toggleLike();
  }
}

void _onPageChanged(int index) {
  setState(() {
    _currentIndex = index;
    _isLoading = true;
  });

  _loadCurrentVideo();
  _preloadAdjacentVideos();
}
```

## Video Caching Strategy

```dart
// LRU Cache Implementation
VideoControllerWrapper _getControllerWrapper(int index, String videoUrl) {
  // Check cache first
  if (_controllerCache.containsKey(index)) {
    final wrapper = _controllerCache[index]!;
    _updateLRU(index);
    return wrapper;
  }

  // Create new wrapper
  final wrapper = VideoControllerWrapper(
    videoUrl: videoUrl,
    postId: widget.posts[index].id,
    settings: widget.settings,
  );

  // Cache management
  _controllerCache[index] = wrapper;
  _updateLRU(index);
  _maintainCacheSize();

  return wrapper;
}

void _maintainCacheSize() {
  while (_controllerCache.length > _maxCachedControllers) {
    final oldestIndex = _lruQueue.removeFirst();
    final wrapper = _controllerCache.remove(oldestIndex);
    wrapper?.dispose();
  }
}
```

## Error Handling Matrix

| Error Type         | Handling Strategy              | Recovery Action               |
| ------------------ | ------------------------------ | ----------------------------- |
| Network Error      | Retry with exponential backoff | Show retry button             |
| Video Format Error | Fallback to lower quality      | Switch to alternative source  |
| Memory Pressure    | Aggressive cache cleanup       | Dispose oldest controllers    |
| Permission Error   | Request permissions            | Show settings dialog          |
| Firestore Error    | Local state preservation       | Sync when connection restored |

## Platform Support

### Android

- ExoPlayer backend
- Hardware acceleration
- Background playback
- Picture-in-Picture

### iOS

- AVPlayer backend
- AirPlay support
- Background audio
- PiP support

### Web

- dash.js integration
- Adaptive streaming
- Cross-browser compatibility

## Performance Optimization Checklist

- [x] GPU-accelerated playback
- [x] LRU caching with 5-video limit
- [x] Preloading 3 videos ahead
- [x] Automatic memory management
- [x] Background audio support
- [x] Haptic feedback integration
- [x] Real-time engagement tracking
- [x] Error handling with retry
- [x] Accessibility support
- [x] RTL language support

## Usage Example

```dart
VideoReelWidget(
  videoUrl: 'https://example.com/video.mp4',
  postId: 'post-123',
  allPosts: postsList,
  initialIndex: 0,
)
```

## Dependencies

```yaml
dependencies:
  video_player: ^2.8.1
  chewie: ^1.7.4
  flutter_riverpod: ^2.4.9
  cloud_firestore: ^4.13.6
  cached_network_image: ^3.3.0
```

## Future Enhancements

1. **AI-powered content recommendation**
2. **Advanced analytics and A/B testing**
3. **Multi-language caption support**
4. **Collaborative duets interface**
5. **Real-time live streaming**
6. **Advanced video effects and filters**
7. **Offline download and caching**
8. **Cross-platform sync**

## Conclusion

This architecture provides a solid foundation for a high-performance video player with Facebook/Instagram Reels functionality. The modular design allows for easy extension and maintenance while maintaining optimal performance across different devices and network conditions.
