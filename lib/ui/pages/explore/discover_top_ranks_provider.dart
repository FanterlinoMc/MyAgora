// DEAD CODE — NOT ON THE LIVE RANKING PATH.
//
// These providers read the Firestore `top_ranks` collection. Nothing watches
// them: the Explore Top-10 (`components/top_ranks_section.dart`) uses
// `rankingStreamProvider` from `lib/providers/realtime_ranking_providers.dart`,
// which reads Supabase via `rankingRepositoryProvider`.
//
// `topRanksReorderProvider` below is doubly inert and worth understanding
// before anyone revives it: it overwrites `rankingScore` with a positional
// value (`100 - index`), which would replace earned, review-derived scores with
// a hand-sorted order. If manual curation is ever wanted, it needs its own
// field so it cannot silently destroy computed scores.
//
// Kept for reference during the Firestore -> Supabase migration.

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Data state: tracks loading, data, empty, and error conditions.
/// This allows UI to distinguish between "no data yet" and "query returned 0 docs".
enum RankingsLoadState { loading, data, empty, error }

class RankingsState {
  final RankingsLoadState state;
  final List<Map<String, dynamic>> items;
  final Object? error;

  RankingsState({
    required this.state,
    this.items = const [],
    this.error,
  });

  bool get isLoading => state == RankingsLoadState.loading;
  bool get hasData => state == RankingsLoadState.data;
  bool get isEmpty => state == RankingsLoadState.empty;
  bool get isError => state == RankingsLoadState.error;
}

final topRanksWithStoreProvider =
    StreamProvider.family<RankingsState, String?>((ref, category) {
  var query = FirebaseFirestore.instance.collection('top_ranks')
      as Query<Map<String, dynamic>>;
  if (category != null && category.isNotEmpty && category != 'All') {
    query = query.where('category', isEqualTo: category);
  }
  query = query.limit(100); // Fetch more docs to sort client-side

  // Use a transformer to prepend loading state, then emit query results
  final stream = query.snapshots().map((snap) {
    final items = snap.docs.map((doc) {
      final data = doc.data();
      return {
        ...data,
        'id': doc.id,
      };
    }).toList();

    // Sort by rankingScore in descending order (highest first) and take top 10
    items.sort((a, b) {
      final scoreA = (a['rankingScore'] as num?)?.toDouble() ?? 0.0;
      final scoreB = (b['rankingScore'] as num?)?.toDouble() ?? 0.0;
      return scoreB.compareTo(scoreA); // Descending order
    });

    final topItems = items.take(10).toList(growable: false);

    if (topItems.isEmpty) {
      return RankingsState(state: RankingsLoadState.empty);
    }
    return RankingsState(state: RankingsLoadState.data, items: topItems);
  }).handleError((error, stackTrace) {
    return RankingsState(state: RankingsLoadState.error, error: error);
  });

  // Emit a loading state immediately on subscription, then forward stream events.
  return Stream<RankingsState>.multi((controller) {
    controller.add(RankingsState(state: RankingsLoadState.loading));
    final sub = stream.listen(
      (data) => controller.add(data),
      onError: (err, st) => controller
          .add(RankingsState(state: RankingsLoadState.error, error: err)),
      onDone: controller.close,
    );
    controller.onCancel = () => sub.cancel();
  });
});

// Local optimistic state for top_ranks per category. When non-null, UI will
// prefer this over the live stream until the updated snapshots arrive.
class _TopRanksLocalNotifier
    extends StateNotifier<List<Map<String, dynamic>>?> {
  _TopRanksLocalNotifier() : super(null);

  void set(List<Map<String, dynamic>> items) => state = List.from(items);
  void clear() => state = null;

  void reorder(int oldIndex, int newIndex) {
    if (state == null) return;
    final l = List<Map<String, dynamic>>.from(state!);
    final moved = l.removeAt(oldIndex);
    if (newIndex > oldIndex) newIndex -= 1;
    l.insert(newIndex, moved);
    state = l;
  }
}

final topRanksLocalProvider = StateNotifierProvider.family<
    _TopRanksLocalNotifier,
    List<Map<String, dynamic>>?,
    String?>((ref, category) {
  return _TopRanksLocalNotifier();
});

// Reorder handler that applies an optimistic local update then persists
// the new order to Firestore by updating rankingScores. Clears the local override after
// commit so the stream can resume being authoritative.
final topRanksReorderProvider = Provider(
  (ref) => (List<Map<String, dynamic>> items, int oldIndex, int newIndex,
      String? category) async {
    if (oldIndex == newIndex) return;

    final local = ref.read(topRanksLocalProvider(category).notifier);
    // Apply optimistic reorder
    local.set(items);
    local.reorder(oldIndex, newIndex);

    // Persist: Update rankingScores to maintain the new order
    final reordered = ref.read(topRanksLocalProvider(category))!;
    final batch = FirebaseFirestore.instance.batch();
    for (var i = 0; i < reordered.length; i++) {
      final docId = reordered[i]['id'] as String;
      final docRef =
          FirebaseFirestore.instance.collection('top_ranks').doc(docId);
      // Assign rankingScore based on new position (higher position = higher score)
      // Base score of 100 with decrement for each position
      final newScore = (100 - i).toDouble();
      batch.update(docRef, {'rankingScore': newScore});
    }
    try {
      await batch.commit();
    } on FirebaseException {
      // Revert optimistic state on Firestore failure
      local.clear();
      rethrow;
    } catch (e) {
      local.clear();
      rethrow;
    } finally {
      // Schedule clear for successful completion (stream will update soon)
      Future.delayed(const Duration(milliseconds: 300), () {
        local.clear();
      });
    }
  },
);
