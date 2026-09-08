import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../helpers/localization_helper.dart';
import '../providers/store_follows_provider.dart';
import 'design_tokens.dart';

/// Follow / Following control for a store.
///
/// Lives in `Widgets/` rather than in the feed because the follow it toggles is
/// a property of the store, not of the post it happens to be rendered beside —
/// the store profile (spec 2b) needs exactly this control.
///
/// Deliberately not a filled button. Spec 2a is explicit that "Shop this post"
/// is the only filled action on a feed card, so this reads as a chip: hairline
/// when you can follow, quietly filled-back when you already do.
///
/// Signed out, it is still rendered and still tappable — it routes to sign-in,
/// which is a real outcome. Hiding it would leave a signed-out user with no way
/// to discover that following exists.
class FollowStoreButton extends ConsumerWidget {
  final String storeId;

  /// Compact drops the label and shows only the glyph. Used where the header
  /// row is tight; the accessible name is unchanged.
  final bool compact;

  const FollowStoreButton({
    super.key,
    required this.storeId,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (storeId.trim().isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final isFollowing = ref.watch(isStoreFollowedProvider(storeId));
    final isPending = ref.watch(isStoreFollowPendingProvider(storeId));

    final label =
        ref.l((l) => isFollowing ? l.followingStore : l.followStore);
    final semanticLabel =
        ref.l((l) => isFollowing ? l.unfollowStore : l.followStore);

    final onSurface = theme.colorScheme.onSurface;
    final foreground =
        isFollowing ? onSurface.withOpacity(0.62) : theme.colorScheme.onSurface;

    return Semantics(
      button: true,
      label: semanticLabel,
      child: Opacity(
        // The only affordance a write in flight gets. A spinner in a 29-high
        // chip would resize the header row mid-tap.
        opacity: isPending ? 0.55 : 1,
        child: Material(
          color: isFollowing
              ? onSurface.withOpacity(0.06)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AgoraTokens.r9),
          child: InkWell(
            onTap: () => _toggle(context, ref),
            borderRadius: BorderRadius.circular(AgoraTokens.r9),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AgoraTokens.r9),
                // `AgoraTokens.hairline` is the navy-surface rule; over a light
                // themed page it computes to roughly 1.05:1 and the chip loses
                // its outline entirely. Both of this button's homes — the feed
                // card and the store profile — are themed surfaces.
                // The two states are already told apart by the fill behind
                // them, so the rule itself is the same weight in both.
                border: Border.all(
                  color: AgoraTokens.hairlineOn(context),
                  width: AgoraTokens.hairlineWidth,
                ),
              ),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    isFollowing ? Icons.check_rounded : Icons.add_rounded,
                    size: AgoraTokens.icon15,
                    color: foreground,
                  ),
                  if (!compact) ...<Widget>[
                    const SizedBox(width: 5),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.label12)
                          .copyWith(color: foreground),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    final result =
        await ref.read(storeFollowsProvider.notifier).toggle(storeId);
    if (!context.mounted) return;

    switch (result) {
      case FollowAttempt.requiresSignIn:
        // Same route the like button takes: an RLS rejection is not something
        // to fail silently on.
        context.push('/SignInPage');
      case FollowAttempt.failed:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ref.l((l) => l.somethingWentWrong)),
            behavior: SnackBarBehavior.floating,
          ),
        );
      case FollowAttempt.followed:
      case FollowAttempt.unfollowed:
      case FollowAttempt.unchanged:
        // The button's own state is the confirmation.
        break;
    }
  }
}
