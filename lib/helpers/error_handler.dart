import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../services/crash_reporting.dart';
import 'app_logger.dart';
import 'error_mapper.dart';
import '../l10n/app_localizations.dart';
import 'snackbar_helper.dart';

/// Error categories for different handling strategies
enum ErrorCategory {
  recoverable, // User can retry
  fatal, // Need to restart or contact support
  informational, // Just for user awareness
}

class ErrorHandler {
  static void initialize() {
    // Set up global error handling for Flutter errors
    FlutterError.onError = (FlutterErrorDetails details) {
      if (kDebugMode) {
        // In debug mode, use default behavior
        FlutterError.presentError(details);
      } else {
        // In production, log the error, report it (Android/iOS only; a
        // no-op on the web and before CrashReporting.init), and continue.
        AppLogger.errorLocal(
          'Flutter Error: ${details.exception}',
          details.exception,
          details.stack,
        );
        CrashReporting.recordFlutterError(details, fatal: true);
      }
    };

    // Handle errors that occur outside of the Flutter framework. Also reached
    // by main's runZonedGuarded handler, through FlutterError.reportError.
    PlatformDispatcher.instance.onError = (error, stack) {
      AppLogger.errorLocal(
        'Platform Error: $error',
        error,
        stack,
      );
      CrashReporting.recordError(error, stack, fatal: true);
      return true; // Prevent the error from being handled by the system
    };
  }

  static void handleError(dynamic error, StackTrace? stackTrace,
      {String? context}) {
    AppLogger.error(
      context != null ? '$context: $error' : 'Error: $error',
      error,
      stackTrace,
    );
  }

  /// Show error in a snackbar with user-friendly message
  static void showErrorSnackBar(
    BuildContext context,
    dynamic error, {
    String? customMessage,
    VoidCallback? onRetry,
  }) {
    if (!context.mounted) return;

    final message = customMessage ?? ErrorMapper.mapFirebaseException(error);

    SnackBarHelper.error(
      context,
      message,
      onRetry: onRetry,
    );
  }

  /// Show error dialog for critical errors requiring user acknowledgment
  static Future<void> showErrorDialog(
    BuildContext context,
    dynamic error, {
    String? title,
    String? customMessage,
    VoidCallback? onRetry,
  }) async {
    if (!context.mounted) return;

    final l = AppLocalizations.of(context)!;
    final message = customMessage ?? ErrorMapper.mapFirebaseException(error);
    final isRecoverable = ErrorMapper.isRecoverable(error);
    final suggestion = ErrorMapper.getSuggestedAction(error);

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(
              Icons.error_outline,
              color: Theme.of(dialogContext).colorScheme.error,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title ?? l.errorTitle,
                style: const TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message),
            if (suggestion != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(dialogContext).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Theme.of(dialogContext).colorScheme.outlineVariant,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(Icons.lightbulb_outline,
                        size: 20,
                        color: Theme.of(dialogContext).colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        suggestion,
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(dialogContext)
                              .colorScheme
                              .onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (kDebugMode) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: error.toString()));
                  SnackBarHelper.info(
                    context,
                    l.errorDetailsCopied,
                  );
                },
                icon: const Icon(Icons.copy, size: 16),
                label: Text(l.copyErrorDetails),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l.close),
          ),
          if (isRecoverable && onRetry != null)
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onRetry();
              },
              child: Text(l.tryAgain),
            ),
        ],
      ),
    );
  }

  /// Categorize error for appropriate handling
  static ErrorCategory categorizeError(dynamic error) {
    if (ErrorMapper.isRecoverable(error)) {
      return ErrorCategory.recoverable;
    }

    // Check for fatal errors
    if (error.toString().contains('permission-denied') ||
        error.toString().contains('user-disabled')) {
      return ErrorCategory.fatal;
    }

    return ErrorCategory.informational;
  }

  static Widget errorWidget(String error) {
    final l = AppLocalizations(ui.PlatformDispatcher.instance.locale.languageCode);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Builder(
                  builder: (context) => Icon(
                    Icons.error_outline,
                    color: Theme.of(context).colorScheme.error,
                    size: 64,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l.somethingWentWrong,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                if (kDebugMode)
                  Container(
                    constraints: const BoxConstraints(maxHeight: 200),
                    child: SingleChildScrollView(
                      child: Text(
                        error,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                // The button used to say "Try again" and do nothing. It now
                // leaves the broken screen for home, through the GoRouter
                // above this widget. `GoRouter.maybeOf` rather than
                // `clowdGo`: importing router.dart here would close an import
                // loop (router -> role selection -> this file), and
                // `clowdRouter` is `late`. When the build error sits above the
                // router (in MaterialApp.builder's own wrappers) there is
                // nowhere to go, and the button is not drawn at all.
                Builder(
                  builder: (context) {
                    final router = GoRouter.maybeOf(context);
                    if (router == null) return const SizedBox.shrink();
                    return ElevatedButton(
                      onPressed: () {
                        try {
                          router.go('/');
                        } catch (e, s) {
                          AppLogger.error(
                            'Crash screen: go home failed',
                            e,
                            s,
                          );
                        }
                      },
                      child: Text(l.posMenuGoHome),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
