// Conditional import wrapper - selects the browser implementation when
// `dart:html` is available, otherwise falls back to a non-web stub.
// The selected file exposes `WebDeepLinkRepository` which implements
// the `DeepLinkRepository` interface used by the rest of the app.
export 'web_deep_link_repository_stub.dart'
    if (dart.library.html) 'web_deep_link_repository_browser.dart';
