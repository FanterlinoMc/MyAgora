import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'spacing.dart';

/// The generic tappable card, flat per the 2026-11-22 redesign: a white card
/// (`surfaceContainerLow`) with a 1px `outlineVariant` edge at r16, no shadow
/// and no hover scale. The API (`child`, `height`, `onTap`) is unchanged.
class CloudCard extends StatelessWidget {
  final Widget child;
  final double? height;
  final VoidCallback? onTap;
  const CloudCard({
    super.key,
    required this.child,
    this.height,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppRadius.card);

    return SizedBox(
      height: height,
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: theme.colorScheme.outlineVariant, width: 1),
        ),
        child: InkWell(
          borderRadius: radius,
          splashColor: theme.colorScheme.primary.withOpacity(0.08),
          highlightColor: theme.colorScheme.primary.withOpacity(0.04),
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap?.call();
                },
          child: child,
        ),
      ),
    );
  }
}



























































/// A responsive card widget for consistent, production-ready UI.
/// - Automatically adapts width, height, borderRadius, and padding to screen size if not provided.
/// - Use [width] and [height] for explicit sizing, or let it scale responsively.
// class CloudCard extends StatelessWidget {
  // final Widget child;
  // final double? width;
  // final double? height;
  // final EdgeInsetsGeometry? padding;
  // final EdgeInsetsGeometry? margin;
  // final BorderRadiusGeometry? borderRadius;
  // final List<BoxShadow>? boxShadow;
  // final bool outlined;
//
  // const CloudCard({
    // super.key,
    // required this.child,
    // this.width,
    // this.height,
    // this.padding,
    // this.margin,
    // this.borderRadius,
    // this.boxShadow,
    // this.outlined = false,
  // });
//
  // @override
  // Widget build(BuildContext context) {
    // final Size size = MediaQuery.of(context).size;
    //Responsive defaults
    // final double defaultWidth = size.width < 400
        // ? size.width * 0.92
        // : size.width < 800
            // ? size.width * 0.45
            // : 350;
    // final double defaultHeight = size.height < 600
        // ? size.height * 0.18
        // : size.height < 1000
            // ? size.height * 0.22
            // : 220;
    // final BorderRadiusGeometry effectiveRadius =
        // borderRadius ?? BorderRadius.circular(size.width < 400 ? 10 : 16);
    // final EdgeInsetsGeometry effectivePadding =
        // padding ?? EdgeInsets.all(size.width < 400 ? 8 : 16);
//
    // return Padding(
      // padding: margin ?? const EdgeInsets.all(5.0),
      // child: Container(
        // width: width ?? defaultWidth,
        // height: height ?? defaultHeight,
          // padding: effectivePadding,
        // decoration: BoxDecoration(
          // borderRadius: effectiveRadius,
          // gradient: LinearGradient(
            // colors: [
              // lightGreenBackground.withOpacity(0.05),
              // Colors.white,
            // ],
            // begin: Alignment.topLeft,
            // end: Alignment.bottomRight,
          // ),
          // border: outlined
              // ? Border.all(color: lightGreenBackground, width: 1)
              // : null,
          // boxShadow: boxShadow ??
              // [
                // BoxShadow(
                  // color: Colors.black.withOpacity(0.04),
                  // blurRadius: 8,
                  // offset: const Offset(0, 2),
                // ),
              // ],
        // ),
        // child: child,
      // ),
    // );
  // }
// }
//







