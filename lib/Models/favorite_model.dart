import '../Data/firestore_service.dart';
import '../compat/firestore_adapter.dart';

class FavoriteModel {
  final String favoriteId; // Usually same as productId for idempotency
  final String productId;
  final String userId;
  final String name;
  final num price;
  final String photoUrl;
  final String storeId;
  final Timestamp createdAt;

  FavoriteModel({
    required this.favoriteId,
    required this.productId,
    required this.userId,
    required this.name,
    required this.price,
    required this.photoUrl,
    required this.storeId,
    required this.createdAt,
  });

  factory FavoriteModel.fromFirestore(
      DocumentSnapshot doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return FavoriteModel(
      favoriteId: doc.id,
      productId: data['productId'] ?? '',
      userId: data['userId'] ?? '',
      name: data['name'] ?? '',
      price: data['price'] ?? 0,
      photoUrl: data['photoUrl'] ?? '',
      storeId: data['storeId'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?) ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'userId': userId,
      'name': name,
      'price': price,
      'photoUrl': photoUrl,
      'storeId': storeId,
      'createdAt': createdAt,
    };
  }
}
