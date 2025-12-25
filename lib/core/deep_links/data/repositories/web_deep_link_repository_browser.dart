import 'dart:async';
import 'dart:html' as html;

import 'package:flutter/foundation.dart';

import 'deep_link_repository.dart';

/// Browser implementation using the real `dart:html` APIs. This file is
/// only imported when `dart:html` is available (web builds).
class WebDeepLinkRepository implements DeepLinkRepository {
  final StreamController<Uri> _controller = StreamController<Uri>.broadcast();

  WebDeepLinkRepository() {
    try {
      html.window.onPopState.listen((_) => _emitCurrent());
      html.window.onHashChange.listen((_) => _emitCurrent());
    } catch (_) {}
  }

  void _emitCurrent() {
    try {
      final uri = Uri.base;
      _controller.add(uri);
    } catch (_) {}
  }

  @override
  Future<Uri?> getInitialLink() async {
    if (!kIsWeb) return null;
    final uri = Uri.base;
    if (uri.path != '/' || uri.hasQuery) return uri;
    return null;
  }

  @override
  Stream<Uri> getLinkStream() => _controller.stream;

  @override
  Future<bool> canLaunchUrl(Uri url) async => true;

  @override
  Future<void> launchUrl(Uri url) async {
    try {
      html.window.history.pushState({}, '', url.toString());
      _emitCurrent();
    } catch (e) {
      try {
        html.window.location.assign(url.toString());
      } catch (_) {
        rethrow;
      }
    }
  }

  void dispose() {
    if (!_controller.isClosed) _controller.close();
  }
}
