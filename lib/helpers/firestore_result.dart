/// Generic result wrapper for Firestore operations
/// Allows consistent error handling without throwing exceptions
sealed class FirestoreResult<T> {
  const FirestoreResult();
}

/// Successful Firestore operation with data
class Success<T> extends FirestoreResult<T> {
  final T data;
  const Success(this.data);
}

/// Failed Firestore operation with user-friendly error message
class Failure<T> extends FirestoreResult<T> {
  final String message;
  final Exception? exception;
  final StackTrace? stackTrace;
  final bool isRecoverable;

  const Failure({
    required this.message,
    this.exception,
    this.stackTrace,
    this.isRecoverable = true,
  });
}

/// Extension methods for easier pattern matching
extension FirestoreResultExtensions<T> on FirestoreResult<T> {
  /// Execute different callbacks based on result type
  R when<R>({
    required R Function(T data) success,
    required R Function(String message, bool isRecoverable) failure,
  }) {
    return switch (this) {
      Success(data: final data) => success(data),
      Failure(message: final msg, isRecoverable: final recoverable) =>
        failure(msg, recoverable),
    };
  }

  /// Get data or null
  T? get dataOrNull => switch (this) {
        Success(data: final data) => data,
        Failure() => null,
      };

  /// Check if result is successful
  bool get isSuccess => this is Success<T>;

  /// Check if result is failure
  bool get isFailure => this is Failure<T>;

  /// Get error message or null
  String? get errorMessage => switch (this) {
        Success() => null,
        Failure(message: final msg) => msg,
      };
}
