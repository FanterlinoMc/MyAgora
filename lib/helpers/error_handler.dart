import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'app_logger.dart';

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

  static void handleError(dynamic error, StackTrace? stackTrace, {String? context}) {
    AppLogger.error(
      context != null ? '$context: $error' : 'Error: $error',
      error,
      stackTrace,
    );
  }

  static void showErrorSnackBar(BuildContext context, String message) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red[600],
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
        ),
      );
    }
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







