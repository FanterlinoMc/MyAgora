import 'package:Myagoraz/providers/cart_checkout_provider.dart';
import 'package:Myagoraz/providers/store_porvider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../Data/fire_store_streams.dart';
import '../systems/providers.dart';

final getStreams = Provider<CloudStreams>((ref) => CloudStreams());
// Removed getStrea provider as it was using undefined StoreProfile class
//final getProductRow = Provider<ProductRow>((ref) =>  ProductRow());

final storeProvider = Provider<StoreProvider>((ref) => StoreProvider());

// UI selection state: currently selected store category; null means "All"

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

//**User Streams */

final authStateStraem = StreamProvider((ref) {
  return ref.watch(firebaseAuthProvider).authStateChanges();
});

final getStores = StreamProvider.autoDispose((ref) {
  final streams = ref.watch(getStreams);
  return streams.getStores();
});
final getPosts = StreamProvider.autoDispose((ref) {
  final streams = ref.watch(getStreams);
  return streams.getPost();
});
final getUserPost = StreamProvider.autoDispose((ref) {
  final streams = ref.watch(getStreams);
  return streams.getUserPost();
});

final getUserPostView = StreamProvider.autoDispose((ref) {
  final streams = ref.watch(getStreams);
  return streams.getUserPostView();
});

final getStore =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.getStore();
});
// final storeMapCat = StreamProvider.autoDispose<QuerySnapshot>((ref) {
// final streams = ref.watch(getStreams);
// return streams.storeMapCat();
// });
//
final getUserInfo =
    StreamProvider.autoDispose<DocumentSnapshot<Map<String, dynamic>>?>((ref) {
  return ref.watch(authStateStraem).when(
        data: (user) {
          if (user == null) return Stream.value(null);
          final streams = ref.watch(getStreams);
          return streams.getUsers();
        },
        loading: () => const Stream.empty(),
        error: (e, st) => Stream.error(e, st),
      );
});

final getchangeUser =
    StreamProvider.autoDispose<DocumentSnapshot<Map<String, dynamic>>?>((ref) {
  return ref.watch(authStateStraem).when(
        data: (user) {
          if (user == null) return Stream.value(null);
          final streams = ref.watch(getStreams);
          return streams.getChangeUser();
        },
        loading: () => const Stream.empty(),
        error: (e, st) => Stream.error(e, st),
      );
});

final productRow = StreamProvider.autoDispose<
    List<QueryDocumentSnapshot<Map<String, dynamic>>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.productRow();
});
final getProductSuggtion = StreamProvider.autoDispose<
    List<QueryDocumentSnapshot<Map<String, dynamic>>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.getProductSuggtion();
});

//**View Streams */
final getStoreView = StreamProvider.autoDispose<QuerySnapshot>((ref) {
  final streams = ref.watch(getStreams);
  return streams.getStoreView();
});
final storeMap =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.storeMap();
});

// New: stores stream that reacts to selectedCategoryProvider changes
final storeMapFiltered =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final streams = ref.watch(getStreams);
  final category = ref.watch(selectedCategoryProvider);
  return streams.storeMapByCategory(category);
});

// Selected store document stream; null -> empty
final selectedStoreIdProvider = StateProvider<String?>((ref) => null);
final selectedStoreStream = StreamProvider.autoDispose
    .family<DocumentSnapshot<Map<String, dynamic>>?, String?>((ref, id) {
  if (id == null || id.isEmpty) return const Stream.empty();
  final streams = ref.watch(getStreams);
  return streams.getStoreById(id);
});

final productRowView = FutureProvider.autoDispose<
    List<QueryDocumentSnapshot<Map<String, dynamic>>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.productRowView();
});

final getUserOrders =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.getUserOrders();
});
final getStoreOrders =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.getStoreOrders();
});

// Order detail stream provider
final orderDetailProvider = StreamProvider.autoDispose
    .family<QuerySnapshot<Map<String, dynamic>>, String>((ref, orderNumber) {
  final streams = ref.watch(getStreams);
  return streams.getOrderDetails(orderNumber);
});

// Store orders for specific store
final storeOrdersForStoreProvider = StreamProvider.autoDispose
    .family<QuerySnapshot<Map<String, dynamic>>, String>((ref, storeId) {
  final streams = ref.watch(getStreams);
  return streams.getStoreOrdersForStore(storeId);
});
final getCategroise =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.getCategroise();
});

final messageList =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.messageList();
});
final getCart =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.getCart();
});
// final messageLis =
//     StreamProvider.autoDispose<DocumentSnapshot<Map<String, dynamic>>>((ref) {
//   final streams = ref.watch(getStreams);
//   return streams.messageLis();
// });

final getProductDetail = StreamProvider.autoDispose<
    List<QueryDocumentSnapshot<Map<String, dynamic>>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.getProductDetail();
});

// Parameter class for product detail lookup
class ProductDetailParams {
  final String productId;
  final String? storeId;

  const ProductDetailParams({
    required this.productId,
    this.storeId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductDetailParams &&
          runtimeType == other.runtimeType &&
          productId == other.productId &&
          storeId == other.storeId;

  @override
  int get hashCode => productId.hashCode ^ (storeId?.hashCode ?? 0);
}

// New provider that accepts productId and storeId as parameters
final getProductDetailById = StreamProvider.autoDispose.family<
    List<QueryDocumentSnapshot<Map<String, dynamic>>>,
    ProductDetailParams>((ref, params) {
  final streams = ref.watch(getStreams);
  return streams.getProductDetailById(
    productId: params.productId,
    storeId: params.storeId,
  );
});
final getRandomProduct = StreamProvider.autoDispose<
    List<QueryDocumentSnapshot<Map<String, dynamic>>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.getRandomProduct();
});
final getProducts = StreamProvider.autoDispose<
    List<QueryDocumentSnapshot<Map<String, dynamic>>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.getProduct();
});
final getMessages =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.chatRoom();
});

final getStoreProductCategories =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.getStoreProductCategories();
});
final reviewstream =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.reviewStream();
});
final getCheckOut =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.getCheckOut();
});

final cartCheckoutProvider =
    StateNotifierProvider<CartCheckoutProvider, List<Map<String, dynamic>>>(
        (ref) {
  return CartCheckoutProvider();
});

final getLikes =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.getLikes();
});

final getFavorites =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.getFavorites();
});

final getFavoriteStores =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.getFavoriteStores();
});

// Offers streams
final offersForMyStoreProvider =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.getOffersForMyStore();
});

final offersByProductProvider = StreamProvider.autoDispose
    .family<QuerySnapshot<Map<String, dynamic>>, String>((ref, productId) {
  final streams = ref.watch(getStreams);
  return streams.getOffersByProduct(productId);
});
// final likeProviders = ChangeNotifierProvider<LikeProvider>((ref) {
// return LikeProvider();
// });
//
//
//
//

// Discovery filter providers
final discoverySearchQueryProvider = StateProvider<String>((ref) => '');
final discoveryCategoryProvider = StateProvider<String>((ref) => 'All');
final discoveryPriceRangeProvider =
    StateProvider<RangeValues>((ref) => const RangeValues(0, 5000));
final discoveryLocationProvider = StateProvider<String>((ref) => 'All');
final discoverySortProvider = StateProvider<String>((ref) => 'newest');

final discoveryProductsStreamProvider = StreamProvider.autoDispose<
    List<QueryDocumentSnapshot<Map<String, dynamic>>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.getDeliveryProducts();
});

final allProductsStreamProvider = StreamProvider.autoDispose<
    List<QueryDocumentSnapshot<Map<String, dynamic>>>>((ref) {
  final streams = ref.watch(getStreams);
  return streams.getDeliveryProducts();
});

final allStoresLocationsProvider =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  return CloudStreams.getStoreLocations();
});
