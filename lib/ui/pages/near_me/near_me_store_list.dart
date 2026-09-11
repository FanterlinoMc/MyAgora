import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../explore/components/ranked_formatting.dart';
import '../explore/components/storefront.dart';
import 'near_me_data.dart';

/// The sheet under the map (spec 1e): stores by rank, each with its distance
/// and its opening hours.
///
/// Rows carry no fixed height. The 52px thumbnail is the only fixed box; the
/// text beside it lives in an `Expanded` and the trailing score in a box that
/// grows with the text scale, so the row cannot overflow at 424 or at 320 —
/// it gets taller, or it ellipsises.

/// The rows, as a sliver.
///
/// A sliver rather than a `ListView` so the sheet's handle and header can sit
/// in the *same* scrollable as the rows. `DraggableScrollableSheet` only
/// follows drags that reach the scrollable it handed its controller to, so a
/// handle in a separate box above the list would be an affordance that does
/// nothing when you pull it.
class NearMeStoreSliver extends StatelessWidget {
  final List<NearMeStore> stores;
  final String? selectedStoreId;

  /// The store whose pin is filled. Its row wears the same filled rank badge,
  /// so the sheet and the map are visibly talking about the same shop.
  final String? leaderStoreId;
  final ValueChanged<NearMeStore> onTapStore;

  const NearMeStoreSliver({
    super.key,
    required this.stores,
    required this.selectedStoreId,
    required this.leaderStoreId,
    required this.onTapStore,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final store = stores[index];
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // The rule belongs to the row below it rather than to a
              // separator builder, because a sliver list has none.
              if (index > 0)
                Divider(
                  height: AgoraTokens.hairlineWidth,
                  thickness: AgoraTokens.hairlineWidth,
                  color: AgoraTokens.hairlineOn(context),
                  indent: AgoraTokens.mobilePageInset,
                  endIndent: AgoraTokens.mobilePageInset,
                ),
              NearMeStoreRow(
                store: store,
                l10n: l10n,
                isSelected: store.id == selectedStoreId,
                isLeader: store.id == leaderStoreId,
                onTap: () => onTapStore(store),
              ),
            ],
          );
        },
        childCount: stores.length,
      ),
    );
  }
}

class NearMeStoreRow extends StatelessWidget {
  final NearMeStore store;
  final AppLocalizations l10n;
  final bool isSelected;
  final bool isLeader;
  final VoidCallback onTap;

  const NearMeStoreRow({
    super.key,
    required this.store,
    required this.l10n,
    required this.isSelected,
    required this.isLeader,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // The trailing score is the row's only fixed-width text box, so it is the
    // only thing that can crowd the name out. It grows with the user's text
    // scale instead of clipping — at 320 as at 424.
    final double scale = math.min(
      1.6,
      math.max(1.0, MediaQuery.textScalerOf(context).scale(14) / 14),
    );

    return Material(
      // Selection is a tint, not a ring: a border would change the row's
      // height and shuffle every row below it each time the shopper taps a pin.
      color: isSelected
          ? AgoraTokens.accent.withOpacity(0.12)
          : Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.mobilePageInset,
            AgoraTokens.listRowPadSheet,
            AgoraTokens.mobilePageInset,
            AgoraTokens.listRowPadSheet,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(AgoraTokens.r14),
                child: SizedBox(
                  width: AgoraTokens.logoTile52,
                  height: AgoraTokens.logoTile52,
                  child: StorefrontFrontage(
                    imageUrl: store.photoUrl,
                    category: store.category,
                    iconSize: AgoraTokens.icon21,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Details(
                  store: store,
                  isLeader: isLeader,
                  l10n: l10n,
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              SizedBox(
                width: 54 * scale,
                child: Text(
                  store.hasRating ? latinScore(store.averageRating) : '—',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  // Spec 1e: score 17/900. Western digits in both languages.
                  style: AgoraTokens.numerals(AgoraTokens.numeral17).copyWith(
                    color: store.hasRating
                        ? AgoraTokens.accentOn(context)
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Coffee · 350 m · Sat–Thu 9:00–22:00".
///
/// The place stands in for the distance when there is no location signal,
/// so the line always carries three useful facts rather than going short.
/// The hours segment is the owner's own string, verbatim — see
/// [NearMeStore.hoursLabel]. Shared with the desktop rail and floating card
/// (spec 4e), so the two compositions cannot describe a store differently.
String nearMeMetaLine(
  BuildContext context,
  AppLocalizations l10n,
  NearMeStore store,
) {
  final distanceKm = store.distanceKm;
  return <String>[
    if (store.primaryCategory.isNotEmpty) store.primaryCategory,
    if (distanceKm != null)
      l10n.rankedKmAway(localeDistance(context, distanceKm))
    else if (store.place.isNotEmpty)
      store.place,
    if (store.hoursLabel != null) store.hoursLabel!,
  ].join(' · ');
}

class _Details extends StatelessWidget {
  final NearMeStore store;
  final bool isLeader;
  final AppLocalizations l10n;

  const _Details({
    required this.store,
    required this.isLeader,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final meta = nearMeMetaLine(context, l10n, store);
    final atFullStrength = ratingIsAtFullStrength(store.reviewCount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Text(
                store.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AgoraTokens.localized(context, AgoraTokens.title15)
                    .copyWith(color: colorScheme.onSurface),
              ),
            ),
            // Unranked stores get no badge at all — not a blank one.
            if (store.rank != null) ...<Widget>[
              const SizedBox(width: 6),
              NearMeRankBadge(rank: store.rank!, isLeader: isLeader),
            ],
          ],
        ),
        if (meta.isNotEmpty) ...<Widget>[
          const SizedBox(height: 3),
          Text(
            meta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AgoraTokens.localized(context, AgoraTokens.label115)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
        // A 2.7 off seven reviews is a true 2.7; what seven reviews does not
        // buy is weight in the ranking, and this line says so rather than
        // letting the score imply more than it has earned.
        if (!atFullStrength) ...<Widget>[
          const SizedBox(height: 4),
          Text(
            store.reviewCount == 0
                ? l10n.noReviewsYet
                : '${l10n.rankedReviewCount(store.reviewCount, localeInt(context, store.reviewCount))} · ${l10n.rankedBuildingTrust}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AgoraTokens.localized(context, AgoraTokens.eyebrow95)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
      ],
    );
  }
}

/// The row's echo of the map pin: filled for the leader, outlined for
/// everyone else, at the same paddings and radii the pins are painted with.
/// Public so the desktop rail and floating card (spec 4e) wear the same plate.
class NearMeRankBadge extends StatelessWidget {
  final int rank;
  final bool isLeader;

  const NearMeRankBadge({
    super.key,
    required this.rank,
    required this.isLeader,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ConstrainedBox(
      // Bounded so an accessibility text scale cannot let the badge push the
      // store's name out of its own row.
      constraints: BoxConstraints(
        maxWidth: 72 *
            math.min(
              1.6,
              math.max(1.0, MediaQuery.textScalerOf(context).scale(14) / 14),
            ),
      ),
      child: Container(
        padding: EdgeInsetsDirectional.symmetric(
          horizontal: isLeader
              ? AgoraTokens.rankPinLeaderPadH
              : AgoraTokens.rankPinPadH,
          vertical: isLeader
              ? AgoraTokens.rankPinLeaderPadV
              : AgoraTokens.rankPinPadV,
        ),
        decoration: BoxDecoration(
          color: isLeader ? AgoraTokens.accent : colorScheme.surface,
          borderRadius:
              BorderRadius.circular(isLeader ? AgoraTokens.r10 : AgoraTokens.r9),
          border: isLeader
              ? null
              : Border.all(
                  color: AgoraTokens.hairlineOn(context),
                  width: AgoraTokens.hairlineWidth,
                ),
        ),
        child: Text(
          '#${latinInt(rank)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          // A rank plate does not mirror, and does not localise its digits.
          textDirection: TextDirection.ltr,
          style: AgoraTokens.numerals(AgoraTokens.numeral17).copyWith(
            fontSize: isLeader ? 13 : 12,
            color: isLeader ? AgoraTokens.onAccent : colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
