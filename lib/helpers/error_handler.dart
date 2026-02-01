import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_logger.dart';
import 'error_mapper.dart';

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
        // In production, log the error and continue
        AppLogger.error(
          'Flutter Error: ${details.exception}',
          details.exception,
          details.stack,
        );
      }
    };

    // Handle errors that occur outside of the Flutter framework
    PlatformDispatcher.instance.onError = (error, stack) {
      AppLogger.error(
        'Platform Error: $error',
        error,
        stack,
      );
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
    final isRecoverable = ErrorMapper.isRecoverable(error);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red[600],
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 5),
        action: isRecoverable && onRetry != null
            ? SnackBarAction(
                label: 'Retry',
                textColor: Colors.white,
                onPressed: onRetry,
              )
            : null,
      ),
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

    final message = customMessage ?? ErrorMapper.mapFirebaseException(error);
    final isRecoverable = ErrorMapper.isRecoverable(error);
    final suggestion = ErrorMapper.getSuggestedAction(error);

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red[700]),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title ?? 'Error',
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
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.lightbulb_outline,
                        size: 20, color: Colors.blue[700]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        suggestion,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.blue[900],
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
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Error details copied to clipboard'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                icon: const Icon(Icons.copy, size: 16),
                label: const Text('Copy Error Details'),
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
            child: const Text('Close'),
          ),
          if (isRecoverable && onRetry != null)
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onRetry();
              },
              child: const Text('Try Again'),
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
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: Colors.red,
                  size: 64,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Something went wrong',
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
                ElevatedButton(
                  onPressed: () {
                    // Add restart functionality if needed
                  },
                  child: const Text('Try Again'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
