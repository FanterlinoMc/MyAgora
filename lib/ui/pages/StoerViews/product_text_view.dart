import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/coming_soon.dart';
import '../../../Widgets/text_styles.dart';
import '../../../helpers/app_logger.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';

class ProductTextView extends ConsumerWidget {
  final Map<String, dynamic>? searchInfo;

  const ProductTextView({super.key, this.searchInfo});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Consumer(builder: (context, ref, child) {
      final saveRoom = ref.watch(sendMessageNotifer);
      final router = ref.read(cacheState);

      return Row(
        children: [
          _buildActionCard(
            context: context,
            icon: Icon(Icons.favorite_outline_outlined,
                size: 15, color: Theme.of(context).colorScheme.primary),
            label: ref.l((localizations) => localizations.favorite),
            onTap: () => _showComingSoon(context),
          ),
          _buildActionCard(
            context: context,
            icon: Icon(Icons.reviews_outlined,
                size: 15, color: Theme.of(context).colorScheme.primary),
            label: ref.l((localizations) => localizations.review),
            onTap: () => _handleReviewTap(router, context, ref),
          ),
          _buildActionCard(
            context: context,
            icon: Icon(Icons.location_pin,
                size: 15, color: Theme.of(context).colorScheme.primary),
            label: ref.l((localizations) => localizations.location),
            onTap: () => _handleLocationTap(router, context),
          ),
          _buildActionCard(
            context: context,
            icon: Icon(Icons.message_outlined,
                size: 15, color: Theme.of(context).colorScheme.primary),
            label: ref.l((localizations) => localizations.chats),
            onTap: () => _handleChatTap(saveRoom, context, ref),
          ),
        ],
      );
    });
  }

  Widget _buildActionCard({
    required BuildContext context,
    required Icon icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Chip(
          labelStyle: rowTextStyle.copyWith(
              color: Theme.of(context).colorScheme.onSurface),
          shadowColor: Theme.of(context).colorScheme.shadow.withOpacity(0.1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.1),
              width: 1.5,
            ),
          ),
          label: Text(
              textAlign: TextAlign.center,
              label,
              style: rowTextStyle.copyWith(
                  color: Theme.of(context).colorScheme.onSurface)),
          avatar: icon,
        ),
      ),
    );
  }

  void _showComingSoon(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => const ComingSoon(),
    );
  }

  void _handleReviewTap(dynamic router, BuildContext context, WidgetRef ref) {
    final authState = ref.read(authStateStraem);
    //  final addTOCart = ref.read(cartNotifer);
    authState.when(
      data: (user) async {
        if (user == null) {
          showDialog(
            context: context,
            builder: (context) => AnimatedPadding(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              padding: MediaQuery.of(context).viewInsets,
              child: AlertDialog(
                title: Text(ref.l(
                    (localizations) => localizations.authenticationRequired)),
                content: Text(ref.l(
                    (localizations) => localizations.authenticationRequired)),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    child:
                        Text(ref.l((localizations) => localizations.dismiss)),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      if (context.mounted) {
                        context.push('/SignInPage');
                      }
                    },
                    child: Text(ref.l((localizations) => localizations.signIn)),
                  ),
                ],
              ),
            ),
          );
        } else {
          try {
            router.chanageRandomString(searchInfo!['userId']);
            router.routeSates();
            if (context.mounted) {
              // Navigate to the store reviews page (uses route added in router.dart)
              final storeId = searchInfo!['userId']?.toString() ?? '';
              if (storeId.isNotEmpty) {
                context.push('/store/$storeId/reviews');
              } else {
                AppLogger.debug('storeId missing in searchInfo, fallback to /ReviewPage');
                context.push('/ReviewPage');
              }
            }
          } catch (e) {
            AppLogger.debug('Error navigating to review page: $e');
          }
        }
      },
      loading: () {},
      error: (e, s) {},
    );
  }

  void _handleLocationTap(dynamic router, BuildContext context) {
    try {
      // Validate store data before navigation
      final lat = searchInfo!['latitude']?.toDouble();
      final lng = searchInfo!['longitude']?.toDouble();
      final categories = searchInfo!['categories']?.toString() ?? '';
      final businessName = searchInfo!['businessName']?.toString() ?? 'Store';

      if (lat == null || lng == null) {
        AppLogger.debug('Invalid coordinates: lat=$lat, lng=$lng');
        _showLocationError(context, 'Invalid location data');
        return;
      }

      if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
        AppLogger.debug('Coordinates out of range: lat=$lat, lng=$lng');
        _showLocationError(context, 'Location coordinates are invalid');
        return;
      }

      router
        ..chanageLat(lat)
        ..chanageLng(lng)
        ..chanageRandomMap(categories)
        ..chanageName(businessName)
        ..routeSates();

      if (context.mounted) {
        context.push('/NearMe');
      }
    } catch (e) {
      AppLogger.debug('Error navigating to location: $e');
      _showLocationError(context, 'Failed to navigate to location');
    }
  }

  void _showLocationError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _handleChatTap(saveRoom, BuildContext context, WidgetRef ref) {
    final authState = ref.read(authStateStraem);
    //  final addTOCart = ref.read(cartNotifer);
    authState.when(
      data: (user) async {
        if (user == null) {
          showDialog(
            context: context,
            builder: (context) => AnimatedPadding(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              padding: MediaQuery.of(context).viewInsets,
              child: AlertDialog(
                title: Text(ref.l(
                    (localizations) => localizations.authenticationRequired)),
                content: Text(ref.l(
                    (localizations) => localizations.authenticationRequired)),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    child:
                        Text(ref.l((localizations) => localizations.dismiss)),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      if (context.mounted) {
                        context.push('/SignInPage');
                      }
                    },
                    child: Text(ref.l((localizations) => localizations.signIn)),
                  ),
                ],
              ),
            ),
          );
        } else {
          try {
            saveRoom.updateMessageDetails(
              photoUrl: searchInfo!['photoUrl'],
            );

            saveRoom.determineMessageSender(searchInfo!['userId']);
            saveRoom.generateNewRoomId();
            saveRoom.saveRoom(
              senderId: searchInfo!['userId'],
              roomId: searchInfo!['userId'],
              photoUrl: searchInfo!['photoUrl'],
              userName: saveRoom.name,
              storeName: searchInfo!['businessName'],
            );

            if (context.mounted) {
              context.push('/ChatList');
            }
          } catch (e) {
            AppLogger.debug('Error starting chat: $e');
          }
        }
      },
      loading: () {},
      error: (e, s) {},
    );
  }
}
