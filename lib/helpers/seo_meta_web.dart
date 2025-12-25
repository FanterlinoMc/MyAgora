// Stub implementation for platforms where dart:html is not available
// (e.g., dart2wasm). This file is used when dart.library.html is not available.

// Stub implementations for platforms where DOM APIs are not available
void setTitle(String title) {
  // No-op for platforms without DOM access
}

void setMeta({required String name, required String content}) {
  // No-op for platforms without DOM access
}

void setProperty({required String property, required String content}) {
  // No-op for platforms without DOM access
}

void setCanonical(String url) {
  // No-op for platforms without DOM access
}

void setJsonLd(String id, Map<String, dynamic> data) {
  // No-op for platforms without DOM access
}
