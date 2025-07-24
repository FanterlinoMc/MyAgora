import 'package:clowdstores/Widgets/coming_soon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/card.dart';
import '../../../Widgets/text-styles.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../l10n/app_localizations.dart';

// ignore: must_be_immutable
class TextProRow extends StatelessWidget {
  late dynamic searchInfo;
  TextProRow({super.key, this.searchInfo});

  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      // final saveRoom = ref.watch(sendMessageNotifer);
      // final review = ref(addReview);
      final localizations = AppLocalizations('ar'); // Default to Arabic
      final router = ref.read(cacheState);
      return LayoutBuilder(builder: (context, constraints) {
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
              onTap: () => _handleReviewTap(router, context),
            ),
            _buildActionCard(
              context: context,
              icon: const Icon(Icons.location_pin,
                  size: 15, color: Colors.orange),
              label: localizations.location,
              onTap: () => _handleLocationTap(router, context),
            ),
            _buildActionCard(
              context: context,
              icon: const Icon(Icons.message_outlined,
                  size: 15, color: Colors.blue),
              label: localizations.chats,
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

  void _handleChatTap(BuildContext context) {
    context.push("/ChatList");
  }
}
