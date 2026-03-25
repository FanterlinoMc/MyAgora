import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../Models/product.dart';

class DirectCheckoutNotifier extends StateNotifier<Map<String, dynamic>?> {
  DirectCheckoutNotifier() : super(null);

  void setProduct(ProductModel product) {
    state = {
      'productId': product.id,
      'storeId': product.storeId,
      'productName': product.name,
      'name': product.name,
      'description': product.description,
      'productPrice': product.price,
      'price': product.price,
      'quantity': 1,
      'productPhotoUrl': product.photoUrl ?? '',
      'photoUrl': product.photoUrl ?? '',
      'productType': product.productType,
      'category': product.category,
      'storeName': product.storeName ?? '',
      'storephotoUrl': product.storePhotoUrl ?? '',
      'city': product.city ?? '',
      'latitude': product.latitude ?? 0.0,
      'longitude': product.longitude ?? 0.0,
    };
  }

  void clear() {
    state = null;
  }
}

final directCheckoutProvider =
    StateNotifierProvider<DirectCheckoutNotifier, Map<String, dynamic>?>(
  (ref) => DirectCheckoutNotifier(),
);
