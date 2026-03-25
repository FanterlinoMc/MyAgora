import '../../Models/product.dart';
import '../../Models/store.dart';
import '../../helpers/text_normalizer.dart';

String normalizeProductCategoryLabel(String? value) {
  final text = (value ?? '').replaceAll('_', ' ').trim();
  if (text.isEmpty) {
    return '';
  }
  return TextNormalizer.toTitleCase(text);
}

bool isCustomerFacingProductCategory(String? value) {
  final normalized = normalizeProductCategoryLabel(value);
  if (normalized.isEmpty) {
    return false;
  }

  final serviceType = normalized.toUpperCase().replaceAll(' ', '_');
  return serviceType != 'DELIVERY' && serviceType != 'IN_STORE';
}

List<String> buildStoreProductTabLabels({
  required StoreModel? store,
  required Iterable<ProductModel> products,
}) {
  final ordered = <String>[];
  final seen = <String>{};

  void addLabel(String? raw) {
    final label = normalizeProductCategoryLabel(raw);
    if (!isCustomerFacingProductCategory(label)) {
      return;
    }

    final key = label.toLowerCase();
    if (seen.add(key)) {
      ordered.add(label);
    }
  }

  if (store != null) {
    addLabel(store.productType0);
    addLabel(store.productType1);
    addLabel(store.productType2);
    addLabel(store.productType3);
  }

  for (final product in products) {
    addLabel(product.category);
  }

  return ordered;
}
