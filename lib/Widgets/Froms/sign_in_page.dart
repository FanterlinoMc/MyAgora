import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../helpers/snackbar_helper.dart';
import '../../providers/auth_provider.dart';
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
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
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

    _fadeController.forward();
    _slideController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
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
        // Follows the app's light/dark setting instead of a hardcoded navy
        // backdrop, so the first screen matches everything after it.
        backgroundColor: cs.surface,
        body: KeyboardVisibilityBuilder(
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
                      horizontal: isSmallScreen ? 24 : 32,
                      vertical: 32,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 400),
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: SlideTransition(
                          position: _slideAnimation,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Center(
                                child: Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color: accentColor,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Icon(
                                    Icons.travel_explore_rounded,
                                    size: 32,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 28),
                              Text(
                                l((localizations) =>
                                    localizations.welcomeTitle),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  color: cs.onSurface,
                                  fontSize: isSmallScreen ? 26 : 30,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                l((localizations) =>
                                    localizations.welcomeSubtitle2),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: cs.onSurfaceVariant,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 30),
                              _FeatureRow(
                                icon: Icons.explore_outlined,
                                label: l((localizations) =>
                                    localizations.signInFeatureDiscover),
                              ),
                              const SizedBox(height: 14),
                              _FeatureRow(
                                icon: Icons.favorite_border_rounded,
                                label: l((localizations) =>
                                    localizations.signInFeatureSave),
                              ),
                              const SizedBox(height: 14),
                              _FeatureRow(
                                icon: Icons.flash_on_outlined,
                                label: l((localizations) =>
                                    localizations.signInFeatureCheckout),
                              ),
                              const SizedBox(height: 32),
                              SizedBox(
                                height: 52,
                                child: ElevatedButton(
                                  onPressed: _isLoading
                                      ? null
                                      : () => _handleSignIn(context, ref),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: accentColor,
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor:
                                        accentColor.withOpacity(0.45),
                                    disabledForegroundColor:
                                        Colors.white.withOpacity(0.8),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.4,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                          ),
                                        )
                                      : Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: <Widget>[
                                            const _GoogleBadgeMark(),
                                            const SizedBox(width: 12),
                                            Flexible(
                                              child: Text(
                                                l((localizations) =>
                                                    localizations
                                                        .continueWithGoogle),
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                l((localizations) =>
                                    localizations.signInFooter),
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Center(
                                child: TextButton.icon(
                                  onPressed: () => context.go('/Privacy'),
                                  icon: Icon(
                                    Icons.privacy_tip_outlined,
                                    size: 16,
                                    color: cs.primary,
                                  ),
                                  label: Text(
                                    l((localizations) =>
                                        localizations.privacyPolicy),
                                  ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: cs.primary,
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
            );
          },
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

/// One benefit, as a left-aligned row.
///
/// These were three bordered chips in a centre-aligned wrap, which broke to
/// 2 + 1 and read as controls rather than as a list you scan.
class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeatureRow({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Row(
      children: <Widget>[
        Icon(icon, size: 20, color: cs.primary),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: cs.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
