import 'package:myagoraz/Widgets/card.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/adaptive_appbar.dart';
import '../../../Widgets/button.dart';
import '../../../Widgets/coming_soon.dart';
import '../../../Widgets/text_styles.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/media_url_resolver.dart';
import '../../../helpers/streams_providers.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/onboarding_providers.dart';
import '../../../helpers/error_mapper.dart';
import '../../../Widgets/state_builders.dart';
import '../../../Widgets/empty_states.dart';
import '../../../Widgets/guidance_bar.dart';
import '../../../providers/notification_provider.dart';

// Simple ResponsiveHelper class
class ResponsiveHelper {
  static double responsiveValue(
      BuildContext context, double small, double large) {
    final width = MediaQuery.of(context).size.width;
    return width <= 600 ? small : large;
  }

  static double fontSize(BuildContext context, double small, double large) {
    final width = MediaQuery.of(context).size.width;
    return width <= 600 ? small : large;
  }
}

class UserProfile extends ConsumerWidget {
  const UserProfile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final userDocAsync = ref.watch(appUserStreamProvider);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: CustomScrollView(
        slivers: [
          AdaptiveSliverAppBar(
            automaticallyImplyLeading: false,
            title: Text(
              ref.lf(
                  (localizations) => localizations.editProfile, 'User Profile'),
            ),
            actions: [
              IconButton(
                onPressed: () => context.push('/NotificationsPage'),
                icon: Consumer(
                  builder: (context, ref, child) {
                    final unreadCountAsync =
                        ref.watch(unreadNotificationsCountProvider);
                    return unreadCountAsync.when(
                      data: (count) => count > 0
                          ? Badge(
                              label: Text(count.toString()),
                              child: const Icon(Icons.notifications),
                            )
                          : const Icon(Icons.notifications),
                      loading: () => const Icon(Icons.notifications),
                      error: (_, __) => const Icon(Icons.notifications),
                    );
                  },
                ),
              ),
              IconButton(
                onPressed: () => context.push('/Settings'),
                icon: const Icon(Icons.settings),
              )
            ],
          ),
          AsyncValueSliverBuilder<DocumentSnapshot<Map<String, dynamic>>?>(
            value: userDocAsync,
            data: (value) {
              if (value == null || !value.exists) {
                return SliverFillRemaining(
                  child: Center(
                    child: Text(ref.l((localizations) =>
                        localizations.noDataAvailable ?? 'Profile not found')),
                  ),
                );
              }
              return SliverToBoxAdapter(
                child: _buildProfileContent(context, value, theme, ref),
              );
            },
            error: (error, stack) => SliverToBoxAdapter(
              child: ErrorRetryWidget(
                message: error.toString(),
                onRetry: () => ref.invalidate(appUserStreamProvider),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileContent(BuildContext context, DocumentSnapshot value,
      ThemeData theme, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isSmall = width <= 350;
        return Column(
          children: [
            GuidanceBar(
              message:
                  'Help local stores find you! Keep your profile updated for faster checkouts and personalized offers.',
              icon: Icons.badge_outlined,
              actionLabel: 'Edit Profile',
              onAction: () => context.push('/EditProfilePage'),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: isSmall ? 10 : 24, vertical: isSmall ? 20 : 30),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(height: isSmall ? 10 : 20),
                  _buildProfileHeader(context, value, theme, isSmall),
                  SizedBox(height: isSmall ? 16 : 32),
                  _buildActionButtons(context, ref, isSmall),
                  SizedBox(height: isSmall ? 16 : 32),
                  _buildActivitySection(context, theme, ref, isSmall),
                  SizedBox(height: isSmall ? 10 : 20),
                  // Sign Out Button
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildProfileHeader(BuildContext context, DocumentSnapshot value,
      ThemeData theme, bool isSmall) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    // Safely get user data with fallbacks using data() method
    final data = value.data() as Map<String, dynamic>? ?? {};
    final photoUrl = resolveMediaUrl(
      (data['photo_url'] ?? data['photoUrl']) as String? ?? '',
      bucketCandidates: profileImageBuckets,
    );
    final rawName = (data['name'] ?? data['userName']) as String? ?? '';
    final userName = rawName.trim().isEmpty ? 'User' : rawName;
    final email = data['email'] as String? ?? 'Not provided';
    final phone = data['phone'] as String? ?? '';

    return CloudCard(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            ClipOval(
              child: photoUrl.isEmpty
                  ? Container(
                      width: ResponsiveHelper.responsiveValue(context, 80, 150),
                      height:
                          ResponsiveHelper.responsiveValue(context, 80, 150),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceVariant,
                        shape: BoxShape.rectangle,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.person,
                          size:
                              ResponsiveHelper.responsiveValue(context, 30, 50),
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : CachedNetworkImage(
                      imageUrl: photoUrl,
                      width:
                          ResponsiveHelper.responsiveValue(context, 180, 150),
                      height:
                          ResponsiveHelper.responsiveValue(context, 180, 150),
                      fit: BoxFit.cover,
                      imageBuilder: (context, imageProvider) => Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.rectangle,
                          borderRadius: BorderRadius.circular(12),
                          image: DecorationImage(
                              image: imageProvider, fit: BoxFit.cover),
                        ),
                      ),
                      placeholder: (context, url) => Container(
                        width:
                            ResponsiveHelper.responsiveValue(context, 180, 150),
                        height:
                            ResponsiveHelper.responsiveValue(context, 180, 150),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceVariant,
                          shape: BoxShape.rectangle,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                            child: CircularProgressIndicator(strokeWidth: 2)),
                      ),
                      errorWidget: (context, url, error) => Container(
                        width:
                            ResponsiveHelper.responsiveValue(context, 180, 150),
                        height:
                            ResponsiveHelper.responsiveValue(context, 180, 150),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceVariant,
                          shape: BoxShape.rectangle,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.error_outline,
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ),
            ),
            SizedBox(height: isSmall ? 8 : 16),
            Text(
              userName,
              style: headingLarge.copyWith(
                fontSize: ResponsiveHelper.fontSize(context, 16, 24),
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: isSmall ? 4 : 8),
            Container(
              padding: EdgeInsets.symmetric(
                  horizontal: isSmall ? 8 : 12, vertical: isSmall ? 3 : 6),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceVariant,
                borderRadius: BorderRadius.circular(isSmall ? 12 : 20),
              ),
              child: Text(
                email,
                style: bodyLarge.copyWith(
                  color: theme.colorScheme.onSurface.withOpacity(0.7),
                  fontSize: ResponsiveHelper.fontSize(context, 10, 14),
                ),
                textDirection: TextDirection.ltr,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (phone.isNotEmpty) ...[
              SizedBox(height: isSmall ? 4 : 8),
              Container(
                padding: EdgeInsets.symmetric(
                    horizontal: isSmall ? 8 : 12, vertical: isSmall ? 3 : 6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(isSmall ? 12 : 20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.phone,
                      size: isSmall ? 12 : 16,
                      color: theme.colorScheme.primary,
                    ),
                    SizedBox(width: isSmall ? 4 : 8),
                    Text(
                      phone,
                      style: bodyLarge.copyWith(
                        color: theme.colorScheme.primary,
                        fontSize: ResponsiveHelper.fontSize(context, 10, 14),
                      ),
                      textDirection: TextDirection.ltr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(
      BuildContext context, WidgetRef ref, bool isSmall) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return CloudCard(
      child: Padding(
        padding: const EdgeInsets.all(10.0),
        child: Column(
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: isSmall ? 8 : 16,
              runSpacing: isSmall ? 8 : 16,
              children: [
                _ActionButton(
                  context: context,
                  icon: Icons.favorite_outline,
                  label: ref.l((localizations) => localizations.favorite),
                  color: cs.error,
                  onTap: () => context.push('/FavoritePage'),
                ),
                _ActionButton(
                  context: context,
                  icon: Icons.shopping_bag_outlined,
                  label: ref.l((localizations) => localizations.orders),
                  color: cs.primary,
                  onTap: () => context.push('/UserOrders'),
                ),
                _ActionButton(
                  context: context,
                  icon: Icons.shopping_cart_outlined,
                  label: ref.l((localizations) => localizations.cart),
                  color: cs.tertiary,
                  onTap: () => context.push('/CartPage'),
                ),
                Consumer(
                  builder: (context, ref, child) {
                    final unreadMessagesAsync =
                        ref.watch(unreadMessagesCountProvider);
                    final badgeCount = unreadMessagesAsync.maybeWhen(
                      data: (count) => count > 0 ? count : null,
                      orElse: () => null,
                    );

                    return _ActionButton(
                      context: context,
                      icon: Icons.chat_bubble_outline,
                      label: ref.l((localizations) => localizations.chats),
                      color: cs.secondary,
                      badgeCount: badgeCount,
                      onTap: () => context.go('/ChatList'),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showComingSoon(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const ComingSoon(),
    );
  }

  Widget _buildActivitySection(
      BuildContext context, ThemeData theme, WidgetRef ref, bool isSmall) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return CloudCard(
      child: Padding(
        padding: EdgeInsets.all(isSmall ? 12 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(isSmall ? 4 : 8),
                  decoration: BoxDecoration(
                    color: cs.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(isSmall ? 6 : 12),
                  ),
                  child: Icon(
                    Icons.history,
                    color: cs.primary,
                    size: ResponsiveHelper.responsiveValue(context, 14, 20),
                  ),
                ),
                SizedBox(
                    width: ResponsiveHelper.responsiveValue(context, 6, 12)),
                Flexible(
                  child: Text(
                    ref.l((localizations) => localizations.recentActivity),
                    style: headingMedium.copyWith(
                      fontSize: ResponsiveHelper.fontSize(context, 13, 18),
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            SizedBox(height: ResponsiveHelper.responsiveValue(context, 10, 20)),
            Container(
              padding: EdgeInsets.all(isSmall ? 16 : 32),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(isSmall ? 8 : 16),
                border: Border.all(
                  color: theme.dividerColor,
                  width: 1,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    size: ResponsiveHelper.responsiveValue(context, 28, 48),
                    color: theme.colorScheme.onSurface.withOpacity(0.5),
                  ),
                  SizedBox(
                      height: ResponsiveHelper.responsiveValue(context, 8, 16)),
                  Text(
                    ref.l((localizations) => localizations.noMessages),
                    style: bodyLarge.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                      fontSize: ResponsiveHelper.fontSize(context, 11, 16),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(
                      height: ResponsiveHelper.responsiveValue(context, 4, 8)),
                  Text(
                    ref.l((localizations) => localizations.loading),
                    style: bodySmall.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                      fontSize: ResponsiveHelper.fontSize(context, 9, 14),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatefulWidget {
  final BuildContext context;
  final IconData icon;
  final String label;
  final Color color;
  final int? badgeCount;
  final VoidCallback onTap;

  const _ActionButton({
    required this.context,
    required this.icon,
    required this.label,
    required this.color,
    this.badgeCount,
    required this.onTap,
  });

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _animationController.forward(),
      onTapUp: (_) => _animationController.reverse(),
      onTapCancel: () => _animationController.reverse(),
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width:
                      ResponsiveHelper.responsiveValue(widget.context, 60, 60),
                  height:
                      ResponsiveHelper.responsiveValue(widget.context, 60, 60),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        widget.color.withOpacity(0.1),
                        widget.color.withOpacity(0.2),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: widget.color.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                  child: Badge(
                    isLabelVisible:
                        widget.badgeCount != null && widget.badgeCount! > 0,
                    label: Text(
                      (widget.badgeCount ?? 0) > 99
                          ? '99+'
                          : (widget.badgeCount ?? 0).toString(),
                    ),
                    child: Icon(
                      widget.icon,
                      color: widget.color,
                      size: ResponsiveHelper.responsiveValue(
                          widget.context, 24, 24),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.label,
                  style: bodySmall.copyWith(
                    color: const Color(0xFF374151),
                    fontWeight: FontWeight.w500,
                    fontSize: ResponsiveHelper.fontSize(widget.context, 12, 12),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
