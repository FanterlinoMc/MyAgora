// The shopper's compare picks, shared by every screen that offers Compare.
//
// Up to [kCompareMax] stores, from any category, kept on this device under
// SharedPreferences [kCompareIdsKey] so a pick survives leaving the page and
// a restart. Only store ids are kept: names, photos and figures are read
// fresh on the Compare page, so a pick never shows a stale rating.
//
// A pick past the limit is refused ([CompareToggleResult.full]) and the
// caller says so; the oldest pick is never swapped out silently.
//
// Owner: discovery (`docs/engineering/OWNERS`). Widgets that use it live in
// `lib/ui/pages/explore/compare_widgets.dart`.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How many stores can be compared at once.
const int kCompareMax = 3;

/// The SharedPreferences key holding the picked ids, oldest first.
const String kCompareIdsKey = 'agora_compare_ids';

/// What a toggle did.
enum CompareToggleResult { added, removed, full }

class CompareSelection extends StateNotifier<List<String>> {
  CompareSelection() : super(const <String>[]) {
    _load();
  }

  /// Set once the shopper changes the picks, so a slow first read merges
  /// with them instead of overwriting them.
  bool _touched = false;

  Future<void> _load() async {
    List<String> saved;
    try {
      final prefs = await SharedPreferences.getInstance();
      saved = prefs.getStringList(kCompareIdsKey) ?? const <String>[];
    } catch (_) {
      // No storage (private mode, a plugin failure): picks live for the
      // session only.
      return;
    }
    if (!mounted) return;
    final merged = _clean(<String>[
      ...saved,
      if (_touched) ...state,
    ]);
    state = merged;
    if (_touched) _save();
  }

  /// Trimmed, non-empty, de-duplicated, at most [kCompareMax], keeping the
  /// most recent picks when there are more.
  static List<String> _clean(Iterable<String> ids) {
    final seen = <String>{};
    final out = <String>[];
    for (final raw in ids) {
      final id = raw.trim();
      if (id.isEmpty || !seen.add(id)) continue;
      out.add(id);
    }
    if (out.length <= kCompareMax) return List<String>.unmodifiable(out);
    return List<String>.unmodifiable(out.sublist(out.length - kCompareMax));
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(kCompareIdsKey, state);
    } catch (_) {
      // Kept in memory; nothing to tell the shopper.
    }
  }

  bool contains(String storeId) => state.contains(storeId.trim());

  bool get isFull => state.length >= kCompareMax;

  /// Adds or removes [storeId]. Refuses a pick past [kCompareMax].
  CompareToggleResult toggle(String storeId) {
    final id = storeId.trim();
    if (id.isEmpty) return CompareToggleResult.removed;
    if (state.contains(id)) {
      remove(id);
      return CompareToggleResult.removed;
    }
    if (isFull) return CompareToggleResult.full;
    _touched = true;
    state = List<String>.unmodifiable(<String>[...state, id]);
    _save();
    return CompareToggleResult.added;
  }

  /// Adds [storeId] unless it is already picked; false when the picks are
  /// full.
  bool add(String storeId) {
    final id = storeId.trim();
    if (id.isEmpty) return false;
    if (state.contains(id)) return true;
    return toggle(id) == CompareToggleResult.added;
  }

  void remove(String storeId) {
    final id = storeId.trim();
    if (!state.contains(id)) return;
    _touched = true;
    state = List<String>.unmodifiable(
      state.where((value) => value != id).toList(),
    );
    _save();
  }

  void clear() {
    if (state.isEmpty) return;
    _touched = true;
    state = const <String>[];
    _save();
  }
}

/// The picked store ids, oldest first. Not autoDispose: the picks outlive
/// every screen.
final compareSelectionProvider =
    StateNotifierProvider<CompareSelection, List<String>>(
  (ref) => CompareSelection(),
);
