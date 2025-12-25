import 'dart:async';

import 'package:url_launcher/url_launcher.dart' as launcher;

import '../../data/repositories/deep_link_repository.dart';

/// Minimal mobile implementation that uses `url_launcher` for outgoing
/// navigation and provides a conservative inbound-link stream.
///
/// There's also a full `app_links`-backed implementation at
/// `mobile_deep_link_repository_app_links.dart`. To enable it:
/// 1. Add `app_links: ^<latest>` to your `pubspec.yaml` and run
///    `flutter pub get`.
/// 2. Replace usage of `MobileDeepLinkRepository` with the
///    `MobileDeepLinkRepositoryAppLinks` class from the new file, or
///    update `deepLinkRepositorySelector` to prefer it.
class MobileDeepLinkRepository implements DeepLinkRepository {
  @override
  Future<Uri?> getInitialLink() async {
    // Without a dedicated deep-link package we cannot reliably read
    // the cold-start (initial) link on mobile. Returning null means
    // the app will fall back to existing internal navigation.
    return null;
  }

  @override
  Stream<Uri> getLinkStream() {
    // No inbound link stream provided in this minimal implementation.
    return const Stream.empty();
  }

  @override
  Future<bool> canLaunchUrl(Uri url) async {
    return await launcher.canLaunchUrl(url);
  }

  @override
  Future<void> launchUrl(Uri url) async {
    final u = url;
    if (await launcher.canLaunchUrl(u)) {
      await launcher.launchUrl(u);
    } else {
      throw Exception('Could not launch $url');
    }
  }
}
