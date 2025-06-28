import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/button.dart';
import '../../../Widgets/card.dart';
import '../../../Widgets/coming_soon.dart';
import '../../../Widgets/text-styles.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';

class FreeUser extends StatelessWidget {
  const FreeUser({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations('ar');

    return Scaffold(
      body: Consumer(builder: (context, ref, child) {
        final user = ref.watch(getUserInfo);

        return user.when(
          data: (DocumentSnapshot value) {
            // if (value.exists) {
            // return Center(
            // child: CloudButton(
            // isPrimary: false,
            // name: localizations.customerButton,
            // onPressed: () {},
            // ),
            // );
            // }

            return _buildProfileContent(context, value, theme, localizations);
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(
            child: CloudButton(
              isPrimary: false,
              name: localizations.refresh,
              onPressed: () => ref.refresh(getUserInfo),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildProfileContent(BuildContext context, DocumentSnapshot value,
      ThemeData theme, AppLocalizations localizations) {
    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        children: [
          _buildProfileHeader(value, theme),
          const SizedBox(height: 20),
          _buildActionButtons(context, localizations),
          const SizedBox(height: 20),
          _buildActivitySection(context, theme, localizations),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(DocumentSnapshot value, ThemeData theme) {
    return Column(
      children: [
        Hero(
          tag: 'profile-image',
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipOval(
              child: ExtendedImage.network(
                value["photoUrl"],
                fit: BoxFit.cover,
                cache: true,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          value["userName"],
          style: headingLarge,
        ),
        const SizedBox(height: 4),
        Text(
          value["email"],
          style: bodyLarge.copyWith(
            color: Colors.grey[600],
          ),
          textDirection: TextDirection.ltr, // Keep email LTR
        ),
      ],
    );
  }

  Widget _buildActionButtons(
      BuildContext context, AppLocalizations localizations) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _ActionButton(
          icon: Icons.favorite_outline,
          label: localizations.favorite,
          color: Colors.red,
          onTap: () => _showComingSoon(context),
        ),
        _ActionButton(
          icon: Icons.shopping_bag_outlined,
          label: localizations.orders,
          color: Colors.indigo,
          onTap: () => context.push("/UserOrders"),
        ),
        _ActionButton(
          icon: Icons.shopping_cart_outlined,
          label: localizations.cart,
          color: Colors.orange,
          onTap: () => context.push("/CartPage"),
        ),
        _ActionButton(
          icon: Icons.chat_bubble_outline,
          label: localizations.chats,
          color: Colors.blue,
          onTap: () => context.go("/ChatList"),
        ),
      ],
    );
  }

  void _showComingSoon(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const ComingSoon(),
    );
  }

  Widget _buildActivitySection(
      BuildContext context, ThemeData theme, AppLocalizations localizations) {
    return CloudCard(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              localizations.recentActivity,
              style: headingMedium,
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                localizations.noMessages,
                style: bodyLarge.copyWith(color: Colors.grey),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: color.withOpacity(0.1),
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Icon(icon, color: color),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: bodySmall.copyWith(color: Colors.grey[700]),
        ),
      ],
    );
  }
}
