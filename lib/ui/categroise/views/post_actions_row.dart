import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../Models/shopping_feed_model.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../helpers/app_logger.dart';
import '../../../helpers/localization_helper.dart';
import '../../../providers/post_likes_provider.dart';

/// The feed post's action row, to spec screen 2a:
/// heart 24 · share 22 · "Shop this post" CTA at 7×12 r9.
///
/// Only the CTA is filled. The heart and share are bare glyphs — the spec is
/// explicit that the shopping action is the one thing on the card with weight,
/// and giving the secondary actions any fill would flatten that.
///
/// The decorative comment button that used to sit between the heart and share
/// is gone. It opened a "coming soon" snackbar and nothing else; the redesign's
/// rule is that a control which looks live and does nothing is worse than no
/// control.
class PostActionsRow extends ConsumerWidget {
  final ShoppingFeedModel post;
  final VoidCallback onLike;

  /// Screen 4d gives the desktop card's CTA more room: "8×14 r10" against the
  /// mobile card's 7×12 r9. The glyphs beside it keep their 24 and 22 — the
  /// spec repeats those two numbers on both pages.
  final bool wideCta;

  const PostActionsRow({
    super.key,
    required this.post,
    required this.onLike,
    this.wideCta = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    // `countFor` falls back to the count already carried on the post row until
    // the notifier has a fresher one, so the first paint shows a real number
    // rather than flashing zero.
    final likesState = ref.watch(postLikesProvider);
    final isLiked = likesState.isLiked(post.id);
    final likeCount = likesState.countFor(post.id, fallback: post.likesCount);

    final baseColor = theme.colorScheme.onSurface.withOpacity(0.72);

    return Row(
      children: <Widget>[
        _GlyphButton(
          icon: isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          size: AgoraTokens.icon24,
          // Red reads as "liked" on both light and dark backgrounds.
          color: isLiked ? const Color(0xFFE53935) : baseColor,
          label: likeCount > 0 ? '$likeCount' : null,
          tooltip: ref.l((l) => isLiked ? l.unlikePost : l.likePost),
          onTap: onLike,
        ),
        const SizedBox(width: AgoraTokens.s14),
        _GlyphButton(
          icon: Icons.ios_share_rounded,
          size: AgoraTokens.icon22,
          color: baseColor,
          tooltip: ref.l((l) => l.sharePost),
          onTap: () => sharePost(context, ref, post),
        ),
        // Expanded + trailing Align rather than `Spacer()` + `Flexible`: two
        // flexible children would split the free space evenly and leave the
        // CTA floating short of the trailing edge, because the button takes
        // less than its flex share. This gives it the whole remainder to sit
        // at the end of, and still lets a long label (Arabic runs about 30%
        // longer than the English) ellipsize instead of overflowing at 320dp.
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: _ShopThisPostButton(post: post, wide: wideCta),
          ),
        ),
      ],
    );
  }
}

/// The single filled action on the card.
///
/// It routes to the post's **store**, not to a product. `ShoppingFeedModel`
/// carries no product association and the schema has no post→product tagging,
/// so there is nothing narrower to open. This is the same target
/// [sharePost] resolves, which keeps the two consistent: what you share is
/// what the button opens.
class _ShopThisPostButton extends ConsumerWidget {
  final ShoppingFeedModel post;

  /// The desktop card's 8×14 r10 rather than the mobile card's 7×12 r9.
  final bool wide;

  const _ShopThisPostButton({required this.post, this.wide = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final target = _postStoreTarget(post);
    if (target.isEmpty) {
      // No store to open. Rendering a dead button would be worse than
      // rendering none.
      return const SizedBox.shrink();
    }

    final label = ref.l((l) => l.shopThisPost);
    final radius = wide ? AgoraTokens.r10 : AgoraTokens.r9;

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: AgoraTokens.accent,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          onTap: () => context.push('/p/$target'),
          borderRadius: BorderRadius.circular(radius),
          child: Padding(
            padding: EdgeInsetsDirectional.symmetric(
              horizontal: wide ? 14 : 12,
              vertical: wide ? 8 : 7,
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              // Navy on accent, never white: white measures 2.22:1 here.
              style: ref
                  .localizedStyle(AgoraTokens.label125)
                  .copyWith(color: AgoraTokens.onAccent),
            ),
          ),
        ),
      ),
    );
  }
}

/// The store a post opens onto.
///
/// Prefers `storeId` over `userId`: `posts.user_id` is a `users.id` UUID while
/// `stores.owner_id` is TEXT that may hold a legacy Firebase UID, so the two
/// are not interchangeable and the author id can fail to resolve on older
/// stores.
String _postStoreTarget(ShoppingFeedModel post) {
  final storeId = post.storeId.trim();
  return storeId.isNotEmpty ? storeId : post.userId.trim();
}

/// Shares a feed post. Top-level so all three feed surfaces produce identical
/// share payloads.
///
/// There is no per-post route in the router, so this shares the post's store —
/// where a recipient lands to see the post in context. A true post deep link
/// needs a `/post/:id` route added first; linking to one that does not exist
/// would produce a 404.
Future<void> sharePost(
  BuildContext context,
  WidgetRef ref,
  ShoppingFeedModel post,
) async {
  final targetId = _postStoreTarget(post);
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

/// A bare glyph with an optional count. No fill, no border — the spec gives
/// these no chrome at all.
class _GlyphButton extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color color;
  final String? label;
  final String tooltip;
  final VoidCallback onTap;

  const _GlyphButton({
    required this.icon,
    required this.size,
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
        borderRadius: BorderRadius.circular(AgoraTokens.r9),
        child: Padding(
          // Pads the tap target out towards 48dp without visually enlarging
          // the glyph, which the spec fixes at 24 and 22.
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 6,
            vertical: 8,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: size, color: color),
              if (label != null) ...<Widget>[
                const SizedBox(width: 6),
                Text(label!, style: AgoraTokens.label125.copyWith(color: color)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
