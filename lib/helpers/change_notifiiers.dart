import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myagoraz/providers/validator_provider.dart';
import 'package:uuid/uuid.dart';

// Note: Firebase imports removed - use Supabase services instead
import '../providers/cache_provider.dart';
import '../providers/checkout_provider.dart';
import '../providers/deep_link.dart';
import '../providers/delivery_fee.dart';
import '../providers/order.dart';
import '../providers/repository_providers.dart';
import '../providers/shoppingfeed_pro.dart';
import '../providers/store_porvider.dart';
import '../providers/messages_pro.dart';
import '../services/marketplace/operation_result.dart';
import '../services/supabase/supabase_client.dart';
import '../services/supabase/database/repositories/user_repository.dart';

final checkoutProvider = ChangeNotifierProvider((ref) => CheckoutProvider());

final sendMessageNotifer = Provider((ref) => ref.read(messagesProvider));

class UserRoleProvider extends ChangeNotifier {
  final _supabase = SupabaseClientManager();
  bool? _pendingIsStoreOwner;
  String? _overrideUserId;

  Future<void> chageUser(bool isStoreOwner) async {
    _pendingIsStoreOwner = isStoreOwner;
    await saveChanageUser();
  }

  Future<void> changeUserid(String uid) async {
    _overrideUserId = uid.trim().isEmpty ? null : uid.trim();
    notifyListeners();
  }

  Future<void> saveChanageUser() async {
    final userId = _overrideUserId ?? _supabase.userId;
    final isStoreOwner = _pendingIsStoreOwner;
    if (userId == null || isStoreOwner == null) {
      return;
    }

    final role = isStoreOwner ? 'store_owner' : 'customer';
    await UserRepository().updateUserRole(userId: userId, newRole: role);
    _pendingIsStoreOwner = null;
    notifyListeners();
  }
}

final isChangeUserNotifer = ChangeNotifierProvider((ref) => UserRoleProvider());

// final orderNotifer =
// ChangeNotifierProvider<OrderProvider>((ref) => OrderProvider());

final cartNotifer =
    ChangeNotifierProvider<CartProvider>((ref) => CartProvider());

// DEPRECATED: Old StoreProvider using ChangeNotifier
// Use StoreManager from providers/store_porvider.dart instead
final storeNotifer = storeManagerProvider;

// DEPRECATED: Old review provider using ChangeNotifier pattern
// Use review_providers.dart and reviewActionProvider instead
// final addReview =
//     ChangeNotifierProvider<ReviewProvider>((ref) => ReviewProvider());
final cacheState =
    ChangeNotifierProvider<CacheProvider>((ref) => CacheProvider());
final validatorProvider =
    ChangeNotifierProvider<ValidatorProvider>((ref) => ValidatorProvider());
final clowdLink = ChangeNotifierProvider<ClowdLink>((ref) => ClowdLink());

// DEPRECATED: Old ShoppingFeedProvider using ChangeNotifier
// Use ShoppingFeedManager from providers/shoppingfeed_pro.dart instead
final postNotifire = shoppingFeedManagerProvider;

// Lightweight Delivery manager used during migration to satisfy UI calls
class DeliveryManager {
  final Ref _ref;

  DeliveryManager(this._ref);

  String orderNumber = '';
  String price = '0';
  String _userName = '';
  String _userPhone = '';
  String _userAddress = '';
  String _orderStatus = 'pending';
  String _notes = '';
  MarketplaceOperationResult<Map<String, dynamic>>? lastCheckoutResult;

  void changeUserName(String v) {
    _userName = v;
  }

  void changeUserPhone(String v) {
    _userPhone = v;
  }

  void changeUseraddress(String v) {
    _userAddress = v;
  }

  void changeUserLat(double v) {}
  void changeUserLgn(double v) {}
  void changeOrderStatus(String v) {
    _orderStatus = v;
  }

  void changeName(String v) {}
  void changePrice(String v) {
    price = v;
  }

  void changPhotoUrl(String v) {}
  void changeProductId(String v) {}
  void changeStoreId(String v) {}
  void changeDescription(String v) {}
  void changeProductType(String v) {}
  void changeLatitude(double v) {}
  void changeLongitude(double v) {}
  void changeCity(String v) {}
  void changeStore(String v) {}
  void changeStorephotoUrl(String v) {}
  void changeTotalprice(String v) {
    price = v;
  }

  void changeDeliverFee(String v) {
    _notes = 'delivery_fee:$v';
  }

  Future<bool> placeOrder({required String storeId}) async {
    final userId = SupabaseClientManager().userId;
    if (userId == null || userId.isEmpty) {
      lastCheckoutResult = MarketplaceOperationResult.failure(
        code: 'user_not_authenticated',
        message: 'You need to sign in before placing an order.',
        action: 'Sign in and try checkout again.',
      );
      return false;
    }

    final orderRepo = _ref.read(orderRepositoryProvider);
    final createdOrderId = const Uuid().v4();

    try {
      final order = await orderRepo.createOrder(
        orderId: createdOrderId,
        userId: userId,
        storeId: storeId,
        totalPrice: double.tryParse(price) ?? 0.0,
        status: _orderStatus.toLowerCase(),
        orderType: 'delivery',
        orderNumber: createdOrderId,
        deliveryAddress: _userAddress,
        notes: _notes,
      );
      orderNumber = order['order_number']?.toString() ?? createdOrderId;
      lastCheckoutResult = MarketplaceOperationResult.success(order);
      return true;
    } catch (error) {
      lastCheckoutResult = MarketplaceOperationResult.failure(
        code: 'single_order_failed',
        message: 'The order could not be confirmed.',
        action: 'Refresh and try again.',
      );
      return false;
    }
  }

  Future<bool> placeMultipleOrders({
    required String userId,
    required String sharedOrderNumber,
    required List<Map<String, dynamic>> products,
  }) async {
    final orderRepo = _ref.read(orderRepositoryProvider);
    final containsInStore = products.any(
      (product) =>
          (product['productType']?.toString().toUpperCase() ?? '') ==
          'IN_STORE',
    );

    final checkoutResult = await orderRepo.checkoutCart(
      userId: userId,
      orderType: containsInStore ? 'in_store' : 'delivery',
      deliveryAddress: containsInStore ? null : _userAddress,
      notes: _notes,
    );

    lastCheckoutResult = checkoutResult;
    if (!checkoutResult.success || checkoutResult.data == null) {
      return false;
    }

    orderNumber =
        checkoutResult.data!['order_number']?.toString() ?? sharedOrderNumber;
    return true;
  }
}

final getDelivery = Provider((ref) => DeliveryManager(ref));

final likeProvider = Provider((ref) => ref.watch(likeRepositoryProvider));

// favoritesProvider moved to lib/providers/favorites_provider.dart

/// The one [DeliveryFeeNotifier] in the app — an alias for
/// `deliveryFeeProvider`, not a second provider.
///
/// This used to build its own notifier, so the app kept TWO location stores:
/// this one for Near me, the ranked boards, the store profile and the product
/// detail, and `deliveryFeeProvider` for checkout. A shopper who granted
/// location on Near me was asked for it again at checkout, and the distance
/// they had already established was invisible to the screen that prices it.
///
/// An alias rather than a rename because every call site is a plain
/// `watch`/`read` of this name (twelve of them, across explore, near me, store
/// profile and product detail) and none of them needs to change to read the
/// unified instance.
///
/// ONE CONSEQUENCE, ON PURPOSE: checkout calls `clearLocation()` when the
/// shopper edits the address field, and that now clears the customer's
/// coordinates for those other surfaces too. They all guard on
/// `customerLat == 0 && customerLng == 0` and drop their distance line rather
/// than printing `0.0 km`, so this returns them to the state they are already
/// in on a fresh launch — an honest "no distance", not a wrong one.
final deliveryFeeNotifierProvider = deliveryFeeProvider;
