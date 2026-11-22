// DIRECTION CONTRACT — Store reviews, desktop (spec 4g)
//
// THESIS: "The score anatomy sits in a fixed column, with the review list
//   beside it at real prose width." Desktop does not get a wider 2c: the card
//   that sits *above* the list on a phone stands *beside* it here and stays put
//   while the evidence scrolls, so the reader never loses the number the
//   reviews are explaining.
// THESIS: "Mixed and negative reviews stay in place: the ranking is only
//   trustworthy if the downside is visible." The list opens on the same
//   'helpful' default 2c does — never best-first — and "Lowest rated" stays
//   one click away in the sort.
// SOURCED: every figure in the column comes from `computeReviewAggregates`
//   over the store's whole review set, the same pass 2c renders. The mention
//   chips are real extraction with true per-review counts (see
//   `review_aggregates.dart`), and "freshness bonus earned" appears exactly
//   when the ranking's reviewsLast30Days ÷ reviewCount term is above zero.
// HONESTY: the spec's "With photos" filter is omitted. `Review.photoUrl` is the
//   *author's* avatar (it falls back to `metadata.avatar_url`), and no table
//   or column holds images attached to a review — a filter over it would
//   filter reviewers by whether they have a profile picture.
// HONESTY: "Helpful votes lift this store's rank, up to +0.30" is shown only
//   where the helpful term is demonstrably live for this store
//   (`ReviewAggregates.earnsHelpfulBonus`). Until
//   `20260910_wire_review_helpful.sql` is applied it is zero everywhere and
//   the sentence stays hidden.
//
// WIDTHS THIS WAS BUILT AGAINST (viewport → list column; column is 396, gap 28)
//   available = viewport − 2×32; list = min(available − 424, 720).
//   1440 → 1376 available → list 720 (capped), composition 1144, centred.
//   1272 → 1208 available → list 720 (capped), composition 1144.
//   1024 →  960 available → list 536. Card text measure 496.
//    900 →  836 available → list 412. Card text measure 372 — about the
//          mobile frame's, which is the floor the toolbar and cards are laid
//          out to survive (see `_Toolbar`).
//    899 → the mobile composition, 2c, unchanged.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Models/review.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/review_providers.dart';
import '../../pages/explore/components/ranked_formatting.dart';
import '../review_item.dart';
import '../reviews_list.dart';
import '../store_reviews_overview.dart';

/// "Review cards pad 18/20 r18 gap 14".
const double _cardPadVertical = AgoraTokens.s18;
const double _cardPadHorizontal = 20;
const double _cardGap = AgoraTokens.s14;

/// The widest either toolbar menu may grow — the same cap, for the same
/// reason, as 2c's sort control: a capped control beside flexible text cannot
/// be pushed into an overflow by a long label at a raised text scale.
const double _menuMaxWidth = 150;

/// The column, the gap, and nothing else: what the list is measured against.
const double _columnCost =
    AgoraTokens.webSideColumn396 + AgoraTokens.webColumnGapMax;

class StoreReviewsDesktop extends ConsumerWidget {
  final String storeId;

  /// Null while the store lookup is still open; the header then reads
  /// "Reviews" alone.
  final String? storeName;

  /// False only for the owner of this store — see `StoreReviewsPage`.
  final bool canWrite;
  final VoidCallback onWrite;

  const StoreReviewsDesktop({
    super.key,
    required this.storeId,
    required this.storeName,
    required this.canWrite,
    required this.onWrite,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final reviewsAsync = ref.watch(storeReviewsProvider(storeId));

    return LayoutBuilder(
      builder: (context, constraints) {
        // Written out rather than `clamp`, which returns `num`.
        final double available =
            constraints.maxWidth - AgoraTokens.webContentInset * 2;
        final double room = available - _columnCost;
        final double list = room <= 0
            ? 0
            : (room > AgoraTokens.webReadingColumnMax
                ? AgoraTokens.webReadingColumnMax
                : room);
        final double composition = _columnCost + list;

        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: composition,
            height: constraints.maxHeight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    top: AgoraTokens.s26,
                    bottom: AgoraTokens.s18,
                  ),
                  child: _Header(storeName: storeName),
                ),
                Expanded(
                  child: reviewsAsync.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (error, _) => ReviewsListMessage(
                      message: '${l10n.errorPrefix}$error',
                      onRetry: () =>
                          ref.invalidate(storeReviewsProvider(storeId)),
                    ),
                    data: (reviews) => _Split(
                      storeId: storeId,
                      reviews: reviews,
                      listWidth: list,
                      canWrite: canWrite,
                      onWrite: onWrite,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// "Store name › Reviews". The store name carries the page on desktop, so the
/// overview card does not repeat it.
class _Header extends ConsumerWidget {
  final String? storeName;

  const _Header({required this.storeName});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final name = (storeName ?? '').trim();
    final style = ref.localizedStyle(AgoraTokens.title20);

    return Row(
      children: <Widget>[
        if (name.isNotEmpty) ...<Widget>[
          Flexible(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style.copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ),
          // Declared `matchTextDirection`, so it points at "Reviews" in both
          // directions without being picked per locale.
          Icon(
            Icons.chevron_right_rounded,
            size: AgoraTokens.icon22,
            color: colorScheme.onSurfaceVariant,
          ),
        ],
        Text(
          l10n.reviews,
          maxLines: 1,
          style: style.copyWith(color: colorScheme.onSurface),
        ),
      ],
    );
  }
}

/// The fixed column and the list beside it. Each owns its own scrollable: the
/// column so a short window can still reach its CTA, the list so reviews are
/// built lazily — every `ReviewItem` opens a reactions stream, and a store's
/// whole review set subscribing on the first frame is not a cost to take for a
/// layout convenience.
class _Split extends ConsumerWidget {
  final String storeId;
  final List<Review> reviews;
  final double listWidth;
  final bool canWrite;
  final VoidCallback onWrite;

  const _Split({
    required this.storeId,
    required this.reviews,
    required this.listWidth,
    required this.canWrite,
    required this.onWrite,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sort = ref.watch(reviewSortProvider(storeId));
    final starFilter = ref.watch(reviewStarFilterProvider(storeId));

    // From the whole set, never the filtered view — the column explains the
    // store's score, not the score of whatever slice is on screen.
    final aggregates = computeReviewAggregates(reviews);
    final visible = sortReviews(filterReviewsByStar(reviews, starFilter), sort);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SizedBox(
          width: AgoraTokens.webSideColumn396,
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.only(
              bottom: AgoraTokens.s26,
            ),
            child: StoreReviewsOverview(
              aggregates: aggregates,
              metrics: ReviewsOverviewMetrics.desktop,
              action: canWrite ? _WriteReviewButton(onTap: onWrite) : null,
              activeStar: starFilter,
              onBarTap: aggregates.count == 0
                  ? null
                  : (star) {
                      final notifier = ref
                          .read(reviewStarFilterProvider(storeId).notifier);
                      notifier.state = notifier.state == star ? null : star;
                    },
            ),
          ),
        ),
        const SizedBox(width: AgoraTokens.webColumnGapMax),
        SizedBox(
          width: listWidth,
          child: aggregates.count == 0
              // No list beside an empty column: the card already says there
              // is nothing yet and offers the way to change that.
              ? const SizedBox.shrink()
              : CustomScrollView(
                  slivers: <Widget>[
                    SliverToBoxAdapter(
                      child: _Toolbar(
                        storeId: storeId,
                        count: aggregates.count,
                        sort: sort,
                        starFilter: starFilter,
                      ),
                    ),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: AgoraTokens.s14),
                    ),
                    if (visible.isEmpty)
                      SliverToBoxAdapter(
                        child: ReviewsEmptyFilterState(
                          storeId: storeId,
                          star: starFilter,
                        ),
                      )
                    else
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => Padding(
                            padding: EdgeInsetsDirectional.only(
                              top: index == 0 ? 0 : _cardGap,
                            ),
                            child: _ReviewCard(
                              // Keyed by review for the reason 2c gives:
                              // `ReviewItem` holds state that must not slide
                              // onto a neighbour when the sort changes.
                              key: ValueKey<String>(visible[index].id),
                              review: visible[index],
                              storeId: storeId,
                              showsHelpfulHint:
                                  index == 0 && aggregates.earnsHelpfulBonus,
                            ),
                          ),
                          childCount: visible.length,
                        ),
                      ),
                    const SliverToBoxAdapter(
                      child: SizedBox(height: AgoraTokens.s26),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// "Write review CTA 48 h r12" — the page's one filled primary (redesign:
/// plum with white ink on paper, light plum with dark plum ink in dark).
class _WriteReviewButton extends ConsumerWidget {
  final VoidCallback onTap;

  const _WriteReviewButton({required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: l10n.writeReview,
      child: Material(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            height: AgoraTokens.primaryButtonMin,
            alignment: Alignment.center,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s14,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.rate_review_outlined,
                  size: AgoraTokens.icon17,
                  color: scheme.onPrimary,
                ),
                const SizedBox(width: AgoraTokens.s10),
                Flexible(
                  // The height is fixed and the label gives way, so Arabic at
                  // a raised text scale cannot burst the button.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.writeReview,
                      maxLines: 1,
                      style: ref
                          .localizedStyle(AgoraTokens.title15)
                          .copyWith(color: scheme.onPrimary),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "23 reviews · All stars · Most helpful ▾".
///
/// A [Wrap], not a [Row]: at the 900 floor the list column is 412, and the
/// count plus two capped menus is 102 + 150 + 10 + 150 at the worst. That
/// fits, but a raised text scale or a long Arabic count must reflow the menus
/// under the count rather than overflow, and a Wrap cannot overflow.
class _Toolbar extends ConsumerWidget {
  final String storeId;
  final int count;
  final String sort;
  final int? starFilter;

  const _Toolbar({
    required this.storeId,
    required this.count,
    required this.sort,
    required this.starFilter,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AgoraTokens.s14,
      runSpacing: AgoraTokens.s10,
      children: <Widget>[
        Text(
          l10n.rankedReviewCount(count, localeInt(context, count)),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref
              .localizedStyle(AgoraTokens.title15)
              .copyWith(color: colorScheme.onSurface),
        ),
        Wrap(
          spacing: AgoraTokens.s10,
          runSpacing: AgoraTokens.s10,
          children: <Widget>[
            _StarFilterMenu(storeId: storeId, star: starFilter),
            ReviewSortMenu(storeId: storeId, sort: sort),
          ],
        ),
      ],
    );
  }
}

/// "All stars ▾" — the breakdown bars' filter, as a control that states it.
///
/// The bars in the column already filter; this is the same
/// `reviewStarFilterProvider`, so the two can never disagree, and the menu's
/// label is where a reader sees the filter is on and how to take it off.
/// Star options are a numeral and a star glyph rather than "4 stars" — the
/// glyph needs no plural rules in either language.
class _StarFilterMenu extends ConsumerWidget {
  final String storeId;
  final int? star;

  /// The menu's "All stars" entry. `PopupMenuButton` cannot select null.
  static const int _all = 0;

  const _StarFilterMenu({required this.storeId, required this.star});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final active = star != null;
    // Redesign `.ma-select.is-active`: primary edge, tint and ink while a
    // filter is on; a control edge (outline) otherwise.
    final foreground = active ? colorScheme.primary : colorScheme.onSurface;

    return Semantics(
      label: active ? l10n.showingStarReviews(star!) : l10n.reviewsAllStars,
      child: PopupMenuButton<int>(
        initialValue: star ?? _all,
        tooltip: l10n.reviewsStarFilterTooltip,
        position: PopupMenuPosition.under,
        onSelected: (value) => ref
            .read(reviewStarFilterProvider(storeId).notifier)
            .state = value == _all ? null : value,
        itemBuilder: (context) => <PopupMenuEntry<int>>[
          PopupMenuItem<int>(
            value: _all,
            child: Text(
              l10n.reviewsAllStars,
              style: ref.localizedStyle(AgoraTokens.label13),
            ),
          ),
          for (var option = 5; option >= 1; option--)
            PopupMenuItem<int>(
              value: option,
              child: Semantics(
                label: l10n.showingStarReviews(option),
                child: ExcludeSemantics(
                  child: _StarLabel(
                    star: option,
                    color: colorScheme.onSurface,
                    style: AgoraTokens.label13,
                  ),
                ),
              ),
            ),
        ],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r12),
        ),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AgoraTokens.minTarget,
            maxWidth: _menuMaxWidth,
          ),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AgoraTokens.s10,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: active
                ? colorScheme.primaryContainer
                : colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AgoraTokens.r12),
            border: Border.all(
              color: active ? colorScheme.primary : colorScheme.outline,
              width: AgoraTokens.hairlineWidth,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: active
                    ? _StarLabel(
                        star: star!,
                        color: foreground,
                        style: AgoraTokens.label12,
                      )
                    : Text(
                        l10n.reviewsAllStars,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ref
                            .localizedStyle(AgoraTokens.label12)
                            .copyWith(color: foreground),
                      ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.expand_more_rounded,
                size: AgoraTokens.icon15,
                color: active ? colorScheme.primary : colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "4 ★" — a rating value, so Western digits in both languages.
class _StarLabel extends StatelessWidget {
  final int star;
  final Color color;
  final TextStyle style;

  const _StarLabel({
    required this.star,
    required this.color,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          latinInt(star),
          style: AgoraTokens.numerals(style).copyWith(color: color),
        ),
        const SizedBox(width: 4),
        Icon(Icons.star_rounded, size: AgoraTokens.icon15, color: color),
      ],
    );
  }
}

/// One review as a card: 2c's `ReviewItem` at 4g's measurements, with the rank
/// sentence beside the Helpful button because the width allows it.
class _ReviewCard extends StatelessWidget {
  final Review review;
  final String storeId;
  final bool showsHelpfulHint;

  const _ReviewCard({
    super.key,
    required this.review,
    required this.storeId,
    required this.showsHelpfulHint,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        // Redesign card: card surface, one 1px outlineVariant rule, flat.
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(
          color: colorScheme.outlineVariant,
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: ReviewItem(
        review: review,
        storeId: storeId,
        showsHelpfulHint: showsHelpfulHint,
        helpfulHintInline: true,
        avatarSize: AgoraTokens.avatar38,
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: _cardPadHorizontal,
          vertical: _cardPadVertical,
        ),
      ),
    );
  }
}
