// DIRECTION CONTRACT — "How a place is earned" (redesign earned.html)
//
// THESIS: the one home for the explanation. Everywhere else it is one link
//   (`openEarned`). Two modes in one page:
//   - general (`storeId == null`, route `/earned`): one lead line, five short
//     steps in one list, an illustration behind a disclosure, and what does
//     not count as chips;
//   - one business (`/store/:storeId/earned`): a header with its name and rank
//     pill, the score card (average, stars, counts, Write a review), and what
//     the score is made of, row by row, from
//     `RealtimeRankingService.calculateExplainability`.
// HONESTY: only what the formula does. The rating counts for more as reviews
//   add up (confidence saturates at about nine); recent reviews and helpful
//   votes add a little; nobody can pay. Review wording is never mentioned:
//   its weight is 0 (`RealtimeRankingService.sentimentWeight`), so the
//   sentiment term is not passed and not shown. The illustration is labelled
//   as one, and the per-business figures are this store's own terms computed
//   from its reviews, never caps presented as promises.
// SOURCED: the card reads the same `storeReviewsProvider` stream as 2c/4g, and
//   the rank pill the same `storeRankIndexProvider` row as `StoreRankChip`, so
//   the page cannot disagree with the board or the reviews page.
// OWN-WORLD: below 900 the page is clamped to the 424 mobile frame; from 900
//   up the general view is one capped column and the business view puts the
//   card in a fixed 396 column beside the terms.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Models/review.dart';
import '../../Widgets/adaptive_appbar.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/feed_providers.dart';
import '../../providers/review_providers.dart';
import '../../providers/supabase_auth_providers.dart';
import '../pages/explore/category_theme.dart';
import '../pages/explore/components/ranked_formatting.dart';
import '../pages/explore/components/storefront.dart' show openStorefront;
import 'realtime_ranking_service.dart';
import 'review_aggregates.dart';
import 'reviews_list.dart' show ReviewsListMessage;
import 'write_review_sheet.dart';

/// Opens "How a place is earned": the general explainer, or one business's
/// breakdown when [storeId] is given. Other teams' "How it earned its place"
/// links call this rather than spelling the paths themselves.
void openEarned(BuildContext context, {String? storeId}) {
  final id = storeId?.trim() ?? '';
  context.push(
    id.isEmpty ? '/earned' : '/store/${Uri.encodeComponent(id)}/earned',
  );
}

/// The general explainer column is capped at 48rem, the business view at
/// 72rem (earned.html `.ea` / `.ef`).
const double _generalMaxWidth = 768;
const double _businessMaxWidth = 1152;

/// The rating counts at full strength from this many reviews on
/// (`min(1, log10(n + 1))` reaches 1 at n = 9).
const int _fullStrengthReviews = 9;

class EarnedPage extends ConsumerWidget {
  /// Null: the general explainer. Otherwise the store whose breakdown to show.
  final String? storeId;

  const EarnedPage({super.key, this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final id = storeId?.trim() ?? '';

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AdaptiveAppBar(
        title: Text(l10n.earnedTitle),
        centerTitle: true,
        leading: IconButton(
          // `arrow_back_rounded` mirrors itself in RTL (matchTextDirection).
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: l10n.back,
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isDesktop = constraints.maxWidth >= AgoraTokens.webBreakpoint;
          final Widget content = id.isEmpty
              ? _GeneralView(isDesktop: isDesktop)
              : _BusinessView(storeId: id, isDesktop: isDesktop);
          final double maxWidth = isDesktop
              ? (id.isEmpty ? _generalMaxWidth : _businessMaxWidth)
              : AgoraTokens.mobileFrame.width;

          return Align(
            alignment: AlignmentDirectional.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: SingleChildScrollView(
                padding: EdgeInsetsDirectional.fromSTEB(
                  isDesktop
                      ? AgoraTokens.webContentInset
                      : AgoraTokens.mobilePageInset,
                  isDesktop ? AgoraTokens.s26 : AgoraTokens.s16,
                  isDesktop
                      ? AgoraTokens.webContentInset
                      : AgoraTokens.mobilePageInset,
                  AgoraTokens.s26 + MediaQuery.viewPaddingOf(context).bottom,
                ),
                child: content,
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Shared pieces ───────────────────────────────────────────────────────────

/// A flat redesign card: card surface, one 1px outlineVariant rule.
BoxDecoration _cardDecoration(BuildContext context, {double radius = 16}) {
  final scheme = Theme.of(context).colorScheme;
  return BoxDecoration(
    color: scheme.surfaceContainerLow,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: scheme.outlineVariant,
      width: AgoraTokens.hairlineWidth,
    ),
  );
}

/// A section heading (earned.html `.ea-sec__title` / `.ef-terms__title`).
class _SectionTitle extends ConsumerWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      header: true,
      child: Text(
        text,
        style: ref
            .localizedStyle(AgoraTokens.title20)
            .copyWith(color: Theme.of(context).colorScheme.onSurface),
      ),
    );
  }
}

/// A text link with a trailing chevron (`.ma-textlink`). The chevron mirrors
/// itself in RTL.
class _TextLink extends ConsumerWidget {
  final String label;
  final VoidCallback onTap;

  const _TextLink({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final primary = Theme.of(context).colorScheme.primary;
    return Semantics(
      link: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AgoraTokens.r8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: Text(
                  label,
                  style: ref.localizedStyle(AgoraTokens.label13).copyWith(
                        color: primary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded,
                  size: AgoraTokens.icon18, color: primary),
            ],
          ),
        ),
      ),
    );
  }
}

/// A rail and a fill (`.ma-bar`), growing from the start edge.
class _Meter extends StatelessWidget {
  final double fraction;
  final double height;

  const _Meter({required this.fraction, this.height = 12});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AgoraTokens.pill),
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AgoraTokens.pill),
          border: Border.all(
            color: scheme.outline,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: fraction.clamp(0.0, 1.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(AgoraTokens.pill),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Five stars against an average, half-filled mid-star, in the star role.
class _Stars extends StatelessWidget {
  final double average;
  final double size;

  const _Stars({required this.average, required this.size});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (var i = 0; i < 5; i++)
          Icon(
            average >= i + 1
                ? Icons.star_rounded
                : (average >= i + 0.5
                    ? Icons.star_half_rounded
                    : Icons.star_outline_rounded),
            size: size,
            color: average >= i + 0.5
                ? scheme.tertiary
                : scheme.outline.withOpacity(0.55),
          ),
      ],
    );
  }
}

// ── General ─────────────────────────────────────────────────────────────────

class _GeneralView extends ConsumerWidget {
  final bool isDesktop;

  const _GeneralView({required this.isDesktop});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final gap = isDesktop ? 32.0 : AgoraTokens.s26;

    // Step 2 carries "one five-star review can't buy the top spot"; step 3
    // needs no second line.
    final steps = <(String, String?)>[
      (l10n.earnedStep1Title, l10n.earnedStep1Body),
      (l10n.earnedStep2Title, l10n.earnedOneReview),
      (l10n.earnedStep3Title, null),
      (l10n.earnedStep4Title, l10n.earnedStep4Body),
      (l10n.earnedStep5Title, l10n.earnedStep5Body),
    ];

    final notCounted = <String>[
      l10n.earnedNotCountAds,
      l10n.earnedNotCountPayment,
      l10n.earnedNotCountPrice,
      l10n.earnedNotCountDistance,
      l10n.earnedNotCountOrders,
      l10n.earnedNotCountFollowers,
      l10n.earnedNotCountEngagement,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          l10n.earnedAnswer,
          style: ref.localizedStyle(AgoraTokens.title17).copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w500,
              ),
        ),
        SizedBox(height: gap),
        _SectionTitle(l10n.earnedStepsTitle),
        const SizedBox(height: AgoraTokens.s14),
        DecoratedBox(
          decoration: _cardDecoration(context),
          child: Column(
            children: <Widget>[
              for (var i = 0; i < steps.length; i++) ...<Widget>[
                if (i > 0)
                  Divider(
                    height: AgoraTokens.hairlineWidth,
                    thickness: AgoraTokens.hairlineWidth,
                    color: scheme.outlineVariant,
                  ),
                _StepRow(
                  number: i + 1,
                  title: steps[i].$1,
                  body: steps[i].$2,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AgoraTokens.s14),
        const _ExampleDisclosure(),
        SizedBox(height: gap),
        _SectionTitle(l10n.earnedNotCountTitle),
        const SizedBox(height: AgoraTokens.s14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final item in notCounted) _NotCountChip(label: item),
          ],
        ),
      ],
    );
  }
}

/// One step: a numbered disc, a bold title, one muted line under it.
class _StepRow extends ConsumerWidget {
  final int number;
  final String title;
  final String? body;

  const _StepRow({required this.number, required this.title, this.body});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Text(
              latinInt(number),
              style: AgoraTokens.numerals(AgoraTokens.title15)
                  .copyWith(color: scheme.onPrimaryContainer),
            ),
          ),
          const SizedBox(width: AgoraTokens.s16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: scheme.onSurface),
                ),
                if (body != null) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    body!,
                    style: ref
                        .localizedStyle(AgoraTokens.body135)
                        .copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "What doesn't count": a neutral chip with a cross.
class _NotCountChip extends ConsumerWidget {
  final String label;

  const _NotCountChip({required this.label});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.close_rounded,
              size: AgoraTokens.icon15, color: scheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: ref
                  .localizedStyle(AgoraTokens.label13)
                  .copyWith(color: scheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

/// "See an example": two businesses with the same five stars, one review and
/// many, and how much each rating counts. Closed by default. The weights are
/// the formula's own confidence for 1 and for 12 reviews, and the caption
/// says it is an illustration.
class _ExampleDisclosure extends StatefulWidget {
  const _ExampleDisclosure();

  @override
  State<_ExampleDisclosure> createState() => _ExampleDisclosureState();
}

class _ExampleDisclosureState extends State<_ExampleDisclosure> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            button: true,
            expanded: _open,
            child: InkWell(
              onTap: () => setState(() => _open = !_open),
              borderRadius: BorderRadius.circular(16),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(minHeight: AgoraTokens.primaryButtonMin),
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AgoraTokens.s16,
                    vertical: AgoraTokens.s10,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l10n.earnedSeeExample,
                          style: AgoraTokens.localized(
                                  context, AgoraTokens.title15)
                              .copyWith(color: scheme.primary),
                        ),
                      ),
                      AnimatedRotation(
                        turns: _open ? 0.5 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: Icon(Icons.expand_more_rounded,
                            color: scheme.primary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (_open)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AgoraTokens.s16,
                0,
                AgoraTokens.s16,
                AgoraTokens.s16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _ExampleBusiness(
                    name: l10n.earnedExampleA,
                    reviewsLabel: l10n.earnedExampleOneReview,
                    reviewDots: 1,
                    weight: RealtimeRankingService.calculateExplainability(
                      averageRating: 5,
                      reviewCount: 1,
                      helpfulCount: 0,
                      reviewsLast30Days: 0,
                    )['confidence'] as double,
                    verdict: l10n.earnedExampleLess,
                  ),
                  const SizedBox(height: AgoraTokens.s14),
                  _ExampleBusiness(
                    name: l10n.earnedExampleB,
                    reviewsLabel: l10n.earnedExampleManyReviews,
                    reviewDots: 12,
                    weight: RealtimeRankingService.calculateExplainability(
                      averageRating: 5,
                      reviewCount: 12,
                      helpfulCount: 0,
                      reviewsLast30Days: 0,
                    )['confidence'] as double,
                    verdict: l10n.earnedExampleMore,
                  ),
                  const SizedBox(height: AgoraTokens.s14),
                  Text(
                    l10n.earnedExampleCaption,
                    style: AgoraTokens.localized(context, AgoraTokens.label13)
                        .copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ExampleBusiness extends StatelessWidget {
  final String name;
  final String reviewsLabel;
  final int reviewDots;
  final double weight;
  final String verdict;

  const _ExampleBusiness({
    required this.name,
    required this.reviewsLabel,
    required this.reviewDots,
    required this.weight,
    required this.verdict,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final muted = AgoraTokens.localized(context, AgoraTokens.label12)
        .copyWith(color: scheme.onSurfaceVariant);

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: AgoraTokens.s10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                name,
                style: AgoraTokens.localized(context, AgoraTokens.title15)
                    .copyWith(color: scheme.onSurface),
              ),
              Semantics(
                label: l10n.earnedExampleSameRating,
                child: const ExcludeSemantics(
                  child: _Stars(average: 5, size: AgoraTokens.icon17),
                ),
              ),
            ],
          ),
          const SizedBox(height: AgoraTokens.s10),
          Text('${l10n.earnedExampleReviews}: $reviewsLabel', style: muted),
          const SizedBox(height: 4),
          ExcludeSemantics(
            child: Wrap(
              spacing: 5,
              runSpacing: 5,
              children: <Widget>[
                for (var i = 0; i < reviewDots; i++)
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AgoraTokens.s10),
          Text(l10n.earnedForWeight, style: muted),
          const SizedBox(height: 4),
          ExcludeSemantics(child: _Meter(fraction: weight, height: 14)),
          const SizedBox(height: 6),
          Text(
            verdict,
            style: AgoraTokens.localized(context, AgoraTokens.label13).copyWith(
              color: scheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ── One business ────────────────────────────────────────────────────────────

class _BusinessView extends ConsumerWidget {
  final String storeId;
  final bool isDesktop;

  const _BusinessView({required this.storeId, required this.isDesktop});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final store = ref.watch(selectedStoreStream(storeId)).valueOrNull;
    final rank = ref.watch(
      storeRankIndexProvider.select((async) => async.value?[storeId]),
    );
    final reviewsAsync = ref.watch(storeReviewsProvider(storeId));
    final name = (store?.businessName ?? '').trim();

    // False only for this store's owner, as on 2c/4g: the
    // `reviews_reject_self` trigger refuses them and nobody else.
    final userId = ref.watch(currentUserIdProvider)?.trim();
    final ownerId = store?.ownerId.trim() ?? '';
    final canWrite = userId == null ||
        userId.isEmpty ||
        ownerId.isEmpty ||
        ownerId != userId;

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            name.isEmpty ? l10n.earnedTitle : l10n.earnedForTitle(name),
            style: ref
                .localizedStyle(isDesktop
                    ? AgoraTokens.displayWeb28
                    : AgoraTokens.displayMobile24)
                .copyWith(color: scheme.onSurface),
          ),
        ),
        const SizedBox(height: AgoraTokens.s10),
        Wrap(
          spacing: AgoraTokens.s16,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            if (rank != null && (rank.category ?? '').trim().isNotEmpty)
              _RankPill(
                label: l10n.earnedRankIn(
                  rank.rank,
                  localizedCategoryTitle(l10n, rank.category),
                ),
              ),
            if (name.isNotEmpty && store != null)
              _TextLink(
                label: l10n.earnedOpenBusiness(name),
                onTap: () => openStorefront(context, store.ownerId),
              ),
          ],
        ),
      ],
    );

    return reviewsAsync.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          header,
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AgoraTokens.s26 * 2),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      ),
      error: (error, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          header,
          ReviewsListMessage(
            message: '${l10n.errorPrefix}$error',
            onRetry: () => ref.invalidate(storeReviewsProvider(storeId)),
          ),
        ],
      ),
      data: (reviews) {
        final aggregates = computeReviewAggregates(reviews);
        final card = _ScoreCard(
          storeName: name,
          aggregates: aggregates,
          canWrite: canWrite,
          onWrite: () => WriteReviewSheet.show(context, storeId: storeId),
          isDesktop: isDesktop,
        );
        final terms = _Terms(
          storeId: storeId,
          reviews: reviews,
          aggregates: aggregates,
        );

        final body = isDesktop
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(width: AgoraTokens.webSideColumn396, child: card),
                  const SizedBox(width: 32),
                  Expanded(child: terms),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  card,
                  const SizedBox(height: AgoraTokens.s26),
                  terms,
                ],
              );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            header,
            const SizedBox(height: AgoraTokens.s26),
            body,
          ],
        );
      },
    );
  }
}

/// `#3 in Fashion` (`.ma-pill--rank`): primary on its tint, never a fill.
class _RankPill extends ConsumerWidget {
  final String label;

  const _RankPill({required this.label});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 12,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
      ),
      child: Text(
        label,
        style: ref.localizedStyle(AgoraTokens.label13).copyWith(
              color: scheme.onPrimaryContainer,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

/// The score card: name, average, stars, review count, last 30 days, the
/// freshness line, and the page's one filled primary ("Write a review").
class _ScoreCard extends ConsumerWidget {
  final String storeName;
  final ReviewAggregates aggregates;
  final bool canWrite;
  final VoidCallback onWrite;
  final bool isDesktop;

  const _ScoreCard({
    required this.storeName,
    required this.aggregates,
    required this.canWrite,
    required this.onWrite,
    required this.isDesktop,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final muted = ref
        .localizedStyle(AgoraTokens.label13)
        .copyWith(color: scheme.onSurfaceVariant);

    final children = <Widget>[
      if (storeName.isNotEmpty) ...<Widget>[
        Text(
          storeName,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: ref
              .localizedStyle(AgoraTokens.title17)
              .copyWith(color: scheme.onSurface),
        ),
        const SizedBox(height: AgoraTokens.s14),
      ],
      if (aggregates.count == 0) ...<Widget>[
        Icon(Icons.star_outline_rounded,
            size: AgoraTokens.icon24, color: scheme.onSurfaceVariant),
        const SizedBox(height: AgoraTokens.s10),
        Text(
          l10n.noReviewsYet,
          style: ref
              .localizedStyle(AgoraTokens.title15)
              .copyWith(color: scheme.onSurface),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.reviewsBeTheFirst,
          style: ref
              .localizedStyle(AgoraTokens.body135)
              .copyWith(color: scheme.onSurfaceVariant),
        ),
      ] else ...<Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Text(
              latinScore(aggregates.average),
              textDirection: TextDirection.ltr,
              style: AgoraTokens.numerals(
                      isDesktop ? AgoraTokens.numeral52 : AgoraTokens.numeral44)
                  .copyWith(color: scheme.onSurface, letterSpacing: -1),
            ),
            const SizedBox(width: AgoraTokens.s16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _Stars(
                    average: aggregates.average,
                    size: isDesktop ? AgoraTokens.icon22 : AgoraTokens.icon19,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.rankedReviewCount(
                      aggregates.count,
                      localeInt(context, aggregates.count),
                    ),
                    style: ref
                        .localizedStyle(AgoraTokens.title14)
                        .copyWith(color: scheme.onSurface),
                  ),
                  if (aggregates.last30Days > 0) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      l10n.reviewsInLastThirtyDays(
                        localeInt(context, aggregates.last30Days),
                      ),
                      style: muted,
                    ),
                  ],
                  if (aggregates.earnsFreshnessBonus) ...<Widget>[
                    const SizedBox(height: 2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        // Points at the consequence; mirrors itself in RTL.
                        Icon(Icons.arrow_forward_rounded,
                            size: AgoraTokens.icon13, color: scheme.secondary),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            l10n.reviewsFreshnessBonusEarned,
                            style: ref
                                .localizedStyle(AgoraTokens.label12)
                                .copyWith(
                                  color: scheme.secondary,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
      if (canWrite) ...<Widget>[
        const SizedBox(height: AgoraTokens.s18),
        SizedBox(
          height: AgoraTokens.primaryButtonMin,
          child: FilledButton.icon(
            onPressed: onWrite,
            icon: const Icon(Icons.rate_review_outlined,
                size: AgoraTokens.icon17),
            label: Text(
              l10n.writeReview,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref.localizedStyle(AgoraTokens.title15),
            ),
            style: FilledButton.styleFrom(
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AgoraTokens.r12),
              ),
            ),
          ),
        ),
      ],
    ];

    return Container(
      padding: EdgeInsetsDirectional.all(
          isDesktop ? AgoraTokens.s26 : AgoraTokens.s22),
      decoration: _cardDecoration(context, radius: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

/// "What the score is made of": how much the rating counts, the recent
/// reviews term and the helpful votes term, each this store's own value from
/// `calculateExplainability`. The wording term is not passed (weight 0) and
/// not shown.
class _Terms extends ConsumerWidget {
  final String storeId;
  final List<Review> reviews;
  final ReviewAggregates aggregates;

  const _Terms({
    required this.storeId,
    required this.reviews,
    required this.aggregates,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;

    final links = Wrap(
      spacing: AgoraTokens.s22,
      runSpacing: 4,
      children: <Widget>[
        if (aggregates.count > 0)
          _TextLink(
            label: l10n.earnedReadReviews,
            onTap: () => context.push(
              '/store/${Uri.encodeComponent(storeId)}/reviews',
            ),
          ),
        _TextLink(
          label: l10n.earnedGeneralLink,
          onTap: () => openEarned(context),
        ),
      ],
    );

    if (aggregates.count == 0) return links;

    final terms = RealtimeRankingService.calculateExplainability(
      averageRating: aggregates.average,
      reviewCount: aggregates.count,
      helpfulCount: aggregates.helpfulVotes,
      reviewsLast30Days: aggregates.last30Days,
    );
    final confidence = (terms['confidence'] as double).clamp(0.0, 1.0);
    final full = aggregates.count >= _fullStrengthReviews || confidence >= 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _SectionTitle(l10n.earnedMadeOf),
        const SizedBox(height: AgoraTokens.s14),
        _TermCard(
          title: l10n.earnedForWeight,
          trailing: Text(
            full ? l10n.earnedFull : l10n.earnedBuilding,
            textAlign: TextAlign.end,
            style: ref
                .localizedStyle(AgoraTokens.label13)
                .copyWith(color: scheme.onSurfaceVariant),
          ),
          children: <Widget>[
            Semantics(
              label: l10n.earnedForWeight,
              value: full ? l10n.earnedFull : l10n.earnedBuilding,
              child: ExcludeSemantics(child: _Meter(fraction: confidence)),
            ),
            const SizedBox(height: 6),
            ExcludeSemantics(
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.earnedScaleFew,
                      style: ref
                          .localizedStyle(AgoraTokens.label12)
                          .copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                  Text(
                    l10n.earnedScaleMany,
                    style: ref
                        .localizedStyle(AgoraTokens.label12)
                        .copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AgoraTokens.s10),
            _Note(l10n.earnedOneReview),
            if (!full) ...<Widget>[
              const SizedBox(height: AgoraTokens.s10),
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AgoraTokens.s16,
                  vertical: AgoraTokens.s10,
                ),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(AgoraTokens.r12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.earnedFewTitle,
                      style: ref.localizedStyle(AgoraTokens.title14).copyWith(
                            color: scheme.onSecondaryContainer,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.earnedFewBody,
                      style: ref.localizedStyle(AgoraTokens.body135).copyWith(
                            color: scheme.onSecondaryContainer,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AgoraTokens.s10),
        _TermCard(
          title: l10n.earnedForRecent,
          trailing: _TermValue(
            value: terms['freshnessBoost'] as double,
            label: l10n.earnedActivityBonus,
          ),
          children: <Widget>[_Note(l10n.earnedRecentNote)],
        ),
        const SizedBox(height: AgoraTokens.s10),
        _TermCard(
          title: l10n.earnedForHelpful,
          trailing: _TermValue(
            value: terms['helpfulnessBoost'] as double,
            label: l10n.earnedHelpfulBonus,
          ),
          children: <Widget>[_Note(l10n.earnedHelpfulNote)],
        ),
        const SizedBox(height: AgoraTokens.s18),
        Text(
          l10n.earnedStep4Title,
          style: ref
              .localizedStyle(AgoraTokens.title15)
              .copyWith(color: scheme.onSurface),
        ),
        const SizedBox(height: AgoraTokens.s10),
        links,
      ],
    );
  }
}

class _TermCard extends ConsumerWidget {
  final String title;
  final Widget trailing;
  final List<Widget> children;

  const _TermCard({
    required this.title,
    required this.trailing,
    required this.children,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s16),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Expanded(
                child: Text(
                  title,
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: scheme.onSurface),
                ),
              ),
              const SizedBox(width: AgoraTokens.s16),
              Flexible(child: trailing),
            ],
          ),
          const SizedBox(height: AgoraTokens.s10),
          ...children,
        ],
      ),
    );
  }
}

/// This store's own term, `+0.11`, with what it is ("activity bonus").
/// Western digits, isolated left-to-right.
class _TermValue extends ConsumerWidget {
  final double value;
  final String label;

  const _TermValue({required this.value, required this.label});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final shown = math.max(0.0, value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          '+${shown.toStringAsFixed(2)}',
          textDirection: TextDirection.ltr,
          style: AgoraTokens.numerals(AgoraTokens.title17).copyWith(
            color: shown > 0 ? scheme.secondary : scheme.onSurfaceVariant,
          ),
        ),
        Text(
          label,
          textAlign: TextAlign.end,
          style: ref
              .localizedStyle(AgoraTokens.label12)
              .copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _Note extends ConsumerWidget {
  final String text;

  const _Note(this.text);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Text(
      text,
      style: ref
          .localizedStyle(AgoraTokens.body135)
          .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    );
  }
}
