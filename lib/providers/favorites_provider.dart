import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'repository_providers.dart';

import '../helpers/app_logger.dart';
import '../services/marketplace/operation_result.dart';
import '../services/supabase/supabase_client.dart';

class FavoritesManager {
  final Ref _ref;
  FavoritesManager(this._ref);

  final SupabaseClientManager _supabase = SupabaseClientManager();

  Future<MarketplaceOperationResult<void>> addFavoriteStore(String storeId) async {
    try {
      final userId = _supabase.userId;
      if (userId == null) {
        return MarketplaceOperationResult.failure(
          code: 'user_not_authenticated',
          message: 'You need to sign in before adding favorites.',
          action: 'Sign in and try again.',
        );
      }
      AppLogger.debug('Adding store to favorites: $storeId');
      final repo = _ref.read(favoriteRepositoryProvider);
      await repo.addFavorite(userId: userId, storeId: storeId);
      return MarketplaceOperationResult.success(null);
    } catch (e) {
      AppLogger.error('Failed to add favorite: $e');
      return MarketplaceOperationResult.failure(
        code: 'favorite_add_failed',
        message: 'This store could not be added to your favorites.',
        action: 'Refresh the page and try again.',
      );
    }
  }

  Future<MarketplaceOperationResult<void>> removeFavoriteStore(String storeId) async {
    try {
      final userId = _supabase.userId;
      if (userId == null) {
        return MarketplaceOperationResult.failure(
          code: 'user_not_authenticated',
          message: 'You need to sign in before updating favorites.',
          action: 'Sign in and try again.',
        );
      }
      AppLogger.debug('Removing store from favorites: $storeId');
      final repo = _ref.read(favoriteRepositoryProvider);
      await repo.removeFavorite(userId: userId, storeId: storeId);
      return MarketplaceOperationResult.success(null);
    } catch (e) {
      AppLogger.error('Failed to remove favorite: $e');
      return MarketplaceOperationResult.failure(
        code: 'favorite_remove_failed',
        message: 'This store could not be removed from your favorites.',
        action: 'Refresh the page and try again.',
      );
    }
  }

  Future<void> toggle({
    required String userId,
    required String productId,
    required String name,
    required double price,
    required String photoUrl,
    required String storeId,
  }) async {
    try {
      final repo = _ref.read(favoriteRepositoryProvider);
      final isFav = await repo.isFavoriteProduct(userId: userId, productId: productId);
      if (isFav) {
        await repo.removeFavoriteProduct(userId: userId, productId: productId);
      } else {
        await repo.addFavoriteProduct(
            favoriteId: '${userId}_$productId',
            userId: userId,
            storeId: storeId,
            productId: productId);
      }
    } catch (e) {
      AppLogger.error('Failed to toggle favorite product: $e');
    }
  }

  Future<void> toggleStore({
    required String userId,
    required String storeId,
  }) async {
    try {
      final repo = _ref.read(favoriteRepositoryProvider);
      final isFav = await repo.isFavorite(userId: userId, storeId: storeId);
      if (isFav) {
        await repo.removeFavorite(userId: userId, storeId: storeId);
      } else {
        await repo.addFavorite(userId: userId, storeId: storeId);
      }
    } catch (e) {
      AppLogger.error('Failed to toggle store favorite: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getUserFavorites() async {
    try {
      final userId = _supabase.userId;
      if (userId == null) return <Map<String, dynamic>>[];
      AppLogger.debug('Fetching favorite stores for user: $userId');
      final repo = _ref.read(favoriteRepositoryProvider);
      return await repo.getUserFavorites(userId);
    } catch (e) {
      AppLogger.error('Failed to fetch favorite stores: $e');
      return <Map<String, dynamic>>[];
    }
  }

  Future<List<Map<String, dynamic>>> getUserFavoriteProducts() async {
    try {
      final userId = _supabase.userId;
      if (userId == null) return <Map<String, dynamic>>[];
      AppLogger.debug('Fetching favorite products for user: $userId');
      final repo = _ref.read(favoriteRepositoryProvider);
      return await repo.getUserFavoriteProducts(userId);
    } catch (e) {
      AppLogger.error('Failed to fetch favorite products: $e');
      return <Map<String, dynamic>>[];
    }
  }
}

final favoritesProvider = Provider((ref) => FavoritesManager(ref));
