import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/event_bus/app_event_bus.dart';

/// A global overlay that listens to the AppEventBus and displays
/// feedback (snackbars, notifications) to the user.
/// This ensures a consistent real-time feedback loop across the entire app.
class GlobalEventOverlay extends ConsumerStatefulWidget {
  final Widget child;
  const GlobalEventOverlay({super.key, required this.child});

  @override
  ConsumerState<GlobalEventOverlay> createState() => _GlobalEventOverlayState();
}

class _GlobalEventOverlayState extends ConsumerState<GlobalEventOverlay> {
  StreamSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _subscribe();
    });
  }

  void _subscribe() {
    _subscription?.cancel();
    _subscription = ref.read(eventBusProvider).stream.listen((event) {
      if (event is AppNotificationEvent) {
        _showNotification(event);
      }
    });
  }

  void _showNotification(AppNotificationEvent event) {
    if (!mounted) return;

    final colorScheme = Theme.of(context).colorScheme;
    
    // Palette roles, the same pairs as `SnackBarHelper`: success the green
    // `secondary`, error `error`, warning the amber `tertiary`, info the M3
    // snackbar default `inverseSurface`. Content is always the on-role.
    Color backgroundColor;
    Color foregroundColor;
    IconData icon;

    switch (event.type) {
      case NotificationType.success:
        backgroundColor = colorScheme.secondary;
        foregroundColor = colorScheme.onSecondary;
        icon = Icons.check_circle_outline;
        break;
      case NotificationType.error:
        backgroundColor = colorScheme.error;
        foregroundColor = colorScheme.onError;
        icon = Icons.error_outline;
        break;
      case NotificationType.warning:
        backgroundColor = colorScheme.tertiary;
        foregroundColor = colorScheme.onTertiary;
        icon = Icons.warning_amber_outlined;
        break;
      case NotificationType.info:
        backgroundColor = colorScheme.inverseSurface;
        foregroundColor = colorScheme.onInverseSurface;
        icon = Icons.info_outline;
        break;
    }

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: foregroundColor, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                event.message,
                style: TextStyle(color: foregroundColor),
              ),
            ),
          ],
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(12),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
