import 'change_notifiiers.dart';
import '../Models/store.dart';

/// Service helpers for NearMe UI to keep business logic out of widgets.
class NearMeService {
  /// Extract a `Map<String, dynamic>` from a supported store/document value.
  static Map<String, dynamic> dataFromDoc(dynamic d) {
    if (d == null) return <String, dynamic>{};
    if (d is StoreModel) return d.toMap();
    if (d is Map<String, dynamic>) return d;
    if (d is Map) return Map<String, dynamic>.from(d);
    return <String, dynamic>{};
  }

  /// Extract id from a document-like item
  static String idFromDoc(dynamic d) {
    if (d == null) return '';
    if (d is StoreModel) return d.id;
    if (d is Map)
      return (d['id']?.toString() ?? d['order_id']?.toString() ?? '');
    return '';
  }

  /// Update cache state (business logic) from a document-like item.
  static void updateCacheFromDoc(dynamic ref, dynamic d) {
    try {
      final cache = (ref as dynamic).read(cacheState);
      final data = dataFromDoc(d);
      // Prefer the Supabase UUID field 'owner_id'; fall back to legacy 'userId'
      final ownerId =
          data['owner_id']?.toString() ?? data['userId']?.toString() ?? '';
      if (ownerId.isNotEmpty) {
        cache.chanageRandomString(ownerId);
      }
      cache.chanageName(data['businessName'] ?? data['business_name'] ?? '');
      final lat = (data['latitude'] as num?)?.toDouble();
      final lng = (data['longitude'] as num?)?.toDouble();
      if (lat != null) cache.chanageLat(lat);
      if (lng != null) cache.chanageLng(lng);
      cache.chanageRandomMap(data['categories'] ?? data['category'] ?? '');
      if (data.containsKey('photoUrl') || data.containsKey('photo_url')) {
        cache.chanagePhotoUrl(data['photoUrl'] ?? data['photo_url']);
      }
      cache.routeSates();
    } catch (_) {
      // swallow errors to avoid UI crash; debug logs handled at callsite if desired
    }
  }
}
