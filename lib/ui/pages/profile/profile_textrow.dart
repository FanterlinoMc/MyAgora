import 'package:clowdstores/Widgets/coming_soon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
          // spacing: 8,
          // runSpacing: 8,
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          // crossAxisAlignment: CrossAxisAlignment.spaceAround,

          children: [
            Expanded(
              child: _buildActionCard(
                context: context,
                icon: Icon(Icons.favorite_outline_outlined,
                    size: 15, color: Theme.of(context).colorScheme.error),
                label: ref
                    .l((localizations) => localizations.favorite ?? 'Favorite'),
                onTap: () => _handleFavoriteTap(context),
              ),
            ),
            Expanded(
              child: _buildActionCard(
                context: context,
                icon: Icon(Icons.reviews_outlined,
                    size: 15, color: Theme.of(context).colorScheme.primary),
                label:
                    ref.l((localizations) => localizations.review ?? 'Review'),
                onTap: () => _handleReviewTap(router, context),
              ),
            ),
            Expanded(
              child: _buildActionCard(
                context: context,
                icon: Icon(Icons.location_pin,
                    size: 15, color: Theme.of(context).colorScheme.primary),
                label: ref
                    .l((localizations) => localizations.location ?? 'Location'),
                onTap: () => _handleLocationTap(router, context),
              ),
            ),
            Expanded(
              child: _buildActionCard(
                context: context,
                icon: Icon(Icons.message_outlined,
                    size: 15, color: Theme.of(context).colorScheme.primary),
                label: ref.l((localizations) => localizations.chats ?? 'Chats'),
                onTap: () => _handleChatTap(context),
              ),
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
    return InkWell(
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

  void _handleFavoriteTap(BuildContext context) {
    if (context.mounted) {
      context.push('/FavoritePage');
    }
  }
}
