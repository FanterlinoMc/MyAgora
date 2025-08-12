import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/adaptive_appbar.dart';
import '../../../Widgets/button.dart';
import '../../../Widgets/coming_soon.dart';
import '../../../Widgets/text_styles.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';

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

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Consumer(builder: (context, ref, child) {
        final user = ref.watch(getUserInfo);

        return user.when(
          data: (DocumentSnapshot value) {
            return _buildProfileContent(context, value, theme, ref);
          },
          loading: () => const Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6366F1)),
            ),
          ),
          error: (error, stack) => Center(
            child: CloudButton(
              isPrimary: false,
              name: ref.l((localizations) => localizations.refresh),
              onPressed: () => ref.refresh(getUserInfo),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildProfileContent(BuildContext context, DocumentSnapshot value,
      ThemeData theme, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final isSmall = width <= 350;
        return CustomScrollView(
          slivers: [
            const AdaptiveSliverAppBar(),
            SliverToBoxAdapter(
              child: Transform.translate(
                offset: const Offset(0, -60),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: isSmall ? 6 : 20),
                  child: Column(
                    children: [
                      SizedBox(height: isSmall ? 16 : 32),
                      _buildProfileHeader(context, value, theme, isSmall),
                      SizedBox(height: isSmall ? 16 : 32),
                      _buildActionButtons(context, ref, isSmall),
                      SizedBox(height: isSmall ? 16 : 32),
                      _buildActivitySection(context, theme, ref, isSmall),
                      SizedBox(height: isSmall ? 10 : 20),
                      // Sign Out Button
                      Consumer(
                        builder: (context, ref, _) {
                          return Padding(
                            padding: EdgeInsets.only(top: isSmall ? 12 : 24.0),
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.redAccent,
                                foregroundColor: Colors.white,
                                minimumSize: Size.fromHeight(isSmall ? 36 : 48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              icon: const Icon(Icons.logout),
                              label: Text(
                                ref.l((localizations) => localizations.signOut),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                              onPressed: () async {
                                final signInProvider =
                                    ref.read(signInWithGoogleProvider);
                                await signInProvider.signOut();
                                if (context.mounted) {
                                  Navigator.of(context).pushNamedAndRemoveUntil(
                                      '/', (route) => false);
                                }
                              },
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildProfileHeader(BuildContext context, DocumentSnapshot value,
      ThemeData theme, bool isSmall) {
    return Container(
      padding: EdgeInsets.all(isSmall ? 12 : 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(isSmall ? 14 : 24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: isSmall ? 10 : 20,
            offset: const Offset(0, 8),
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white,
                width: isSmall ? 2 : 4,
              ),
              boxShadow: [
                BoxShadow(
                  color: lightGreenBackground.withValues(alpha: 0.3),
                  blurRadius: isSmall ? 10 : 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipOval(
              child: ExtendedImage.network(
                value['photoUrl'],
                width: ResponsiveHelper.responsiveValue(context, 60, 100),
                height: ResponsiveHelper.responsiveValue(context, 60, 100),
                fit: BoxFit.cover,
                cache: true,
                loadStateChanged: (state) {
                  if (state.extendedImageLoadState == LoadState.loading) {
                    return Container(
                      width: ResponsiveHelper.responsiveValue(context, 60, 100),
                      height:
                          ResponsiveHelper.responsiveValue(context, 60, 100),
                      decoration: BoxDecoration(
                        color: Colors.grey[200],
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Color(0xFF6366F1)),
                        ),
                      ),
                    );
                  }
                  return null;
                },
              ),
            ),
          ),
          SizedBox(height: isSmall ? 8 : 16),
          Text(
            value['userName'],
            style: headingLarge.copyWith(
              fontSize: ResponsiveHelper.fontSize(context, 16, 24),
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1F2937),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          SizedBox(height: isSmall ? 4 : 8),
          Container(
            padding: EdgeInsets.symmetric(
                horizontal: isSmall ? 8 : 12, vertical: isSmall ? 3 : 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(isSmall ? 12 : 20),
            ),
            child: Text(
              value['email'],
              style: bodyLarge.copyWith(
                color: const Color(0xFF6B7280),
                fontSize: ResponsiveHelper.fontSize(context, 10, 14),
              ),
              textDirection: TextDirection.ltr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(
      BuildContext context, WidgetRef ref, bool isSmall) {
    return Container(
      padding: EdgeInsets.all(isSmall ? 10 : 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(isSmall ? 10 : 20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: isSmall ? 5 : 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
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
                color: const Color(0xFFEF4444),
                onTap: () => _showComingSoon(context),
              ),
              _ActionButton(
                context: context,
                icon: Icons.shopping_bag_outlined,
                label: ref.l((localizations) => localizations.orders),
                color: const Color(0xFF6366F1),
                onTap: () => context.push('/UserOrders'),
              ),
              _ActionButton(
                context: context,
                icon: Icons.shopping_cart_outlined,
                label: ref.l((localizations) => localizations.cart),
                color: const Color(0xFFF59E0B),
                onTap: () => context.push('/CartPage'),
              ),
              _ActionButton(
                context: context,
                icon: Icons.chat_bubble_outline,
                label: ref.l((localizations) => localizations.chats),
                color: const Color(0xFF10B981),
                onTap: () => context.go('/ChatList'),
              ),
            ],
          ),
        ],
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
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(isSmall ? 10 : 20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: isSmall ? 5 : 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isSmall ? 12 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(isSmall ? 4 : 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF6366F1).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(isSmall ? 6 : 12),
                  ),
                  child: Icon(
                    Icons.history,
                    color: const Color(0xFF6366F1),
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
                      color: const Color(0xFF1F2937),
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
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(isSmall ? 8 : 16),
                border: Border.all(
                  color: const Color(0xFFE5E7EB),
                  width: 1,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.inbox_outlined,
                    size: ResponsiveHelper.responsiveValue(context, 28, 48),
                    color: Colors.grey[400],
                  ),
                  SizedBox(
                      height: ResponsiveHelper.responsiveValue(context, 8, 16)),
                  Text(
                    ref.l((localizations) => localizations.noMessages),
                    style: bodyLarge.copyWith(
                      color: const Color(0xFF6B7280),
                      fontSize: ResponsiveHelper.fontSize(context, 11, 16),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(
                      height: ResponsiveHelper.responsiveValue(context, 4, 8)),
                  Text(
                    ref.l((localizations) => localizations.loading),
                    style: bodySmall.copyWith(
                      color: const Color(0xFF9CA3AF),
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
  final VoidCallback onTap;

  const _ActionButton({
    required this.context,
    required this.icon,
    required this.label,
    required this.color,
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
                        widget.color.withValues(alpha: 0.1),
                        widget.color.withValues(alpha: 0.2),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: widget.color.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    widget.icon,
                    color: widget.color,
                    size: ResponsiveHelper.responsiveValue(
                        widget.context, 24, 24),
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
