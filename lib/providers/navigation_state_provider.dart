import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tracks navigation state to prevent data loss when returning from child routes
/// This ensures that dashboard state is preserved when navigating back
class NavigationStateNotifier extends StateNotifier<Map<String, dynamic>> {
  NavigationStateNotifier() : super({});

  /// Mark entry to a new route, preserving the previous state
  void pushRoute(String routeName) {
    state = {
      ...state,
      'lastRoute': state['currentRoute'],
      'currentRoute': routeName,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
    };
  }

  /// Pop back to previous route
  void popRoute() {
    final lastRoute = state['lastRoute'] as String?;
    if (lastRoute != null) {
      state = {
        ...state,
        'currentRoute': lastRoute,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      };
    }
  }

  /// Get current route name
  String? getCurrentRoute() => state['currentRoute'] as String?;

  /// Get last route name
  String? getLastRoute() => state['lastRoute'] as String?;

  /// Reset navigation state
  void reset() {
    state = {};
  }
}

/// Provider for navigation state management
final navigationStateProvider =
    StateNotifierProvider<NavigationStateNotifier, Map<String, dynamic>>(
        (ref) => NavigationStateNotifier());

/// Helper to track if we're returning from a nested route
final isReturningFromRouteProvider =
    Provider.family<bool, String>((ref, expectedRoute) {
  final state = ref.watch(navigationStateProvider);
  return state['lastRoute'] == expectedRoute;
});
