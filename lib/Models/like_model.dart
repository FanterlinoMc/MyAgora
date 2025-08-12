import 'package:cloud_firestore/cloud_firestore.dart';

class LikeModel {
  final String likeId;
  final String postId;
  final String userId;
  final int likeCount;
  final Timestamp timestamp;

  LikeModel({
    required this.likeId,
    required this.postId,
    required this.userId,
    required this.likeCount,
    required this.timestamp,
  });

  // Factory method to create a LikeModel from Firestore data
  factory LikeModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return LikeModel(
      likeId: doc.id,
      postId: data['postId'] ?? '',
      userId: data['userId'] ?? '',
      likeCount: data['likeCount'] ?? 0,
      timestamp: data['timestamp'] ?? Timestamp.now(),
    );
  }

  // Convert LikeModel to a map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'postId': postId,
      'userId': userId,
      'likeCount': likeCount,
      'timestamp': timestamp,
    };
  }
}







