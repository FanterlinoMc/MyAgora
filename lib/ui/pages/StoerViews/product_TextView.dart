import 'package:clowdstores/Widgets/card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/coming_soon.dart';
import '../../../Widgets/text-styles.dart';
import '../../../helpers/change_notifiiers.dart';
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
                size: 22, color: Colors.red),
            label: localizations.favorite,
            onTap: () => _showComingSoon(context),
          ),
          _buildActionCard(
            context: context,
            icon: const Icon(Icons.reviews_outlined,
                size: 22, color: Colors.indigo),
            label: localizations.review,
            onTap: () => _handleReviewTap(router, context),
          ),
          _buildActionCard(
            context: context,
            icon:
                const Icon(Icons.location_pin, size: 22, color: Colors.orange),
            label: localizations.location,
            onTap: () => _handleLocationTap(router, context),
          ),
          _buildActionCard(
            context: context,
            icon: const Icon(Icons.message_outlined,
                size: 22, color: Colors.blue),
            label: localizations.chats,
            onTap: () => _handleChatTap(saveRoom, context),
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
        outlined: true,
        height: 40,
        width: 50,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(2.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                icon,
                Text(label, style: rowTextStyle),
              ],
            ),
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

  void _handleReviewTap(dynamic router, BuildContext context) {
    try {
      router.chanageRandomString(searchInfo!['userId']);
      router.routeSates();
      context.push("/ReviewPage");
    } catch (e) {
      debugPrint('Error navigating to review page: $e');
    }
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

  void _handleChatTap(saveRoom, BuildContext context) {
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
}
