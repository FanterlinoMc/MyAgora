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
        // Read as a number, never via `toString()`: a parse of an absent key
        // would land on 0.0, and 0 is a fee the app would then claim it had
        // priced. Absent must stay absent all the way through the queue.
        deliveryFee: (payload['delivery_fee'] as num?)?.toDouble(),
        deliveryDistanceKm:
            (payload['delivery_distance_km'] as num?)?.toDouble(),
        // Same rule for the shopper's location: absent stays absent, so a
        // replay never sends a (0,0) the first attempt did not. A payload
        // queued by an older build has none of these four and replays as it
        // was sent.
        deliveryLat: (payload['delivery_lat'] as num?)?.toDouble(),
        deliveryLng: (payload['delivery_lng'] as num?)?.toDouble(),
        deliveryStreet: payload['delivery_street']?.toString(),
        deliveryArea: payload['delivery_area']?.toString(),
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
    String? paymentMethod,
    String? notes,
  }) async {
    try {
      await _userRepository.ensureUserExists(
        userId,
        email: Supabase.instance.client.auth.currentUser?.email,
      );

      // No `latitude` / `longitude`: `orders` has neither column
      // (20260314_init_schema.sql:172-185, and no later migration adds them),
      // so writing them, even as null, failed every insert with PGRST204.
      // This method has no live caller (see the commerce map's dead symbols).
      final data = {
        'id': orderId,
        'user_id': userId,
        'store_id': storeId,
        'order_number': orderNumber ?? orderId,
        'total_price': totalPrice,
        'status': status,
        'order_type': orderType,
        'delivery_address': deliveryAddress ?? '',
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

  /// Places the cart as an order.
  ///
  /// [deliveryFee] and [deliveryDistanceKm] are the figures the checkout
  /// screen actually priced, and they are sent ONLY when non-null. Null means
  /// "not priced" — the store has no coordinates, the shopper has no locatable
  /// address, or nothing in the cart needs delivering — and it is never
  /// substituted with 0, which would record a free delivery that was never
  /// offered.
  ///
  /// [deliveryLat] / [deliveryLng] are the shopper's location and are sent
  /// only as a pair of finite, non-zero numbers (see [_deliveryPointParams]).
  /// [deliveryStreet] / [deliveryArea] are the two halves of the address;
  /// [deliveryAddress] is still sent, as their combined text.
  ///
  /// THREE SIGNATURES, NEWEST FIRST ([_checkoutParamSets]):
  ///   1. 20260916: all of the above. The server prices the delivery from its
  ///      own store row and the shopper's location, and ignores the client fee.
  ///   2. 20260912: without the location and the address halves, so the
  ///      client-priced fee and the combined address are what is recorded.
  ///   3. Before 20260912: without the fee too.
  /// Each older set is tried only when the database rejected the previous
  /// call's SIGNATURE (PGRST202 / PGRST203 / 42883, before anything runs), so
  /// an order is never re-sent after it may have been written. See
  /// [_rpcNewestSignature].
  Future<MarketplaceOperationResult<Map<String, dynamic>>> checkoutCart({
    required String userId,
    required String orderType,
    String? deliveryAddress,
    String? paymentMethod,
    String? notes,
    String? idempotencyKey,
    double? deliveryFee,
    double? deliveryDistanceKm,
    double? deliveryLat,
    double? deliveryLng,
    String? deliveryStreet,
    String? deliveryArea,
  }) async {
    final safeKey = idempotencyKey ?? const Uuid().v4();

    try {
      await _userRepository.ensureUserExists(
        userId,
        email: Supabase.instance.client.auth.currentUser?.email,
      );

      final baseParams = <String, dynamic>{
        'p_user_id': userId,
        'p_order_type': orderType,
        'p_delivery_address': deliveryAddress,
        'p_payment_method': paymentMethod ?? 'cash',
        'p_notes': notes,
        'p_idempotency_key': safeKey,
      };

      final response = await _rpcNewestSignature(
        'marketplace_checkout',
        _checkoutParamSets(
          baseParams,
          deliveryFee: deliveryFee,
          deliveryDistanceKm: deliveryDistanceKm,
          deliveryLat: deliveryLat,
          deliveryLng: deliveryLng,
          deliveryStreet: deliveryStreet,
          deliveryArea: deliveryArea,
        ),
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
              // Written only when priced, so the retry sends exactly what this
              // attempt sent and an unpriced order stays unpriced.
              if (deliveryFee != null) 'delivery_fee': deliveryFee,
              if (deliveryDistanceKm != null)
                'delivery_distance_km': deliveryDistanceKm,
              // The 20260916 values, stored the same way so a replay walks
              // the same signatures with the same inputs.
              if (deliveryLat != null) 'delivery_lat': deliveryLat,
              if (deliveryLng != null) 'delivery_lng': deliveryLng,
              if (deliveryStreet != null) 'delivery_street': deliveryStreet,
              if (deliveryArea != null) 'delivery_area': deliveryArea,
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

  /// The "Buy now" path. Every delivery parameter behaves exactly as it does
  /// on [checkoutCart], including the walk down the older signatures.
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
    double? deliveryFee,
    double? deliveryDistanceKm,
    double? deliveryLat,
    double? deliveryLng,
    String? deliveryStreet,
    String? deliveryArea,
  }) async {
    final safeKey = idempotencyKey ?? const Uuid().v4();

    try {
      await _userRepository.ensureUserExists(
        userId,
        email: Supabase.instance.client.auth.currentUser?.email,
      );

      final baseParams = <String, dynamic>{
        'p_user_id': userId,
        'p_product_id': productId,
        'p_order_type': orderType,
        'p_quantity': quantity,
        'p_delivery_address': deliveryAddress,
        'p_payment_method': paymentMethod ?? 'cash',
        'p_notes': notes,
        'p_idempotency_key': safeKey,
      };

      final response = await _rpcNewestSignature(
        'marketplace_checkout_single_product',
        _checkoutParamSets(
          baseParams,
          deliveryFee: deliveryFee,
          deliveryDistanceKm: deliveryDistanceKm,
          deliveryLat: deliveryLat,
          deliveryLng: deliveryLng,
          deliveryStreet: deliveryStreet,
          deliveryArea: deliveryArea,
        ),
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

  /// Advances one order to [status], as the store.
  ///
  /// Prefers `marketplace_set_order_status`, which validates the transition
  /// server-side and answers in the same shape as the other marketplace RPCs.
  /// Where that function does not exist yet the write is done directly against
  /// `orders`, which RLS already permits for the store's owner.
  ///
  /// The direct path asks for the updated row back and treats an empty answer
  /// as a failure. This is the point of the method: a Postgres UPDATE that
  /// matches no row — because RLS did not admit the caller, or because the id
  /// is not an order — SUCCEEDS and reports nothing. Returning success there
  /// would tell a store it had advanced an order it never touched.
  ///
  /// Never throws: the caller is a button, and it gets a result to show.
  Future<MarketplaceOperationResult<Map<String, dynamic>>> setOrderStatus({
    required String orderId,
    required String status,
  }) async {
    try {
      final response = await _dbService.rpc(
        functionName: 'marketplace_set_order_status',
        params: <String, dynamic>{
          'p_order_id': orderId,
          'p_status': status,
        },
      );

      return MarketplaceOperationResult.fromMap(
        Map<String, dynamic>.from(response as Map),
        (rawData) =>
            rawData == null ? null : Map<String, dynamic>.from(rawData as Map),
      );
    } catch (error, stackTrace) {
      if (!_isMissingFunctionSignature(error)) {
        AppLogger.error(
          'Failed to set order status: $error',
          error,
          stackTrace,
        );
        return MarketplaceOperationResult.failure(
          code: 'order_status_failed',
          message: 'The order status could not be updated.',
          action: 'Check the connection and try again.',
        );
      }

      AppLogger.warning(
        'marketplace_set_order_status is not available; updating orders '
        'directly. Apply the order-status migration to get its validation.',
      );

      return _setOrderStatusDirectly(orderId: orderId, status: status);
    }
  }

  /// The un-migrated path for [setOrderStatus]: one guarded update, confirmed
  /// by the row it gives back.
  Future<MarketplaceOperationResult<Map<String, dynamic>>>
      _setOrderStatusDirectly({
    required String orderId,
    required String status,
  }) async {
    try {
      final rows = await _dbService.update(
        table: _ordersTable,
        data: {'status': status},
        filters: {'id': orderId},
      );

      if (rows == null || rows.isEmpty) {
        // Not an error from Postgres' point of view — simply no row this
        // caller is allowed to change.
        return MarketplaceOperationResult.failure(
          code: 'order_not_updated',
          message: 'That order could not be updated from this account.',
          action: 'Reopen the order and try again.',
        );
      }

      // A row back is not proof the status moved. Once
      // 20260918_order_status_server_only.sql is applied, its BEFORE UPDATE
      // trigger quietly keeps the stored status for every client write and
      // the row still comes back, unchanged. Success only when the row that
      // came back holds the status that was asked for.
      final row = Map<String, dynamic>.from(rows.first);
      final stored = (row['status'] ?? '').toString().trim().toLowerCase();
      if (stored != status.trim().toLowerCase()) {
        AppLogger.warning(
          'Direct order status update to "$status" left order $orderId at '
          '"$stored"; the database refused the change.',
        );
        return MarketplaceOperationResult.failure(
          code: 'order_not_updated',
          message: 'The order status was not changed.',
          action: 'Reopen the order and try again.',
        );
      }

      return MarketplaceOperationResult<Map<String, dynamic>>.success(row);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Direct order status update failed: $error',
        error,
        stackTrace,
      );
      return MarketplaceOperationResult.failure(
        code: 'order_status_failed',
        message: 'The order status could not be updated.',
        action: 'Check the connection and try again.',
      );
    }
  }

  /// No live caller. `latitude` / `longitude` were dropped for the reason
  /// given in [createOrder]: `orders` has no such columns.
  Future<void> updateOrderDelivery({
    required String orderId,
    required String deliveryAddress,
  }) async {
    await _dbService.update(
      table: _ordersTable,
      data: {
        'delivery_address': deliveryAddress,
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

  /// True when the database rejected the CALL ITSELF — no function of that
  /// name takes those arguments — rather than failing while running it.
  ///
  /// This is how an un-migrated database announces itself, and it is the one
  /// error worth retrying differently instead of reporting. Three shapes:
  ///
  ///   • `PGRST202` — PostgREST could not find the function with those
  ///     arguments in its schema cache. This is what an unknown
  ///     `p_delivery_fee` produces, and it is raised before anything runs.
  ///   • `PGRST203` — several overloads matched, which is what a partially
  ///     applied migration looks like. Calling without the new arguments
  ///     resolves it.
  ///   • `42883` — Postgres' own undefined_function.
  ///
  /// The text check is not belt-and-braces. `PostgrestException.fromJson`
  /// falls back to the HTTP status when the body carries no `code`, so a 404
  /// can arrive as `code: '404'` with the explanation only in the message.
  /// None of these phrases overlaps [_isTransientError]'s, so an order can
  /// never be both queued for retry and re-sent without its fee.
  bool _isMissingFunctionSignature(Object error) {
    if (error is! PostgrestException) {
      return false;
    }

    final code = error.code ?? '';
    if (code == 'PGRST202' || code == 'PGRST203' || code == '42883') {
      return true;
    }

    final text = '${error.message} ${error.hint ?? ''}'.toLowerCase();
    return text.contains('could not find the function') ||
        text.contains('schema cache') ||
        (text.contains('function') && text.contains('does not exist'));
  }

  /// The parameter sets for one checkout call, newest signature first:
  /// 20260916, then 20260912, then the pre-fee base. Sets that would send
  /// exactly the same names as the one before are dropped, so a pickup order
  /// (nothing but the base) is sent once and never retried.
  ///
  /// Nothing here substitutes a zero for a missing value. A fee, a distance,
  /// a street or an area that is null is left out, as before; the location
  /// goes in only through [_deliveryPointParams].
  List<Map<String, dynamic>> _checkoutParamSets(
    Map<String, dynamic> baseParams, {
    required double? deliveryFee,
    required double? deliveryDistanceKm,
    required double? deliveryLat,
    required double? deliveryLng,
    required String? deliveryStreet,
    required String? deliveryArea,
  }) {
    final street = deliveryStreet?.trim() ?? '';
    final area = deliveryArea?.trim() ?? '';

    final withClientFee = <String, dynamic>{
      ...baseParams,
      if (deliveryFee != null) 'p_delivery_fee': deliveryFee,
      if (deliveryDistanceKm != null)
        'p_delivery_distance_km': deliveryDistanceKm,
    };
    final withServerFee = <String, dynamic>{
      ...withClientFee,
      ..._deliveryPointParams(deliveryLat, deliveryLng),
      if (street.isNotEmpty) 'p_delivery_street': street,
      if (area.isNotEmpty) 'p_delivery_area': area,
    };

    // Equal length means equal names ONLY because each set is built from the
    // one below it (0916 ⊇ 0912 ⊇ base). Keep that shape: a set that is not a
    // superset of the next would be dropped here and its signature never
    // tried.
    final sets = <Map<String, dynamic>>[];
    for (final params in <Map<String, dynamic>>[
      withServerFee,
      withClientFee,
      baseParams,
    ]) {
      if (sets.isNotEmpty && sets.last.length == params.length) continue;
      sets.add(params);
    }
    return sets;
  }

  /// `p_delivery_lat` and `p_delivery_lng`, both or neither.
  ///
  /// Neither when either half is missing, zero (the schema's "no location",
  /// see checkout_data.dart) or not finite: NaN and Infinity cannot be
  /// encoded as JSON, and the server treats a half-known point as unpriced
  /// anyway.
  static Map<String, dynamic> _deliveryPointParams(double? lat, double? lng) {
    if (lat == null || lng == null) return const <String, dynamic>{};
    if (!lat.isFinite || !lng.isFinite) return const <String, dynamic>{};
    if (lat == 0 || lng == 0) return const <String, dynamic>{};
    return <String, dynamic>{'p_delivery_lat': lat, 'p_delivery_lng': lng};
  }

  /// Calls [functionName] with each of [paramSets] in turn, moving to the next
  /// only when the database rejected the previous call's signature
  /// ([_isMissingFunctionSignature]). Any other error, or a rejection of the
  /// last set, is rethrown to the caller exactly as a single call's would be.
  ///
  /// Safe to repeat: PGRST202 is raised before the function body runs, so
  /// nothing was written, and every set carries the same idempotency key,
  /// which would return the first order anyway if one had been. None of the
  /// signature phrases overlaps [_isTransientError]'s, so a call is never both
  /// walked down here and queued for retry by one error.
  Future<dynamic> _rpcNewestSignature(
    String functionName,
    List<Map<String, dynamic>> paramSets,
  ) async {
    for (var i = 0;; i++) {
      final params = paramSets[i];
      try {
        return await _dbService.rpc(functionName: functionName, params: params);
      } on PostgrestException catch (error) {
        final isLast = i >= paramSets.length - 1;
        if (isLast || !_isMissingFunctionSignature(error)) rethrow;

        final dropped = params.keys
            .where((key) => !paramSets[i + 1].containsKey(key))
            .join(', ');
        AppLogger.warning(
          '$functionName does not accept $dropped (${error.code}); retrying '
          'with the older signature. Until the checkout migrations in '
          'supabase/migrations are applied, the order is recorded without them.',
        );
      }
    }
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

      // Order-level names are left EMPTY when they cannot be resolved, never
      // filled with English. Every screen that prints them has a localised
      // fallback for an empty value (`orderStoreNameLabel` /
      // `orderProductNameLabel` on 2f and 4f, `l10n.customer` and
      // `CommerceFallbacks` on `/OrderPage`, a dropped field on `/OrderDetail`),
      // and an English word here was non-empty, so it defeated all of them.
      // The item-level names above keep their placeholders: the POS reads them
      // through `??`, which an empty string does not trigger.
      enriched.add({
        ...order,
        'items_detail': items,
        'product_name': order['product_name']?.toString() ??
            firstItem?['product_name']?.toString() ??
            '',
        'photo_url': order['photo_url']?.toString() ??
            firstItem?['photo_url']?.toString() ??
            '',
        'photoUrl': order['photoUrl']?.toString() ??
            firstItem?['photo_url']?.toString() ??
            '',
        'store_name': store?['business_name']?.toString() ??
            order['store_name']?.toString() ??
            '',
        'store_photo_url': store?['photo_url']?.toString() ?? '',
        'customer_name': customer?['name']?.toString() ?? '',
        'customer_email': customer?['email']?.toString() ?? '',
        // The store needs the number to reach the shopper; checkout saves it
        // to `users` for exactly that. `users_select_self_or_fulfilment`
        // (20260912_protect_user_contact.sql) lets the owner of a store this
        // user ordered from read the row, and a shopper reads their own. Any
        // other caller gets no row back from the select above, so this stays
        // empty rather than holding a placeholder.
        'customer_phone': customer?['phone']?.toString() ?? '',
        'userName': customer?['name']?.toString() ?? '',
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
