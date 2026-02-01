import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'error_mapper.dart';
import '../l10n/app_localizations.dart';

/// Types of actions a user can take to resolve an error or empty state
enum ErrorActionType {
  retry, // Network/temporary errors
  signIn, // Authentication required
  navigate, // Redirect to specific screen
  refresh, // Reload data
  completeProfile, // Missing user data
  requestAccess, // Permission denied
  contactSupport, // Unrecoverable errors
  dismiss, // Informational only
}

/// Defines a specific action tied to an error or state
class ErrorAction {
  final String label;
  final IconData icon;
  final ErrorActionType type;
  final VoidCallback onAction;
  final bool isPrimary;

  const ErrorAction({
    required this.label,
    required this.icon,
    required this.type,
    required this.onAction,
    this.isPrimary = true,
  });
}

/// Maps technical errors to actionable user-facing states
class ErrorActionMapper {
  /// Resolves the best action for a given error based on its type and current context
  static List<ErrorAction> getActions({
    required Object error,
    required BuildContext context,
    VoidCallback? onRetry,
    VoidCallback? onNavigate,
    String? navigateLabel,
  }) {
    final localizations = AppLocalizations.of(context)!;
    return getActionsWithLocalizations(
      error: error,
      localizations: localizations,
      onRetry: onRetry,
      onNavigate: onNavigate,
      navigateLabel: navigateLabel,
    );
  }

  /// Version of getActions that takes localizations directly (useful for providers)
  static List<ErrorAction> getActionsWithLocalizations({
    required Object error,
    required AppLocalizations localizations,
    VoidCallback? onRetry,
    VoidCallback? onNavigate,
    String? navigateLabel,
  }) {
    final String errorMessage = ErrorMapper.mapFirebaseException(error);
    final List<ErrorAction> actions = [];

    // 1. Network / Recoverable errors
    if (ErrorMapper.isRecoverable(error)) {
      actions.add(ErrorAction(
        label: localizations.tryAgain,
        icon: Icons.refresh,
        type: ErrorActionType.retry,
        onAction: onRetry ?? () {},
      ));
    }

    // 2. Authentication errors
    if (errorMessage.contains('sign in') ||
        errorMessage.contains('unauthenticated')) {
      actions.add(ErrorAction(
        label: localizations.signIn,
        icon: Icons.login,
        type: ErrorActionType.signIn,
        onAction: () {
          // General sign-in navigation logic can be handled here or via callback
        },
      ));
    }

    // 3. Permission errors
    if (errorMessage.contains('permission-denied') ||
        errorMessage.contains('permission')) {
      actions.add(ErrorAction(
        label: localizations.editProfile,
        icon: Icons.account_circle,
        type: ErrorActionType.completeProfile,
        onAction: () {
          // Navigate to profile setup
        },
      ));
    }

    // 4. Custom navigation action (if provided)
    if (onNavigate != null) {
      actions.add(ErrorAction(
        label: navigateLabel ?? localizations.back,
        icon: Icons.arrow_back,
        type: ErrorActionType.navigate,
        onAction: onNavigate,
        isPrimary: actions.isEmpty,
      ));
    }

    // Fallback: If no specific action identified, use generic retry if possible
    if (actions.isEmpty) {
      actions.add(ErrorAction(
        label: localizations.dismiss,
        icon: Icons.close,
        type: ErrorActionType.dismiss,
        onAction: () {},
      ));
    }

    return actions;
  }

  /// Suggests a helpful "next step" tip for the user
  static String? getSuggestion(Object error, BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return getSuggestionWithLocalizations(error, localizations);
  }

  /// Version of getSuggestion that takes localizations directly
  static String? getSuggestionWithLocalizations(
      Object error, AppLocalizations localizations) {
    final String errorMessage =
        ErrorMapper.mapFirebaseException(error).toLowerCase();

    if (errorMessage.contains('network')) {
      return localizations.checkYourConnection;
    }
    if (errorMessage.contains('permission')) {
      return '💡 Tip: Make sure your profile details like business name and location are fully filled.';
    }
    if (errorMessage.contains('timeout')) {
      return '💡 Tip: This might be due to a slow connection. Try moving to a better spot.';
    }

    return null;
  }

  /// Gets the most appropriate icon for the error category
  static IconData getHeaderIcon(Object error) {
    final String errorMessage =
        ErrorMapper.mapFirebaseException(error).toLowerCase();

    if (errorMessage.contains('network')) return Icons.wifi_off_rounded;
    if (errorMessage.contains('permission')) return Icons.lock_person_rounded;
    if (errorMessage.contains('not found')) return Icons.search_off_rounded;
    if (errorMessage.contains('auth')) return Icons.no_accounts_rounded;

    return Icons.error_outline_rounded;
  }
}
