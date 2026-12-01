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

/// The fulfilment word (`'DELIVERY'` / `'IN_STORE'`) a new product of a store
/// is written with: the store's own `product_type` when it holds one of the
/// two words, otherwise [resolveProductType] of its category. This is the
/// rule `AddProduct._handleSubmit` and `/ProductType`'s readout apply.
String productTypeWordForStore({
  required String storedType,
  required String categories,
}) {
  final stored = storedType.trim().toUpperCase();
  if (stored == 'DELIVERY' || stored == 'IN_STORE') return stored;
  return resolveProductType(categories) == ProductType.delivery
      ? 'DELIVERY'
      : 'IN_STORE';
}

/// True when a store's comma-separated categories name at least one known
/// delivery category AND at least one known in-store category ("Fashion,
/// Coffee Shops"): only then do the product forms offer a fulfilment choice.
/// Each segment is matched on its own, never the whole string (which
/// [resolveProductType] would read as an unknown category, delivery), and an
/// unknown segment counts as neither.
bool storeCategoriesSpanBothTypes(String categories) {
  bool inList(List<String> list, String value) =>
      list.any((e) => e.toLowerCase().trim() == value);
  var delivery = false;
  var inStore = false;
  for (final raw in categories.split(',')) {
    final segment = raw.toLowerCase().trim();
    if (segment.isEmpty) continue;
    if (inList(deliverableCategories, segment)) delivery = true;
    if (inList(inStoreCategories, segment)) inStore = true;
  }
  return delivery && inStore;
}
