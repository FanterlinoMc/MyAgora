import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../helpers/snackbar_helper.dart';
import '../../providers/auth_provider.dart';
import '../modern_background.dart';
import '../text_styles.dart';

class SignInPage extends ConsumerStatefulWidget {
  final Future<void> Function()? onLoginSuccess;
  final bool redirectAfterSignIn;

  const SignInPage({
    super.key,
    this.onLoginSuccess,
    this.redirectAfterSignIn = true,
  });

  @override
  ConsumerState<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends ConsumerState<SignInPage>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _pulseController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _pulseAnimation;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _fadeController.forward();
    _slideController.forward();
    _pulseController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width < 600;
    final user = ref.watch(supabaseUserStreamProvider).value;
    final disableBack = _isLoading || user != null;
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    String l(String Function(AppLocalizations) getter) => ref.l(getter);

    return PopScope(
      canPop: !disableBack,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: cs.surface,
        body: ModernInteractiveBackground(
          child: KeyboardVisibilityBuilder(
            builder: (context, isKeyboardVisible) {
              return AnimatedPadding(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                child: SafeArea(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: isSmallScreen ? 20 : 32,
                        vertical: isSmallScreen ? 24 : 40,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isSmallScreen ? size.width : 540,
                        ),
                        child: FadeTransition(
                          opacity: _fadeAnimation,
                          child: SlideTransition(
                            position: _slideAnimation,
                            child: GlassCard(
                              borderRadius: 36,
                              opacity: 0.12,
                              padding: EdgeInsets.symmetric(
                                horizontal: isSmallScreen ? 24 : 34,
                                vertical: isSmallScreen ? 28 : 36,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  AnimatedBuilder(
                                    animation: _pulseAnimation,
                                    builder: (context, child) {
                                      return Transform.scale(
                                        scale: _pulseAnimation.value,
                                        child: Container(
                                          width: isSmallScreen ? 74 : 86,
                                          height: isSmallScreen ? 74 : 86,
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(24),
                                            gradient: LinearGradient(
                                              colors: [
                                                accentColor,
                                                const Color(0xFF47C7FF),
                                              ],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: accentColor
                                                    .withOpacity(0.34),
                                                blurRadius: 28,
                                                offset: const Offset(0, 14),
                                              ),
                                            ],
                                          ),
                                          child: const Icon(
                                            Icons.travel_explore_rounded,
                                            size: 38,
                                            color: Colors.white,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 22),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.08),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.12),
                                      ),
                                    ),
                                    child: Text(
                                      l((localizations) =>
                                          localizations.welcomeSubtitle1),
                                      style: bodySmall.copyWith(
                                        color: Colors.white.withOpacity(0.88),
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  ShaderMask(
                                    shaderCallback: (bounds) =>
                                        const LinearGradient(
                                      colors: [
                                        Color(0xFFFFFFFF),
                                        Color(0xFF9EE7FF),
                                        Color(0xFF47C7FF),
                                      ],
                                    ).createShader(bounds),
                                    child: Text(
                                      l((localizations) =>
                                          localizations.welcomeTitle),
                                      style: headingLarge.copyWith(
                                        color: Colors.white,
                                        fontSize: isSmallScreen ? 30 : 40,
                                        fontWeight: FontWeight.w800,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: isSmallScreen ? 4 : 16,
                                    ),
                                    child: Text(
                                      l((localizations) =>
                                          localizations.welcomeSubtitle2),
                                      style: bodyLarge.copyWith(
                                        color: Colors.white.withOpacity(0.84),
                                        fontSize: isSmallScreen ? 16 : 18,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: isSmallScreen ? 8 : 20,
                                    ),
                                    child: Text(
                                      l((localizations) =>
                                          localizations.signInIntroBody),
                                      style: bodyMedium.copyWith(
                                        color: Colors.white.withOpacity(0.72),
                                        fontSize: isSmallScreen ? 14 : 15,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  const SizedBox(height: 24),
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 10,
                                    alignment: WrapAlignment.center,
                                    children: [
                                      _SignInFeatureChip(
                                        icon: Icons.explore_outlined,
                                        label: l((localizations) =>
                                            localizations
                                                .signInFeatureDiscover),
                                      ),
                                      _SignInFeatureChip(
                                        icon: Icons.favorite_border_rounded,
                                        label: l((localizations) =>
                                            localizations.signInFeatureSave),
                                      ),
                                      _SignInFeatureChip(
                                        icon: Icons.flash_on_outlined,
                                        label: l((localizations) =>
                                            localizations
                                                .signInFeatureCheckout),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 28),
                                  Container(
                                    width: double.infinity,
                                    height: 64,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(20),
                                      boxShadow: [
                                        BoxShadow(
                                          color: accentColor.withOpacity(0.28),
                                          blurRadius: 30,
                                          offset: const Offset(0, 14),
                                        ),
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.18),
                                          blurRadius: 16,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: ElevatedButton(
                                      onPressed: _isLoading
                                          ? null
                                          : () => _handleSignIn(context, ref),
                                      style: landingPageButtonStyle(context)
                                          .copyWith(
                                        padding: const MaterialStatePropertyAll(
                                          EdgeInsets.zero,
                                        ),
                                        elevation:
                                            const MaterialStatePropertyAll(0),
                                        shadowColor:
                                            const MaterialStatePropertyAll(
                                          Colors.transparent,
                                        ),
                                        backgroundColor:
                                            const MaterialStatePropertyAll(
                                          Colors.transparent,
                                        ),
                                        shape: MaterialStatePropertyAll(
                                          RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                        ),
                                      ),
                                      child: Ink(
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          gradient: LinearGradient(
                                            colors: [
                                              const Color(0xFF23AFFF),
                                              accentColor,
                                              const Color(0xFF0B82D0),
                                            ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                          border: Border.all(
                                            color:
                                                Colors.white.withOpacity(0.16),
                                          ),
                                        ),
                                        child: Stack(
                                          children: [
                                            Positioned(
                                              left: 18,
                                              right: 18,
                                              top: 0,
                                              child: Container(
                                                height: 20,
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                  gradient: LinearGradient(
                                                    colors: [
                                                      Colors.white
                                                          .withOpacity(0.22),
                                                      Colors.white
                                                          .withOpacity(0.02),
                                                    ],
                                                    begin: Alignment.topCenter,
                                                    end: Alignment.bottomCenter,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Center(
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 18,
                                                ),
                                                child: _isLoading
                                                    ? SizedBox(
                                                        width: 24,
                                                        height: 24,
                                                        child:
                                                            CircularProgressIndicator(
                                                          strokeWidth: 2.2,
                                                          valueColor:
                                                              AlwaysStoppedAnimation<
                                                                  Color>(
                                                            cs.onPrimary,
                                                          ),
                                                        ),
                                                      )
                                                    : Row(
                                                        children: [
                                                          const _GoogleBadgeMark(),
                                                          const SizedBox(
                                                              width: 14),
                                                          Expanded(
                                                            child: Text(
                                                              l((localizations) =>
                                                                  localizations
                                                                      .continueWithGoogle),
                                                              style:
                                                                  buttonStyle
                                                                      .copyWith(
                                                                fontSize:
                                                                    isSmallScreen
                                                                        ? 16
                                                                        : 17,
                                                                color: Colors
                                                                    .white,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w800,
                                                                letterSpacing:
                                                                    0.1,
                                                              ),
                                                            ),
                                                          ),
                                                          Container(
                                                            width: 36,
                                                            height: 36,
                                                            decoration:
                                                                BoxDecoration(
                                                              color: Colors
                                                                  .white
                                                                  .withOpacity(
                                                                      0.16),
                                                              borderRadius:
                                                                  BorderRadius
                                                                      .circular(
                                                                          12),
                                                              border:
                                                                  Border.all(
                                                                color: Colors
                                                                    .white
                                                                    .withOpacity(
                                                                        0.16),
                                                              ),
                                                            ),
                                                            child: const Icon(
                                                              Icons
                                                                  .arrow_forward_rounded,
                                                              size: 18,
                                                              color:
                                                                  Colors.white,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    l((localizations) =>
                                        localizations.signInFooter),
                                    style: bodySmall.copyWith(
                                      color: Colors.white.withOpacity(0.62),
                                      fontSize: isSmallScreen ? 12 : 13,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 18),
                                  Center(
                                    child: TextButton(
                                      onPressed: () => context.go('/Privacy'),
                                      style: TextButton.styleFrom(
                                        foregroundColor:
                                            Colors.white.withOpacity(0.82),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.privacy_tip_outlined,
                                            size: 16,
                                            color:
                                                Colors.white.withOpacity(0.8),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            l((localizations) =>
                                                localizations.privacyPolicy),
                                            style: bodyMedium.copyWith(
                                              color: Colors.white
                                                  .withOpacity(0.82),
                                              decoration:
                                                  TextDecoration.underline,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _handleSignIn(BuildContext context, WidgetRef ref) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final authNotifier = ref.read(authProvider.notifier);

      if (mounted) {
        SnackBarHelper.info(
          context,
          ref.l((localizations) => localizations.openingGoogleSignIn),
          duration: const Duration(seconds: 2),
        );
      }

      final launched = await authNotifier.signInWithGoogle();

      if (!launched && context.mounted) {
        SnackBarHelper.error(
          context,
          ref.l((localizations) => localizations.googleSignInOpenFailed),
        );
      }
    } catch (e) {
      if (context.mounted) {
        SnackBarHelper.error(
          context,
          '${ref.l((localizations) => localizations.errorPrefix)}${e.toString()}',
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
}

class _GoogleBadgeMark extends StatelessWidget {
  const _GoogleBadgeMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.96),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.36)),
      ),
      child: ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => const LinearGradient(
          colors: [
            Color(0xFF4285F4),
            Color(0xFF34A853),
            Color(0xFFFBBC05),
            Color(0xFFEA4335),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(bounds),
        child: const Text(
          'G',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            height: 1,
          ),
        ),
      ),
    );
  }
}

class _SignInFeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _SignInFeatureChip({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white.withOpacity(0.1),
            accentColor.withOpacity(0.12),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white.withOpacity(0.88)),
          const SizedBox(width: 8),
          Text(
            label,
            style: bodySmall.copyWith(
              color: Colors.white.withOpacity(0.88),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
