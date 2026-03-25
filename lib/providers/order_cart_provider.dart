import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'repository_providers.dart';

// Get user orders
final userOrdersProvider =
    FutureProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, userId) async {
    final orderRepository = ref.watch(orderRepositoryProvider);
    return await orderRepository.getUserOrders(userId: userId);
  },
);

// Get store orders
final storeOrdersProvider =
    FutureProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, storeId) async {
    final orderRepository = ref.watch(orderRepositoryProvider);
    return orderRepository.getStoreOrders(storeId: storeId);
  },
);

// Get order details
final orderDetailProvider =
    FutureProvider.family.autoDispose<Map<String, dynamic>?, String>(
  (ref, orderId) async {
    final orderRepository = ref.watch(orderRepositoryProvider);
    return orderRepository.getOrderById(orderId);
  },
);

// Create order provider
final createOrderProvider = FutureProvider.family<void, CreateOrderParams>(
  (ref, params) async {
    final orderRepository = ref.watch(orderRepositoryProvider);
    await orderRepository.createOrder(
      orderId: params.orderId,
      userId: params.userId,
      storeId: params.storeId,
      totalPrice: params.totalPrice,
      status: 'pending',
      orderType: params.type ?? 'delivery',
      deliveryAddress: params.deliveryAddress,
    );
    // Invalidate caches
    ref.invalidate(userOrdersProvider(params.userId));
    ref.invalidate(storeOrdersProvider(params.storeId));
  },
);

// Update order status provider
final updateOrderStatusProvider =
    FutureProvider.family<void, UpdateOrderStatusParams>(
  (ref, params) async {
    final orderRepository = ref.watch(orderRepositoryProvider);
    await orderRepository.updateOrderStatus(
      orderId: params.orderId,
      newStatus: params.status,
    );
    // Invalidate related cache
    ref.invalidate(orderDetailProvider(params.orderId));
  },
);

final orderStreamProvider =
    StreamProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, userId) {
    final orderRepository = ref.watch(orderRepositoryProvider);
    return orderRepository.observeUserOrders(userId);
  },
);

// Get store order statistics
final storeOrderStatsProvider =
    FutureProvider.family.autoDispose<Map<String, dynamic>, String>(
  (ref, storeId) async {
    final orderRepository = ref.watch(orderRepositoryProvider);
    return orderRepository.getStoreOrderStats(storeId);
  },
);

class CreateOrderParams {
  final String orderId;
  final String userId;
  final String storeId;
  final List<Map<String, dynamic>> items;
  final String deliveryAddress;
  final double totalPrice;
  final String type;
  final String? tableId;

  CreateOrderParams({
    required this.orderId,
    required this.userId,
    required this.storeId,
    required this.items,
    required this.deliveryAddress,
    required this.totalPrice,
    required this.type,
    this.tableId,
  });
}

class UpdateOrderStatusParams {
  final String orderId;
  final String status;

  UpdateOrderStatusParams({
    required this.orderId,
    required this.status,
  });
}

// ============================================================================
// CART PROVIDERS
// ============================================================================

// Get cart items for user
final cartItemsProvider =
    FutureProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, userId) async {
    final cartRepository = ref.watch(cartRepositoryProvider);
    return cartRepository.getCartItems(userId);
  },
);

// Get cart total
final cartTotalProvider = FutureProvider.family.autoDispose<double, String>(
  (ref, userId) async {
    final cartRepository = ref.watch(cartRepositoryProvider);
    return cartRepository.getCartTotal(userId);
  },
);

// Add to cart provider
final addToCartProvider = FutureProvider.family<void, AddToCartParams>(
  (ref, params) async {
    final cartRepository = ref.watch(cartRepositoryProvider);
    await cartRepository.addToCart(
      cartId: params.cartItemId,
      userId: params.userId,
      productId: params.productId,
      quantity: params.quantity,
      price: params.price,
    );
    // Invalidate caches
    ref.invalidate(cartItemsProvider(params.userId));
    ref.invalidate(cartTotalProvider(params.userId));
  },
);

final updateCartQuantityProvider =
    FutureProvider.family<void, UpdateQuantityParams>(
  (ref, params) async {
    final cartRepository = ref.watch(cartRepositoryProvider);
    final items = await cartRepository.getCartItems(params.userId);
    final cartItem = items.cast<Map<String, dynamic>?>().firstWhere(
          (item) => item?['product_id']?.toString() == params.productId,
          orElse: () => null,
        );
    final cartId =
        cartItem?['id']?.toString() ?? cartItem?['cartDocId']?.toString();
    if (cartId == null || cartId.isEmpty) {
      return;
    }
    await cartRepository.updateCartItemQuantity(
      cartId: cartId,
      newQuantity: params.newQuantity,
    );
    ref.invalidate(cartItemsProvider(params.userId));
    ref.invalidate(cartTotalProvider(params.userId));
  },
);

final removeFromCartProvider =
    FutureProvider.family<void, RemoveFromCartParams>(
  (ref, params) async {
    final cartRepository = ref.watch(cartRepositoryProvider);
    final items = await cartRepository.getCartItems(params.userId);
    final cartItem = items.cast<Map<String, dynamic>?>().firstWhere(
          (item) => item?['product_id']?.toString() == params.productId,
          orElse: () => null,
        );
    final cartId =
        cartItem?['id']?.toString() ?? cartItem?['cartDocId']?.toString();
    if (cartId == null || cartId.isEmpty) {
      return;
    }
    await cartRepository.removeFromCart(cartId);
    ref.invalidate(cartItemsProvider(params.userId));
    ref.invalidate(cartTotalProvider(params.userId));
  },
);

// Clear cart provider
final clearCartProvider = FutureProvider.family<void, String>(
  (ref, userId) async {
    final cartRepository = ref.watch(cartRepositoryProvider);
    await cartRepository.clearCart(userId);
    ref.invalidate(cartItemsProvider(userId));
    ref.invalidate(cartTotalProvider(userId));
  },
);

// Cart item count provider
final cartItemCountProvider = FutureProvider.family.autoDispose<int, String>(
  (ref, userId) async {
    final items = await ref.watch(cartItemsProvider(userId).future);
    return items.length;
  },
);

class AddToCartParams {
  final String cartItemId;
  final String userId;
  final String productId;
  final int quantity;
  final double price;

  AddToCartParams({
    required this.cartItemId,
    required this.userId,
    required this.productId,
    required this.quantity,
    required this.price,
  });
}

class UpdateQuantityParams {
  final String userId;
  final String productId;
  final int newQuantity;

  UpdateQuantityParams({
    required this.userId,
    required this.productId,
    required this.newQuantity,
  });
}

class RemoveFromCartParams {
  final String userId;
  final String productId;

  RemoveFromCartParams({
    required this.userId,
    required this.productId,
  });
}
