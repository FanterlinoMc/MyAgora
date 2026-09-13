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
    // 1. METADATA. `users.metadata` is REPLACED by the update below, not
    // patched, so the caller's keys are merged on top of what is stored.
    //
    // Only read and write the column when there is something to add. Edit
    // profile passes no metadata and no completion flag, so the column is left
    // out of the write entirely and cannot be lost.
    //
    // When there IS something to add and the read fails, the save fails. It
    // used to fall back to writing the caller's keys alone over the whole
    // column, which erased every other key (`profile_completed` among them).
    final bool writesMetadata =
        (metadata != null && metadata.isNotEmpty) || setProfileCompleted;
    Map<String, dynamic>? fullMetadata;
    if (writesMetadata) {
      final merged = <String, dynamic>{};
      final existing = await _userRepo.getUserById(userId);
      final current = existing?['metadata'];
      if (current is Map) {
        current.forEach((key, value) {
          merged[key.toString()] = value;
        });
      }
      merged.addAll(metadata ?? const <String, dynamic>{});
      if (setProfileCompleted) {
        merged['profile_completed'] = true;
      }
      fullMetadata = merged;
    }

    // 2. PHOTO, before any row is written. A failed upload used to be swallowed
    // and the form said "saved" without the photo. It now fails the whole save
    // with [ProfilePhotoUploadException], so nothing is half-written and no
    // blank photo is stored.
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
      } catch (e) {
        debugPrint('Failed to upload profile image: $e');
        throw ProfilePhotoUploadException(e);
      }
      if (photoUrl.trim().isEmpty) {
        throw const ProfilePhotoUploadException('empty public URL');
      }
      onProgress?.call(1.0);
    }

    // 3. CUSTOMERS. Only the fields the caller supplied are sent. The old write
    // went through `CustomerModel.toMap`, which sends every column, so a save
    // without a new photo blanked `customers.photo_url` and a null name wrote
    // ''. The row itself is always upserted: "shopper setup is done" means a
    // `customers` row exists (role_repository.dart `hasCustomerProfile`).
    // `customers.metadata` has always received the same map as `users`.
    final role = await _roleRepo.getUserRole(userId);
    if (role == 'customer') {
      await _customerRepo.upsertCustomerFields(
        userId: userId,
        name: name,
        phone: phone,
        photoUrl: photoUrl,
        metadata: fullMetadata,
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

/// Thrown by [FirestoreService.updateUserProfile] when a picked profile photo
/// could not be uploaded. Nothing has been written when it is thrown, so the
/// caller can show a photo-specific error and let the user try again.
class ProfilePhotoUploadException implements Exception {
  final Object cause;

  const ProfilePhotoUploadException(this.cause);

  @override
  String toString() => 'ProfilePhotoUploadException: $cause';
}

