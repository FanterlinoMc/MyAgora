import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/supabase/supabase_client.dart';

// Lightweight compatibility adapters to mimic Firestore QuerySnapshot/QueryDocumentSnapshot
// This allows legacy UI expecting `QuerySnapshot` and `.docs` to work with
// providers that return plain `List<Map<String, dynamic>>` until full migration.

class FirebaseException implements Exception {
  final String code;
  final String? message;
  FirebaseException({required this.code, this.message});
  @override
  String toString() => 'FirebaseException($code): $message';
}

class DocumentSnapshot<T> {
  final T? _data;
  final String _id;
  final bool _exists;

  DocumentSnapshot([this._id = '', this._data, this._exists = false]);

  T data() => _data as T;
  String get id => _id;
  bool get exists => _exists;
  dynamic operator [](String key) {
    if (_data is Map) {
      return (_data as Map)[key];
    }
    return null;
  }
}

class QueryDocumentSnapshot<T> extends DocumentSnapshot<T> {
  QueryDocumentSnapshot(String id, T data) : super(id, data, true);

  @override
  T data() => _data as T;
}

class QuerySnapshot<T> {
  final List<QueryDocumentSnapshot<T>> docs;
  QuerySnapshot([this.docs = const []]);

  int get length => docs.length;
  bool get isEmpty => docs.isEmpty;
  bool get isNotEmpty => docs.isNotEmpty;
  int get size => docs.length;
  QueryDocumentSnapshot<T> operator [](int index) => docs[index];
}

// Helper to convert List<Map> to adapter
QuerySnapshot<Map<String, dynamic>> toQuerySnapshotAdapter(List<Map<String, dynamic>> list) {
  final docs = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
  for (var i = 0; i < list.length; i++) {
    final map = list[i];
    final id = map['id']?.toString() ?? map['userId']?.toString() ?? i.toString();
    docs.add(QueryDocumentSnapshot<Map<String, dynamic>>(id, map));
  }
  return QuerySnapshot<Map<String, dynamic>>(docs);
}

class FirebaseFirestore {
  static final instance = FirebaseFirestore._();
  final String? _collectionPath;
  final String? _docId;
  final Map<String, dynamic> _filters;

  FirebaseFirestore._([this._collectionPath, this._docId, Map<String, dynamic>? filters])
      : _filters = filters ?? {};

  FirebaseFirestore collection(String path) {
    return FirebaseFirestore._(path, _docId, Map.from(_filters));
  }

  FirebaseFirestore doc(String id) {
    return FirebaseFirestore._(_collectionPath, id, Map.from(_filters));
  }

  FirebaseFirestore where(String field, {dynamic isEqualTo}) {
    final newFilters = Map<String, dynamic>.from(_filters);
    if (isEqualTo != null) newFilters[field] = isEqualTo;
    return FirebaseFirestore._(_collectionPath, _docId, newFilters);
  }

  FirebaseFirestore orderBy(String field, {bool descending = false}) =>
      FirebaseFirestore._(_collectionPath, _docId, Map.from(_filters));

  FirebaseFirestore limit(int count) =>
      FirebaseFirestore._(_collectionPath, _docId, Map.from(_filters));

  Future<QuerySnapshot<Map<String, dynamic>>> get() async {
    final client = Supabase.instance.client;
    if (_collectionPath == null) return QuerySnapshot<Map<String, dynamic>>();

    // Map table names if necessary
    String table = _collectionPath!;
    if (table == 'User') table = 'users'; // Common fallback
    if (table == 'Stores') table = 'stores';
    if (table == 'ChangeUser') table = 'users';

    var query = client.from(table).select();

    _filters.forEach((key, value) {
      query = query.eq(key, value);
    });

    if (_docId != null) {
      query = query.eq('id', _docId!);
    }

    final response = await query;
    final List<Map<String, dynamic>> results =
        List<Map<String, dynamic>>.from(response);

    return toQuerySnapshotAdapter(results);
  }

  // Dummy collectionGroup
  FirebaseFirestore collectionGroup(String path) => collection(path);

  // Add support for .add()
  Future<void> add(Map<String, dynamic> data) async {
    final client = Supabase.instance.client;
    if (_collectionPath == null) return;
    String table = _collectionPath!;
    if (table == 'User') table = 'users';
    if (table == 'Stores') table = 'stores';
    if (table == 'ChangeUser') table = 'users';
    await client.from(table).insert(data);
  }
}

class Timestamp {
  final DateTime _dateTime;
  Timestamp.fromDate(this._dateTime);
  static Timestamp now() => Timestamp.fromDate(DateTime.now());
  DateTime toDate() => _dateTime;

  int compareTo(Timestamp other) => _dateTime.compareTo(other._dateTime);

  @override
  String toString() => _dateTime.toIso8601String();
}
