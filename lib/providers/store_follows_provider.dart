import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/app_logger.dart';
import '../services/supabase/database/repositories/follow_repository.dart';
import 'repository_providers.dart';
import 'supabase_auth_providers.dart';

/// Follow state for stores — what the feed's "Following" tab is built from.
///
/// Structured like [PostLikesState] / [FavoritesState]: a server-known set plus
/// per-store optimistic overrides, so a tap paints immediately and rolls back
/// only if the write actually fails.
///
/// [isHydrated] matters more here than it does for likes. An unhydrated empty
/// set and a hydrated empty set look identical, and the Following tab has to
/// tell them apart: the first is "still loading", the second is "you follow
/// nobody, here is how to start". Rendering the empty state during the first
/// frame would flash a wrong answer at every user who does follow stores.
class StoreFollowsState {
  final String? userId;
  final bool isHydrated;

  /// Stores the server has confirmed this user follows.
  final Set<String> remoteStoreIds;

  /// In-flight optimistic follow/unfollow overrides, keyed by store id.
  final Map<String, bool> pendingOverrides;

  const StoreFollowsState({
    required this.userId,
    required this.isHydrated,
    required this.remoteStoreIds,
    required this.pendingOverrides,
  });

  factory StoreFollowsState.empty() => const StoreFollowsState(
        userId: null,
        isHydrated: false,
        remoteStoreIds: <String>{},
        pendingOverrides: <String, bool>{},
      );

  bool get isSignedIn => (userId ?? '').isNotEmpty;

  /// Effective follow set: server truth with optimistic overrides applied.
  Set<String> get storeIds {
    if (pendingOverrides.isEmpty) return remoteStoreIds;
    final ids = Set<String>.from(remoteStoreIds);
    for (final entry in pendingOverrides.entries) {
      if (entry.value) {
        ids.add(entry.key);
      } else {
        ids.remove(entry.key);
      }
    }
    return ids;
  }

  bool isFollowing(String storeId) =>
      pendingOverrides[storeId] ?? remoteStoreIds.contains(storeId);

  bool isPending(String storeId) => pendingOverrides.containsKey(storeId);

  /// The number the "Following" tab is labelled with: stores followed, not
  /// posts available. It is stable while the filtered feed loads, and it is
  /// what a user means when they ask how many stores they follow.
  int get followCount => storeIds.length;

  StoreFollowsState copyWith({
    String? userId,
    bool clearUserId = false,
    bool? isHydrated,
    Set<String>? remoteStoreIds,
    Map<String, bool>? pendingOverrides,
  }) {
    return StoreFollowsState(
      userId: clearUserId ? null : (userId ?? this.userId),
      isHydrated: isHydrated ?? this.isHydrated,
      remoteStoreIds: remoteStoreIds ?? this.remoteStoreIds,
      pendingOverrides: pendingOverrides ?? this.pendingOverrides,
    );
  }
}

/// Outcome of a follow attempt, so the UI can route the signed-out case to
/// sign-in rather than failing silently on an RLS rejection.
enum FollowAttempt { followed, unfollowed, unchanged, requiresSignIn, failed }

class StoreFollowsNotifier extends StateNotifier<StoreFollowsState> {
  final FollowRepository _repository;
  StreamSubscription<List<Map<String, dynamic>>>? _subscription;

  StoreFollowsNotifier(this._repository) : super(StoreFollowsState.empty());

  /// Binds the notifier to the signed-in user, or clears it on sign-out.
  Future<void> bindUser(String? userId) async {
    if (state.userId == userId && (_subscription != null || userId == null)) {
      return;
    }

    await _subscription?.cancel();
    _subscription = null;

    if (userId == null || userId.isEmpty) {
      state = StoreFollowsState.empty();
      return;
    }

    state = StoreFollowsState(
      userId: userId,
      isHydrated: false,
      remoteStoreIds: const <String>{},
      pendingOverrides: const <String, bool>{},
    );

    _subscription = _repository.observeFollows(userId).listen(
      _applyRemoteRows,
      onError: (Object error) {
        // Marked hydrated on failure too. Leaving it false would hang the
        // Following tab on a spinner forever when realtime is unavailable —
        // an honest "you follow no stores yet" is the better failure.
        AppLogger.error('Follow stream failed for $userId: $error');
        if (!mounted) return;
        state = state.copyWith(isHydrated: true);
      },
    );
  }

  void _applyRemoteRows(List<Map<String, dynamic>> rows) {
    if (!mounted) return;
    final ids = <String>{};
    for (final row in rows) {
      final id = row['store_id']?.toString() ?? '';
      if (id.isNotEmpty) ids.add(id);
    }
    state = state.copyWith(isHydrated: true, remoteStoreIds: ids);
  }

  Future<FollowAttempt> toggle(String storeId) {
    return _apply(storeId, follow: !state.isFollowing(storeId));
  }

  Future<FollowAttempt> _apply(String storeId, {required bool follow}) async {
    final userId = state.userId;
    if (userId == null || userId.isEmpty) return FollowAttempt.requiresSignIn;
    if (storeId.isEmpty) return FollowAttempt.failed;

    // A second tap while the first is still in flight is dropped rather than
    // queued: the two writes would race and the loser would leave the
    // optimistic override pointing at the wrong state.
    if (state.isPending(storeId)) return FollowAttempt.unchanged;

    _setOverride(storeId, follow);

    try {
      if (follow) {
        await _repository.follow(userId: userId, storeId: storeId);
      } else {
        await _repository.unfollow(userId: userId, storeId: storeId);
      }

      if (!mounted) return follow ? FollowAttempt.followed : FollowAttempt.unfollowed;

      // Commit locally rather than waiting for the realtime echo. The stream
      // will re-assert the same set a moment later; dropping the override
      // before then would briefly show the pre-tap state.
      final next = Set<String>.from(state.remoteStoreIds);
      if (follow) {
        next.add(storeId);
      } else {
        next.remove(storeId);
      }

      state = state.copyWith(
        isHydrated: true,
        remoteStoreIds: next,
        pendingOverrides: _withoutOverride(storeId),
      );

      return follow ? FollowAttempt.followed : FollowAttempt.unfollowed;
    } catch (e) {
      AppLogger.error(
          'Failed to ${follow ? 'follow' : 'unfollow'} store $storeId: $e');
      if (!mounted) return FollowAttempt.failed;
      state = state.copyWith(pendingOverrides: _withoutOverride(storeId));
      return FollowAttempt.failed;
    }
  }

  void _setOverride(String storeId, bool desired) {
    state = state.copyWith(
      pendingOverrides: <String, bool>{...state.pendingOverrides, storeId: desired},
    );
  }

  Map<String, bool> _withoutOverride(String storeId) {
    final next = Map<String, bool>.from(state.pendingOverrides);
    next.remove(storeId);
    return next;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final storeFollowsProvider =
    StateNotifierProvider<StoreFollowsNotifier, StoreFollowsState>((ref) {
  final notifier = StoreFollowsNotifier(ref.watch(followRepositoryProvider));

  ref.listen<AsyncValue<dynamic>>(
    supabaseUserStreamProvider,
    (_, next) => notifier.bindUser(next.value?.id),
    fireImmediately: true,
  );

  ref.onDispose(notifier.dispose);
  return notifier;
});

/// Store ids the current user follows.
final followedStoreIdsProvider = Provider<Set<String>>((ref) {
  return ref.watch(storeFollowsProvider.select((s) => s.storeIds));
});

/// Whether the current user follows [storeId].
final isStoreFollowedProvider = Provider.family<bool, String>((ref, storeId) {
  return ref.watch(storeFollowsProvider.select((s) => s.isFollowing(storeId)));
});

/// True while a follow/unfollow write for [storeId] is in flight.
final isStoreFollowPendingProvider =
    Provider.family<bool, String>((ref, storeId) {
  return ref.watch(storeFollowsProvider.select((s) => s.isPending(storeId)));
});

/// How many stores the current user follows — the "Following {n}" tab label.
///
/// Null when signed out or not yet hydrated, so the tab can render without a
/// count rather than asserting a zero it has not verified.
final followedStoreCountProvider = Provider<int?>((ref) {
  return ref.watch(storeFollowsProvider.select(
    (s) => s.isSignedIn && s.isHydrated ? s.followCount : null,
  ));
});
