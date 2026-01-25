import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import 'analytics_dashboard.dart';
import 'firestore_structure_v2.dart';
import 'models.dart';
import 'servicestable_service.dart';
import 'table_models.dart';

class CoffeeShopService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final _uuid = const Uuid();

  /// Helper to wrap streams and catch errors, returning empty list on error
  Stream<List<MenuCategory>> _safeCategoriesStream(
      Stream<List<MenuCategory>> Function() streamBuilder) {
    return Stream<List<MenuCategory>>.multi((controller) {
      try {
        final stream = streamBuilder();
        stream.listen(
          (categories) => controller.add(categories),
          onError: (error, stackTrace) {
            debugPrint('Stream error in categories: $error');
            debugPrint('Stack trace: $stackTrace');
            controller.add(<MenuCategory>[]);
          },
          onDone: () => controller.close(),
        );
      } catch (e) {
        debugPrint('Exception creating categories stream: $e');
        controller.add(<MenuCategory>[]);
        controller.close();
      }
    });
  }

  /// Helper to wrap streams and catch errors, returning empty list on error
  Stream<List<MenuItem>> _safeMenuItemsStream(
      Stream<List<MenuItem>> Function() streamBuilder) {
    return Stream<List<MenuItem>>.multi((controller) {
      try {
        final stream = streamBuilder();
        stream.listen(
          (items) => controller.add(items),
          onError: (error, stackTrace) {
            debugPrint('Stream error in menu items: $error');
            debugPrint('Stack trace: $stackTrace');
            controller.add(<MenuItem>[]);
          },
          onDone: () => controller.close(),
        );
      } catch (e) {
        debugPrint('Exception creating menu items stream: $e');
        controller.add(<MenuItem>[]);
        controller.close();
      }
    });
  }

  // ==================== STORE OPERATIONS ====================
  Stream<CoffeeShop?> getStoreStream(String storeId) {
    return CoffeeShopFirestore.storeDoc(storeId).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      final data = snapshot.data() as Map<String, dynamic>?;
      if (data == null) return null;
      return CoffeeShop.fromMap({'id': snapshot.id, ...data});
    });
  }

  // ==================== MENU OPERATIONS ====================
  Stream<List<MenuCategory>> getCategoriesStream(String storeId) {
    if (storeId.trim().isEmpty) {
      return Stream.value([]);
    }
    return _safeCategoriesStream(() {
      // Get unique productTypes from products collection
      return CoffeeShopFirestore.productsByStore(storeId)
          .snapshots()
          .map((snapshot) {
        if (snapshot.docs.isEmpty) return <MenuCategory>[];

        // Extract unique productTypes
        final productTypes = <String>{};
        for (final doc in snapshot.docs) {
          final data = doc.data() as Map<String, dynamic>? ?? {};
          final productType = data['productType'] as String?;
          if (productType != null && productType.isNotEmpty) {
            productTypes.add(productType);
          }
        }

        // Convert to MenuCategory list
        final categories = productTypes.map((type) {
          return MenuCategory(
            id: type,
            storeId: storeId,
            name: type,
            description: null,
            order: 0,
            icon: null,
            isActive: true,
          );
        }).toList();

        categories.sort((a, b) => a.name.compareTo(b.name));
        return categories;
      });
    });
  }

  Stream<List<MenuItem>> getMenuItemsStream(String storeId) {
    if (storeId.trim().isEmpty) {
      return Stream.value([]);
    }
    return _safeMenuItemsStream(() {
      // Fetch from product collection instead of menu_items
      return CoffeeShopFirestore.productsByStore(storeId)
          .snapshots()
          .map((snapshot) {
        if (snapshot.docs.isEmpty) return <MenuItem>[];
        final items = snapshot.docs
            .map((doc) {
              try {
                final data = doc.data() as Map<String, dynamic>? ?? {};
                if (data.isEmpty) return null;

                // Convert ProductModel to MenuItem (matching fashion store structure)
                return MenuItem.fromMap({
                  'productId': data['productId'] as String? ?? doc.id,
                  'id': data['productId'] as String? ?? doc.id,
                  ...data, // Include all ProductModel fields
                });
              } catch (e) {
                // Skip invalid documents
                debugPrint('Error parsing product ${doc.id}: $e');
                return null;
              }
            })
            .whereType<MenuItem>()
            .toList();
        // Sort by name if no order field
        items.sort((a, b) => a.name.compareTo(b.name));
        return items;
      });
    });
  }

  Stream<List<MenuItem>> getMenuItemsByCategoryStream(
      String storeId, String categoryId) {
    if (storeId.trim().isEmpty || categoryId.trim().isEmpty) {
      return Stream.value([]);
    }
    return _safeMenuItemsStream(() {
      // Fetch from product collection filtered by productType (category)
      return CoffeeShopFirestore.productsByStore(storeId)
          .where('productType', isEqualTo: categoryId)
          .snapshots()
          .map((snapshot) {
        if (snapshot.docs.isEmpty) return <MenuItem>[];
        final items = snapshot.docs
            .map((doc) {
              try {
                final data = doc.data() as Map<String, dynamic>? ?? {};
                if (data.isEmpty) return null;

                // Convert ProductModel to MenuItem (matching fashion store structure)
                return MenuItem.fromMap({
                  'productId': data['productId'] as String? ?? doc.id,
                  'id': data['productId'] as String? ?? doc.id,
                  'categoryId': categoryId, // Use the filtered categoryId
                  ...data, // Include all ProductModel fields
                });
              } catch (e) {
                // Skip invalid documents
                debugPrint('Error parsing product ${doc.id}: $e');
                return null;
              }
            })
            .whereType<MenuItem>()
            .toList();
        items.sort((a, b) => a.name.compareTo(b.name));
        return items;
      });
    });
  }

  // ==================== CART OPERATIONS ====================
  Future<void> saveCart({
    required String storeId,
    required String tableId,
    required String userId,
    required List<CartItem> items,
  }) async {
    final cartId = CoffeeShopFirestore.generateCartId(storeId, tableId, userId);

    await CoffeeShopFirestore.cartDoc(cartId).set({
      'storeId': storeId,
      'tableId': tableId,
      'userId': userId,
      'items': items.map((item) => item.toMap()).toList(),
      'total': items.fold(0.0, (sum, item) => sum + item.total),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<List<CartItem>> getCartStream(
      String storeId, String tableId, String userId) {
    final cartId = CoffeeShopFirestore.generateCartId(storeId, tableId, userId);

    return CoffeeShopFirestore.cartDoc(cartId).snapshots().map((snapshot) {
      if (!snapshot.exists || snapshot.data() == null) return [];

      final data = snapshot.data() as Map<String, dynamic>? ?? {};
      final items = data['items'] as List<dynamic>? ?? [];
      return items
          .map((item) {
            try {
              return CartItem.fromMap(item as Map<String, dynamic>);
            } catch (e) {
              debugPrint('Error parsing cart item: $e');
              return null;
            }
          })
          .whereType<CartItem>()
          .toList();
    });
  }

  Future<void> addItemToCart({
    required String storeId,
    required String tableId,
    required String userId,
    required CartItem item,
  }) async {
    final cartId = CoffeeShopFirestore.generateCartId(storeId, tableId, userId);
    final cartDoc = CoffeeShopFirestore.cartDoc(cartId);
    final cartData = await cartDoc.get();

    List<CartItem> items = [];
    if (cartData.exists && cartData.data() != null) {
      final data = cartData.data() as Map<String, dynamic>;
      final existingItems = data['items'] as List<dynamic>? ?? [];
      items = existingItems
          .map((i) => CartItem.fromMap(i as Map<String, dynamic>))
          .toList();
    }

    // Check if item already exists
    final existingIndex =
        items.indexWhere((existing) => existing.menuItemId == item.menuItemId);
    if (existingIndex != -1) {
      // Update quantity
      final existing = items[existingIndex];
      items[existingIndex] = existing.copyWith(
        quantity: existing.quantity + item.quantity,
        total: existing.basePrice * (existing.quantity + item.quantity),
      );
    } else {
      items.add(item);
    }

    await saveCart(
        storeId: storeId, tableId: tableId, userId: userId, items: items);
  }

  Future<void> removeItemFromCart({
    required String storeId,
    required String tableId,
    required String userId,
    required String cartItemId,
  }) async {
    final cartId = CoffeeShopFirestore.generateCartId(storeId, tableId, userId);
    final cartDoc = CoffeeShopFirestore.cartDoc(cartId);
    final cartData = await cartDoc.get();

    if (!cartData.exists || cartData.data() == null) return;

    final data = cartData.data() as Map<String, dynamic>;
    final items = (data['items'] as List<dynamic>? ?? [])
        .map((i) => CartItem.fromMap(i as Map<String, dynamic>))
        .where((item) => item.cartItemId != cartItemId)
        .toList();

    await saveCart(
        storeId: storeId, tableId: tableId, userId: userId, items: items);
  }

  Future<void> updateCartItemQuantity({
    required String storeId,
    required String tableId,
    required String userId,
    required String cartItemId,
    required int quantity,
  }) async {
    if (quantity <= 0) {
      await removeItemFromCart(
        storeId: storeId,
        tableId: tableId,
        userId: userId,
        cartItemId: cartItemId,
      );
      return;
    }

    final cartId = CoffeeShopFirestore.generateCartId(storeId, tableId, userId);
    final cartDoc = CoffeeShopFirestore.cartDoc(cartId);
    final cartData = await cartDoc.get();

    if (!cartData.exists || cartData.data() == null) return;

    final data = cartData.data() as Map<String, dynamic>;
    final items = (data['items'] as List<dynamic>? ?? [])
        .map((i) => CartItem.fromMap(i as Map<String, dynamic>))
        .map((item) {
      if (item.cartItemId == cartItemId) {
        return item.copyWith(
          quantity: quantity,
          total: item.basePrice * quantity,
        );
      }
      return item;
    }).toList();

    await saveCart(
        storeId: storeId, tableId: tableId, userId: userId, items: items);
  }

  // ==================== ORDER OPERATIONS ====================
  Future<String> createOrder({
    required String storeId,
    required String tableId,
    required String userId,
    required List<CartItem> items,
    String? customerName,
    String? notes,
    String? existingOrderId,
  }) async {
    // If an existing reserved orderId is provided, use it instead of creating a new doc
    final orderDocRef = existingOrderId != null && existingOrderId.isNotEmpty
        ? CoffeeShopFirestore.orderDoc(existingOrderId)
        : CoffeeShopFirestore.ordersCollection().doc();
    final orderId = orderDocRef.id;
    final total = items.fold(0.0, (sum, item) => sum + (item.total));

    final order = {
      'id': orderId,
      'storeId': storeId,
      'tableId': tableId,
      'userId': userId,
      if (customerName != null && customerName.isNotEmpty)
        'customerName': customerName,
      'items': items.map((item) => item.toMap()).toList(),
      'total': total,
      'notes': notes,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    // Use store-scoped table document reference instead of global uid-based helper
    final tableDocRef =
        CoffeeShopFirestore.storeDoc(storeId).collection('Tables').doc(tableId);

    // Perform an atomic transaction: create/update the order and mark the table occupied
    await _db.runTransaction((transaction) async {
      // Ensure table exists
      final tableSnapshot = await transaction.get(tableDocRef);
      if (!tableSnapshot.exists) {
        throw Exception('Table $tableId does not exist');
      }

      // Write (or overwrite) the order
      transaction.set(orderDocRef, order);

      // Update the table: set status to occupied and set activeOrderId
      transaction.update(tableDocRef, {
        'status': 'occupied',
        'activeOrderId': orderId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    // Clear cart after successful transaction
    final cartId = CoffeeShopFirestore.generateCartId(storeId, tableId, userId);
    await CoffeeShopFirestore.cartDoc(cartId).delete();

    return orderId;
  }

  /// Reserve an order for a table when a customer first follows a table link.
  /// This creates a lightweight "open" order and sets the table's `activeOrderId`.
  Future<String> reserveOrderForTable({
    required String storeId,
    required String tableId,
    required String userId,
  }) async {
    final orderDocRef = CoffeeShopFirestore.ordersCollection().doc();
    final orderId = orderDocRef.id;

    final order = {
      'id': orderId,
      'storeId': storeId,
      'tableId': tableId,
      'userId': userId,
      'items': <dynamic>[],
      'total': 0.0,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    final tableDocRef =
        CoffeeShopFirestore.storeDoc(storeId).collection('Tables').doc(tableId);

    // Atomic: create order and update table activeOrderId/status
    await _db.runTransaction((transaction) async {
      final tableSnapshot = await transaction.get(tableDocRef);
      if (!tableSnapshot.exists) {
        throw Exception('Table $tableId does not exist');
      }

      transaction.set(orderDocRef, order);
      transaction.update(tableDocRef, {
        'status': 'occupied',
        'activeOrderId': orderId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    return orderId;
  }

  Stream<List<Order>> getActiveOrdersStream(String storeId) {
    return CoffeeShopFirestore.ordersByStore(storeId)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>? ?? {};
              return Order.fromMap({'id': doc.id, ...data});
            }).toList());
  }

  Stream<List<Order>> getTableOrdersStream(String storeId, String tableId) {
    if (storeId.trim().isEmpty || tableId.trim().isEmpty) {
      return Stream.value([]);
    }
    try {
      return CoffeeShopFirestore.ordersByTable(storeId, tableId)
          .where('status', whereIn: ['pending', 'preparing', 'ready'])
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) {
            if (snapshot.docs.isEmpty) return <Order>[];
            return snapshot.docs
                .map((doc) {
                  try {
                    final data = doc.data() as Map<String, dynamic>? ?? {};
                    if (data.isEmpty) return null;
                    final order = Order.fromMap({'id': doc.id, ...data});
                    // Double-check status filter (in case of race conditions)
                    if (order.status == 'completed' ||
                        order.status == 'cancelled') {
                      return null;
                    }
                    return order;
                  } catch (e) {
                    debugPrint('Error parsing order ${doc.id}: $e');
                    return null;
                  }
                })
                .whereType<Order>()
                .toList();
          })
          .handleError((error, stackTrace) {
            debugPrint('Error loading table orders: $error');
            debugPrint('Stack trace: $stackTrace');
            return <Order>[];
          });
    } catch (e) {
      debugPrint('Exception in getTableOrdersStream: $e');
      return Stream.value(<Order>[]);
    }
  }

  Future<Order?> getOrder(String orderId) async {
    final doc = await CoffeeShopFirestore.orderDoc(orderId).get();
    if (!doc.exists) return null;
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return Order.fromMap({'id': doc.id, ...data});
  }

  Future<void> updateOrderStatus(String orderId, String status) async {
    await CoffeeShopFirestore.orderDoc(orderId).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // If order is completed or cancelled, check if table should be cleared
    if (status == 'completed' || status == 'cancelled') {
      try {
        final orderDoc = await CoffeeShopFirestore.orderDoc(orderId).get();
        if (orderDoc.exists) {
          final data = orderDoc.data() as Map<String, dynamic>? ?? {};
          final tableId = data['tableId'] as String?;
          final storeId = data['storeId'] as String?;

          if (tableId != null && storeId != null) {
            // Check if there are any other active orders for this table
            final activeOrders =
                await CoffeeShopFirestore.ordersByTable(storeId, tableId).where(
                    'status',
                    whereIn: ['pending', 'preparing', 'ready']).get();

            // If no active orders, set table status to 'available' and clear activeOrderId
            if (activeOrders.docs.isEmpty) {
              final tableService = TableService();
              await tableService.updateTable(
                tableId: tableId,
                status: 'available',
                clearActiveOrderId: true,
              );
            }
          }
        }
      } catch (e) {
        debugPrint('Error checking table status after order update: $e');
        // Don't fail the order status update if table check fails
      }
    }
  }

  /// Assign a waiter/assignee to an order.
  Future<void> assignWaiter(String orderId, String waiterName) async {
    await CoffeeShopFirestore.orderDoc(orderId).update({
      'waiterName': waiterName,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Create a copy of an existing order as a new split order. Returns new order id.
  Future<String?> splitOrder(String orderId) async {
    final doc = await CoffeeShopFirestore.orderDoc(orderId).get();
    if (!doc.exists) return null;
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final newRef = CoffeeShopFirestore.ordersCollection().doc();
    final copy = Map<String, dynamic>.from(data)
      ..remove('id')
      ..['parentOrderId'] = orderId
      ..['status'] = 'pending'
      ..['createdAt'] = FieldValue.serverTimestamp()
      ..['updatedAt'] = FieldValue.serverTimestamp();
    await newRef.set(copy);
    return newRef.id;
  }

  Future<List<Order>> getActiveOrdersForTable(
      String storeId, String tableId) async {
    final snapshot = await CoffeeShopFirestore.ordersByTable(storeId, tableId)
        .where('status', whereIn: ['pending', 'preparing', 'ready']).get();

    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>? ?? {};
      return Order.fromMap({'id': doc.id, ...data});
    }).toList();
  }

  /// Clear table - mark all orders as completed and set table to available
  Future<bool> clearTable({
    required String storeId,
    required String tableId,
  }) async {
    try {
      // Get all active orders for the table
      final activeOrders = await CoffeeShopFirestore.ordersByTable(
              storeId, tableId)
          .where('status', whereIn: ['pending', 'preparing', 'ready']).get();

      // Mark all active orders as completed
      final batch = _db.batch();
      for (final doc in activeOrders.docs) {
        batch.update(doc.reference, {
          'status': 'completed',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      await batch.commit();

      // Update table status to available and clear activeOrderId
      final tableService = TableService();
      await tableService.updateTable(
        tableId: tableId,
        status: 'available',
        clearActiveOrderId: true,
      );

      return true;
    } catch (e) {
      debugPrint('Error clearing table: $e');
      return false;
    }
  }

  // ==================== TABLE OPERATIONS ====================
  Stream<List<CoffeeShopTable>> getTablesStream() {
    return CoffeeShopFirestore.tablesCollection()
        .orderBy('tableNumber')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>? ?? {};
              return CoffeeShopTable.fromMap({'id': doc.id, ...data});
            }).toList());
  }

  // ==================== MENU INITIALIZATION ====================
  /// Create a sample category for testing
  Future<String> createSampleCategory(String storeId,
      {String name = 'Coffee', int order = 1}) async {
    final categoryId = _uuid.v4();
    await CoffeeShopFirestore.categoryDoc(storeId, categoryId).set({
      'id': categoryId,
      'storeId': storeId,
      'name': name,
      'order': order,
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return categoryId;
  }

  /// Create a sample menu item for testing
  Future<String> createSampleMenuItem({
    required String storeId,
    required String categoryId,
    String name = 'Espresso',
    String description = 'Strong coffee shot',
    double price = 15.0,
    int order = 1,
  }) async {
    final itemId = _uuid.v4();
    await CoffeeShopFirestore.menuItemDoc(itemId).set({
      'id': itemId,
      'storeId': storeId,
      'categoryId': categoryId,
      'name': name,
      'description': description,
      'price': price,
      'isAvailable': true,
      'order': order,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return itemId;
  }

  // ==================== ORDER HISTORY ====================
  /// Get order history stream (completed orders only)
  Stream<List<Order>> getOrderHistoryStream(String storeId, {String? tableId}) {
    try {
      Query query = CoffeeShopFirestore.ordersByStore(storeId)
          .where('status', isEqualTo: 'completed')
          .orderBy('createdAt', descending: true)
          .limit(1000); // Limit to prevent too much data

      if (tableId != null && tableId.isNotEmpty) {
        query = query.where('tableId', isEqualTo: tableId);
      }

      return query.snapshots().map((snapshot) {
        return snapshot.docs
            .map((doc) {
              try {
                final data = doc.data() as Map<String, dynamic>? ?? {};
                if (data.isEmpty) return null;
                return Order.fromMap({'id': doc.id, ...data});
              } catch (e) {
                debugPrint('Error parsing order ${doc.id}: $e');
                return null;
              }
            })
            .whereType<Order>()
            .toList();
      }).handleError((error, stackTrace) {
        debugPrint('Error loading order history: $error');
        return <Order>[];
      });
    } catch (e) {
      debugPrint('Exception in getOrderHistoryStream: $e');
      return Stream.value(<Order>[]);
    }
  }

  // ==================== ANALYTICS ====================
  /// Get analytics stream
  Stream<AnalyticsData> getAnalyticsStream(String storeId) {
    return getOrderHistoryStream(storeId).map((orders) {
      if (orders.isEmpty) {
        return AnalyticsData(
          totalRevenue: 0,
          totalOrders: 0,
          averageOrderValue: 0,
          dailyRevenue: {},
          dailyOrders: {},
          mostOrderedItems: [],
          todayRevenue: 0,
          todayOrders: 0,
          peakHour: null,
          averageOrderTime: 0,
        );
      }

      // Calculate total revenue and orders
      final totalRevenue = orders.fold(0.0, (sum, order) => sum + order.total);
      final totalOrders = orders.length;
      final averageOrderValue =
          totalOrders > 0 ? totalRevenue / totalOrders : 0.0;

      // Group by date
      final dailyRevenue = <String, double>{};
      final dailyOrders = <String, int>{};

      for (final order in orders) {
        final dateKey = DateFormat('yyyy-MM-dd').format(order.createdAt);
        dailyRevenue[dateKey] = (dailyRevenue[dateKey] ?? 0) + order.total;
        dailyOrders[dateKey] = (dailyOrders[dateKey] ?? 0) + 1;
      }

      // Calculate most ordered items
      final itemStats =
          <String, ({String name, int quantity, double revenue})>{};

      for (final order in orders) {
        for (final item in order.items) {
          final key = item.menuItemId;
          final current = itemStats[key];
          itemStats[key] = (
            name: item.name,
            quantity: (current?.quantity ?? 0) + item.quantity,
            revenue: (current?.revenue ?? 0) + item.total,
          );
        }
      }

      final mostOrderedItems = itemStats.entries.map((entry) {
        return OrderedItemStats(
          name: entry.value.name,
          menuItemId: entry.key,
          totalQuantity: entry.value.quantity,
          totalRevenue: entry.value.revenue,
        );
      }).toList()
        ..sort((a, b) => b.totalQuantity.compareTo(a.totalQuantity));

      // Calculate today's metrics
      final today = DateTime.now();
      final todayKey = DateFormat('yyyy-MM-dd').format(today);
      final todayOrders = orders.where((o) {
        final orderDate = DateFormat('yyyy-MM-dd').format(o.createdAt);
        return orderDate == todayKey;
      }).toList();
      final todayRevenue =
          todayOrders.fold(0.0, (sum, order) => sum + order.total);
      final todayOrderCount = todayOrders.length;

      // Calculate peak hours (group by hour)
      final hourlyOrders = <int, int>{};
      for (final order in orders) {
        final hour = order.createdAt.hour;
        hourlyOrders[hour] = (hourlyOrders[hour] ?? 0) + 1;
      }
      final peakHour = hourlyOrders.entries.isEmpty
          ? null
          : hourlyOrders.entries
              .reduce((a, b) => a.value > b.value ? a : b)
              .key;

      // Calculate average order time (if updatedAt is available)
      double averageOrderTime = 0.0;
      int ordersWithTime = 0;
      for (final order in orders) {
        if (order.updatedAt != null) {
          final duration = order.updatedAt!.difference(order.createdAt);
          averageOrderTime += duration.inMinutes.toDouble();
          ordersWithTime++;
        }
      }
      if (ordersWithTime > 0) {
        averageOrderTime = averageOrderTime / ordersWithTime;
      }

      return AnalyticsData(
        totalRevenue: totalRevenue,
        totalOrders: totalOrders,
        averageOrderValue: averageOrderValue,
        dailyRevenue: dailyRevenue.map((k, v) => MapEntry(k, v)),
        dailyOrders: dailyOrders.map((k, v) => MapEntry(k, v)),
        mostOrderedItems: mostOrderedItems,
        todayRevenue: todayRevenue,
        todayOrders: todayOrderCount,
        peakHour: peakHour,
        averageOrderTime: averageOrderTime,
      );
    });
  }
}
