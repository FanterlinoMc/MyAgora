import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../Models/shopping_feed_model.dart';
import '../../../helpers/app_logger.dart';
import '../../../helpers/localization_helper.dart';
import '../../../providers/post_likes_provider.dart';

/// Like / comment / share controls for a feed post.
///
/// Used by the scrolling feed card. The reel and the full-screen image viewer
/// have their own overlay chrome but read the same `postLikesProvider`, so all
/// three surfaces always agree about a given post.
class PostActionsRow extends ConsumerWidget {
  final ShoppingFeedModel post;
  final VoidCallback onLike;

  const PostActionsRow({
    super.key,
    required this.post,
    required this.onLike,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // `countFor` falls back to the count already carried on the post row until
    // the notifier has a fresher one, so the first paint shows a real number
    // rather than flashing zero.
    final likesState = ref.watch(postLikesProvider);
    final isLiked = likesState.isLiked(post.id);
    final likeCount = likesState.countFor(post.id, fallback: post.likesCount);

    final baseColor = Colors.grey[600]!;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _ActionButton(
          icon: isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          // Red reads as "liked" on both light and dark backgrounds.
          color: isLiked ? const Color(0xFFE53935) : baseColor,
          label: likeCount > 0 ? '$likeCount' : null,
          tooltip: ref.l((l) => isLiked ? l.unlikePost : l.likePost),
          onTap: onLike,
        ),
        const SizedBox(width: 16),
        // Comments are not built. The icon stays for layout continuity with
        // the reels screen, which already answers with the same message, but
        // it deliberately shows no count rather than a fabricated zero.
        _ActionButton(
          icon: Icons.comment_outlined,
          color: baseColor,
          tooltip: ref.l((l) => l.commentsComingSoon),
          onTap: () => ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(ref.l((l) => l.commentsComingSoon)),
              behavior: SnackBarBehavior.floating,
            ),
          ),
        ),
        const SizedBox(width: 16),
        _ActionButton(
          icon: Icons.share_rounded,
          color: baseColor,
          tooltip: ref.l((l) => l.sharePost),
          onTap: () => sharePost(context, ref, post),
        ),
      ],
    );
  }
}

/// Shares a feed post. Top-level so all three feed surfaces produce identical
/// share payloads.
///
/// There is no per-post route in the router, so this shares the post's store —
/// where a recipient lands to see the post in context. A true post deep link
/// needs a `/post/:id` route added first; linking to one that does not exist
/// would produce a 404.
///
/// Uses `storeId` rather than `userId`: `_resolveProfileStore` tries
/// `getOwnerStores(id)` and then falls back to `getStoreById(id)`, so a store
/// id always resolves via the second path. `posts.user_id` is a `users.id`
/// UUID, while `stores.owner_id` is TEXT that may hold a legacy Firebase UID —
/// those are not guaranteed to be the same identifier, so sharing the author
/// id could 404 on older stores.
Future<void> sharePost(
  BuildContext context,
  WidgetRef ref,
  ShoppingFeedModel post,
) async {
  final targetId =
      post.storeId.trim().isNotEmpty ? post.storeId.trim() : post.userId.trim();
  if (targetId.isEmpty) {
    AppLogger.error('Cannot share post ${post.id}: no store or author id');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ref.l((l) => l.somethingWentWrong)),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    return;
  }

  final url = 'https://myagoraz.com/p/$targetId';
  final headline = post.content.trim().isNotEmpty
      ? post.content.trim()
      : ref.l((l) => l.checkOutThisPost);

  try {
    await Share.share('$headline\n\n$url', subject: post.storeName);
  } catch (e) {
    AppLogger.error('Failed to share post ${post.id}: $e');
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String? label;
  final String tooltip;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          // Keeps the tap target at the 48dp minimum without visually
          // enlarging the icons.
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 20, color: color),
              if (label != null) ...<Widget>[
                const SizedBox(width: 6),
                Text(label!, style: TextStyle(color: color)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
