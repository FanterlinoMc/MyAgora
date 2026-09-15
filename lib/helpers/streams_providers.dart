import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
export 'package:myagoraz/compat/firestore_adapter.dart';
import 'package:myagoraz/compat/firestore_adapter.dart';
import 'package:flutter/foundation.dart';
import 'package:myagoraz/providers/cart_checkout_provider.dart';
import 'package:myagoraz/providers/store_porvider.dart';
import 'package:myagoraz/Models/store.dart';
import 'package:myagoraz/Models/product.dart';
import 'package:myagoraz/Models/shopping_feed_model.dart';
import 'package:myagoraz/services/event_bus/app_event_bus.dart';

import '/providers/repository_providers.dart';
import '/services/supabase/supabase_client.dart';
import '/providers/auth_provider.dart';
import '../core/utils/product_category_display.dart';
import 'app_logger.dart';
import 'change_notifiiers.dart';
import 'media_url_resolver.dart';
import 'text_normalizer.dart';

// ============================================================================
// NOTE: This file uses Supabase repositories via Riverpod providers
// All data access goes through the repository pattern
// ============================================================================

// DEPRECATED: Use storeManagerProvider from providers/store_porvider.dart
final storeProvider = Provider((ref) => storeManagerProvider);

// Supabase Provider
final supabaseProvider = Provider((ref) {
  return SupabaseClientManager();
});

// ============================================================================
// Auth & User State Providers
// ============================================================================

final authStateStraem = supabaseUserStreamProvider;

extension SupabaseUserCompat on User {
  String get uid => id;
}

final getUserInfo = FutureProvider.autoDispose((ref) async {
  final clientManager = ref.watch(supabaseProvider);
  final userId = clientManager.userId;
  if (userId == null) return null;

  final userRepo = ref.watch(userRepositoryProvider);
  return await userRepo.getUserById(userId);
});

final getchangeUser = FutureProvider.autoDispose((ref) async {
  final clientManager = ref.watch(supabaseProvider);
  final userId = clientManager.userId;
  if (userId == null) return null;

  final userRepo = ref.watch(userRepositoryProvider);
  return await userRepo.getUserById(userId);
});

// ============================================================================
// Store Providers
// ============================================================================

// Get products for the current user's store
final productRow = FutureProvider.autoDispose<List<ProductModel>>((ref) async {
  final userId = ref.watch(supabaseProvider).userId;
  if (userId == null) return [];

  // Listen for product/store updates to refresh this view
  final eventBus = ref.watch(eventBusProvider);
  final subscription = eventBus.stream.listen((event) {
    if (event is ProductCreatedEvent ||
        event is ProductUpdatedEvent ||
        event is ProductDeletedEvent ||
        event is StoreUpdatedEvent) {
      ref.invalidateSelf();
    }
  });
  ref.onDispose(() => subscription.cancel());

  try {
    final storeRepo = ref.watch(storeRepositoryProvider);
    final stores = await storeRepo.getOwnerStores(userId);
    if (stores.isEmpty) return [];

    final productRepo = ref.watch(productRepositoryProvider);
    return await productRepo.getStoreProducts(storeId: stores.first.id);
  } catch (e) {
    AppLogger.error('Error in productRow provider: $e');
    return [];
  }
});

// Product suggestions
final getProductSuggtion =
    FutureProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>(
        (ref) async {
  try {
    final productRepo = ref.watch(productRepositoryProvider);
    final data = await productRepo.searchProducts('');
    return toQuerySnapshotAdapter(data.map((e) => e.toMap()).toList());
  } catch (e) {
    return QuerySnapshot([]);
  }
});

// View Streams
String? _resolveProfileTargetId(Ref ref) {
  final cache = ref.watch(cacheState);
  final selectedStoreId = ref.watch(selectedStoreIdProvider);
  final currentUserId = ref.watch(currentUserIdProvider);

  final candidates = <String?>[
    cache.randomString?.toString(),
    cache.userId?.toString(),
    selectedStoreId,
    currentUserId,
  ];

  for (final candidate in candidates) {
    final normalized = candidate?.trim();
    if (normalized != null && normalized.isNotEmpty) {
      return normalized;
    }
  }

  return null;
}

Future<StoreModel?> _resolveProfileStore(Ref ref) async {
  final targetId = _resolveProfileTargetId(ref);
  if (targetId == null || targetId.isEmpty) return null;

  final storeRepo = ref.watch(storeRepositoryProvider);
  final ownerStores = await storeRepo.getOwnerStores(targetId);
  if (ownerStores.isNotEmpty) {
    return ownerStores.first;
  }

  return await storeRepo.getStoreById(targetId);
}

final resolvedProfileStoreProvider =
    FutureProvider.autoDispose<StoreModel?>((ref) async {
  try {
    return await _resolveProfileStore(ref);
  } catch (e, stackTrace) {
    // Rethrown, not turned into null: null means "no such store" and the
    // profile said so during an outage. The repositories already answer an
    // empty or non-UUID id, and a missing row, with []/null, so only a real
    // failure reaches here. `profile_view.dart` renders the AsyncError with
    // Retry. The in-file readers (`getStoreView`, `productRowView`,
    // `getStoreOrders`, `getUserPost`) still catch it and return empty.
    AppLogger.error('Error resolving profile store: $e', e, stackTrace);
    rethrow;
  }
});

final getStoreView = FutureProvider.autoDispose<List<StoreModel>>((ref) async {
  try {
    final store = await ref.watch(resolvedProfileStoreProvider.future);
    return store == null ? [] : [store];
  } catch (e) {
    AppLogger.error('Error in getStoreView: $e');
    return [];
  }
});

final getStore = FutureProvider.autoDispose
    .family<List<StoreModel>, String>((ref, ownerId) async {
  if (ownerId.isEmpty) return [];

  final eventBus = ref.watch(eventBusProvider);
  final subscription = eventBus.stream.listen((event) {
    if (event is StoreUpdatedEvent && event.storeId == ownerId) {
      ref.invalidateSelf();
    }
  });
  ref.onDispose(() => subscription.cancel());

  try {
    final storeRepo = ref.watch(storeRepositoryProvider);
    // Many UIs call this with the owner's UID expecting their specific store
    return await storeRepo.getOwnerStores(ownerId);
  } catch (e) {
    AppLogger.error('Error fetching store by owner: $e');
    return [];
  }
});

final storeMap = FutureProvider.autoDispose<List<StoreModel>>((ref) async {
  try {
    final storeRepo = ref.watch(storeRepositoryProvider);
    return await storeRepo.searchStores('');
  } catch (e) {
    return <StoreModel>[];
  }
});

// Parameters for bounding box queries
class MapBounds {
  final double north;
  final double south;
  final double east;
  final double west;
  final String? category;

  MapBounds({
    required this.north,
    required this.south,
    required this.east,
    required this.west,
    this.category,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MapBounds &&
          runtimeType == other.runtimeType &&
          north == other.north &&
          south == other.south &&
          east == other.east &&
          west == other.west &&
          category == other.category;

  @override
  int get hashCode =>
      north.hashCode ^
      south.hashCode ^
      east.hashCode ^
      west.hashCode ^
      category.hashCode;
}

class NearbyStoreQuery {
  final double latitude;
  final double longitude;
  final double radiusKm;
  final String? category;

  const NearbyStoreQuery({
    required this.latitude,
    required this.longitude,
    required this.radiusKm,
    this.category,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NearbyStoreQuery &&
          runtimeType == other.runtimeType &&
          latitude == other.latitude &&
          longitude == other.longitude &&
          radiusKm == other.radiusKm &&
          category == other.category;

  @override
  int get hashCode =>
      latitude.hashCode ^
      longitude.hashCode ^
      radiusKm.hashCode ^
      category.hashCode;
}

final storeSearchProvider = FutureProvider.autoDispose
    .family<List<StoreModel>, String>((ref, query) async {
  if (query.isEmpty) return [];

  final eventBus = ref.watch(eventBusProvider);
  final subscription = eventBus.stream.listen((event) {
    if (event is StoreCreatedEvent || event is StoreUpdatedEvent) {
      ref.invalidateSelf();
    }
  });
  ref.onDispose(() => subscription.cancel());

  try {
    final storeRepo = ref.watch(storeRepositoryProvider);
    return await storeRepo.searchStores(query);
  } catch (e) {
    AppLogger.error('Error in storeSearchProvider: $e');
    return [];
  }
});

final storeMapFiltered = FutureProvider.autoDispose
    .family<List<StoreModel>, MapBounds>((ref, bounds) async {
  final eventBus = ref.watch(eventBusProvider);
  final subscription = eventBus.stream.listen((event) {
    if (event is StoreCreatedEvent || event is StoreUpdatedEvent) {
      ref.invalidateSelf();
    }
  });
  ref.onDispose(() => subscription.cancel());

  try {
    final storeRepo = ref.watch(storeRepositoryProvider);
    return await storeRepo.getStoresInBounds(
      north: bounds.north,
      south: bounds.south,
      east: bounds.east,
      west: bounds.west,
      category: bounds.category,
    );
  } catch (e) {
    AppLogger.error('Error in storeMapFiltered: $e');
    return [];
  }
});

final nearbyStoresMapProvider = FutureProvider.autoDispose
    .family<List<StoreModel>, NearbyStoreQuery>((ref, query) async {
  final eventBus = ref.watch(eventBusProvider);
  final subscription = eventBus.stream.listen((event) {
    if (event is StoreCreatedEvent || event is StoreUpdatedEvent) {
      ref.invalidateSelf();
    }
  });
  ref.onDispose(() => subscription.cancel());

  try {
    final storeRepo = ref.watch(storeRepositoryProvider);
    return await storeRepo.getStoresNearby(
      latitude: query.latitude,
      longitude: query.longitude,
      radiusKm: query.radiusKm,
      category: query.category,
    );
  } catch (e) {
    AppLogger.error('Error in nearbyStoresMapProvider: $e');
    return [];
  }
});

// Legacy alias for compatibility during migration (returns empty to prevent crashes)
final storeMapFilteredLegacy =
    Provider((ref) => const AsyncValue.data(<StoreModel>[]));

final selectedStoreIdProvider = StateProvider<String?>((ref) => null);

final selectedStoreStream =
    FutureProvider.autoDispose.family((ref, String? id) async {
  if (id == null || id.isEmpty) return null;

  final eventBus = ref.watch(eventBusProvider);
  final subscription = eventBus.stream.listen((event) {
    if (event is StoreUpdatedEvent && event.storeId == id) {
      ref.invalidateSelf();
    }
  });
  ref.onDispose(() => subscription.cancel());

  try {
    final storeRepo = ref.watch(storeRepositoryProvider);
    return await storeRepo.getStoreById(id);
  } catch (e) {
    return null;
  }
});

// ============================================================================
// Product Providers
// ============================================================================

final productRowView =
    FutureProvider.autoDispose<List<ProductModel>>((ref) async {
  try {
    final store = await ref.watch(resolvedProfileStoreProvider.future);
    if (store == null) return [];

    final productRepo = ref.watch(productRepositoryProvider);
    return await productRepo.getStoreProducts(storeId: store.id);
  } catch (e) {
    AppLogger.error('Error in productRowView: $e');
    return [];
  }
});

final getUserOrders =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final clientManager = ref.watch(supabaseProvider);
  final userId = clientManager.userId;
  if (userId == null) {
    return Stream.value(QuerySnapshot([]));
  }

  final orderRepo = ref.watch(orderRepositoryProvider);
  return orderRepo.observeUserOrders(userId).map(toQuerySnapshotAdapter);
});

final getStoreOrders =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>(
        (ref) async* {
  try {
    final store = await ref.watch(resolvedProfileStoreProvider.future);
    if (store == null || store.id.isEmpty) {
      yield QuerySnapshot([]);
      return;
    }

    final orderRepo = ref.watch(orderRepositoryProvider);
    yield* orderRepo.observeStoreOrders(store.id).map(toQuerySnapshotAdapter);
  } catch (e) {
    yield QuerySnapshot([]);
  }
});

final orderDetailProvider =
    FutureProvider.autoDispose.family((ref, String orderNumber) async {
  try {
    final orderRepo = ref.watch(orderRepositoryProvider);
    final order = await orderRepo.getOrderById(orderNumber);
    return order != null ? [order] : [];
  } catch (e) {
    return <Map<String, dynamic>>[];
  }
});

final storeOrdersForStoreProvider =
    FutureProvider.autoDispose.family((ref, String storeId) async {
  try {
    final orderRepo = ref.watch(orderRepositoryProvider);
    return await orderRepo.getStoreOrders(storeId: storeId);
  } catch (e) {
    return <Map<String, dynamic>>[];
  }
});

// ============================================================================
// Category Providers
// ============================================================================

final getCategroise = FutureProvider.autoDispose((ref) async {
  // Category provider requires a storeId - returning empty for now
  // UI should call with specific store ID when available
  return <String>[];
});

// ============================================================================
// Cart & Checkout Providers
// ============================================================================

/// A person's public name and photo, for showing them to someone else.
///
/// Read from `public_profiles`, not `users`: `20260912_protect_user_contact.sql`
/// admits a store owner to a shopper's `users` row only after that shopper has
/// ordered from them, so a chat with a shopper who has not ordered showed
/// "Customer" with no photo. The view carries `id, name, photo_url` for
/// everyone and no contact details, so nothing else is selected.
///
/// [fallback] runs only when the view read fails, which is what an
/// unmigrated database (no view) does; there `users` is still readable. A
/// view that answers with no row means there is no such profile, and falls
/// back to nothing.
Future<Map<String, dynamic>?> _publicProfileById(
  SupabaseClient client,
  String userId, {
  required Future<Map<String, dynamic>?> Function(String userId) fallback,
}) async {
  try {
    final rows = await client
        .from('public_profiles')
        .select('id,name,photo_url')
        .eq('id', userId)
        .limit(1);
    return rows.isEmpty ? null : Map<String, dynamic>.from(rows.first);
  } catch (viewError) {
    try {
      return await fallback(userId);
    } catch (e) {
      AppLogger.warning(
        'messageList: no public profile for $userId (view: $viewError)',
        e,
      );
      return null;
    }
  }
}

/// The signed-in reader's conversations, with each counterpart's name and
/// photo and the reader's unread count.
///
/// **This stream re-emits only when a `conversations` row changes.** Marking
/// messages read updates `messages` alone, so the unread counts here (and
/// [unreadMessagesCountProvider], which sums them) stay stale until the next
/// conversation change. Whoever marks a conversation read must refresh it:
///
/// ```dart
/// await ref.read(messageRepositoryProvider).markConversationAsRead(
///   conversationId: roomId,
///   userId: userId,
/// );
/// ref.invalidate(messageList);
/// ```
///
/// Invalidating is the mechanism on purpose, the same one `chat_list.dart`'s
/// retry and pull-to-refresh already use. The alternative, also listening to
/// the reader's `messages` changes, would re-run this provider's per-
/// conversation fan-out (a store read, a profile read and a 200-message unread
/// count each) on every message in every conversation.
final messageList =
    StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  final supabase = ref.watch(supabaseProvider);
  final userId = supabase.userId;
  if (userId == null) {
    return Stream.value(const <Map<String, dynamic>>[]);
  }

  final msgRepo = ref.watch(messageRepositoryProvider);
  final storeRepo = ref.watch(storeRepositoryProvider);
  final userRepo = ref.watch(userRepositoryProvider);

  return msgRepo
      .onUserConversationsChange(userId)
      .asyncMap((conversations) async {
    final result = <Map<String, dynamic>>[];

    for (final conversation in conversations) {
      final conversationId = conversation['id']?.toString() ?? '';
      final storeId = conversation['store_id']?.toString() ?? '';
      final customerId = conversation['user_id']?.toString() ?? '';
      final isCustomerView = customerId == userId;
      final store =
          storeId.isEmpty ? null : await storeRepo.getStoreById(storeId);
      // Only the store side shows the customer, so a shopper reading their
      // own list does not look themselves up.
      final customer = isCustomerView || customerId.isEmpty
          ? null
          : await _publicProfileById(
              supabase.client,
              customerId,
              fallback: userRepo.getUserById,
            );
      final unreadCount = conversationId.isEmpty
          ? 0
          : await msgRepo.getConversationUnreadCount(
              conversationId: conversationId,
              userId: userId,
            );

      final counterpartName = isCustomerView
          ? (store?.businessName ?? 'Store unavailable')
          : (customer?['name']?.toString().trim().isNotEmpty == true
              ? customer!['name'].toString()
              : 'Customer');
      final counterpartPhoto = isCustomerView
          ? (store?.photoUrl ?? '')
          : resolveMediaUrl(
              customer?['photo_url']?.toString() ?? '',
              bucketCandidates: profileImageBuckets,
            );
      final previewText =
          conversation['last_message']?.toString().trim().isNotEmpty == true
              ? conversation['last_message'].toString()
              : 'Started a conversation';

      result.add({
        'roomId': conversationId,
        'userId': userId,
        'customerId': customerId,
        'storeId': storeId,
        'senderId': storeId,
        'isMe': false,
        'name': counterpartName,
        'photoUrl': counterpartPhoto,
        'message': previewText,
        'timestamp':
            conversation['last_message_at'] ?? conversation['created_at'],
        'unreadCount': unreadCount,
        'hasUnread': unreadCount > 0,
        'isCustomerView': isCustomerView,
        'storeName': store?.businessName ?? 'Store unavailable',
      });
    }

    result.sort((a, b) {
      final left = DateTime.tryParse(a['timestamp']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final right = DateTime.tryParse(b['timestamp']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return right.compareTo(left);
    });

    return result;
  });
});

final unreadMessagesCountProvider =
    Provider.autoDispose<AsyncValue<int>>((ref) {
  final conversationsAsync = ref.watch(messageList);
  return conversationsAsync.whenData(
    (conversations) => conversations.fold<int>(
      0,
      (total, conversation) =>
          total + ((conversation['unreadCount'] as int?) ?? 0),
    ),
  );
});

/// Pure Stream version for active chat screen (instant messaging)
final chatMessagesStreamProvider = StreamProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, chatRoomId) {
  final repo = ref.watch(messageRepositoryProvider);
  return repo.onConversationMessagesChange(chatRoomId);
});

final getCart =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final userId = ref.watch(supabaseProvider).userId;
  if (userId == null) return Stream.value(QuerySnapshot([]));

  final cartRepo = ref.watch(cartRepositoryProvider);
  return cartRepo.observeCart(userId).map(toQuerySnapshotAdapter);
});

// ============================================================================
// Product Detail Providers
// ============================================================================

final getProductDetail =
    FutureProvider.autoDispose<List<ProductModel>>((ref) async {
  try {
    final productRepo = ref.watch(productRepositoryProvider);
    return await productRepo.searchProducts('');
  } catch (e) {
    return <ProductModel>[];
  }
});

// ============================================================================
// Migration stubs for notifications/posts used by legacy UI
// These provide minimal, safe defaults while full Supabase implementations are added.
// ============================================================================

// Simple posts provider (used by feed pages)
final getPosts =
    FutureProvider.autoDispose<List<ShoppingFeedModel>>((ref) async {
  final eventBus = ref.watch(eventBusProvider);
  final sub = eventBus.stream.listen((event) {
    if (event is ProductCreatedEvent ||
        event is ProductDeletedEvent ||
        event is StoreCreatedEvent ||
        event is PostCreatedEvent ||
        event is PostUpdatedEvent ||
        (event is GenericTableChangeEvent &&
            (event.tableName == 'posts' || event.tableName == 'products'))) {
      ref.invalidateSelf();
    }
  });
  ref.onDispose(() => sub.cancel());

  try {
    final feedRepo = ref.watch(shoppingFeedRepositoryProvider);
    return await feedRepo.getFeedPosts();
  } catch (e) {
    return [];
  }
});

/// A named store's posts, keyed rather than resolved.
///
/// [getUserPost] below answers "the posts of whichever store the profile
/// provider resolves to", and that provider prefers `cacheState.randomString`
/// — the id of the last store the reader *looked at*. That is correct when the
/// profile itself was resolved the same way, and wrong the moment a caller
/// renders a store it already holds: an owner landing on their own storefront
/// would read their own name, stats and products above a rival's posts.
///
/// Keyed on `(storeId, ownerId)` rather than on a `StoreModel` because a
/// provider family key has to be value-equal; the two ids are exactly what the
/// body needs — the first to query, the second because a post event may carry
/// either. Same record-key shape as `getProductsFamily`.
final getStorePostsFamily = FutureProvider.autoDispose
    .family<List<ShoppingFeedModel>, ({String storeId, String ownerId})>(
        (ref, key) async {
  if (key.storeId.isEmpty) return const <ShoppingFeedModel>[];

  final eventBus = ref.watch(eventBusProvider);

  // Subscribed OUTSIDE the try: an `onDispose` registered inside a block that
  // may now rethrow is a listener that outlives the provider on the failure
  // path.
  final sub = eventBus.stream.listen((event) {
    if (_postsEventConcerns(event, key)) ref.invalidateSelf();
  });
  ref.onDispose(() => sub.cancel());

  final feedRepo = ref.watch(shoppingFeedRepositoryProvider);

  try {
    return await feedRepo.getFeedPosts(storeId: key.storeId);
  } catch (e) {
    // Logged and RETHROWN, not swallowed into an empty list. Returning `[]`
    // here put the provider in the data state, so `postsAsync.when`'s error
    // branch was unreachable and a store whose posts failed to load read as a
    // store with nothing to say — with no retry, because the retry lives in
    // the branch that never ran. Both feed slivers handle the error state.
    AppLogger.error('Error in getStorePostsFamily(${key.storeId}): $e');
    rethrow;
  }
});

/// Whether [event] can have changed *this* store's posts.
///
/// `getFeedPosts` selects the `posts` table and nothing else — no join to
/// `stores`, no join to `products` — so a product change or a store rename
/// cannot alter a row this provider returns. The old predicate invalidated on
/// both, and on every `GenericTableChangeEvent` for three tables regardless of
/// which store the changed row belonged to: any shop in the marketplace
/// posting anything re-fetched every open storefront's feed.
///
/// Two events stay deliberately broad. `PostUpdatedEvent` carries only a
/// `postId`, so there is no store to compare and a miss would mean an owner
/// editing their own caption never sees it change; and a `posts` row whose
/// record arrives without a `store_id` is re-fetched rather than assumed
/// irrelevant. Both fail toward one extra query, never toward stale content.
bool _postsEventConcerns(
  AppEvent event,
  ({String storeId, String ownerId}) key,
) {
  if (event is PostCreatedEvent) {
    return event.storeId == null ||
        event.storeId == key.storeId ||
        event.storeId == key.ownerId;
  }
  if (event is PostUpdatedEvent) return true;
  if (event is GenericTableChangeEvent && event.tableName == 'posts') {
    final storeId = event.record['store_id']?.toString();
    return storeId == null ||
        storeId.isEmpty ||
        storeId == key.storeId ||
        storeId == key.ownerId;
  }
  return false;
}

final getUserPost =
    FutureProvider.autoDispose<List<ShoppingFeedModel>>((ref) async {
  final eventBus = ref.watch(eventBusProvider);

  try {
    final store = await ref.watch(resolvedProfileStoreProvider.future);
    if (store == null) return [];

    // Listen for updates related to this specific owner
    final sub = eventBus.stream.listen((event) {
      if (event is ProductCreatedEvent ||
          event is ProductDeletedEvent ||
          (event is StoreUpdatedEvent &&
              (event.storeId == store.id || event.storeId == store.ownerId)) ||
          (event is PostCreatedEvent &&
              (event.storeId == store.id || event.storeId == store.ownerId)) ||
          event is PostUpdatedEvent ||
          (event is GenericTableChangeEvent &&
              (event.tableName == 'posts' ||
                  event.tableName == 'products' ||
                  event.tableName == 'stores'))) {
        ref.invalidateSelf();
      }
    });
    ref.onDispose(() => sub.cancel());

    final feedRepo = ref.watch(shoppingFeedRepositoryProvider);
    return await feedRepo.getFeedPosts(storeId: store.id);
  } catch (e) {
    AppLogger.error('Error in getUserPost: $e');
    return [];
  }
});

// Alias for getUserPost used in legacy/different parts of UI
final getUserPostView = getUserPost;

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

final getProductDetailById = FutureProvider.autoDispose
    .family<List<ProductModel>, ProductDetailParams>((ref, params) async {
  final eventBus = ref.watch(eventBusProvider);
  final subscription = eventBus.stream.listen((event) {
    if (event is ProductUpdatedEvent && event.productId == params.productId) {
      ref.invalidateSelf();
    }
  });
  ref.onDispose(() => subscription.cancel());

  try {
    final productRepo = ref.watch(productRepositoryProvider);
    final product = await productRepo.getProductById(params.productId);
    return product != null ? [product] : [];
  } catch (e, stackTrace) {
    // Rethrown, not turned into []: an empty list is "not available" (no such
    // row, which `getProductById` answers with null), and the product page
    // said so during an outage. `detail_page.dart` renders the AsyncError as
    // its failed state with Retry.
    AppLogger.error('Error in getProductDetailById: $e', e, stackTrace);
    rethrow;
  }
});

final getProductsFamily = FutureProvider.autoDispose
    .family((ref, ({String storeId, String productType}) arg) async {
  final eventBus = ref.watch(eventBusProvider);
  final sub = eventBus.stream.listen((event) {
    if (event is ProductCreatedEvent ||
        event is ProductUpdatedEvent ||
        event is ProductDeletedEvent ||
        (event is StoreUpdatedEvent && event.storeId == arg.storeId) ||
        (event is GenericTableChangeEvent &&
            (event.tableName == 'products' ||
                (event.tableName == 'stores' &&
                    event.record['id'] == arg.storeId)))) {
      ref.invalidateSelf();
    }
  });
  ref.onDispose(() => sub.cancel());

  try {
    final productRepo = ref.watch(productRepositoryProvider);
    final allProducts = await productRepo.getStoreProducts(
      storeId: arg.storeId,
    );

    if (arg.productType.isEmpty) {
      return allProducts;
    }

    final requestedType = normalizeProductCategoryLabel(arg.productType);
    return allProducts
        .where((p) =>
            normalizeProductCategoryLabel(p.category).toLowerCase() ==
                requestedType.toLowerCase() ||
            p.productType.toLowerCase() == arg.productType.toLowerCase())
        .toList();
  } catch (e, stackTrace) {
    // Rethrown, not turned into []: the store grid said "No products found"
    // during an outage. `getStoreProducts` answers an empty store id, and a
    // store with no rows, with [], so empty still means empty. Readers with
    // an error branch: `store_products_grid.dart`,
    // `store_profile_desktop_catalogue.dart`, `product_row_view.dart`, and
    // merchant's `profile/product_row.dart` (`ErrorRetryWidget`).
    AppLogger.error('Error in getProductsFamily: $e', e, stackTrace);
    rethrow;
  }
});

// ============================================================================
// Message Providers
// ============================================================================

final getMessages =
    StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  final route = ref.watch(cacheState);
  final roomId = route.roomId;
  if (roomId == null || roomId.isEmpty) return Stream.value([]);

  final userId = ref.watch(supabaseProvider).userId;

  final repo = ref.watch(messageRepositoryProvider);
  return repo.onConversationMessagesChange(roomId).map(
        (data) => data
            .map((m) => {
                  'message': m['content'],
                  'isMe': m['sender_id'] == userId,
                  'newMassage': m['created_at'],
                })
            .toList(),
      );
});

final getStoreProductCategories =
    FutureProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>(
        (ref) async {
  final userId = ref.watch(supabaseProvider).userId;
  if (userId == null) return QuerySnapshot([]);

  try {
    final storeRepo = ref.watch(storeRepositoryProvider);
    final stores = await storeRepo.getOwnerStores(userId);
    return toQuerySnapshotAdapter(stores.map((e) => e.toMap()).toList());
  } catch (e) {
    return QuerySnapshot([]);
  }
});

final reviewstream = FutureProvider.autoDispose((ref) async {
  return <Map<String, dynamic>>[];
});

final getCheckOut =
    FutureProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>(
        (ref) async {
  // Returning an adapter to mimic Firestore QuerySnapshot for legacy UI
  return toQuerySnapshotAdapter(<Map<String, dynamic>>[]);
});

final cartCheckoutProvider =
    StateNotifierProvider<CartCheckoutProvider, List<Map<String, dynamic>>>(
        (ref) {
  return CartCheckoutProvider(ref);
});

// ============================================================================
// Like & Favorite Providers
// ============================================================================

final getLikes = FutureProvider.autoDispose((ref) async {
  return <Map<String, dynamic>>[];
});

final getFavorites =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final userId = ref.watch(authStateStraem).value?.uid;
  if (userId == null)
    return Stream.value(QuerySnapshot<Map<String, dynamic>>([]));

  final favRepo = ref.watch(favoriteRepositoryProvider);
  final productRepo = ref.watch(productRepositoryProvider);

  return favRepo.observeFavoriteProducts(userId).asyncMap((data) async {
    final products = <Map<String, dynamic>>[];
    for (final favorite in data) {
      if (favorite['product_id'] == null) {
        continue;
      }

      final product = await productRepo.getProductById(
        favorite['product_id'].toString(),
      );
      if (product != null && product.isActive) {
        products.add(product.toMap());
      }
    }

    return toQuerySnapshotAdapter(products);
  });
});

final getFavoriteStores =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  final userId = ref.watch(authStateStraem).value?.uid;
  if (userId == null)
    return Stream.value(QuerySnapshot<Map<String, dynamic>>([]));

  final favRepo = ref.watch(favoriteRepositoryProvider);
  final storeRepo = ref.watch(storeRepositoryProvider);

  return favRepo.observeFavoriteStores(userId).asyncMap((data) async {
    final stores = <Map<String, dynamic>>[];
    for (final favorite in data) {
      if (favorite['store_id'] == null) {
        continue;
      }

      final store = await storeRepo.getStoreById(
        favorite['store_id'].toString(),
      );
      if (store != null && store.exists) {
        stores.add(store.toMap());
      }
    }

    return toQuerySnapshotAdapter(stores);
  });
});

// ============================================================================
// Offer Providers
// ============================================================================

final offersForMyStoreProvider = FutureProvider.autoDispose((ref) async {
  return <Map<String, dynamic>>[];
});

final offersByProductProvider =
    FutureProvider.autoDispose.family((ref, String productId) async {
  return <Map<String, dynamic>>[];
});

// ============================================================================
// Discovery Filter Providers
// ============================================================================

final discoverySearchQueryProvider = StateProvider<String>((ref) => '');
final discoveryCategoryProvider = StateProvider<String>((ref) => 'All');

/// The price slider's full range, and the default of
/// [discoveryPriceRangeProvider]. A range at this end is "no price filter".
///
/// Search's `kSearchPriceFullRange` (discovery's `search_providers.dart`)
/// holds the same numbers for the slider itself. It cannot be imported from
/// here: that file imports this one.
const RangeValues kDiscoveryPriceFullRange = RangeValues(0, 5000);

final discoveryPriceRangeProvider =
    StateProvider<RangeValues>((ref) => kDiscoveryPriceFullRange);

/// Sent as `maxPrice` when the shopper has not capped the price.
///
/// The slider stops at 5000, and its end used to be sent as a real bound, so
/// Search silently hid every product priced over 5000 EGP (a filter nobody
/// set). `getDiscoveryProducts` takes a non-nullable `maxPrice` and always
/// applies `.lte`, so "no bound" is written as a value no product can reach:
/// `products.price` is DOUBLE PRECISION and the product forms cap a price at
/// 999,999.99 (`validator_provider.dart`). Written without an exponent on
/// purpose: `1e12` prints as `1000000000000.0`, which PostgREST parses as-is,
/// while larger doubles print as `1e+21`, whose `+` a query string can decode
/// as a space. Once storefront makes `maxPrice` nullable this becomes `null`.
const double _kDiscoveryUncappedMaxPrice = 1e12;

/// The `maxPrice` to send for [range]: its end, unless the end handle sits at
/// the slider's maximum, which means "any price".
///
/// Use it for every discovery query that takes [discoveryPriceRangeProvider],
/// so the grid and the category facet counts filter on the same bound.
double discoveryMaxPriceFor(RangeValues range) =>
    range.end >= kDiscoveryPriceFullRange.end
        ? _kDiscoveryUncappedMaxPrice
        : range.end;

final discoveryLocationProvider = StateProvider<String>((ref) => 'All');
final discoverySortProvider = StateProvider<String>((ref) => 'newest');

/// How many discovery products a single query may return.
///
/// `getDiscoveryProducts` defaults to 50 and this provider used to accept that
/// silently, which made screen 1c's live "Products N" count top out at 50 and
/// quietly stop being true. 200 clears the real dataset by a wide margin; the
/// screen still renders "200+" rather than a flat number when a result set
/// reaches it, because a capped count that does not say it is capped is the
/// ambiguity that screen exists to remove.
///
/// This is a ceiling, not a fix: the filtering and sorting below still happen
/// client-side, and none of it scales past a few hundred products.
const int kDiscoveryProductLimit = 200;

/// A page of discovery products, and whether there were more.
///
/// [truncated] is measured against what the *repository* returned, before the
/// client-side location pass below drops anything. Inferring it from the final
/// list length would hide the cap the moment any filter is set: 200 rows in,
/// one dropped, 199 out, and the "200+" that says the count is incomplete
/// never appears.
class DiscoveryProducts {
  final List<Map<String, dynamic>> items;
  final bool truncated;

  const DiscoveryProducts({required this.items, required this.truncated});

  static const DiscoveryProducts empty =
      DiscoveryProducts(items: <Map<String, dynamic>>[], truncated: false);
}

/// Turns repository rows into the maps the discovery surfaces render, and
/// applies the one filter the repository cannot.
///
/// Extracted so screen 3b's category facet counts can be computed over exactly
/// the same post-processing the grid gets. The facet query differs from the
/// grid's in one parameter (`category: 'All'`); if it differed in the *city*
/// pass as well, the rail would print "Fashion 98" beside a grid showing 40,
/// which is the class of contradiction this screen family exists to remove.
///
/// The location filter runs here rather than in SQL because product rows do
/// not reliably carry `city` — the store record is the source of truth, and
/// it is only joined once the row has been enriched.
List<Map<String, dynamic>> enrichDiscoveryProducts({
  required List<ProductModel> products,
  required Map<String, StoreModel> storesById,
  required String location,
}) {
  return products
      .where((product) => product.productType.toUpperCase() == 'DELIVERY')
      .map((product) {
    final store = storesById[product.storeId];
    final data = product.toMap();
    if (store != null) {
      data['city'] = store.city;
      data['storeCity'] = store.city;
      data['storeCategory'] = store.categories;
      data['storeName'] =
          product.storeName ?? data['storeName'] ?? store.businessName;
      // Screen 1c's card reads "Store name · 4.6". The rating is the
      // store's own `stores.rating`, carried across here rather than
      // re-fetched per card; 0 means unrated and the card drops it.
      data['storeRating'] = store.rating;
    }
    return data;
  }).where((data) {
    if (location == 'All') return true;
    final city = ((data['city'] ?? data['storeCity'])?.toString() ?? '')
        .trim()
        .toLowerCase();
    return city == location.trim().toLowerCase();
  }).toList();
}

final discoveryProductsStreamProvider =
    FutureProvider.autoDispose<DiscoveryProducts>((ref) async {
  final query = ref.watch(discoverySearchQueryProvider);
  final category = ref.watch(discoveryCategoryProvider);
  final priceRange = ref.watch(discoveryPriceRangeProvider);
  final location = ref.watch(discoveryLocationProvider);
  final sort = ref.watch(discoverySortProvider);

  final eventBus = ref.watch(eventBusProvider);
  final sub = eventBus.stream.listen((event) {
    if (event is ProductCreatedEvent ||
        event is ProductUpdatedEvent ||
        event is ProductDeletedEvent ||
        (event is GenericTableChangeEvent && event.tableName == 'products')) {
      ref.invalidateSelf();
    }
  });
  ref.onDispose(() => sub.cancel());

  try {
    final productRepo = ref.watch(productRepositoryProvider);
    final stores = await ref.watch(getStores.future);
    final storesById = {
      for (final store in stores)
        if (store.id.isNotEmpty) store.id: store,
    };

    final products = await productRepo.getDiscoveryProducts(
      query: query,
      category: category,
      // Product rows do not reliably carry city; apply location after
      // enriching with the source-of-truth store record.
      location: 'All',
      minPrice: priceRange.start,
      maxPrice: discoveryMaxPriceFor(priceRange),
      sort: sort,
      limit: kDiscoveryProductLimit,
    );

    // Measured here, against the repository's own page, not against what
    // survives the filters below.
    final truncated = products.length >= kDiscoveryProductLimit;

    final items = enrichDiscoveryProducts(
      products: products,
      storesById: storesById,
      location: location,
    );

    return DiscoveryProducts(items: items, truncated: truncated);
  } catch (e, stackTrace) {
    // Rethrown, not turned into `DiscoveryProducts.empty`: an empty page made
    // Search print "Nothing matched" during an outage. As an AsyncError it
    // reaches Search's `failed` state (discovery_page.dart), which offers a
    // retry. `getDiscoveryProducts` still answers an unmigrated database
    // (PGRST205) with no rows, so that case stays an honest empty result.
    AppLogger.error('Error in discoveryProductsProvider: $e', e, stackTrace);
    rethrow;
  }
});

final getRandomProduct =
    FutureProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>(
        (ref) async {
  try {
    final productRepo = ref.watch(productRepositoryProvider);
    final data = await productRepo.searchProducts('');
    final deliveryOnly =
        data.where((p) => p.productType.toUpperCase() == 'DELIVERY').toList();
    return toQuerySnapshotAdapter(deliveryOnly.map((e) => e.toMap()).toList());
  } catch (e) {
    return QuerySnapshot([]);
  }
});

final allProductsStreamProvider =
    StreamProvider.autoDispose<QuerySnapshot<Map<String, dynamic>>>((ref) {
  try {
    return Supabase.instance.client
        .from('products')
        .stream(primaryKey: ['id']).map((data) {
      final deliveryOnly = data
          .where((m) => (m['product_type'] ?? '').toUpperCase() == 'DELIVERY')
          .toList();
      return toQuerySnapshotAdapter(deliveryOnly);
    });
  } catch (e) {
    return Stream.value(QuerySnapshot([]));
  }
});

final getProducts = allProductsStreamProvider;

final getStores = StreamProvider.autoDispose<List<StoreModel>>((ref) {
  return Supabase.instance.client.from('stores').stream(primaryKey: ['id']).map(
      (data) => data.map((m) => StoreModel.fromMap(m)).toList());
});

final allStoresLocationsProvider = getStores;

// Selected category provider
final selectedCategoryProvider = StateProvider<String>((ref) => 'All');
