// DIRECTION CONTRACT — one review in the list (spec 2c)
//
// THESIS: A review is evidence, so this row leads with who wrote it and
//   whether they actually bought something, then the words. The Helpful
//   control is not a "like": it is the one thing a reader can do that changes
//   where this store sits in the ranking, and it is labelled with that fact
//   rather than with a thumb.
// HONESTY: Every control here writes something real. The old thumb-up
//   `IconButton` inserted into `review_likes` and showed no count, no state
//   and no way back — the decorative control the brief names — and the "Edit"
//   button beside it called `ReviewActionNotifier.editReview`, whose body is
//   an empty `try`. Both are gone. Editing is real and lives where it works:
//   the write sheet loads your existing review and updates it in place.
// HONESTY: The "more" link appears only when the body genuinely exceeds three
//   lines, measured — not on every review in the hope that some overflow.
// SOURCED: `isVerified` is set by the `reviews_set_verified` trigger from
//   delivered orders, so the badge is a claim the server stands behind. The
//   rank sentence under the Helpful button became true in
//   `20260910_wire_review_helpful.sql`; before that migration `likes_count`
//   was a column nothing ever wrote and `helpfulnessBoost` was always zero.
//   The migration was applied on 2026-09-12. Callers still gate the sentence
//   on `ReviewAggregates.earnsHelpfulBonus`, so it shows only where the term
//   is demonstrably nonzero. A signed-in vote has not yet been tested.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Models/review.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/review_providers.dart';
import '../../providers/supabase_auth_providers.dart';
import '../pages/explore/components/ranked_formatting.dart';

/// Spec 2c: "Review avatar 34 · helpful button 6×11 r9".
const double _helpfulPadVertical = 6;
const double _helpfulPadHorizontal = 11;

/// The body clamp before the "more" link, from the spec's own wording:
/// "Review body, up to three lines before it truncates with a more link."
const int _bodyMaxLines = 3;

/// Gap between the reaction controls, and between the wrapped meta chips.
const double _rowGap = 8;

/// One review: author, evidence, words, and the control that moves the rank.
class ReviewItem extends ConsumerStatefulWidget {
  final Review review;
  final String storeId;

  /// The rank sentence under the Helpful button, shown on the first row only.
  ///
  /// Spec 4g draws it beside the first review and not the second: it explains
  /// the control once. Repeating it under every row would turn an explanation
  /// into wallpaper, and readers stop seeing wallpaper.
  final bool showsHelpfulHint;

  /// Around the row. 2c's list row by default; 4g's card passes its own
  /// "pad 18/20".
  final EdgeInsetsGeometry padding;

  /// "Review avatar 34" on 2c, "avatar 38" on 4g.
  final double avatarSize;

  /// Whether the rank sentence sits beside the reaction buttons (4g, which has
  /// the width) rather than on its own line under them (2c, which does not).
  final bool helpfulHintInline;

  const ReviewItem({
    super.key,
    required this.review,
    required this.storeId,
    this.showsHelpfulHint = false,
    this.padding = const EdgeInsetsDirectional.fromSTEB(
      AgoraTokens.mobilePageInset,
      AgoraTokens.listRowPadMax,
      AgoraTokens.mobilePageInset,
      AgoraTokens.listRowPadMax,
    ),
    this.avatarSize = AgoraTokens.avatar34,
    this.helpfulHintInline = false,
  });

  @override
  ConsumerState<ReviewItem> createState() => _ReviewItemState();
}

class _ReviewItemState extends ConsumerState<ReviewItem> {
  /// 'helpful' · 'love' · 'funny' · 'none' while a write is in flight, null
  /// once the backend agrees with us.
  String? _optimisticType;

  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final review = widget.review;

    return Padding(
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _ReviewHeader(review: review, avatarSize: widget.avatarSize),
          if ((review.title ?? '').trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: AgoraTokens.s10),
            Text(
              review.title!.trim(),
              style: ref.localizedStyle(AgoraTokens.title15).copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
            ),
          ],
          if (review.text.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            _ReviewBody(
              text: review.text.trim(),
              expanded: _expanded,
              onExpand: () => setState(() => _expanded = true),
            ),
          ],
          const SizedBox(height: AgoraTokens.s10),
          _Reactions(
            storeId: widget.storeId,
            reviewId: review.id,
            optimisticType: _optimisticType,
            onToggle: _toggleReaction,
            showsHelpfulHint: widget.showsHelpfulHint,
            helpfulHintInline: widget.helpfulHintInline,
          ),
        ],
      ),
    );
  }

  /// Applies the reaction locally, then writes it.
  ///
  /// `review_reactions` is keyed on (review_id, user_id), so a user holds at
  /// most one reaction per review and switching is a replace, not an add.
  Future<void> _toggleReaction(String type, String? backendType) async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;

    final current =
        _optimisticType == 'none' ? null : (_optimisticType ?? backendType);
    final next = current == type ? 'none' : type;

    setState(() => _optimisticType = next);
    HapticFeedback.lightImpact();

    try {
      final repo = ref.read(reviewRepositoryProvider);
      if (next == 'none') {
        await repo.removeReaction(widget.storeId, widget.review.id, userId);
      } else {
        // Upsert on (review_id, user_id) — a switch is an UPDATE of
        // reaction_type, which is why the count trigger watches UPDATE too.
        await repo.addReaction(widget.storeId, widget.review.id, userId, next);
      }
    } catch (_) {
      // Drop back to whatever the backend says rather than stranding the row
      // on a state that was never written.
      if (mounted) setState(() => _optimisticType = null);
    }
  }
}

/// Avatar, name, and the meta line: stars, when, and whether they bought.
///
/// The meta line is a [Wrap] and not a [Row] on purpose. At 320 the three
/// pieces together are wider than the 238 left after the avatar, and Arabic's
/// "عملية شراء موثقة" is longer than "Verified Purchase" — so they reflow
/// instead of colliding.
class _ReviewHeader extends ConsumerWidget {
  final Review review;
  final double avatarSize;

  const _ReviewHeader({required this.review, required this.avatarSize});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final name = (review.displayName ?? '').trim();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _Avatar(name: name, photoUrl: review.photoUrl, size: avatarSize),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                name.isEmpty ? l10n.user : name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref.localizedStyle(AgoraTokens.title14).copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: _rowGap,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  _Stars(rating: review.rating, size: AgoraTokens.icon15),
                  Text(
                    _relativeTime(ref, review.createdAt),
                    style: ref.localizedStyle(AgoraTokens.label11).copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                  ),
                  if (review.isVerified) const _VerifiedBadge(),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Reuses the feed's relative-time vocabulary rather than inventing a second
  /// one — "3 days ago" reads the same on both screens.
  String _relativeTime(WidgetRef ref, DateTime created) {
    final elapsed = DateTime.now().difference(created);
    if (elapsed.inMinutes < 1) return ref.l((l) => l.justNow);
    if (elapsed.inHours < 1) {
      return ref
          .l((l) => l.minutesAgo)
          .replaceAll('{minutes}', '${elapsed.inMinutes}');
    }
    if (elapsed.inDays < 1) {
      return ref
          .l((l) => l.hoursAgo)
          .replaceAll('{hours}', '${elapsed.inHours}');
    }
    return ref.l((l) => l.daysAgo).replaceAll('{days}', '${elapsed.inDays}');
  }
}

/// A circle (34 on 2c, 38 on 4g): their photo, or their initial when there is
/// no photo.
///
/// A monogram rather than a generic person glyph, for the reason screen 2b
/// gives about store logos — an initial identifies, a placeholder does not.
class _Avatar extends StatelessWidget {
  final String name;
  final String? photoUrl;
  final double size;

  const _Avatar({
    required this.name,
    required this.photoUrl,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final url = (photoUrl ?? '').trim();
    final hasPhoto = url.startsWith('http');

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        // Redesign avatar: the quiet inset fill, with a muted monogram.
        color: theme.colorScheme.surfaceContainer,
        shape: BoxShape.circle,
        border: Border.all(
          color: AgoraTokens.hairlineOn(context),
          width: AgoraTokens.hairlineWidth,
        ),
        image: hasPhoto
            ? DecorationImage(image: NetworkImage(url), fit: BoxFit.cover)
            : null,
      ),
      alignment: Alignment.center,
      child: hasPhoto
          ? null
          : Text(
              name.isEmpty ? '·' : name.characters.first.toUpperCase(),
              style: AgoraTokens.label13.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
    );
  }
}

/// "Verified Purchase" — derived server-side from a delivered order.
class _VerifiedBadge extends ConsumerWidget {
  const _VerifiedBadge();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    // Redesign tag: primary ink on the primary tint.
    final color = theme.colorScheme.primary;

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: _helpfulPadHorizontal - 4,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.r6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.verified_rounded, size: AgoraTokens.icon13, color: color),
          const SizedBox(width: 4),
          Text(
            l10n.verifiedPurchase,
            style: ref.localizedStyle(AgoraTokens.label11).copyWith(
                  color: color,
                ),
          ),
        ],
      ),
    );
  }
}

/// The rating as stars. Vertical symmetry, so nothing here mirrors.
///
/// Stars wear the theme's star role (`tertiary`, the redesign's `--star`),
/// never the primary.
class _Stars extends StatelessWidget {
  final int rating;
  final double size;

  const _Stars({required this.rating, required this.size});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filled = theme.colorScheme.tertiary;
    final empty = theme.colorScheme.outline.withOpacity(0.55);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < 5; i++)
          Icon(
            i < rating ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size,
            color: i < rating ? filled : empty,
          ),
      ],
    );
  }
}

/// The body, clamped to three lines with a "more" link — and the link only
/// when there is genuinely more.
///
/// The overflow is measured with a [TextPainter] against the width the row
/// actually got, because a "more" link on a one-line review is the same class
/// of lie as a button that does nothing.
class _ReviewBody extends ConsumerWidget {
  final String text;
  final bool expanded;
  final VoidCallback onExpand;

  const _ReviewBody({
    required this.text,
    required this.expanded,
    required this.onExpand,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final style = ref.localizedStyle(AgoraTokens.body135).copyWith(
          color: theme.colorScheme.onSurface,
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          maxLines: _bodyMaxLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final overflows = painter.didExceedMaxLines;
        painter.dispose();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              text,
              maxLines: expanded ? null : _bodyMaxLines,
              overflow: expanded ? null : TextOverflow.ellipsis,
              style: style,
            ),
            if (overflows && !expanded)
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 4),
                child: InkWell(
                  onTap: onExpand,
                  borderRadius: BorderRadius.circular(AgoraTokens.r6),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      vertical: 2,
                    ),
                    child: Text(
                      l10n.more,
                      style: ref.localizedStyle(AgoraTokens.label12).copyWith(
                            color: theme.colorScheme.primary,
                            decoration: TextDecoration.underline,
                            decorationColor: theme.colorScheme.primary,
                          ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Helpful · Love · Funny, and what Helpful does to the ranking.
///
/// Helpful is the labelled one because it is the only one the ranking reads.
/// Love and Funny stay as compact toggles rather than being dropped: the table
/// holds one reaction per user per review, so a reader whose stored reaction is
/// 'love' would otherwise see no state at all and silently overwrite it on the
/// next tap.
class _Reactions extends ConsumerWidget {
  final String storeId;
  final String reviewId;
  final String? optimisticType;
  final Future<void> Function(String type, String? backendType) onToggle;
  final bool showsHelpfulHint;
  final bool helpfulHintInline;

  const _Reactions({
    required this.storeId,
    required this.reviewId,
    required this.optimisticType,
    required this.onToggle,
    required this.showsHelpfulHint,
    required this.helpfulHintInline,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final userId = ref.watch(currentUserIdProvider);

    // `valueOrNull`, not `when`: the row previously rendered nothing at all
    // until this stream opened — and nothing for ever if it errored — so a
    // review could be invisible because its reactions were slow. Counts start
    // empty and fill in.
    final reactions =
        ref.watch(reviewReactionsProvider((storeId, reviewId))).valueOrNull ??
            const [];

    final counts = <String, int>{'helpful': 0, 'love': 0, 'funny': 0};
    String? backendType;
    for (final reaction in reactions) {
      counts[reaction.type] = (counts[reaction.type] ?? 0) + 1;
      if (userId != null && reaction.userId == userId) {
        backendType = reaction.type;
      }
    }

    final mine =
        optimisticType == 'none' ? null : (optimisticType ?? backendType);

    // Show the count the tap implies, not the one the server has yet to hear.
    if (optimisticType != null && optimisticType != (backendType ?? 'none')) {
      if (backendType != null) {
        counts[backendType] = (counts[backendType] ?? 1) - 1;
      }
      if (optimisticType != 'none') {
        counts[optimisticType!] = (counts[optimisticType!] ?? 0) + 1;
      }
    }

    final hint = Text(
      l10n.reviewHelpfulLiftsRank,
      style: ref.localizedStyle(AgoraTokens.label11).copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w400,
          ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Wrap(
          spacing: _rowGap,
          runSpacing: _rowGap,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            _ReactionButton(
              icon: Icons.thumb_up_outlined,
              activeIcon: Icons.thumb_up_rounded,
              label: l10n.reviewHelpfulAction,
              showLabel: true,
              count: counts['helpful'] ?? 0,
              isActive: mine == 'helpful',
              onTap: userId == null
                  ? null
                  : () => onToggle('helpful', backendType),
            ),
            _ReactionButton(
              icon: Icons.favorite_border_rounded,
              activeIcon: Icons.favorite_rounded,
              label: l10n.loveReaction,
              showLabel: false,
              count: counts['love'] ?? 0,
              isActive: mine == 'love',
              onTap:
                  userId == null ? null : () => onToggle('love', backendType),
            ),
            _ReactionButton(
              icon: Icons.sentiment_satisfied_alt_outlined,
              activeIcon: Icons.sentiment_satisfied_alt_rounded,
              label: l10n.funnyReaction,
              showLabel: false,
              count: counts['funny'] ?? 0,
              isActive: mine == 'funny',
              onTap:
                  userId == null ? null : () => onToggle('funny', backendType),
            ),
            // Beside the buttons on 4g, as a Wrap child: a Text in a Wrap is
            // bounded by the run's width, so on a narrow card it drops to its
            // own run and wraps there instead of overflowing.
            if (showsHelpfulHint && helpfulHintInline)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 4),
                child: hint,
              ),
          ],
        ),
        if (showsHelpfulHint && !helpfulHintInline) ...<Widget>[
          const SizedBox(height: 6),
          // Its own line, not beside the buttons: 4g can afford them side by
          // side at 1440, and 424 cannot.
          hint,
        ],
      ],
    );
  }
}

/// One reaction toggle: "6×11 r9" from the spec, with the count beside it.
///
/// The visual box is under [AgoraTokens.minTarget], so the hit area is padded
/// back out to it rather than shipping a 26px target.
class _ReactionButton extends ConsumerWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool showLabel;
  final int count;
  final bool isActive;

  /// Null when nobody is signed in — the control is then disabled for real,
  /// not merely greyed.
  final VoidCallback? onTap;

  const _ReactionButton({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.showLabel,
    required this.count,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    // Redesign `.ma-helpful`: an outlined pill on the card surface; pressed
    // is the primary tint with a primary edge and ink. Never a filled
    // primary: the screen's one filled plum button is "Write a review".
    final scheme = theme.colorScheme;
    final foreground = isActive
        ? scheme.primary
        : scheme.onSurface.withOpacity(onTap == null ? 0.45 : 1);

    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: isActive,
      label: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
        child: Material(
          color: isActive ? scheme.primaryContainer : scheme.surfaceContainerLow,
          shape: StadiumBorder(
            side: BorderSide(
              color: isActive
                  ? scheme.primary
                  : scheme.outline.withOpacity(onTap == null ? 0.4 : 1),
              width: AgoraTokens.hairlineWidth,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: _helpfulPadHorizontal,
                vertical: _helpfulPadVertical,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    isActive ? activeIcon : icon,
                    size: AgoraTokens.icon15,
                    color: foreground,
                  ),
                  if (showLabel) ...<Widget>[
                    const SizedBox(width: 6),
                    // Flexible, not bare: the button sits in a `Wrap`, so it
                    // is handed the row's width as a real bound and the label
                    // can give way at a raised text scale instead of bursting
                    // the button.
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ref
                            .localizedStyle(AgoraTokens.label12)
                            .copyWith(color: foreground),
                      ),
                    ),
                  ],
                  if (count > 0) ...<Widget>[
                    const SizedBox(width: 6),
                    // A vote tally, so Western digits in both languages.
                    Text(
                      latinInt(count),
                      style: AgoraTokens.numerals(AgoraTokens.label12)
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
}
