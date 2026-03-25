import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../../../helpers/media_url_resolver.dart';

class ProfileImage extends StatelessWidget {
  final String imageUrl;
  final Size screenSize;

  const ProfileImage({
    super.key,
    required this.imageUrl,
    required this.screenSize,
  });

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = resolveMediaUrl(
      imageUrl,
      bucketCandidates: storeImageBuckets,
    );

    // Handle empty or invalid URLs
    if (resolvedUrl.isEmpty) {
      return _buildPlaceholder();
    }

    return CachedNetworkImage(
      imageUrl: resolvedUrl,
      imageBuilder: (context, imageProvider) => Container(
        height: _getResponsiveHeight(context),
        width: _getResponsiveWidth(context),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(kIsWeb ? 8 : 12),
          image: DecorationImage(
            image: imageProvider,
            fit: BoxFit.cover,
          ),
        ),
      ),
      placeholder: (context, url) => _buildPlaceholder(),
      errorWidget: (context, url, error) => _buildErrorWidget(),
      memCacheHeight: 800, // Optimize memory cache
      maxWidthDiskCache: 1200, // Optimize disk cache
    );
  }

  double? _getResponsiveHeight(BuildContext context) {
    return ResponsiveValue<double>(
      context,
      defaultValue: 220.0,
      conditionalValues: [
        Condition.smallerThan(
          name: TABLET,
          value: screenSize.height / 3,
        ),
        const Condition.largerThan(
          name: DESKTOP,
          value: 300.0,
        ),
      ],
    ).value;
  }

  double? _getResponsiveWidth(BuildContext context) {
    return ResponsiveValue<double>(
      context,
      defaultValue: 400.0,
      conditionalValues: [
        Condition.smallerThan(
          name: TABLET,
          value: screenSize.width,
        ),
        const Condition.largerThan(
          name: DESKTOP,
          value: 600.0,
        ),
      ],
    ).value;
  }

  Widget _buildPlaceholder() {
    return Builder(
      builder: (context) => Container(
        height: 220.0,
        width: 400.0,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceVariant,
          borderRadius: BorderRadius.circular(kIsWeb ? 8 : 12),
        ),
        child: const Center(
          child: CircularProgressIndicator(),
        ),
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Builder(
      builder: (context) => Container(
        height: 220.0,
        width: 400.0,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(kIsWeb ? 8 : 12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline,
                size: 40, color: Theme.of(context).colorScheme.error),
            const SizedBox(height: 8),
            Text('Failed to load image',
                style:
                    TextStyle(color: Theme.of(context).colorScheme.onSurface)),
          ],
        ),
      ),
    );
  }
}
