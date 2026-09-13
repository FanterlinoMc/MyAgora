// DEAD CODE — NOT ON THE LIVE RANKING PATH. Do not source ranking behaviour
// from this file.
//
// This is the Firestore-era ranking writer. It has no instantiations anywhere
// in `lib/` (the `TopRanksWriter` mention in `app_config.dart` is a stale
// comment, not a usage). The live writer of `top_ranks` is server-side:
//
//     supabase/migrations/20260912_refresh_top_ranks.sql
//
// `public.refresh_top_ranks()`, run by pg_cron every 15 minutes. Its Supabase
// client successor, `supabase_top_ranks_writer.dart`, is retired too
// (2026-09-14) and nothing starts it. This file calls the same Dart scorer
// (`RealtimeRankingService.calculateRankingScore`), but the surrounding data
// flow, field names and collection are Firestore and no longer reflect
// production.
//
// Its dependency `TopStoresRepository` is dead for the same reason.
//
// Kept for reference during the Firestore -> Supabase migration. Delete once
// the migration is confirmed complete.

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/logger_service.dart';
import '../ui/reviews/realtime_ranking_service.dart';
import '../ui/reviews/top_stores_repository.dart';

/// In-app ranking writer that listens to review changes and updates `top_ranks`.
///
/// Notes:
/// - This runs inside the app process. For single-authority behavior in
///   production, run this from a single host (background process or server).
class TopRanksWriter {
  /// Batch update: Add store name and photo URL to all top_ranks documents.
  Future<void> enrichTopRanksWithStoreInfo() async {
    final topRanksColl = _firestore.collection('top_ranks');
    final snap = await topRanksColl.get();
    int updated = 0;
    int staged = 0;
    var batch = _firestore.batch();
    for (final doc in snap.docs) {
      final data = doc.data();
      final storeId = data['storeId']?.toString();
      if (storeId == null || storeId.isEmpty) continue;

      // Try both collections (some projects use 'Stores' capitalized)
      DocumentSnapshot<Map<String, dynamic>>? storeSnap;
      try {
        final refA = _firestore.collection('Stores').doc(storeId);
        final sA = await refA.get();
        if (sA.exists) storeSnap = sA;
      } catch (_) {}
      if (storeSnap == null) {
        try {
          final refB = _firestore.collection('stores').doc(storeId);
          final sB = await refB.get();
          if (sB.exists) storeSnap = sB;
        } catch (_) {}
      }
      if (storeSnap == null || !storeSnap.exists) continue;

      final store = storeSnap.data() ?? {};
      final storeName =
          (store['businessName'] ?? store['storeName'] ?? store['name'] ?? '')
              .toString();
      final photoUrl =
          (store['photoUrl'] ?? store['profilePhoto'] ?? store['logo'] ?? '')
              .toString();
      final updates = <String, dynamic>{
        'storeName': storeName,
        'businessName': storeName,
        'photoUrl': photoUrl,
      };
      batch.set(doc.reference, updates, SetOptions(merge: true));
      updated++;
      staged++;
      // Commit periodically to respect Firestore batch limits
      if (staged >= 450) {
        await batch.commit();
        AppLogger.i('TopRanksWriter: committed 450 updates');
        batch = _firestore.batch();
        staged = 0;
      }
    }
    if (staged > 0) {
      await batch.commit();
    }
    AppLogger.i(
        'TopRanksWriter: enriched $updated top_ranks docs with storeName and photoUrl');
  }

  final FirebaseFirestore _firestore;
  final TopStoresRepository _repo;
  final Duration _debounceDuration;
  final Duration _rankAssignInterval;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _reviewSub;
  final Map<String, Timer> _debounceTimers = {};
  Timer? _rankAssignTimer;

  TopRanksWriter({
    FirebaseFirestore? firestore,
    TopStoresRepository? repo,
    Duration? debounceDuration,
    Duration? rankAssignInterval,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _repo = repo ?? TopStoresRepository(),
        _debounceDuration = debounceDuration ?? const Duration(seconds: 2),
        _rankAssignInterval = rankAssignInterval ?? const Duration(minutes: 5);

  /// Start listening to review changes and periodic rank assignment
  void start() {
    // Use a collectionGroup listener to capture all reviews across stores.
    _reviewSub = _firestore.collectionGroup('Reviews').snapshots().listen(
      (snap) {
        for (final change in snap.docChanges) {
          try {
            final docRef = change.doc.reference;
            final parent = docRef.parent.parent; // reviews subcollection parent
            final storeId = parent?.id;
            if (storeId == null) continue;

            // debounce per-store updates to collapse rapid bursts
            _debounceTimers[storeId]?.cancel();
            _debounceTimers[storeId] = Timer(_debounceDuration, () {
              _recalculateStore(storeId);
              _debounceTimers.remove(storeId);
            });
          } catch (_) {}
        }
      },
      onError: (e) {
        AppLogger.e('TopRanksWriter: review listener error', e);
      },
    );

    // Run a one-time migration to move any existing `All`/null/empty category docs
    // into their proper categories (if possible) and remove stale docs.
    _migrateProblematicCategories();

    // Periodically assign ranks per category to maintain integer `rank` fields
    _rankAssignTimer = Timer.periodic(_rankAssignInterval, (_) async {
      try {
        await _assignRanksForAllCategories();
      } catch (e, st) {
        AppLogger.e('TopRanksWriter: periodic rank assignment failed', e, st);
      }
    });
  }

  /// Stop all listeners/timers
  void stop() {
    _reviewSub?.cancel();
    for (final t in _debounceTimers.values) t.cancel();
    _debounceTimers.clear();
    _rankAssignTimer?.cancel();
  }

  Future<void> _recalculateStore(String storeId) async {
    try {
      // Resolve store document reference (try 'Stores' then 'stores')
      DocumentReference<Map<String, dynamic>> storeRef =
          _firestore.collection('Stores').doc(storeId);
      DocumentSnapshot<Map<String, dynamic>> storeSnap;
      try {
        storeSnap = await storeRef.get();
        if (!storeSnap.exists) {
          storeRef = _firestore.collection('stores').doc(storeId);
          storeSnap = await storeRef.get();
        }
      } catch (_) {
        storeRef = _firestore.collection('stores').doc(storeId);
        storeSnap = await storeRef.get();
      }

      final storeData = storeSnap.exists ? storeSnap.data() ?? {} : {};
      final storeName = (storeData['storeName'] ??
              storeData['businessName'] ??
              storeData['name'] ??
              '')
          .toString();
      final storePhoto = (storeData['photoUrl'] ??
              storeData['profilePhoto'] ??
              storeData['logo'] ??
              '')
          .toString();

      // Determine categories: support multiple fields and lists
      final categories = _extractCategoriesFromStore(storeData);
      // If we couldn't find any category, try the 'Uncategorized' field or
      // fall back to a single 'Uncategorized' entry to ensure an Iterable.
      List<String> finalCategories;
      if (categories.isNotEmpty) {
        finalCategories = categories;
      } else {
        finalCategories = <String>[];
        final unc = storeData['categories'];
        if (unc is String && unc.trim().isNotEmpty) {
          finalCategories.add(unc.trim());
        } else if (unc is Iterable) {
          for (final e in unc) {
            if (e is String && e.trim().isNotEmpty)
              finalCategories.add(e.trim());
          }
        }
        if (finalCategories.isEmpty) {
          finalCategories = ['categories'];
        }
      }

      // Use existing repository helper to fetch aggregated review stats
      final statsResult =
          await _repo.fetchStoreReviewsAndStatsForDisplay(storeId);
      final stats = statsResult['stats'] as Map<String, dynamic>?;

      final int reviewCount = stats?['reviewCount'] as int? ?? 0;
      final double averageRating =
          (stats?['averageRating'] as num?)?.toDouble() ?? 0.0;
      final int helpfulCount = stats?['helpfulReactions'] as int? ?? 0;
      final int reviewsLast30Days =
          _countReviewsLastNDays(statsResult['reviews'] as List<dynamic>?, 30);

      final newScore = RealtimeRankingService.calculateRankingScore(
        averageRating: averageRating,
        reviewCount: reviewCount,
        helpfulCount: helpfulCount,
        reviewsLast30Days: reviewsLast30Days,
      );

      // Write per-category ranking info into the store document under `topRanks` map
      final seenKeys = <String>{};
      final Map<String, dynamic> updates = {};
      for (final category in finalCategories) {
        final key = category.toString().trim();
        if (key.isEmpty) continue;
        seenKeys.add(key);

        final payload = <String, dynamic>{
          'category': category,
          'storeCategory': category,
          'rankingScore': newScore,
          'averageRating': averageRating,
          'reviewCount': reviewCount,
          'helpfulCount': helpfulCount,
          'reviewsLast30Days': reviewsLast30Days,
          'updatedAt': Timestamp.now(),
        };

        updates['topRanks.$key'] = payload;
        AppLogger.i(
            'TopRanksWriter: prepared topRanks entry for $storeId/$key', {
          'score': newScore.toStringAsFixed(3),
          'storeId': storeId,
          'category': category,
        });
      }

      // NOTE: We no longer persist `topRanks` into the store document.
      // The authoritative per-category entries are stored in the
      // top_ranks collection (upserted below). Keep `updates` for
      // backward-compatibility if needed, but do not write them.

      // Also write per-category entries into a separate `top_ranks` collection
      // using a deterministic doc ID of `<storeId>_<slug>` so they can be
      // queried and cleaned up later.
      try {
        final topRanksColl = _firestore.collection('top_ranks');
        final now = Timestamp.now();

        for (final category in finalCategories) {
          final key = category.toString().trim();
          if (key.isEmpty) continue;

          final slug = _slugify(key);
          final docId = '${storeId}_$slug';

          final docPayload = <String, dynamic>{
            'storeId': storeId,
            'category': category,
            'storeCategory': category,
            'storeName': storeName,
            'businessName': storeName,
            'photoUrl': storePhoto,
            'rankingScore': newScore,
            'averageRating': averageRating,
            'reviewCount': reviewCount,
            'helpfulCount': helpfulCount,
            'reviewsLast30Days': reviewsLast30Days,
            'updatedAt': now,
          };

          try {
            await topRanksColl
                .doc(docId)
                .set(docPayload, SetOptions(merge: true));
          } catch (e) {
            AppLogger.e('TopRanksWriter: failed to upsert top_ranks/$docId', e);
          }
        }

        // Clean up any legacy/leftover top_ranks docs for this store that
        // are not present in seenKeys.
        try {
          final existing =
              await topRanksColl.where('storeId', isEqualTo: storeId).get();
          for (final d in existing.docs) {
            final dcat = (d.data()['category'] ?? '')?.toString();
            if (dcat == null) continue;
            if (!seenKeys.contains(dcat)) {
              try {
                await d.reference.delete();
                AppLogger.i('TopRanksWriter: deleted stale top_ranks/${d.id}');
              } catch (e) {
                AppLogger.w('TopRanksWriter: failed deleting top_ranks/${d.id}',
                    {'error': e.toString()});
              }
            }
          }
        } catch (e) {
          AppLogger.w(
              'TopRanksWriter: failed cleaning up top_ranks for $storeId',
              {'error': e.toString()});
        }
      } catch (e, st) {
        AppLogger.e(
            'TopRanksWriter: error writing to top_ranks collection', e, st);
      }

      // Remove the `topRanks` map from the store document entirely to
      // avoid duplicated state. This converts stores to reference the
      // `top_ranks` collection as the authoritative source.
      try {
        if (storeData['topRanks'] != null) {
          await storeRef.update({'topRanks': FieldValue.delete()});
          AppLogger.i(
              'TopRanksWriter: removed `topRanks` field from store $storeId');
        }
      } catch (e) {
        AppLogger.w(
            'TopRanksWriter: failed removing topRanks field for $storeId',
            {'error': e.toString()});
      }
    } catch (e, st) {
      AppLogger.e(
          'TopRanksWriter: failed to recalculate store $storeId', e, st);
    }
  }

  /// Extracts a list of category labels from a store document.
  List<String> _extractCategoriesFromStore(Map<dynamic, dynamic> storeData) {
    final out = <String>[];

    void addIfString(dynamic v) {
      if (v == null) return;
      if (v is String && v.trim().isNotEmpty) out.add(v.trim());
    }

    void addList(dynamic v) {
      if (v == null) return;
      if (v is Iterable) {
        for (final e in v) {
          if (e is String && e.trim().isNotEmpty) out.add(e.trim());
        }
      }
    }

    addIfString(storeData['storeCategory']);
    addIfString(storeData['primaryCategory']);
    addIfString(storeData['category']);
    addIfString(storeData['businessCategory']);
    addList(storeData['categories']);
    addList(storeData['storeCategories']);

    // Deduplicate while preserving order
    final seen = <String>{};
    final result = <String>[];
    for (final c in out) {
      if (!seen.contains(c)) {
        seen.add(c);
        result.add(c);
      }
    }
    return result;
  }

  /// Simple slugifier for category keys to create deterministic doc IDs.
  String _slugify(String input) {
    var s = input.toLowerCase().trim();
    // Replace any non-alphanumeric characters with underscore
    s = s.replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    // Collapse multiple underscores
    s = s.replaceAll(RegExp(r'_+'), '_');
    // Trim leading/trailing underscores
    s = s.replaceAll(RegExp(r'^_+|_+$'), '');
    if (s.isEmpty) return 'cat';
    return s;
  }

  /// Migrate any existing `All`, null, or empty category docs by recalculating
  /// their stores and removing stale docs after recreation in proper categories.
  Future<void> _migrateProblematicCategories() async {
    try {
      // Migrate any `topRanks` nested inside store documents into the
      // `top_ranks` collection, then remove the `topRanks` field from stores.
      final collNames = ['Stores', 'stores'];
      final topRanksColl = _firestore.collection('top_ranks');

      for (final coll in collNames) {
        final snap = await _firestore.collection(coll).get();
        for (final doc in snap.docs) {
          try {
            final data = doc.data();
            final storeId = doc.id;
            final map = data['topRanks'] as Map<String, dynamic>?;
            if (map == null || map.isEmpty) continue;

            for (final entryKey in map.keys) {
              try {
                final payload = Map<String, dynamic>.from(map[entryKey] as Map);
                final category = (payload['category'] ??
                        payload['storeCategory'] ??
                        entryKey)
                    .toString();
                final slug = _slugify(category);
                final docId = '${storeId}_$slug';
                final docPayload = <String, dynamic>{
                  'storeId': storeId,
                  'category': category,
                  'storeCategory': category,
                  'storeName': (payload['storeName'] ??
                          payload['businessName'] ??
                          data['businessName'] ??
                          data['storeName'])
                      ?.toString(),
                  'businessName': (payload['businessName'] ??
                          payload['storeName'] ??
                          data['businessName'] ??
                          data['storeName'])
                      ?.toString(),
                  'photoUrl': (payload['photoUrl'] ??
                          data['photoUrl'] ??
                          data['profilePhoto'] ??
                          data['logo'])
                      ?.toString(),
                  'rankingScore': payload['rankingScore'],
                  'averageRating': payload['averageRating'],
                  'reviewCount': payload['reviewCount'],
                  'helpfulCount': payload['helpfulCount'],
                  'reviewsLast30Days': payload['reviewsLast30Days'],
                  'updatedAt': payload['updatedAt'] ?? Timestamp.now(),
                };
                await topRanksColl
                    .doc(docId)
                    .set(docPayload, SetOptions(merge: true));
                AppLogger.i(
                    'TopRanksWriter: migrated stores/$storeId.topRanks.$entryKey -> top_ranks/$docId');
              } catch (e) {
                AppLogger.w(
                    'TopRanksWriter: failed migrating one topRanks entry for store ${doc.id}',
                    {'error': e.toString()});
              }
            }

            // Remove the topRanks field from the store document
            try {
              await doc.reference.update({'topRanks': FieldValue.delete()});
              AppLogger.i(
                  'TopRanksWriter: removed topRanks from $coll/${doc.id}');
            } catch (e) {
              AppLogger.w(
                  'TopRanksWriter: failed deleting topRanks from $coll/${doc.id}',
                  {'error': e.toString()});
            }
          } catch (e, st) {
            AppLogger.e(
                'TopRanksWriter: failed processing store ${doc.id}', e, st);
          }
        }
      }
    } catch (e, st) {
      AppLogger.e(
          'TopRanksWriter: _migrateProblematicCategories failed', e, st);
    }
  }

  /// Public migration helper. When [dryRun] is true, the method only
  /// reports how many legacy `top_ranks` documents exist and how many
  /// per-store/per-category would be migrated. When [dryRun] is false,
  /// the migration is performed and legacy docs are removed when
  /// [deleteAfter] is true.
  Future<Map<String, dynamic>> migrateLegacyTopRanks({
    bool dryRun = true,
    bool deleteAfter = false,
  }) async {
    final result = <String, dynamic>{
      'totalDocs': 0,
      'byStore': <String, int>{},
      'byCategory': <String, int>{},
    };

    try {
      // Scan store documents for embedded `topRanks` maps and report how
      // many per-store/per-category entries would be migrated into the
      // `top_ranks` collection. When not in dryRun, perform the migration
      // (create per-category docs) and optionally remove the in-store map
      // when `deleteAfter` is true.
      final collNames = ['Stores', 'stores'];
      final topRanksColl = _firestore.collection('top_ranks');
      int total = 0;

      for (final coll in collNames) {
        final snapStores = await _firestore.collection(coll).get();
        for (final d in snapStores.docs) {
          try {
            final data = d.data();
            final storeId = d.id;
            final map = data['topRanks'] as Map<String, dynamic>?;
            if (map == null || map.isEmpty) continue;
            for (final entryKey in map.keys) {
              total += 1;
              final payload = Map<String, dynamic>.from(map[entryKey] as Map);
              final cat =
                  (payload['category'] ?? payload['storeCategory'] ?? entryKey)
                      .toString();
              final key = cat.trim();

              final byStore = result['byStore'] as Map<String, int>;
              byStore[storeId] = (byStore[storeId] ?? 0) + 1;

              final byCat = result['byCategory'] as Map<String, int>;
              byCat[key] = (byCat[key] ?? 0) + 1;

              if (!dryRun) {
                final slug = _slugify(cat);
                final docId = '${storeId}_$slug';
                final docPayload = <String, dynamic>{
                  'storeId': storeId,
                  'category': cat,
                  'storeCategory': cat,
                  'storeName': (payload['storeName'] ??
                          payload['businessName'] ??
                          data['businessName'] ??
                          data['storeName'])
                      ?.toString(),
                  'businessName': (payload['businessName'] ??
                          payload['storeName'] ??
                          data['businessName'] ??
                          data['storeName'])
                      ?.toString(),
                  'photoUrl': (payload['photoUrl'] ??
                          data['photoUrl'] ??
                          data['profilePhoto'] ??
                          data['logo'])
                      ?.toString(),
                  'rankingScore': payload['rankingScore'],
                  'averageRating': payload['averageRating'],
                  'reviewCount': payload['reviewCount'],
                  'helpfulCount': payload['helpfulCount'],
                  'reviewsLast30Days': payload['reviewsLast30Days'],
                  'updatedAt': payload['updatedAt'] ?? Timestamp.now(),
                };
                try {
                  await topRanksColl
                      .doc(docId)
                      .set(docPayload, SetOptions(merge: true));
                } catch (e) {
                  AppLogger.w(
                      'TopRanksWriter: failed migrating embedded topRanks for $storeId/$key',
                      {'error': e.toString()});
                }
              }
            }

            if (!dryRun && deleteAfter && (map.isNotEmpty)) {
              try {
                await d.reference.update({'topRanks': FieldValue.delete()});
              } catch (e) {
                AppLogger.w(
                    'TopRanksWriter: failed deleting topRanks from $coll/${d.id}',
                    {'error': e.toString()});
              }
            }
          } catch (e, st) {
            AppLogger.e('TopRanksWriter: failed checking store ${d.id}', e, st);
          }
        }
      }

      result['totalDocs'] = total;
      AppLogger.i(
          'TopRanksWriter: dryRun=$dryRun, total embedded topRanks=$total');
      AppLogger.i('TopRanksWriter: counts by store', result['byStore']);
      AppLogger.i('TopRanksWriter: counts by category', result['byCategory']);

      return result;
    } catch (e, st) {
      AppLogger.e('TopRanksWriter: migrateLegacyTopRanks failed', e, st);
      return result;
    }
  }

  int _countReviewsLastNDays(List<dynamic>? reviews, int days) {
    if (reviews == null) return 0;
    final cutoff = DateTime.now().subtract(Duration(days: days));
    int c = 0;
    for (final r in reviews) {
      try {
        final created = r['createdAt'];
        DateTime createdAt;
        if (created is Timestamp)
          createdAt = created.toDate();
        else if (created is DateTime)
          createdAt = created;
        else
          createdAt =
              DateTime.tryParse(created?.toString() ?? '') ?? DateTime.now();

        if (createdAt.isAfter(cutoff)) c++;
      } catch (_) {}
    }
    return c;
  }

  /// Assign integer ranks for all categories found in top_ranks.
  /// This reads all categories present and performs a batched update per category.
  Future<void> _assignRanksForAllCategories() async {
    try {
      // Read all entries from `top_ranks` collection and assign integer ranks
      // per category (by slug). Ranks are written back into the top_ranks
      // documents so stores do not need to carry `topRanks` maps anymore.
      final perCategory =
          <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
      final snap = await _firestore.collection('top_ranks').get();
      for (final d in snap.docs) {
        final data = d.data();
        final category =
            (data['category'] ?? data['storeCategory'] ?? '').toString();
        final slug = _slugify(category);
        final list = perCategory.putIfAbsent(slug, () => []);
        list.add(d);
      }

      for (final slug in perCategory.keys) {
        final list = perCategory[slug]!;
        // Sort by rankingScore desc
        list.sort((a, b) {
          final ra = ((a.data()['rankingScore'] ?? 0.0) as num).toDouble();
          final rb = ((b.data()['rankingScore'] ?? 0.0) as num).toDouble();
          return rb.compareTo(ra);
        });

        // Assign ranks and write back into each top_ranks doc
        for (var i = 0; i < list.length; i++) {
          final docSnap = list[i];
          final newRank = i + 1;
          final prev = (docSnap.data()['rank'] as int?) ?? newRank;
          final updates = <String, dynamic>{
            'rank': newRank,
            'lastRank': prev,
            'rankUpdatedAt': Timestamp.now(),
          };
          try {
            await docSnap.reference.set(updates, SetOptions(merge: true));
          } catch (e, st) {
            AppLogger.e(
                'TopRanksWriter: failed to write rank for ${docSnap.id}',
                e,
                st);
          }
        }
      }
    } catch (e, st) {
      AppLogger.e('TopRanksWriter: _assignRanksForAllCategories error', e, st);
    }
  }

  /// Assign ranks for a single category based on `rankingScore`.
  Future<void> _assignRanksForCategory(String category) async {
    try {
      final key = category.trim();

      // Read all top_ranks entries for this category (case-insensitive match)
      final snap = await _firestore.collection('top_ranks').get();
      final matches = <QueryDocumentSnapshot<Map<String, dynamic>>>[];
      for (final d in snap.docs) {
        final cat = (d.data()['category'] ?? d.data()['storeCategory'] ?? '')
            .toString();
        if (cat.toLowerCase() == key.toLowerCase()) matches.add(d);
      }

      matches.sort((a, b) {
        final ra = ((a.data()['rankingScore'] ?? 0.0) as num).toDouble();
        final rb = ((b.data()['rankingScore'] ?? 0.0) as num).toDouble();
        return rb.compareTo(ra);
      });

      for (var i = 0; i < matches.length; i++) {
        final docSnap = matches[i];
        final newRank = i + 1;
        final prev = (docSnap.data()['rank'] as int?) ?? newRank;
        final updates = <String, dynamic>{
          'rank': newRank,
          'lastRank': prev,
          'rankUpdatedAt': Timestamp.now(),
        };
        try {
          await docSnap.reference.set(updates, SetOptions(merge: true));
        } catch (e, st) {
          AppLogger.e(
              'TopRanksWriter: assign rank failed for ${docSnap.id}', e, st);
        }
      }

      AppLogger.i('TopRanksWriter: assigned ranks for category $category');
    } catch (e, st) {
      AppLogger.e('TopRanksWriter: assign ranks failed for $category', e, st);
    }
  }
}
