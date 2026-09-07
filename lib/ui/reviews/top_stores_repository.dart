import 'dart:async';
import 'dart:math';

import 'package:myagoraz/compat/firestore_adapter.dart';

/// DEAD CODE — only referenced by the equally dead `TopRanksWriter`
/// (`lib/services/top_ranks_writer.dart`). Reads Firestore; the live ranking
/// path is Supabase.
///
/// Note for anyone reviving the weekly-movers feature: the chain here is closed
/// and can never produce results as written.
///
///   `recomputeAll()` iterates `_cache.keys`
///     -> `_cache` is only populated by `fetchTopStores()`
///       -> `fetchTopStores()` has no external callers
///         -> so the cache is always empty
///           -> `_maybeRecordSnapshot()` never runs
///             -> no documents in `ranking_snapshots`
///               -> `computeWeeklyMovers()` always returns []
///
/// Fixing this on Firestore would be wasted work. Week-over-week movers needs
/// to be built on the Supabase `top_ranks` table, with snapshots written by a
/// scheduled server-side job rather than by clients.
class TopStoresRepository {
  final FirebaseFirestore _firestore;

  TopStoresRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance {
    // Start periodic recompute in-memory cache every 6 hours
    _startPeriodicRecompute();
  }

  final Map<String, _CacheEntry> _cache = {};

  // Fetch top stores for a given category (client-side filtering/fallback-safe)
  Future<List<Map<String, dynamic>>> fetchTopStores(String category,
      {int limit = 10,
      double? latitude,
      double? longitude,
      double? radiusKm}) async {
    final now = DateTime.now();
    final cacheEntry = _cache[category];
    if (cacheEntry != null &&
        now.difference(cacheEntry.timestamp).inHours < 6) {
      return cacheEntry.items;
    }

    // Read stores collection (use conservative query where possible)
    final snapshot = await _firestore.collection('stores').get();
    final docs = snapshot.docs;

    final cutoff90 = DateTime.now().subtract(const Duration(days: 90));

    final filtered = <Map<String, dynamic>>[];

    for (final d in docs) {
      final data = d.data();

      // Basic eligibility checks using common field names; fallbacks if fields missing
      final dynamic rc = data['reviewCount'] ?? data['reviewsCount'] ?? 0;
      final int reviewCount =
          rc is num ? rc.toInt() : int.tryParse(rc?.toString() ?? '') ?? 0;

      final dynamic vp =
          data['verifiedPurchaseCount'] ?? data['verifiedPurchases'] ?? 0;
      final int verifiedPurchaseCount =
          vp is num ? vp.toInt() : int.tryParse(vp?.toString() ?? '') ?? 0;

      final fraudFlag =
          (data['fraudFlag'] ?? data['hasFraud'] ?? false) == true;
      final recentSpikePenalty =
          (data['recentSpikePenalty'] ?? data['spikePenalty'] ?? false) == true;

      final lastActiveRaw = data['lastActive'];
      DateTime? lastActive;
      if (lastActiveRaw is Timestamp) {
        lastActive = lastActiveRaw.toDate();
      } else if (lastActiveRaw is DateTime) {
        lastActive = lastActiveRaw;
      } else if (data['updatedAt'] is Timestamp) {
        lastActive = (data['updatedAt'] as Timestamp).toDate();
      }

      // eligibility
      if (reviewCount < 5) continue;
      if (verifiedPurchaseCount < 2) continue;
      if (fraudFlag) continue;
      if (recentSpikePenalty) continue;
      if (lastActive == null) continue;
      if (lastActive.isBefore(cutoff90)) continue;

      // Category filter
      if (category != 'All') {
        final primary = data['storeCategory'] ?? data['primaryCategory'] ?? '';
        final categories = List.from(data['categories'] ?? []);
        final isIn = (primary == category) || categories.contains(category);
        if (!isIn) continue;
      }

      // trustScore must exist; if missing, try other fallbacks; skip if not present
      final trustScore =
          (data['trustScore'] ?? data['finalScore'] ?? data['score'] ?? 0.0);
      double parsedTrust = 0.0;
      try {
        parsedTrust = (trustScore is num)
            ? trustScore.toDouble()
            : double.parse(trustScore.toString());
      } catch (_) {
        parsedTrust = 0.0;
      }

      // ensure rating is present and coerced to double for UI
      final rawRating = data['rating'] ?? data['storeRating'] ?? 0.0;
      double parsedRating = 0.0;
      try {
        parsedRating = (rawRating is num)
            ? rawRating.toDouble()
            : double.parse(rawRating.toString());
      } catch (_) {
        parsedRating = 0.0;
      }

      // attach useful display fields
      final storeMap = Map<String, dynamic>.from(data);
      storeMap['id'] = d.id;
      storeMap['trustScore'] = parsedTrust;
      storeMap['rating'] = parsedRating;
      storeMap['storeRating'] = parsedRating;
      storeMap['reviewCount'] = reviewCount;
      storeMap['verifiedPurchaseCount'] = verifiedPurchaseCount;
      storeMap['lastActive'] = lastActive;

      // If core review fields missing or zero, fetch from Reviews subcollection
      if ((reviewCount == 0) ||
          (verifiedPurchaseCount == 0) ||
          parsedRating == 0.0) {
        try {
          final stats = await _fetchReviewStatsForStore(d.id);
          if (stats != null) {
            storeMap['reviewCount'] =
                stats['reviewCount'] ?? storeMap['reviewCount'];
            storeMap['verifiedPurchaseCount'] =
                stats['verifiedPurchaseCount'] ??
                    storeMap['verifiedPurchaseCount'];
            storeMap['rating'] = stats['averageRating'] ?? storeMap['rating'];
            storeMap['helpfulReactions'] = stats['helpfulReactions'] ?? 0;
            // update parsedTrust fallback if missing
            if ((storeMap['trustScore'] as double) <= 0.0 &&
                stats['trustScore'] != null) {
              storeMap['trustScore'] = stats['trustScore'];
            }
          }
        } catch (_) {}
      }

      // If location provided, compute distance and optionally filter by radius
      if (latitude != null && longitude != null) {
        final latNum = (data['latitude'] is num)
            ? (data['latitude'] as num).toDouble()
            : (data['lat'] is num)
                ? (data['lat'] as num).toDouble()
                : null;
        final lngNum = (data['longitude'] is num)
            ? (data['longitude'] as num).toDouble()
            : (data['lng'] is num)
                ? (data['lng'] as num).toDouble()
                : null;

        if (latNum != null && lngNum != null) {
          final dist = _haversineDistance(latitude, longitude, latNum, lngNum);
          storeMap['distanceKm'] = dist;
          if (radiusKm != null && dist > radiusKm) {
            // skip stores outside radius
            continue;
          }
        } else {
          // If no coords on store, skip when client requested location filter
          if (radiusKm != null) continue;
        }
      }

      filtered.add(storeMap);
    }

    // Sort by trustScore desc with provided tie-breakers
    filtered.sort((a, b) {
      final ds =
          (b['trustScore'] as double).compareTo(a['trustScore'] as double);
      if (ds != 0) return ds;
      // tie-breaker 1: verified purchase ratio
      final aVerified = (a['verifiedPurchaseCount'] ?? 0) as int;
      final bVerified = (b['verifiedPurchaseCount'] ?? 0) as int;
      final aReviews = (a['reviewCount'] ?? 1) as int;
      final bReviews = (b['reviewCount'] ?? 1) as int;
      final aRatio = aVerified / aReviews;
      final bRatio = bVerified / bReviews;
      final dr = bRatio.compareTo(aRatio);
      if (dr != 0) return dr;
      // tie-breaker 2: helpful reactions
      final aHelp = (a['helpfulReactions'] ?? a['helpfulCount'] ?? 0) as int;
      final bHelp = (b['helpfulReactions'] ?? b['helpfulCount'] ?? 0) as int;
      final dh = bHelp.compareTo(aHelp);
      if (dh != 0) return dh;
      // tie-breaker 3: more recent reviews -> use lastActive
      final aLast = a['lastActive'] as DateTime;
      final bLast = b['lastActive'] as DateTime;
      final dl = bLast.compareTo(aLast);
      if (dl != 0) return dl;
      // final: alphabetical
      final aName = (a['businessName'] ?? a['storeName'] ?? '') as String;
      final bName = (b['businessName'] ?? b['storeName'] ?? '') as String;
      return aName.compareTo(bName);
    });

    final top = filtered.take(limit).toList();

    _cache[category] = _CacheEntry(items: top, timestamp: DateTime.now());
    return top;
  }

  void invalidateCategory(String category) {
    _cache.remove(category);
  }

  // Record a snapshot of current ranking into Firestore for historical comparison
  Future<void> _recordRankingSnapshot(
      String category, List<Map<String, dynamic>> items) async {
    try {
      final ids = items.map((e) => e['id'] as String).toList();
      await _firestore.collection('ranking_snapshots').add({
        'category': category,
        'items': ids,
        'timestamp': Timestamp.now(),
      });
    } catch (_) {}
  }

  // Compute weekly movers by comparing two most recent snapshots for a category
  Future<List<Map<String, dynamic>>> computeWeeklyMovers(String category,
      {int limit = 10}) async {
    try {
      final snaps = await _firestore
          .collection('ranking_snapshots')
          .where('category', isEqualTo: category)
          .orderBy('timestamp', descending: true)
          .limit(2)
          .get();

      if (snaps.docs.length < 2) return [];

      final newest = List<String>.from(snaps.docs[0].data()['items'] ?? []);
      final previous = List<String>.from(snaps.docs[1].data()['items'] ?? []);

      // Build map of previous ranks
      final prevRanks = <String, int>{};
      for (var i = 0; i < previous.length; i++) prevRanks[previous[i]] = i + 1;

      final movers = <Map<String, dynamic>>[];
      for (var i = 0; i < newest.length && i < limit; i++) {
        final id = newest[i];
        final currentRank = i + 1;
        final previousRank = prevRanks[id];
        final delta = (previousRank != null)
            ? (previousRank - currentRank)
            : currentRank * -1;
        movers.add({
          'id': id,
          'previousRank': previousRank,
          'currentRank': currentRank,
          'delta': delta,
        });
      }

      return movers;
    } catch (_) {
      return [];
    }
  }

  // Haversine distance (kilometers)
  double _haversineDistance(
      double lat1, double lon1, double lat2, double lon2) {
    const earthRadiusKm = 6371.0;
    double dLat = _deg2rad(lat2 - lat1);
    double dLon = _deg2rad(lon2 - lon1);
    final a = (sin(dLat / 2) * sin(dLat / 2)) +
        cos(_deg2rad(lat1)) *
            cos(_deg2rad(lat2)) *
            (sin(dLon / 2) * sin(dLon / 2));
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadiusKm * c;
  }

  double _deg2rad(double deg) => deg * (pi / 180.0);

  // Fetch aggregated review stats for a store from Reviews subcollection
  Future<Map<String, dynamic>?> _fetchReviewStatsForStore(
      String storeId) async {
    try {
      final snap = await _firestore
          .collection('Reviews')
          .doc(storeId)
          .collection('Reviews')
          .get();

      if (snap.docs.isEmpty) return null;

      int count = 0;
      int verified = 0;
      double totalRating = 0.0;
      int helpfulReactions = 0;
      DateTime? newest;
      final cutoff24 = DateTime.now().subtract(const Duration(hours: 24));

      for (final d in snap.docs) {
        final m = d.data();
        final created = m['createdAt'];
        DateTime createdAt;
        if (created is Timestamp)
          createdAt = created.toDate();
        else if (created is DateTime)
          createdAt = created;
        else
          createdAt =
              DateTime.tryParse(created?.toString() ?? '') ?? DateTime.now();

        // abuse prevention: ignore reviews younger than 24h for ranking influence
        if (createdAt.isAfter(cutoff24)) continue;

        final r = (m['rating'] ?? m['stars'] ?? 0);
        double rr = 0.0;
        if (r is num)
          rr = r.toDouble();
        else
          rr = double.tryParse(r?.toString() ?? '0') ?? 0.0;

        totalRating += rr;
        count++;

        final v = (m['verifiedPurchase'] ?? m['verified'] ?? false);
        if (v == true) verified++;

        final help = (m['helpfulCount'] ?? m['helpfulReactions'] ?? 0) as int;
        helpfulReactions += help;

        if (newest == null || createdAt.isAfter(newest)) newest = createdAt;
      }

      final avg = count > 0 ? (totalRating / count) : 0.0;
      return {
        'reviewCount': count,
        'verifiedPurchaseCount': verified,
        'averageRating': avg,
        'helpfulReactions': helpfulReactions,
        'newestReview': newest,
      };
    } catch (_) {
      return null;
    }
  }

  /// Public helper: fetch reviews list and aggregated stats for a store
  Future<Map<String, dynamic>> fetchStoreReviewsAndStats(String storeId) async {
    final result = <String, dynamic>{
      'reviews': <Map<String, dynamic>>[],
      'stats': null
    };
    try {
      final snap = await _firestore
          .collection('Reviews')
          .doc(storeId)
          .collection('Reviews')
          .orderBy('createdAt', descending: true)
          .get();

      final reviews = snap.docs.map((d) => {...d.data(), 'id': d.id}).toList();
      result['reviews'] = reviews;
      final stats = await _fetchReviewStatsForStore(storeId);
      result['stats'] = stats;
      return result;
    } catch (_) {
      return result;
    }
  }

  /// Public helper returning aggregated stats for display (includes recent reviews)
  Future<Map<String, dynamic>> fetchStoreReviewsAndStatsForDisplay(
      String storeId) async {
    final result = <String, dynamic>{
      'reviews': <Map<String, dynamic>>[],
      'stats': null
    };
    try {
      final snap = await _firestore
          .collection('Reviews')
          .doc(storeId)
          .collection('Reviews')
          .orderBy('createdAt', descending: true)
          .get();

      final reviews = snap.docs.map((d) => {...d.data(), 'id': d.id}).toList();
      result['reviews'] = reviews;

      if (reviews.isEmpty) {
        result['stats'] = null;
        return result;
      }

      int count = 0;
      double totalRating = 0.0;
      int verified = 0;
      int helpfulReactions = 0;
      DateTime? newest;

      for (final r in reviews) {
        final m = Map<String, dynamic>.from(r);
        final created = m['createdAt'];
        DateTime createdAt;
        if (created is Timestamp)
          createdAt = created.toDate();
        else if (created is DateTime)
          createdAt = created;
        else
          createdAt =
              DateTime.tryParse(created?.toString() ?? '') ?? DateTime.now();

        final ratingVal = (m['rating'] ?? m['stars'] ?? 0);
        double rr = 0.0;
        if (ratingVal is num)
          rr = ratingVal.toDouble();
        else
          rr = double.tryParse(ratingVal?.toString() ?? '0') ?? 0.0;

        totalRating += rr;
        count++;

        final v = (m['verifiedPurchase'] ?? m['verified'] ?? false);
        if (v == true) verified++;

        final help = (m['helpfulCount'] ?? m['helpfulReactions'] ?? 0) as int;
        helpfulReactions += help;

        if (newest == null || createdAt.isAfter(newest)) newest = createdAt;
      }

      final avg = count > 0 ? (totalRating / count) : 0.0;
      result['stats'] = {
        'reviewCount': count,
        'averageRating': avg,
        'verifiedPurchaseCount': verified,
        'helpfulReactions': helpfulReactions,
        'newestReview': newest,
      };

      return result;
    } catch (_) {
      return result;
    }
  }

  Future<void> recomputeAll() async {
    final keys = List<String>.from(_cache.keys);
    for (final k in keys) {
      _cache.remove(k);
      final items = await fetchTopStores(k);
      // after recomputing, ensure weekly snapshot exists
      await _maybeRecordSnapshot(k, items);
    }
  }

  Future<void> _maybeRecordSnapshot(
      String category, List<Map<String, dynamic>> items) async {
    try {
      final q = await _firestore
          .collection('ranking_snapshots')
          .where('category', isEqualTo: category)
          .orderBy('timestamp', descending: true)
          .limit(1)
          .get();
      if (q.docs.isEmpty) {
        await _recordRankingSnapshot(category, items);
        return;
      }
      final lastTs = q.docs.first.data()['timestamp'] as Timestamp?;
      if (lastTs == null) {
        await _recordRankingSnapshot(category, items);
        return;
      }
      final lastDate = lastTs.toDate();
      if (DateTime.now().difference(lastDate).inDays >= 7) {
        await _recordRankingSnapshot(category, items);
      }
    } catch (_) {}
  }

  Timer? _periodic;
  void _startPeriodicRecompute() {
    _periodic?.cancel();
    _periodic = Timer.periodic(const Duration(hours: 6), (_) async {
      try {
        await recomputeAll();
      } catch (_) {}
    });
  }

  void dispose() {
    _periodic?.cancel();
  }
}

class _CacheEntry {
  final List<Map<String, dynamic>> items;
  final DateTime timestamp;
  _CacheEntry({required this.items, required this.timestamp});
}
