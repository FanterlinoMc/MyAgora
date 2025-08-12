import 'package:cache_manager/cache_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/button.dart';
import '../../Widgets/text_styles.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';

class WelcomePage extends ConsumerStatefulWidget {
  const WelcomePage({super.key});

  @override
  ConsumerState<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends ConsumerState<WelcomePage>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // Helper method to check UID and show feedback
  Future<bool> _checkUidAndShowFeedback(BuildContext context) async {
    final uid = await ReadCache.getString(key: 'uid');

    if (uid == null || uid.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.error_outline, color: Colors.white),
                SizedBox(width: 16),
                Text(ref.l((localizations) =>
                    localizations.authenticationRequired ??
                    'Authentication Required')),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
            action: SnackBarAction(
              label: ref.l((localizations) => localizations.signIn),
              textColor: Colors.white,
              onPressed: () {
                if (context.mounted) {
                  context.go('/signin');
                }
              },
            ),
          ),
        );
      }
      return false;
    }
    return true;
  }

  // Helper method to handle user type selection
  Future<void> _handleUserTypeSelection(
      BuildContext context, bool isCustomer) async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    final changeUserNotifer =
        ProviderScope.containerOf(context).read(isChangeUserNotifer);

    // Check UID first
    if (!await _checkUidAndShowFeedback(context)) {
      setState(() {
        _isLoading = false;
      });
      return;
    }

    try {
      // Show loading feedback
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
                const SizedBox(width: 16),
                Text(isCustomer
                    ? ref.l((localizations) =>
                        localizations.settingUpCustomerAccount ??
                        'Setting up customer account')
                    : ref.l((localizations) =>
                        localizations.settingUpStoreAccount ??
                        'Setting up store account')),
              ],
            ),
            backgroundColor: Colors.blue,
            duration: const Duration(seconds: 2),
          ),
        );
      }

      // Proceed with user type setup
      await changeUserNotifer.chageUser(isCustomer);
      await changeUserNotifer.changeUserid(
        await ReadCache.getString(key: 'uid'),
      );
      changeUserNotifer.saveChanageUser();

      // Show success feedback
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 16),
                Text(isCustomer
                    ? ref.l((localizations) =>
                        localizations.welcomeCustomer ?? 'Welcome, Customer!')
                    : ref.l((localizations) =>
                        localizations.welcomeStoreOwner ??
                        'Welcome, Store Owner!')),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );

        // Navigate to home
        if (context.mounted) {
          context.go('/');
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 16),
                Text(
                    '${ref.l((localizations) => localizations.errorPrefix)}${e.toString()}'),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (context.mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo and Welcome Text
                  Expanded(
                    flex: 2,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // App Logo
                        Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(60),
                          ),
                          child: Icon(
                            Icons.shopping_bag,
                            size: 60,
                            color: Colors.blue[600],
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Welcome Title
                        Text(
                          ref.l((localizations) =>
                              localizations.welcomeTitle ??
                              'Welcome to ClowdStores'),
                          style: headingLarge.copyWith(
                            color: Colors.blue[700],
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),

                        // Welcome Subtitle
                        Text(
                          ref.l((localizations) =>
                              localizations.welcomeSubtitle1 ??
                              'Your one-stop destination for'),
                          style: bodyLarge.copyWith(
                            color: Colors.grey[600],
                          ),
                          textAlign: TextAlign.center,
                        ),
                        Text(
                          ref.l((localizations) =>
                              localizations.welcomeSubtitle2 ??
                              'shopping and business'),
                          style: bodyLarge.copyWith(
                            color: Colors.grey[600],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),

                  // Action Buttons
                  Expanded(
                    flex: 1,
                    child: Column(
                      children: [
                        // Customer Button
                        CloudButton(
                          isPrimary: true,
                          name: ref.l((localizations) =>
                              localizations.welcomeSignUp ??
                              'Sign Up as Customer'),
                          onPressed: () =>
                              _handleUserTypeSelection(context, true),
                          height: 56,
                        ),
                        const SizedBox(height: 16),

                        // Store Owner Button
                        CloudButton(
                          isPrimary: false,
                          name: ref.l((localizations) =>
                              localizations.storeOwnerButton ??
                              'Sign Up as Store Owner'),
                          onPressed: () =>
                              _handleUserTypeSelection(context, false),
                          height: 56,
                        ),
                        const SizedBox(height: 24),

                        // Sign In Link
                        TextButton(
                          onPressed: () => context.go('/signin'),
                          child: Text(
                            ref.l((localizations) =>
                                localizations.signIn ??
                                'Already have an account? Sign In'),
                            style: bodyMedium.copyWith(
                              color: Colors.blue[600],
                              decoration: TextDecoration.underline,
                            ),
                          ),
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
    );
  }
}
