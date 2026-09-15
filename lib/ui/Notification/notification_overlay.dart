import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Models/notification_model.dart';
import '../../helpers/localization_helper.dart';

class NotificationOverlay extends ConsumerStatefulWidget {
  final Widget child;
  final Duration displayDuration;

  const NotificationOverlay({
    super.key,
    required this.child,
    this.displayDuration = const Duration(seconds: 4),
  });

  @override
  ConsumerState<NotificationOverlay> createState() =>
      _NotificationOverlayState();
}

class _NotificationOverlayState extends ConsumerState<NotificationOverlay>
    with TickerProviderStateMixin {
  OverlayEntry? _overlayEntry;
  AnimationController? _animationController;
  Animation<Offset>? _slideAnimation;
  Animation<double>? _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController!,
      curve: Curves.easeOut,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController!,
      curve: Curves.easeOut,
    ));
  }

  @override
  void dispose() {
    _animationController?.dispose();
    _hideNotification();
    super.dispose();
  }

  void showNotification({
    required String title,
    required String message,
    required NotificationType type,
    VoidCallback? onTap,
  }) {
    _hideNotification();

    _overlayEntry = OverlayEntry(
      builder: (context) => _buildNotificationOverlay(
        title: title,
        message: message,
        type: type,
        onTap: onTap,
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
    _animationController?.forward();

    Future.delayed(widget.displayDuration, () {
      _hideNotification();
    });
  }

  void _hideNotification() {
    if (_overlayEntry != null) {
      _animationController?.reverse().then((_) {
        _overlayEntry?.remove();
        _overlayEntry = null;
      });
    }
  }

  Widget _buildNotificationOverlay({
    required String title,
    required String message,
    required NotificationType type,
    VoidCallback? onTap,
  }) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 16,
      left: 16,
      right: 16,
      child: SlideTransition(
        position: _slideAnimation!,
        child: FadeTransition(
          opacity: _fadeAnimation!,
          child: _buildNotificationCard(
            title: title,
            message: message,
            type: type,
            onTap: onTap,
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationCard({
    required String title,
    required String message,
    required NotificationType type,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _getNotificationColor(type),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).shadowColor.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            _buildNotificationIcon(type),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () {
                  onTap();
                  _hideNotification();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    ref.l((localizations) => localizations.view ?? 'View'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationIcon(NotificationType type) {
    IconData iconData;
    Color iconColor = Colors.white;

    switch (type) {
      case NotificationType.newOrder:
        iconData = Icons.shopping_cart;
        break;
      case NotificationType.newMessage:
        iconData = Icons.message;
        break;
      case NotificationType.orderStatusUpdate:
      case NotificationType.orderCancelled:
        iconData = Icons.update;
        break;
      case NotificationType.dailySummary:
        iconData = Icons.summarize;
        break;
      case NotificationType.general:
        iconData = Icons.notifications;
        break;
      case NotificationType.test:
        iconData = Icons.notifications_active;
        break;
    }

    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        iconData,
        color: iconColor,
        size: 18,
      ),
    );
  }

  Color _getNotificationColor(NotificationType type) {
    switch (type) {
      case NotificationType.newOrder:
        return Theme.of(context).colorScheme.secondary;
      case NotificationType.newMessage:
        return Theme.of(context).colorScheme.primary;
      case NotificationType.orderStatusUpdate:
      case NotificationType.orderCancelled:
        return Theme.of(context).colorScheme.tertiary;
      case NotificationType.dailySummary:
        return Theme.of(context).colorScheme.primary;
      case NotificationType.general:
        return Theme.of(context).colorScheme.secondary;
      case NotificationType.test:
        return Theme.of(context).colorScheme.tertiary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}

class NotificationOverlayService {
  static void showNotification({
    required BuildContext context,
    required String title,
    required String message,
    NotificationType type = NotificationType.newOrder,
    VoidCallback? onTap,
    Duration duration = const Duration(seconds: 4),
  }) {
    final overlay = Overlay.of(context);

    final overlayEntry = OverlayEntry(
      builder: (context) => _buildNotificationWidget(
        context: context,
        title: title,
        message: message,
        type: type,
        onTap: onTap,
        duration: duration,
      ),
    );

    overlay.insert(overlayEntry);

    Future.delayed(duration, () {
      overlayEntry.remove();
    });
  }

  static Widget _buildNotificationWidget({
    required BuildContext context,
    required String title,
    required String message,
    required NotificationType type,
    VoidCallback? onTap,
    required Duration duration,
  }) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 16,
      left: 16,
      right: 16,
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _getNotificationColor(type),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).shadowColor.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              _buildNotificationIcon(type),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      message,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    onTap();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'View',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static Widget _buildNotificationIcon(NotificationType type) {
    IconData iconData;

    switch (type) {
      case NotificationType.newOrder:
        iconData = Icons.shopping_cart;
        break;
      case NotificationType.newMessage:
        iconData = Icons.message;
        break;
      case NotificationType.orderStatusUpdate:
      case NotificationType.orderCancelled:
        iconData = Icons.update;
        break;
      case NotificationType.dailySummary:
        iconData = Icons.summarize;
        break;
      case NotificationType.general:
        iconData = Icons.notifications;
        break;
      case NotificationType.test:
        iconData = Icons.notifications_active;
        break;
    }

    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        iconData,
        color: Colors.white,
        size: 18,
      ),
    );
  }

  static Color _getNotificationColor(NotificationType type) {
    switch (type) {
      case NotificationType.newOrder:
        return const Color(0xFF4CAF50); // Green - theme-independent
      case NotificationType.newMessage:
        return const Color(0xFF2196F3); // Blue - theme-independent
      case NotificationType.orderStatusUpdate:
      case NotificationType.orderCancelled:
        return const Color(0xFFFF9800); // Orange - theme-independent
      case NotificationType.dailySummary:
        return const Color(0xFF9C27B0); // Purple - theme-independent
      case NotificationType.general:
        return const Color(0xFF009688); // Teal - theme-independent
      case NotificationType.test:
        return const Color(0xFF607D8B); // Blue grey - theme-independent
    }
  }
}
