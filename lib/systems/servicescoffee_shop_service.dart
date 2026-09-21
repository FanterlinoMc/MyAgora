import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../Models/product.dart';
import '../services/supabase/database/db_service.dart';
import '../services/supabase/database/repositories/analytics_repository.dart';
import '../services/supabase/database/repositories/order_repository.dart';
import '../services/supabase/database/repositories/product_repository.dart';
import '../services/supabase/database/repositories/user_repository.dart';
import 'analytics_dashboard.dart';
import 'models.dart';
import 'table_models.dart';

class CoffeeShopService {
  CoffeeShopService();

  final _db = SupabaseDBService();
  final _orders = OrderRepository();
  final _products = ProductRepository();
  final _analytics = AnalyticsRepository();
  final _users = UserRepository();
  final _client = Supabase.instance.client;
  final _uuid = const Uuid();

  static const _storesTable = 'stores';
  static const _productsTable = 'products';
  static const _inStoreProductsTable = 'in_store_products';
  static const _cartItemsTable = 'cart_items';
  static const _ordersTable = 'orders';
  static const _orderItemsTable = 'order_items';
  static const _tablesTable = 'tables';
  static const _tableOrdersTable = 'table_orders';
  static const _userOrdersTable = 'user_orders';
  static const _storeOrdersTable = 'store_orders';

  bool _blank(String? value) => value == null || value.trim().isEmpty;
  bool _isRlsWriteError(Object error) =>
      error is PostgrestException &&
      (error.code == '42501' ||
          error.message.toLowerCase().contains('row-level security'));
  bool _isOrderItemsRlsError(Object error) {
    final message = error.toString().toLowerCase();
    return _isRlsWriteError(error) && message.contains('order_items');
  }

  /// PostgREST's "no such column" (PGRST204, from its schema cache) or
  /// Postgres's (42703), naming [column]. Used to write a column a migration
  /// adds on both sides of that migration.
  bool _isMissingColumnError(Object error, String column) {
    if (error is! PostgrestException) return false;
    final code = error.code ?? '';
    if (code != 'PGRST204' && code != '42703') return false;
    final text = '${error.message} ${error.details ?? ''} ${error.hint ?? ''}'
        .toLowerCase();
    return text.contains(column.toLowerCase());
  }

  Future<CoffeeShop?> getStore(String storeId) async {
    if (_blank(storeId)) return null;
    final row = await _db.selectOne(table: _storesTable, id: storeId);
    return row == null ? null : _mapStore(row);
  }

  Stream<CoffeeShop?> getStoreStream(String storeId) {
    if (_blank(storeId)) return Stream.value(null);
    return _client.from(_storesTable).stream(primaryKey: const ['id']).map((
      rows,
    ) {
      final match = rows.cast<Map<String, dynamic>?>().firstWhere(
        (row) => row?['id']?.toString() == storeId,
        orElse: () => null,
      );
      return match == null ? null : _mapStore(match);
    });
  }

  Future<List<MenuCategory>> getCategories(String storeId) async {
    final items = await getMenuItems(storeId);
    final names = await _resolveCategoryNames(storeId, items);
    return [
      for (var i = 0; i < names.length; i++)
        MenuCategory(
          id: names[i],
          storeId: storeId,
          name: names[i],
          order: i,
        ),
    ];
  }

  Stream<List<MenuCategory>> getCategoriesStream(String storeId) {
    return getMenuItemsStream(storeId).asyncMap((items) async {
      final names = await _resolveCategoryNames(storeId, items);
      return [
        for (var i = 0; i < names.length; i++)
          MenuCategory(
            id: names[i],
            storeId: storeId,
            name: names[i],
            order: i,
          ),
      ];
    });
  }

  Future<List<MenuItem>> getMenuItems(String storeId) async {
    if (_blank(storeId)) return [];
    final visible = await _loadVisibleMenuProducts(storeId);
    return [
      for (var i = 0; i < visible.length; i++) _toMenuItem(visible[i], i),
    ];
  }

  Stream<List<MenuItem>> getMenuItemsStream(String storeId) {
    if (_blank(storeId)) return Stream.value(const <MenuItem>[]);
    return _client
        .from(_inStoreProductsTable)
        .stream(primaryKey: const ['id'])
        .asyncMap((rows) async {
          final products = List<Map<String, dynamic>>.from(rows)
              .where((row) => _storeIdFromRow(row) == storeId)
              .map(ProductModel.fromMap)
              .toList();
          if (products.isEmpty) {
            return _loadVisibleMenuProducts(storeId);
          }
          return _visibleProducts(products);
        })
        .map((products) {
          return [
            for (var i = 0; i < products.length; i++)
              _toMenuItem(products[i], i),
          ];
        });
  }

  Future<List<MenuItem>> getMenuItemsByCategory(
    String storeId,
    String categoryId,
  ) async {
    final items = await getMenuItems(storeId);
    final normalized = categoryId.trim().toLowerCase();
    if (normalized.isEmpty) return items;
    return items
        .where((item) => item.categoryId.trim().toLowerCase() == normalized)
        .toList();
  }

  Stream<List<MenuItem>> getMenuItemsByCategoryStream(
    String storeId,
    String categoryId,
  ) {
    final normalized = categoryId.trim().toLowerCase();
    return getMenuItemsStream(storeId).map((items) {
      if (normalized.isEmpty) return items;
      return items
          .where((item) => item.categoryId.trim().toLowerCase() == normalized)
          .toList();
    });
  }

  Future<bool> addItemToCart({
    required String storeId,
    required String tableId,
    required String userId,
    required CartItem item,
  }) async {
    if (_blank(storeId) || _blank(tableId) || _blank(userId)) return false;

    await _users.ensureUserExists(
      userId,
      email: _client.auth.currentUser?.email,
    );

    final existing = await _loadCartRows(
      storeId: storeId,
      tableId: tableId,
      userId: userId,
    );
    final duplicate = existing.cast<Map<String, dynamic>?>().firstWhere(
      (row) =>
          row != null &&
          row['product_id']?.toString() == item.menuItemId &&
          mapEquals(
            _stringMap(_metadata(row)['customizations']),
            item.customizations,
          ),
      orElse: () => null,
    );

    if (duplicate != null) {
      await _db.update(
        table: _cartItemsTable,
        data: {
          'quantity': _int(duplicate['quantity'], 1) + item.quantity,
          'price': item.basePrice,
          'metadata': {
            ..._metadata(duplicate),
            'table_id': tableId,
            'customizations': item.customizations ?? const <String, String>{},
          },
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        filters: {'id': duplicate['id']},
        returnData: false,
      );
      return true;
    }

    await _db.insert(
      table: _cartItemsTable,
      data: {
        'id': _blank(item.cartItemId) ? _uuid.v4() : item.cartItemId,
        'user_id': userId,
        'store_id': storeId,
        'product_id': item.menuItemId,
        'quantity': item.quantity,
        'price': item.basePrice,
        'metadata': {
          'table_id': tableId,
          'customizations': item.customizations ?? const <String, String>{},
          'source': 'pos_in_store',
        },
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      returnData: false,
    );
    return true;
  }

  Future<List<CartItem>> getCartItems(
    String storeId,
    String tableId,
    String userId,
  ) async {
    final rows = await _loadCartRows(
      storeId: storeId,
      tableId: tableId,
      userId: userId,
    );
    final items = <CartItem>[];
    for (final row in rows) {
      items.add(await _cartItemFromRow(row, tableId));
    }
    return items;
  }

  Stream<List<CartItem>> getCartStream(
    String storeId,
    String tableId,
    String userId,
  ) {
    if (_blank(storeId) || _blank(tableId) || _blank(userId)) {
      return Stream.value(const <CartItem>[]);
    }
    return _client
        .from(_cartItemsTable)
        .stream(primaryKey: const ['id'])
        .asyncMap((rows) async {
          final filtered = List<Map<String, dynamic>>.from(rows)
              .where((row) => row['user_id']?.toString() == userId)
              .where((row) => row['store_id']?.toString() == storeId)
              .where((row) => _tableIdFromCartRow(row) == tableId)
              .toList()
            ..sort((a, b) => _date(b['updated_at']).compareTo(_date(a['updated_at'])));
          final items = <CartItem>[];
          for (final row in filtered) {
            items.add(await _cartItemFromRow(row, tableId));
          }
          return items;
        });
  }

  Future<void> updateCartItemQuantity({
    required String storeId,
    required String tableId,
    required String userId,
    required String cartItemId,
    required int quantity,
  }) async {
    if (_blank(cartItemId)) return;
    if (quantity <= 0) {
      await removeItemFromCart(
        storeId: storeId,
        tableId: tableId,
        userId: userId,
        cartItemId: cartItemId,
      );
      return;
    }
    await _db.update(
      table: _cartItemsTable,
      data: {
        'quantity': quantity,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      filters: {'id': cartItemId},
      returnData: false,
    );
  }

  Future<void> removeItemFromCart({
    required String storeId,
    required String tableId,
    required String userId,
    required String cartItemId,
  }) async {
    if (_blank(cartItemId)) return;
    await _db.delete(table: _cartItemsTable, filters: {'id': cartItemId});
  }

  Future<void> saveCart({
    required String storeId,
    required String tableId,
    required String userId,
    required List<CartItem> items,
    String? customerName,
    dynamic notes,
    String? existingOrderId,
  }) async {
    final current = await _loadCartRows(
      storeId: storeId,
      tableId: tableId,
      userId: userId,
    );

    if (items.isEmpty) {
      for (final row in current) {
        final id = row['id']?.toString();
        if (!_blank(id)) {
          await _db.delete(table: _cartItemsTable, filters: {'id': id!});
        }
      }
      return;
    }

    final keepIds = <String>{};
    for (final item in items) {
      final cartId = _blank(item.cartItemId) ? _uuid.v4() : item.cartItemId;
      keepIds.add(cartId);
      await _db.upsert(
        table: _cartItemsTable,
        data: {
          'id': cartId,
          'user_id': userId,
          'store_id': storeId,
          'product_id': item.menuItemId,
          'quantity': item.quantity,
          'price': item.basePrice,
          'metadata': {
            'table_id': tableId,
            'customizations': item.customizations ?? const <String, String>{},
            if (!_blank(customerName)) 'customer_name': customerName,
            if (notes != null && notes.toString().trim().isNotEmpty)
              'notes': notes.toString().trim(),
            if (!_blank(existingOrderId)) 'existing_order_id': existingOrderId,
          },
          'created_at': item.createdAt.toUtc().toIso8601String(),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        onConflict: 'id',
        returnData: false,
      );
    }

    for (final row in current) {
      final id = row['id']?.toString();
      if (!_blank(id) && !keepIds.contains(id)) {
        await _db.delete(table: _cartItemsTable, filters: {'id': id!});
      }
    }
  }

  /// The one money write for a table order. Returns the id of the order the
  /// round landed on, which differs from [existingOrderId] when that order
  /// could not take more items and a new one was started.
  ///
  /// [items] is THIS round's cart only. Both paths merge it with the lines
  /// already on the order and keep each recorded subtotal.
  ///
  /// 1. `pos_submit_order` (backend, `20260915_pos_submit_order.sql`): one
  ///    transaction that applies the this-table-and-still-open guard, prices
  ///    new lines from `products.price`, merges by product + customisations +
  ///    unit price (the same key as [_orderMergeKey]), and writes `orders`,
  ///    `order_items`, `user_orders`, `store_orders` and `table_orders`. A
  ///    refusal comes back as an envelope with `success: false`, which is
  ///    thrown as [PosOrderRejected] and never falls back: the function ran
  ///    and rolled back.
  /// 2. Not deployed (PGRST202 / PGRST203 / 42883, raised before any body
  ///    runs; a 42883 inside the deployed body is caught by its own EXCEPTION
  ///    clause and returned as `pos_order_internal_failure`): today's direct
  ///    writes, unchanged ([_createOrderDirect]).
  ///
  /// [idempotencyKey] is one UUID per send, reused by the caller when that
  /// same send is retried after a transport failure, so a lost response
  /// cannot add the round twice. The direct path ignores it.
  ///
  /// [qrToken] is the table's code from the scanned link (`qr=`). The server
  /// requires it from a guest and exempts the store's owner, so the till may
  /// pass null. A wrong or missing one is `invalid_table_token`, a refusal like
  /// any other: no fallback. The direct path cannot check it.
  Future<String> createOrder({
    required String storeId,
    required String tableId,
    required String userId,
    required List<CartItem> items,
    String? customerName,
    dynamic notes,
    String? existingOrderId,
    String? idempotencyKey,
    String? qrToken,
  }) async {
    // Before either path: `pos_submit_order` links `user_orders` only to a
    // user that has a `users` row.
    await _users.ensureUserExists(
      userId,
      email: _client.auth.currentUser?.email,
    );

    dynamic response;
    try {
      response = await _db.rpc(
        functionName: 'pos_submit_order',
        params: <String, dynamic>{
          'p_store_id': storeId,
          'p_table_id': tableId,
          'p_items': posSubmitItemsPayload(items),
          'p_order_id': _blank(existingOrderId) ? null : existingOrderId!.trim(),
          'p_customer_name': _blank(customerName) ? null : customerName!.trim(),
          // null keeps the order's notes, '' clears them: the same rule as the
          // direct path's `notes?.toString().trim() ?? existing notes`.
          'p_notes': notes?.toString().trim(),
          'p_idempotency_key':
              _blank(idempotencyKey) ? null : idempotencyKey!.trim(),
          'p_qr_token': _blank(qrToken) ? null : qrToken!.trim(),
        },
      );
    } catch (error) {
      if (!_isMissingFunctionSignature(error)) rethrow;
      debugPrint(
        'pos_submit_order is not deployed (${(error as PostgrestException).code}); '
        'writing in-store order directly. Apply 20260915_pos_submit_order.sql '
        'to get order_items and the order links.',
      );
      return _createOrderDirect(
        storeId: storeId,
        tableId: tableId,
        userId: userId,
        items: items,
        customerName: customerName,
        notes: notes,
        existingOrderId: existingOrderId,
      );
    }

    final orderId = posSubmitOrderIdFromResponse(response);
    await _updateTable(tableId, status: 'occupied', activeOrderId: orderId);
    return orderId;
  }

  /// PostgREST cannot find the function (PGRST202), finds two overloads
  /// (PGRST203), or Postgres has no such signature (42883). Same test as
  /// commerce's `OrderRepository._isMissingFunctionSignature`.
  bool _isMissingFunctionSignature(Object error) {
    if (error is! PostgrestException) return false;
    final code = error.code ?? '';
    if (code == 'PGRST202' || code == 'PGRST203' || code == '42883') {
      return true;
    }
    final text = '${error.message} ${error.hint ?? ''}'.toLowerCase();
    return text.contains('could not find the function') ||
        text.contains('schema cache') ||
        (text.contains('function') && text.contains('does not exist'));
  }

  /// Today's direct writes, used only while `pos_submit_order` is not
  /// deployed. Unchanged: the guard, the merge, the `orders` upsert, the
  /// RLS-tolerant artifacts, the `table_orders` mirror and the table flag.
  Future<String> _createOrderDirect({
    required String storeId,
    required String tableId,
    required String userId,
    required List<CartItem> items,
    String? customerName,
    dynamic notes,
    String? existingOrderId,
  }) async {
    // An attached order is only usable if it is THIS table's and still open.
    //
    // `currentOrderProvider` is a session-wide `StateProvider<String?>` that
    // nothing clears, so a till that sent table 3 and then opened table 7's
    // cart arrived here with table 3's id — and this method would have
    // rewritten table 3's row with table 7's items and flipped its
    // `metadata.table_id`. The guard belongs here rather than in the screen
    // because every caller writes money through this one method.
    //
    // A closed order is refused for the same reason: reusing a completed id
    // would reopen a settled bill as 'pending' and overwrite what it recorded.
    var orderId = !_blank(existingOrderId) ? existingOrderId! : _uuid.v4();
    var existing = await _orders.getOrderById(orderId);
    if (existing != null) {
      final belongsToThisTable = _tableIdFromOrderRow(existing) == tableId;
      final stillOpen = _activeStatus(existing['status']?.toString());
      if (!belongsToThisTable || !stillOpen) {
        orderId = _uuid.v4();
        existing = null;
      }
    }

    // A second round ADDS to the bill; it does not replace it.
    //
    // This used to write `items` and `total_price` from the current cart
    // alone, and `_replaceOrderItems` deletes and re-inserts every row — while
    // the cart is emptied after each send. So "add more items" charged the
    // table for the new round only and silently dropped the first. The prior
    // lines are read back off the order and merged by product + customisation,
    // so the same drink ordered twice becomes one line of two.
    final priorLines = _cartItemsFromOrderRow(existing, tableId);
    final lines =
        priorLines.isEmpty ? items : _mergeOrderLines(priorLines, items);

    final metadata = _metadata(existing);
    final payloadItems = lines.map(_orderItemPayload).toList();
    final total = lines.fold<double>(0.0, (sum, item) => sum + item.total);
    final status = _activeStatus(existing?['status']?.toString())
        ? _normalizeStatus(existing?['status']?.toString())
        : 'pending';
    final nowIso = DateTime.now().toUtc().toIso8601String();
    // The order stays whoever opened it. Writing the sender here meant a till
    // adding a round to a guest's order took the order away from the guest:
    // `orders_user_access` shows a row to its `user_id` (or the store owner),
    // so the guest's status page lost it. `existing` is null for a new order
    // and for an attach the guard above refused, so those take the sender.
    final existingUserId = existing?['user_id']?.toString();
    final orderUserId = _blank(existingUserId) ? userId : existingUserId!;
    final orderData = <String, dynamic>{
      'id': orderId,
      'user_id': orderUserId,
      'store_id': storeId,
      'order_number': existing?['order_number']?.toString().trim().isNotEmpty ==
              true
          ? existing!['order_number']
          : 'IN-${orderId.substring(0, 8).toUpperCase()}',
      'status': status,
      'total_price': total,
      'items': payloadItems,
      'delivery_address': '',
      'notes':
          notes?.toString().trim() ?? existing?['notes']?.toString() ?? '',
      'order_type': 'in_store',
      'payment_method': existing?['payment_method']?.toString() ?? 'cash',
      'metadata': {
        ...metadata,
        'table_id': tableId,
        'item_count': lines.length,
        if (!_blank(customerName))
          'customer_name': customerName!.trim()
        else if (!_blank(metadata['customer_name']?.toString()))
          'customer_name': metadata['customer_name'].toString(),
        'source': 'pos_in_store',
      },
      if (existing == null) 'created_at': nowIso,
      'updated_at': nowIso,
    };

    try {
      await _db.upsert(
        table: _ordersTable,
        data: orderData,
        onConflict: 'id',
        returnData: false,
      );
    } catch (error) {
      if (!_isOrderItemsRlsError(error)) {
        rethrow;
      }

      debugPrint(
        'Retrying in-store order upsert for $orderId without orders.items because order_items is protected by RLS.',
      );
      final fallbackOrderData = Map<String, dynamic>.from(orderData)
        ..remove('items');
      await _db.upsert(
        table: _ordersTable,
        data: fallbackOrderData,
        onConflict: 'id',
        returnData: false,
      );
    }

    await _syncProtectedOrderArtifacts(
      orderId: orderId,
      storeId: storeId,
      userId: userId,
      items: lines,
    );
    await _upsertTableOrder(
      orderId,
      storeId,
      tableId,
      payloadItems,
      total,
      'open',
      orderUserId: orderUserId,
    );
    await _updateTable(tableId, status: 'occupied', activeOrderId: orderId);
    return orderId;
  }

  Stream<List<Order>> getActiveOrdersStream(String storeId) {
    if (_blank(storeId)) return Stream.value(const <Order>[]);
    return _orders.observeStoreOrders(storeId).map(
      (rows) => rows
          .where(_isInStoreRow)
          .map(_orderFromRow)
          .where((order) => _activeStatus(order.status))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    );
  }

  Future<List<Order>> getOrders(String storeId) async {
    final rows = await _orders.getStoreOrders(storeId: storeId);
    return rows.where(_isInStoreRow).map(_orderFromRow).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Stream<List<Order>> getTableOrdersStream(String storeId, String tableId) {
    if (_blank(storeId) || _blank(tableId)) return Stream.value(const <Order>[]);
    return _orders.observeStoreOrders(storeId).map(
      (rows) => rows
          .where(_isInStoreRow)
          .where((row) => _tableIdFromOrderRow(row) == tableId)
          .map(_orderFromRow)
          .where((order) => _activeStatus(order.status))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    );
  }

  Stream<List<Order>> getOrderHistoryStream(String storeId, {String? tableId}) {
    if (_blank(storeId)) return Stream.value(const <Order>[]);
    return _orders.observeStoreOrders(storeId).map(
      (rows) => rows
          .where(_isInStoreRow)
          .where((row) => _blank(tableId) || _tableIdFromOrderRow(row) == tableId)
          .map(_orderFromRow)
          .where((order) => !_activeStatus(order.status))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
    );
  }

  Stream<AnalyticsData> getAnalyticsStream(String storeId) {
    if (_blank(storeId)) {
      return Stream.value(
        AnalyticsData(
          totalRevenue: 0.0,
          totalOrders: 0,
          averageOrderValue: 0.0,
          dailyRevenue: const {},
          dailyOrders: const {},
          mostOrderedItems: const [],
          todayRevenue: 0.0,
          todayOrders: 0,
          averageOrderTime: 0.0,
        ),
      );
    }

    return _orders.observeStoreOrders(storeId).asyncMap(
      (_) => _analytics.getStoreAnalytics(storeId),
    );
  }

  /// Whether the signed-in user owns [storeId] (`stores.owner_id`, TEXT).
  /// `pos_submit_order` exempts the owner from the table's QR token.
  Future<bool> isCurrentUserStoreOwner(String storeId) async {
    final userId = _client.auth.currentUser?.id;
    if (_blank(userId) || _blank(storeId)) return false;
    final row = await _client
        .from(_storesTable)
        .select('id')
        .eq('id', storeId.trim())
        .eq('owner_id', userId!)
        .maybeSingle();
    return row != null;
  }

  Future<String?> getCurrentUsersPrimaryStoreId() async {
    final userId = _client.auth.currentUser?.id;
    if (_blank(userId)) {
      return null;
    }

    final store = await _client
        .from(_storesTable)
        .select('id')
        .eq('owner_id', userId!)
        .limit(1)
        .maybeSingle();

    return store?['id']?.toString();
  }

  Future<Order?> getOrder(String orderId) async {
    if (_blank(orderId)) return null;
    final row = await _orders.getOrderById(orderId);
    return row == null ? null : _orderFromRow(row);
  }

  Stream<Order?> getOrderStream(String orderId) {
    if (_blank(orderId)) return Stream.value(null);
    return _client.from(_ordersTable).stream(primaryKey: const ['id']).asyncMap((
      rows,
    ) {
      final exists = rows.any((row) => row['id']?.toString() == orderId);
      return exists ? getOrder(orderId) : Future.value(null);
    });
  }

  /// Moves one café order to [status], as the store's till.
  ///
  /// 1. `pos_set_order_status` (backend, `20260918_order_status_server_only.sql`):
  ///    store owner only, café orders only, open -> pending | preparing |
  ///    ready | completed | cancelled, a closed order is final, and the same
  ///    status is a success with a warning. It also writes the `table_orders`
  ///    mirror. A refusal (`success: false`) is thrown as
  ///    [PosOrderStatusRejected] and NEVER falls back: once that migration is
  ///    applied, its trigger silently keeps the old status on a direct
  ///    UPDATE, so a fallback would report a change that did not happen.
  /// 2. Not deployed (PGRST202 / PGRST203 / 42883, from the `rpc` call only):
  ///    today's direct UPDATE through commerce's `OrderRepository`.
  ///
  /// The table side effects below run only after one of those succeeded, so a
  /// refused change never closes the mirror row or frees the table.
  Future<void> updateOrderStatus(String orderId, String status) async {
    if (_blank(orderId) || _blank(status)) return;
    var resolved = status.trim().toLowerCase();
    dynamic response;
    var viaRpc = true;
    try {
      response = await _db.rpc(
        functionName: 'pos_set_order_status',
        params: <String, dynamic>{
          'p_order_id': orderId.trim(),
          'p_status': resolved,
        },
      );
    } catch (error) {
      if (!_isMissingFunctionSignature(error)) rethrow;
      debugPrint(
        'pos_set_order_status is not deployed (${(error as PostgrestException).code}); '
        'writing the order status directly.',
      );
      viaRpc = false;
    }
    if (viaRpc) {
      // Throws on a refusal; outside the catch above, so it cannot fall back.
      resolved = posSetOrderStatusFromResponse(response) ?? resolved;
    } else {
      await _orders.updateOrderStatus(orderId: orderId, newStatus: status);
    }
    final row = await _orders.getOrderById(orderId);
    final tableId = _tableIdFromOrderRow(row);
    if (_blank(tableId)) return;
    // The re-read can still carry the order just closed, so it is dropped here
    // by id rather than trusted to have caught up.
    final remaining = (await getActiveOrdersForTable(
      row?['store_id']?.toString() ?? '',
      tableId!,
    ))
        .where((order) => order.id != orderId)
        .toList();
    await _upsertTableOrder(
      orderId,
      row?['store_id']?.toString() ?? '',
      tableId,
      _listOfMaps(row?['items']),
      _double(row?['total_price']),
      _activeStatus(resolved)
          ? 'open'
          : resolved == 'cancelled'
          ? 'cancelled'
          : 'closed',
      // The ORDER's owner, read off the row — never the till's uid, which is
      // who is signed in here.
      orderUserId: row?['user_id']?.toString(),
    );
    if (!_activeStatus(resolved)) {
      // When other orders are still open, the table's active order becomes one
      // of THEM (the oldest, so the choice is stable). It used to be set to the
      // order that had just closed.
      String? nextActiveOrderId;
      if (remaining.isNotEmpty) {
        final oldest = remaining.reduce(
          (a, b) => b.createdAt.isBefore(a.createdAt) ? b : a,
        );
        nextActiveOrderId = oldest.id;
      }
      await _updateTable(
        tableId,
        status: remaining.isEmpty ? 'available' : 'occupied',
        activeOrderId: nextActiveOrderId,
        clearActiveOrderId: remaining.isEmpty,
      );
    }
  }

  Future<List<Order>> getActiveOrdersForTable(String storeId, String tableId) async {
    final rows = await _orders.getStoreOrders(storeId: storeId);
    return rows
        .where(_isInStoreRow)
        .where((row) => _tableIdFromOrderRow(row) == tableId)
        .map(_orderFromRow)
        .where((order) => _activeStatus(order.status))
        .toList();
  }

  Future<bool> processPayment(String orderId, double amount, String paymentMethod) async {
    if (_blank(orderId)) return false;
    await _db.update(
      table: _ordersTable,
      data: {
        'payment_method': paymentMethod,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      filters: {'id': orderId},
      returnData: false,
    );
    return true;
  }

  Future<void> assignWaiter(String orderId, String waiterName) async {
    final row = await _orders.getOrderById(orderId);
    if (row == null) return;
    final metadata = _metadata(row)..['waiter_name'] = waiterName;
    await _db.update(
      table: _ordersTable,
      data: {
        'metadata': metadata,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      filters: {'id': orderId},
      returnData: false,
    );
  }

  Future<String?> splitOrder(String orderId) async => null;

  Stream<List<CoffeeShopTable>> getTablesStream() {
    final userId = _client.auth.currentUser?.id;
    if (_blank(userId)) return Stream.value(const <CoffeeShopTable>[]);
    return _client.from(_storesTable).stream(primaryKey: const ['id']).asyncMap((
      stores,
    ) async {
      final storeIds = stores
          .where((row) => row['owner_id']?.toString() == userId)
          .map((row) => row['id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toList();
      if (storeIds.isEmpty) return <CoffeeShopTable>[];
      final rows = await _client.from(_tablesTable).select().inFilter('store_id', storeIds);
      return List<Map<String, dynamic>>.from(rows).map(CoffeeShopTable.fromMap).toList()
        ..sort((a, b) => a.tableNumber.compareTo(b.tableNumber));
    });
  }

  /// Completes every open order on the table, then frees it.
  ///
  /// Each order is tried on its own. If any of them was refused or failed,
  /// the table is NOT freed (each successful `updateOrderStatus` has already
  /// left it occupied or available from the orders still open) and
  /// [PosOrderStatusBatchFailed] is thrown with the counts and the first error.
  Future<bool> clearTable({required String storeId, required String tableId}) async {
    final activeOrders = await getActiveOrdersForTable(storeId, tableId);
    var completed = 0;
    Object? firstError;
    for (final order in activeOrders) {
      try {
        await updateOrderStatus(order.id, 'completed');
        completed++;
      } catch (error) {
        debugPrint('clearTable: order ${order.id} not completed: $error');
        firstError ??= error;
      }
    }
    if (firstError != null) {
      throw PosOrderStatusBatchFailed(
        succeeded: completed,
        total: activeOrders.length,
        firstError: firstError,
      );
    }
    await _updateTable(tableId, status: 'available', clearActiveOrderId: true);
    return true;
  }

  /// Takes payment for ONE tab and closes it (batch 2A, 2026-09-21).
  ///
  /// 1. `pos_close_tab` (backend's `20260922_pos_close_tab.sql`, NOT applied
  ///    on the live database as of 2026-09-21): the server works out what is
  ///    due, checks `Σ payments = due − discount` exactly, records the
  ///    settlement, stamps `closed_at`, completes the order and frees the
  ///    table when no other tab is open on it. A `success: false` envelope is
  ///    [PosTabRejected] — carrying the envelope's `data` (due, discount,
  ///    net, paid), so the sheet can re-price and ask again — and NEVER falls
  ///    back: the function ran and wrote nothing.
  /// 2. Not deployed (PGRST202 / PGRST203 / 42883, from the `rpc` call only):
  ///    today's path, `updateOrderStatus(orderId, 'completed')` through
  ///    `pos_set_order_status`, whose side effects free the table when this
  ///    was its last open tab (what `clearTable` did, per order). NOTHING of
  ///    the settlement is written anywhere on that path (see
  ///    [PosTabClosed.recorded]): the only client-writable home would be
  ///    `orders.metadata`, a direct PATCH that moves `updated_at` — the column
  ///    `cafe_trade_day_figures` reads as the close day — and a record Trade
  ///    could never tell from an audited one.
  ///
  /// [idempotencyKey] is one UUID per attempt, reused only to retry the SAME
  /// attempt after a transport failure.
  Future<PosTabClosed> closeTab({
    required String orderId,
    required List<Map<String, dynamic>> payments,
    required double discount,
    double? tendered,
    required String idempotencyKey,
  }) async {
    dynamic response;
    try {
      response = await _db.rpc(
        functionName: 'pos_close_tab',
        params: <String, dynamic>{
          'p_order_id': orderId.trim(),
          'p_payments': payments,
          'p_discount': discount,
          'p_tendered': tendered,
          'p_idempotency_key': idempotencyKey.trim(),
        },
      );
    } catch (error) {
      if (!_isMissingFunctionSignature(error)) rethrow;
      debugPrint(
        'pos_close_tab is not deployed (${(error as PostgrestException).code}); '
        'completing the tab through pos_set_order_status. No settlement is '
        'recorded until 20260922_pos_close_tab.sql is applied.',
      );
      await updateOrderStatus(orderId, 'completed');
      return const PosTabClosed.unrecorded();
    }
    return posCloseTabFromResponse(response);
  }

  /// Cancels ONE open tab, with the reason the counter gave (batch 2A).
  ///
  /// `pos_cancel_tab(p_order_id, p_reason)` first; the server stores the
  /// reason in `orders.metadata.cancel_reason` and frees the table when no
  /// other tab is open on it. A refusal is [PosTabRejected], never a
  /// fallback. Only PGRST202 / PGRST203 / 42883 fall back to
  /// `updateOrderStatus(orderId, 'cancelled')`, which records NO reason (the
  /// same no-direct-PATCH rule as [closeTab]); the result says so.
  Future<PosTabCancelled> cancelTab({
    required String orderId,
    required String reason,
  }) async {
    dynamic response;
    try {
      response = await _db.rpc(
        functionName: 'pos_cancel_tab',
        params: <String, dynamic>{
          'p_order_id': orderId.trim(),
          'p_reason': reason.trim(),
        },
      );
    } catch (error) {
      if (!_isMissingFunctionSignature(error)) rethrow;
      debugPrint(
        'pos_cancel_tab is not deployed (${(error as PostgrestException).code}); '
        'cancelling the tab through pos_set_order_status, without its reason.',
      );
      await updateOrderStatus(orderId, 'cancelled');
      return const PosTabCancelled(reasonRecorded: false);
    }
    return posCancelTabFromResponse(response);
  }

  Future<String?> reserveOrderForTable({
    required String storeId,
    required String tableId,
    required String userId,
  }) async {
    if (_blank(storeId) || _blank(tableId)) return null;
    await _updateTable(tableId, status: 'reserved');
    return _uuid.v4();
  }

  Future<List<Map<String, dynamic>>> _loadCartRows({
    required String storeId,
    required String tableId,
    required String userId,
  }) async {
    final rows = await _db.select(
      table: _cartItemsTable,
      filters: {'user_id': userId, 'store_id': storeId},
      ordering: [OrderOption(column: 'updated_at', ascending: false)],
    );
    return rows.where((row) => _tableIdFromCartRow(row) == tableId).toList();
  }

  Future<CartItem> _cartItemFromRow(Map<String, dynamic> row, String tableId) async {
    final product = await _products.getProductById(row['product_id']?.toString() ?? '');
    final metadata = _metadata(row);
    final quantity = _int(row['quantity'], 1);
    final basePrice = _double(row['price'], product?.price ?? 0.0);
    return CartItem(
      cartItemId: row['id']?.toString() ?? _uuid.v4(),
      menuItemId: row['product_id']?.toString() ?? '',
      storeId: row['store_id']?.toString() ?? product?.storeId ?? '',
      tableId: tableId,
      name: product?.name ?? metadata['name']?.toString() ?? 'Menu Item',
      basePrice: basePrice,
      quantity: quantity,
      total: basePrice * quantity,
      imageUrl: product?.photoUrl,
      customizations: _stringMap(metadata['customizations']),
      createdAt: _date(row['created_at']),
    );
  }

  Future<void> _replaceOrderItems(
    String orderId,
    String storeId,
    List<CartItem> items,
  ) async {
    final existing = await _db.select(
      table: _orderItemsTable,
      filters: {'order_id': orderId},
    );
    for (final row in existing) {
      final id = row['id']?.toString();
      if (!_blank(id)) {
        await _db.delete(table: _orderItemsTable, filters: {'id': id!});
      }
    }
    if (items.isEmpty) return;
    await _db.insertBatch(
      table: _orderItemsTable,
      data: items
          .map(
            (item) => {
              'id': _uuid.v4(),
              'order_id': orderId,
              'product_id': item.menuItemId,
              'store_id': storeId,
              'product_name': item.name,
              'unit_price': item.basePrice,
              'quantity': item.quantity,
              'subtotal': item.total,
              'metadata': {
                'table_id': item.tableId,
                'customizations': item.customizations ?? const <String, String>{},
                'photo_url': item.imageUrl,
              },
              'created_at': DateTime.now().toUtc().toIso8601String(),
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            },
          )
          .toList(),
      returnData: false,
    );
  }

  Future<void> _syncProtectedOrderArtifacts({
    required String orderId,
    required String storeId,
    required String userId,
    required List<CartItem> items,
  }) async {
    try {
      await _replaceOrderItems(orderId, storeId, items);
    } catch (error) {
      if (_isRlsWriteError(error)) {
        debugPrint(
          'Skipping order_items sync for in-store order $orderId because RLS denied the write.',
        );
      } else {
        rethrow;
      }
    }

    try {
      await _ensureOrderLinks(orderId, userId, storeId);
    } catch (error) {
      if (_isRlsWriteError(error)) {
        debugPrint(
          'Skipping order link sync for in-store order $orderId because RLS denied the write.',
        );
      } else {
        rethrow;
      }
    }
  }

  Future<void> _ensureOrderLinks(String orderId, String userId, String storeId) async {
    if (_looksLikeUuid(userId) &&
        !await _db.exists(
          table: _userOrdersTable,
          filters: {'user_id': userId, 'order_id': orderId},
        )) {
      await _db.insert(
        table: _userOrdersTable,
        data: {'id': _uuid.v4(), 'user_id': userId, 'order_id': orderId},
        returnData: false,
      );
    }

    if (!await _db.exists(
      table: _storeOrdersTable,
      filters: {'store_id': storeId, 'order_id': orderId},
    )) {
      await _db.insert(
        table: _storeOrdersTable,
        data: {'id': _uuid.v4(), 'store_id': storeId, 'order_id': orderId},
        returnData: false,
      );
    }
  }

  /// The `table_orders` mirror of an order. Runs AFTER the `orders` row is
  /// written, so nothing here may fail the send.
  ///
  /// * `user_id` is the ORDER's `orders.user_id` ([orderUserId]), never the
  ///   signed-in uid: `20260914_scope_cafe_guest_tables.sql` lets a guest
  ///   write only rows carrying their own id, and the till writes this row for
  ///   the guest from `updateOrderStatus`.
  /// * Before that migration the column does not exist (PGRST204 / 42703):
  ///   the write is retried once without it.
  /// * After it, a refused write is 42501 (the upsert's ON CONFLICT DO UPDATE
  ///   raises rather than matching 0 rows). It is logged and skipped, because
  ///   the order itself is already placed.
  /// * `created_at` is not sent: the column is `NOT NULL DEFAULT NOW()`, so an
  ///   insert stamps it and an update leaves it alone. Sending it rewrote it on
  ///   every round and every status change.
  Future<void> _upsertTableOrder(
    String orderId,
    String storeId,
    String tableId,
    List<Map<String, dynamic>> items,
    double total,
    String status, {
    String? orderUserId,
  }) async {
    final data = <String, dynamic>{
      'id': orderId,
      'table_id': tableId,
      'store_id': storeId,
      'status': status,
      'total_price': total,
      'items': items,
      'metadata': {'order_id': orderId, 'source': 'pos_in_store'},
      if (!_blank(orderUserId)) 'user_id': orderUserId!.trim(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };

    Future<void> write(Map<String, dynamic> payload) => _db.upsert(
      table: _tableOrdersTable,
      data: payload,
      onConflict: 'id',
      returnData: false,
    );

    try {
      try {
        await write(data);
      } catch (error) {
        // Checked BEFORE the RLS case, so a refused write is never mistaken
        // for an unmigrated column and retried.
        if (data.containsKey('user_id') &&
            _isMissingColumnError(error, 'user_id')) {
          debugPrint(
            'table_orders has no user_id column yet; retrying the mirror of '
            'in-store order $orderId without it.',
          );
          await write(Map<String, dynamic>.from(data)..remove('user_id'));
        } else {
          rethrow;
        }
      }
    } catch (error) {
      if (_isRlsWriteError(error)) {
        debugPrint(
          'Skipping table_orders mirror for in-store order $orderId because '
          'RLS denied the write: $error',
        );
        return;
      }
      rethrow;
    }
  }

  Future<void> _updateTable(
    String tableId, {
    String? status,
    String? activeOrderId,
    bool clearActiveOrderId = false,
  }) async {
    final existing = await _db.selectOne(table: _tablesTable, id: tableId);
    if (existing == null) return;
    final metadata = _metadata(existing);
    if (clearActiveOrderId) {
      metadata.remove('active_order_id');
    } else if (!_blank(activeOrderId)) {
      metadata['active_order_id'] = activeOrderId;
    }
    await _db.update(
      table: _tablesTable,
      data: {
        if (!_blank(status)) 'status': status,
        'metadata': metadata,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      filters: {'id': tableId},
      returnData: false,
    );
  }

  CoffeeShop _mapStore(Map<String, dynamic> row) => CoffeeShop(
    id: row['id']?.toString() ?? '',
    name: row['business_name']?.toString() ?? row['name']?.toString() ?? '',
    logoUrl: row['photo_url']?.toString() ?? row['logoUrl']?.toString(),
    address: row['address']?.toString(),
    isActive: row['is_active'] as bool? ?? row['isActive'] as bool? ?? true,
    createdAt: _date(row['created_at'] ?? row['createdAt']),
  );

  MenuItem _toMenuItem(ProductModel product, int order) => MenuItem(
    id: product.id,
    storeId: product.storeId,
    categoryId: _menuCategoryNameForProduct(product),
    name: product.name,
    description: product.description,
    price: product.price,
    imageUrl: product.photoUrl,
    isAvailable: product.isActive && product.quantity != 0,
    order: order,
    createdAt: product.createdAt,
    city: product.city,
    storeName: product.storeName,
    storeCategory: product.category,
    storephotoUrl: product.storePhotoUrl,
    quantity: product.quantity.toDouble(),
    latitude: product.latitude,
    longitude: product.longitude,
    hasOffer: product.hasOffer,
    offerText: product.offerText,
    rating: 0.0,
  );

  Future<List<ProductModel>> _loadVisibleMenuProducts(String storeId) async {
    try {
      final inStore = await _products.getStoreProducts(
        storeId: storeId,
        productType: 'IN_STORE',
      );
      if (inStore.isNotEmpty) {
        return _visibleProducts(inStore);
      }
    } catch (_) {}

    final rows = await _fetchRawStoreProducts(storeId);
    return _visibleProducts(rows);
  }

  Future<List<ProductModel>> _fetchRawStoreProducts(String storeId) async {
    final inStoreRows = await _db.select(
      table: _inStoreProductsTable,
      filters: {'store_id': storeId},
    );
    if (inStoreRows.isNotEmpty) {
      return inStoreRows.map(ProductModel.fromMap).toList();
    }

    final rows = await _db.select(
      table: _productsTable,
      filters: {'store_id': storeId},
    );
    return rows.map(ProductModel.fromMap).toList();
  }

  Future<List<String>> _resolveCategoryNames(
    String storeId,
    List<MenuItem> items,
  ) async {
    final names = items
        .map((item) => item.categoryId.trim())
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList();

    if (names.isEmpty) {
      names.addAll(await _configuredStoreCategories(storeId));
    }

    if (names.isEmpty && items.isNotEmpty) {
      names.add('General');
    }

    names.sort();
    return names;
  }

  Future<List<String>> _configuredStoreCategories(String storeId) async {
    try {
      final store = await _db.selectOne(table: _storesTable, id: storeId);
      if (store == null) {
        return const <String>[];
      }

      final configured = <String>[
        store['productType0']?.toString() ?? '',
        store['productType1']?.toString() ?? '',
        store['productType2']?.toString() ?? '',
        store['productType3']?.toString() ?? '',
      ].where((value) => value.trim().isNotEmpty).toSet().toList();

      if (configured.isNotEmpty) {
        return configured;
      }

      final rawCategories = store['category']?.toString() ?? '';
      return rawCategories
          .split(',')
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .toSet()
          .toList();
    } catch (_) {
      return const <String>[];
    }
  }

  String _menuCategoryNameForProduct(ProductModel product) {
    final category = product.category.trim();
    if (category.isNotEmpty) {
      return category;
    }

    final type = _normalizedType(product.productType);
    if (type == 'IN_STORE') {
      return 'In-Store';
    }
    if (type == 'DELIVERY') {
      return 'Delivery';
    }
    return 'General';
  }

  String _storeIdFromRow(Map<String, dynamic> row) =>
      row['store_id']?.toString() ?? row['storeId']?.toString() ?? '';

  /// What a guest at the table, and the counter's own grid, may see.
  ///
  /// `isAvailable` is the café's one availability flag (café spec §6, §12.4:
  /// "Off = off the till and the QR, until a human puts it back"), written by
  /// the menu manager (`cafe/cafe_menu_manager.dart`) and, once
  /// `20260920_cafe_item_options.sql` is applied, forced false by the server
  /// on a zero-stock in-store item. It is read as "not false", the same shape
  /// commerce's cart reconciliation uses, because `is_available` is null on
  /// rows written before the column had a writer and a null must stay ON.
  /// `isActive` stays the catalogue's listing flag, which is a different
  /// thing and is not what this screen's switch writes.
  List<ProductModel> _visibleProducts(List<ProductModel> products) {
    final inStore = products
        .where((product) =>
            product.isActive &&
            product.isAvailable &&
            _normalizedType(product.productType) == 'IN_STORE')
        .toList();
    final visible = inStore.isNotEmpty
        ? inStore
        : products
            .where((product) => product.isActive && product.isAvailable)
            .toList();
    visible.sort((a, b) => a.name.compareTo(b.name));
    return visible;
  }

  bool _isInStoreRow(Map<String, dynamic> row) {
    final orderType = row['order_type']?.toString().trim().toLowerCase() ?? '';
    final metadata = _metadata(row);
    return orderType == 'in_store' ||
        metadata['source']?.toString() == 'pos_in_store' ||
        _tableIdFromOrderRow(row) != null;
  }

  Order _orderFromRow(Map<String, dynamic> row) {
    final metadata = _metadata(row);
    final rawItems = _listOfMaps(row['items_detail']).isNotEmpty
        ? row['items_detail']
        : row['items'];
    final items = _listOfMaps(rawItems).map(_orderCartItemFromRow).toList();
    return Order(
      id: row['id']?.toString() ?? '',
      storeId: row['store_id']?.toString() ?? '',
      tableId: _tableIdFromOrderRow(row) ?? '',
      userId: row['user_id']?.toString() ?? '',
      customerName: metadata['customer_name']?.toString() ?? row['customer_name']?.toString(),
      waiterName: metadata['waiter_name']?.toString(),
      items: items,
      total: _double(row['total_price'], _double(row['total'])),
      notes: row['notes']?.toString(),
      status: _normalizeStatus(row['status']?.toString()),
      createdAt: _date(row['created_at'] ?? row['createdAt']),
      updatedAt: row['updated_at'] != null || row['updatedAt'] != null
          ? _date(row['updated_at'] ?? row['updatedAt'])
          : null,
    );
  }

  CartItem _orderCartItemFromRow(Map<String, dynamic> row) {
    final quantity = _int(row['quantity'], 1);
    final price = _double(row['unit_price'], _double(row['price']));
    return CartItem(
      cartItemId: row['id']?.toString() ?? _uuid.v4(),
      menuItemId: row['product_id']?.toString() ?? row['productId']?.toString() ?? '',
      storeId: row['store_id']?.toString() ?? row['storeId']?.toString() ?? '',
      tableId: row['table_id']?.toString() ?? row['tableId']?.toString() ?? '',
      name: row['product_name']?.toString() ?? row['name']?.toString() ?? 'Menu Item',
      basePrice: price,
      quantity: quantity,
      total: _double(row['subtotal'], price * quantity),
      imageUrl: row['photo_url']?.toString() ?? row['photoUrl']?.toString(),
      customizations: _stringMap(_metadata(row)['customizations']),
      createdAt: _date(row['created_at'] ?? row['createdAt']),
    );
  }

  /// The lines already on an order, rebuilt from the row it was written as.
  ///
  /// Read from `orders.items`, which `_orderItemPayload` wrote — the same
  /// shape, so this is its inverse. `order_items` is the other copy, but it is
  /// behind RLS that the till is allowed to fail on (see
  /// `_syncProtectedOrderArtifacts`), so the row's own column is the source
  /// that is always readable by whoever just read the order.
  ///
  /// Returns empty for a new order, which makes a first round merge with
  /// nothing and behave exactly as it did before.
  List<CartItem> _cartItemsFromOrderRow(
    Map<String, dynamic>? row,
    String tableId,
  ) {
    final raw = row?['items'];
    if (raw is! List) return const <CartItem>[];

    final lines = <CartItem>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final payload = Map<String, dynamic>.from(entry);
      final quantity = (payload['quantity'] as num?)?.toInt() ?? 1;
      final unitPrice = (payload['unit_price'] as num?)?.toDouble() ?? 0.0;
      final subtotal = (payload['subtotal'] as num?)?.toDouble();
      final rawCustomizations = payload['metadata'] is Map
          ? (payload['metadata'] as Map)['customizations']
          : null;

      lines.add(
        CartItem(
          // Not a `cart_items` row — these lines are already on the order, and
          // nothing downstream of here reads this id.
          cartItemId: '',
          menuItemId: payload['product_id']?.toString() ?? '',
          storeId: payload['store_id']?.toString() ?? '',
          tableId: payload['table_id']?.toString() ?? tableId,
          name: payload['product_name']?.toString() ?? '',
          basePrice: unitPrice,
          quantity: quantity,
          // The recorded subtotal wins over unit × quantity: it is what the
          // bill already said, and recomputing it would silently reprice a
          // line whose product has changed price since.
          total: subtotal ?? unitPrice * quantity,
          imageUrl: payload['photo_url']?.toString(),
          customizations: rawCustomizations is Map
              ? rawCustomizations.map(
                  (key, value) => MapEntry(key.toString(), value.toString()),
                )
              : null,
          createdAt: DateTime.now(),
        ),
      );
    }
    return lines;
  }

  /// Two rounds of the same table's order, as one bill.
  ///
  /// Lines match on product AND customisations AND unit price, so a large oat
  /// latte and a small one stay separate while two identical drinks become one
  /// line of two.
  ///
  /// The unit price is in the key because the bill must not reprice what it
  /// already recorded. Without it, a second round after a price change merged
  /// the new units into the old line and charged them at the OLD price. Now a
  /// repriced product is its own line at the price it was sent at.
  ///
  /// A merged line's subtotal is the running subtotal plus the added line's
  /// own total, so a prior line's recorded subtotal is carried exactly, never
  /// recomputed from unit × quantity.
  List<CartItem> _mergeOrderLines(List<CartItem> prior, List<CartItem> added) {
    final merged = <String, CartItem>{};
    for (final line in <CartItem>[...prior, ...added]) {
      final key = _orderMergeKey(line);
      final running = merged[key];
      if (running == null) {
        merged[key] = line;
        continue;
      }
      merged[key] = running.copyWith(
        quantity: running.quantity + line.quantity,
        total: running.total + line.total,
      );
    }
    return merged.values.toList(growable: false);
  }

  /// [_orderLineKey] plus the unit price to the piastre. Fixed to two places
  /// because prior lines come back through JSON (`10` and `10.0` are one
  /// price).
  String _orderMergeKey(CartItem item) =>
      '${_orderLineKey(item)}|${item.basePrice.toStringAsFixed(2)}';

  String _orderLineKey(CartItem item) {
    final customizations = item.customizations ?? const <String, String>{};
    final names = customizations.keys.toList()..sort();
    final signature =
        names.map((name) => '$name=${customizations[name]}').join(',');
    return '${item.menuItemId}|$signature';
  }

  Map<String, dynamic> _orderItemPayload(CartItem item) => {
    'product_id': item.menuItemId,
    'store_id': item.storeId,
    'product_name': item.name,
    'unit_price': item.basePrice,
    'quantity': item.quantity,
    'subtotal': item.total,
    'photo_url': item.imageUrl,
    'table_id': item.tableId,
    'metadata': {'customizations': item.customizations ?? const <String, String>{}},
  };

  String _tableIdFromCartRow(Map<String, dynamic> row) {
    final metadata = _metadata(row);
    return metadata['table_id']?.toString() ??
        metadata['tableId']?.toString() ??
        row['table_id']?.toString() ??
        row['tableId']?.toString() ??
        '';
  }

  String? _tableIdFromOrderRow(Map<String, dynamic>? row) {
    if (row == null) return null;
    final metadata = _metadata(row);
    return metadata['table_id']?.toString() ??
        metadata['tableId']?.toString() ??
        row['table_id']?.toString() ??
        row['tableId']?.toString();
  }

  Map<String, dynamic> _metadata(Map<String, dynamic>? row) {
    final value = row?['metadata'];
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, item) => MapEntry(key.toString(), item));
    }
    return <String, dynamic>{};
  }

  List<Map<String, dynamic>> _listOfMaps(dynamic value) {
    if (value is! List) return const <Map<String, dynamic>>[];
    return value.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList();
  }

  Map<String, String>? _stringMap(dynamic value) {
    if (value is! Map) return null;
    final result = value.map((key, item) => MapEntry(key.toString(), item.toString()));
    return result.isEmpty ? null : result;
  }

  String _normalizedType(String? value) =>
      value?.trim().toUpperCase().replaceAll('-', '_') ?? '';

  String _normalizeStatus(String? value) {
    final normalized = value?.trim().toLowerCase() ?? 'pending';
    switch (normalized) {
      case 'confirmed':
      case 'pending':
      case 'preparing':
      case 'ready':
      case 'completed':
      case 'cancelled':
        return normalized;
      case 'delivered':
        return 'completed';
      default:
        return 'pending';
    }
  }

  bool _activeStatus(String? status) {
    final normalized = _normalizeStatus(status);
    return normalized != 'completed' && normalized != 'cancelled';
  }

  DateTime _date(dynamic value) {
    if (value is DateTime) return value;
    if (value is String && value.trim().isNotEmpty) {
      return DateTime.tryParse(value)?.toLocal() ?? DateTime.now();
    }
    return DateTime.now();
  }

  int _int(dynamic value, int fallback) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  double _double(dynamic value, [double fallback = 0.0]) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  bool _looksLikeUuid(String value) => RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  ).hasMatch(value);
}

/// A `pos_submit_order` envelope with `success: false`. The function ran and
/// rolled back every write, so nothing was stored and the caller must not
/// fall back to the direct path. [code] is the contract's error code; the
/// server's `message`/`action` are English only, so screens map [code] to
/// their own strings.
class PosOrderRejected implements Exception {
  const PosOrderRejected({
    required this.code,
    this.message = '',
    this.index,
    this.productId,
  });

  /// `unauthorized`, `invalid_request`, `empty_order`, `invalid_item`,
  /// `idempotency_key_conflict`, `store_not_found`, `store_closed`,
  /// `table_not_found`, `invalid_table_token`, `product_unavailable`,
  /// `pos_order_internal_failure`.
  final String code;
  final String message;

  /// `invalid_item`: the position of the refused line in the sent items.
  final int? index;

  /// `product_unavailable`: the refused product.
  final String? productId;

  @override
  String toString() => 'PosOrderRejected($code): $message';
}

/// A `pos_set_order_status` envelope with `success: false`. Nothing was
/// written, and the caller must not fall back to a direct UPDATE. [code] is
/// the contract's error code; the server's `message` is English only, so
/// screens map [code] to their own strings (`posOrderStatusErrorMessage` in
/// `pos/wall_display.dart`).
class PosOrderStatusRejected implements Exception {
  const PosOrderStatusRejected({required this.code, this.message = ''});

  /// `unauthorized`, `invalid_status`, `order_missing`, `store_only`,
  /// `not_cafe_order`, `order_finalized`, `pos_order_status_internal_failure`.
  final String code;
  final String message;

  @override
  String toString() => 'PosOrderStatusRejected($code): $message';
}

/// Some orders of a batch (`clearTable`) did not change. [firstError] is the
/// first failure, a [PosOrderStatusRejected] or a transport error.
class PosOrderStatusBatchFailed implements Exception {
  const PosOrderStatusBatchFailed({
    required this.succeeded,
    required this.total,
    required this.firstError,
  });

  final int succeeded;
  final int total;
  final Object firstError;

  @override
  String toString() =>
      'PosOrderStatusBatchFailed($succeeded of $total): $firstError';
}

/// The stored status from a `pos_set_order_status` response (`data.status`,
/// lower-cased; null when the envelope carries none), or
/// [PosOrderStatusRejected] for a refusal. A response that is not an envelope
/// is a [StateError]. Warnings (a same-status replay) are logged only.
String? posSetOrderStatusFromResponse(dynamic response) {
  if (response is! Map) {
    throw StateError('pos_set_order_status returned ${response.runtimeType}');
  }
  final envelope = Map<String, dynamic>.from(response);
  final warnings = envelope['warnings'];
  if (warnings is List && warnings.isNotEmpty) {
    debugPrint('pos_set_order_status warnings: ${warnings.join(' | ')}');
  }

  if (envelope['success'] != true) {
    final error = envelope['error'] is Map
        ? Map<String, dynamic>.from(envelope['error'] as Map)
        : const <String, dynamic>{};
    final code = error['code']?.toString().trim() ?? '';
    throw PosOrderStatusRejected(
      code: code.isEmpty ? 'unknown_error' : code,
      message: error['message']?.toString() ?? '',
    );
  }

  final data = envelope['data'];
  final stored =
      data is Map ? data['status']?.toString().trim().toLowerCase() ?? '' : '';
  return stored.isEmpty ? null : stored;
}

// ── Closing and cancelling a tab (batch 2A, 2026-09-21) ─────────────────────

/// A `pos_close_tab` / `pos_cancel_tab` envelope with `success: false`.
/// Nothing was written and the caller must not fall back. [due], [discount],
/// [net] and [paid] come from the envelope's top-level `data` where the
/// refusal carries it (`payments_mismatch`, `payments_required`,
/// `invalid_discount`): on the first two, [net] is authoritative and the
/// sheet re-prices from it.
class PosTabRejected implements Exception {
  const PosTabRejected({
    required this.code,
    this.message = '',
    this.due,
    this.discount,
    this.net,
    this.paid,
  });

  /// Close: `unauthorized`, `order_missing`, `idempotency_key_conflict`,
  /// `store_only`, `not_cafe_order`, `order_finalized` (the tab was
  /// cancelled), `tab_total_invalid`, `invalid_discount`, `invalid_payments`,
  /// `invalid_payment_method`, `payments_required`, `payments_mismatch`,
  /// `invalid_tendered`, `pos_close_tab_internal_failure`.
  /// Cancel: `unauthorized`, `order_missing`, `reason_required`,
  /// `invalid_reason`, `store_only`, `not_cafe_order`, `order_finalized`
  /// (already completed), `pos_cancel_tab_internal_failure`.
  final String code;
  final String message;
  final double? due;
  final double? discount;
  final double? net;
  final double? paid;

  @override
  String toString() => 'PosTabRejected($code): $message';
}

/// One recorded payment line.
class PosTabPayment {
  const PosTabPayment({required this.method, required this.amount});

  /// `cash`, `card` or `wallet`.
  final String method;
  final double amount;
}

/// What a close did.
class PosTabClosed {
  const PosTabClosed({
    required this.recorded,
    this.alreadyClosed = false,
    this.due,
    this.discount = 0,
    this.paid,
    this.payments = const <PosTabPayment>[],
    this.tendered,
    this.change = 0,
    this.tableFreed,
    this.tableReason,
    this.warnings = const <String>[],
  });

  /// The fallback: the tab was completed through `pos_set_order_status` and
  /// no settlement exists anywhere. Nothing may be shown as paid.
  const PosTabClosed.unrecorded()
      : recorded = false,
        alreadyClosed = false,
        due = null,
        discount = 0,
        paid = null,
        payments = const <PosTabPayment>[],
        tendered = null,
        change = 0,
        tableFreed = null,
        tableReason = null,
        warnings = const <String>[];

  /// True when the server stored the settlement (`orders.paid_total`,
  /// `payments`, …). False on the fallback, and for a tab the old path had
  /// already closed (`tab_closed_without_settlement`).
  final bool recorded;

  /// The tab was closed before this attempt; nothing was changed.
  final bool alreadyClosed;

  final double? due;
  final double discount;
  final double? paid;
  final List<PosTabPayment> payments;
  final double? tendered;
  final double change;

  /// `data.table.freed`, or null when the response carried no table.
  final bool? tableFreed;

  /// `data.table.reason`: null when freed, else `no_table`, `table_missing`,
  /// `other_tab_open` or `table_status_kept`.
  final String? tableReason;

  /// The warning CODES (the part before the colon).
  final List<String> warnings;
}

/// What a cancel did.
class PosTabCancelled {
  const PosTabCancelled({
    required this.reasonRecorded,
    this.alreadyCancelled = false,
    this.warnings = const <String>[],
  });

  /// False on the fallback: the tab was cancelled, its reason was not stored.
  final bool reasonRecorded;
  final bool alreadyCancelled;
  final List<String> warnings;
}

/// Warning codes from an envelope: `'<code>: <sentence>'` → `<code>`.
List<String> posEnvelopeWarningCodes(Map<String, dynamic> envelope) {
  final warnings = envelope['warnings'];
  if (warnings is! List) return const <String>[];
  return <String>[
    for (final warning in warnings)
      if (warning != null)
        warning.toString().split(':').first.trim().toLowerCase(),
  ].where((code) => code.isNotEmpty).toList();
}

double? _posEnvelopeDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '');
}

PosTabRejected _posTabRejection(Map<String, dynamic> envelope) {
  final error = envelope['error'] is Map
      ? Map<String, dynamic>.from(envelope['error'] as Map)
      : const <String, dynamic>{};
  // `data` sits BESIDE `error` on a refusal, not inside it.
  final data = envelope['data'] is Map
      ? Map<String, dynamic>.from(envelope['data'] as Map)
      : const <String, dynamic>{};
  final code = error['code']?.toString().trim() ?? '';
  return PosTabRejected(
    code: code.isEmpty ? 'unknown_error' : code,
    message: error['message']?.toString() ?? '',
    due: _posEnvelopeDouble(data['due']),
    discount: _posEnvelopeDouble(data['discount']),
    net: _posEnvelopeDouble(data['net']),
    paid: _posEnvelopeDouble(data['paid']),
  );
}

/// A `pos_close_tab` response read into [PosTabClosed], or [PosTabRejected]
/// for a refusal. Not an envelope: [StateError] (the close may have been
/// stored, so the caller keeps its key and a retry replays it).
PosTabClosed posCloseTabFromResponse(dynamic response) {
  if (response is! Map) {
    throw StateError('pos_close_tab returned ${response.runtimeType}');
  }
  final envelope = Map<String, dynamic>.from(response);
  final warnings = posEnvelopeWarningCodes(envelope);
  if (warnings.isNotEmpty) {
    debugPrint('pos_close_tab warnings: ${envelope['warnings']}');
  }
  if (envelope['success'] != true) throw _posTabRejection(envelope);

  final data = envelope['data'] is Map
      ? Map<String, dynamic>.from(envelope['data'] as Map)
      : const <String, dynamic>{};
  final table = data['table'] is Map
      ? Map<String, dynamic>.from(data['table'] as Map)
      : null;
  final payments = <PosTabPayment>[];
  final rawPayments = data['payments'];
  if (rawPayments is List) {
    for (final raw in rawPayments) {
      if (raw is! Map) continue;
      final method = raw['method']?.toString().trim().toLowerCase() ?? '';
      final amount = _posEnvelopeDouble(raw['amount']);
      if (method.isEmpty || amount == null) continue;
      payments.add(PosTabPayment(method: method, amount: amount));
    }
  }
  final alreadyClosed = warnings.contains('tab_already_closed') ||
      warnings.contains('tab_closed_without_settlement');
  final tableReason = table?['reason']?.toString().trim() ?? '';
  return PosTabClosed(
    recorded: data['settled'] == true,
    alreadyClosed: alreadyClosed,
    due: _posEnvelopeDouble(data['due']),
    discount: _posEnvelopeDouble(data['discount_total']) ?? 0,
    paid: _posEnvelopeDouble(data['paid_total']),
    payments: payments,
    tendered: _posEnvelopeDouble(data['tendered_total']),
    change: _posEnvelopeDouble(data['change_given']) ?? 0,
    tableFreed: table == null ? null : table['freed'] == true,
    tableReason: tableReason.isEmpty ? null : tableReason,
    warnings: warnings,
  );
}

/// A `pos_cancel_tab` response read into [PosTabCancelled], or
/// [PosTabRejected] for a refusal.
PosTabCancelled posCancelTabFromResponse(dynamic response) {
  if (response is! Map) {
    throw StateError('pos_cancel_tab returned ${response.runtimeType}');
  }
  final envelope = Map<String, dynamic>.from(response);
  final warnings = posEnvelopeWarningCodes(envelope);
  if (warnings.isNotEmpty) {
    debugPrint('pos_cancel_tab warnings: ${envelope['warnings']}');
  }
  if (envelope['success'] != true) throw _posTabRejection(envelope);
  return PosTabCancelled(
    reasonRecorded: true,
    alreadyCancelled: warnings.contains('tab_already_cancelled'),
    warnings: warnings,
  );
}

/// `p_items` for `pos_submit_order`: this round's lines in cart order, one
/// entry per line, not pre-merged (the server merges with the order). Prices
/// and names are not sent; the server reads them from `products`. Nothing is
/// dropped, so a server `error.index` points at the same position in [items].
List<Map<String, dynamic>> posSubmitItemsPayload(List<CartItem> items) => [
  for (final item in items)
    <String, dynamic>{
      'product_id': item.menuItemId.trim(),
      'quantity': item.quantity,
      'customizations': (item.customizations == null ||
              item.customizations!.isEmpty)
          ? null
          : Map<String, String>.from(item.customizations!),
    },
];

/// The order id from a `pos_submit_order` response, or [PosOrderRejected]
/// for a refusal. A success without an id, or a response that is not an
/// envelope, is a [StateError]: the send may have been stored, so the caller
/// keeps its idempotency key and a retry replays the stored response.
String posSubmitOrderIdFromResponse(dynamic response) {
  if (response is! Map) {
    throw StateError('pos_submit_order returned ${response.runtimeType}');
  }
  final envelope = Map<String, dynamic>.from(response);
  final warnings = envelope['warnings'];
  if (warnings is List && warnings.isNotEmpty) {
    debugPrint('pos_submit_order warnings: ${warnings.join(' | ')}');
  }

  if (envelope['success'] != true) {
    final error = envelope['error'] is Map
        ? Map<String, dynamic>.from(envelope['error'] as Map)
        : const <String, dynamic>{};
    final code = error['code']?.toString().trim() ?? '';
    final rawIndex = error['index'];
    throw PosOrderRejected(
      code: code.isEmpty ? 'unknown_error' : code,
      message: error['message']?.toString() ?? '',
      index: rawIndex is num
          ? rawIndex.toInt()
          : int.tryParse(rawIndex?.toString() ?? ''),
      productId: error['product_id']?.toString(),
    );
  }

  final data = envelope['data'];
  final id = data is Map ? data['id']?.toString().trim() ?? '' : '';
  if (id.isEmpty) {
    throw StateError('pos_submit_order succeeded without data.id');
  }
  return id;
}
