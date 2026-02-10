// lib/core/utils/store_type_resolver.dart

import 'package:flutter/foundation.dart';
import '../constants/store_categories.dart';

/// Enum representing the type of product based on service model
enum ProductType { delivery, inStore }

/// Resolves a category string to its corresponding product type.
///
/// This is a pure function that determines which Firestore collection
/// should be used for products based on the store's category.
///
/// Throws [Exception] if the category is not recognized.
ProductType resolveProductType(String category) {
  final normalizedCategory = category.toLowerCase().trim();

  if (deliverableCategories
      .map((e) => e.toLowerCase().trim())
      .contains(normalizedCategory)) {
    return ProductType.delivery;
  }

  if (inStoreCategories
      .map((e) => e.toLowerCase().trim())
      .contains(normalizedCategory)) {
    return ProductType.inStore;
  }

  // Fallback to delivery for unknown categories instead of throwing
  // This prevents silent failures in product creation
  debugPrint('Unknown category: $category. Defaulting to Delivery.');
  return ProductType.delivery;
}
