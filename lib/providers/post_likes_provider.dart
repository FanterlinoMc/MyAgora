import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../helpers/app_logger.dart';
import '../services/supabase/database/repositories/like_repository.dart';
import 'repository_providers.dart';
import 'supabase_auth_providers.dart';

/// Like state for feed posts.
///
/// Holds the server-known truth plus per-post optimistic overrides, so a tap
/// paints immediately and rolls back only if the write actually fails. Both
/// feed surfaces (the scrolling card and the full-screen reel) read from this
/// one notifier — they render the same post and must never disagree.
class PostLikesState {
  final String? userId;

  /// Posts the server has confirmed this user likes.
  final Set<String> remoteLikedIds;

  /// Server-known like counts, keyed by post id.
  final Map<String, int> remoteCounts;

  /// In-flight optimistic liked/unliked overrides.
  final Map<String, bool> pendingLiked;

  /// In-flight optimistic count deltas.
  final Map<String, int> pendingCountDelta;

  const PostLikesState({
    required this.userId,
    required this.remoteLikedIds,
    required this.remoteCounts,
    required this.pendingLiked,
    required this.pendingCountDelta,
  });

  factory PostLikesState.empty() => const PostLikesState(
        userId: null,
        remoteLikedIds: <String>{},
        remoteCounts: <String, int>{},
        pendingLiked: <String, bool>{},
        pendingCountDelta: <String, int>{},
      );

  bool isLiked(String postId) =>
      pendingLiked[postId] ?? remoteLikedIds.contains(postId);

  /// Effective count. Falls back to [fallback] (the count carried on the post
  /// row itself) until this post has been hydrated, so cards render a real
  /// number on first paint instead of flashing zero.
  int countFor(String postId, {int fallback = 0}) {
    final base = remoteCounts[postId] ?? fallback;
    final delta = pendingCountDelta[postId] ?? 0;
    final total = base + delta;
    return total < 0 ? 0 : total;
  }

  PostLikesState copyWith({
    String? userId,
    bool clearUserId = false,
    Set<String>? remoteLikedIds,
    Map<String, int>? remoteCounts,
    Map<String, bool>? pendingLiked,
    Map<String, int>? pendingCountDelta,
  }) {
    return PostLikesState(
      userId: clearUserId ? null : (userId ?? this.userId),
      remoteLikedIds: remoteLikedIds ?? this.remoteLikedIds,
      remoteCounts: remoteCounts ?? this.remoteCounts,
      pendingLiked: pendingLiked ?? this.pendingLiked,
      pendingCountDelta: pendingCountDelta ?? this.pendingCountDelta,
    );
  }
}

/// Outcome of a like attempt, so the UI can react to the auth case
/// specifically rather than failing silently.
enum LikeAttempt { applied, unchanged, requiresSignIn, failed }

class PostLikesNotifier extends StateNotifier<PostLikesState> {
  final LikeRepository _repository;
  final String? _userId;
  static const _uuid = Uuid();

  PostLikesNotifier(this._repository, this._userId)
      : super(PostLikesState.empty().copyWith(userId: _userId)) {
    if (_userId != null) {
      unawaited(_hydrate());
    }
  }

  /// Loads every post this user has liked in one query, rather than one
  /// `userLikesPost` call per visible card.
  Future<void> _hydrate() async {
    final userId = _userId;
    if (userId == null) return;
    try {
      final likedIds = await _repository.getUserLikedPosts(userId);
      if (!mounted) return;
      state = state.copyWith(remoteLikedIds: likedIds.toSet());
    } catch (e) {
      // Non-fatal: hearts render unfilled until the next hydrate succeeds.
      AppLogger.error('Failed to hydrate post likes: $e');
    }
  }

  /// Toggles like state — the tap-the-heart action.
  Future<LikeAttempt> toggle(String postId) {
    return _apply(postId, like: !state.isLiked(postId));
  }

  /// Idempotent like — the double-tap action.
  ///
  /// Double-tap universally means "like", never "unlike". Routing it through
  /// [toggle] would un-like an already-liked post, which is why this is a
  /// separate entry point.
  Future<LikeAttempt> like(String postId) {
    if (state.isLiked(postId)) return Future.value(LikeAttempt.unchanged);
    return _apply(postId, like: true);
  }

  Future<LikeAttempt> _apply(String postId, {required bool like}) async {
    final userId = _userId;
    if (userId == null) return LikeAttempt.requiresSignIn;
    if (postId.isEmpty) return LikeAttempt.failed;

    // Paint first.
    state = state.copyWith(
      pendingLiked: <String, bool>{...state.pendingLiked, postId: like},
      pendingCountDelta: <String, int>{
        ...state.pendingCountDelta,
        postId: (state.pendingCountDelta[postId] ?? 0) + (like ? 1 : -1),
      },
    );

    try {
      if (like) {
        await _repository.likePost(
          likeId: _uuid.v4(),
          userId: userId,
          postId: postId,
        );
      } else {
        await _repository.unlikePost(userId: userId, postId: postId);
      }

      if (!mounted) return LikeAttempt.applied;

      // Commit the liked flag, but deliberately leave `pendingCountDelta` in
      // place until _refreshCount returns.
      //
      // Writing a committed count here would be wrong for any post not yet in
      // `remoteCounts`: `countFor` would ignore the card's `fallback` and read
      // the missing entry as 0, so a post showing 5 would commit 0 + 1 = 1 and
      // visibly flash 5 → 6 → 1 → 6 on a slow connection. Holding the delta
      // keeps the displayed value at fallback + delta throughout.
      final liked = Set<String>.from(state.remoteLikedIds);
      if (like) {
        liked.add(postId);
      } else {
        liked.remove(postId);
      }

      state = state.copyWith(
        remoteLikedIds: liked,
        pendingLiked: _without(state.pendingLiked, postId),
      );

      unawaited(_refreshCount(postId));
      return LikeAttempt.applied;
    } catch (e) {
      // Roll back on any failure — including an RLS rejection, which arrives
      // as a PostgrestException rather than a network error.
      AppLogger.error('Failed to ${like ? 'like' : 'unlike'} post $postId: $e');
      if (!mounted) return LikeAttempt.failed;
      state = state.copyWith(
        pendingLiked: _without(state.pendingLiked, postId),
        pendingCountDelta: _without(state.pendingCountDelta, postId),
      );
      return LikeAttempt.failed;
    }
  }

  /// Reconciles against the server count once a write settles.
  ///
  /// Sets the authoritative count and drops the optimistic delta in a single
  /// state change, so the displayed number never briefly loses one of them.
  Future<void> _refreshCount(String postId) async {
    try {
      final count = await _repository.getPostLikeCount(postId);
      if (!mounted) return;
      state = state.copyWith(
        remoteCounts: <String, int>{...state.remoteCounts, postId: count},
        pendingCountDelta: _without(state.pendingCountDelta, postId),
      );
    } catch (_) {
      // Optimistic delta stands; the next feed load corrects it.
    }
  }

  static Map<String, T> _without<T>(Map<String, T> source, String key) {
    final next = Map<String, T>.from(source);
    next.remove(key);
    return next;
  }
}

final postLikesProvider =
    StateNotifierProvider<PostLikesNotifier, PostLikesState>((ref) {
  final repository = ref.watch(likeRepositoryProvider);
  final userId = ref.watch(currentUserIdProvider);
  return PostLikesNotifier(repository, userId);
});

/// Whether the current user likes [postId].
final isPostLikedProvider = Provider.family<bool, String>((ref, postId) {
  return ref.watch(postLikesProvider.select((s) => s.isLiked(postId)));
});
