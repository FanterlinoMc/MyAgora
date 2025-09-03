import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../Data/firestore_service.dart';
import '../Models/favorite_model.dart';

class FavoritesProvider extends ChangeNotifier {
  final FirestoreService _service;
  final FirebaseFirestore _db;
  FavoritesProvider({FirestoreService? service, FirebaseFirestore? db})
      : _service = service ?? FirestoreService(),
        _db = db ?? FirebaseFirestore.instance;

  // Local cache of favorite productIds for quick lookup
  final Set<String> _favoriteProductIds = <String>{};

  bool isAdded(String productId) => _favoriteProductIds.contains(productId);

  void seedFromSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    _favoriteProductIds
      ..clear()
      ..addAll(
          snapshot.docs.map((d) => d.data()['productId'] as String? ?? d.id));
    notifyListeners();
  }

  Future<bool> toggle({
    required String userId,
    required String productId,
    required String name,
    required num price,
    required String photoUrl,
    required String storeId,
  }) async {
    final favorite = FavoriteModel(
      favoriteId: productId,
      productId: productId,
      userId: userId,
      name: name,
      price: price,
      photoUrl: photoUrl,
      storeId: storeId,
      createdAt: Timestamp.now(),
    );

    final added =
        await _service.toggleFavorite(userId: userId, favorite: favorite);
    if (added) {
      _favoriteProductIds.add(productId);
    } else {
      _favoriteProductIds.remove(productId);
    }
    notifyListeners();
    return added;
  }
}
