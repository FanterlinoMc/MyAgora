import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/app_localizations.dart';

class FavoriteHeartButton extends StatefulWidget {
  const FavoriteHeartButton({
    super.key,
    required this.isFavorited,
    required this.onPressed,
    this.isBusy = false,
    this.size = 22,
    this.iconColor,
    this.activeColor,
    this.backgroundColor,
    this.tooltip,
  });

  final bool isFavorited;
  final bool isBusy;
  final double size;
  final Color? iconColor;
  final Color? activeColor;
  final Color? backgroundColor;
  final String? tooltip;
  final VoidCallback onPressed;

  @override
  State<FavoriteHeartButton> createState() => _FavoriteHeartButtonState();
}

class _FavoriteHeartButtonState extends State<FavoriteHeartButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );

  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(begin: 1, end: 1.18)
          .chain(CurveTween(curve: Curves.easeOutCubic)),
      weight: 45,
    ),
    TweenSequenceItem(
      tween: Tween<double>(begin: 1.18, end: 0.94)
          .chain(CurveTween(curve: Curves.easeInOut)),
      weight: 25,
    ),
    TweenSequenceItem(
      tween: Tween<double>(begin: 0.94, end: 1)
          .chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 30,
    ),
  ]).animate(_controller);

  late final Animation<double> _glow = Tween<double>(
    begin: 0,
    end: 1,
  ).animate(
    CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    ),
  );

  @override
  void didUpdateWidget(covariant FavoriteHeartButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isFavorited != widget.isFavorited) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeColor =
        widget.activeColor ?? Theme.of(context).colorScheme.error;
    final iconColor = widget.iconColor ??
        (widget.isFavorited
            ? activeColor
            : Theme.of(context).colorScheme.onSurfaceVariant);

    final l10n = AppLocalizations.of(context);

    return Tooltip(
      message: widget.tooltip ??
          (widget.isFavorited
              ? (l10n?.arFixBRemoveFavorite ?? 'Remove favorite')
              : (l10n?.arFixBAddFavorite ?? 'Add favorite')),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.scale(
            scale: _scale.value,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.backgroundColor,
                boxShadow: [
                  if (_glow.value > 0.02)
                    BoxShadow(
                      color: activeColor.withOpacity(0.24 * _glow.value),
                      blurRadius: 16 * _glow.value,
                      spreadRadius: 3 * _glow.value,
                    ),
                ],
              ),
              child: child,
            ),
          );
        },
        child: IconButton(
          onPressed: widget.isBusy
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  widget.onPressed();
                },
          icon: widget.isBusy
              ? SizedBox(
                  width: widget.size,
                  height: widget.size,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: activeColor,
                  ),
                )
              : AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (child, animation) {
                    return ScaleTransition(scale: animation, child: child);
                  },
                  child: Icon(
                    widget.isFavorited
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    key: ValueKey<bool>(widget.isFavorited),
                    size: widget.size,
                    color: iconColor,
                  ),
                ),
        ),
      ),
    );
  }
}

void showFavoriteFeedback(
  BuildContext context, {
  required String message,
  bool isError = false,
}) {
  if (message.trim().isEmpty) {
    return;
  }

  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      duration: const Duration(milliseconds: 1400),
      behavior: SnackBarBehavior.floating,
      backgroundColor: isError
          ? Theme.of(context).colorScheme.error
          : Theme.of(context).colorScheme.inverseSurface,
    ),
  );
}
