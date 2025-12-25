import 'package:flutter/foundation.dart';

// Conditional import for web platform
// Use browser version when dart:html is available, otherwise use stub
import 'seo_meta_mobile.dart'
    if (dart.library.html) 'seo_meta_web_browser.dart'
    as platform;

class SeoMetaHelper {
  static void setTitle(String title) {
    if (kIsWeb) {
      platform.setTitle(title);
    }
    // For mobile platforms, we don't need to do anything
  }

  static void setMeta({required String name, required String content}) {
    if (kIsWeb) {
      platform.setMeta(name: name, content: content);
    }
    // For mobile platforms, we don't need to do anything
  }

  static void setProperty({required String property, required String content}) {
    if (kIsWeb) {
      platform.setProperty(property: property, content: content);
    }
    // For mobile platforms, we don't need to do anything
  }

  static void setCanonical(String url) {
    if (kIsWeb) {
      platform.setCanonical(url);
    }
    // For mobile platforms, we don't need to do anything
  }

  static void setJsonLd(String id, Map<String, dynamic> data) {
    if (kIsWeb) {
      platform.setJsonLd(id, data);
    }
    // For mobile platforms, we don't need to do anything
  }
}
