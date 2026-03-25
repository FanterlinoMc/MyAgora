import 'package:flutter/foundation.dart';
import '../constants/store_categories.dart';
import '../../helpers/app_logger.dart';

/// Enum representing the type of product based on service model
enum ProductType { delivery, inStore }

/// Resolves a category string to its corresponding product type.
///
/// This is a pure function that determines which table
/// should be used for products based on the store's category.
ProductType resolveProductType(String? category) {
  if (category == null || category.trim().isEmpty) {
    AppLogger.debug('Category is empty, defaulting to Delivery');
    return ProductType.delivery;
  }

  final normalizedCategory = category.toLowerCase().trim();

  // Check deliverable categories
  if (deliverableCategories
      .map((e) => e.toLowerCase().trim())
      .contains(normalizedCategory)) {
    return ProductType.delivery;
  }

  // Check in-store categories
  if (inStoreCategories
      .map((e) => e.toLowerCase().trim())
      .contains(normalizedCategory)) {
    return ProductType.inStore;
  }

  // Fallback to delivery for unknown categories
  AppLogger.debug('Unknown category: $category. Defaulting to Delivery.');
  return ProductType.delivery;
}
