// Recently viewed stores — the last few storefronts this device opened.
//
// Kept on the device only (SharedPreferences [kRecentlyViewedKey], a list of
// JSON objects, newest first, at most [kRecentlyViewedMax]). Nothing is sent
// to the server. Each entry keeps both ids: the store id (compare picks,
// de-duplication) and the profile id the storefront route is keyed on
// (`profile_direct` takes `stores.owner_id`).
//
// The store page records a visit with [recordStoreViewed]; Discover's
// "Recently viewed" strip and the Compare page's empty state read
// [recentlyViewedProvider].

import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../Models/store.dart';

/// The SharedPreferences key.
const String kRecentlyViewedKey = 'agora_recently_viewed';

/// How many stores are remembered.
const int kRecentlyViewedMax = 8;

class RecentlyViewedStore {
  final String storeId;

  /// What the storefront route is keyed on: `owner_id`, else the store id.
  final String profileId;
  final String name;
  final String photoUrl;

  /// The store's first category as the database spells it.
  final String category;

  const RecentlyViewedStore({
    required this.storeId,
    required this.profileId,
    required this.name,
    required this.photoUrl,
    required this.category,
  });

  factory RecentlyViewedStore.fromStore(StoreModel store) {
    final id = store.id.trim();
    final owner = store.ownerId.trim();
    return RecentlyViewedStore(
      storeId: id,
      profileId: owner.isNotEmpty ? owner : id,
      name: store.businessName.trim(),
      photoUrl: store.photoUrl.trim(),
      category: firstCategoryOf(store.categories),
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': storeId,
        'profile_id': profileId,
        'name': name,
        'photo_url': photoUrl,
        'category': category,
      };

  /// Null for an entry that cannot be opened.
  static RecentlyViewedStore? fromJson(Object? raw) {
    if (raw is! Map) return null;
    String read(String key) => raw[key]?.toString().trim() ?? '';
    final id = read('id');
    final profile = read('profile_id');
    if (id.isEmpty && profile.isEmpty) return null;
    return RecentlyViewedStore(
      storeId: id,
      profileId: profile.isNotEmpty ? profile : id,
      name: read('name'),
      photoUrl: read('photo_url'),
      category: read('category'),
    );
  }

  bool sameAs(RecentlyViewedStore other) =>
      storeId == other.storeId &&
      profileId == other.profileId &&
      name == other.name &&
      photoUrl == other.photoUrl &&
      category == other.category;
}

/// The first of a comma-separated `stores.category` value, trimmed.
String firstCategoryOf(String categories) {
  for (final part in categories.split(',')) {
    final value = part.trim();
    if (value.isNotEmpty) return value;
  }
  return '';
}

class RecentlyViewed extends StateNotifier<List<RecentlyViewedStore>> {
  RecentlyViewed() : super(const <RecentlyViewedStore>[]) {
    _load();
  }

  bool _touched = false;

  Future<void> _load() async {
    final loaded = <RecentlyViewedStore>[];
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final line
          in prefs.getStringList(kRecentlyViewedKey) ?? const <String>[]) {
        try {
          final entry = RecentlyViewedStore.fromJson(jsonDecode(line));
          if (entry != null) loaded.add(entry);
        } catch (_) {
          // One unreadable entry is dropped, not the whole list.
        }
      }
    } catch (_) {
      return;
    }
    if (!mounted) return;
    // A visit recorded before the read finished stays in front.
    state = _clean(<RecentlyViewedStore>[
      if (_touched) ...state,
      ...loaded,
    ]);
    if (_touched) _save();
  }

  static List<RecentlyViewedStore> _clean(
    Iterable<RecentlyViewedStore> entries,
  ) {
    final seen = <String>{};
    final out = <RecentlyViewedStore>[];
    for (final entry in entries) {
      final key = entry.storeId.isNotEmpty ? entry.storeId : entry.profileId;
      if (!seen.add(key)) continue;
      out.add(entry);
      if (out.length >= kRecentlyViewedMax) break;
    }
    return List<RecentlyViewedStore>.unmodifiable(out);
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        kRecentlyViewedKey,
        state.map((e) => jsonEncode(e.toJson())).toList(),
      );
    } catch (_) {
      // Kept in memory for the session.
    }
  }

  /// Puts [entry] first. A visit to the store already first, unchanged,
  /// writes nothing.
  void record(RecentlyViewedStore entry) {
    if (entry.storeId.isEmpty && entry.profileId.isEmpty) return;
    if (state.isNotEmpty && state.first.sameAs(entry)) return;
    _touched = true;
    state = _clean(<RecentlyViewedStore>[entry, ...state]);
    _save();
  }

  void remove(String storeId) {
    if (!state.any((e) => e.storeId == storeId)) return;
    _touched = true;
    state = List<RecentlyViewedStore>.unmodifiable(
      state.where((e) => e.storeId != storeId).toList(),
    );
    _save();
  }

  void clear() {
    if (state.isEmpty) return;
    _touched = true;
    state = const <RecentlyViewedStore>[];
    _save();
  }
}

/// The remembered stores, newest first. Not autoDispose.
final recentlyViewedProvider =
    StateNotifierProvider<RecentlyViewed, List<RecentlyViewedStore>>(
  (ref) => RecentlyViewed(),
);

/// Records that the shopper opened [store]'s page.
///
/// Safe to call from `build`: the provider is read (not written) here, and
/// the write runs in a microtask, after the frame's build, because Riverpod
/// refuses a provider write during build. A store with no id is ignored.
void recordStoreViewed(WidgetRef ref, StoreModel store) {
  if (store.id.trim().isEmpty && store.ownerId.trim().isEmpty) return;
  final entry = RecentlyViewedStore.fromStore(store);
  final notifier = ref.read(recentlyViewedProvider.notifier);
  scheduleMicrotask(() {
    if (notifier.mounted) notifier.record(entry);
  });
}
