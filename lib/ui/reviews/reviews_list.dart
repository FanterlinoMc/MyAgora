// DIRECTION CONTRACT — the review list (spec 2c)
//
// THESIS: The list is the evidence under the card above it. It opens on Most
//   helpful because that is what the spec draws, and because the default it
//   replaced — highest-rated first — buried every negative review under the
//   fives. Spec 4g is explicit about why that matters: "Mixed and negative
//   reviews stay in place: the ranking is only trustworthy if the downside is
//   visible."
// OWN-WORLD: no navy signage here. A store's reviews are a page inside the
//   app's chrome, so the surface is theme-driven and reads in both themes.
// HONESTY: the top-3 ranking table that used to sit between the card and the
//   list is gone. Spec 2c has no ranking table, and a board of three rival
//   stores in the middle of one store's reviews answered a question nobody on
//   this screen asked.
// HONESTY: tapping a breakdown bar filters, and the filter says so and can be
//   cleared. A filter that leaves no trace is how a reader concludes a store
//   has four reviews.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Models/review.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/review_providers.dart';
import 'review_item.dart';
import 'store_reviews_overview.dart';

/// The sort orders this screen offers, in menu order.
///
/// "Best" (highest rating first) is deliberately absent — see the contract
/// above. `lowest` earns its place for the opposite reason: it is the fastest
/// way to read the downside, and the spec wants the downside readable.
const List<String> kReviewSorts = <String>['helpful', 'newest', 'lowest'];

/// The widest the sort control may grow. At 320 that still leaves 89 for the
/// eyebrow beside it, and it is what stops a raised text scale from turning a
/// two-word label into a RenderFlex overflow.
const double _sortMenuMaxWidth = 150;

class ReviewsListPage extends ConsumerWidget {
  final String storeId;

  /// Shown at the top of the overview card. Null while the store lookup is
  /// still open; the card leads with the score either way.
  final String? storeName;

  /// Room left at the bottom for the CTA dock floating over this list, so the
  /// last review can be scrolled clear of it.
  final double bottomPadding;

  const ReviewsListPage({
    super.key,
    required this.storeId,
    this.storeName,
    this.bottomPadding = 0,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final reviewsAsync = ref.watch(storeReviewsProvider(storeId));

    return reviewsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => ReviewsListMessage(
        message: '${l10n.errorPrefix}$error',
        onRetry: () => ref.invalidate(storeReviewsProvider(storeId)),
      ),
      data: (reviews) => _Loaded(
        storeId: storeId,
        storeName: storeName,
        reviews: reviews,
        bottomPadding: bottomPadding,
      ),
    );
  }
}

class _Loaded extends ConsumerWidget {
  final String storeId;
  final String? storeName;
  final List<Review> reviews;
  final double bottomPadding;

  const _Loaded({
    required this.storeId,
    required this.storeName,
    required this.reviews,
    required this.bottomPadding,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sort = ref.watch(reviewSortProvider(storeId));
    final starFilter = ref.watch(reviewStarFilterProvider(storeId));

    // Derived from the whole set, never from the filtered view: the card
    // explains the store's score, and a score computed from the four 1-star
    // reviews a reader happens to be looking at would be a different number
    // wearing the same label.
    final aggregates = computeReviewAggregates(reviews);
    final visible = sortReviews(filterReviewsByStar(reviews, starFilter), sort);

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: StoreReviewsOverview(
            aggregates: aggregates,
            storeName: storeName,
            activeStar: starFilter,
            onBarTap: aggregates.count == 0
                ? null
                : (star) => _toggleStarFilter(ref, star),
          ),
        ),
        if (aggregates.count > 0)
          SliverToBoxAdapter(
            child: _SortBar(
              storeId: storeId,
              sort: sort,
              starFilter: starFilter,
            ),
          ),
        if (aggregates.count == 0)
          const SliverToBoxAdapter(child: SizedBox.shrink())
        else if (visible.isEmpty)
          SliverToBoxAdapter(
            child: ReviewsEmptyFilterState(storeId: storeId, star: starFilter),
          )
        else
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final isFirst = index == 0;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (!isFirst)
                      Divider(
                        height: AgoraTokens.hairlineWidth,
                        thickness: AgoraTokens.hairlineWidth,
                        indent: AgoraTokens.mobilePageInset,
                        endIndent: AgoraTokens.mobilePageInset,
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ReviewItem(
                      // Keyed by review, not by position. `ReviewItem` holds
                      // state — whether the body is expanded, and any reaction
                      // still in flight — and re-sorting reuses elements by
                      // index, so without this a pending "helpful" would
                      // repaint itself onto whichever review slid into that
                      // slot.
                      key: ValueKey<String>(visible[index].id),
                      review: visible[index],
                      storeId: storeId,
                      // The rank sentence explains the control once, on the
                      // first row, exactly as 4g draws it — and only when the
                      // helpful term is actually live for this store. Before
                      // `20260910_wire_review_helpful.sql` it is zero
                      // everywhere, and "helpful votes lift this store's
                      // rank" would be the claim MARKETING_BRIEF §3 forbids.
                      showsHelpfulHint: isFirst && aggregates.earnsHelpfulBonus,
                    ),
                  ],
                );
              },
              childCount: visible.length,
            ),
          ),
        SliverToBoxAdapter(child: SizedBox(height: bottomPadding)),
      ],
    );
  }

  void _toggleStarFilter(WidgetRef ref, int star) {
    final notifier = ref.read(reviewStarFilterProvider(storeId).notifier);
    notifier.state = notifier.state == star ? null : star;
  }
}

/// The reviews giving exactly [star], or all of them when [star] is null.
List<Review> filterReviewsByStar(List<Review> reviews, int? star) {
  if (star == null) return reviews;
  return reviews.where((r) => r.rating == star).toList();
}

/// [reviews] in one of the [kReviewSorts] orders. Shared by 2c and 4g so the
/// two compositions cannot disagree about what "Most helpful" means.
///
/// Note that `helpfulCount` reads `reviews.likes_count`, which is zero on
/// every row until `20260910_wire_review_helpful.sql` is applied — so until
/// then every 'helpful' comparison ties and this order falls through to its
/// recency tiebreak.
List<Review> sortReviews(List<Review> reviews, String sort) {
  final sorted = List<Review>.of(reviews);
  switch (sort) {
    case 'newest':
      sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      break;
    case 'lowest':
      // Ties break on recency, so the lowest-rated view is not also frozen in
      // whatever order the rows arrived.
      sorted.sort((a, b) {
        final byRating = a.rating.compareTo(b.rating);
        return byRating != 0 ? byRating : b.createdAt.compareTo(a.createdAt);
      });
      break;
    case 'helpful':
    default:
      sorted.sort((a, b) {
        final byHelpful = b.helpfulCount.compareTo(a.helpfulCount);
        return byHelpful != 0 ? byHelpful : b.createdAt.compareTo(a.createdAt);
      });
      break;
  }
  return sorted;
}

/// "MOST HELPFUL · Newest ▾" — what the list is showing, and the control that
/// changes it.
///
/// The left side is an eyebrow stating the current view; the right side is the
/// one control that changes it. The spec draws two words here and they are not
/// two competing sorts: one is the state, one is the way to change it.
class _SortBar extends ConsumerWidget {
  final String storeId;
  final String sort;
  final int? starFilter;

  const _SortBar({
    required this.storeId,
    required this.sort,
    required this.starFilter,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        0,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: starFilter == null
                ? Text(
                    reviewSortLabel(l10n, sort).toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref.localizedStyle(AgoraTokens.eyebrow10).copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                  )
                : _FilterPill(
                    label: l10n.showingStarReviews(starFilter!),
                    onClear: () => ref
                        .read(reviewStarFilterProvider(storeId).notifier)
                        .state = null,
                  ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          ReviewSortMenu(storeId: storeId, sort: sort),
        ],
      ),
    );
  }
}

String reviewSortLabel(AppLocalizations l10n, String sort) {
  switch (sort) {
    case 'newest':
      return l10n.newest;
    case 'lowest':
      return l10n.reviewsSortLowestRated;
    case 'helpful':
    default:
      return l10n.reviewsSortMostHelpful;
  }
}

/// The sort control. The chevron is a disclosure glyph on a vertical axis, so
/// it does not mirror; the menu itself opens from the trailing edge in both
/// directions because it is anchored to a directional widget.
class ReviewSortMenu extends ConsumerWidget {
  final String storeId;
  final String sort;

  const ReviewSortMenu({super.key, required this.storeId, required this.sort});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return PopupMenuButton<String>(
      initialValue: sort,
      tooltip: l10n.reviewsSortTooltip,
      position: PopupMenuPosition.under,
      onSelected: (value) =>
          ref.read(reviewSortProvider(storeId).notifier).state = value,
      itemBuilder: (context) => <PopupMenuEntry<String>>[
        for (final option in kReviewSorts)
          PopupMenuItem<String>(
            value: option,
            child: Text(
              reviewSortLabel(l10n, option),
              style: ref.localizedStyle(AgoraTokens.label13),
            ),
          ),
      ],
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
      ),
      child: Container(
        constraints: const BoxConstraints(
          minHeight: AgoraTokens.minTarget,
          // Capped, because this sits *beside* an `Expanded` and RenderFlex
          // lays inflexible children out against an unbounded main axis: an
          // uncapped label at a raised text scale would push past the row's
          // width and overflow rather than ellipsize.
          maxWidth: _sortMenuMaxWidth,
        ),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AgoraTokens.s10,
          vertical: 6,
        ),
        // Redesign `.ma-select`: a control on the card surface with a
        // control edge (outline), r12.
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AgoraTokens.r12),
          border: Border.all(
            color: theme.colorScheme.outline,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: Text(
                reviewSortLabel(l10n, sort),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref.localizedStyle(AgoraTokens.label12).copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.expand_more_rounded,
              size: AgoraTokens.icon15,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

/// What the list is filtered to, and the way out of it.
class _FilterPill extends ConsumerWidget {
  final String label;
  final VoidCallback onClear;

  const _FilterPill({required this.label, required this.onClear});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Redesign `.rv-pill`: primary ink on the primary tint.
    final scheme = Theme.of(context).colorScheme;
    final accent = scheme.primary;

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Material(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onClear,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AgoraTokens.s10,
                vertical: 6,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.label12)
                          .copyWith(color: accent),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.close_rounded,
                      size: AgoraTokens.icon13, color: accent),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A star filter that matches nothing. The store has reviews — just not these.
class ReviewsEmptyFilterState extends ConsumerWidget {
  final String storeId;
  final int? star;

  const ReviewsEmptyFilterState({
    super.key,
    required this.storeId,
    required this.star,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s26,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s26,
      ),
      child: Column(
        children: <Widget>[
          Text(
            l10n.noReviewsFound,
            textAlign: TextAlign.center,
            style: ref.localizedStyle(AgoraTokens.title15).copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
          ),
          if (star != null) ...<Widget>[
            const SizedBox(height: AgoraTokens.s10),
            TextButton(
              onPressed: () => ref
                  .read(reviewStarFilterProvider(storeId).notifier)
                  .state = null,
              child: Text(
                l10n.clearStarFilter(star!),
                style: ref.localizedStyle(AgoraTokens.label13).copyWith(
                      color: AgoraTokens.accentOn(context),
                    ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The list could not be loaded. One state, with a way to try again.
class ReviewsListMessage extends ConsumerWidget {
  final String message;
  final VoidCallback onRetry;

  const ReviewsListMessage({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              message,
              textAlign: TextAlign.center,
              style: ref.localizedStyle(AgoraTokens.body135).copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: AgoraTokens.s14),
            TextButton(
              onPressed: onRetry,
              child: Text(
                l10n.retry,
                style: ref.localizedStyle(AgoraTokens.label13).copyWith(
                      color: AgoraTokens.accentOn(context),
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
