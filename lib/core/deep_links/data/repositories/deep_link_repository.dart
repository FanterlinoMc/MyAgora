import 'dart:async';

/// Repository interface for deep link operations.
abstract class DeepLinkRepository {
  /// Returns the initial link that started the app (cold start) or null.
  Future<Uri?> getInitialLink();

  /// Stream of incoming links while app is running.
  Stream<Uri> getLinkStream();

  Future<bool> canLaunchUrl(Uri url);
  Future<void> launchUrl(Uri url);
}
