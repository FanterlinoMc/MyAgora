import 'package:clowdstores/Widgets/card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/coming_soon.dart';
import '../../../Widgets/text-styles.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';

class TextProRowView extends StatelessWidget {
  final Map<String, dynamic>? searchInfo;

  const TextProRowView({super.key, this.searchInfo});

  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      final saveRoom = ref.watch(sendMessageNotifer);
      final router = ref.read(cacheState);
      final localizations = AppLocalizations('ar'); // Default to Arabic

      return Row(
        children: [
          _buildActionCard(
            context: context,
            icon: const Icon(Icons.favorite_outline_outlined,
                size: 15, color: Colors.red),
            label: localizations.favorite,
            onTap: () => _showComingSoon(context),
          ),
          _buildActionCard(
            context: context,
            icon: const Icon(Icons.reviews_outlined,
                size: 15, color: Colors.indigo),
            label: localizations.review,
            onTap: () => _handleReviewTap(router, context, ref),
          ),
          _buildActionCard(
            context: context,
            icon:
                const Icon(Icons.location_pin, size: 15, color: Colors.orange),
            label: localizations.location,
            onTap: () => _handleLocationTap(router, context),
          ),
          _buildActionCard(
            context: context,
            icon: const Icon(Icons.message_outlined,
                size: 15, color: Colors.blue),
            label: localizations.chats,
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
      child: CloudCard(
        // padding: const EdgeInsets.only(top: 0, bottom: 0),
        // margin: const EdgeInsets.only(top: 10, bottom: 10),
        // outlined: true,
        // height: 40,
        // width: 40,
        child: InkWell(
          onTap: onTap,
          child: Chip(
            label:
                Text(textAlign: TextAlign.center, label, style: rowTextStyle),
            avatar: icon,
          ),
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
            builder: (context) => AlertDialog(
              title: const Text('Login Required'),
              content: const Text(
                  'You need to log in or sign up to continue to checkout.'),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.push('/SgingInPage');
                  },
                  child: const Text('Login / Sign Up'),
                ),
              ],
            ),
          );
        } else {
          try {
            router.chanageRandomString(searchInfo!['userId']);
            router.routeSates();
            context.push("/ReviewPage");
          } catch (e) {
            debugPrint('Error navigating to review page: $e');
          }
        }
      },
      loading: () {},
      error: (e, s) {},
    );
  }

  void _handleLocationTap(dynamic router, BuildContext context) {
    try {
      router
        ..chanageLat(searchInfo!['latitude'])
        ..chanageLng(searchInfo!['longitude'])
        ..chanageRandomMap(searchInfo!['categories'])
        ..routeSates();
      context.push("/NearMe");
    } catch (e) {
      debugPrint('Error navigating to location: $e');
    }
  }

  void _handleChatTap(saveRoom, BuildContext context, WidgetRef ref) {
    final authState = ref.read(authStateStraem);
//  final addTOCart = ref.read(cartNotifer);
    authState.when(
      data: (user) async {
        if (user == null) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Login Required'),
              content: const Text(
                  'You need to log in or sign up to continue to checkout.'),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.push('/SgingInPage');
                  },
                  child: const Text('Login / Sign Up'),
                ),
              ],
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

            context.push("/ChatList");
          } catch (e) {
            debugPrint('Error starting chat: $e');
          }
        }
      },
      loading: () {},
      error: (e, s) {},
    );
  }
}
