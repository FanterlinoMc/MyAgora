import 'dart:io';
import 'package:flutter/foundation.dart';
import '../services/supabase/database/repositories/user_repository.dart';
import '../services/supabase/database/repositories/store_repository.dart';
import '../services/supabase/database/repositories/customer_repository.dart';
import '../services/supabase/database/repositories/favorite_repository.dart';
import '../services/supabase/database/repositories/follow_repository.dart';
import '../services/supabase/storage/storage_service.dart';
import '../services/supabase/supabase_client.dart';
import '../Models/user.dart';
import '../Models/customer.dart';
import '../helpers/media_uploader.dart';
import '../features/roles/role_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Compatibility layer for legacy UI code that expects a FirestoreService.
/// Maps legacy calls to Supabase repositories.
class FirestoreService {
  final _userRepo = UserRepository();
  final _storeRepo = StoreRepository();
  final _favoriteRepo = FavoriteRepository();
  final _followRepo = FollowRepository();
  final _customerRepo = CustomerRepository();
  final _roleRepo = RoleRepository(Supabase.instance.client);

  // Role management
  Future<void> changeUser(ChangeUseModel model) async {
    final userId = model.userId ?? uid;
    if (userId == null) {
      debugPrint('FirestoreService.changeUser: userId is null, cannot update role');
      return;
    }
    
    final isStoreOwner = model.isUser ?? false;
    final role = isStoreOwner ? 'store_owner' : 'customer';
    
    debugPrint('FirestoreService.changeUser: Setting role $role for $userId');
    
    try {
      final supabase = SupabaseClientManager().client;
      
      // 0. Ensure user exists in public.users to avoid FK violations
      await _userRepo.ensureUserExists(userId, email: supabase.auth.currentUser?.email);

      // 1. Update primary role in user_roles table (NEW SYSTEM)
      await _roleRepo.setUserRole(userId, role);

      // 2. Update legacy role in users table (for compatibility)
      await _userRepo.updateUserRole(userId: userId, newRole: role);
      
      debugPrint('✓ Role updated successfully in both systems');
    } catch (e) {
      debugPrint('Error in changeUser: $e');
      rethrow;
    }
  }

  /// Resets the profile_completed flag in metadata
  Future<void> clearProfileCompleted(String userId) async {
    await _userRepo.updateUser(
      userId: userId,
      metadata: {'profile_completed': false},
    );
  }

  // Favorite management
  Future<void> toggleFavorite({
    required String userId,
    dynamic favorite, // Accepts FavoriteModel
  }) async {
    debugPrint('FirestoreService.toggleFavorite: $favorite');
  }

  // User management
  static void clearUserDataCache(String userId) {
    debugPrint('FirestoreService.clearUserDataCache: $userId');
  }

  // Store management
  /// Follows or unfollows a store.
  ///
  /// This was a no-op that only `debugPrint`ed — the follow it claimed to
  /// perform did not exist anywhere in the backend. It now writes
  /// `public.store_follows` through [FollowRepository]. New code should use
  /// `storeFollowsProvider`, which carries optimistic state; this remains for
  /// legacy callers of the compatibility layer.
  Future<void> toggleStore({
    required String userId,
    required String storeId,
    required bool isFollowing,
  }) async {
    if (isFollowing) {
      await _followRepo.follow(userId: userId, storeId: storeId);
    } else {
      await _followRepo.unfollow(userId: userId, storeId: storeId);
    }
  }

  Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    return await _userRepo.getUserById(userId);
  }

  Future<Map<String, dynamic>?> getStore(String storeId) async {
    final store = await _storeRepo.getStoreById(storeId);
    return store?.toMap();
  }

  // Cart management
  Future<bool> cartContainsProduct({
    required String userId,
    required String productId,
  }) async {
    return false;
  }

  Future<void> removeFromCart({
    required String userId,
    required String cartDocId,
  }) async {}

  // Review management
  Stream<List<Map<String, dynamic>>> watchStoreReviews(String storeId) {
    return const Stream.empty();
  }

  Future<void> addReviewMap(Map<String, dynamic> review, String storeId) async {}
  Future<void> updateReviewMap(
      String storeId, String reviewId, Map<String, dynamic> review) async {}
  Future<void> addReviewLike(
      String storeId, String reviewId, String userId) async {}
  Future<void> removeReviewLike(
      String storeId, String reviewId, String userId) async {}
  Future<void> addReviewReaction(
      String storeId, String reviewId, String userId, String reaction) async {}
  Future<void> removeReviewReaction(
      String storeId, String reviewId, String userId) async {}

  Stream<List<Map<String, dynamic>>> watchReviewReactions(
      String storeId, String reviewId) {
    return Stream.value([]);
  }

  // Profile management
  String? get uid => SupabaseClientManager().userId;

  Future<void> updateUserProfile({
    required String userId,
    String? name,
    String? email,
    String? phone,
    dynamic profileImage,
    dynamic profileImageBytes,
    bool setProfileCompleted = false,
    Function(double)? onProgress,
    Map<String, dynamic>? metadata,
  }) async {
    String? photoUrl;

    if (profileImage != null || profileImageBytes != null) {
      onProgress?.call(0.1);
      try {
        final storageService = SupabaseStorageService();
        photoUrl = await storageService.uploadProfileImage(
          userId: userId,
          imageFile: profileImage is File ? profileImage : null,
          imageBytes: profileImageBytes,
        );
        onProgress?.call(1.0);
      } catch (e) {
        debugPrint('Failed to upload profile image: $e');
      }
    }

    // `users.metadata` is REPLACED by the update below, not patched, so a save
    // that carries two keys used to delete every other key in the column —
    // the You tab's "Save changes" passes no metadata at all and was writing
    // `{}` over the whole thing, taking `profile_completed` with it. Read what
    // is there and merge the caller's keys on top. A failed read falls back to
    // the old behaviour rather than failing the save.
    final fullMetadata = <String, dynamic>{};
    try {
      final existing = await _userRepo.getUserById(userId);
      final current = existing?['metadata'];
      if (current is Map) {
        current.forEach((key, value) {
          fullMetadata[key.toString()] = value;
        });
      }
    } catch (e) {
      debugPrint('Could not read existing metadata for $userId: $e');
    }
    fullMetadata.addAll(metadata ?? const <String, dynamic>{});
    if (setProfileCompleted) {
      fullMetadata['profile_completed'] = true;
    }
    // The same map goes to `customers.metadata` below. That is not a new
    // conflation: this method is the only writer of that column in `lib/`, and
    // it has always written the caller's map to both tables, so the two have
    // never held different keys.

    // Determine if we should also write to customers table
    final role = await _roleRepo.getUserRole(userId);
    if (role == 'customer') {
      await _customerRepo.upsertCustomer(
        CustomerModel(
          id: userId,
          name: name ?? '',
          phone: phone,
          photoUrl: photoUrl,
          metadata: fullMetadata,
        ),
      );
    }

    await _userRepo.updateUser(
      userId: userId,
      name: name,
      email: email,
      phone: phone,
      photoUrl: photoUrl,
      metadata: fullMetadata,
    );
  }
}

