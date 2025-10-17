// Fallback (non-web) network status utilities
// Always online; no events

bool get isOnline => true;

Stream<bool> get onConnectivityChanged => const Stream<bool>.empty();
