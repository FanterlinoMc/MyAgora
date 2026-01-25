class ReviewReaction {
  final String id;
  final String reviewId;
  final String userId;
  final String type; // 'helpful','love','angry','confusing'
  final DateTime createdAt;

  ReviewReaction({
    required this.id,
    required this.reviewId,
    required this.userId,
    required this.type,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'id': id,
        'reviewId': reviewId,
        'userId': userId,
        'type': type,
        'createdAt': createdAt.toUtc(),
      };

  static ReviewReaction fromMap(Map<String, dynamic> m) => ReviewReaction(
        id: m['id'] as String,
        reviewId: m['reviewId'] as String,
        userId: m['userId'] as String,
        type: m['type'] as String,
        createdAt: m['createdAt'] is DateTime
            ? m['createdAt'] as DateTime
            : DateTime.tryParse(m['createdAt']?.toString() ?? '') ??
                DateTime.now(),
      );
}
