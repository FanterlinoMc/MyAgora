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
        id: (m['id'] ?? '${m['review_id']}_${m['user_id']}').toString(),
        reviewId: (m['review_id'] ?? m['reviewId'] ?? '').toString(),
        userId: (m['user_id'] ?? m['userId'] ?? '').toString(),
        type: (m['reaction_type'] ?? m['type'] ?? '').toString(),
        createdAt: m['created_at'] is DateTime
            ? m['created_at'] as DateTime
            : m['createdAt'] is DateTime
                ? m['createdAt'] as DateTime
                : DateTime.tryParse(
                      (m['created_at'] ?? m['createdAt'] ?? '').toString(),
                    ) ??
                    DateTime.now(),
      );
}
