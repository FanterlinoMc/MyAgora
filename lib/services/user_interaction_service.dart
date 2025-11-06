import 'package:flutter/foundation.dart';

/// Service to track user interaction for web autoplay policy compliance
class UserInteractionService {
  static final UserInteractionService _instance =
      UserInteractionService._internal();
  factory UserInteractionService() => _instance;
  UserInteractionService._internal();

  bool _hasUserInteracted = false;
  final List<VoidCallback> _listeners = [];

  /// Check if user has interacted with the page
  bool get hasUserInteracted => _hasUserInteracted;

  /// Mark that user has interacted
  void markUserInteraction() {
    if (!_hasUserInteracted) {
      _hasUserInteracted = true;
      // Notify all listeners
      for (final listener in _listeners) {
        listener();
      }
    }
  }

  /// Add a listener for user interaction events
  void addListener(VoidCallback listener) {
    _listeners.add(listener);
  }

  /// Remove a listener
  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  /// Reset interaction state (useful for testing)
  void reset() {
    _hasUserInteracted = false;
  }
}
