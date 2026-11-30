import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../Widgets/card.dart';
import '../../Widgets/design_tokens.dart';
import '../../Widgets/shimmer_loading.dart';
import '../../Widgets/spacing.dart';
import '../../Widgets/text_styles.dart';
import '../../helpers/media_url_resolver.dart';
import '../../helpers/remote_image_decode.dart';
import '../../l10n/app_localizations.dart';

class CommerceFallbacks {
  CommerceFallbacks._();

  static String productName(
    String? value, {
    AppLocalizations? localizations,
  }) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty
        ? (localizations?.productNotAvailable ?? 'Product not available')
        : trimmed;
  }

  static String storeName(
    String? value, {
    AppLocalizations? localizations,
  }) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty
        ? (localizations?.storeUnavailable ?? 'Store unavailable')
        : trimmed;
  }

  static String address(
    String? value, {
    AppLocalizations? localizations,
  }) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty
        ? (localizations?.noDeliveryAddressAdded ?? 'No delivery address added')
        : trimmed;
  }

  static String orderNumber(dynamic value) {
    final trimmed = value?.toString().trim() ?? '';
    return trimmed.isEmpty ? '--' : trimmed;
  }

  static String subtitle(String? value, {required String fallback}) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? fallback : trimmed;
  }
}

class AdaptiveRemoteImage extends StatelessWidget {
  const AdaptiveRemoteImage({
    super.key,
    required this.imageUrl,
    this.height,
    this.width,
    this.borderRadius,
    this.fit = BoxFit.cover,
    this.placeholderIcon = Icons.image_outlined,
    this.errorIcon = Icons.broken_image_outlined,
    this.backgroundColor,
  });

  final String imageUrl;
  final double? height;
  final double? width;
  final BorderRadius? borderRadius;
  final BoxFit fit;
  final IconData placeholderIcon;
  final IconData errorIcon;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final safeUrl = resolveMediaUrl(imageUrl).trim();
    final effectiveRadius =
        borderRadius ?? BorderRadius.circular(AppRadius.large);

    return ClipRRect(
      borderRadius: effectiveRadius,
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: backgroundColor ??
              theme.colorScheme.surfaceVariant.withOpacity(0.35),
          borderRadius: effectiveRadius,
        ),
        child: safeUrl.isEmpty
            ? _ImageFallback(
                icon: placeholderIcon,
                label: AppLocalizations.of(context)?.arFixAImageUnavailable ??
                    'Image unavailable',
              )
            // Decoded at the box: see `remote_image_decode.dart`.
            : LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  return CachedNetworkImage(
                    imageUrl: safeUrl,
                    fit: fit,
                    memCacheWidth: coverDecodeWidth(
                      context,
                      width ?? constraints.maxWidth,
                      height ?? constraints.maxHeight,
                    ),
                    imageRenderMethodForWeb: remoteImageWebRender,
                    placeholder: (context, url) =>
                        const LoadingSkeleton.image(),
                    errorWidget: (context, url, error) => _ImageFallback(
                      icon: errorIcon,
                      label: AppLocalizations.of(context)
                              ?.arFixAImageUnavailable ??
                          'Image unavailable',
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: AppIconSize.feature,
              color: theme.colorScheme.onSurfaceVariant.withOpacity(0.8),
            ),
            const SizedBox(height: AppSpacing.tiny),
            Text(
              label,
              style: bodySmall.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyStateWidget extends StatelessWidget {
  const EmptyStateWidget({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.padding,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: padding ?? const EdgeInsets.all(AppSpacing.large),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: Color.alphaBlend(
                    theme.colorScheme.primary.withOpacity(0.14),
                    theme.colorScheme.surface,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.xlarge),
                ),
                child: Icon(
                  icon,
                  size: AppIconSize.emptyState,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.medium),
              Text(
                title,
                textAlign: TextAlign.center,
                style: headingMedium.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.tiny),
              Text(
                message,
                textAlign: TextAlign.center,
                style: bodyMedium.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.68),
                  height: 1.45,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppSpacing.medium),
                FilledButton(
                  onPressed: onAction,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.medium,
                      vertical: AppSpacing.base,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.button),
                    ),
                  ),
                  child: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton.list({
    super.key,
    this.itemCount = 4,
  })  : _mode = _LoadingSkeletonMode.list,
        crossAxisCount = 1;

  const LoadingSkeleton.grid({
    super.key,
    this.itemCount = 6,
    this.crossAxisCount = 2,
  }) : _mode = _LoadingSkeletonMode.grid;

  const LoadingSkeleton.image({super.key})
      : itemCount = 1,
        crossAxisCount = 1,
        _mode = _LoadingSkeletonMode.image;

  final int itemCount;
  final int crossAxisCount;
  final _LoadingSkeletonMode _mode;

  @override
  Widget build(BuildContext context) {
    switch (_mode) {
      case _LoadingSkeletonMode.list:
        return ListView.separated(
          itemCount: itemCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.base),
          itemBuilder: (_, __) => const ShimmerListTile(),
        );
      case _LoadingSkeletonMode.grid:
        return ShimmerProductGrid(
          itemCount: itemCount,
          isCompact: true,
        );
      case _LoadingSkeletonMode.image:
        return const ThemedShimmer(
          child: SizedBox.expand(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
              ),
            ),
          ),
        );
    }
  }
}

enum _LoadingSkeletonMode { list, grid, image }

class RatingBadge extends StatelessWidget {
  const RatingBadge({
    super.key,
    required this.rating,
    this.label,
  });

  final double rating;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.small,
        vertical: AppSpacing.tiny,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer.withOpacity(0.9),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.star_rounded,
            size: 16,
            color: theme.colorScheme.secondary,
          ),
          const SizedBox(width: AppSpacing.micro),
          Text(
            label ?? rating.toStringAsFixed(1),
            style: bodySmall.copyWith(
              color: theme.colorScheme.onSecondaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.title,
    required this.storeName,
    required this.priceLabel,
    required this.imageUrl,
    this.categoryLabel,
    this.onTap,
    this.onActionTap,
    this.actionIcon = Icons.add_rounded,
    this.favorite,
    this.heroTag,
  });

  final String title;
  final String storeName;
  final String priceLabel;
  final String imageUrl;
  final String? categoryLabel;
  final VoidCallback? onTap;
  final VoidCallback? onActionTap;
  final IconData actionIcon;
  final Widget? favorite;
  final String? heroTag;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            constraints.maxWidth.isFinite ? constraints.maxWidth : 240.0;
        final compact = width < 210;
        final wide = width >= 260;
        final contentPadding = compact
            ? AppSpacing.small
            : (wide ? AppSpacing.medium : AppSpacing.base);
        final imageAspectRatio = compact ? 1.18 : (wide ? 1.28 : 1.22);
        final titleMaxLines = compact ? 1 : 2;
        final buttonCompact = width < 240;
        final category = (categoryLabel ?? '').trim();
        final titleStyle = (compact ? cardTitle : bodyLarge).copyWith(
          color: theme.colorScheme.onSurface,
          fontWeight: FontWeight.w700,
          height: 1.2,
        );
        final subtitleStyle = bodySmall.copyWith(
          color: theme.colorScheme.onSurface.withOpacity(0.66),
          fontSize: compact ? 11 : 12,
        );
        final priceStyle = headingSmall.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w800,
          fontSize: compact ? 18 : (wide ? 22 : 20),
          height: 1.1,
        );

        return TweenAnimationBuilder<double>(
          duration: AppDuration.slow,
          tween: Tween<double>(begin: 0, end: 1),
          curve: Curves.easeOutCubic,
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, (1 - value) * 10),
                child: child,
              ),
            );
          },
          child: CloudCard(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: imageAspectRatio,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Hero(
                        tag: heroTag ?? '${title}_$imageUrl',
                        child: AdaptiveRemoteImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(AppRadius.card),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withOpacity(0.08),
                                  Colors.black.withOpacity(0.34),
                                ],
                                stops: const [0.35, 0.68, 1],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (favorite != null)
                        Positioned(
                          top: AppSpacing.tiny,
                          right: AppSpacing.tiny,
                          child: favorite!,
                        ),
                      if (category.isNotEmpty)
                        Positioned(
                          left: AppSpacing.small,
                          bottom: AppSpacing.small,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: width * 0.58,
                            ),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.46),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.18),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.small,
                                  vertical: 6,
                                ),
                                child: Text(
                                  category,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: bodySmall.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.all(contentPadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          CommerceFallbacks.productName(title),
                          maxLines: titleMaxLines,
                          overflow: TextOverflow.ellipsis,
                          style: titleStyle,
                        ),
                        const SizedBox(height: AppSpacing.micro),
                        Text(
                          CommerceFallbacks.storeName(storeName),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: subtitleStyle,
                        ),
                        const Spacer(),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Price',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: bodySmall.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withOpacity(0.5),
                                      fontWeight: FontWeight.w600,
                                      fontSize: compact ? 10 : 11,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    priceLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: priceStyle,
                                  ),
                                ],
                              ),
                            ),
                            if (onActionTap != null) ...[
                              const SizedBox(width: AppSpacing.small),
                              Align(
                                alignment: Alignment.bottomRight,
                                child: _ActionIconButton(
                                  icon: actionIcon,
                                  onTap: onActionTap!,
                                  compact: buttonCompact,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class StoreCard extends StatelessWidget {
  const StoreCard({
    super.key,
    required this.name,
    required this.category,
    required this.imageUrl,
    required this.onTap,
    this.rating,
    this.ctaLabel = 'Visit Store',
    this.width,
  });

  final String name;
  final String category;
  final String imageUrl;
  final VoidCallback onTap;
  final double? rating;
  final String ctaLabel;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SizedBox(
      width: width ?? 200,
      child: CloudCard(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.base),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1.8,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: AdaptiveRemoteImage(
                        width: 100,
                        imageUrl: imageUrl,
                        borderRadius: BorderRadius.circular(AppRadius.large),
                        placeholderIcon: Icons.storefront_outlined,
                        errorIcon: Icons.store_mall_directory_outlined,
                      ),
                    ),
                    if (rating != null)
                      Positioned(
                        top: AppSpacing.tiny,
                        right: AppSpacing.tiny,
                        child: RatingBadge(rating: rating!),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.base),
              Text(
                CommerceFallbacks.storeName(name),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: headingSmall.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.tiny),
              Text(
                CommerceFallbacks.subtitle(
                  category,
                  fallback: 'Browse curated picks nearby',
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: bodySmall.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.68),
                  height: 1.35,
                ),
              ),
              const Spacer(),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.tonal(
                  onPressed: onTap,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(120, 42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.button),
                    ),
                  ),
                  child: Text(ctaLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One order on the store's list, `/OrderPage` (`lib/ui/store/orders.dart`,
/// its only caller).
///
/// The shopper's redesigned order card (`OrderCard2f` in
/// `orders_sections.dart`) in a store's hands: a flat box (the
/// `surfaceContainerLow` role, a 1px hairline, r16, no shadow); a header with
/// the order reference and the status; a hairline rule; then the photo beside
/// what was bought, the address, and the actions. Redesigned 2026-11-30.
class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.orderNumber,
    required this.status,
    this.statusPill,
    required this.productName,
    required this.storeName,
    required this.priceLabel,
    required this.address,
    required this.imageUrl,
    this.primaryActionLabel,
    this.onPrimaryAction,
    required this.secondaryActionLabel,
    required this.onSecondaryAction,
  });

  final String orderNumber;

  /// The raw status token, or a label already in the reader's words. Drawn
  /// by the built-in pill only when [statusPill] is null.
  final String status;

  /// Replaces the built-in pill when given (commerce's `OrderStatusPill`).
  final Widget? statusPill;
  final String productName;
  final String storeName;
  final String priceLabel;
  final String address;
  final String imageUrl;

  /// The order's next step. No button is drawn unless both this and
  /// [onPrimaryAction] are given: a card with nothing to advance shows only
  /// its details button, never two buttons that do the same thing.
  final String? primaryActionLabel;
  final VoidCallback? onPrimaryAction;
  final String secondaryActionLabel;
  final VoidCallback onSecondaryAction;

  /// Below this inner width the two buttons stack. At a 360 phone each half
  /// would be ~140 wide, and "Mark as preparing" (or its Arabic) would lose
  /// its verb to an ellipsis beside the icon.
  static const double _sideBySideButtonsMinWidth = 420;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l = AppLocalizations.of(context)!;
    final hairline = AgoraTokens.hairlineOn(context);
    final reference = orderNumber.trim();

    final header = Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.s16,
        vertical: AgoraTokens.s14,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          // 3:2, as 2f's header: the pill is capped at two fifths and
          // ellipsises, so an unrecognised status printed verbatim cannot push
          // the row past a 360 frame.
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  l.order,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AgoraTokens.localized(context, AgoraTokens.label11)
                      .copyWith(color: scheme.onSurfaceVariant),
                ),
                // No `#` line when the row carries no reference: a lone hash
                // is not an identifier. Western digits, laid out LTR in
                // Arabic too, so the hash stays in front of the number.
                if (reference.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    '#$reference',
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.start,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AgoraTokens.numerals(AgoraTokens.title15)
                        .copyWith(color: scheme.onSurface),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          Flexible(
            flex: 2,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: statusPill ?? _BuiltInStatusPill(
                info: _statusPresentation(theme, l, status),
              ),
            ),
          ),
        ],
      ),
    );

    final details = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _OrderThumb(imageUrl: imageUrl),
        const SizedBox(width: AgoraTokens.s14),
        // The only flexible child against one fixed 56 box: the text absorbs
        // every width from 320 up, so the row cannot overflow.
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                CommerceFallbacks.productName(productName, localizations: l),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AgoraTokens.localized(context, AgoraTokens.title15)
                    .copyWith(color: scheme.onSurface),
              ),
              const SizedBox(height: 2),
              Text(
                CommerceFallbacks.storeName(storeName, localizations: l),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AgoraTokens.localized(context, AgoraTokens.body125)
                    .copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AgoraTokens.s10),
              Text(
                priceLabel,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AgoraTokens.localized(context, AgoraTokens.title15)
                    .copyWith(color: scheme.onSurface),
              ),
            ],
          ),
        ),
      ],
    );

    final addressBox = Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.s10,
        vertical: AgoraTokens.s10,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
      ),
      child: Text(
        CommerceFallbacks.address(address, localizations: l),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: AgoraTokens.localized(context, AgoraTokens.body125)
            .copyWith(color: scheme.onSurfaceVariant),
      ),
    );

    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AgoraTokens.r12),
    );
    const buttonSize = Size(AgoraTokens.minTarget, 48);
    final primaryLabel = primaryActionLabel?.trim() ?? '';
    final Widget? primary = (primaryLabel.isEmpty || onPrimaryAction == null)
        ? null
        // Tonal, not filled: /OrderPage is a list, and the redesign allows one
        // filled plum button per screen. Explicit roles, because M3's tonal
        // default is `secondaryContainer` (mint here).
        : FilledButton.tonalIcon(
            onPressed: onPrimaryAction,
            // Not a location crosshair: this button advances an order's
            // recorded status ("Mark as preparing"). A tracking glyph beside
            // it would imply tracking, which M-15/M-16 ban.
            icon: const Icon(Icons.arrow_forward_rounded),
            style: FilledButton.styleFrom(
              backgroundColor: scheme.primaryContainer,
              foregroundColor: scheme.onPrimaryContainer,
              minimumSize: buttonSize,
              shape: buttonShape,
            ),
            label: Text(
              primaryLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          );
    final Widget secondary = OutlinedButton.icon(
      onPressed: onSecondaryAction,
      icon: const Icon(Icons.receipt_long_outlined),
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
      ),
      label: Text(
        secondaryActionLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );

    final actions = LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (primary == null) {
          return SizedBox(width: double.infinity, child: secondary);
        }
        if (constraints.maxWidth >= _sideBySideButtonsMinWidth) {
          return Row(
            children: <Widget>[
              Expanded(child: primary),
              const SizedBox(width: AgoraTokens.s10),
              Expanded(child: secondary),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            primary,
            const SizedBox(height: AgoraTokens.s10),
            secondary,
          ],
        );
      },
    );

    return Container(
      // 2f's flat card (redesign `.od-card`): `surfaceContainerLow`, a 1px
      // hairline, r16, no shadow.
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(
          color: hairline,
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          header,
          Divider(
            height: AgoraTokens.hairlineWidth,
            thickness: AgoraTokens.hairlineWidth,
            color: hairline,
          ),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s16,
              vertical: AgoraTokens.s14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                details,
                const SizedBox(height: AgoraTokens.s10),
                addressBox,
                const SizedBox(height: AgoraTokens.s14),
                actions,
              ],
            ),
          ),
        ],
      ),
    );
  }

  _StatusPresentation _statusPresentation(
    ThemeData theme,
    AppLocalizations localizations,
    String rawStatus,
  ) {
    final normalized = rawStatus.trim().toLowerCase();
    // Three looks, as `OrderStatusPill`: in flight (plum tint), settled
    // (outline edge, muted), closed without delivery (error edge). The token
    // sets follow `settledOrderStatuses` / `_closedWithoutDelivery` in
    // `orders_data.dart`.
    final scheme = theme.colorScheme;
    final inFlight = _StatusPresentation(
      label: '',
      color: scheme.primary,
      fill: scheme.primaryContainer,
    );
    final settled = _StatusPresentation(
      label: '',
      color: scheme.onSurfaceVariant,
      edge: scheme.outline,
    );
    final closed = _StatusPresentation(
      label: '',
      color: scheme.error,
      edge: scheme.error,
    );
    // `/OrderPage` hands refunded and returned over already worded (its
    // `_resolveStatus` runs them through `orderStatusLabel`), so the worded
    // label is matched as well as the raw token. A getter missing its
    // translation returns '', which must not match a blank status.
    final trimmed = rawStatus.trim();
    bool isWord(String word) => word.isNotEmpty && trimmed == word;
    if (isWord(localizations.ordersStatusRefunded)) {
      return closed.withLabel(localizations.ordersStatusRefunded);
    }
    if (isWord(localizations.ordersStatusReturned)) {
      return closed.withLabel(localizations.ordersStatusReturned);
    }
    switch (normalized) {
      case 'pending':
      case '':
        return inFlight.withLabel(localizations.pending);
      case 'processing':
        return inFlight.withLabel(localizations.processing);
      case 'confirmed':
        return inFlight.withLabel(localizations.confirmed);
      // The rest of the ladder `order_fulfilment.dart` writes, plus the legacy
      // tokens rows can still carry. Same words as `orderStatusLabel` in
      // `orders_sections.dart`; duplicated rather than imported, because that
      // file sits above this one. Until now these fell to `default` and printed
      // the raw English token on /OrderPage.
      case 'preparing':
        return inFlight.withLabel(localizations.ordersStatusPreparing);
      case 'ready':
        return inFlight.withLabel(localizations.arFixAOrderStatusReady);
      case 'out_for_delivery':
      case 'shipped':
        return inFlight.withLabel(localizations.ordersStatusOnTheWay);
      case 'delivered':
      case 'completed':
        return settled.withLabel(localizations.delivered);
      case 'cancelled':
      case 'canceled':
        return closed.withLabel(localizations.cancelled);
      // Closed without delivery, as `isCancelled` in `orders_data.dart` and
      // so `OrderStatusPill` draw them: the error edge.
      case 'refunded':
        return closed.withLabel(localizations.ordersStatusRefunded);
      case 'returned':
        return closed.withLabel(localizations.ordersStatusReturned);
      default:
        return inFlight.withLabel(trimmed);
    }
  }
}

/// The card's own status pill, in the looks of commerce's `OrderStatusPill`
/// (`orders_sections.dart`), mirrored rather than reused: that widget takes a
/// `ShopperOrder`, and this card has only the status string. Drawn only when
/// the caller passes no `statusPill`.
class _BuiltInStatusPill extends StatelessWidget {
  const _BuiltInStatusPill({required this.info});

  final _StatusPresentation info;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.statusPillPadH,
        vertical: AgoraTokens.statusPillPadV,
      ),
      decoration: BoxDecoration(
        color: info.fill,
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
        border: info.edge == null
            ? null
            : Border.all(color: info.edge!, width: AgoraTokens.hairlineWidth),
      ),
      child: Text(
        info.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AgoraTokens.localized(context, AgoraTokens.title115)
            .copyWith(color: info.color),
      ),
    );
  }
}

/// 56 square, r13: the order's product photo, as 2f's `_Thumb`, decoded at
/// its box (`remote_image_decode.dart`), since store photos can be camera
/// size. No photo is a glyph on the theme's own container.
class _OrderThumb extends StatelessWidget {
  const _OrderThumb({required this.imageUrl});

  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final resolved = resolveMediaUrl(
      imageUrl,
      bucketCandidates: productImageBuckets,
    ).trim();

    Widget fallback() => Container(
          width: AgoraTokens.logoTile56,
          height: AgoraTokens.logoTile56,
          alignment: Alignment.center,
          color: scheme.surfaceContainerHighest,
          child: Icon(
            Icons.shopping_bag_outlined,
            size: AgoraTokens.icon21,
            color: scheme.onSurfaceVariant,
          ),
        );

    return ClipRRect(
      borderRadius: BorderRadius.circular(AgoraTokens.r13),
      child: SizedBox(
        width: AgoraTokens.logoTile56,
        height: AgoraTokens.logoTile56,
        child: resolved.isEmpty
            ? fallback()
            : CachedNetworkImage(
                imageUrl: resolved,
                width: AgoraTokens.logoTile56,
                height: AgoraTokens.logoTile56,
                fit: BoxFit.cover,
                memCacheWidth: coverDecodeWidth(
                  context,
                  AgoraTokens.logoTile56,
                  AgoraTokens.logoTile56,
                ),
                imageRenderMethodForWeb: remoteImageWebRender,
                placeholder: (_, __) => fallback(),
                errorWidget: (_, __, ___) => fallback(),
              ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: headingMedium.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.micro),
              Text(
                subtitle,
                style: bodySmall.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.65),
                ),
              ),
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

class _ActionIconButton extends StatefulWidget {
  const _ActionIconButton({
    required this.icon,
    required this.onTap,
    this.compact = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool compact;

  @override
  State<_ActionIconButton> createState() => _ActionIconButtonState();
}

class _ActionIconButtonState extends State<_ActionIconButton> {
  double _scale = 1;

  void _setScale(double value) {
    if (!mounted) {
      return;
    }
    setState(() => _scale = value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = widget.compact ? 40.0 : 44.0;

    return AnimatedScale(
      scale: _scale,
      duration: AppDuration.standard,
      curve: Curves.easeOutCubic,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.button),
        child: Ink(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary,
            borderRadius: BorderRadius.circular(AppRadius.button),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.primary.withOpacity(0.24),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.button),
            onHighlightChanged: (highlighted) =>
                _setScale(highlighted ? 0.95 : 1),
            onTap: () {
              HapticFeedback.lightImpact();
              widget.onTap();
            },
            child: Center(
              child: Icon(
                widget.icon,
                size: widget.compact ? 18 : 20,
                color: theme.colorScheme.onPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusPresentation {
  const _StatusPresentation({
    required this.label,
    required this.color,
    this.fill,
    this.edge,
  });

  final String label;

  /// Text colour.
  final Color color;

  /// Pill fill; null for the outlined (settled, cancelled) looks.
  final Color? fill;

  /// Pill edge; null for the tinted in-flight look.
  final Color? edge;

  _StatusPresentation withLabel(String value) => _StatusPresentation(
        label: value,
        color: color,
        fill: fill,
        edge: edge,
      );
}
