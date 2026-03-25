// Web-specific simple network status using browser APIs
import 'dart:async';
import 'package:flutter/foundation.dart';

// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

bool get isOnline {
  if (!kIsWeb) return true;
  return html.window.navigator.onLine ?? true;
}

Stream<bool> get onConnectivityChanged {
  final controller = StreamController<bool>.broadcast();

  if (!kIsWeb) {
    scheduleMicrotask(() => controller.add(true));
    return controller.stream;
  }

  // Emit current status first
  scheduleMicrotask(() => controller.add(isOnline));

  final onlineSub = html.window.onOnline.listen((_) => controller.add(true));
  final offlineSub = html.window.onOffline.listen((_) => controller.add(false));

  controller.onCancel = () {
    onlineSub.cancel();
    offlineSub.cancel();
  };

  return controller.stream;
}
