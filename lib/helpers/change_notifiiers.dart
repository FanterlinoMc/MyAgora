import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myagoraz/providers/validator_provider.dart';
import 'package:uuid/uuid.dart';

// Note: Firebase imports removed - use Supabase services instead
import '../providers/cache_provider.dart';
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


final likeProvider = Provider((ref) => ref.watch(likeRepositoryProvider));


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
