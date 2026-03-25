import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Maps technical exceptions to user-friendly error messages
class ErrorMapper {
  /// Map exception to user-friendly message (handles Firebase and Supabase)
  static String mapFirebaseException(dynamic exception) {
    if (exception is PostgrestException) {
      return _mapSupabaseDbError(exception);
    }

    if (exception is AuthException) {
      return _mapSupabaseAuthError(exception);
    }

    if (exception is FirebaseException) {
      return _mapFirebaseExceptionCode(exception.code, exception.message);
    }

    if (exception is FirebaseAuthException) {
      return _mapAuthException(exception);
    }

    // Network and general errors
    if (exception.toString().contains('network') ||
        exception.toString().contains('SocketException')) {
      return 'Network issue detected. Please check your internet connection and try again.';
    }

    if (exception.toString().contains('timeout') ||
        exception.toString().contains('deadline')) {
      return 'Request timed out. Please try again.';
    }

    // Fallback for unknown errors
    if (kDebugMode) {
      return 'An error occurred: ${exception.toString()}';
    }
    return 'Something went wrong. Please try again later.';
  }

  static String _mapSupabaseDbError(PostgrestException error) {
    // Supabase codes: https://postgrest.org/en/stable/errors.html and Postgres codes
    switch (error.code) {
      case 'PGRST116':
        return "Multiple results found where only one was expected.";
      case 'PGRST205':
        return "Database table or column not found. It might be under maintenance.";
      case '23505': // Unique violation
        return "This item already exists.";
      case '23503': // Foreign key violation
        return "This action cannot be completed because related data depends on it.";
      case '42P01': // Undefined table
        return "Service is under maintenance. Please try again later.";
      default:
        if (kDebugMode) return 'Database Error (${error.code}): ${error.message}';
        return "A database error occurred. Please try again later.";
    }
  }

  static String _mapSupabaseAuthError(AuthException error) {
    switch (error.message) {
      case 'Invalid login credentials':
        return "Incorrect email or password.";
      case 'Email not confirmed':
        return "Please confirm your email address before signing in.";
      default:
        if (kDebugMode) return 'Auth Error: ${error.message}';
        return error.message;
    }
  }

  /// Map Firestore error codes to friendly messages
  static String _mapFirebaseExceptionCode(String code, String? message) {
    switch (code) {
      case 'permission-denied':
        return "You don't have permission to access this resource. Try signing in again.";
      case 'not-found':
        return "This item no longer exists or has been deleted.";
      case 'already-exists':
        return "This item already exists. Please use a different name or ID.";
      case 'unavailable':
        return "Service temporarily unavailable. Please try again in a moment.";
      case 'deadline-exceeded':
        return "Request took too long. Please check your connection and try again.";
      case 'resource-exhausted':
        return "Too many requests. Please wait a moment and try again.";
      case 'failed-precondition':
        return "Cannot complete this action right now. Please try again.";
      case 'aborted':
        return "Operation was cancelled. Please try again.";
      case 'out-of-range':
        return "Invalid input value. Please check your data and try again.";
      case 'unauthenticated':
        return "You need to sign in to continue.";
      case 'invalid-argument':
        return "Invalid data provided. Please check your input and try again.";
      case 'cancelled':
        return "Operation was cancelled.";
      default:
        if (kDebugMode && message != null) {
          return 'Error ($code): $message';
        }
        return "An unexpected error occurred. Please try again.";
    }
  }

  /// Map Firebase Auth exceptions
  static String _mapAuthException(FirebaseAuthException exception) {
    switch (exception.code) {
      case 'user-not-found':
        return "No account found with this email.";
      case 'wrong-password':
        return "Incorrect password. Please try again.";
      case 'email-already-in-use':
        return "This email is already registered. Try signing in instead.";
      case 'weak-password':
        return "Password is too weak. Please use a stronger password.";
      case 'invalid-email':
        return "Invalid email address. Please check and try again.";
      case 'user-disabled':
        return "This account has been disabled. Please contact support.";
      case 'operation-not-allowed':
        return "This sign-in method is not enabled. Please contact support.";
      case 'account-exists-with-different-credential':
        return "An account already exists with this email using a different sign-in method.";
      case 'invalid-credential':
        return "Invalid credentials. Please try signing in again.";
      case 'network-request-failed':
        return "Network error. Please check your internet connection.";
      case 'too-many-requests':
        return "Too many attempts. Please wait a moment and try again.";
      case 'popup-blocked':
        return "Pop-up was blocked by your browser. Please allow pop-ups and try again.";
      case 'popup-closed-by-user':
        return "Sign-in was cancelled. Please try again.";
      default:
        if (kDebugMode) {
          return 'Auth error (${exception.code}): ${exception.message}';
        }
        return "Authentication error. Please try again.";
    }
  }

  /// Determine if an error is recoverable (user can retry)
  static bool isRecoverable(dynamic exception) {
    if (exception is FirebaseException) {
      switch (exception.code) {
        case 'unavailable':
        case 'deadline-exceeded':
        case 'aborted':
        case 'cancelled':
        case 'resource-exhausted':
          return true;
        case 'permission-denied':
        case 'not-found':
        case 'already-exists':
        case 'unauthenticated':
          return false;
        default:
          return true; // Default to recoverable
      }
    }

    // Network errors are recoverable
    if (exception.toString().contains('network') ||
        exception.toString().contains('timeout')) {
      return true;
    }

    return true; // Default to recoverable
  }

  /// Get a suggested action for the user
  static String? getSuggestedAction(dynamic exception) {
    if (exception is FirebaseException) {
      switch (exception.code) {
        case 'permission-denied':
          return "Try signing out and signing back in.";
        case 'unavailable':
        case 'deadline-exceeded':
          return "Please try again in a moment.";
        case 'unauthenticated':
          return "Please sign in to continue.";
        case 'resource-exhausted':
          return "Wait a few moments before trying again.";
        default:
          return null;
      }
    }

    if (exception.toString().contains('network')) {
      return "Check your internet connection.";
    }

    return null;
  }
}
