import 'package:cloud_firestore/cloud_firestore.dart';

class FavoriteStoreModel {
  final String favoriteId;
  final String storeId;
  final String userId;
  final String businessName;
  final String photoUrl;
  final Timestamp createdAt;

  FavoriteStoreModel({
    required this.favoriteId,
    required this.storeId,
    required this.userId,
    required this.businessName,
    required this.photoUrl,
    required this.createdAt,
  });

  factory FavoriteStoreModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return FavoriteStoreModel(
      favoriteId: doc.id,
      storeId: data['storeId'] ?? '',
      userId: data['userId'] ?? '',
      businessName: data['businessName'] ?? '',
      photoUrl: data['photoUrl'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?) ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'storeId': storeId,
      'userId': userId,
      'businessName': businessName,
      'photoUrl': photoUrl,
      'createdAt': createdAt,
    };
  }
}
