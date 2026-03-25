import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Models/auth_user.dart';
import '../../Widgets/card.dart';
import '../../Widgets/empty_states.dart';
import '../../Widgets/state_builders.dart';
import '../../l10n/app_localizations.dart';
import '../../helpers/snackbar_helper.dart';
import '../../providers/auth_provider.dart';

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
    final l = AppLocalizations.of(context)!;
    final currentRole = currentAuth.isStoreOwner ? l.storeOwner : l.customer;
    final targetRole = !currentAuth.isStoreOwner ? l.storeOwner : l.customer;

    // Show confirmation dialog
    final confirmed = (await showDialog<bool>(
          context: context,
          builder: (context) => AnimatedPadding(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: MediaQuery.of(context).viewInsets,
            child: AlertDialog(
              title: Text(l.switchRole),
              content: Text(l.switchRoleDialogContent(currentRole, targetRole)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(l.cancel),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                  ),
                  child: Text(l.switch_text),
                ),
              ],
            ),
          ),
        )) ??
        false;

    if (!confirmed) return;

    setState(() => _isProcessing = true);

    try {
      final success = await ref
          .read(authProvider.notifier)
          .switchRole(!currentAuth.isStoreOwner);

      if (mounted) {
        if (success) {
          SnackBarHelper.success(context, l.roleSwitchedSuccessfully);
        } else {
          SnackBarHelper.error(context, l.failedToSwitchRole);
        }
      }
    } catch (e) {
      if (mounted) {
        SnackBarHelper.error(context, '${l.errorPrefix}$e');
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context)!;
    final confirmed = (await showDialog<bool>(
          context: context,
          builder: (context) => AnimatedPadding(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: MediaQuery.of(context).viewInsets,
            child: AlertDialog(
              title: Text(l.signOut),
              content: Text(l.areYouSureYouWantToSignOut),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(l.cancel),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                  ),
                  child: Text(l.signOut),
                ),
              ],
            ),
          ),
        )) ??
        false;

    if (!confirmed) return;

    try {
      final authService = ref.read(authServiceProvider);
      await authService.signOut();

      if (mounted) {
        SnackBarHelper.success(context, l.signedOutSuccessfully);

        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            context.go('/SignInPage');
          }
        });
      }
    } catch (e) {
      if (mounted) {
        SnackBarHelper.error(context, '${l.errorPrefix}$e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authAsync = ref.watch(authProvider);
    final l = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(l.accountSettings),
        elevation: 0,
      ),
      body: AsyncValueBuilder<AppAuthUser>(
        value: authAsync,
        isEmpty: (authUser) => !authUser.isAuthenticated,
        empty: () => EmptyStates.genericEmpty(
          context,
          title: l.notSignedIn,
          message: l.signInToAccessYourAccountSettingsAndManageYourOrders,
          icon: Icons.person_off_outlined,
          actionLabel: l.signIn,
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
                          (authUser.displayName?.trim().isNotEmpty ?? false)
                              ? authUser.displayName!
                              : l.userAccount,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        // Email
                        Text(
                          authUser.email ?? l.noEmail,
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
                  l.accountType,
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
                                  ? l.storeOwner
                                  : l.customer,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              authUser.isStoreOwner
                                  ? l.manageYourStoreAndReachCustomers
                                  : l.browseProductsAndPlaceOrders,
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
                    label: Text(
                      _isProcessing
                          ? l.switching
                          : l.switchToRoleButton(
                              authUser.isStoreOwner ? l.customer : l.storeOwner,
                            ),
                    ),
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
                  l.security,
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
                        title: Text(l.emailLabel),
                        subtitle: Text(authUser.email ?? l.notSet),
                        trailing: const Icon(Icons.check_circle_rounded,
                            color: Colors.green),
                      ),
                      Divider(height: 1, indent: 56),
                      ListTile(
                        leading: const Icon(Icons.phone_rounded),
                        title: Text(l.phoneNumber),
                        subtitle: Text(authUser.phoneNumber ?? l.notSet),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                // Danger Zone
                Text(
                  l.dangerZone,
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
                      label: Text(l.signOut),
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
