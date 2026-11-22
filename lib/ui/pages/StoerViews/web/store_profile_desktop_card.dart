// The storefront card — spec 4b, "Store card 352 w r20 · logo 76 r20 · stat
// row 3-up · buttons 44 h / 42 h r12".
//
// Everything a visitor needs to decide whether to trust this store, in the
// column that does not scroll away: who it is, where it stands, what its score
// rests on, and the three things you can do about it.
//
// HONESTY (each one checked against the data, not the drawing):
// - "open until 22:00" → with structured `opening_hours` (feature 11), a
//   Cairo-time status line and a weekly table (`StoreOpeningHoursBlock`).
//   Without them, `working_hours` verbatim via 2b's `storeMetaLine`: that
//   column is free text, and parsing an opening state out of it would assert
//   something the row does not say.
// - "▲2 today" → month-over-month movement from `get_monthly_movers`, 2b's
//   `storeMonthlyMovementProvider`. No daily history exists. No movement, or
//   no baseline month, means no tile rather than a zero with an arrow.
// - Tier → 3a's board rule, so the profile never disagrees with the board:
//   gold for #1 (as 3a's hero), silver for #2–3 only once the rating counts at
//   full strength (as 3a's ladder), nothing below third. Gold is ungated
//   because 3a's hero is: gating it here would leave a #1 wearing GOLD on the
//   board and nothing on its own page. The spec's GOLD beside a #3 is not
//   reproduced.
// - "Chat with the store" → shipped: it opens the same conversation 2b's pill
//   opens, through `openStoreChat`.
// - Follow → the shipped follow providers. Inert in production until
//   `20260908_add_store_follows.sql` is applied; a failed write rolls back and
//   says so, exactly as `FollowStoreButton` does.
// - Mention chips → `computeReviewAggregates`: single words with true
//   per-review counts, not the spec's two-word phrases. Nothing here mentions
//   the helpful-vote bonus, which is 0 until `20260910_wire_review_helpful.sql`.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Models/review.dart';
import '../../../../Models/store.dart';
import '../../../../Widgets/design_tokens.dart';
import '../../../../config/app_config.dart';
import '../../../../core/deep_links/application/providers/deep_link_service.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/compare_provider.dart';
import '../../../../providers/review_providers.dart';
import '../../../../providers/store_follows_provider.dart';
import '../../../reviews/review_aggregates.dart';
import '../../explore/category_theme.dart';
import '../../explore/components/ranked_formatting.dart'
    show ratingIsAtFullStrength;
import '../../explore/compare_widgets.dart' show toggleCompare;
import '../../explore/components/storefront.dart' show StoreLogoMark;
import '../../explore/web/ranked_desktop_kit.dart';
import '../components/store_action_pills.dart' show openStoreChat;
import '../components/store_opening_hours.dart';
import '../components/store_order.dart' show storeOrderStripSummary;
import '../components/store_profile_data.dart';
import '../components/store_stat_tiles.dart' show StoreEarnedLink;

/// Spec 4b: "buttons 44 h / 42 h r12" — the chat action, then Follow and
/// Share beneath it. Both sit inside the spec's secondary band (40–48); they
/// are this card's, not the system's, so they stay here.
const double _primaryActionHeight = 44;
const double _secondaryActionHeight = 42;

/// Gap between the three stat tiles — 2b's tile gap, so the two compositions
/// read as the same row.
const double _statGap = 9;

class StoreDesktopCard extends ConsumerWidget {
  final StoreModel store;

  const StoreDesktopCard({super.key, required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    // With structured hours, the card shows them as a status line and table
    // below, so the free text leaves the meta line.
    final meta = storeMetaLine(
      AppLocalizations.of(context)!,
      store,
      includeHours: store.openingHours == null,
    );
    final description = store.description.trim();
    final openingHours = store.openingHours;
    final reviewsAsync = ref.watch(storeReviewsProvider(store.id));
    final reviews = reviewsAsync.valueOrNull;
    // One pass for the whole card: the stat row and the review summary state
    // the same average and count, so they are read off the same aggregate.
    final aggregates =
        reviews == null ? null : computeReviewAggregates(reviews);
    final orderStripShowing = storeOrderStripSummary(ref, store) != null;

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s22),
      // The redesign's flat card: the card fill (`--surface`, white on
      // paper) with a 1px `--line` border, no shadow.
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r20),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _DesktopLogoTile(store: store),
          const SizedBox(height: AgoraTokens.s16),
          Text(
            store.businessName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.title22)
                .copyWith(color: theme.colorScheme.onSurface),
          ),
          if (meta.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              meta,
              // Three lines: the hours segment is the owner's own free text.
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: ref.localizedStyle(AgoraTokens.body125).copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
          // Clamped here; the About tab, which exists exactly when there is a
          // description, carries the full text.
          if (description.isNotEmpty) ...<Widget>[
            const SizedBox(height: AgoraTokens.s10),
            StoreDescriptionText(description: description, maxLines: 4),
          ],
          if (openingHours != null) ...<Widget>[
            const SizedBox(height: 6),
            StoreOpeningHoursBlock(hours: openingHours),
          ],
          // Held until the reviews stream settles, so the tier chip — which
          // reads the review count — arrives with the rank chip instead of
          // sliding in beside it a frame later.
          if (aggregates != null || reviewsAsync.hasError) ...<Widget>[
            _StandingChips(store: store, reviewCount: aggregates?.count),
            // Beside the rank pill it explains; nothing when unranked.
            StoreEarnedLink(
              store: store,
              padding: const EdgeInsetsDirectional.only(top: 4),
            ),
          ],
          const SizedBox(height: AgoraTokens.s18),
          _StatRow(
            store: store,
            aggregates: aggregates,
            failed: reviewsAsync.hasError,
          ),
          const SizedBox(height: AgoraTokens.s18),
          // On your own shop, chat and follow are both nonsense — this card is
          // now what an owner's account destination opens. Share stays: an
          // owner sharing their own storefront is the point of the link.
          if (!viewerOwnsStore(ref, store)) ...<Widget>[
            _CardButton(
              height: _primaryActionHeight,
              // The card's one primary, except while "Your order" shows under
              // the catalogue: then the strip's Cart is the page's primary
              // (business.html demotes its order button the same way).
              filled: !orderStripShowing,
              icon: Icons.chat_bubble_outline_rounded,
              label: ref.l((l) => l.storeChatWithStore),
              onTap: () => openStoreChat(context, ref, store),
            ),
            const SizedBox(height: AgoraTokens.s10),
            Row(
              children: <Widget>[
                Expanded(child: _FollowAction(storeId: store.id)),
                const SizedBox(width: AgoraTokens.s10),
                Expanded(child: _ShareAction(store: store)),
              ],
            ),
            const SizedBox(height: AgoraTokens.s10),
            _CompareAction(storeId: store.id.trim()),
          ] else
            _ShareAction(store: store),
          const SizedBox(height: AgoraTokens.s22),
          Divider(
            height: AgoraTokens.hairlineWidth,
            thickness: AgoraTokens.hairlineWidth,
            color: AgoraTokens.hairlineOn(context),
          ),
          const SizedBox(height: AgoraTokens.s18),
          _ReviewSummary(
            storeId: store.id,
            reviews: reviewsAsync,
            aggregates: aggregates,
          ),
        ],
      ),
    );
  }
}

/// "logo 76 r20". The store's photograph, falling back to its initial on its
/// category colour — the rule 2b's 58 tile already follows.
class _DesktopLogoTile extends ConsumerWidget {
  final StoreModel store;

  const _DesktopLogoTile({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final categoryTheme =
        ref.watch(categoryThemeProvider(storePrimaryCategory(store)));
    final monogram = storeMonogram(store);

    return SizedBox(
      width: AgoraTokens.logoTile76,
      height: AgoraTokens.logoTile76,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color.alphaBlend(
            categoryTheme.primaryColor.withOpacity(0.18),
            theme.colorScheme.surfaceContainerHighest,
          ),
          borderRadius: BorderRadius.circular(AgoraTokens.r20),
          border: Border.all(
            color: AgoraTokens.hairlineOn(context),
            width: 2,
          ),
        ),
        child: StoreLogoMark(
          imageUrl: store.photoUrl,
          radius: AgoraTokens.r20,
          fallback: Center(
            child: monogram.isEmpty
                ? Icon(
                    categoryTheme.icon,
                    size: AgoraTokens.icon24 * 1.25,
                    color: categoryTheme.primaryColor,
                  )
                // A fixed 76 tile cannot grow with the text scale, so the
                // monogram is exempt from it — the same exemption 2b's takes.
                : MediaQuery.withNoTextScaling(
                    child: Text(
                      monogram,
                      maxLines: 1,
                      style: ref.localizedStyle(AgoraTokens.title28).copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// "GOLD TIER · #3 IN FASHION". Present only when the store has a place on a
/// board; an unranked store gets no chips, never "#—".
class _StandingChips extends ConsumerWidget {
  final StoreModel store;

  /// Null while the reviews stream is in flight. Only the silver rule reads
  /// it; see the file header.
  final int? reviewCount;

  const _StandingChips({required this.store, required this.reviewCount});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final standing = ref
        .watch(storeRankStandingProvider(
          (storeId: store.id, category: storePrimaryCategory(store)),
        ))
        .valueOrNull;

    if (standing == null) return const SizedBox.shrink();

    // Localised name, because this goes inside a localised sentence. The
    // lookup that resolved `standing` above still uses the stored token.
    final board = standing.category == null
        ? l10n.storeRankedOverallLive
        : l10n.storeRankedInLive(
            localizedCategoryTitle(l10n, standing.category!),
          );

    final gold = standing.rank == 1;
    final silver = (standing.rank == 2 || standing.rank == 3) &&
        reviewCount != null &&
        ratingIsAtFullStrength(reviewCount!);

    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AgoraTokens.s14),
      // A Wrap: at a raised text scale in Arabic the two chips stack rather
      // than push past the card's 308 inner width.
      child: Wrap(
        spacing: 7,
        runSpacing: 7,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          // The redesign has no gold or silver fills: the tier keeps its
          // words, on the quiet brand tint, and the rank itself is the rank
          // pill (`.ma-pill--rank`: plum on the plum tint).
          if (gold) _TierPill(label: l10n.rankedGoldTier),
          if (silver) _TierPill(label: l10n.rankedSilverTier),
          Semantics(
            label: '${l10n.storeRankEyebrow} ${standing.rank}, $board',
            excludeSemantics: true,
            child: Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AgoraTokens.s10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(AgoraTokens.pill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  // A rank is written left-to-right in both languages.
                  Text(
                    '#${latinInt(standing.rank)}',
                    maxLines: 1,
                    textDirection: TextDirection.ltr,
                    style: AgoraTokens.numerals(AgoraTokens.label12).copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      board,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref.localizedStyle(AgoraTokens.label115).copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The board's tier words ("Gold tier", "Silver tier") as a quiet pill: the
/// brand tint (`--brand-tint`) with ink on it. It replaced the gold and silver
/// fills, which the redesign does not use.
class _TierPill extends StatelessWidget {
  final String label;

  const _TierPill({required this.label});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.s10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AgoraTokens.localized(context, AgoraTokens.label115).copyWith(
          color: colorScheme.onSecondaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// "4.1 score · 23 reviews · ▲2 this month" — 3a's stat tiles.
///
/// The movement tile is present only when there is movement to report; the
/// row then divides its width between the tiles that remain, 2b's rule.
class _StatRow extends ConsumerWidget {
  final StoreModel store;
  final ReviewAggregates? aggregates;
  final bool failed;

  const _StatRow({
    required this.store,
    required this.aggregates,
    required this.failed,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final standing = ref
        .watch(storeRankStandingProvider(
          (storeId: store.id, category: storePrimaryCategory(store)),
        ))
        .valueOrNull;
    // Asked of the board the rank came from — see 2b's `StoreStatTiles`.
    // Behind `AppConfig.showMonthlyRankMovement` (off, founder decision M-15):
    // off means no watch, delta 0, and so no movement tile at all.
    final delta = !AppConfig.showMonthlyRankMovement || standing == null
        ? 0
        : ref
                .watch(storeMonthlyMovementProvider((
                  storeId: store.id,
                  category: standing.category ?? 'All',
                )))
                .valueOrNull ??
            0;

    final summary = aggregates;
    // Null unless there is a real average to print. Held as a nullable double
    // rather than a bool so the value line needs no null assertion.
    final double? average =
        summary != null && summary.count > 0 && summary.average > 0
            ? summary.average
            : null;
    final hasRating = average != null;

    // Loading and a failed stream both read as an em dash: neither is a store
    // without reviews, and neither is a zero.
    final tiles = <Widget>[
      RankedStatTile(
        value: average != null ? latinScore(average) : '—',
        label: l10n.storeScoreTileLabel,
        valueColor: hasRating
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurfaceVariant,
      ),
      RankedStatTile(
        value: summary == null ? '—' : latinInt(summary.count),
        label: failed && summary == null
            ? l10n.notAvailableShort
            : l10n.rankedReviewsTileLabel,
        valueColor: summary == null ? theme.colorScheme.onSurfaceVariant : null,
      ),
      if (delta != 0)
        Semantics(
          label:
              l10n.storeMovedThisMonth(delta, localeInt(context, delta.abs())),
          excludeSemantics: true,
          child: RankedStatTile(
            value: latinInt(delta.abs()),
            label: l10n.rankedThisMonth,
            // Vertical arrows carry no reading direction; they do not mirror.
            glyph: delta > 0
                ? Icons.arrow_upward_rounded
                : Icons.arrow_downward_rounded,
            valueColor: movementInk(context, climbing: delta > 0),
          ),
        ),
    ];

    // Tiles carry different label lengths — "reviews" against "هذا الشهر" at
    // a raised scale — so they are equalised to the tallest.
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var i = 0; i < tiles.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: _statGap),
            Expanded(child: tiles[i]),
          ],
        ],
      ),
    );
  }
}

/// One of the card's buttons: 44 or 42 high, r12, the label giving way rather
/// than the box growing — so Arabic at a raised text scale cannot burst it.
/// Adds this store to the shared compare picks, or takes it out. The tray
/// under the page opens the comparison.
class _CompareAction extends ConsumerWidget {
  final String storeId;

  const _CompareAction({required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (storeId.isEmpty) return const SizedBox.shrink();
    final picked = ref.watch(
      compareSelectionProvider.select((ids) => ids.contains(storeId)),
    );
    return _CardButton(
      height: _secondaryActionHeight,
      filled: false,
      tinted: picked,
      icon: picked ? Icons.check_circle_rounded : Icons.compare_arrows_rounded,
      label: ref.l((l) => picked ? l.compareInComparison : l.compareTitle),
      onTap: () => toggleCompare(context, ref, storeId: storeId),
    );
  }
}

class _CardButton extends ConsumerWidget {
  final double height;
  final bool filled;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  /// Muted while a write is in flight — the follow control's only affordance.
  final bool dimmed;

  /// Quietly filled-back, for "Following".
  final bool tinted;

  const _CardButton({
    required this.height,
    required this.filled,
    required this.icon,
    required this.label,
    required this.onTap,
    this.dimmed = false,
    this.tinted = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    // Filled is the card's one primary action (plum, `onPrimary` on it).
    // The rest are the redesign's secondary button: card fill, control edge,
    // plum label; "Following" sits back on the inset fill in quieter ink.
    final foreground = filled
        ? theme.colorScheme.onPrimary
        : (tinted
            ? theme.colorScheme.onSurfaceVariant
            : theme.colorScheme.primary);

    final Color background;
    if (filled) {
      background = theme.colorScheme.primary;
    } else if (tinted) {
      background = theme.colorScheme.surfaceContainer;
    } else {
      background = theme.colorScheme.surfaceContainerLow;
    }

    // No Semantics wrapper: the InkWell supplies the button and its tap
    // action, and the Text supplies the name. Excluding the subtree to set a
    // label would also drop the action.
    return Opacity(
      opacity: dimmed ? 0.55 : 1,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r12),
          side: filled
              ? BorderSide.none
              : BorderSide(
                  color: tinted
                      ? theme.colorScheme.outlineVariant
                      : theme.colorScheme.outline,
                  width: AgoraTokens.hairlineWidth,
                ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: height,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AgoraTokens.s14,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(icon, size: AgoraTokens.icon17, color: foreground),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: ref
                            .localizedStyle(
                              filled
                                  ? AgoraTokens.title15
                                  : AgoraTokens.title14,
                            )
                            .copyWith(color: foreground),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Follow, at the card's 42. Driven by the same providers and the same toggle
/// as the shipped `FollowStoreButton`, whose chip is sized for a feed row and
/// cannot be set to this height; the outcomes are handled identically.
class _FollowAction extends ConsumerWidget {
  final String storeId;

  const _FollowAction({required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFollowing = ref.watch(isStoreFollowedProvider(storeId));
    final isPending = ref.watch(isStoreFollowPendingProvider(storeId));

    return _CardButton(
      height: _secondaryActionHeight,
      filled: false,
      tinted: isFollowing,
      dimmed: isPending,
      icon: isFollowing ? Icons.check_rounded : Icons.add_rounded,
      label: ref.l((l) => isFollowing ? l.followingStore : l.followStore),
      onTap: storeId.trim().isEmpty ? null : () => _toggle(context, ref),
    );
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref) async {
    final result =
        await ref.read(storeFollowsProvider.notifier).toggle(storeId);
    if (!context.mounted) return;

    switch (result) {
      case FollowAttempt.requiresSignIn:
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
        break;
    }
  }
}

/// Share: copies the store's public `/p/` link — the route a shared profile
/// resolves through — and says so. On the web a copied link is the share.
class _ShareAction extends ConsumerWidget {
  final StoreModel store;

  const _ShareAction({required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _CardButton(
      height: _secondaryActionHeight,
      filled: false,
      icon: Icons.ios_share_rounded,
      label: ref.l((l) => l.share),
      onTap: store.id.trim().isEmpty ? null : () => _share(context, ref),
    );
  }

  Future<void> _share(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);

    try {
      // `/p/:id` tries `getOwnerStores(id)` first and `getStoreById(id)`
      // second. A store id is not an owner id, so it takes the second path
      // and names this store — where the owner id would open whichever of a
      // multi-store owner's stores `getOwnerStores` lists first.
      final link = await ref
          .read(deepLinkServiceProvider.notifier)
          .generateStoreLink(store.id);
      await Clipboard.setData(ClipboardData(text: link));
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.productLinkCopied),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      // `l10n.error` has no English entry; this one has both.
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.somethingWentWrong),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}

/// "Reviews · See all 23", the average, and the words people keep using.
class _ReviewSummary extends ConsumerWidget {
  final String storeId;
  final AsyncValue<List<Review>> reviews;
  final ReviewAggregates? aggregates;

  const _ReviewSummary({
    required this.storeId,
    required this.reviews,
    required this.aggregates,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final summary = aggregates;
    final muted = theme.colorScheme.onSurfaceVariant;

    final Widget body;
    if (summary == null) {
      body = reviews.hasError
          ? Text(
              l10n.notAvailableShort,
              style: ref
                  .localizedStyle(AgoraTokens.body125)
                  .copyWith(color: muted),
            )
          // The average's line, held while the stream opens so the card does
          // not grow under the reader when it lands.
          : SizedBox(height: AgoraTokens.numeral30.fontSize);
    } else if (summary.count == 0) {
      body = Text(
        l10n.noReviewsYet,
        style: ref.localizedStyle(AgoraTokens.body125).copyWith(color: muted),
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Text(
                latinScore(summary.average),
                maxLines: 1,
                textDirection: TextDirection.ltr,
                style: AgoraTokens.numerals(AgoraTokens.numeral30).copyWith(
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              Flexible(
                child: _AverageStars(average: summary.average),
              ),
            ],
          ),
          if (summary.mentions.isNotEmpty) ...<Widget>[
            const SizedBox(height: AgoraTokens.s14),
            _Mentions(mentions: summary.mentions),
          ],
        ],
      );
    }

    final count = summary?.count ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                l10n.reviews,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.title15)
                    .copyWith(color: theme.colorScheme.onSurface),
              ),
            ),
            // The link goes where 2b's Reviews pill goes. With nothing to see
            // it has no count to promise, so it is dropped rather than read
            // "See all 0"; the line under the header already says why.
            if (count > 0) ...<Widget>[
              const SizedBox(width: AgoraTokens.s10),
              Flexible(
                child: TextButton(
                  onPressed: () => context.push('/store/$storeId/reviews'),
                  style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.primary,
                    minimumSize: const Size(0, AgoraTokens.minTarget),
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 8,
                    ),
                  ),
                  child: Text(
                    l10n.rankedSeeAll(localeInt(context, count)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref.localizedStyle(AgoraTokens.label13),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AgoraTokens.s10),
        body,
      ],
    );
  }
}

/// Five stars against the average, half-filled where it lands mid-star —
/// 2c's treatment at the card's scale.
class _AverageStars extends StatelessWidget {
  final double average;

  const _AverageStars({required this.average});

  @override
  Widget build(BuildContext context) {
    // The redesign's star role (`--star`: amber on paper, gold on dark).
    final filled = Theme.of(context).colorScheme.tertiary;
    final empty = Theme.of(context).colorScheme.onSurface.withOpacity(0.2);

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (var i = 0; i < 5; i++)
            Icon(
              average >= i + 1
                  ? Icons.star_rounded
                  : (average >= i + 0.5
                      ? Icons.star_half_rounded
                      : Icons.star_outline_rounded),
              size: AgoraTokens.icon19,
              color: average >= i + 0.5 ? filled : empty,
            ),
        ],
      ),
    );
  }
}

/// The words people keep using, with how many reviews used each — 2c's chips
/// ("sentiment chips 5×10 r8"), fed by the same aggregate.
class _Mentions extends ConsumerWidget {
  final List<ReviewMention> mentions;

  const _Mentions({required this.mentions});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: <Widget>[
        for (final mention in mentions)
          Semantics(
            label: l10n.reviewsMentionedIn(
              mention.label,
              localeInt(context, mention.reviews),
            ),
            excludeSemantics: true,
            child: Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AgoraTokens.s10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                // `.bz-mentions > li`: the inset fill, no border.
                color: theme.colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(AgoraTokens.r8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      mention.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.label115)
                          .copyWith(color: theme.colorScheme.onSurface),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    latinInt(mention.reviews),
                    maxLines: 1,
                    style: AgoraTokens.numerals(AgoraTokens.label115).copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
