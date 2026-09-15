import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../Models/shopping_feed_model.dart';
import '../helpers/app_logger.dart';
import '../helpers/streams_providers.dart';
import '../helpers/text_normalizer.dart';
import '../services/enhanced_video_preloader.dart';
import '../services/supabase/database/repositories/shopping_feed_repository.dart';
import '../services/supabase/supabase_client.dart';
import 'feed_providers.dart';
import 'repository_providers.dart';


class ShoppingFeedManager extends ChangeNotifier {
  final _supabase = SupabaseClientManager();
  final _feedRepo = ShoppingFeedRepository();
  final _uuid = const Uuid();
  final Ref _ref;

  ShoppingFeedManager(this._ref);

  String _postContent = '';
  String _postImage = '';
  String _postVideo = '';
  String _storeName = '';
  String _storeProfile = '';
  String _storeId = '';
  String _postCategory = '';

  void changePostcontent(String v) {
    _postContent = v;
    notifyListeners();
  }

  void changePostImage(String v) {
    _postImage = v;
    notifyListeners();
  }

  void changePostVideo(String v) {
    _postVideo = v;
    notifyListeners();
  }

  void changeStoreId(String v) {
    _storeId = v;
    notifyListeners();
  }

  void changePostCategory(String v) {
    _postCategory = v;
    notifyListeners();
  }

  void changeStoreName(String v) {
    _storeName = v;
    notifyListeners();
  }

  void changeStoreProfile(String v) {
    _storeProfile = v;
    notifyListeners();
  }

  Future<bool> savePost() async {
    return createPost(
      storeId: _storeId,
      postImage: _postImage,
      postContent: _postContent,
      postCategory: _postCategory,
      storeName: _storeName,
      storeProfile: _storeProfile,
      postVideo: _postVideo,
    );
  }

  Future<bool> createPost({
    required String storeId,
    required String postImage,
    required String postContent,
    required String postCategory,
    required String storeName,
    required String storeProfile,
    String? postVideo,
  }) async {
    final userId = _supabase.userId;
    if (userId == null) {
      AppLogger.error('User not authenticated');
      return false;
    }

    // Normally we should get the storeId from the user profile or cache
    // For now we'll assume the category passed might be related to storeId or handle it in UI
    // In a real flow, a business user has 1 store.

    try {
      AppLogger.debug('Creating shopping feed post for user: $userId');

      final now = DateTime.now();
      final post = ShoppingFeedModel(
        id: _uuid.v4(),
        storeId: storeId,
        userId: userId,
        content: postContent,
        photos: postImage.isNotEmpty ? [postImage] : [],
        videoUrl: postVideo,
        category: postCategory,
        storeName: storeName,
        storeProfile: storeProfile,
        createdAt: now,
        updatedAt: now,
      );

      await _feedRepo.createPost(post);
      // The feed (screen 2a) reads `feedPostsProvider`. Invalidating the
      // family with no argument clears every tab,
      // which is right: a new post belongs in For you, in Top ranked, and in
      // Following for anyone who follows the store.
      _ref.invalidate(feedPostsProvider);
      return true;
    } catch (e) {
      AppLogger.error('Failed to create post: $e');
      return false;
    }
  }

  Future<List<ShoppingFeedModel>> getFeedPosts({String? storeId}) async {
    try {
      AppLogger.debug('Fetching shopping feed posts');
      return await _feedRepo.getFeedPosts(storeId: storeId);
    } catch (e) {
      AppLogger.error('Failed to fetch feed posts: $e');
      return [];
    }
  }

  // `likePost` was removed on 2026-09-07 along with the repository method it
  // wrapped. It bumped `posts.likes_count` directly without writing the `likes`
  // table, so a "like" could not be attributed to a user, undone, or counted
  // accurately.
  //
  // Use `postLikesProvider` (`lib/providers/post_likes_provider.dart`). It
  // writes the `likes` table via `LikeRepository`, holds optimistic state, and
  // `posts.likes_count` is kept in step by a database trigger.
  //
  // This had no callers outside its own class when it was removed.
}


final shoppingFeedManagerProvider =
    ChangeNotifierProvider((ref) => ShoppingFeedManager(ref));

/// What a store owner can do to a post already published: delete it, or
/// change its caption (feature 13).
///
/// Both report failure as a return value and never throw, so the menu that
/// calls them always has something to tell the owner. Neither refetches the
/// feed: a loaded tab drops or replaces the post by id, keeping every page
/// the shopper has scrolled through and the video that is playing. Neither
/// waits for realtime either; the echo of the same change is a no-op.
class PostOwnerActions {
  final Ref _ref;

  PostOwnerActions(this._ref);

  /// Deletes [post]: the row first, and only once the row is gone, its files.
  ///
  /// False when the row delete failed or affected nothing; the post then
  /// stays everywhere. A file that cannot be removed afterwards is logged by
  /// the repository and does not make this false.
  Future<bool> deletePost(ShoppingFeedModel post) async {
    final repository = _ref.read(shoppingFeedRepositoryProvider);
    try {
      await repository.deleteOwnPost(post.id);
    } catch (error, stack) {
      AppLogger.error('Owner delete of post ${post.id} failed', error, stack);
      return false;
    }

    // Dropping the row unmounts its card; `RobustVideoPlayer.dispose` pauses
    // and releases the controller it was playing. A controller the preloader
    // warmed for this video, not yet handed to any player, is released here.
    _forEachLoadedFeed((notifier) => notifier.removePost(post.id));
    _refreshStorefrontPosts();
    if (post.postVideo.isNotEmpty) {
      EnhancedVideoPreloader().removePreloadedController(post.postVideo);
    }
    unawaited(repository.removePostMedia(post));
    return true;
  }

  /// Saves [caption] as [post]'s caption, normalised as the composer
  /// normalises one. Returns the post as saved, or null on failure.
  Future<ShoppingFeedModel?> updateCaption(
    ShoppingFeedModel post,
    String caption,
  ) async {
    final repository = _ref.read(shoppingFeedRepositoryProvider);
    final ShoppingFeedModel saved;
    try {
      saved = await repository.updatePostCaption(
        post.id,
        TextNormalizer.normalizeForStorage(caption),
      );
    } catch (error, stack) {
      AppLogger.error(
          'Owner caption update of post ${post.id} failed', error, stack);
      return null;
    }

    _forEachLoadedFeed((notifier) => notifier.replacePost(saved));
    _refreshStorefrontPosts();
    return saved;
  }

  /// Every feed tab currently alive. A tab nobody has opened is not created.
  void _forEachLoadedFeed(void Function(FeedPostsNotifier notifier) visit) {
    for (final tab in FeedTab.values) {
      final provider = feedPostsProvider(tab);
      if (_ref.exists(provider)) visit(_ref.read(provider.notifier));
    }
  }

  /// The storefront post lists are platform's unpaged providers, so they are
  /// re-fetched. They keep showing their posts while that runs.
  void _refreshStorefrontPosts() {
    _ref.invalidate(getStorePostsFamily);
    _ref.invalidate(getUserPost);
  }
}

final postOwnerActionsProvider =
    Provider<PostOwnerActions>((ref) => PostOwnerActions(ref));
