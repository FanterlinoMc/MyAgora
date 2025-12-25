import 'dart:async';

import 'deep_link_repository.dart';

/// Non-web stub for the web deep-link repository. This avoids importing
/// `dart:html` (or packages that depend on it) on non-web platforms and
/// provides a conservative fallback.
class WebDeepLinkRepository implements DeepLinkRepository {
  @override
  Future<Uri?> getInitialLink() async => null;

  @override
  Stream<Uri> getLinkStream() => const Stream.empty();

  @override
  Future<bool> canLaunchUrl(Uri url) async => false;

  @override
  Future<void> launchUrl(Uri url) async {
    throw UnimplementedError(
        'Web navigation is not available on this platform');
  }
}
