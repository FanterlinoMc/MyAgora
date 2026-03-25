import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'repository_providers.dart';

import '../helpers/app_logger.dart';
import '../services/supabase/supabase_client.dart';

class CartCheckoutProvider extends StateNotifier<List<Map<String, dynamic>>> {
  final Ref _ref;
  CartCheckoutProvider(this._ref) : super([]);

  void setCartItems(List<Map<String, dynamic>> cartItems) {
    final processedItems = cartItems.map((data) {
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
        'cartDocId': data['id'] ?? '',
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
    state = processedItems;
  }

  Future<void> clearCartItems() async {
    final userId = SupabaseClientManager().userId;
    if (userId == null) {
      state = [];
      return;
    }

    try {
      AppLogger.debug('Cart cleared for user: $userId');
      final cartRepo = _ref.read(cartRepositoryProvider);
      await cartRepo.clearCart(userId);
      state = [];
    } catch (e) {
      AppLogger.error('Error clearing cart after checkout confirmation: $e');
      rethrow;
    }
  }

  void clearLocalState() {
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
      final quantity = (item['quantity'] is num)
          ? (item['quantity'] as num).toDouble()
          : 1.0;
      return sum + (price * quantity);
    });
  }

  int get totalItems {
    return state.fold<int>(
      0,
      (sum, item) =>
          sum +
          ((item['quantity'] is num)
              ? (item['quantity'] as num).round()
              : 1),
    );
  }

  List<Map<String, dynamic>> get cartItems => state;
}
