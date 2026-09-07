import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../helpers/localization_helper.dart';
import '../../../../providers/realtime_ranking_providers.dart';
import '../discover_providers.dart';
import '../monthly_movers_provider.dart';

/// Month-over-month rank movement for the selected category.
///
/// Empty is the common case, not the exception: there is no baseline until a
/// snapshot exists from a *previous* calendar month, so this renders its
/// explainer for the first month after launch, and for any category with too
/// few stores for movement to carry meaning.
///
/// It deliberately renders nothing at all when the category has no ranked
/// stores — the Top 10 above already shows an empty state in that case, and two
/// stacked empty states read as breakage rather than as a quiet, deliberate
/// surface.
class MonthlyMoversSection extends ConsumerWidget {
  const MonthlyMoversSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ref.watch(selectedDiscoverCategoryProvider);
    final moversAsync = ref.watch(monthlyMoversProvider(category));
    final rankingAsync = ref.watch(rankingStreamProvider(category));

    // No ranked stores => the Top 10 owns the empty state. Stay silent.
    final hasRankedStores = rankingAsync.maybeWhen(
      data: (stores) => stores.isNotEmpty,
      orElse: () => false,
    );
    if (!hasRankedStores) return const SizedBox.shrink();

    return moversAsync.when(
      loading: () => const _MonthlyMoversSkeleton(),
      // A read failure is indistinguishable to the user from "no movement
      // yet", and this is a secondary surface — show the same quiet explainer
      // rather than an error the user cannot act on.
      error: (_, __) => const _MonthlyMoversExplainer(),
      data: (movers) {
        if (movers.isEmpty) return const _MonthlyMoversExplainer();
        return _MonthlyMoversList(movers: movers);
      },
    );
  }
}

class _MonthlyMoversHeader extends ConsumerWidget {
  /// The subtitle promises "biggest rank changes since last month", which
  /// contradicts the explainer body when there is nothing to show. Suppressed
  /// in that state: keep the label, drop the promise.
  final bool showSubtitle;

  const _MonthlyMoversHeader({this.showSubtitle = true});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.swap_vert_rounded,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  ref.l((l) => l.monthlyMovers),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          if (showSubtitle) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              ref.l((l) => l.monthlyMoversSubtitle),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.65),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Quiet "warming up" state. Intentionally low-weight: it sets expectations
/// without competing with the stores the page exists to show.
class _MonthlyMoversExplainer extends ConsumerWidget {
  const _MonthlyMoversExplainer();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const _MonthlyMoversHeader(showSubtitle: false),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 0),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest
                  .withOpacity(theme.brightness == Brightness.dark ? 0.35 : 0.5),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(
                  Icons.hourglass_empty_rounded,
                  size: 18,
                  color: theme.colorScheme.onSurface.withOpacity(0.5),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    ref.l((l) => l.monthlyMoversEmpty),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                      height: 1.4,
                    ),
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

class _MonthlyMoversSkeleton extends StatelessWidget {
  const _MonthlyMoversSkeleton();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base = theme.colorScheme.surfaceContainerHighest
        .withOpacity(theme.brightness == Brightness.dark ? 0.35 : 0.5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const _MonthlyMoversHeader(),
        SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 0),
            itemCount: 3,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, __) => Container(
              width: 220,
              decoration: BoxDecoration(
                color: base,
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MonthlyMoversList extends StatelessWidget {
  final List<MonthlyMover> movers;

  const _MonthlyMoversList({required this.movers});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const _MonthlyMoversHeader(),
        SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 0),
            itemCount: movers.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) =>
                _MonthlyMoverCard(mover: movers[index]),
          ),
        ),
      ],
    );
  }
}

class _MonthlyMoverCard extends ConsumerWidget {
  final MonthlyMover mover;

  const _MonthlyMoverCard({required this.mover});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final climbing = mover.isClimbing;

    // Semantic up/down colours, darkened for light mode and lightened for dark
    // so the hue stays constant while contrast tracks the background. Intended
    // to meet the 4.5:1 body-text bar in PRODUCT.md; not yet measured against
    // the composited translucent card fill, so verify before relying on it.
    final moveColor = climbing
        ? (theme.brightness == Brightness.dark
            ? const Color(0xFF6EE7A8)
            : const Color(0xFF10693F))
        : (theme.brightness == Brightness.dark
            ? const Color(0xFFFF9B9B)
            : const Color(0xFFB3261E));

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      // Matches `_openStore` in top_ranks_section.dart / `_openStorefront` in
      // storefront.dart: stores open by profile, not by store id.
      // `/DetailPage` is the *product* detail route and is not correct here.
      onTap: () => _openStore(context, mover.profileId),
      child: Ink(
        width: 220,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest
              .withOpacity(theme.brightness == Brightness.dark ? 0.35 : 0.5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: <Widget>[
            _StorePhoto(url: mover.photoUrl),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    mover.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  // Deliberately no absolute rank here. This card's rank would
                  // come from SQL ROW_NUMBER (tie-break: store_id) while the
                  // Top 10 above ranks client-side (tie-break: reviewCount) —
                  // on equal scores the two can disagree, and the page would
                  // then show two different ranks for one store. Movement is
                  // this card's job; the Top 10 owns rank display.
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      // Vertical arrows carry the meaning and must not mirror
                      // under RTL, so they are plain Icons rather than
                      // directional ones.
                      Icon(
                        climbing
                            ? Icons.arrow_upward_rounded
                            : Icons.arrow_downward_rounded,
                        size: 14,
                        color: moveColor,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          climbing
                              ? ref.l((l) =>
                                  l.monthlyMoversClimbed(mover.delta.abs()))
                              : ref.l(
                                  (l) => l.monthlyMoversFell(mover.delta.abs())),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: moveColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void _openStore(BuildContext context, String profileId) {
  if (profileId.isEmpty) return;
  context.pushNamed(
    'profile_direct',
    pathParameters: <String, String>{'userId': profileId},
  );
}

class _StorePhoto extends StatelessWidget {
  final String? url;

  const _StorePhoto({required this.url});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fallback = Container(
      width: 48,
      height: 48,
      color: theme.colorScheme.primary.withOpacity(0.12),
      child: Icon(
        Icons.storefront_rounded,
        size: 22,
        color: theme.colorScheme.primary,
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: (url == null || url!.isEmpty)
          ? fallback
          : Image.network(
              url!,
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => fallback,
            ),
    );
  }
}
