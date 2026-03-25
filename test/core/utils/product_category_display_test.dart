import 'package:flutter_test/flutter_test.dart';
import 'package:myagoraz/Models/product.dart';
import 'package:myagoraz/Models/store.dart';
import 'package:myagoraz/core/utils/product_category_display.dart';

void main() {
  group('buildStoreProductTabLabels', () {
    test('keeps configured store categories and appends live categories once', () {
      final store = StoreModel(
        id: 'store-id',
        ownerId: 'owner-id',
        businessName: 'Cafe',
        city: 'Cairo',
        categories: 'Coffee Shops',
        phone: '',
        address: '',
        workingHours: '',
        photoUrl: '',
        email: '',
        latitude: 0,
        longitude: 0,
        productType0: 'hot_drinks',
        productType1: 'desserts',
      );

      final products = [
        ProductModel(
          id: '1',
          storeId: store.id,
          name: 'Latte',
          description: '',
          price: 10,
          quantity: 3,
          category: 'hot drinks',
          productType: 'IN_STORE',
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ),
        ProductModel(
          id: '2',
          storeId: store.id,
          name: 'Beans',
          description: '',
          price: 20,
          quantity: 3,
          category: 'retail beans',
          productType: 'DELIVERY',
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ),
      ];

      expect(
        buildStoreProductTabLabels(store: store, products: products),
        ['Hot Drinks', 'Desserts', 'Retail Beans'],
      );
    });
  });
}
