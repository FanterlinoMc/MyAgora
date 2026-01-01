import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';

/// Authentication redirects for GoRouter
class AuthRedirects {
  /// Redirect function for protecting routes
  static String? Function(BuildContext, GoRouterState) protectedRouteRedirect(
    bool Function(AuthUser?) predicate,
    String redirectPath,
  ) {
    return (BuildContext context, GoRouterState state) {
      // Note: Redirects cannot access Riverpod directly from BuildContext
      // This requires architecture refactoring to use GoRouter with proper Riverpod integration
      // For now, return null to allow navigation and handle auth in widget
      return null;
    };
  }

  /// Simple authentication check
  static String? authenticationRedirect(
    BuildContext context,
    GoRouterState state,
  ) {
    // Note: Redirects cannot access Riverpod directly from BuildContext
    // This requires architecture refactoring to use GoRouter with proper Riverpod integration
    // For now, return null to allow navigation and handle auth in widget
    return null;
  }

  /// Customer-only route protection
  static String? customerOnlyRedirect(
    BuildContext context,
    GoRouterState state,
  ) {
    // Note: Redirects cannot access Riverpod directly from BuildContext
    // This requires architecture refactoring to use GoRouter with proper Riverpod integration
    // For now, return null to allow navigation and handle auth in widget
    return null;
  }

  /// Store owner-only route protection
  static String? storeOwnerOnlyRedirect(
    BuildContext context,
    GoRouterState state,
  ) {
    // Note: Redirects cannot access Riverpod directly from BuildContext
    // This requires architecture refactoring to use GoRouter with proper Riverpod integration
    // For now, return null to allow navigation and handle auth in widget
    return null;
  }
}

/// Widget wrapper for authentication-required screens
class AuthProtectedScreen extends ConsumerWidget {
  final Widget child;
  final bool requireStoreOwner;
  final String? redirectPath;

  const AuthProtectedScreen({
    super.key,
    required this.child,
    this.requireStoreOwner = false,
    this.redirectPath,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authProvider);

    return authAsync.when(
      data: (authUser) {
        // Check authentication
        if (!authUser.isAuthenticated) {
          return _buildSignInPrompt(context, ref);
        }

        // Check role requirement
        if (requireStoreOwner && !authUser.isStoreOwner) {
          return _buildRoleErrorScreen(
            context,
            'This feature is only available for Store Owners',
            'Switch to Store Owner',
            () => context.go('/UserAccount'),
          );
        }

        if (!requireStoreOwner && authUser.isStoreOwner) {
          // Optionally require customer for certain screens
        }

        return child;
      },
      loading: () => Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                'Loading...',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
      error: (error, stack) => Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 64,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Error loading authentication',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                error.toString(),
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  ref.refresh(authProvider);
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSignInPrompt(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lock_outline,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Sign In Required',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Please sign in to access this feature',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go('/SignInPage'),
              child: const Text('Sign In'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleErrorScreen(
    BuildContext context,
    String message,
    String actionText,
    VoidCallback onAction,
  ) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.block_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Access Denied',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: onAction,
              child: Text(actionText),
            ),
          ],
        ),
      ),
    );
  }
}

/// Conditional screen wrapper that shows different content based on role
class RoleAwareScreen extends ConsumerWidget {
  final Widget customerChild;
  final Widget storeOwnerChild;
  final Widget? loadingChild;
  final Widget? errorChild;

  const RoleAwareScreen({
    super.key,
    required this.customerChild,
    required this.storeOwnerChild,
    this.loadingChild,
    this.errorChild,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authProvider);

    return authAsync.when(
      data: (authUser) {
        if (!authUser.isAuthenticated) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.person_off, size: 64),
                  const SizedBox(height: 16),
                  const Text('Not signed in'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.go('/SignInPage'),
                    child: const Text('Sign In'),
                  ),
                ],
              ),
            ),
          );
        }

        return authUser.isStoreOwner ? storeOwnerChild : customerChild;
      },
      loading: () =>
          loadingChild ??
          Scaffold(
            body: const Center(
              child: CircularProgressIndicator(),
            ),
          ),
      error: (error, stack) =>
          errorChild ??
          Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text('Error: $error'),
                ],
              ),
            ),
          ),
    );
  }
}
