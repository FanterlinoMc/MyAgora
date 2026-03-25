import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/media_url_resolver.dart';
import '../services/robust_video_player.dart';
import 'video_loading_indicators.dart';

/// Comprehensive media display widget that handles both images and videos
class MediaDisplayWidget extends ConsumerStatefulWidget {
  final String? imageUrl;
  final String? videoUrl;
  final String? postId;
  final double? aspectRatio;
  final bool autoPlay;
  final bool showControls;
  final Widget? loadingWidget;
  final Widget? errorWidget;
  final Function(String)? onError;

  const MediaDisplayWidget({
    super.key,
    this.imageUrl,
    this.videoUrl,
    this.postId,
    this.aspectRatio,
    this.autoPlay = false,
    this.showControls = false,
    this.loadingWidget,
    this.errorWidget,
    this.onError,
  });

  @override
  ConsumerState<MediaDisplayWidget> createState() => _MediaDisplayWidgetState();
}

class _MediaDisplayWidgetState extends ConsumerState<MediaDisplayWidget> {
  bool _hasError = false;
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    // Determine what type of media to display
    final resolvedVideoUrl = resolveMediaUrl(
      widget.videoUrl,
      bucketCandidates: postMediaBuckets,
    );
    final resolvedImageUrl = resolveMediaUrl(
      widget.imageUrl,
      bucketCandidates: postMediaBuckets,
    );
    final hasVideo = resolvedVideoUrl.isNotEmpty;
    final hasImage = resolvedImageUrl.isNotEmpty;

    if (hasVideo) {
      return _buildVideoWidget(resolvedVideoUrl, resolvedImageUrl);
    } else if (hasImage) {
      return _buildImageWidget(resolvedImageUrl, resolvedVideoUrl);
    } else {
      return _buildNoMediaWidget();
    }
  }

  /// Build video widget with robust error handling
  Widget _buildVideoWidget(String videoUrl, String imageUrl) {
    return RobustVideoPlayer(
      videoUrl: videoUrl,
      postId: widget.postId,
      autoPlay: widget.autoPlay,
      looping: true,
      showControls: widget.showControls,
      loadingWidget: widget.loadingWidget ??
          VideoLoadingIndicator(
            thumbnailUrl: imageUrl.isNotEmpty ? imageUrl : null,
            videoUrl: videoUrl,
            showThumbnail: true,
            showProgress: true,
          ),
      errorWidget: widget.errorWidget ??
          VideoLoadingIndicator(
            thumbnailUrl: imageUrl.isNotEmpty ? imageUrl : null,
            videoUrl: videoUrl,
            showThumbnail: true,
            showProgress: true,
          ),
      onError: (error) {
        // Guard setState with mounted check because the video player may
        // surface errors after the widget has been disposed.
        if (mounted) {
          try {
            setState(() {
              _hasError = true;
              _errorMessage = error;
            });
          } catch (_) {}
        }
        // Notify external listener (if any) but avoid throwing
        try {
          widget.onError?.call(error);
        } catch (_) {}
      },
    );
  }

  /// Build image widget with caching and error handling
  Widget _buildImageWidget(String imageUrl, String videoUrl) {
    return AspectRatio(
      aspectRatio: widget.aspectRatio ?? 16 / 9,
      child: CachedNetworkImage(
        imageUrl: imageUrl,
        fit: BoxFit.cover,
        placeholder: (context, url) => VideoLoadingIndicator(
          thumbnailUrl: imageUrl,
          videoUrl: videoUrl.isNotEmpty ? videoUrl : null,
          showThumbnail: true,
          showProgress: true,
        ),
        errorWidget: (context, url, error) => VideoLoadingIndicator(
          thumbnailUrl: imageUrl,
          videoUrl: videoUrl.isNotEmpty ? videoUrl : null,
          showThumbnail: true,
          showProgress: true,
        ),
        memCacheWidth: 800, // Optimize memory usage
        memCacheHeight: 600,
      ),
    );
  }

  /// Build widget when no media is available
  Widget _buildNoMediaWidget() {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_not_supported,
              size: 48,
              color: Colors.grey,
            ),
            SizedBox(height: 8),
            Text(
              'No media available',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Build default error widget
  Widget _buildDefaultErrorWidget() {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
              color: Colors.grey,
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Failed to load media',
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _hasError = false;
                  _errorMessage = null;
                });
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
