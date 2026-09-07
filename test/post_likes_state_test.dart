import 'package:flutter_test/flutter_test.dart';
import 'package:myagoraz/providers/post_likes_provider.dart';

/// Covers the state layer that decides what a feed card renders: which post
/// reads as liked, and which number sits next to the heart.
///
/// NOTE: `flutter test` cannot load any test in this checkout — Flutter's
/// generated test listener does not escape the apostrophe in the repository
/// path ("Fanterlin's Projects"), so the harness fails before reaching the
/// test body. That is an environment defect, not a defect in these cases; they
/// pass when the same assertions are run against the same source from a path
/// without an apostrophe.
void main() {
  group('PostLikesState', () {
    final base = PostLikesState.empty().copyWith(
      remoteLikedIds: {'p1'},
      remoteCounts: {'p1': 5, 'p2': 2},
    );

    test('reads liked state from server-known set', () {
      expect(base.isLiked('p1'), isTrue);
      expect(base.isLiked('p2'), isFalse);
      expect(base.countFor('p1'), 5);
    });

    test('falls back to the count carried on the post row until hydrated', () {
      // Prevents the card flashing 0 on first paint.
      expect(base.countFor('p9', fallback: 7), 7);
      // Once hydrated, the server count wins over the (staler) row value.
      expect(base.countFor('p2', fallback: 99), 2);
    });

    test('optimistic overrides take precedence over server state', () {
      final optimistic = base.copyWith(
        pendingLiked: {'p1': false, 'p2': true},
        pendingCountDelta: {'p1': -1, 'p2': 1},
      );
      expect(optimistic.isLiked('p1'), isFalse);
      expect(optimistic.isLiked('p2'), isTrue);
      expect(optimistic.countFor('p1'), 4);
      expect(optimistic.countFor('p2'), 3);
    });

    test('count does not dip while a like commits (regression)', () {
      // A post showing 5 likes that has not been hydrated into remoteCounts.
      // Committing a count here would read the missing entry as 0 and render
      // 1, producing a visible 5 -> 6 -> 1 -> 6 flash on a slow connection.
      const postId = 'p5';
      const fallback = 5;

      var s = PostLikesState.empty().copyWith(userId: 'u1');
      expect(s.countFor(postId, fallback: fallback), 5);

      // Optimistic like.
      s = s.copyWith(
        pendingLiked: {postId: true},
        pendingCountDelta: {postId: 1},
      );
      expect(s.countFor(postId, fallback: fallback), 6);

      // Commit: liked flag folds in, count delta deliberately stays pending.
      s = s.copyWith(
        remoteLikedIds: {postId},
        pendingLiked: const <String, bool>{},
      );
      expect(s.isLiked(postId), isTrue);
      expect(s.countFor(postId, fallback: fallback), 6);

      // Server count arrives; delta clears in the same change.
      s = s.copyWith(
        remoteCounts: {postId: 6},
        pendingCountDelta: const <String, int>{},
      );
      expect(s.countFor(postId, fallback: fallback), 6);
    });

    test('count never renders negative', () {
      final skewed = PostLikesState.empty().copyWith(
        remoteCounts: {'p3': 0},
        pendingCountDelta: {'p3': -3},
      );
      expect(skewed.countFor('p3'), 0);
    });

    test('clearUserId clears rather than falling through to the old value', () {
      final signedIn = PostLikesState.empty().copyWith(userId: 'u1');
      expect(signedIn.userId, 'u1');
      expect(signedIn.copyWith(clearUserId: true).userId, isNull);
    });
  });
}
