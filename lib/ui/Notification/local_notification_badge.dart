import 'package:badges/badges.dart' as badges;
// import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helpers/app_logger.dart';
import '../../providers/notification_provider.dart';
import '../../helpers/streams_providers.dart';

class LocalNotificationBadge extends ConsumerWidget {
  final Widget child;
  final VoidCallback? onTap;

  const LocalNotificationBadge({
    super.key,
    required this.child,
    this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateStraem).value;

    if (user == null) {
      return GestureDetector(
        onTap: onTap,
        child: child,
      );
    }

    return ref.watch(unreadNotificationsCountProvider).when(
          data: (count) {
            if (count == 0) {
              return GestureDetector(
                onTap: onTap,
                child: child,
              );
            }

            return badges.Badge(
              badgeContent: Text(
                count.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              badgeStyle: const badges.BadgeStyle(
                badgeColor: Colors.red,
                padding: EdgeInsets.all(4),
              ),
              child: GestureDetector(
                onTap: onTap,
                child: child,
              ),
            );
          },
          loading: () => GestureDetector(
            onTap: onTap,
            child: child,
          ),
          error: (error, stack) {
            AppLogger.debug('Error loading notification count: $error');
            return GestureDetector(
              onTap: onTap,
              child: child,
            );
          },
        );
  }
}
