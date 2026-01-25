import 'package:cloud_firestore/cloud_firestore.dart';

/// Helpers to normalize Firestore snapshot shapes across platforms (web vs mobile).
List<Map<String, dynamic>> snapshotToMapList(dynamic snap) {
  final List<Map<String, dynamic>> out = [];
  if (snap == null) return out;

  try {
    if (snap is QuerySnapshot) {
      for (final d in snap.docs) {
        final m = d.data();
        if (m is Map<String, dynamic>)
          out.add(m);
        else if (m is Map) out.add(Map<String, dynamic>.from(m));
      }
      return out;
    }

    if (snap is Iterable) {
      for (final item in snap) {
        if (item == null) continue;
        // QueryDocumentSnapshot or DocumentSnapshot
        if (item is QueryDocumentSnapshot || item is DocumentSnapshot) {
          final m = (item as dynamic).data();
          if (m is Map<String, dynamic>)
            out.add(m);
          else if (m is Map) out.add(Map<String, dynamic>.from(m));
        } else if (item is Map<String, dynamic>) {
          out.add(item);
        } else if (item is Map) {
          out.add(Map<String, dynamic>.from(item));
        }
      }
      return out;
    }
  } catch (_) {}

  return out;
}

int snapshotLength(dynamic snap) {
  if (snap == null) return 0;
  try {
    if (snap is QuerySnapshot) return snap.docs.length;
    if (snap is Iterable) return (snap).length;
  } catch (_) {}
  return 0;
}

/// Return a list of underlying document-like items. Preserves
/// QueryDocumentSnapshot/DocumentSnapshot instances when present so callers
/// can access `.id` and `.data()`; otherwise returns Map<String,dynamic>
/// items for plain-list snapshots.
List<dynamic> snapshotToDocsList(dynamic snap) {
  final out = <dynamic>[];
  if (snap == null) return out;
  try {
    if (snap is QuerySnapshot) {
      out.addAll(snap.docs);
      return out;
    }
    if (snap is Iterable) {
      out.addAll(snap);
      return out;
    }
  } catch (_) {}
  return out;
}
