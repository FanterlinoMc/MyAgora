// The trust signal — spec 1d, "the store's live rank sits directly beneath the
// price".
//
// THESIS: A shopper deciding whether to buy is really deciding whether to trust
//   the seller. The store's standing is therefore not a footer credit; it is the
//   line under the price, in the same eye movement as the number being asked
//   for.
// OWN-WORLD: Since the 2026-11-22 redesign the store card is a flat themed
//   card (the card fill, a 1px `outlineVariant` border, no shadow) rather than
//   a navy sign: the redesign keeps dark surfaces for photographs only. Its
//   rank is the rank pill (plum on the plum tint), as on 4b's card. The stat
//   tiles below are the same inset tiles as 2b's.
// HONESTY: There is no "#—". A store with no ranking row gets no rank line; a
//   shopper with no location signal gets the store's city, not an invented
//   distance; and a store with no reviews gets an em dash, not a zero dressed
//   up as a score.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Models/product.dart';
import '../../../../Models/store.dart';
import '../../../../Widgets/design_tokens.dart';
import '../../../../config/app_config.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../pages/StoerViews/components/store_profile_data.dart';
import '../../../pages/explore/category_theme.dart' show localizedCategoryTitle;
import '../../../pages/explore/components/storefront.dart';

/// Spec 1d: "Store card pad 14 r16 · avatar 46 r13".
const double _cardPad = AgoraTokens.s14;

/// Spec 1d: "tiles r11". The gap is the page rhythm's smallest step.
const double _tileGap = AgoraTokens.s10;

/// Avatar · store name · where that store stands, on one tappable navy card.
class ProductStoreStanding extends ConsumerWidget {
  final ProductModel product;
  final StoreModel? store;
  final VoidCallback onTap;

  /// Spec 1d pads the card 14; spec 4a pads it 16.
  final double padding;

  const ProductStoreStanding({
    super.key,
    required this.product,
    required this.store,
    required this.onTap,
    this.padding = _cardPad,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    return Semantics(
      button: true,
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r16),
          side: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsetsDirectional.all(padding),
            child: Row(
              children: <Widget>[
                _StoreAvatar(product: product, store: store),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        _storeName(l10n),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ref
                            .localizedStyle(AgoraTokens.title15)
                            .copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                      const SizedBox(height: 4),
                      _StandingLine(storeId: product.storeId, store: store),
                    ],
                  ),
                ),
                const SizedBox(width: AgoraTokens.s10),
                // Declared `matchTextDirection: true`, so it points the way the
                // reader is going in both languages.
                Icon(
                  Icons.arrow_forward_rounded,
                  size: AgoraTokens.icon17,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _storeName(AppLocalizations l10n) {
    final fromStore = store?.businessName.trim() ?? '';
    if (fromStore.isNotEmpty) return fromStore;
    final fromProduct = product.storeName?.trim() ?? '';
    if (fromProduct.isNotEmpty) return fromProduct;
    return l10n.storeUnavailable;
  }
}

/// "#3 · in Fashion, live", or an invitation when the store is not ranked.
class _StandingLine extends ConsumerWidget {
  final String storeId;
  final StoreModel? store;

  const _StandingLine({required this.storeId, required this.store});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final category = store == null ? '' : storePrimaryCategory(store!);

    final standing = ref.watch(
      storeRankStandingProvider((storeId: storeId, category: category)),
    );
    final resolved = standing.valueOrNull;

    if (resolved == null) {
      // Loading and unranked read the same here on purpose: the alternative is
      // a skeleton that flashes for one frame on a line two words long. What
      // the card must never do is print "#—".
      return Text(
        l10n.visitStore,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ref
            .localizedStyle(AgoraTokens.label115)
            .copyWith(color: colorScheme.onSurfaceVariant),
      );
    }

    // Movement is asked of the board the rank actually came from, not of the
    // store's raw category — the reasoning `store_stat_tiles.dart` sets out.
    // It is month-over-month, from a captured snapshot, which is why the label
    // beside it does not say "today" as the spec's caption does: no daily
    // snapshot exists to back that word.
    //
    // Behind `AppConfig.showMonthlyRankMovement` (off, founder decision M-15):
    // off means no watch and delta 0 — no badge, nothing spoken.
    final delta = !AppConfig.showMonthlyRankMovement
        ? 0
        : ref
                .watch(storeMonthlyMovementProvider((
                  storeId: storeId,
                  category: resolved.category ?? 'All',
                )))
                .valueOrNull ??
            0;

    // The category is localised for display only; the provider keys above
    // keep the stored spelling. Same as 2b's tiles and 4b's card.
    final board = resolved.category == null
        ? l10n.storeRankedOverallLive
        : l10n.storeRankedInLive(
            localizedCategoryTitle(l10n, resolved.category!),
          );
    final spokenMovement = delta == 0
        ? ''
        : ' ${l10n.storeMovedThisMonth(delta, localeInt(context, delta.abs()))}';

    return Semantics(
      label: '${l10n.storeRankEyebrow} ${resolved.rank}, $board.$spokenMovement',
      excludeSemantics: true,
      child: Row(
        children: <Widget>[
          // A 900-weight plate cannot grow with the user's text scale inside a
          // 46-high card row, so it takes the same exemption screen 1a's rank
          // plate and 2b's stat tiles take.
          MediaQuery.withNoTextScaling(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                // The rank pill (`.ma-pill--rank`): plum on the plum tint.
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 8,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AgoraTokens.pill),
                  ),
                  child: Text(
                    '#${latinInt(resolved.rank)}',
                    // A rank is written left-to-right in both languages:
                    // "#3", never "3#".
                    textDirection: TextDirection.ltr,
                    maxLines: 1,
                    style: AgoraTokens.numerals(AgoraTokens.numeral17)
                        .copyWith(color: colorScheme.primary),
                  ),
                ),
                if (delta != 0) ...<Widget>[
                  const SizedBox(width: 5),
                  _MovementBadge(delta: delta),
                ],
              ],
            ),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              board,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.label115)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// Month-over-month movement. Vertical arrows carry no reading direction, so
/// they do not mirror in Arabic.
class _MovementBadge extends StatelessWidget {
  final int delta;

  const _MovementBadge({required this.delta});

  @override
  Widget build(BuildContext context) {
    final climbed = delta > 0;
    // Success / danger roles; the movement constants are dark-page values.
    final scheme = Theme.of(context).colorScheme;
    final color = climbed ? scheme.secondary : scheme.error;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(
          climbed ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
          size: AgoraTokens.icon13,
          color: color,
        ),
        const SizedBox(width: 1),
        Text(
          latinInt(delta.abs()),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          style: AgoraTokens.numerals(AgoraTokens.numeral17)
              .copyWith(fontSize: 13, color: color),
        ),
      ],
    );
  }
}

/// 46 square, r13. The store's photograph when it has one, its category mark
/// when it does not — never a stand-in that pretends to be a logo.
class _StoreAvatar extends StatelessWidget {
  final ProductModel product;
  final StoreModel? store;

  const _StoreAvatar({required this.product, required this.store});

  @override
  Widget build(BuildContext context) {
    final photoUrl = (store?.photoUrl.trim().isNotEmpty ?? false)
        ? store!.photoUrl
        : (product.storePhotoUrl ?? '');

    return SizedBox(
      width: AgoraTokens.logoTile46,
      height: AgoraTokens.logoTile46,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AgoraTokens.r13),
        child: StorefrontFrontage(
          imageUrl: photoUrl,
          category: store == null ? null : storePrimaryCategory(store!),
          iconSize: AgoraTokens.icon21,
        ),
      ),
    );
  }
}

/// Score · reviews · distance, as three equal tiles.
///
/// Equal by construction: every tile is an `Expanded` in one row, and the row
/// is equalised to the tallest so a two-line caption does not leave a ragged
/// edge. All three are always present — score and reviews come from the same
/// stream, and the distance tile falls back to the store's city — so the row
/// never re-flows to two columns after the page has settled.
class ProductStatTiles extends ConsumerWidget {
  /// Taken from the product rather than from [store], which arrives a beat
  /// later. Keyed on the store row instead, the reviews stream would answer
  /// "0 reviews" for that beat — a number, and the wrong one — before flipping
  /// to the real count.
  final String storeId;

  final StoreModel? store;

  /// Straight-line distance to the shopper, or null when there is no location
  /// signal or no coordinates to measure from.
  final double? distanceKm;

  const ProductStatTiles({
    super.key,
    required this.storeId,
    required this.store,
    required this.distanceKm,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final summary = ref.watch(storeReviewSummaryProvider(storeId));
    final value = summary.valueOrNull;
    final place = store == null ? '' : storePlace(store!);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: _StatTile(
              caption: l10n.storeScoreEyebrow,
              child: value == null || !value.hasRating
                  ? const _DashValue()
                  : _NumeralValue(
                      text: latinScore(value.average),
                      // The score reads in plum, as on the store page.
                      color: Theme.of(context).colorScheme.primary,
                    ),
            ),
          ),
          const SizedBox(width: _tileGap),
          Expanded(
            child: _StatTile(
              caption: l10n.productReviewsTile,
              // `storeReviewSummaryProvider` answers an empty id with
              // `data(count: 0)` rather than loading, so a product row with a
              // blank `store_id` would otherwise print "0" — a number, and one
              // nobody counted.
              child: value == null || storeId.isEmpty
                  ? const _DashValue()
                  : _NumeralValue(text: latinInt(value.count)),
            ),
          ),
          const SizedBox(width: _tileGap),
          Expanded(
            child: distanceKm != null
                ? _StatTile(
                    caption: l10n.productFromYou,
                    child: _NumeralValue(
                      text: latinScore(distanceKm!),
                      unit: l10n.storeKmUnit,
                    ),
                  )
                // No location signal is the ordinary case. The tile answers a
                // narrower question with something real — where the store is —
                // rather than dropping out and leaving a two-tile row, or
                // worse, quoting a distance nobody measured.
                // `city` rather than a "store city" of its own: beside SCORE
                // and REVIEWS the subject is already the store, and the longer
                // caption does not fit one line at a 320 frame.
                : _StatTile(
                    caption: l10n.city,
                    child: place.isEmpty
                        ? const _DashValue()
                        : _WordValue(text: place),
                  ),
          ),
        ],
      ),
    );
  }
}

/// One tile: a value, then the caption that says what it is.
class _StatTile extends ConsumerWidget {
  final String caption;
  final Widget child;

  const _StatTile({required this.caption, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        12,
        AgoraTokens.listRowPadMin,
        12,
        AgoraTokens.listRowPadMin,
      ),
      decoration: BoxDecoration(
        // The redesign's inset tile: `--surface-2` with a 1px `--line`.
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          child,
          const SizedBox(height: 5),
          Text(
            // Sentence case in both languages, as the redesign labels tiles.
            caption,
            // Exactly one line, always. `IntrinsicHeight` above measures each
            // tile at unbounded width, where every caption is one line; a
            // caption that wrapped to two at 64px would overflow the height
            // the row was sized to. Every caption here fits one line at 320,
            // and a raised text scale ellipsizes rather than bursting the row.
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref.localizedStyle(AgoraTokens.label12).copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ],
      ),
    );
  }
}

/// A tile's value line.
///
/// Two protections covering different failures. `withNoTextScaling` keeps a
/// 22/900 plate from bursting an 11-high tile at 1.3×, the exemption every
/// numeral plate in this design takes. `FittedBox` covers what text scale
/// cannot: at a 320-wide frame each tile has about 64px of inner width, and
/// "2.1 km" needs more than that at any scale.
class _ValueLine extends StatelessWidget {
  final List<Widget> children;

  const _ValueLine({required this.children});

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withNoTextScaling(
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// "4.1", or "2.1 km" when a unit follows.
class _NumeralValue extends ConsumerWidget {
  final String text;
  final String? unit;

  /// The value's ink; the page's text colour when null.
  final Color? color;

  const _NumeralValue({required this.text, this.unit, this.color});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return _ValueLine(
      children: <Widget>[
        Text(
          text,
          textDirection: TextDirection.ltr,
          maxLines: 1,
          style: AgoraTokens.numerals(AgoraTokens.numeral22)
              .copyWith(color: color ?? theme.colorScheme.onSurface),
        ),
        if (unit != null) ...<Widget>[
          const SizedBox(width: 4),
          // The unit is a word, not a numeral, so it keeps the locale's
          // typeface and its Arabic size step.
          Padding(
            padding: const EdgeInsetsDirectional.only(bottom: 2),
            child: Text(
              unit!,
              maxLines: 1,
              style: ref.localizedStyle(AgoraTokens.label12).copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
        ],
      ],
    );
  }
}

/// A place name in the value slot.
///
/// Words, so it takes the locale's typeface rather than the numeral treatment —
/// and it ellipsizes rather than going through [_ValueLine]'s `FittedBox`. A
/// city name is arbitrarily long, and scaling "Sheikh Zayed City" down to fit
/// 64px would make it smaller than its own caption.
class _WordValue extends ConsumerWidget {
  final String text;

  const _WordValue({required this.text});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return MediaQuery.withNoTextScaling(
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref
              .localizedStyle(AgoraTokens.title17)
              .copyWith(color: theme.colorScheme.onSurface),
        ),
      ),
    );
  }
}

/// The em dash a tile wears when there is nothing to put in it.
class _DashValue extends StatelessWidget {
  const _DashValue();

  @override
  Widget build(BuildContext context) {
    return _ValueLine(
      children: <Widget>[
        Text(
          '—',
          maxLines: 1,
          style: AgoraTokens.numerals(AgoraTokens.numeral22).copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
