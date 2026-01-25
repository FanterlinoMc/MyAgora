import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a store's ranking in a category
/// Source of truth: Firestore `top_ranks` collection
class TopRank {
  final String id; // Document ID: {category}_{storeId}
  final String storeId;
  final String storeName;
  final String? storePhotoUrl;
  final String category;
  final int rank; // Current rank (1-based)
  final int? lastRank; // Previous rank for delta calculation
  final double rankingScore; // Computed score for sorting
  final double ratingAvg;
  final int reviewCount;
  final int helpfulCount;
  final double sentimentScore;
  final int
      rankDelta; // rank change: positive = moved up, negative = moved down
  final DateTime updatedAt;
  final DateTime createdAt;

  TopRank({
    required this.id,
    required this.storeId,
    required this.storeName,
    this.storePhotoUrl,
    required this.category,
    required this.rank,
    this.lastRank,
    required this.rankingScore,
    required this.ratingAvg,
    required this.reviewCount,
    required this.helpfulCount,
    required this.sentimentScore,
    required this.rankDelta,
    required this.updatedAt,
    required this.createdAt,
  });

  /// Get rank direction indicator
  String get rankDirection {
    if (rankDelta > 0) return 'up';
    if (rankDelta < 0) return 'down';
    return 'stable';
  }

  /// Create from Firestore document
  factory TopRank.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;

    DateTime parseTimestamp(dynamic value) {
      if (value is Timestamp) {
        return value.toDate();
      } else if (value is DateTime) {
        return value;
      } else if (value is String) {
        return DateTime.parse(value);
      }
      return DateTime.now();
    }

    return TopRank(
      id: doc.id,
      storeId: data['storeId'] as String,
      storeName: data['storeName'] as String,
      storePhotoUrl: data['storePhotoUrl'] as String?,
      category: data['category'] as String,
      rank: data['rank'] as int,
      lastRank: data['lastRank'] as int?,
      rankingScore: (data['rankingScore'] as num).toDouble(),
      ratingAvg: (data['ratingAvg'] as num).toDouble(),
      reviewCount: data['reviewCount'] as int,
      helpfulCount: data['helpfulCount'] as int? ?? 0,
      sentimentScore: (data['sentimentScore'] as num?)?.toDouble() ?? 0.0,
      rankDelta: data['rankDelta'] as int? ?? 0,
      updatedAt: parseTimestamp(data['updatedAt']),
      createdAt: parseTimestamp(data['createdAt']),
    );
  }

  /// Convert to Firestore map
  Map<String, dynamic> toFirestore() => {
        'storeId': storeId,
        'storeName': storeName,
        'storePhotoUrl': storePhotoUrl,
        'category': category,
        'rank': rank,
        'lastRank': lastRank,
        'rankingScore': rankingScore,
        'ratingAvg': ratingAvg,
        'reviewCount': reviewCount,
        'helpfulCount': helpfulCount,
        'sentimentScore': sentimentScore,
        'rankDelta': rankDelta,
        'updatedAt': Timestamp.fromDate(updatedAt),
        'createdAt': Timestamp.fromDate(createdAt),
      };

  @override
  String toString() =>
      'TopRank(rank=$rank, storeName=$storeName, category=$category)';
}
