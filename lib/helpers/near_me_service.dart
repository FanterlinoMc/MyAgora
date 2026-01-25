import 'package:cloud_firestore/cloud_firestore.dart';

import 'change_notifiiers.dart';

/// Service helpers for NearMe UI to keep business logic out of widgets.
class NearMeService {
  /// Extract a Map<String, dynamic> from a QueryDocumentSnapshot/DocumentSnapshot or Map.
  static Map<String, dynamic> dataFromDoc(dynamic d) {
    if (d == null) return <String, dynamic>{};
    if (d is QueryDocumentSnapshot || d is DocumentSnapshot) {
      final m = (d as dynamic).data();
      if (m is Map<String, dynamic>) return m;
      if (m is Map) return Map<String, dynamic>.from(m);
      return <String, dynamic>{};
    }
    if (d is Map<String, dynamic>) return d;
    if (d is Map) return Map<String, dynamic>.from(d);
    return <String, dynamic>{};
  }

  /// Extract id from a document-like item
  static String idFromDoc(dynamic d) {
    if (d == null) return '';
    if (d is QueryDocumentSnapshot || d is DocumentSnapshot) {
      return (d as dynamic).id?.toString() ?? '';
    }
    if (d is Map) return (d['id']?.toString() ?? '');
    return '';
  }

  /// Update cache state (business logic) from a document-like item.
  static void updateCacheFromDoc(dynamic ref, dynamic d) {
    try {
      final cache = (ref as dynamic).read(cacheState);
      final data = dataFromDoc(d);
      if (data.containsKey('userId')) {
        cache.chanageRandomString(data['userId']);
      }
      cache.chanageName(data['businessName'] ?? '');
      final lat = (data['latitude'] as num?)?.toDouble();
      final lng = (data['longitude'] as num?)?.toDouble();
      if (lat != null) cache.chanageLat(lat);
      if (lng != null) cache.chanageLng(lng);
      cache.chanageRandomMap(data['categories'] ?? '');
      if (data.containsKey('photoUrl')) cache.chanagePhotoUrl(data['photoUrl']);
      cache.routeSates();
    } catch (_) {
      // swallow errors to avoid UI crash; debug logs handled at callsite if desired
    }
  }
}
