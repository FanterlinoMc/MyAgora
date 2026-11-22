import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum SnackBarType { success, error, info, warning }

class SnackBarHelper {
  static void show({
    required BuildContext context,
    required String message,
    String? title,
    SnackBarType type = SnackBarType.info,
    Duration duration = const Duration(seconds: 3),
    VoidCallback? onAction,
    String? actionLabel,
  }) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    // Trigger haptic feedback based on type
    switch (type) {
      case SnackBarType.success:
        HapticFeedback.lightImpact();
        break;
      case SnackBarType.error:
        HapticFeedback.heavyImpact();
        break;
      case SnackBarType.warning:
        HapticFeedback.mediumImpact();
        break;
      case SnackBarType.info:
        HapticFeedback.selectionClick();
        break;
    }

    final backgroundColor = _getBackgroundColor(cs, type);
    final foregroundColor = _getForegroundColor(cs, type);
    final icon = _getIcon(type);

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: foregroundColor.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: foregroundColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null)
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: foregroundColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: foregroundColor.withOpacity(0.9),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: backgroundColor,
        duration: duration,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        action: actionLabel != null
            ? SnackBarAction(
                label: actionLabel,
                textColor: foregroundColor,
                onPressed: onAction ?? () {},
              )
            : null,
      ),
    );
  }

  static void success(BuildContext context, String message,
      {String? title, Duration? duration}) {
    show(
      context: context,
      message: message,
      title: title,
      type: SnackBarType.success,
      duration: duration ?? const Duration(seconds: 3),
    );
  }

  static void error(BuildContext context, String message,
      {String? title, Duration? duration, VoidCallback? onRetry}) {
    show(
      context: context,
      message: message,
      title: title,
      type: SnackBarType.error,
      duration: duration ?? const Duration(seconds: 4),
      actionLabel: onRetry != null ? 'Retry' : null,
      onAction: onRetry,
    );
  }

  static void info(BuildContext context, String message,
      {String? title, Duration? duration}) {
    show(
      context: context,
      message: message,
      title: title,
      type: SnackBarType.info,
      duration: duration ?? const Duration(seconds: 3),
    );
  }

  static void warning(BuildContext context, String message,
      {String? title, Duration? duration}) {
    show(
      context: context,
      message: message,
      title: title,
      type: SnackBarType.warning,
      duration: duration ?? const Duration(seconds: 3),
    );
  }

  // Palette roles only (redesign 2026-11-22): success is the green family
  // (`secondary`), error is `error`, warning is the amber `tertiary`, and info
  // is the M3 snackbar default (`inverseSurface`) so it never reads as a
  // second success. Every foreground is the matching on-role, because in dark
  // mode `secondary` and `tertiary` are light fills and white text fails.
  static Color _getBackgroundColor(ColorScheme cs, SnackBarType type) {
    switch (type) {
      case SnackBarType.success:
        return cs.secondary;
      case SnackBarType.error:
        return cs.error;
      case SnackBarType.warning:
        return cs.tertiary;
      case SnackBarType.info:
        return cs.inverseSurface;
    }
  }

  static Color _getForegroundColor(ColorScheme cs, SnackBarType type) {
    switch (type) {
      case SnackBarType.success:
        return cs.onSecondary;
      case SnackBarType.error:
        return cs.onError;
      case SnackBarType.warning:
        return cs.onTertiary;
      case SnackBarType.info:
        return cs.onInverseSurface;
    }
  }

  static IconData _getIcon(SnackBarType type) {
    switch (type) {
      case SnackBarType.success:
        return Icons.check_circle_rounded;
      case SnackBarType.error:
        return Icons.error_rounded;
      case SnackBarType.warning:
        return Icons.warning_rounded;
      case SnackBarType.info:
        return Icons.info_rounded;
    }
  }
}
