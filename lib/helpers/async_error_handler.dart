import 'dart:async';
import 'dart:developer' as developer;

/// Comprehensive async error handler to prevent microtask issues
class AsyncErrorHandler {
  static final AsyncErrorHandler _instance = AsyncErrorHandler._internal();
  factory AsyncErrorHandler() => _instance;
  AsyncErrorHandler._internal();

  final Set<Timer> _activeTimers = <Timer>{};
  final Set<Completer> _activeCompleters = <Completer>{};
  final Map<String, StreamSubscription> _activeSubscriptions = {};

  /// Safely create and track a periodic timer
  Timer createPeriodicTimer(
    Duration duration,
    void Function(Timer) callback, {
    String? debugName,
  }) {
    final timer = Timer.periodic(duration, (timer) {
      try {
        callback(timer);
      } catch (e) {
        developer.log(
          'Timer error${debugName != null ? ' ($debugName)' : ''}: $e',
          name: 'AsyncErrorHandler',
          level: 800, // Warning level
        );
      }
    });

    _activeTimers.add(timer);
    return timer;
  }

  /// Safely create and track a delayed timer
  Timer createDelayedTimer(
    Duration duration,
    void Function() callback, {
    String? debugName,
  }) {
    final timer = Timer(duration, () {
      try {
        callback();
      } catch (e) {
        developer.log(
          'Delayed timer error${debugName != null ? ' ($debugName)' : ''}: $e',
          name: 'AsyncErrorHandler',
          level: 800,
        );
      }
    });

    _activeTimers.add(timer);
    return timer;
  }

  /// Safely create and track a completer
  Completer<T> createCompleter<T>({String? debugName}) {
    final completer = Completer<T>();
    _activeCompleters.add(completer);
    return completer;
  }

  /// Safely complete a completer
  void completeCompleter<T>(Completer<T> completer, T value,
      {String? debugName}) {
    if (!completer.isCompleted) {
      try {
        completer.complete(value);
      } catch (e) {
        developer.log(
          'Completer completion error${debugName != null ? ' ($debugName)' : ''}: $e',
          name: 'AsyncErrorHandler',
          level: 800,
        );
      }
    }
    _activeCompleters.remove(completer);
  }

  /// Safely complete a completer with error
  void completeCompleterError<T>(Completer<T> completer, Object error,
      {String? debugName}) {
    if (!completer.isCompleted) {
      try {
        completer.completeError(error);
      } catch (e) {
        developer.log(
          'Completer error completion error${debugName != null ? ' ($debugName)' : ''}: $e',
          name: 'AsyncErrorHandler',
          level: 800,
        );
      }
    }
    _activeCompleters.remove(completer);
  }

  /// Safely cancel a timer
  void cancelTimer(Timer? timer, {String? debugName}) {
    if (timer != null) {
      try {
        timer.cancel();
        _activeTimers.remove(timer);
      } catch (e) {
        developer.log(
          'Timer cancellation error${debugName != null ? ' ($debugName)' : ''}: $e',
          name: 'AsyncErrorHandler',
          level: 800,
        );
      }
    }
  }

  /// Safely add a stream subscription
  void addSubscription(String key, StreamSubscription subscription) {
    _activeSubscriptions[key]?.cancel();
    _activeSubscriptions[key] = subscription;
  }

  /// Safely cancel a stream subscription
  void cancelSubscription(String key) {
    final subscription = _activeSubscriptions.remove(key);
    subscription?.cancel();
  }

  /// Safely execute a future with timeout and error handling
  Future<T> safeExecute<T>(
    Future<T> Function() operation, {
    Duration timeout = const Duration(seconds: 30),
    String? debugName,
    T? fallbackValue,
  }) async {
    try {
      return await operation().timeout(
        timeout,
        onTimeout: () {
          developer.log(
            'Operation timeout${debugName != null ? ' ($debugName)' : ''} after ${timeout.inSeconds}s',
            name: 'AsyncErrorHandler',
            level: 900, // Error level
          );
          if (fallbackValue != null) {
            return fallbackValue;
          }
          throw TimeoutException('Operation timed out', timeout);
        },
      );
    } catch (e) {
      developer.log(
        'Operation error${debugName != null ? ' ($debugName)' : ''}: $e',
        name: 'AsyncErrorHandler',
        level: 1000, // Severe level
      );
      if (fallbackValue != null) {
        return fallbackValue;
      }
      rethrow;
    }
  }

  /// Clean up all tracked resources
  void cleanup() {
    // Cancel all timers
    for (final timer in _activeTimers) {
      try {
        timer.cancel();
      } catch (e) {
        developer.log('Error canceling timer: $e', name: 'AsyncErrorHandler');
      }
    }
    _activeTimers.clear();

    // Complete all completers with error
    for (final completer in _activeCompleters) {
      try {
        if (!completer.isCompleted) {
          completer.completeError('Handler cleanup');
        }
      } catch (e) {
        developer.log('Error completing completer: $e',
            name: 'AsyncErrorHandler');
      }
    }
    _activeCompleters.clear();

    // Cancel all subscriptions
    for (final subscription in _activeSubscriptions.values) {
      try {
        subscription.cancel();
      } catch (e) {
        developer.log('Error canceling subscription: $e',
            name: 'AsyncErrorHandler');
      }
    }
    _activeSubscriptions.clear();
  }

  /// Get debug information about tracked resources
  Map<String, dynamic> getDebugInfo() {
    return {
      'activeTimers': _activeTimers.length,
      'activeCompleters': _activeCompleters.length,
      'activeSubscriptions': _activeSubscriptions.length,
    };
  }
}
