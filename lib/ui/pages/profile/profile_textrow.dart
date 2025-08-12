import 'package:clowdstores/Widgets/coming_soon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/card.dart';
import '../../../Widgets/text_styles.dart';
import '../../../helpers/app_logger.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/localization_helper.dart';

// ignore: must_be_immutable
class TextProRow extends ConsumerWidget {
  late dynamic searchInfo;
  TextProRow({super.key, this.searchInfo});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Consumer(builder: (context, ref, child) {
      // final saveRoom = ref.watch(sendMessageNotifer);
      // final review = ref(addReview);
      final router = ref.read(cacheState);
      return LayoutBuilder(builder: (context, constraints) {
        return Row(
          children: [
            _buildActionCard(
              context: context,
              icon: const Icon(Icons.favorite_outline_outlined,
                  size: 15, color: Colors.red),
              label: ref.l((localizations) => localizations.favorite ?? 'Favorite'),
              onTap: () => _showComingSoon(context),
            ),
            _buildActionCard(
              context: context,
              icon: const Icon(Icons.reviews_outlined,
                  size: 15, color: Colors.indigo),
              label: ref.l((localizations) => localizations.review ?? 'Review'),
              onTap: () => _handleReviewTap(router, context),
            ),
            _buildActionCard(
              context: context,
              icon: const Icon(Icons.location_pin,
                  size: 15, color: Colors.orange),
              label: ref.l((localizations) => localizations.location ?? 'Location'),
              onTap: () => _handleLocationTap(router, context),
            ),
            _buildActionCard(
              context: context,
              icon: const Icon(Icons.message_outlined,
                  size: 15, color: Colors.blue),
              label: ref.l((localizations) => localizations.chats ?? 'Chats'),
              onTap: () => _handleChatTap(context),
            ),
          ],
        );
      });
    });
  }

  Widget _buildActionCard({
    required BuildContext context,
    required Icon icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final size = MediaQuery.of(context).size;
    return Expanded(
      flex: 1,
      child: CloudCard(
        // margin: const EdgeInsets.all(2),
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

  void _handleReviewTap(dynamic router, BuildContext context) {
    try {
      router.chanageRandomString(searchInfo!['userId']);
      router.routeSates();
      if (context.mounted) {
        context.push('/ReviewPage');
      }
    } catch (e) {
      AppLogger.debug('Error navigating to review page: $e');
    }
  }

  void _handleLocationTap(dynamic router, BuildContext context) {
    try {
      router
        ..chanageLat(searchInfo!['latitude'])
        ..chanageLng(searchInfo!['longitude'])
        ..chanageRandomMap(searchInfo!['categories'])
        ..routeSates();
      if (context.mounted) {
        context.push('/NearMe');
      }
    } catch (e) {
      AppLogger.debug('Error navigating to location: $e');
    }
  }

  void _handleChatTap(BuildContext context) {
    if (context.mounted) {
      context.push('/ChatList');
    }
  }
}
