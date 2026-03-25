import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'repository_providers.dart';

Stream<T> _pollStream<T>(
  Future<T> Function() loader, {
  Duration interval = const Duration(seconds: 15),
}) async* {
  yield await loader();
  yield* Stream.periodic(interval).asyncMap((_) => loader());
}

// ============================================================================
// FAVORITES PROVIDERS
// ============================================================================

// Get user favorite stores
final userFavoritesProvider =
    FutureProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, userId) async {
    final favoriteRepository = ref.watch(favoriteRepositoryProvider);
    return favoriteRepository.getUserFavorites(userId);
  },
);

// Check if user favorited store
final isFavoriteProvider =
    FutureProvider.family.autoDispose<bool, IsFavoriteParams>(
  (ref, params) async {
    final favoriteRepository = ref.watch(favoriteRepositoryProvider);
    return favoriteRepository.isFavoriteStore(
      userId: params.userId,
      storeId: params.storeId,
    );
  },
);

// Add favorite provider
final addFavoriteProvider = FutureProvider.family<void, AddFavoriteParams>(
  (ref, params) async {
    final favoriteRepository = ref.watch(favoriteRepositoryProvider);
    await favoriteRepository.addFavoriteStore(
      favoriteId: params.favoriteId,
      userId: params.userId,
      storeId: params.storeId,
    );
    ref.invalidate(userFavoritesProvider(params.userId));
    ref.invalidate(isFavoriteProvider(
      IsFavoriteParams(userId: params.userId, storeId: params.storeId),
    ));
  },
);

// Remove favorite provider
final removeFavoriteProvider =
    FutureProvider.family<void, RemoveFavoriteParams>(
  (ref, params) async {
    final favoriteRepository = ref.watch(favoriteRepositoryProvider);
    await favoriteRepository.removeFavoriteStore(
      userId: params.userId,
      storeId: params.storeId,
    );
    ref.invalidate(userFavoritesProvider(params.userId));
    ref.invalidate(isFavoriteProvider(
      IsFavoriteParams(userId: params.userId, storeId: params.storeId),
    ));
  },
);

class IsFavoriteParams {
  final String userId;
  final String storeId;

  IsFavoriteParams({required this.userId, required this.storeId});
}

class AddFavoriteParams {
  final String favoriteId;
  final String userId;
  final String storeId;

  AddFavoriteParams({
    required this.favoriteId,
    required this.userId,
    required this.storeId,
  });
}

class RemoveFavoriteParams {
  final String userId;
  final String storeId;

  RemoveFavoriteParams({
    required this.userId,
    required this.storeId,
  });
}

// ============================================================================
// NOTIFICATION PROVIDERS
// ============================================================================

// Get user notifications
final userNotificationsProvider =
    FutureProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, userId) async {
    final notificationRepository = ref.watch(notificationRepositoryProvider);
    return notificationRepository.getUserNotifications(userId: userId);
  },
);

// Get unread notifications
final unreadNotificationsProvider =
    FutureProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, userId) async {
    final notificationRepository = ref.watch(notificationRepositoryProvider);
    return notificationRepository.getUnreadNotifications(userId);
  },
);

// Mark notification as read
final markNotificationAsReadProvider = FutureProvider.family<void, String>(
  (ref, notificationId) async {
    final notificationRepository = ref.watch(notificationRepositoryProvider);
    await notificationRepository.markAsRead(notificationId);
  },
);

// Mark all as read provider
final markAllNotificationsAsReadProvider = FutureProvider.family<void, String>(
  (ref, userId) async {
    final notificationRepository = ref.watch(notificationRepositoryProvider);
    await notificationRepository.markAllAsRead(userId);
    ref.invalidate(userNotificationsProvider(userId));
    ref.invalidate(unreadNotificationsProvider(userId));
  },
);

final notificationStreamProvider =
    StreamProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, userId) {
    final notificationRepository = ref.watch(notificationRepositoryProvider);
    return notificationRepository.watchUserNotifications(userId).map(
          (items) => items.map((item) => item.toDatabaseMap()).toList(),
        );
  },
);

// Unread notification count
final unreadCountProvider = FutureProvider.family.autoDispose<int, String>(
  (ref, userId) async {
    final notifications =
        await ref.watch(unreadNotificationsProvider(userId).future);
    return notifications.length;
  },
);

// ============================================================================
// MESSAGE PROVIDERS
// ============================================================================

// Get user conversations
final userConversationsProvider =
    FutureProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, userId) async {
    final messageRepository = ref.watch(messageRepositoryProvider);
    return messageRepository.getUserConversations(userId);
  },
);

// Get conversation messages
final conversationMessagesProvider =
    FutureProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, conversationId) async {
    final messageRepository = ref.watch(messageRepositoryProvider);
    return messageRepository.getConversationMessages(conversationId);
  },
);

// Send message provider
final sendMessageProvider = FutureProvider.family<void, SendMessageParams>(
  (ref, params) async {
    final messageRepository = ref.watch(messageRepositoryProvider);
    await messageRepository.sendMessage(
      messageId: params.messageId,
      conversationId: params.conversationId,
      senderId: params.senderId,
      content: params.content,
      mediaUrl: params.mediaUrl,
      mediaType: params.mediaType,
    );
    ref.invalidate(conversationMessagesProvider(params.conversationId));
  },
);

// Message stream provider
final messageStreamProvider =
    StreamProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, conversationId) async* {
    final messageRepository = ref.watch(messageRepositoryProvider);
    yield* messageRepository.onConversationMessagesChange(conversationId);
  },
);

// Get or create conversation provider
final getOrCreateConversationProvider =
    FutureProvider.family<Map<String, dynamic>, CreateConversationParams>(
  (ref, params) async {
    final messageRepository = ref.watch(messageRepositoryProvider);
    return messageRepository.getOrCreateDirectConversation(
      conversationId: params.conversationId,
      user1Id: params.user1Id,
      user2Id: params.user2Id,
    );
  },
);

class SendMessageParams {
  final String messageId;
  final String conversationId;
  final String senderId;
  final String content;
  final String? mediaUrl;
  final String? mediaType;

  SendMessageParams({
    required this.messageId,
    required this.conversationId,
    required this.senderId,
    required this.content,
    this.mediaUrl,
    this.mediaType,
  });
}

class CreateConversationParams {
  final String conversationId;
  final String user1Id;
  final String user2Id;

  CreateConversationParams({
    required this.conversationId,
    required this.user1Id,
    required this.user2Id,
  });
}

// ============================================================================
// MENU & TABLE PROVIDERS
// ============================================================================

// Get store menu
final storeMenuProvider =
    FutureProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, storeId) async {
    final menuRepository = ref.watch(menuRepositoryProvider);
    return menuRepository.getStoreMenu(storeId: storeId);
  },
);

// Get menu categories
final menuCategoriesProvider =
    FutureProvider.family.autoDispose<List<String>, String>(
  (ref, storeId) async {
    final menuRepository = ref.watch(menuRepositoryProvider);
    return menuRepository.getMenuCategories(storeId);
  },
);

final availableTablesProvider = FutureProvider.family
    .autoDispose<List<Map<String, dynamic>>, AvailableTablesParams>(
  (ref, params) async {
    final tableRepository = ref.watch(tableRepositoryProvider);
    final tables = await tableRepository.getStoreTables(params.storeId);
    return tables.where((table) {
      final capacity = (table['capacity'] as num?)?.toInt() ?? 0;
      final isAvailable = table['is_available'] == true ||
          table['status']?.toString().toLowerCase() == 'available';
      final matchesCapacity =
          params.minCapacity == null || capacity >= params.minCapacity!;
      return isAvailable && matchesCapacity;
    }).toList();
  },
);

// Get table occupancy rate
final tableOccupancyProvider =
    FutureProvider.family.autoDispose<double, String>(
  (ref, storeId) async {
    final tableRepository = ref.watch(tableRepositoryProvider);
    return tableRepository.getTableOccupancyRate(storeId);
  },
);

final tableAvailabilityStreamProvider =
    StreamProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, storeId) {
    final tableRepository = ref.watch(tableRepositoryProvider);
    return tableRepository.onTableAvailabilityChange(storeId);
  },
);

class AvailableTablesParams {
  final String storeId;
  final int? minCapacity;

  AvailableTablesParams({
    required this.storeId,
    this.minCapacity,
  });
}

// ============================================================================
// LIKE PROVIDERS
// ============================================================================

// Get likes for post
final postLikeCountProvider = FutureProvider.family.autoDispose<int, String>(
  (ref, postId) async {
    final likeRepository = ref.watch(likeRepositoryProvider);
    return likeRepository.getPostLikeCount(postId);
  },
);

// Check if user likes post
final userLikesPostProvider =
    FutureProvider.family.autoDispose<bool, UserLikesParams>(
  (ref, params) async {
    final likeRepository = ref.watch(likeRepositoryProvider);
    return likeRepository.userLikesPost(
      userId: params.userId,
      postId: params.postId,
    );
  },
);

// Like post provider
final likePostProvider = FutureProvider.family<void, LikeParams>(
  (ref, params) async {
    final likeRepository = ref.watch(likeRepositoryProvider);
    await likeRepository.likePost(
      likeId: params.likeId,
      userId: params.userId,
      postId: params.postId,
    );
    ref.invalidate(postLikeCountProvider(params.postId));
    ref.invalidate(userLikesPostProvider(
      UserLikesParams(userId: params.userId, postId: params.postId),
    ));
  },
);

// Unlike post provider
final unlikePostProvider = FutureProvider.family<void, UnlikeParams>(
  (ref, params) async {
    final likeRepository = ref.watch(likeRepositoryProvider);
    await likeRepository.unlikePost(
      userId: params.userId,
      postId: params.postId,
    );
    ref.invalidate(postLikeCountProvider(params.postId));
    ref.invalidate(userLikesPostProvider(
      UserLikesParams(userId: params.userId, postId: params.postId),
    ));
  },
);

class UserLikesParams {
  final String userId;
  final String postId;

  UserLikesParams({required this.userId, required this.postId});
}

class LikeParams {
  final String likeId;
  final String userId;
  final String postId;

  LikeParams({
    required this.likeId,
    required this.userId,
    required this.postId,
  });
}

class UnlikeParams {
  final String userId;
  final String postId;

  UnlikeParams({
    required this.userId,
    required this.postId,
  });
}

// ============================================================================
// RANKING PROVIDERS
// ============================================================================

// Get leaderboard
final leaderboardProvider =
    FutureProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, leaderboardId) async {
    final rankingRepository = ref.watch(rankingRepositoryProvider);
    return rankingRepository.getLeaderboard(leaderboardId: leaderboardId);
  },
);

// Get user rank
final userRankProvider =
    FutureProvider.family.autoDispose<int?, UserRankParams>(
  (ref, params) async {
    final rankingRepository = ref.watch(rankingRepositoryProvider);
    return rankingRepository.getUserRank(
      userId: params.userId,
      leaderboardId: params.leaderboardId,
    );
  },
);

// Get top users
final topUsersProvider = FutureProvider.family
    .autoDispose<List<Map<String, dynamic>>, TopUsersParams>(
  (ref, params) async {
    final rankingRepository = ref.watch(rankingRepositoryProvider);
    return rankingRepository.getTopUsers(
      leaderboardId: params.leaderboardId,
      limit: params.limit,
    );
  },
);

final leaderboardStreamProvider =
    StreamProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, leaderboardId) {
    final rankingRepository = ref.watch(rankingRepositoryProvider);
    return rankingRepository.onLeaderboardChange(leaderboardId);
  },
);

// Increment score provider
final incrementScoreProvider =
    FutureProvider.family<void, IncrementScoreParams>(
  (ref, params) async {
    final rankingRepository = ref.watch(rankingRepositoryProvider);
    await rankingRepository.incrementScore(
      userId: params.userId,
      leaderboardId: params.leaderboardId,
      increment: params.increment,
    );
    ref.invalidate(leaderboardProvider(params.leaderboardId));
    ref.invalidate(userRankProvider(
      UserRankParams(
          userId: params.userId, leaderboardId: params.leaderboardId),
    ));
  },
);

class UserRankParams {
  final String userId;
  final String leaderboardId;

  UserRankParams({required this.userId, required this.leaderboardId});
}

class TopUsersParams {
  final String leaderboardId;
  final int limit;

  TopUsersParams({required this.leaderboardId, this.limit = 10});
}

class IncrementScoreParams {
  final String userId;
  final String leaderboardId;
  final int increment;

  IncrementScoreParams({
    required this.userId,
    required this.leaderboardId,
    required this.increment,
  });
}
