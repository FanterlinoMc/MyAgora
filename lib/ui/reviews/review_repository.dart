import 'package:Myagoraz/Data/firestore_service.dart';
import 'package:Myagoraz/Models/review.dart';
import 'package:Myagoraz/ui/reviews/sentiment_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../Models/review_reaction.dart';

class ReviewRepository {
  final FirestoreService _fs = FirestoreService();

  Stream<List<Review>> watchStoreReviews(String storeId) {
    return _fs.watchStoreReviews(storeId).map((list) =>
        list.map((m) => Review.fromMap(Map<String, dynamic>.from(m))).toList());
  }
















  Future addReview(Review review) async {
    final map = review.toMap();
    map.remove('id');
    // analyze sentiment before saving
    final sentiment = await SentimentService().analyze(review.text);
    map['sentiment'] = sentiment.toMap();
    // mark verified purchase if order exists - best-effort check omitted here
    return _fs.addReviewMap(_wrapLegacyMap(map), review.storeId);
  }







  Future addLike(String storeId, String reviewId, String userId) async {
    return _fs.addReviewLike(storeId, reviewId, userId);
  }

  Future removeLike(String storeId, String reviewId, String userId) async {
    return _fs.removeReviewLike(storeId, reviewId, userId);
  }

  Future addReaction(
      String storeId, String reviewId, String userId, String type) async {
    return _fs.addReviewReaction(storeId, reviewId, userId, type);
  }

  Future removeReaction(String storeId, String reviewId, String userId) async {
    return _fs.removeReviewReaction(storeId, reviewId, userId);
  }

  Stream<List<ReviewReaction>> watchReviewReactions(
      String storeId, String reviewId) {
    return _fs.watchReviewReactions(storeId, reviewId).map((list) => list
        .map((m) => ReviewReaction.fromMap(Map<String, dynamic>.from(m)))
        .toList());
  }

  Future<List<Review>> getStoreReviewsOnce(String storeId) async {
    final snap = await FirebaseFirestore.instance
        .collection('Reviews')
        .doc(storeId)
        .collection('Reviews')
        .orderBy('createdAt', descending: true)
        .get();
    return snap.docs
        .map((d) => Review.fromMap({...d.data(), 'id': d.id}))
        .toList();
  }

  /// Anti-fraud: limit reviews per account in 24 hours
  Future<bool> canSubmitReview(String userId, {int limitPerDay = 5}) async {
    final since = DateTime.now().subtract(const Duration(hours: 24));
    try {
      // Avoid composite index requirement by querying only on userId
      // and filtering createdAt client-side.
      final snap = await FirebaseFirestore.instance
          .collectionGroup('Reviews')
          .where('userId', isEqualTo: userId)
          .get();

      int recent = 0;
      for (final d in snap.docs) {
        final raw = d.data()['createdAt'];
        DateTime dt;
        if (raw is Timestamp) {
          dt = raw.toDate();
        } else if (raw is DateTime) {
          dt = raw;
        } else {
          dt = DateTime.tryParse(raw?.toString() ?? '') ?? DateTime.now();
        }
        if (dt.isAfter(since)) recent++;
      }
      return recent < limitPerDay;
    } catch (e) {
      // If anything unexpected happens, be conservative and allow submission
      return true;
    }
  }

  /// Update an existing review map
  Future updateReview(
      String storeId, String reviewId, Map<String, dynamic> updateMap) async {
    return _fs.updateReviewMap(storeId, reviewId, updateMap);
  }

  // Adapter for legacy ReviewModel maps
  Map<String, dynamic> _wrapLegacyMap(Map<String, dynamic> m) {
    // ensure required fields exist
    m['createdAt'] = m['createdAt'] ?? DateTime.now();
    return m;
  }
}
