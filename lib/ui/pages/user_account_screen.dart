import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../Widgets/empty_states.dart';
import '../../Widgets/state_builders.dart';
import '../../Widgets/spacing.dart';
import '../../Widgets/card.dart';
import '../../helpers/error_mapper.dart';

/// Improved user profile and account settings screen
class UserAccountScreen extends ConsumerStatefulWidget {
  const UserAccountScreen({super.key});

  @override
  ConsumerState<UserAccountScreen> createState() => _UserAccountScreenState();
}

class _UserAccountScreenState extends ConsumerState<UserAccountScreen> {
  bool _isProcessing = false;

  Future<void> _switchRole(BuildContext context, WidgetRef ref) async {
    if (_isProcessing) return;

    final currentAuth = ref.read(authProvider).value;
    if (currentAuth == null) return;

    // Show confirmation dialog
    final confirmed = (await showDialog<bool>(
          context: context,
          builder: (context) => AnimatedPadding(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: MediaQuery.of(context).viewInsets,
            child: AlertDialog(
              title: const Text('Switch Role'),
              content: Text(
                'You are currently a ${currentAuth.isStoreOwner ? 'Store Owner' : 'Customer'}.\n\n'
                'Switch to ${!currentAuth.isStoreOwner ? 'Store Owner' : 'Customer'}?',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                  ),
                  child: const Text('Switch'),
                ),
              ],
            ),
          ),
        )) ??
        false;

    if (!confirmed) return;

    setState(() => _isProcessing = true);

    try {
      final authNotifier = ref.read(authProvider.notifier);
      final success = await authNotifier.switchRole();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    success
                        ? 'Role switched successfully!'
                        : 'Failed to switch role',
                  ),
                ),
              ],
            ),
            backgroundColor: success ? Colors.green : Colors.red,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );

        if (success) {
          // Refresh the page to show updated role
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) {
              ref.refresh(authProvider);
            }
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final confirmed = (await showDialog<bool>(
          context: context,
          builder: (context) => AnimatedPadding(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: MediaQuery.of(context).viewInsets,
            child: AlertDialog(
              title: const Text('Sign Out'),
              content: const Text('Are you sure you want to sign out?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                  ),
                  child: const Text('Sign Out'),
                ),
              ],
            ),
          ),
        )) ??
        false;

    if (!confirmed) return;

    try {
      final authNotifier = ref.read(authProvider.notifier);
      await authNotifier.signOut();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Signed out successfully'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );

        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            context.go('/SignInPage');
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authAsync = ref.watch(authProvider);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Account Settings'),
        elevation: 0,
      ),
      body: AsyncValueBuilder<AuthUser>(
        value: authAsync,
        isEmpty: (authUser) =>
            !authUser.isAuthenticated || authUser.firebaseUser == null,
        empty: () => EmptyStates.genericEmpty(
          context,
          title: 'Not signed in',
          message:
              'Sign in to access your account settings and manage your orders',
          icon: Icons.person_off_outlined,
          actionLabel: 'Sign In',
          onAction: () => context.go('/SignInPage'),
        ),
        data: (authUser) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // User Profile Card
                CloudCard(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        // Avatar
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: theme.colorScheme.primaryContainer,
                            image: authUser.photoUrl != null &&
                                    authUser.photoUrl!.isNotEmpty
                                ? DecorationImage(
                                    image: NetworkImage(authUser.photoUrl!),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          child: authUser.photoUrl == null ||
                                  authUser.photoUrl!.isEmpty
                              ? Icon(
                                  Icons.person_rounded,
                                  size: 40,
                                  color: theme.colorScheme.primary,
                                )
                              : null,
                        ),
                        const SizedBox(height: 16),
                        // Name
                        Text(
                          authUser.displayName ?? 'Unknown',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        // Email
                        Text(
                          authUser.email ?? 'No email',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Role Section
                Text(
                  'Account Type',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.colorScheme.primary.withOpacity(0.2),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          authUser.isStoreOwner
                              ? Icons.storefront_rounded
                              : Icons.shopping_bag_rounded,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              authUser.isStoreOwner
                                  ? 'Store Owner'
                                  : 'Customer',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              authUser.isStoreOwner
                                  ? 'Manage your store and reach customers'
                                  : 'Browse products and place orders',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface
                                    .withOpacity(0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Switch Role Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed:
                        _isProcessing ? null : () => _switchRole(context, ref),
                    icon: _isProcessing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.swap_horiz_rounded),
                    label: Text(_isProcessing
                        ? 'Switching...'
                        : 'Switch to ${authUser.isStoreOwner ? 'Customer' : 'Store Owner'}'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                // Security Section
                Text(
                  'Security',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                CloudCard(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.email_rounded),
                        title: const Text('Email'),
                        subtitle: Text(authUser.email ?? 'Not set'),
                        trailing: const Icon(Icons.check_circle_rounded,
                            color: Colors.green),
                      ),
                      Divider(height: 1, indent: 56),
                      ListTile(
                        leading: const Icon(Icons.phone_rounded),
                        title: const Text('Phone'),
                        subtitle: Text(
                            authUser.firebaseUser?.phoneNumber ?? 'Not set'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                // Danger Zone
                Text(
                  'Danger Zone',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.error,
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(bottom: 24),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => _signOut(context, ref),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Sign Out'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: theme.colorScheme.error,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
        error: (error, stack) => ActionableErrorWidget(
          error: error,
          onRetry: () => ref.refresh(authProvider),
        ),
      ),
    );
  }
}
