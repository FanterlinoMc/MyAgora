import 'package:clowdstores/providers/validator_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../Data/firestore_service.dart';
import '../Data/sign_In_google.dart';
import '../providers/cache_provider.dart';
import '../providers/checkout_provider.dart';
import '../providers/deep_link.dart';
import '../providers/delivery_fee.dart';
import '../providers/delivery_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/like_provider.dart';
import '../providers/messages_pro.dart';
import '../providers/order.dart';
import '../providers/product_provider.dart';
import '../providers/review_provider.dart';
import '../providers/shoppingfeed_pro.dart';
import '../providers/store_porvider.dart';
import '../providers/user_provider.dart';

final firestoreService = FirestoreService();

final checkoutProvider = ChangeNotifierProvider((ref) => CheckoutProvider());
final signInWithGoogleProvider =
    ChangeNotifierProvider<SignInWithGoogle>((ref) {
  return SignInWithGoogle();
});

final sendMessageNotifer =
    ChangeNotifierProvider<MessagesPro>((ref) => MessagesPro());

//final fcmNotifer = ChangeNotifierProvider<FcmProvider>((ref) => FcmProvider());

final productPro =
    ChangeNotifierProvider<ProductProvider>((ref) => ProductProvider());
final productTypePro = ChangeNotifierProvider<ProductProducttypProvider>(
    (ref) => ProductProducttypProvider());

final isUserNotifer = ChangeNotifierProvider<UserPro>((ref) => UserPro());
final isChangeUserNotifer =
    ChangeNotifierProvider<ChangeUserPro>((ref) => ChangeUserPro());

// final orderNotifer =
// ChangeNotifierProvider<OrderProvider>((ref) => OrderProvider());

final cartNotifer =
    ChangeNotifierProvider<CartProvider>((ref) => CartProvider());

final storeNotifer =
    ChangeNotifierProvider<StoreProvider>((ref) => StoreProvider());

final addReview =
    ChangeNotifierProvider<ReviewProvider>((ref) => ReviewProvider());
final cacheState =
    ChangeNotifierProvider<CacheProvider>((ref) => CacheProvider());
final validatorProvider =
    ChangeNotifierProvider<ValidatorProvider>((ref) => ValidatorProvider());
final clowdLink = ChangeNotifierProvider<ClowdLink>((ref) => ClowdLink());
final signIn =
    ChangeNotifierProvider<SignInWithGoogle>((ref) => SignInWithGoogle());
final postNotifire = ChangeNotifierProvider<ShoppingFeedProvider>(
    (ref) => ShoppingFeedProvider());
final getDelivery = ChangeNotifierProvider<Delivery>((ref) => Delivery());

final likeProvider = ChangeNotifierProvider<LikeProvider>((ref) {
  return LikeProvider();
});

final favoritesProvider = ChangeNotifierProvider<FavoritesProvider>((ref) {
  return FavoritesProvider();
});

/// Riverpod ChangeNotifierProvider for DeliveryFeeNotifier
final deliveryFeeNotifierProvider =
    ChangeNotifierProvider<DeliveryFeeNotifier>((ref) {
  return DeliveryFeeNotifier();
});
