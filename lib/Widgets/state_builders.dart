import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'text_styles.dart';
import '../helpers/error_mapper.dart';
import '../helpers/error_action_mapper.dart';
import '../l10n/app_localizations.dart';
import 'shimmer_loading.dart';

/// Reusable widget for handling AsyncValue states with consistent UI
class AsyncValueBuilder<T> extends StatelessWidget {
  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final Widget Function()? loading;
  final Widget Function(Object error, StackTrace stackTrace)? error;
  final Widget Function()? empty;
  final bool Function(T data)? isEmpty;

  const AsyncValueBuilder({
    super.key,
    required this.value,
    required this.data,
    this.loading,
    this.error,
    this.empty,
    this.isEmpty,
  });

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: (d) {
        // Check if data should be considered "empty"
        final isDataEmpty = isEmpty?.call(d) ?? false;
        if (isDataEmpty && empty != null) {
          return empty!();
        }
        return data(d);
      },
      loading: () =>
          loading?.call() ??
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: CircularProgressIndicator(),
            ),
          ),
      error: (err, stack) =>
          error?.call(err, stack) ?? DefaultErrorWidget(error: err),
    );
  }
}

/// Specialized AsyncValueBuilder for use within CustomScrollView/slivers
class AsyncValueSliverBuilder<T> extends StatelessWidget {
  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final Widget Function()? loading;
  final Widget Function(Object error, StackTrace stackTrace)? error;
  final Widget Function()? empty;
  final bool Function(T data)? isEmpty;

  const AsyncValueSliverBuilder({
    super.key,
    required this.value,
    required this.data,
    this.loading,
    this.error,
    this.empty,
    this.isEmpty,
  });

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: (d) {
        final isDataEmpty = isEmpty?.call(d) ?? false;
        if (isDataEmpty && empty != null) {
          return empty!();
        }
        return data(d);
      },
      loading: () => loading?.call() ?? const SliverLoadingWidget(),
      error: (err, stack) =>
          error?.call(err, stack) ?? SliverErrorWidget(error: err),
    );
  }
}

/// Default loading widget with shimmer effect
// class DefaultLoadingWidget extends StatelessWidget {
//   final Widget? customShimmer;
//   const DefaultLoadingWidget({super.key, this.customShimmer});

//   @override
//   Widget build(BuildContext context) {
//     return customShimmer ??
//         const Center(
//           child: Padding(
//             padding: EdgeInsets.all(32.0),
//             child: CircularProgressIndicator(),
//           ),
//         );
//   }
// }

/// Sliver-compatible loading widget with shimmer
class SliverLoadingWidget extends StatelessWidget {
  final Widget? customShimmer;
  const SliverLoadingWidget({super.key, this.customShimmer});

  @override
  Widget build(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: customShimmer ??
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: CircularProgressIndicator(),
            ),
          ),
    );
  }
}

/// Sliver-compatible error widget
class SliverErrorWidget extends StatelessWidget {
  final Object error;
  final VoidCallback? onRetry;

  const SliverErrorWidget({
    super.key,
    required this.error,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: DefaultErrorWidget(
        error: error,
        onRetry: onRetry,
      ),
    );
  }
}

/// Default error widget with retry option
class DefaultErrorWidget extends StatelessWidget {
  final Object error;
  final VoidCallback? onRetry;
  final VoidCallback? onNavigate;
  final String? navigateLabel;

  const DefaultErrorWidget({
    super.key,
    required this.error,
    this.onRetry,
    this.onNavigate,
    this.navigateLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context)!;
    final errorMessage = ErrorMapper.mapFirebaseException(error);
    final suggestion = ErrorActionMapper.getSuggestion(error, context);
    final headerIcon = ErrorActionMapper.getHeaderIcon(error);
    final actions = ErrorActionMapper.getActions(
      error: error,
      context: context,
      onRetry: onRetry,
      onNavigate: onNavigate,
      navigateLabel: navigateLabel,
    );

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: theme.colorScheme.error.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                headerIcon,
                size: 56,
                color: theme.colorScheme.error.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              localizations.oops,
              style: headingMedium.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              errorMessage,
              textAlign: TextAlign.center,
              style: bodyLarge.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.8),
              ),
            ),
            if (suggestion != null) ...[
              const SizedBox(height: 24),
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
                    Icon(
                      Icons.info_outline_rounded,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        suggestion,
                        style: bodySmall.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 32),
            ...actions.map((action) {
              final isTopAction = actions.indexOf(action) == 0;
              return Padding(
                padding: EdgeInsets.only(bottom: isTopAction ? 12 : 0),
                child: SizedBox(
                  width: double.infinity,
                  child: action.isPrimary
                      ? ElevatedButton.icon(
                          onPressed: action.onAction,
                          icon: Icon(action.icon),
                          label: Text(action.label),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        )
                      : OutlinedButton.icon(
                          onPressed: action.onAction,
                          icon: Icon(action.icon),
                          label: Text(action.label),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

/// Empty state widget with icon, message, and optional CTA
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? iconColor;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 80,
              color: iconColor ?? theme.colorScheme.primary.withOpacity(0.5),
            ),
            const SizedBox(height: 24),
            Text(
              title,
              textAlign: TextAlign.center,
              style: headingMedium.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: bodyMedium.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Error widget with retry button
class ErrorRetryWidget extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final String? suggestion;
  final IconData? icon;

  const ErrorRetryWidget({
    super.key,
    required this.message,
    required this.onRetry,
    this.suggestion,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final localizations = AppLocalizations.of(context)!;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: theme.colorScheme.error.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon ?? Icons.error_outline_rounded,
                size: 56,
                color: theme.colorScheme.error.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              localizations.oops,
              style: headingMedium.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: bodyLarge.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.8),
              ),
            ),
            if (suggestion != null) ...[
              const SizedBox(height: 24),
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
                    Icon(
                      Icons.info_outline_rounded,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        suggestion!,
                        style: bodySmall.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(localizations.tryAgain),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A highly automated error widget that determines actions based on the error object
class ActionableErrorWidget extends StatelessWidget {
  final Object error;
  final VoidCallback? onRetry;
  final VoidCallback? onNavigate;
  final String? navigateLabel;

  const ActionableErrorWidget({
    super.key,
    required this.error,
    this.onRetry,
    this.onNavigate,
    this.navigateLabel,
  });

  @override
  Widget build(BuildContext context) {
    // Currently reuses DefaultErrorWidget as it now has Actionable logic
    return DefaultErrorWidget(
      error: error,
      onRetry: onRetry,
      onNavigate: onNavigate,
      navigateLabel: navigateLabel,
    );
  }
}

/// Shimmer loading placeholder for lists
class LoadingShimmer extends StatelessWidget {
  final int itemCount;
  final double itemHeight;

  const LoadingShimmer({
    super.key,
    this.itemCount = 5,
    this.itemHeight = 80,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Shimmer.fromColors(
      baseColor: isDark ? Colors.grey[800]! : Colors.grey[300]!,
      highlightColor: isDark ? Colors.grey[700]! : Colors.grey[100]!,
      child: ListView.builder(
        itemCount: itemCount,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Container(
              height: itemHeight,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Shimmer placeholder for a card
class CardShimmer extends StatelessWidget {
  final double height;
  final double width;

  const CardShimmer({
    super.key,
    this.height = 200,
    this.width = double.infinity,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Shimmer.fromColors(
      baseColor: isDark ? Colors.grey[800]! : Colors.grey[300]!,
      highlightColor: isDark ? Colors.grey[700]! : Colors.grey[100]!,
      child: Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
