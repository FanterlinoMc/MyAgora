import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/text_styles.dart';
import '../../helpers/app_logger.dart';
import '../../helpers/error_handler.dart';
import '../../helpers/localization_helper.dart';
import '../../providers/auth_user_state.dart';
import '../../providers/supabase_auth_providers.dart';
import 'role_provider.dart';

class RoleSelectionScreen extends ConsumerStatefulWidget {
  final bool allowRoleSwitch;
  final Function(bool isStoreOwner)? onRoleSelected;

  const RoleSelectionScreen({
    super.key,
    this.allowRoleSwitch = true,
    this.onRoleSelected,
  });

  @override
  ConsumerState<RoleSelectionScreen> createState() =>
      _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _slideController;
  bool _isLoading = false;
  String? _selectedRole; // 'store_owner' or 'customer'

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  void _onCardTap(String role) {
    setState(() {
      _selectedRole = role;
    });
  }

  void _handleContinue() async {
    if (_selectedRole == null || _isLoading) return;

    setState(() => _isLoading = true);

    try {
      final role = _selectedRole!;
      final isStoreOwner = role == 'store_owner';

      AppLogger.debug('=== ROLE SELECTION ===');
      AppLogger.debug('Selected role: $role');

      // Use the new notifier to set the role in user_roles table
      await ref.read(userRoleNotifierProvider.notifier).selectRole(role);
      final currentUser = ref.read(supabaseUserStreamProvider).value;
      if (currentUser != null) {
        ref.invalidate(authUserProfileProvider(currentUser.id));
        ref.invalidate(authUserStateProvider);
      }

      AppLogger.debug('✓ Role set successfully in user_roles table');

      if (widget.onRoleSelected != null) {
        widget.onRoleSelected?.call(isStoreOwner);
      } else if (mounted) {
        if (isStoreOwner) {
          context.go('/onboarding/business-setup');
        } else {
          // NOTE: Match the actual route defined in router.dart
          context.go('/onboarding/customer-setup');
        }
      }
    } catch (e, stackTrace) {
      AppLogger.error('ERROR in _handleContinue: $e', e, stackTrace);
      if (mounted) {
        await ErrorHandler.showErrorDialog(
          context,
          e,
          title: 'Error Saving Role',
          onRetry: () => _handleContinue(),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authUserState = ref.watch(authUserStateProvider);
    return authUserState.when(
      loading: () => _buildBlockingState(
        context,
        title: 'Preparing your account...',
        subtitle: 'Checking your saved role before showing onboarding.',
      ),
      error: (error, _) => _buildBlockingState(
        context,
        title: 'We could not verify your account yet',
        subtitle: 'Tap retry and we will fetch your profile again.',
        actionLabel: 'Retry',
        onAction: _retryRoleCheck,
      ),
      data: (state) {
        if (state.user == null || state.isLoading || state.profile == null) {
          return _buildBlockingState(
            context,
            title: 'Preparing your account...',
            subtitle: 'Checking your saved role before showing onboarding.',
          );
        }

        final profile = state.profile!;
        if (profile.role != null) {
          return _buildBlockingState(
            context,
            title: 'Welcome back 👋',
            subtitle: 'Taking you to the right place now.',
          );
        }

        return _buildRoleSelectionScaffold(context);
      },
    );
  }

  Widget _buildRoleSelectionScaffold(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: const Color(0xFF020817),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Column(
          children: [
            Text(
              ref.l((l) => l.step1of2 ?? 'Step 1 of 2'),
              style: const TextStyle(
                fontSize: 12,
                color: Colors.white70,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: 100,
              child: LinearProgressIndicator(
                value: 0.5,
                backgroundColor: Colors.white10,
                valueColor: AlwaysStoppedAnimation<Color>(cs.primary),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      bottomNavigationBar: _selectedRole != null
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleContinue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF020817),
                      minimumSize: const Size(double.infinity, 56),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFF020817),
                              ),
                            ),
                          )
                        : Text(
                            _selectedRole == 'store_owner'
                                ? 'Continue to Business Setup'
                                : 'Continue to Customer Profile',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                  ),
                ),
              ),
            )
          : null,
      body: Stack(
        children: [
          Positioned(
            top: -150,
            left: -150,
            child: _AmbientBlob(color: cs.primary.withOpacity(0.12), size: 500),
          ),
          Positioned(
            bottom: -100,
            right: -100,
            child: _AmbientBlob(
                color: Colors.blueAccent.withOpacity(0.08), size: 400),
          ),
          SafeAreash(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 100),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Column(
                    children: [
                      FadeTransition(
                        opacity: _fadeController,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _StepDot(isActive: true),
                            _StepLine(isActive: true),
                            _StepDot(isActive: true),
                            _StepLine(isActive: false),
                            _StepDot(isActive: false),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),
                      FadeTransition(
                        opacity: _fadeController,
                        child: Column(
                          children: [
                            Text(
                              ref.l((l) =>
                                  l.defineYourJourney ?? 'Define Your Journey'),
                              style: headingLarge.copyWith(
                                fontSize: 36,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              ref.l((l) =>
                                  l.selectRoleDescription ??
                                  'Select the role that best describes your goals in Agora'),
                              textAlign: TextAlign.center,
                              style: bodyMedium.copyWith(color: Colors.white60),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 48),
                      FadeTransition(
                        opacity: _fadeController,
                        child: Wrap(
                          spacing: 32,
                          runSpacing: 32,
                          alignment: WrapAlignment.center,
                          children: [
                            _RoleCard(
                              title: ref.l((l) =>
                                  l.becomeAShopper ?? 'Become a Shopper'),
                              subtitle: ref.l((l) => l.customer ?? 'Customer'),
                              description: ref.l((l) =>
                                  l.shopperDescription ??
                                  'Unlock a world of local products and exclusive deals tailor-made for you.'),
                              icon: Icons.shopping_bag_outlined,
                              isSelected: _selectedRole == 'customer',
                              onTap: () => _onCardTap('customer'),
                              features: [
                                ref.l((l) =>
                                    l.personalFeed ??
                                    'Personalized Shopping Feed'),
                                ref.l((l) =>
                                    l.directChat ??
                                    'Direct Chat with Store Owners'),
                                ref.l((l) =>
                                    l.nearMeDeals ??
                                    'Exclusive "Near Me" Local Deals'),
                                ref.l((l) =>
                                    l.secureCheckout ??
                                    'Secure & Fast Digital Checkout'),
                              ],
                            ),
                            _RoleCard(
                              title: ref.l((l) =>
                                  l.igniteYourBusiness ??
                                  'Ignite Your Business'),
                              subtitle:
                                  ref.l((l) => l.storeOwner ?? 'Store Owner'),
                              description: ref.l((l) =>
                                  l.businessDescription ??
                                  'Take your physical store to the digital frontlines and scale your presence.'),
                              icon: Icons.storefront_outlined,
                              isSelected: _selectedRole == 'store_owner',
                              onTap: () => _onCardTap('store_owner'),
                              features: [
                                ref.l((l) =>
                                    l.zeroCommission ??
                                    'Zero-Commission Marketplace'),
                                ref.l((l) =>
                                    l.businessAnalytics ??
                                    'Advanced Business Analytics'),
                                ref.l((l) =>
                                    l.inventoryManagement ??
                                    'Inventory & Order Management'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlockingState(
    BuildContext context, {
    required String title,
    required String subtitle,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFF020817),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 20),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                  ),
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: onAction,
                    child: Text(actionLabel),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _retryRoleCheck() {
    final user = ref.read(supabaseUserStreamProvider).value;
    if (user != null) {
      ref.invalidate(authUserProfileProvider(user.id));
    }
    ref.invalidate(authUserStateProvider);
  }
}

// Reusing helper widgets from previous design
class _StepDot extends StatelessWidget {
  final bool isActive;
  const _StepDot({required this.isActive});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isActive ? Colors.blueAccent : Colors.white12,
      ),
    );
  }
}

class _StepLine extends StatelessWidget {
  final bool isActive;
  const _StepLine({required this.isActive});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 2,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: isActive ? Colors.blueAccent.withOpacity(0.5) : Colors.white12,
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  final List<String> features;

  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    required this.features,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        width: 380,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          color: isSelected
              ? const Color(0xFF034E8C).withOpacity(0.9)
              : const Color(0xFF0F172A).withOpacity(0.5),
          border: Border.all(
            color: isSelected ? cs.primary : Colors.white12,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: cs.primary.withOpacity(0.2),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  )
                ]
              : [],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isSelected ? cs.primary : Colors.white10,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: Colors.white, size: 28),
                ),
                const Spacer(),
                if (isSelected)
                  const Icon(Icons.check_circle, color: Colors.blueAccent),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              subtitle.toUpperCase(),
              style: labelStyle.copyWith(
                  color: cs.primary, fontWeight: FontWeight.bold, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: headingMedium.copyWith(
                  color: Colors.white, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              description,
              style: bodySmall.copyWith(color: Colors.white60, height: 1.5),
            ),
            const SizedBox(height: 24),
            const Divider(color: Colors.white10),
            const SizedBox(height: 20),
            ...features.map((f) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      Icon(Icons.done,
                          size: 16,
                          color: isSelected ? cs.primary : Colors.white38),
                      const SizedBox(width: 12),
                      Text(f, style: bodySmall.copyWith(color: Colors.white70)),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }
}

class _AmbientBlob extends StatelessWidget {
  final Color color;
  final double size;
  const _AmbientBlob({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color,
            blurRadius: size / 2,
            spreadRadius: size / 4,
          )
        ],
      ),
    );
  }
}

class SafeAreash extends StatelessWidget {
  final Widget child;
  const SafeAreash({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    return SafeArea(child: child);
  }
}
