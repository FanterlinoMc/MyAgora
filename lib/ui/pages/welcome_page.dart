import 'package:cache_manager/cache_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
  Map<String, dynamic>? _existingUserData;
  bool _isReturningUser = false;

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

    // Check for existing user data on page load
    _checkForReturningUser();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // Check if user is returning and has existing data
  Future<void> _checkForReturningUser() async {
    try {
      final uid = await ReadCache.getString(key: 'uid');
      if (uid == null || uid.isEmpty) return;

      final existingData = await firestoreService.getChangeUserData(uid);
      if (existingData != null && existingData.isNotEmpty) {
        setState(() {
          _existingUserData = existingData;
          _isReturningUser = true;
        });
      }
    } catch (e) {
      // Silently handle errors to not disrupt user experience
    }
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

  // Helper method to check for existing user data
  Future<Map<String, dynamic>?> _checkExistingUserData() async {
    try {
      final uid = await ReadCache.getString(key: 'uid');
      if (uid == null || uid.isEmpty) return null;

      // Check if user already has a role selected
      final existingUserData = await firestoreService.getChangeUserData(uid);
      return existingUserData;
    } catch (e) {
      return null;
    }
  }

  // Helper method to show confirmation dialog
  Future<bool> _showUserTypeConfirmation(BuildContext context, bool isCustomer,
      Map<String, dynamic>? existingData) async {
    final hasExistingData = existingData != null && existingData.isNotEmpty;
    final existingRole = hasExistingData
        ? (existingData['isStoreOwner'] == true ? 'Store Owner' : 'Customer')
        : null;

    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext dialogContext) {
            return AlertDialog(
              title: Text(
                hasExistingData ? 'Change User Type' : 'Confirm Selection',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasExistingData) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Theme.of(context).colorScheme.secondary,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'You are currently registered as: $existingRole',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSecondaryContainer,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  RichText(
                    text: TextSpan(
                      style: Theme.of(context).textTheme.bodyMedium,
                      children: [
                        TextSpan(
                          text: hasExistingData
                              ? 'Do you want to switch to '
                              : 'You are about to register as a ',
                        ),
                        TextSpan(
                          text: isCustomer ? 'Customer' : 'Store Owner',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        TextSpan(
                          text: hasExistingData
                              ? '? This will change your account type.'
                              : '. This will determine how you use the app.',
                        ),
                      ],
                    ),
                  ),
                  if (!hasExistingData) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .primaryContainer
                            .withOpacity(0.3),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isCustomer ? 'As a Customer:' : 'As a Store Owner:',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isCustomer
                                ? '• Browse and shop from local stores\n• Place orders and track deliveries\n• Leave reviews and ratings'
                                : '• Create and manage your store\n• Add products and set prices\n• Receive and fulfill orders',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(
                    'Cancel',
                  ),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: Text(
                    hasExistingData ? 'Switch Role' : 'Confirm',
                  ),
                ),
              ],
            );
          },
        ) ??
        false;
  }

  // Helper method to handle user type selection
  Future<void> _handleUserTypeSelection(
      BuildContext context, bool isCustomer) async {
    if (_isLoading) return;

    // Check UID first
    if (!await _checkUidAndShowFeedback(context)) {
      return;
    }

    // Check for existing user data
    final existingData = await _checkExistingUserData();

    // Show confirmation dialog
    final confirmed =
        await _showUserTypeConfirmation(context, isCustomer, existingData);
    if (!confirmed) return;

    setState(() {
      _isLoading = true;
    });

    final changeUserNotifer = ref.read(isChangeUserNotifer);

    try {
      // Show loading feedback with more detailed message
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
                Expanded(
                  child: Text(
                    existingData != null
                        ? (isCustomer
                            ? 'Switching to Customer account...'
                            : 'Switching to Store Owner account...')
                        : (isCustomer
                            ? ref.l((localizations) =>
                                localizations.settingUpCustomerAccount ??
                                'Setting up customer account...')
                            : ref.l((localizations) =>
                                localizations.settingUpStoreAccount ??
                                'Setting up store account...')),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.blue,
            duration: const Duration(seconds: 3),
          ),
        );
      }

      // Validate user data before proceeding
      final uid = await ReadCache.getString(key: 'uid');
      if (uid == null || uid.isEmpty) {
        throw Exception('User authentication lost. Please sign in again.');
      }

      // Proceed with user type setup with validation
      // Store owner flag should be true when selecting store owner (i.e., !isCustomer)
      await changeUserNotifer.chageUser(!isCustomer);
      await changeUserNotifer.changeUserid(uid);

      // Save user selection with error handling
      await changeUserNotifer.saveChanageUser();

      // Store selection in local cache as backup
      await WriteCache.setString(
          key: 'userType', value: isCustomer ? 'customer' : 'storeOwner');
      await WriteCache.setString(
          key: 'userSelectionTimestamp',
          value: DateTime.now().toIso8601String());

      // Verify the save operation
      final savedData = await _checkExistingUserData();
      if (savedData == null || savedData['isStoreOwner'] != !isCustomer) {
        throw Exception('Failed to save user selection. Please try again.');
      }

      // Show success feedback with role confirmation
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    existingData != null
                        ? (isCustomer
                            ? 'Successfully switched to Customer account!'
                            : 'Successfully switched to Store Owner account!')
                        : (isCustomer
                            ? ref.l((localizations) =>
                                localizations.welcomeCustomer ??
                                'Welcome, Customer!')
                            : ref.l((localizations) =>
                                localizations.welcomeStoreOwner ??
                                'Welcome, Store Owner!')),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
            action: SnackBarAction(
              label: 'Continue',
              textColor: Colors.white,
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
              },
            ),
          ),
        );

        // Navigate based on selection with delay for user feedback
        if (!mounted) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;

          // Add a small delay to allow users to see the success message
          Future.delayed(const Duration(milliseconds: 1500), () {
            if (!mounted) return;
            if (isCustomer) {
              context.go('/');
            } else {
              context.go('/');
            }
          });
        });
      }
    } catch (e) {
      if (context.mounted) {
        // Clear any cached invalid data
        await DeleteCache.deleteKey('userType');
        await DeleteCache.deleteKey('userSelectionTimestamp');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Selection Failed',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        e.toString().replaceAll('Exception: ', ''),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: () {
                ScaffoldMessenger.of(context).hideCurrentSnackBar();
                _handleUserTypeSelection(context, isCustomer);
              },
            ),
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                colorScheme.primaryContainer.withOpacity(0.15),
                theme.scaffoldBackgroundColor,
              ],
            ),
          ),
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Hero + Heading
                      Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(56),
                        ),
                        child: Icon(
                          Icons.cloud_outlined,
                          size: 60,
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        ref.l((localizations) => localizations.welcomeTitle) ??
                            'Welcome to ClowdStores',
                        style: textTheme.headlineSmall?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w800,
                            ) ??
                            headingLarge.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w800,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        ref.l((localizations) =>
                                localizations.welcomeSubtitle1) ??
                            'Discover nearby shops, order with ease,',
                        style: textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ) ??
                            bodyLarge.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      Text(
                        ref.l((localizations) =>
                                localizations.welcomeSubtitle2) ??
                            'and grow your business online.',
                        style: textTheme.bodyLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ) ??
                            bodyLarge.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 28),

                      // Returning User Banner
                      if (_isReturningUser && _existingUserData != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          margin: const EdgeInsets.only(bottom: 20),
                          decoration: BoxDecoration(
                            color: colorScheme.tertiaryContainer,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: colorScheme.tertiary.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: colorScheme.tertiary,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.person,
                                  color: colorScheme.onTertiary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Welcome back!',
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.bold,
                                        color: colorScheme.onTertiaryContainer,
                                      ),
                                    ),
                                    Text(
                                      'You are currently registered as: ${_existingUserData!['isStoreOwner'] == true ? 'Store Owner' : 'Customer'}',
                                      style: textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onTertiaryContainer
                                            .withOpacity(0.8),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  final isCurrentlyStoreOwner =
                                      _existingUserData!['isStoreOwner'] ==
                                          true;
                                  if (isCurrentlyStoreOwner) {
                                    context.go('/');
                                  } else {
                                    context.go('/AddBusiness');
                                  }
                                },
                                child: Text(
                                  'Continue',
                                  style: TextStyle(
                                    color: colorScheme.tertiary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                                child: Divider(
                                    color:
                                        colorScheme.outline.withOpacity(0.3))),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              child: Text(
                                'Or choose a different role',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            Expanded(
                                child: Divider(
                                    color:
                                        colorScheme.outline.withOpacity(0.3))),
                          ],
                        ),
                        const SizedBox(height: 20),
                      ],

                      // Choice Cards
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isNarrow = constraints.maxWidth < 700;
                          if (isNarrow) {
                            return Column(
                              children: [
                                _RoleCard(
                                  icon: Icons.person_outline,
                                  title: ref.l((l) => l.customer) ?? 'Customer',
                                  description: ref.l((l) => l.customerDesc) ??
                                      'Browse local stores, discover products, place orders with ease, and enjoy fast delivery right to your door.',
                                  isPrimary: true,
                                  onTap: () =>
                                      _handleUserTypeSelection(context, true),
                                  width: double.infinity,
                                  chooseLabel: ref.l((l) => l.choose) ??
                                      'Start Shopping',
                                ),
                                const SizedBox(height: 20),
                                _RoleCard(
                                  icon: Icons.storefront_outlined,
                                  title: ref.l((l) => l.storeOwner) ??
                                      'Store Owner',
                                  description: ref.l((l) => l.storeOwnerDesc) ??
                                      'Create your online store, manage inventory, process orders, and grow your business with powerful tools.',
                                  isPrimary: false,
                                  onTap: () =>
                                      _handleUserTypeSelection(context, false),
                                  width: double.infinity,
                                  chooseLabel:
                                      ref.l((l) => l.choose) ?? 'Start Selling',
                                ),
                              ],
                            );
                          } else {
                            return Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: _RoleCard(
                                    icon: Icons.person_outline,
                                    title:
                                        ref.l((l) => l.customer) ?? 'Customer',
                                    description: ref.l((l) => l.customerDesc) ??
                                        'Browse local stores, discover products, place orders with ease, and enjoy fast delivery right to your door.',
                                    isPrimary: true,
                                    onTap: () =>
                                        _handleUserTypeSelection(context, true),
                                    width: 320,
                                    chooseLabel: ref.l((l) => l.choose) ??
                                        'Start Shopping',
                                  ),
                                ),
                                const SizedBox(width: 24),
                                Flexible(
                                  child: _RoleCard(
                                    icon: Icons.storefront_outlined,
                                    title: ref.l((l) => l.storeOwner) ??
                                        'Store Owner',
                                    description: ref
                                            .l((l) => l.storeOwnerDesc) ??
                                        'Create your online store, manage inventory, process orders, and grow your business with powerful tools.',
                                    isPrimary: false,
                                    onTap: () => _handleUserTypeSelection(
                                        context, false),
                                    width: 320,
                                    chooseLabel: ref.l((l) => l.choose) ??
                                        'Start Selling',
                                  ),
                                ),
                              ],
                            );
                          }
                        },
                      ),

                      const SizedBox(height: 24),
                      // Sign In link
                      TextButton(
                        onPressed: () => context.go('/signin'),
                        child: Text(
                          ref.l((localizations) => localizations.signIn) ??
                              'Already have an account? Sign In',
                          style: textTheme.bodyMedium?.copyWith(
                                color: colorScheme.primary,
                                decoration: TextDecoration.underline,
                              ) ??
                              bodyMedium.copyWith(
                                color: colorScheme.primary,
                                decoration: TextDecoration.underline,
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
  }
}

class _RoleCard extends StatefulWidget {
  final IconData icon;
  final String title;
  final String description;
  final bool isPrimary;
  final VoidCallback onTap;
  final double width;
  final String chooseLabel;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.isPrimary,
    required this.onTap,
    required this.width,
    required this.chooseLabel,
  });

  @override
  State<_RoleCard> createState() => _RoleCardState();
}

class _RoleCardState extends State<_RoleCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  bool _isHovered = false;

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
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTapDown: (_) => _animationController.forward(),
        onTapUp: (_) => _animationController.reverse(),
        onTapCancel: () => _animationController.reverse(),
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _scaleAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: widget.width,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: widget.isPrimary
                      ? Theme.of(context)
                          .colorScheme
                          .primaryContainer
                          .withOpacity(0.4)
                      : Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _isHovered
                        ? Theme.of(context).colorScheme.primary.withOpacity(0.5)
                        : Theme.of(context).colorScheme.outlineVariant,
                    width: _isHovered ? 2 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _isHovered
                          ? Theme.of(context)
                              .colorScheme
                              .primary
                              .withOpacity(0.1)
                          : Colors.black.withOpacity(0.04),
                      blurRadius: _isHovered ? 16 : 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: widget.isPrimary
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context)
                                    .colorScheme
                                    .secondaryContainer,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: (widget.isPrimary
                                        ? Theme.of(context).colorScheme.primary
                                        : Theme.of(context)
                                            .colorScheme
                                            .secondary)
                                    .withOpacity(0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Icon(
                            widget.icon,
                            color: widget.isPrimary
                                ? Theme.of(context).colorScheme.onPrimary
                                : Theme.of(context)
                                    .colorScheme
                                    .onSecondaryContainer,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.title,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurface,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: widget.isPrimary
                                      ? Theme.of(context)
                                          .colorScheme
                                          .primary
                                          .withOpacity(0.1)
                                      : Theme.of(context)
                                          .colorScheme
                                          .secondary
                                          .withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  widget.isPrimary ? 'Recommended' : 'Business',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: widget.isPrimary
                                            ? Theme.of(context)
                                                .colorScheme
                                                .primary
                                            : Theme.of(context)
                                                .colorScheme
                                                .secondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      widget.description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: widget.onTap,
                        icon: Icon(
                          widget.isPrimary
                              ? Icons.shopping_bag_outlined
                              : Icons.business_center_outlined,
                          size: 18,
                        ),
                        label: Text(
                          widget.chooseLabel,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: widget.isPrimary
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.secondary,
                          foregroundColor: widget.isPrimary
                              ? Theme.of(context).colorScheme.onPrimary
                              : Theme.of(context).colorScheme.onSecondary,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: _isHovered ? 4 : 2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
