class ReviewLike {
  final String id;
  final String reviewId;
  final String userId;
  final DateTime createdAt;

  ReviewLike({
    required this.id,
    required this.reviewId,
    required this.userId,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'reviewId': reviewId,
        'userId': userId,
        'createdAt': createdAt.toUtc(),
      };

  static ReviewLike fromMap(Map<String, dynamic> m) => ReviewLike(
        id: m['id'] as String,
        reviewId: m['reviewId'] as String,
        userId: m['userId'] as String,
        createdAt: m['createdAt'] is DateTime
            ? m['createdAt'] as DateTime
            : DateTime.tryParse(m['createdAt']?.toString() ?? '') ??
                DateTime.now(),
      );
}
