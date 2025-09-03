import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// Base themed shimmer widget that adapts to app theme
class ThemedShimmer extends StatelessWidget {
  final Widget child;

  const ThemedShimmer({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Shimmer.fromColors(
      baseColor: theme.brightness == Brightness.dark
          ? colorScheme.surfaceVariant.withOpacity(0.3)
          : colorScheme.surfaceVariant.withOpacity(0.6),
      highlightColor: theme.brightness == Brightness.dark
          ? colorScheme.surface.withOpacity(0.2)
          : colorScheme.surface.withOpacity(0.8),
      child: child,
    );
  }
}

class ShimmerProductCard extends StatelessWidget {
  final double? width;
  final double? height;
  final bool isCompact;

  const ShimmerProductCard({
    super.key,
    this.width,
    this.height,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;

    // Responsive sizing with constraints
    final cardWidth = width ?? (size.width < 600 ? 160 : 200);
    final cardHeight = height ?? (isCompact ? 200 : 260);

    // Calculate heights for sections based on total height
    final imageHeight = cardHeight * (isCompact ? 0.65 : 0.6);
    final infoHeight = cardHeight * (isCompact ? 0.35 : 0.4);

    return Container(
      width: cardWidth,
      height: cardHeight,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ThemedShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image placeholder
            Expanded(
              flex: isCompact ? 7 : 6,
              child: Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceVariant,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16),
                  ),
                ),
              ),
            ),
            // Content placeholder
            Expanded(
              flex: isCompact ? 3 : 4,
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    // Product name
                    Flexible(
                      child: Container(
                        width: double.infinity,
                        height: 12,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceVariant,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                    // Store name
                    Flexible(
                      child: Container(
                        width: cardWidth * 0.6,
                        height: 10,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceVariant,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                    // Price
                    Flexible(
                      child: Container(
                        width: cardWidth * 0.4,
                        height: 12,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceVariant,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ShimmerProductGrid extends StatelessWidget {
  final Axis scrollDirection;
  final int itemCount;
  final double? cardWidth;
  final double? cardHeight;
  final bool isCompact;

  const ShimmerProductGrid({
    super.key,
    this.scrollDirection = Axis.vertical,
    this.itemCount = 6,
    this.cardWidth,
    this.cardHeight,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isHorizontal = scrollDirection == Axis.horizontal;

    if (isHorizontal) {
      return SizedBox(
        width: size.width,
        height: cardHeight ?? (isCompact ? 220 : 280),
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: itemCount,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemBuilder: (context, index) => Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: ShimmerProductCard(
              width: cardWidth,
              height: cardHeight,
              isCompact: isCompact,
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: cardHeight ?? (isCompact ? 350 : 450),
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: size.width < 600
              ? 2
              : size.width < 900
                  ? 3
                  : 4,
          childAspectRatio: isCompact ? 0.75 : 0.65,
          mainAxisSpacing: 16,
          crossAxisSpacing: 12,
        ),
        itemCount: itemCount,
        itemBuilder: (context, index) => ShimmerProductCard(
          width: cardWidth,
          height: cardHeight,
          isCompact: isCompact,
        ),
      ),
    );
  }
}

/// Shimmer for list items
class ShimmerListTile extends StatelessWidget {
  final double? height;
  final bool hasSubtitle;
  final bool hasTrailing;

  const ShimmerListTile({
    super.key,
    this.height,
    this.hasSubtitle = true,
    this.hasTrailing = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tileHeight = height ?? (hasSubtitle ? 72 : 56);

    return Container(
      height: tileHeight,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ThemedShimmer(
        child: Row(
          children: [
            // Leading avatar
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceVariant,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 16),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: double.infinity,
                    height: 16,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceVariant,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  if (hasSubtitle) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: 200,
                      height: 12,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceVariant,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // Trailing
            if (hasTrailing) ...[
              const SizedBox(width: 16),
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Shimmer for feed posts
class ShimmerFeedPost extends StatelessWidget {
  final double? height;

  const ShimmerFeedPost({super.key, this.height});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final postHeight = height ?? 300;

    return Container(
      width: size.width,
      height: postHeight,
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ThemedShimmer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceVariant,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 120,
                          height: 16,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceVariant,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 80,
                          height: 12,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceVariant,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
            // Media
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceVariant,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(16),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Simple text shimmer with responsive width
class ShimmerText extends StatelessWidget {
  final double? width;
  final double height;
  final BorderRadius? borderRadius;

  const ShimmerText({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ThemedShimmer(
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceVariant,
          borderRadius: borderRadius ?? BorderRadius.circular(height / 2),
        ),
      ),
    );
  }
}

/// Loading state with multiple shimmer cards
class ShimmerLoadingGrid extends StatelessWidget {
  final int itemCount;
  final bool isCompact;

  const ShimmerLoadingGrid({
    super.key,
    this.itemCount = 6,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    return ShimmerProductGrid(
      itemCount: itemCount,
      isCompact: isCompact,
    );
  }
}
