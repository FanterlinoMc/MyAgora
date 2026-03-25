import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'spacing.dart';

class CloudCard extends StatefulWidget {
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
  State<CloudCard> createState() => _CloudCardState();
}

class _CloudCardState extends State<CloudCard> {
  bool _hovering = false;
  bool _pressed = false;

  void _setHovering(bool value) {
    if (!mounted || _hovering == value) {
      return;
    }
    setState(() => _hovering = value);
  }

  void _setPressed(bool value) {
    if (!mounted || _pressed == value) {
      return;
    }
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scale = _pressed ? 0.98 : (_hovering ? 1.02 : 1.0);

    return MouseRegion(
      onEnter: (_) => _setHovering(true),
      onExit: (_) => _setHovering(false),
      child: AnimatedScale(
        duration: AppDuration.standard,
        curve: AppCurves.stateChange,
        scale: scale,
        child: AnimatedContainer(
          duration: AppDuration.standard,
          curve: AppCurves.stateChange,
          height: widget.height,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.surface.withOpacity(0.98),
                theme.colorScheme.surfaceVariant.withOpacity(0.22),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(AppRadius.card),
            boxShadow: [
              BoxShadow(
                color:
                    theme.colorScheme.shadow.withOpacity(_hovering ? 0.16 : 0.1),
                blurRadius: _hovering ? 24 : 14,
                offset: const Offset(0, 8),
              ),
            ],
            border: Border.all(
              color: _hovering
                  ? theme.colorScheme.primary.withOpacity(0.24)
                  : theme.colorScheme.outline.withOpacity(0.12),
              width: 1.2,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.card),
              splashColor: theme.colorScheme.primary.withOpacity(0.1),
              highlightColor: theme.colorScheme.primary.withOpacity(0.05),
              onHighlightChanged: _setPressed,
              onTap: widget.onTap == null
                  ? null
                  : () {
                      HapticFeedback.selectionClick();
                      widget.onTap?.call();
                    },
              child: widget.child,
            ),
          ),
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







