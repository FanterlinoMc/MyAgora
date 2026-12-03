import 'dart:async';

import 'package:url_launcher/url_launcher.dart' as launcher;

import '../../data/repositories/deep_link_repository.dart';

/// Mobile implementation: `url_launcher` for outgoing links, and no
/// inbound stream of its own. Android delivers opened links to GoRouter
/// through Flutter's built-in deep linking (`flutter_deeplinking_enabled`
/// in the manifest), so this repository deliberately reports none.
class MobileDeepLinkRepository implements DeepLinkRepository {
  @override
  Future<Uri?> getInitialLink() async {
    // Flutter routes the cold-start link itself; see the class comment.
    return null;
  }

  @override
  Stream<Uri> getLinkStream() {
    // Warm links also go to GoRouter directly; see the class comment.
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
