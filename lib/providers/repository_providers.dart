import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/supabase/database/repositories/cart_repository.dart';
import '../services/supabase/database/repositories/customer_repository.dart';
import '../services/supabase/database/repositories/favorite_repository.dart';
import '../services/supabase/database/repositories/follow_repository.dart';
import '../services/supabase/database/repositories/like_repository.dart';
import '../services/supabase/database/repositories/menu_repository.dart';
import '../services/supabase/database/repositories/message_repository.dart';
import '../services/supabase/database/repositories/notification_repository.dart';
import '../services/supabase/database/repositories/order_repository.dart';
import '../services/supabase/database/repositories/product_repository.dart';
import '../services/supabase/database/repositories/ranking_repository.dart';
import '../services/supabase/database/repositories/review_repository.dart';
import '../services/supabase/database/repositories/shopping_feed_repository.dart';
import '../services/supabase/database/repositories/store_repository.dart';

import '../services/supabase/database/repositories/table_repository.dart';
import '../services/supabase/database/repositories/user_repository.dart';

/// Repository Providers
/// These provide singleton instances of all repositories

final userRepositoryProvider = Provider((ref) {
  return UserRepository();
});

final productRepositoryProvider = Provider((ref) {
  return ProductRepository();
});

final orderRepositoryProvider = Provider((ref) {
  return OrderRepository();
});

final cartRepositoryProvider = Provider((ref) {
  return CartRepository();
});

final storeRepositoryProvider = Provider((ref) {
  return StoreRepository();
});

final reviewRepositoryProvider = Provider((ref) {
  return ReviewRepository();
});

final favoriteRepositoryProvider = Provider((ref) {
  return FavoriteRepository();
});

final notificationRepositoryProvider = Provider((ref) {
  return NotificationRepository();
});

final messageRepositoryProvider = Provider((ref) {
  return MessageRepository();
});

final menuRepositoryProvider = Provider((ref) {
  return MenuRepository();
});

final tableRepositoryProvider = Provider((ref) {
  return TableRepository();
});

final likeRepositoryProvider = Provider((ref) {
  return LikeRepository();
});

/// Store follows — the subscription behind the feed's "Following" tab.
/// Distinct from [favoriteRepositoryProvider], which is a private bookmark.
final followRepositoryProvider = Provider((ref) {
  return FollowRepository();
});

final rankingRepositoryProvider = Provider((ref) {
  return RankingRepository();
});

final shoppingFeedRepositoryProvider = Provider((ref) {
  return ShoppingFeedRepository();
});

