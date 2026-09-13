import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Responsive loading indicators and thumbnail previews for video content
class VideoLoadingIndicator extends StatefulWidget {
  final String? thumbnailUrl;
  final String? videoUrl;
  final double? height;
  final double? progress;
  final String? statusText;
  final bool showProgress;
  final bool showThumbnail;
  final Color? backgroundColor;
  final Widget? customLoadingWidget;

  const VideoLoadingIndicator({
    super.key,
    this.thumbnailUrl,
    this.videoUrl,
    this.height,
    this.progress,
    this.statusText,
    this.showProgress = true,
    this.showThumbnail = true,
    this.backgroundColor,
    this.customLoadingWidget,
  });

  @override
  State<VideoLoadingIndicator> createState() => _VideoLoadingIndicatorState();
}

class _VideoLoadingIndicatorState extends State<VideoLoadingIndicator>
    with TickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late AnimationController _pulseController;
  late AnimationController _rotationController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _rotationAnimation;
  Timer? _statusUpdateTimer;
  String _currentStatus = 'Preparing video...';

  // Performance optimization variables
  bool _isVisible = true;
  final GlobalKey _indicatorKey = GlobalKey();

  // A placeholder has nothing worth keeping. Kept alive, a video that never
  // finished loading held its whole feed item mounted after it scrolled away.
  @override
  bool get wantKeepAlive => false;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startStatusUpdates();
    _setupVisibilityOptimization();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotationController.dispose();
    _statusUpdateTimer?.cancel();
    super.dispose();
  }

  /// Setup visibility optimization for performance
  void _setupVisibilityOptimization() {
    // Optimize animations based on visibility
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateVisibility();
    });
  }

  /// Update visibility state for performance optimization
  void _updateVisibility() {
    if (!mounted) return;

    final RenderBox? renderBox =
        _indicatorKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null && renderBox.attached) {
      final position = renderBox.localToGlobal(Offset.zero);
      final size = renderBox.size;
      final screenSize = MediaQuery.of(context).size;

      final isVisible = position.dy < screenSize.height &&
          position.dy + size.height > 0 &&
          position.dx < screenSize.width &&
          position.dx + size.width > 0;

      if (_isVisible != isVisible) {
        setState(() {
          _isVisible = isVisible;
        });

        // Pause animations when not visible
        if (!isVisible) {
          _pulseController.stop();
          _rotationController.stop();
        } else {
          _pulseController.repeat(reverse: true);
          _rotationController.repeat();
        }
      }
    }
  }

  void _initializeAnimations() {
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _rotationController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _rotationAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _rotationController, curve: Curves.linear),
    );

    _pulseController.repeat(reverse: true);
    _rotationController.repeat();
  }

  void _startStatusUpdates() {
    final statuses = [
      'Preparing video...',
      'Loading content...',
      'Optimizing playback...',
      'Almost ready...',
    ];

    int currentIndex = 0;
    // Use a periodic timer to rotate the status text. Guard setState with
    // `mounted` to avoid calling setState after dispose which can happen if
    // the timer fires during teardown.
    _statusUpdateTimer = Timer.periodic(
      const Duration(milliseconds: 1500),
      (timer) {
        if (!mounted) return;
        try {
          setState(() {
            _currentStatus = statuses[currentIndex % statuses.length];
            currentIndex++;
          });
        } catch (_) {
          // If setState fails for any reason (rare), swallow the error to
          // avoid crashing the app during the animation lifecycle.
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context); // Required for AutomaticKeepAliveClientMixin

    return RepaintBoundary(
      key: _indicatorKey,
      child: Container(
        color: widget.backgroundColor ?? Colors.black,
        child: Stack(
          children: [
            // Thumbnail background with performance optimization
            if (widget.showThumbnail && widget.thumbnailUrl != null)
              RepaintBoundary(
                child: _buildThumbnailBackground(),
              ),

            // Loading overlay with performance optimization
            RepaintBoundary(
              child: _buildLoadingOverlay(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnailBackground() {
    return Positioned.fill(
      child: CachedNetworkImage(
        imageUrl: widget.thumbnailUrl!,
        fit: BoxFit.cover,
        placeholder: (context, url) => Container(
          color: Colors.grey[900],
          child: const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
        ),
        errorWidget: (context, url, error) => Container(
          color: Colors.grey[900],
          child: const Icon(Icons.video_library, color: Colors.white, size: 48),
        ),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    final height = widget.height ?? 600.0;
    final safeHeight = height.isFinite ? height : 600.0;

    return Container(
      height: safeHeight,
      color: Colors.black.withOpacity(0.3),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Custom loading widget or default
            //  widget.customLoadingWidget ?? _buildDefaultLoadingWidget(),

            // Progress indicator
            if (widget.showProgress) _buildProgressIndicator(),

            const SizedBox(height: 16),

            // Status text
            Text(
              widget.statusText ?? _currentStatus,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    if (widget.progress != null) {
      return SizedBox(
        width: 200,
        child: LinearProgressIndicator(
          value: widget.progress!,
          backgroundColor: Colors.white.withOpacity(0.3),
          valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      );
    }

    return const SizedBox(
      width: 200,
      child: LinearProgressIndicator(
        backgroundColor: Colors.white30,
        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
      ),
    );
  }
}

/// Animated video thumbnail with loading states
class VideoThumbnail extends StatefulWidget {
  final String? thumbnailUrl;
  final String? videoUrl;
  final double width;
  final double height;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;
  final VoidCallback? onTap;
  final bool showPlayButton;
  final bool showLoadingOverlay;

  const VideoThumbnail({
    super.key,
    this.thumbnailUrl,
    this.videoUrl,
    this.width = 200,
    this.height = 200,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
    this.onTap,
    this.showPlayButton = true,
    this.showLoadingOverlay = false,
  });

  @override
  State<VideoThumbnail> createState() => _VideoThumbnailState();
}

class _VideoThumbnailState extends State<VideoThumbnail>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onImageLoaded() {
    setState(() {
      _isLoading = false;
    });
    _controller.forward();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Opacity(
              opacity: _opacityAnimation.value,
              child: Container(
                width: widget.width,
                height: widget.height,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    // Thumbnail image
                    _buildThumbnailImage(),

                    // Loading overlay
                    if (_isLoading && widget.showLoadingOverlay)
                      _buildLoadingOverlay(),

                    // Play button
                    if (widget.showPlayButton && !_isLoading)
                      _buildPlayButton(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildThumbnailImage() {
    if (widget.thumbnailUrl != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: CachedNetworkImage(
          imageUrl: widget.thumbnailUrl!,
          width: widget.width,
          height: widget.height,
          fit: widget.fit,
          placeholder: (context, url) =>
              widget.placeholder ?? _buildDefaultPlaceholder(),
          errorWidget: (context, url, error) =>
              widget.errorWidget ?? _buildDefaultError(),
        ),
      );
    }

    return widget.placeholder ?? _buildDefaultPlaceholder();
  }

  Widget _buildLoadingOverlay() {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      ),
    );
  }

  Widget _buildPlayButton() {
    return Center(
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.6),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.play_arrow,
          color: Colors.white,
          size: 30,
        ),
      ),
    );
  }

  Widget _buildDefaultPlaceholder() {
    return Container(
      width: widget.width,
      height: widget.height,
      color: Colors.grey[300],
      child: const Center(
        child: Icon(Icons.video_library, color: Colors.grey, size: 48),
      ),
    );
  }

  Widget _buildDefaultError() {
    return Container(
      width: widget.width,
      height: widget.height,
      color: Colors.grey[300],
      child: const Center(
        child: Icon(Icons.error_outline, color: Colors.grey, size: 48),
      ),
    );
  }
}

/// Lottie-based loading animation
class LottieLoadingIndicator extends StatelessWidget {
  final String? lottieAsset;
  final double width;
  final double height;
  final String? text;

  const LottieLoadingIndicator({
    super.key,
    this.lottieAsset,
    this.width = 100,
    this.height = 100,
    this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (lottieAsset != null)
          Lottie.asset(
            lottieAsset!,
            width: width,
            height: height,
            fit: BoxFit.contain,
          )
        else
          _buildDefaultLottie(),
        if (text != null) ...[
          const SizedBox(height: 16),
          Text(
            text!,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }

  Widget _buildDefaultLottie() {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(0.1),
      ),
      child: const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      ),
    );
  }
}
