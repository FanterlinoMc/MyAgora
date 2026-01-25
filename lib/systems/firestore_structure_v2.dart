import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

import '../Data/fire_store_streams.dart';

/// Optimized Firestore structure for Coffee Shop System
/// Collections are designed for efficient queries and minimal nesting
class CoffeeShopFirestore {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;


  // ==================== STORES ====================
  /// Uses same structure as fashion stores
  /// Can use 'Stores' collection or 'CoffeeShops' for coffee shops
  static CollectionReference storesCollection() => _db.collection('Stores');


  static CollectionReference coffeeShopsCollection() => _db.collection('CoffeeShops');

  /// Get store document - uses Stores collection (same as fashion stores)
  static DocumentReference storeDoc(String storeId) =>
      storesCollection().doc(storeId);

  /// Get coffee shop document - uses CoffeeShops collection
  static DocumentReference coffeeShopDoc(String storeId) =>
      coffeeShopsCollection().doc(storeId);

  // ==================== MENU ITEMS (from product collection) ====================
  /// Products collection - menu items are stored here
  /// Structure matches fashion stores: product/{storeId}/product/{productId}
  static CollectionReference productsCollection(String storeId) =>
      _db.collection('product').doc(storeId).collection('product');

  static Query productsByStore(String storeId) =>
      productsCollection(storeId);

  static DocumentReference productDoc(String storeId, String productId) =>
      productsCollection(storeId).doc(productId);

  /// Collection group query for products across all stores
  static Query productsCollectionGroup() =>
      _db.collectionGroup('product');

  /// Query products by productType across all stores
  static Query productsByType(String productType) =>
      productsCollectionGroup().where('productType', isEqualTo: productType);

  /// Query products by storeCategory
  static Query productsByStoreCategory(String storeCategory) =>
      productsCollectionGroup().where('storeCategory', isEqualTo: storeCategory);

  // Legacy menu_items collection (kept for backward compatibility)
  static CollectionReference menuItemsCollection() =>
      _db.collection('menu_items');

  static Query menuItemsByStore(String storeId) =>
      menuItemsCollection().where('storeId', isEqualTo: storeId);

  static DocumentReference menuItemDoc(String itemId) =>
      menuItemsCollection().doc(itemId);

  // ==================== TABLES ====================
  static CollectionReference tablesCollection() {
    if (uid == null || uid!.trim().isEmpty) {
      throw StateError('User must be logged in to access tables');
    }
    return storeDoc(uid!).collection('Tables');
  }

  static DocumentReference tableDoc(String tableId) {
    if (tableId.trim().isEmpty) {
      throw ArgumentError('tableId must not be empty');
    }
    return tablesCollection().doc(tableId);
  }

  // ==================== ORDERS ====================
  /// Orders collection with composite indexes for efficient queries
  static CollectionReference ordersCollection() =>
      _db.collection('orders');

  static Query ordersByStore(String storeId) =>
      ordersCollection().where('storeId', isEqualTo: storeId);

  static Query ordersByTable(String storeId, String tableId) =>
      ordersCollection()
        // .where('storeId', isEqualTo: storeId)
          .where('tableId', isEqualTo: tableId);

  // static Query activeOrdersByStore(String storeId) =>
  //     ordersCollection()
          // .where('storeId', isEqualTo: storeId)
          // .where('status', whereIn: ['pending', 'preparing', 'ready'])
          // .orderBy('createdAt', descending: true);

  static DocumentReference orderDoc(String orderId) =>
      ordersCollection().doc(orderId);

  // ==================== CARTS ====================
  /// Carts collection with user+table composite ID
  static CollectionReference cartsCollection() =>
      _db.collection('carts');

  static DocumentReference cartDoc(String compositeId) =>
      cartsCollection().doc(compositeId);

  /// Generate composite cart ID: `${storeId}_${tableId}_${userId}`
  static String generateCartId(String storeId, String tableId, String userId) =>
      '${storeId}_${tableId}_$userId';

  static Query cartsByTable(String storeId, String tableId) =>
      cartsCollection()
          .where('storeId', isEqualTo: storeId)
          .where('tableId', isEqualTo: tableId);

  // ==================== CATEGORIES ====================
  /// Categories are derived from productType field in products
  /// No separate categories collection - uses productType from ProductModel
  /// For backward compatibility, we keep this method but it's not actively used
  static CollectionReference categoriesCollection(String storeId) =>
      storeDoc(storeId).collection('categories');

  static DocumentReference categoryDoc(String storeId, String categoryId) =>
      categoriesCollection(storeId).doc(categoryId);

  // ==================== PRODUCT TYPES ====================
  /// Product types are stored in product/{storeId}/product document
  /// Structure matches ProductModelT: productType0, productType1, productType2
  static DocumentReference productTypesDoc(String storeId) =>
      _db.collection('product').doc(storeId);
}
