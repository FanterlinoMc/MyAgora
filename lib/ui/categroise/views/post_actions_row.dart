import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../Models/shopping_feed_model.dart';
import '../../../Models/store.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../helpers/app_logger.dart';
import '../../../helpers/localization_helper.dart';
import '../../../providers/post_likes_provider.dart';
import '../../pages/StoerViews/components/store_action_pills.dart'
    show openStoreChat;

/// The feed post's action row, after the redesign's post card
/// (`docs/design/redesign/screens/feed.html`, `.ma-post__actions`):
/// heart and count · Share · Chat · "See what it offers".
///
/// Likes stay (CTO, 2026-11-22), as a bare heart with its count. Share and
/// Chat are quiet buttons with a word, not glyphs alone. "See what it offers"
/// is an outlined secondary button: a filled plum button on every card would
/// break the one-primary-per-screen rule, so the card carries none.
///
/// Wide (the desktop card) everything sits on one line with the offer at the
/// trailing end. Narrow (the phone stream, 388 at the 424 frame, less on a
/// 320 phone, more in Arabic) the row wraps, as the prototype's does, so a
/// label never ellipsizes or overflows.
///
/// The decorative comment button that used to sit between the heart and share
/// is gone. It opened a "coming soon" snackbar and nothing else; there is no
/// comments backend.
class PostActionsRow extends ConsumerWidget {
  final ShoppingFeedModel post;
  final VoidCallback onLike;

  /// The desktop card: one line, offer at the end.
  final bool wideCta;

  /// False on the signed-in owner's own post (a chat with your own store is
  /// a room with yourself) — the same rule the store page's Chat pill keeps.
  final bool showChat;

  /// False where the row already sits on the store's own page (its Posts
  /// tab): "See what it offers" would open the page the shopper is on.
  final bool showOffer;

  const PostActionsRow({
    super.key,
    required this.post,
    required this.onLike,
    this.wideCta = false,
    this.showChat = true,
    this.showOffer = true,
  });

  /// Below this the row wraps rather than squeezing the offer.
  static const double _oneLineMin = 480;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;

    // `countFor` falls back to the count already carried on the post row until
    // the notifier has a fresher one, so the first paint shows a real number
    // rather than flashing zero.
    final likesState = ref.watch(postLikesProvider);
    final isLiked = likesState.isLiked(post.id);
    final likeCount = likesState.countFor(post.id, fallback: post.likesCount);

    // Every string and style resolved here, never inside the LayoutBuilder.
    final likeTooltip = ref.l((l) => isLiked ? l.unlikePost : l.likePost);
    final shareLabel = ref.l((l) => l.share);
    final shareTooltip = ref.l((l) => l.sharePost);
    final chatLabel = ref.l((l) => l.storeChatAction);
    final offerLabel = ref.l((l) => l.feedSeeWhatItOffers);
    final labelStyle = ref.localizedStyle(AgoraTokens.label125);

    final target = _postStoreTarget(post);
    final storeId = post.storeId.trim();
    final canChat = showChat && storeId.isNotEmpty;

    final heart = _GlyphButton(
      icon: isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      size: AgoraTokens.icon24,
      // Liked wears the theme's primary (plum / light plum in dark): no raw
      // red, and the heart reads as the app's own mark.
      color: isLiked ? scheme.primary : scheme.onSurfaceVariant,
      label: likeCount > 0 ? '$likeCount' : null,
      tooltip: likeTooltip,
      onTap: onLike,
    );
    final share = _QuietButton(
      icon: Icons.ios_share_rounded,
      label: shareLabel,
      semanticLabel: shareTooltip,
      style: labelStyle,
      onTap: () => sharePost(context, ref, post),
    );
    final chat = canChat
        ? _QuietButton(
            icon: Icons.chat_bubble_outline_rounded,
            label: chatLabel,
            semanticLabel: chatLabel,
            style: labelStyle,
            onTap: () => _openChat(context, ref, post),
          )
        : null;
    // No store to open: rendering a dead button would be worse than none.
    final offer = (!showOffer || target.isEmpty)
        ? null
        : _OfferButton(
            label: offerLabel,
            style: labelStyle,
            onTap: () => context.push('/p/$target'),
          );

    final quiet = <Widget>[heart, share, if (chat != null) chat];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth >= _oneLineMin) {
          return Row(
            children: <Widget>[
              ...quiet,
              if (offer != null)
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: offer,
                  ),
                ),
            ],
          );
        }
        return Wrap(
          spacing: 2,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[...quiet, if (offer != null) offer],
        );
      },
    );
  }
}

/// Opens the post's store's conversation through the store page's own
/// [openStoreChat] (storefront), so the feed and the store page open the same
/// room the same way, signed-out visitors included (they go to sign in).
///
/// [openStoreChat] reads only the store's id, name and photo; the post carries
/// all three. The other fields are required by the constructor and unused.
void _openChat(BuildContext context, WidgetRef ref, ShoppingFeedModel post) {
  final store = StoreModel(
    id: post.storeId.trim(),
    ownerId: '',
    businessName: post.storeName,
    city: '',
    categories: post.category,
    phone: '',
    address: '',
    workingHours: '',
    photoUrl: post.storeProfile,
    email: '',
    latitude: 0,
    longitude: 0,
  );
  openStoreChat(context, ref, store);
}

/// "See what it offers": the redesign's secondary button (`.ma-btn--secondary`),
/// card surface, primary label, 1px `outline` rule, r12, 44 tall.
///
/// It routes to the post's **store**, not to a product. `ShoppingFeedModel`
/// carries no product association and the schema has no post→product tagging,
/// so there is nothing narrower to open — which is why the label promises the
/// store's offer rather than "this post". This is the same target
/// [sharePost] resolves, so what you share is what the button opens.
class _OfferButton extends StatelessWidget {
  final String label;
  final TextStyle style;
  final VoidCallback onTap;

  const _OfferButton({
    required this.label,
    required this.style,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AgoraTokens.r12);

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: scheme.surfaceContainerLowest,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            // No `alignment:` here: a Container with one grows to fill its
            // bounded parent, and the button would stretch across the row.
            constraints: const BoxConstraints(minHeight: 44),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: scheme.outline,
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s16,
              vertical: 8,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: style.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A quiet button (`.ma-btn--quiet`): icon and word in the primary colour, no
/// fill until pressed, 44 tall.
class _QuietButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String semanticLabel;
  final TextStyle style;
  final VoidCallback onTap;

  const _QuietButton({
    required this.icon,
    required this.label,
    required this.semanticLabel,
    required this.style,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: AgoraTokens.icon20, color: primary),
              const SizedBox(width: 6),
              Text(
                label,
                maxLines: 1,
                style: style.copyWith(
                  color: primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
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
