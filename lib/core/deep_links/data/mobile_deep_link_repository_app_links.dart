import 'dart:async';

// import 'package:app_links/app_links.dart'; // Disabled due to rxdart conflicts

import 'repositories/deep_link_repository.dart';

/// Mobile implementation stub while `app_links` is disabled.
class MobileDeepLinkRepositoryAppLinks implements DeepLinkRepository {
  final StreamController<Uri> _controller = StreamController<Uri>.broadcast();

  MobileDeepLinkRepositoryAppLinks();

  @override
  Future<Uri?> getInitialLink() async {
    return null;
  }

  @override
  Stream<Uri> getLinkStream() => _controller.stream;

  @override
  Future<bool> canLaunchUrl(Uri url) async {
    return false;
  }

  @override
  Future<void> launchUrl(Uri url) async {
    throw UnimplementedError('Use url_launcher for outbound navigation');
  }

  void dispose() {
    if (!_controller.isClosed) _controller.close();
  }
}
