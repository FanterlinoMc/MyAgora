import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../../helpers/app_logger.dart';
import '../../../../helpers/media_url_resolver.dart';
import '../../../marketplace/operation_result.dart';
import '../../../marketplace/realtime_merge.dart';
import '../../../marketplace/retry_queue_service.dart';
import '../db_service.dart';
import 'user_repository.dart';

/// Why a cart line cannot be checked out, as `getCartItemsSnapshot` writes it
/// into `availabilityCode`. Stable identifiers, not copy: screens turn them
/// into words with `cartBlockedLabel` (ui/checkout/checkout_data.dart).
const String cartBlockStoreClosed = 'store_closed';
const String cartBlockProductUnavailable = 'product_unavailable';
const String cartBlockInsufficientStock = 'insufficient_stock';
const String cartBlockMixedStores = 'mixed_store';

/// The English `availabilityReason` written beside [cartBlockStoreClosed], for
/// logs only (screens word the code). Buy now's line uses the same sentence
/// (checkout_data.dart `checkoutLinesProvider`), so the two cannot drift.
const String cartStoreClosedReason =
    'This store is not accepting orders right now.';

/// Repository for cart operations with DB-confirmed writes and reconciliation.
class CartRepository {
  CartRepository() {
    _registerRetryHandler();
  }

  final SupabaseDBService _dbService = SupabaseDBService();
  final UserRepository _userRepository = UserRepository();

  static const String _cartTable = 'cart_items';
  static const String _productsTable = 'products';
  static const String _storesTable = 'stores';
  static bool _retryRegistered = false;

  Future<void> _registerRetryHandler() async {
    if (_retryRegistered) {
      return;
    }

    _retryRegistered = true;
    await MarketplaceRetryQueueService.instance.registerHandler(
      'add_to_cart',
      (payload) => addToCartSafe(
        userId: payload['user_id'].toString(),
        productId: payload['product_id'].toString(),
        quantity: (payload['quantity'] as num?)?.toInt() ?? 1,
        idempotencyKey: payload['idempotency_key']?.toString(),
      ),
    );
  }

  /// Compatibility wrapper used by existing UI code.
  Future<Map<String, dynamic>> addToCart({
    required String cartId,
    required String userId,
    required String productId,
    required int quantity,
    required double price,
  }) async {
    final result = await addToCartSafe(
      userId: userId,
      productId: productId,
      quantity: quantity,
    );

    if (!result.success || result.data == null) {
      throw Exception(
        result.error?.message ?? 'Unable to add this product to your cart.',
      );
    }

    return result.data!;
  }

  Future<MarketplaceOperationResult<Map<String, dynamic>>> addToCartSafe({
    required String userId,
    required String productId,
    required int quantity,
    String? idempotencyKey,
  }) async {
    final safeKey = idempotencyKey ?? const Uuid().v4();

    if (quantity <= 0) {
      return MarketplaceOperationResult.failure(
        code: 'invalid_quantity',
        message: 'The requested quantity must be at least 1.',
        action: 'Choose a quantity greater than zero and try again.',
      );
    }

    try {
      await _userRepository.ensureUserExists(
        userId,
        email: Supabase.instance.client.auth.currentUser?.email,
      );

      final response = await _dbService.rpc(
        functionName: 'marketplace_add_to_cart',
        params: {
          'p_user_id': userId,
          'p_product_id': productId,
          'p_quantity': quantity,
          'p_idempotency_key': safeKey,
        },
      );

      return MarketplaceOperationResult.fromMap(
        Map<String, dynamic>.from(response as Map),
        (rawData) => rawData == null
            ? null
            : Map<String, dynamic>.from(rawData as Map),
      );
    } catch (error, stackTrace) {
      AppLogger.error('Failed to add to cart safely: $error', error, stackTrace);

      if (_isTransientError(error)) {
        await MarketplaceRetryQueueService.instance.enqueue(
          QueuedMarketplaceWrite(
            type: 'add_to_cart',
            idempotencyKey: safeKey,
            payload: {
              'user_id': userId,
              'product_id': productId,
              'quantity': quantity,
              'idempotency_key': safeKey,
            },
            attempts: 0,
            nextAttemptAt: DateTime.now().toUtc().add(const Duration(seconds: 2)),
          ),
        );

        return MarketplaceOperationResult.failure(
          code: 'queued_for_retry',
          message:
              'We could not reach the server, so this cart update was queued instead of being lost.',
          action: 'Keep the app open or reconnect to the network to finish syncing.',
          status: MarketplaceOperationStatus.stale,
        );
      }

      return MarketplaceOperationResult.failure(
        code: 'cart_write_failed',
        message: 'The cart could not be updated.',
        action: 'Refresh the cart and try again.',
      );
    }
  }

  /// What Buy now needs from the store row: `latitude`, `longitude` and
  /// `is_active`, raw, or null when no row has [storeId].
  ///
  /// Raw on purpose: `stores.latitude/longitude` are nullable (`DEFAULT 0.0`,
  /// 20260314_init_schema.sql:66-67), and `StoreModel.fromMap` turns a NULL
  /// into 0.0. The checkout RPCs price from `COALESCE(store, product)` field
  /// by field, which falls through on NULL only, so Buy now has to see the
  /// NULL to match them (checkout_data.dart `checkoutStoreLatLngProvider`),
  /// the way [getCartItemsSnapshot] already does for the cart.
  ///
  /// `is_active` is what both checkout RPCs refuse a closed store on, and Buy
  /// now blocks on it (checkout_data.dart `checkoutLinesProvider`). It is in
  /// the base schema (`BOOLEAN NOT NULL DEFAULT TRUE`,
  /// 20260314_init_schema.sql:76), so naming it cannot fail on an unmigrated
  /// database. Errors are thrown to the caller.
  Future<Map<String, dynamic>?> getStoreCheckoutRow(String storeId) async {
    if (storeId.isEmpty) return null;
    final rows = await _dbService.select(
      table: _storesTable,
      columns: 'latitude,longitude,is_active',
      filters: {'id': storeId},
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  /// Reconciles cart rows with the latest product and store state.
  Future<MarketplaceOperationResult<List<Map<String, dynamic>>>>
      getCartItemsSnapshot(String userId) async {
    try {
      await MarketplaceRetryQueueService.instance.processPending();

      final rawItems = await _dbService.select(
        table: _cartTable,
        filters: {'user_id': userId},
        ordering: [
          OrderOption(column: 'updated_at', ascending: false),
        ],
      );

      final warnings = <String>[];
      final reconciled = <Map<String, dynamic>>[];
      final seenStoreIds = <String>{};

      for (final item in rawItems) {
        final productId = item['product_id']?.toString() ?? '';
        final cartId = item['id']?.toString() ?? '';

        final productRows = await _dbService.select(
          table: _productsTable,
          filters: {'id': productId},
          limit: 1,
        );

        if (productRows.isEmpty) {
          if (cartId.isNotEmpty) {
            await removeFromCart(cartId);
          }
          warnings.add('A deleted product was removed from your cart.');
          continue;
        }

        final product = productRows.first;
        final storeId = product['store_id']?.toString() ??
            item['store_id']?.toString() ??
            '';
        seenStoreIds.add(storeId);

        final storeRows = storeId.isEmpty
            ? const <Map<String, dynamic>>[]
            : await _dbService.select(
                table: _storesTable,
                filters: {'id': storeId},
                limit: 1,
              );

        final store = storeRows.isEmpty ? null : storeRows.first;

        // The same test `marketplace_checkout` applies to the line's store
        // (`IF NOT FOUND OR v_store.is_active = FALSE` → `store_closed`), so
        // the line is BLOCKED here, not merely warned about. A warning left
        // Place order enabled on an order the server was certain to refuse.
        final storeOpen = store != null && store['is_active'] != false;
        if (!storeOpen) {
          warnings.add('A store in your cart is no longer accepting orders.');
        }

        final currentPrice = (product['price'] as num?)?.toDouble() ?? 0.0;
        final storedPrice = (item['price'] as num?)?.toDouble() ?? 0.0;
        if (currentPrice != storedPrice && cartId.isNotEmpty) {
          await _dbService.update(
            table: _cartTable,
            data: {'price': currentPrice},
            filters: {'id': cartId},
            returnData: false,
          );
          warnings.add(
            'One or more prices changed and were refreshed from the latest store data.',
          );
        }

        final availableStock = _availableStock(product);
        final requestedQuantity = (item['quantity'] as num?)?.toInt() ?? 1;
        final isAvailable = product['is_active'] != false &&
            product['is_available'] != false &&
            availableStock > 0;

        reconciled.add({
          ...item,
          'cartDocId': cartId,
          'productId': productId,
          'storeId': storeId,
          'product_id': productId,
          'store_id': storeId,
          'productName': product['name'] ?? '',
          'name': product['name'] ?? '',
          'description': product['description'] ?? '',
          'productPrice': currentPrice,
          'price': currentPrice,
          'quantity': requestedQuantity,
          'productPhotoUrl': resolveMediaUrl(
            product['photo_url'],
            bucketCandidates: productImageBuckets,
          ),
          'photoUrl': resolveMediaUrl(
            product['photo_url'],
            bucketCandidates: productImageBuckets,
          ),
          'productType': product['product_type'] ?? 'DELIVERY',
          'storeName': store?['business_name'] ?? product['store_name'] ?? '',
          'storephotoUrl': resolveMediaUrl(
            store?['photo_url'] ?? product['store_photo_url'] ?? '',
            bucketCandidates: storeImageBuckets,
          ),
          'city': store?['city'] ?? '',
          'latitude': (store?['latitude'] as num?)?.toDouble() ??
              (product['latitude'] as num?)?.toDouble() ??
              0.0,
          'longitude': (store?['longitude'] as num?)?.toDouble() ??
              (product['longitude'] as num?)?.toDouble() ??
              0.0,
          'isCheckoutBlocked': !storeOpen ||
              !isAvailable ||
              requestedQuantity > availableStock,
          // `availabilityCode` is the contract screens render from, through
          // `cartBlockedLabel` (checkout_data.dart), in the reader's language.
          // `availabilityReason` keeps the English sentence for logs and for
          // any reader that has not moved to the code. `availableStock` is the
          // N in "only N left", and is only meaningful beside
          // `insufficient_stock`.
          'availabilityCode': !storeOpen
              ? cartBlockStoreClosed
              : !isAvailable
                  ? cartBlockProductUnavailable
                  : requestedQuantity > availableStock
                      ? cartBlockInsufficientStock
                      : null,
          'availabilityReason': !storeOpen
              ? cartStoreClosedReason
              : !isAvailable
                  ? 'This product is no longer available.'
                  : requestedQuantity > availableStock
                      ? 'Only $availableStock item(s) remain in stock.'
                      : null,
          'availableStock': availableStock,
          'updated_at': item['updated_at'] ?? product['updated_at'],
          'created_at': item['created_at'],
        });
      }

      final mixedStore = seenStoreIds.where((id) => id.isNotEmpty).toSet().length > 1;
      if (mixedStore) {
        warnings.add(
          'Your cart contains items from different stores and cannot be checked out as one order.',
        );
      }

      final normalized = RealtimeMerge.dedupeByLatest(reconciled).map((item) {
        if (!mixedStore) {
          return item;
        }

        return {
          ...item,
          'isCheckoutBlocked': true,
          'availabilityCode': cartBlockMixedStores,
          'availabilityReason':
              'Split the cart by store before checking out.',
        };
      }).toList();

      return MarketplaceOperationResult.success(
        normalized,
        status: warnings.isEmpty
            ? MarketplaceOperationStatus.success
            : MarketplaceOperationStatus.stale,
        warnings: warnings.toSet().toList(),
      );
    } catch (error, stackTrace) {
      AppLogger.error('Failed to fetch reconciled cart items: $error', error, stackTrace);
      return MarketplaceOperationResult.failure(
        code: 'cart_fetch_failed',
        message: 'The cart could not be refreshed from the database.',
        action: 'Pull to refresh and try again.',
      );
    }
  }

  Future<List<Map<String, dynamic>>> getCartItems(String userId) async {
    final result = await getCartItemsSnapshot(userId);
    if (!result.success) {
      throw Exception(
        result.error?.message ?? 'Unable to load cart items right now.',
      );
    }

    return result.data ?? const <Map<String, dynamic>>[];
  }

  /// The reconciled cart, re-read whenever the cart changes.
  ///
  /// TWO SOURCES OF "THE CART CHANGED". The realtime `.stream().eq('user_id')`
  /// hears INSERTs and UPDATEs, but Supabase does not deliver a DELETE to a
  /// filtered subscription: the old record of a delete carries only the
  /// primary key (RLS is on, so `REPLICA IDENTITY FULL` would not add
  /// `user_id` either), and the filter has nothing to match. A line removed on
  /// another device, or deleted by `marketplace_checkout` on the server, used
  /// to stay on screen until some other cart event arrived.
  ///
  /// So a second, UNFILTERED channel listens for DELETEs on `cart_items`, and
  /// re-reads only when the deleted `id` is one of the rows this cart last
  /// emitted ([heldIds]). Every other user's deletes reach that callback too
  /// (as bare ids) and are ignored without a read. `id` is the key because it
  /// is what `toQuerySnapshotAdapter` makes `doc.id`, the id the cart page
  /// addresses rows by.
  ///
  /// The channel is purely additive. If it cannot subscribe, or realtime DELETE
  /// is not delivered on this project, the stream behaves exactly as it did
  /// before: the cart page and checkout still invalidate `getCart` after their
  /// own deletes.
  ///
  /// Reads are serialised. `asyncMap` used to do that, and it matters:
  /// `getCartItemsSnapshot` WRITES (price refresh, deleted-product removal).
  /// A change that lands while a read is in flight asks for one more read after
  /// it instead of a concurrent one.
  ///
  /// The public shape is unchanged: one list of reconciled rows per read,
  /// errors from the realtime stream forwarded, done when it is done. The
  /// channel lives exactly as long as the listener: created on listen, removed
  /// on cancel or when the underlying stream ends.
  Stream<List<Map<String, dynamic>>> observeCart(String userId) {
    final client = _dbService.client;

    // `cart_items.id`s in the last successful snapshot.
    final heldIds = <String>{};

    // Deleted ids that were NOT held when they arrived, recorded only while a
    // read is in flight: that read may have selected the row just before the
    // delete committed, and would then emit it. Checked once the read lands.
    final deletedWhileReading = <String>{};

    StreamSubscription<List<Map<String, dynamic>>>? rows;
    RealtimeChannel? deletes;
    var reading = false;
    var readAgain = false;
    var closed = false;

    late final StreamController<List<Map<String, dynamic>>> output;

    Future<void> read() async {
      if (closed) return;
      if (reading) {
        readAgain = true;
        return;
      }
      reading = true;
      try {
        do {
          readAgain = false;
          deletedWhileReading.clear();
          final snapshot = await getCartItemsSnapshot(userId);
          if (closed) return;
          final data = snapshot.data ?? const <Map<String, dynamic>>[];
          if (snapshot.success) {
            heldIds
              ..clear()
              ..addAll(
                data
                    .map((row) => row['id']?.toString() ?? '')
                    .where((id) => id.isNotEmpty),
              );
          }
          output.add(data);
          if (deletedWhileReading.any(heldIds.contains)) readAgain = true;
        } while (readAgain && !closed);
      } finally {
        reading = false;
      }
    }

    Future<void> cleanUp() async {
      if (closed) return;
      closed = true;
      final subscription = rows;
      rows = null;
      final channel = deletes;
      deletes = null;
      await subscription?.cancel();
      if (channel != null) {
        try {
          await client.removeChannel(channel);
        } catch (error) {
          AppLogger.warning('Cart delete listener could not be removed: $error');
        }
      }
    }

    void onDelete(PostgresChangePayload payload) {
      if (closed) return;
      final id = payload.oldRecord['id']?.toString() ?? '';
      if (id.isEmpty) return;
      if (heldIds.contains(id)) {
        unawaited(read());
      } else if (reading) {
        deletedWhileReading.add(id);
      }
      // Otherwise dropped on purpose: not held and no read in flight means the
      // row is not on screen (another user's, or one of ours inserted and
      // deleted between reads). Re-reading for it would be the read on every
      // stranger's delete this filter exists to avoid.
    }

    output = StreamController<List<Map<String, dynamic>>>(
      onListen: () {
        rows = client
            .from(_cartTable)
            .stream(primaryKey: const ['id'])
            .eq('user_id', userId)
            .listen(
              (_) => unawaited(read()),
              onError: (Object error, StackTrace stackTrace) {
                if (!closed) output.addError(error, stackTrace);
              },
              onDone: () async {
                await cleanUp();
                await output.close();
              },
            );

        try {
          deletes = client
              .channel('cart_items_deletes:${const Uuid().v4()}')
              .onPostgresChanges(
                event: PostgresChangeEvent.delete,
                schema: 'public',
                table: _cartTable,
                callback: onDelete,
              )
              .subscribe((status, error) {
            if (status == RealtimeSubscribeStatus.channelError ||
                status == RealtimeSubscribeStatus.timedOut) {
              AppLogger.warning(
                'Cart delete listener unavailable ($status): $error',
              );
            }
          });
        } catch (error) {
          AppLogger.warning('Cart delete listener not started: $error');
        }
      },
      onCancel: cleanUp,
    );

    return output.stream;
  }

  Future<void> updateCartItemQuantity({
    required String cartId,
    required int newQuantity,
  }) async {
    try {
      if (newQuantity <= 0) {
        await removeFromCart(cartId);
        return;
      }

      await _dbService.update(
        table: _cartTable,
        data: {'quantity': newQuantity},
        filters: {'id': cartId},
        returnData: false,
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to update cart item quantity: $error',
        error,
        stackTrace,
      );
      rethrow;
    }
  }

  Future<void> removeFromCart(String cartId) async {
    try {
      await _dbService.delete(
        table: _cartTable,
        filters: {'id': cartId},
      );
    } catch (error, stackTrace) {
      AppLogger.error('Failed to remove from cart: $error', error, stackTrace);
      rethrow;
    }
  }

  Future<bool> isProductInCart({
    required String userId,
    required String productId,
  }) async {
    try {
      return await _dbService.exists(
        table: _cartTable,
        filters: {'user_id': userId, 'product_id': productId},
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to check if product is in cart: $error',
        error,
        stackTrace,
      );
      rethrow;
    }
  }

  Future<void> clearCart(String userId) async {
    try {
      await _dbService.delete(
        table: _cartTable,
        filters: {'user_id': userId},
      );
    } catch (error, stackTrace) {
      AppLogger.error('Failed to clear cart: $error', error, stackTrace);
      rethrow;
    }
  }

  Future<double> getCartTotal(String userId) async {
    final items = await getCartItems(userId);
    return items.fold<double>(0.0, (sum, item) {
      final price = (item['price'] as num?)?.toDouble() ?? 0.0;
      final quantity = (item['quantity'] as num?)?.toInt() ?? 0;
      return sum + (price * quantity);
    });
  }

  Future<int> getCartCount(String userId) async {
    final items = await getCartItems(userId);
    return items.fold<int>(
      0,
      (sum, item) => sum + ((item['quantity'] as num?)?.toInt() ?? 0),
    );
  }

  /// How many units of [product] may be ordered — the LARGER of the two
  /// columns that record stock, which is the rule the database itself uses.
  ///
  /// `marketplace_add_to_cart` and `marketplace_checkout` both compute
  /// `GREATEST(COALESCE(stock_count, 0), COALESCE(quantity, 0))`. This used to
  /// be `stockCount ?? quantity ?? 0`, which is not the same thing:
  /// `products.stock_count` is `INTEGER DEFAULT 0`, and products created
  /// before the product form wrote both columns carry `quantity` from the
  /// form and a NON-NULL zero in `stock_count`. (`ProductModel.toInsertMap`
  /// used to omit `stock_count` unless it was positive; that guard is gone and
  /// one field now writes both.) For those rows `??` stopped at the zero and
  /// the answer was 0.
  ///
  /// The effect was a false block, not a cosmetic one: `getCartItemsSnapshot`
  /// turned `availableStock == 0` into `isCheckoutBlocked: true` plus "This
  /// product is no longer available" on EVERY cart line, on stock the server
  /// was perfectly willing to sell — and the item could only be in the cart at
  /// all because `marketplace_add_to_cart` had already measured it with
  /// `GREATEST` and let it in. The cart's checkout refused the order the
  /// server would have accepted, which is the exact inverse of the rule the
  /// blocked state exists to serve.
  int _availableStock(Map<String, dynamic> product) {
    final stockCount = (product['stock_count'] as num?)?.toInt() ?? 0;
    final quantity = (product['quantity'] as num?)?.toInt() ?? 0;
    return stockCount > quantity ? stockCount : quantity;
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
}
