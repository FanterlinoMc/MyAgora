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
  // Local cache of favorite storeIds
  final Set<String> _favoriteStoreIds = <String>{};

  bool isAdded(String productId) => _favoriteProductIds.contains(productId);
  bool isStoreAdded(String storeId) => _favoriteStoreIds.contains(storeId);

  void seedFromSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    _favoriteProductIds
      ..clear()
      ..addAll(
          snapshot.docs.map((d) => d.data()['productId'] as String? ?? d.id));
    notifyListeners();
  }

  void seedStoresFromSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    _favoriteStoreIds
      ..clear()
      ..addAll(
          snapshot.docs.map((d) => d.data()['storeId'] as String? ?? d.id));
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

  Future<bool> toggleStore({
    required String userId,
    required Map<String, dynamic> storeData,
  }) async {
    final storeId = storeData['storeId'] as String;

    final added = await _service.toggleFavoriteStore(
      userId: userId,
      storeData: storeData,
    );

    if (added) {
      _favoriteStoreIds.add(storeId);
    } else {
      _favoriteStoreIds.remove(storeId);
    }
    notifyListeners();
    return added;
  }
}
