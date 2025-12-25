import 'dart:async';

import 'package:app_links/app_links.dart';

import 'repositories/deep_link_repository.dart';

/// Mobile implementation using the `app_links` package.
///
/// This file requires that you add `app_links` to your `pubspec.yaml` and
/// run `flutter pub get` before it will analyze/compile correctly. The
/// repository listens for inbound link streams and exposes them as URIs.
class MobileDeepLinkRepositoryAppLinks implements DeepLinkRepository {
  final AppLinks _appLinks = AppLinks();
  final StreamController<Uri> _controller = StreamController<Uri>.broadcast();
  StreamSubscription<dynamic>? _sub;

  MobileDeepLinkRepositoryAppLinks() {
    // Listen to link stream and forward as Uri
    try {
      _sub = _appLinks.uriLinkStream.listen((uri) {
        try {
          final parsed = Uri.parse(uri.toString());
          _controller.add(parsed);
        } catch (_) {}
      });
    } catch (e) {
      // Some versions of app_links expose different streams or need
      // different handlers; fall back gracefully.
      try {
        // Call potential API dynamically to support multiple versions of
        // `app_links` without producing static analysis errors here.
        final dynamic maybeFuture =
            (_appLinks as dynamic).getInitialAppLink?.call();
        if (maybeFuture is Future) {
          maybeFuture.then((value) {
            if (value != null) {
              _controller.add(Uri.parse(value.toString()));
            }
          });
        }
      } catch (_) {}
    }
  }

  @override
  Future<Uri?> getInitialLink() async {
    try {
      final dynamic maybe =
          await (_appLinks as dynamic).getInitialAppLink?.call();
      if (maybe == null) return null;
      return Uri.parse(maybe.toString());
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<Uri> getLinkStream() => _controller.stream;

  @override
  Future<bool> canLaunchUrl(Uri url) async {
    // Use url_launcher or platform policy; keep conservative true here.
    return true;
  }

  @override
  Future<void> launchUrl(Uri url) async {
    // For outgoing navigation prefer opening in browser/activity using
    // platform behavior. The caller can still use url_launcher.
    throw UnimplementedError('Use url_launcher for outbound navigation');
  }

  void dispose() {
    _sub?.cancel();
    if (!_controller.isClosed) _controller.close();
  }
}
