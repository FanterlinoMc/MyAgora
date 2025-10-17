import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CartCheckoutProvider extends StateNotifier<List<Map<String, dynamic>>> {
  CartCheckoutProvider() : super([]);

  void setCartItems(List<QueryDocumentSnapshot> cartDocs) {
    final cartItems = cartDocs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;

      // Convert price to double
      double price = 0.0;
      if (data['productPrice'] != null) {
        if (data['productPrice'] is String) {
          price = double.tryParse(data['productPrice']) ?? 0.0;
        } else if (data['productPrice'] is num) {
          price = (data['productPrice'] as num).toDouble();
        }
      } else if (data['price'] != null) {
        if (data['price'] is String) {
          price = double.tryParse(data['price']) ?? 0.0;
        } else if (data['price'] is num) {
          price = (data['price'] as num).toDouble();
        }
      }

      // Convert coordinates to double
      double lat = (data['latitude'] is num)
          ? (data['latitude'] as num).toDouble()
          : 0.0;
      double lng = (data['longitude'] is num)
          ? (data['longitude'] as num).toDouble()
          : 0.0;

      return {
        ...data,
        'cartDocId': doc.id,
        'productPrice': price,
        'latitude': lat,
        'longitude': lng,
        'quantity': (data['quantity'] is num)
            ? (data['quantity'] as num).toDouble()
            : 1.0,
        'city': data['city'] ?? '',
        'description': data['description'] ?? '',
        'storephotoUrl': data['storephotoUrl'] ?? '',
      };
    }).toList();
    state = cartItems;
  }

  void clearCartItems() {
    state = [];
  }

  void removeCartItem(String cartDocId) {
    state = state.where((item) => item['cartDocId'] != cartDocId).toList();
  }

  double get totalPrice {
    return state.fold(0.0, (sum, item) {
      final price = (item['productPrice'] is num)
          ? (item['productPrice'] as num).toDouble()
          : 0.0;
      return sum + price;
    });
  }

  int get totalItems {
    return state.length;
  }

  List<Map<String, dynamic>> get cartItems => state;
}







