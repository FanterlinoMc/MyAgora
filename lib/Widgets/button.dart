import 'package:flutter/material.dart';

import 'card.dart';

enum CloudButtonState { idle, processing, success, error }

class CloudButton extends StatefulWidget {
  final String name;
  final VoidCallback? onPressed;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final bool isPrimary;
  final CloudButtonState state;
  final String? successLabel;
  final String? errorLabel;
  final double? textSize;

  const CloudButton({
    super.key,
    required this.name,
    required this.onPressed,
    this.width,
    this.height,
    this.margin,
    this.padding,
    this.borderRadius =
        const BorderRadius.all(Radius.circular(16)), // Increased for comfort
    this.isPrimary = false,
    this.state = CloudButtonState.idle,
    this.successLabel,
    this.errorLabel,
    this.textSize,
  });

  @override
  State<CloudButton> createState() => _CloudButtonState();
}

class _CloudButtonState extends State<CloudButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    Color backgroundColor;
    Widget content;
    bool isEnabled =
        widget.onPressed != null && widget.state == CloudButtonState.idle;

    switch (widget.state) {
      case CloudButtonState.processing:
        backgroundColor = widget.isPrimary
            ? colorScheme.primary.withOpacity(0.8)
            : colorScheme.surfaceVariant;
        content = SizedBox(
          height: 20,
          width: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(
                widget.isPrimary ? colorScheme.onPrimary : colorScheme.primary),
          ),
        );
        break;
      case CloudButtonState.success:
        backgroundColor = Colors.green.withOpacity(0.8);
        content = const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_rounded, color: Colors.white, size: 20),
          ],
        );
        break;
      case CloudButtonState.error:
        backgroundColor = colorScheme.error.withOpacity(0.8);
        content = const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, color: Colors.white, size: 20),
          ],
        );
        break;
      case CloudButtonState.idle:
        backgroundColor =
            widget.isPrimary ? colorScheme.primary : colorScheme.surface;
        content = Padding(
          padding: widget.height != null && widget.height! < 40
              ? const EdgeInsets.symmetric(horizontal: 8.0, vertical: 0)
              : const EdgeInsets.all(15.0),
          child: Center(
            child: Text(
              widget.name,
              key: const ValueKey('idle_label'),
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: widget.isPrimary
                    ? colorScheme.onPrimary
                    : colorScheme.primary,
                fontSize: widget.textSize,
              ),
            ),
          ),
        );
        break;
    }

    return MouseRegion(
      cursor: isEnabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTapDown: (_) => isEnabled ? _controller.forward() : null,
        onTapUp: (_) => isEnabled ? _controller.reverse() : null,
        onTapCancel: () => isEnabled ? _controller.reverse() : null,
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              width: widget.width,
              height: widget.height ?? 54,
              decoration: BoxDecoration(
                color: backgroundColor,
                borderRadius: widget.state == CloudButtonState.processing
                    ? BorderRadius.circular(30)
                    : widget.borderRadius,
                boxShadow: widget.isPrimary && isEnabled
                    ? [
                        BoxShadow(
                          color: colorScheme.primary.withOpacity(0.2),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        )
                      ]
                    : [],
                border:
                    !widget.isPrimary && widget.state == CloudButtonState.idle
                        ? Border.all(
                            color: colorScheme.primary.withOpacity(0.2),
                            width: 1.5)
                        : null,
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: isEnabled ? widget.onPressed : null,
                  borderRadius: widget.borderRadius,
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: content,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}







































// class CloudButtonTow extends StatelessWidget {
  // final Widget? name;
  // final VoidCallback? onPressed;
  // final double? elevation;
//
  // const CloudButtonTow({
    // super.key,
    // required this.name,
    // required this.onPressed,
    // this.elevation,
  // });
  // @override
  // Widget build(BuildContext context) {
    // return Padding(
      // padding: const EdgeInsets.all(8.0),
      // child: Container(
        // height:
            // ResponsiveValue(context, defaultValue: 50.0, conditionalValues: [
          // const Condition.smallerThan(name: TABLET, value: bottonH),
          // const Condition.smallerThan(name: DESKTOP, value: bottonHT),
        // ]).value,
        // width:
            // ResponsiveValue(context, defaultValue: 200.0, conditionalValues: [
          // const Condition.smallerThan(
            // name: TABLET,
            // value: bottonW,
          // ),
        // ]).value,
        // decoration: BoxDecoration(
          // borderRadius: BorderRadius.circular(10.0),
        ///  color: appBarColor,
        // ),
        // child: ElevatedButton(
        //    splashColor: Colors.white,
          //  elevation: elevation,
            // onPressed: onPressed,
            // child: name),
      // ),
    // );
  // }
// }
//







