// lib/features/product/data/product_repository.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/utils/store_type_resolver.dart';

/// Repository for product-related Firestore operations.
///
/// This is the single entry point for all product write operations,
/// ensuring consistent data structure and correct collection routing
/// based on the store's category.
class ProductRepository {
  ProductRepository(this._firestore);

  final FirebaseFirestore _firestore;

  /// Creates a new product in the appropriate Firestore collection
  /// based on the store's category.
  ///
  /// The product type is automatically resolved from the category,
  /// and the document is created in either:
  /// - `delivery_products` for deliverable categories
  /// - `in_store_products` for in-store categories
  ///
  /// Throws [Exception] if the category is unknown.
  Future<void> createProduct({
    required String storeId,
    required String productId,
    required String name,
    required String storeCategory,
    required Map<String, dynamic> productData,
  }) async {
    final productType = resolveProductType(storeCategory);

    // Common fields for both product types
    final commonFields = {
      ...productData,
      'storeId': storeId,
      'productId': productId,
      'name': name,
      'storeCategory': storeCategory,
      'createdAt': FieldValue.serverTimestamp(),
      'onCreated': FieldValue.serverTimestamp(),
    };

    final collectionName = productType == ProductType.delivery
        ? 'delivery_products'
        : 'in_store_products';

    await _firestore.collection(collectionName).doc(productId).set({
      ...commonFields,
      'productType':
          productType == ProductType.delivery ? 'DELIVERY' : 'IN_STORE',
      if (productType == ProductType.delivery) 'delivery': {'enabled': true},
      if (productType == ProductType.inStore) 'inStore': {'available': true},
    });
  }

  /// Updates an existing product in the appropriate collection
  Future<void> updateProduct({
    required String storeId,
    required String productId,
    required String storeCategory,
    required Map<String, dynamic> productData,
  }) async {
    final productType = resolveProductType(storeCategory);

    final collectionName = productType == ProductType.delivery
        ? 'delivery_products'
        : 'in_store_products';

    await _firestore
        .collection(collectionName)
        .doc(productId)
        .update(productData);
  }
}
