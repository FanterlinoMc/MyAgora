import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../services/supabase/supabase_client.dart';
import '../../Data/firestore_service.dart';
import '../../Models/user.dart';
import '../../Widgets/Froms/add_business_from.dart';
import '../../providers/onboarding_providers.dart';
import '../../providers/auth_provider.dart';
import '../../Widgets/text_styles.dart';
import '../../helpers/app_logger.dart';
import '../../helpers/error_handler.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';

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
  String? _selectedRole; // 'storeOwner' or 'customer'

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
      final isStoreOwner = _selectedRole == 'storeOwner';

      // Attempt to get user ID with robust fallbacks:
      // 1. Direct from the client instance (most authoritative)
      // 2. From the riverpod provider
      final directUserId = Supabase.instance.client.auth.currentUser?.id;
      final providerUserId = ref.read(currentUserIdProvider);
      final userId = directUserId ?? providerUserId;

      AppLogger.debug('=== ROLE SELECTION DEBUG ===');
      AppLogger.debug('Selected role: $_selectedRole');
      AppLogger.debug(
          'Current user ID: $userId (Direct: $directUserId, Provider: $providerUserId)');

      if (userId == null) {
        AppLogger.error(
            'CRITICAL: Role selection failed because userId is null.');
        throw Exception('User authentication lost. Please sign in again.');
      }

      AppLogger.debug(
          'Attempting to switch and persist role using optimistic provider logic...');

      final success =
          await ref.read(authProvider.notifier).switchRole(isStoreOwner);

      if (!success) {
        throw Exception(
            'Failed to update role in the database. Please try again.');
      }

      AppLogger.debug(
          '✓ Role switched successfully and local state is updated');

      // Navigate based on role:
      // If a callback is provided (onboarding flow), we let the caller or AppGate handle navigation.
      // Otherwise (manual switch), we use the default navigation.
      if (widget.onRoleSelected != null) {
        AppLogger.debug(
            'Callback provided, skipping manual navigation in RoleSelectionScreen');
        widget.onRoleSelected?.call(isStoreOwner);
      } else if (mounted) {
        if (isStoreOwner) {
          AppLogger.debug('Navigating to business form for store owner...');
          // Navigate to business form to set business details
          context.go('/onboarding/business-setup', extra: isStoreOwner);
        } else {
          AppLogger.debug('Navigating to profile setup for customer...');
          // Navigate to user form to set customer account (with auto-fill enabled in UserProfileForm)
          context.go('/onboarding/customer-setup', extra: isStoreOwner);
        }
      }
      AppLogger.debug('=== ROLE SELECTION COMPLETE ===');
    } catch (e, stackTrace) {
      AppLogger.error('ERROR in _handleContinue: $e', e, stackTrace);
      if (mounted) {
        // Use enhanced error dialog with ErrorHandler
        await ErrorHandler.showErrorDialog(
          context,
          e,
          title: 'Error Saving Role',
          onRetry: () async {
            // Allow user to retry
            setState(() {
              _isLoading = true;
            });
            _handleContinue();
          },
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
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final size = MediaQuery.of(context).size;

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
                            _selectedRole == 'storeOwner'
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
          // Background Blobs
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

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 100),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Column(
                    children: [
                      // Step Indicator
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

                      // Header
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

                      // Responsive Grid/Column for Cards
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
                              isSelected: _selectedRole == 'storeOwner',
                              onTap: () => _onCardTap('storeOwner'),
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
}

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
              ? const Color(0xFF034E8C).withOpacity(0.9) // Deep vibrant blue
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
