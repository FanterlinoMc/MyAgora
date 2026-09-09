import 'package:cloud_firestore/cloud_firestore.dart';

import '../helpers/media_url_resolver.dart';

enum ReviewStatus { visible, hidden, flagged }

class Review {
  final String id;
  final String storeId;
  final String userId;
  final int rating;
  // Optional structured sub-ratings (delivery, quality, communication, value)
  final Map<String, num>? subRatings;
  final String? title;
  final String text;
  final bool isVerified;
  final DateTime createdAt;
  final ReviewStatus status;
  final SentimentResult? sentiment;
  // Community signals
  final int helpfulCount;
  final int unhelpfulCount;
  final double qualityScore; // 0..1
  final bool flagged;
  final DateTime? editedAt;
  final String? deviceId;
  final String? displayName;
  final String? photoUrl;
  final bool pinned;
  final int replyCount;

  Review({
    required this.id,
    required this.storeId,
    required this.userId,
    required this.rating,
    this.subRatings,
    this.title,
    required this.text,
    this.isVerified = false,
    DateTime? createdAt,
    this.status = ReviewStatus.visible,
    this.sentiment,
    this.helpfulCount = 0,
    this.unhelpfulCount = 0,
    this.qualityScore = 0.0,
    this.flagged = false,
    this.editedAt,
    this.deviceId,
    this.displayName,
    this.photoUrl,
    this.pinned = false,
    this.replyCount = 0,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'storeId': storeId,
        'userId': userId,
        'rating': rating,
        'subRatings': subRatings ?? {},
        'title': title ?? '',
        'text': text,
        'isVerified': isVerified,
        'createdAt': createdAt.toUtc(),
        'status': status.toString().split('.').last,
        'sentiment': sentiment?.toMap(),
        'helpfulCount': helpfulCount,
        'unhelpfulCount': unhelpfulCount,
        'qualityScore': qualityScore,
        'flagged': flagged,
        'editedAt': (editedAt ?? createdAt).toUtc(),
        'deviceId': deviceId ?? '',
        'pinned': pinned,
        'replyCount': replyCount,
        'displayName': displayName ?? '',
        'photoUrl': photoUrl ?? '',
      };

  static Review fromMap(Map<String, dynamic> m) => Review(
        // Supabase rows may keep optional profile data in metadata.
        // We also support legacy camelCase keys during migration.
        id: (m['id'] ?? m['reviewID'] ?? '') as String,
        storeId: (m['store_id'] ?? m['storeId'] ?? '') as String,
        userId: (m['user_id'] ?? m['userId'] ?? '') as String,
        rating: (() {
          final v = m['rating'];
          if (v == null) return 0;
          if (v is int) return v;
          if (v is num) return v.toInt();
          return int.tryParse(v.toString()) ?? 0;
        })(),
        subRatings: m['subRatings'] != null
            ? Map<String, num>.from(m['subRatings'])
            : <String, num>{},
        title: (m['title'] as String?) ?? '',
        text: (m['text'] ?? m['review'] ?? m['comment'] ?? '') as String,
        // Supabase returns the snake_case column; the camelCase key only
        // appears on legacy Firestore documents. Reading just `isVerified`
        // meant this was always false and the "Verified" badge in
        // review_item.dart could never render.
        isVerified: (m['is_verified'] ?? m['isVerified'] ?? false) as bool,
        createdAt: (m['created_at'] != null)
            ? DateTime.tryParse(m['created_at'].toString()) ?? DateTime.now()
            : (m['createdAt'] is Timestamp)
                ? (m['createdAt'] as Timestamp).toDate()
                : DateTime.tryParse(m['createdAt']?.toString() ?? '') ??
                    DateTime.now(),
        status: (m['status'] != null && m['status'] == 'hidden')
            ? ReviewStatus.hidden
            : (m['status'] != null && m['status'] == 'flagged')
                ? ReviewStatus.flagged
                : ReviewStatus.visible,
        // Supabase nests this under `metadata`; the top-level key is the
        // legacy Firestore shape. Checking only the top level meant stored
        // sentiment was never read back.
        sentiment: (() {
          final raw = m['sentiment'] ??
              (m['metadata'] is Map
                  ? (m['metadata'] as Map)['sentiment']
                  : null);
          if (raw is! Map) return null;
          return SentimentResult.fromMap(Map<String, dynamic>.from(raw));
        })(),
        // `reviews.likes_count` is the column that exists — see
        // `20260314_init_schema.sql`. The reviews table has no `helpful_count`,
        // so reading only that key left `helpfulCount` at zero on every
        // Supabase row, silently zeroing the helpfulness term of the shipped
        // ranking formula wherever it was read back through this model. The
        // coalesce order matches the one `realtime_ranking_providers.dart` and
        // `you_data.dart` already use against the same rows.
        helpfulCount: (() {
          final v =
              m['likes_count'] ?? m['helpful_count'] ?? m['helpfulCount'];
          if (v == null) return 0;
          if (v is int) return v;
          if (v is num) return v.toInt();
          return int.tryParse(v.toString()) ?? 0;
        })(),
        unhelpfulCount: (() {
          final v = m['unhelpful_count'] ?? m['unhelpfulCount'];
          if (v == null) return 0;
          if (v is int) return v;
          if (v is num) return v.toInt();
          return int.tryParse(v.toString()) ?? 0;
        })(),
        qualityScore: (() {
          final v = m['quality_score'] ?? m['qualityScore'];
          if (v == null) return 0.0;
          if (v is double) return v;
          if (v is num) return v.toDouble();
          return double.tryParse(v.toString()) ?? 0.0;
        })(),
        flagged: (m['flagged'] ?? false) as bool,
        editedAt: (() {
          DateTime? dt;
          if (m['updated_at'] != null) {
            dt = DateTime.tryParse(m['updated_at'].toString());
          } else if (m['editedAt'] != null && m['editedAt'] is Timestamp) {
            dt = (m['editedAt'] as Timestamp).toDate();
          } else if (m['editedAt'] is String) {
            dt = DateTime.tryParse(m['editedAt']);
          }
          return dt ??
              ((m['created_at'] != null)
                  ? DateTime.tryParse(m['created_at'].toString()) ??
                      DateTime.now()
                  : (m['createdAt'] is Timestamp)
                      ? (m['createdAt'] as Timestamp).toDate()
                      : (DateTime.tryParse(m['createdAt']?.toString() ?? '') ??
                          DateTime.now()));
        })(),
        deviceId: (m['device_id'] ?? m['deviceId'] as String?) ?? '',
        pinned: (m['pinned'] ?? false) as bool,
        replyCount: (() {
          final v = m['reply_count'] ?? m['replyCount'];
          if (v == null) return 0;
          if (v is int) return v;
          if (v is num) return v.toInt();
          return int.tryParse(v.toString()) ?? 0;
        })(),
        displayName: _stringValue(
          m['display_name'],
          m['displayName'],
          (m['metadata'] as Map?)?['display_name'],
          (m['metadata'] as Map?)?['displayName'],
          (m['metadata'] as Map?)?['name'],
        ),
        photoUrl: _stringValue(
          resolveMediaUrl(
            m['photo_url'],
            bucketCandidates: reviewImageBuckets,
          ),
          resolveMediaUrl(
            m['photoUrl'],
            bucketCandidates: reviewImageBuckets,
          ),
          resolveMediaUrl(
            (m['metadata'] as Map?)?['photo_url'],
            bucketCandidates: reviewImageBuckets,
          ),
          resolveMediaUrl(
            (m['metadata'] as Map?)?['photoUrl'],
            bucketCandidates: reviewImageBuckets,
          ),
          resolveMediaUrl(
            (m['metadata'] as Map?)?['avatar_url'],
            bucketCandidates: reviewImageBuckets,
          ),
        ),
      );

  Review copyWith({
    String? id,
    String? storeId,
    String? userId,
    int? rating,
    Map<String, num>? subRatings,
    String? title,
    String? text,
    bool? isVerified,
    DateTime? createdAt,
    ReviewStatus? status,
    SentimentResult? sentiment,
    int? helpfulCount,
    int? unhelpfulCount,
    double? qualityScore,
    bool? flagged,
    DateTime? editedAt,
    String? deviceId,
    bool? pinned,
    int? replyCount,
    String? displayName,
    String? photoUrl,
  }) {
    return Review(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      userId: userId ?? this.userId,
      rating: rating ?? this.rating,
      subRatings: subRatings ?? this.subRatings,
      title: title ?? this.title,
      text: text ?? this.text,
      isVerified: isVerified ?? this.isVerified,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      sentiment: sentiment ?? this.sentiment,
      helpfulCount: helpfulCount ?? this.helpfulCount,
      unhelpfulCount: unhelpfulCount ?? this.unhelpfulCount,
      qualityScore: qualityScore ?? this.qualityScore,
      flagged: flagged ?? this.flagged,
      editedAt: editedAt ?? this.editedAt,
      deviceId: deviceId ?? this.deviceId,
      pinned: pinned ?? this.pinned,
      replyCount: replyCount ?? this.replyCount,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }
}

String _stringValue(Object? a, [Object? b, Object? c, Object? d, Object? e]) {
  for (final candidate in [a, b, c, d, e]) {
    final text = candidate?.toString().trim();
    if (text != null && text.isNotEmpty && text != 'null') {
      return text;
    }
  }
  return '';
}

class SentimentResult {
  final double score; // -1 -> +1
  final String label; // positive/neutral/negative
  final List<String> keyPhrases;

  SentimentResult({
    required this.score,
    required this.label,
    required this.keyPhrases,
  });

  Map<String, dynamic> toMap() => {
        'score': score,
        'label': label,
        'keyPhrases': keyPhrases,
      };

  static SentimentResult fromMap(Map<String, dynamic> m) => SentimentResult(
        score: (m['score'] as num).toDouble(),
        label: m['label'] as String,
        keyPhrases:
            (m['keyPhrases'] as List?)?.map((e) => e.toString()).toList() ?? [],
      );
}
