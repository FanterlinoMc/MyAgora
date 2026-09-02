import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../../helpers/app_logger.dart';
import '../../../marketplace/operation_result.dart';
import '../../../marketplace/realtime_merge.dart';
import '../../../marketplace/retry_queue_service.dart';
import '../db_service.dart';
import 'user_repository.dart';

/// Repository for order operations with checkout idempotency and realtime sync.
class OrderRepository {
  OrderRepository() {
    _registerRetryHandler();
  }

  final SupabaseDBService _dbService = SupabaseDBService();
  final UserRepository _userRepository = UserRepository();

  static const String _ordersTable = 'orders';
  static const String _orderItemsTable = 'order_items';
  static const String _userOrdersTable = 'user_orders';
  static const String _storeOrdersTable = 'store_orders';
  static const String _deliveriesTable = 'deliveries';
  static bool _retryRegistered = false;

  Future<void> _registerRetryHandler() async {
    if (_retryRegistered) {
      return;
    }

    _retryRegistered = true;
    await MarketplaceRetryQueueService.instance.registerHandler(
      'checkout',
      (payload) => checkoutCart(
        userId: payload['user_id'].toString(),
        orderType: payload['order_type'].toString(),
        deliveryAddress: payload['delivery_address']?.toString(),
        paymentMethod: payload['payment_method']?.toString(),
        notes: payload['notes']?.toString(),
        idempotencyKey: payload['idempotency_key']?.toString(),
      ),
    );
  }

  Future<Map<String, dynamic>> createOrder({
    required String orderId,
    required String userId,
    required String storeId,
    required double totalPrice,
    required String status,
    required String orderType,
    String? orderNumber,
    String? deliveryAddress,
    double? latitude,
    double? longitude,
    String? paymentMethod,
    String? notes,
  }) async {
    try {
      await _userRepository.ensureUserExists(
        userId,
        email: Supabase.instance.client.auth.currentUser?.email,
      );

      final data = {
        'id': orderId,
        'user_id': userId,
        'store_id': storeId,
        'order_number': orderNumber ?? orderId,
        'total_price': totalPrice,
        'status': status,
        'order_type': orderType,
        'delivery_address': deliveryAddress ?? '',
        'latitude': latitude,
        'longitude': longitude,
        'payment_method': paymentMethod ?? 'cash',
        'notes': notes ?? '',
      };

      final result = await _dbService.insert(table: _ordersTable, data: data);

      await _dbService.insert(
        table: _userOrdersTable,
        data: {'user_id': userId, 'order_id': orderId},
        returnData: false,
      );

      await _dbService.insert(
        table: _storeOrdersTable,
        data: {'store_id': storeId, 'order_id': orderId},
        returnData: false,
      );

      return result ?? data;
    } catch (error, stackTrace) {
      AppLogger.error('Failed to create order: $error', error, stackTrace);
      rethrow;
    }
  }

  Future<MarketplaceOperationResult<Map<String, dynamic>>> checkoutCart({
    required String userId,
    required String orderType,
    String? deliveryAddress,
    String? paymentMethod,
    String? notes,
    String? idempotencyKey,
  }) async {
    final safeKey = idempotencyKey ?? const Uuid().v4();

    try {
      await _userRepository.ensureUserExists(
        userId,
        email: Supabase.instance.client.auth.currentUser?.email,
      );

      final response = await _dbService.rpc(
        functionName: 'marketplace_checkout',
        params: {
          'p_user_id': userId,
          'p_order_type': orderType,
          'p_delivery_address': deliveryAddress,
          'p_payment_method': paymentMethod ?? 'cash',
          'p_notes': notes,
          'p_idempotency_key': safeKey,
        },
      );

      return MarketplaceOperationResult.fromMap(
        Map<String, dynamic>.from(response as Map),
        (rawData) =>
            rawData == null ? null : Map<String, dynamic>.from(rawData as Map),
      );
    } catch (error, stackTrace) {
      AppLogger.error('Checkout failed: $error', error, stackTrace);

      if (_isTransientError(error)) {
        await MarketplaceRetryQueueService.instance.enqueue(
          QueuedMarketplaceWrite(
            type: 'checkout',
            idempotencyKey: safeKey,
            payload: {
              'user_id': userId,
              'order_type': orderType,
              'delivery_address': deliveryAddress,
              'payment_method': paymentMethod ?? 'cash',
              'notes': notes,
              'idempotency_key': safeKey,
            },
            attempts: 0,
            nextAttemptAt:
                DateTime.now().toUtc().add(const Duration(seconds: 2)),
          ),
        );

        return MarketplaceOperationResult.failure(
          code: 'checkout_queued',
          message:
              'The checkout request was saved locally and will be retried when the connection returns.',
          action: 'Avoid placing the order again while the retry is pending.',
          status: MarketplaceOperationStatus.stale,
        );
      }

      return MarketplaceOperationResult.failure(
        code: 'checkout_failed',
        message: 'The order could not be confirmed.',
        action: 'Refresh your cart and try the checkout again.',
      );
    }
  }

  Future<MarketplaceOperationResult<Map<String, dynamic>>>
      checkoutSingleProduct({
    required String userId,
    required String productId,
    required String orderType,
    int quantity = 1,
    String? deliveryAddress,
    String? paymentMethod,
    String? notes,
    String? idempotencyKey,
  }) async {
    final safeKey = idempotencyKey ?? const Uuid().v4();

    try {
      await _userRepository.ensureUserExists(
        userId,
        email: Supabase.instance.client.auth.currentUser?.email,
      );

      final response = await _dbService.rpc(
        functionName: 'marketplace_checkout_single_product',
        params: {
          'p_user_id': userId,
          'p_product_id': productId,
          'p_order_type': orderType,
          'p_quantity': quantity,
          'p_delivery_address': deliveryAddress,
          'p_payment_method': paymentMethod ?? 'cash',
          'p_notes': notes,
          'p_idempotency_key': safeKey,
        },
      );

      return MarketplaceOperationResult.fromMap(
        Map<String, dynamic>.from(response as Map),
        (rawData) =>
            rawData == null ? null : Map<String, dynamic>.from(rawData as Map),
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        'Single-product checkout failed: $error',
        error,
        stackTrace,
      );

      return MarketplaceOperationResult.failure(
        code: 'single_checkout_failed',
        message: 'The order could not be confirmed.',
        action: 'Refresh the product details and try checkout again.',
      );
    }
  }

  Future<Map<String, dynamic>?> getOrderById(String orderId) async {
    try {
      final results = await _dbService.select(
        table: _ordersTable,
        filters: {'id': orderId},
        limit: 1,
      );

      if (results.isEmpty) {
        return null;
      }

      final enriched = await _enrichOrders(results);
      return enriched.isNotEmpty ? enriched.first : null;
    } catch (error, stackTrace) {
      AppLogger.error('Failed to fetch order: $error', error, stackTrace);
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getUserOrders({
    required String userId,
    String? status,
    int? limit,
  }) async {
    final filters = <String, dynamic>{'user_id': userId};
    if (status != null && status.isNotEmpty) {
      filters['status'] = status;
    }

    final results = await _dbService.select(
      table: _ordersTable,
      filters: filters,
      ordering: [OrderOption(column: 'created_at', ascending: false)],
      limit: limit,
    );

    return _enrichOrders(RealtimeMerge.dedupeByLatest(results));
  }

  Stream<List<Map<String, dynamic>>> observeUserOrders(String userId) {
    return _dbService.client
        .from(_ordersTable)
        .stream(primaryKey: const ['id'])
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .asyncMap(
          (rows) => _enrichOrders(RealtimeMerge.dedupeByLatest(rows)),
        );
  }

  Future<List<Map<String, dynamic>>> getStoreOrders({
    required String storeId,
    String? status,
  }) async {
    final filters = <String, dynamic>{'store_id': storeId};
    if (status != null && status.isNotEmpty) {
      filters['status'] = status;
    }

    final results = await _dbService.select(
      table: _ordersTable,
      filters: filters,
      ordering: [OrderOption(column: 'created_at', ascending: false)],
    );

    return _enrichOrders(RealtimeMerge.dedupeByLatest(results));
  }

  Stream<List<Map<String, dynamic>>> observeStoreOrders(String storeId) {
    return _dbService.client
        .from(_ordersTable)
        .stream(primaryKey: const ['id'])
        .eq('store_id', storeId)
        .order('created_at', ascending: false)
        .asyncMap(
          (rows) => _enrichOrders(RealtimeMerge.dedupeByLatest(rows)),
        );
  }

  Future<void> updateOrderStatus({
    required String orderId,
    required String newStatus,
  }) async {
    await _dbService.update(
      table: _ordersTable,
      data: {'status': newStatus},
      filters: {'id': orderId},
      returnData: false,
    );
  }

  Future<void> updateOrderDelivery({
    required String orderId,
    required String deliveryAddress,
    double? latitude,
    double? longitude,
  }) async {
    await _dbService.update(
      table: _ordersTable,
      data: {
        'delivery_address': deliveryAddress,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      },
      filters: {'id': orderId},
      returnData: false,
    );
  }

  Future<void> cancelOrder({
    required String orderId,
    String? reason,
  }) async {
    await _dbService.update(
      table: _ordersTable,
      data: {
        'status': 'cancelled',
        'failure_reason': reason,
      },
      filters: {'id': orderId},
      returnData: false,
    );
  }

  Future<Map<String, dynamic>> createDelivery({
    required String deliveryId,
    required String orderId,
    required String driverId,
    String? notes,
  }) async {
    final data = {
      'id': deliveryId,
      'order_id': orderId,
      'driver_id': driverId,
      'status': 'assigned',
      'notes': notes ?? '',
    };

    final result = await _dbService.insert(
      table: _deliveriesTable,
      data: data,
    );

    return result ?? data;
  }

  Future<Map<String, dynamic>?> getDeliveryByOrderId(String orderId) async {
    final results = await _dbService.select(
      table: _deliveriesTable,
      filters: {'order_id': orderId},
      limit: 1,
    );

    return results.isNotEmpty ? results.first : null;
  }

  Future<void> updateDeliveryStatus({
    required String deliveryId,
    required String newStatus,
    double? currentLatitude,
    double? currentLongitude,
  }) async {
    await _dbService.update(
      table: _deliveriesTable,
      data: {
        'status': newStatus,
        if (currentLatitude != null) 'current_latitude': currentLatitude,
        if (currentLongitude != null) 'current_longitude': currentLongitude,
      },
      filters: {'id': deliveryId},
      returnData: false,
    );
  }

  Future<List<Map<String, dynamic>>> getPendingOrders() async {
    return _dbService.select(
      table: _ordersTable,
      filters: {'status': 'pending'},
      ordering: [OrderOption(column: 'created_at', ascending: false)],
    );
  }

  Future<Map<String, dynamic>> getStoreOrderStats(String storeId) async {
    final orders = await getStoreOrders(storeId: storeId);
    final deliveredOrders =
        orders.where((order) => order['status'] == 'delivered').toList();
    final cancelledOrders =
        orders.where((order) => order['status'] == 'cancelled').toList();

    final totalRevenue = orders.fold<double>(
      0.0,
      (sum, order) => sum + ((order['total_price'] as num?)?.toDouble() ?? 0.0),
    );

    final deliveredRevenue = deliveredOrders.fold<double>(
      0.0,
      (sum, order) => sum + ((order['total_price'] as num?)?.toDouble() ?? 0.0),
    );

    return {
      'total_orders': orders.length,
      'delivered_orders': deliveredOrders.length,
      'cancelled_orders': cancelledOrders.length,
      'pending_orders':
          orders.where((order) => order['status'] == 'pending').length,
      'total_revenue': totalRevenue,
      'delivered_revenue': deliveredRevenue,
    };
  }

  bool _isTransientError(Object error) {
    if (error is TimeoutException) {
      return true;
    }

    if (error is PostgrestException) {
      return error.code == '08006' || error.code == '57014';
    }

    final message = error.toString().toLowerCase();
    return message.contains('socket') ||
        message.contains('network') ||
        message.contains('timed out');
  }

  Future<List<Map<String, dynamic>>> _enrichOrders(
    List<Map<String, dynamic>> orders,
  ) async {
    if (orders.isEmpty) {
      return const <Map<String, dynamic>>[];
    }

    final orderIds = orders
        .map((order) => order['id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    final storeIds = orders
        .map((order) => order['store_id']?.toString() ?? '')
        .where(_isUuid)
        .toSet()
        .toList();
    final customerIds = orders
        .map((order) => order['user_id']?.toString() ?? '')
        .where(_isUuid)
        .toSet()
        .toList();

    final orderItems = await _selectByIds(
      table: _orderItemsTable,
      column: 'order_id',
      ids: orderIds,
    );
    final deliveries = await _selectByIds(
      table: _deliveriesTable,
      column: 'order_id',
      ids: orderIds,
    );
    final stores = await _selectByIds(
      table: 'stores',
      column: 'id',
      ids: storeIds,
    );
    final customers = await _selectByIds(
      table: 'users',
      column: 'id',
      ids: customerIds,
    );

    final productIds = orderItems
        .map((item) => item['product_id']?.toString() ?? '')
        .where(_isUuid)
        .toSet()
        .toList();
    final products = await _selectByIds(
      table: 'products',
      column: 'id',
      ids: productIds,
    );

    final storesById = {
      for (final store in stores) store['id']?.toString() ?? '': store,
    };
    final customersById = {
      for (final customer in customers)
        customer['id']?.toString() ?? '': customer,
    };
    final productsById = {
      for (final product in products) product['id']?.toString() ?? '': product,
    };
    final deliveriesByOrderId = {
      for (final delivery in deliveries)
        delivery['order_id']?.toString() ?? '': delivery,
    };

    final itemsByOrderId = <String, List<Map<String, dynamic>>>{};
    for (final item in orderItems) {
      final orderId = item['order_id']?.toString() ?? '';
      if (orderId.isEmpty) {
        continue;
      }

      final productId = item['product_id']?.toString() ?? '';
      final product = productsById[productId];
      final storeId = item['store_id']?.toString() ??
          product?['store_id']?.toString() ??
          '';
      final store = storesById[storeId];
      final quantity = _intValue(item['quantity'], fallback: 1);
      final unitPrice = _doubleValue(
        item['unit_price'],
        fallback: _doubleValue(product?['price']),
      );
      final subtotal = _doubleValue(
        item['subtotal'],
        fallback: unitPrice * quantity,
      );
      final photoUrl = product?['photo_url']?.toString() ??
          product?['photoUrl']?.toString() ??
          '';

      itemsByOrderId.putIfAbsent(orderId, () => <Map<String, dynamic>>[]).add({
        ...item,
        'product_name':
            item['product_name']?.toString().trim().isNotEmpty == true
                ? item['product_name'].toString()
                : product?['name']?.toString() ?? 'Product',
        'name': product?['name']?.toString() ??
            item['product_name']?.toString() ??
            'Product',
        'photo_url': photoUrl,
        'photoUrl': photoUrl,
        'quantity': quantity,
        'unit_price': unitPrice,
        'subtotal': subtotal,
        'store_name': store?['business_name']?.toString() ??
            product?['store_name']?.toString() ??
            'Store unavailable',
        'store_photo_url': store?['photo_url']?.toString() ?? '',
        'product_type': product?['product_type']?.toString() ?? '',
        'description': product?['description']?.toString() ?? '',
      });
    }

    final enriched = <Map<String, dynamic>>[];
    for (final order in orders) {
      final orderId = order['id']?.toString() ?? '';
      final customerId = order['user_id']?.toString() ?? '';
      final storeId = order['store_id']?.toString() ?? '';
      final store = storesById[storeId];
      final customer = customersById[customerId];
      final delivery = deliveriesByOrderId[orderId];
      final items = itemsByOrderId[orderId] ??
          _fallbackItemsFromOrderPayload(order['items'], storesById);
      final firstItem = items.isNotEmpty ? items.first : null;
      final totalQuantity = items.fold<int>(
        0,
        (sum, item) => sum + _intValue(item['quantity'], fallback: 1),
      );

      enriched.add({
        ...order,
        'items_detail': items,
        'product_name': order['product_name']?.toString() ??
            firstItem?['product_name']?.toString() ??
            'Product not available',
        'photo_url': order['photo_url']?.toString() ??
            firstItem?['photo_url']?.toString() ??
            '',
        'photoUrl': order['photoUrl']?.toString() ??
            firstItem?['photo_url']?.toString() ??
            '',
        'store_name': store?['business_name']?.toString() ??
            order['store_name']?.toString() ??
            'Store unavailable',
        'store_photo_url': store?['photo_url']?.toString() ?? '',
        'customer_name': customer?['name']?.toString() ?? 'Customer',
        'customer_email': customer?['email']?.toString() ?? '',
        'userName': customer?['name']?.toString() ?? 'Customer',
        'item_count': items.length,
        'total_quantity': totalQuantity,
        'payment_method': order['payment_method']?.toString() ?? 'cash',
        'order_type': order['order_type']?.toString() ?? 'delivery',
        'delivery_status': delivery?['status']?.toString() ?? '',
        'delivery_info': delivery,
        'delivery_address': order['delivery_address']?.toString() ??
            delivery?['delivery_address']?.toString() ??
            '',
        'pickup_address': delivery?['pickup_address']?.toString() ?? '',
        'created_at': order['created_at'],
        'updated_at': order['updated_at'],
        'confirmed_at': order['confirmed_at'],
      });
    }

    return RealtimeMerge.dedupeByLatest(
      enriched,
      timestampKeys: const ['updated_at', 'confirmed_at', 'created_at'],
    );
  }

  Future<List<Map<String, dynamic>>> _selectByIds({
    required String table,
    required String column,
    required List<String> ids,
  }) async {
    if (ids.isEmpty) {
      return const <Map<String, dynamic>>[];
    }

    final response =
        await _dbService.client.from(table).select().inFilter(column, ids);
    return List<Map<String, dynamic>>.from(response as List);
  }

  List<Map<String, dynamic>> _fallbackItemsFromOrderPayload(
    dynamic rawItems,
    Map<String, Map<String, dynamic>> storesById,
  ) {
    if (rawItems is! List) {
      return const <Map<String, dynamic>>[];
    }

    return rawItems.whereType<Map>().map((rawItem) {
      final item = Map<String, dynamic>.from(rawItem);
      final storeId = item['store_id']?.toString() ?? '';
      final store = storesById[storeId];
      final quantity = _intValue(item['quantity'], fallback: 1);
      final unitPrice = _doubleValue(item['unit_price']);
      return {
        ...item,
        'product_name': item['product_name']?.toString() ?? 'Product',
        'photo_url': item['photo_url']?.toString() ?? '',
        'quantity': quantity,
        'unit_price': unitPrice,
        'subtotal':
            _doubleValue(item['subtotal'], fallback: unitPrice * quantity),
        'store_name':
            store?['business_name']?.toString() ?? 'Store unavailable',
        'store_photo_url': store?['photo_url']?.toString() ?? '',
      };
    }).toList();
  }

  double _doubleValue(dynamic value, {double fallback = 0.0}) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  int _intValue(dynamic value, {int fallback = 0}) {
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  bool _isUuid(String value) {
    return RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(value);
  }
}
