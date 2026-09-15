// DIRECTION CONTRACT — Ranked / the #1 storefront
//
// THESIS: The store at the top of the board is not a row with a bigger font.
//   It is a shopfront: its own frontage fills the card, the rank is set at
//   96/900 hanging off the image edge like a number painted on the building,
//   and a quiet signage band underneath carries the name, the place, the score
//   and what the score is worth.
// OWN-WORLD: The band is navy #0D2136 in both themes. A shop sign does not
//   change colour when the room does, and it is the one surface on the page
//   that is not theme-driven — which is exactly why the rest of the page
//   reads as chrome around it.
// STORY: The visitor sees who is winning, sees how much the rating is worth
//   (86 reviews is not 7 reviews), and opens the shop.
// HONESTY: Nothing here is rendered that cannot be sourced. No score means an
//   em dash and "Not rated yet", not a zero. No location signal means the
//   distance is absent, not "-- km". No movement means "Holding position",
//   which is the *default* state of this board, not its empty state.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/remote_image_decode.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/realtime_ranking_providers.dart';
import '../category_theme.dart';
import 'ranked_formatting.dart';

/// Opens a store. The app reaches a storefront through `profile_direct`, keyed
/// on the owner's profile — `/DetailPage` is the product route and would land
/// the shopper on the wrong screen entirely.
///
/// A row with no id (a store record missing `owner_id`) used to be a dead
/// tap: nothing happened, and nothing said why. It now says so.
void openStorefront(BuildContext context, String profileId) {
  if (profileId.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.storeUnavailable),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }
  context.pushNamed(
    'profile_direct',
    pathParameters: <String, String>{'userId': profileId},
  );
}

/// The store's own photograph, filling whatever box it is given.
///
/// A shop with no photo still gets a frontage — its category colour, muted,
/// carrying the category mark. Never an empty grey rectangle.
class StorefrontFrontage extends ConsumerWidget {
  final String? imageUrl;
  final String? category;
  final double iconSize;

  const StorefrontFrontage({
    super.key,
    required this.imageUrl,
    required this.category,
    this.iconSize = AgoraTokens.icon24,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoryTheme = ref.watch(categoryThemeProvider(category));
    final url = (imageUrl ?? '').trim();

    final placeholder = Container(
      color: Color.alphaBlend(
        categoryTheme.primaryColor.withOpacity(0.16),
        Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
      alignment: Alignment.center,
      child: Icon(
        categoryTheme.icon,
        size: iconSize,
        color: categoryTheme.primaryColor.withOpacity(0.75),
      ),
    );

    if (url.isEmpty) return placeholder;

    // Decoded at the box, not the camera: see `remote_image_decode.dart`. This
    // one widget draws store photos on Ranked, Near me and Search, mostly as
    // 40–60 px tiles.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.cover,
          memCacheWidth: coverDecodeWidth(
            context,
            constraints.maxWidth,
            constraints.maxHeight,
          ),
          imageRenderMethodForWeb: remoteImageWebRender,
          placeholder: (_, __) => placeholder,
          errorWidget: (_, __, ___) => placeholder,
        );
      },
    );
  }
}

/// A store's own photograph at avatar size, with [fallback] underneath it.
///
/// The business dashboard's logo tile has always drawn the photograph this way
/// (`ui/store/components/dashboard_header.dart`). The storefront's logo tile
/// did not — it drew the monogram unconditionally — so an owner saw their
/// picture on their own dashboard and a bare initial on their public page.
///
/// All three states occupy the identical box: no picture, a picture still
/// loading, and a picture that will not load all render [fallback], so a slow
/// or dead URL never moves the row it sits in and a failure is never a broken
/// image glyph. A store with no picture keeps exactly the monogram it had.
class StoreLogoMark extends StatelessWidget {
  final String? imageUrl;

  /// Corner radius of the tile this fills. The caller's border paints over the
  /// image edge, so this is the tile's outer radius, not the inner one.
  final double radius;

  /// Drawn when there is no picture, while one loads, and when one fails.
  final Widget fallback;

  const StoreLogoMark({
    super.key,
    required this.imageUrl,
    required this.radius,
    required this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    final url = (imageUrl ?? '').trim();
    // CachedNetworkImage asserts on an empty url rather than reporting an
    // error, so the empty case never reaches it.
    if (url.isEmpty) return fallback;

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          return CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            memCacheWidth: coverDecodeWidth(
              context,
              constraints.maxWidth,
              constraints.maxHeight,
            ),
            imageRenderMethodForWeb: remoteImageWebRender,
            placeholder: (_, __) => fallback,
            errorWidget: (_, __, ___) => fallback,
          );
        },
      ),
    );
  }
}

/// The #1 store, rendered as a storefront (spec 1a).
class RankedHeroStorefront extends ConsumerWidget {
  final RankedStoreWithMovement store;

  /// Straight-line distance to the shopper, or null when there is no location
  /// signal or the store has no coordinates. Null drops the distance from the
  /// meta line rather than showing a placeholder for it.
  final double? distanceKm;

  const RankedHeroStorefront({
    super.key,
    required this.store,
    this.distanceKm,
  });

  /// Where Roboto puts the baseline inside the plate's line box.
  ///
  /// The box is 96 × the token's 0.9 leading = 86.4, but the digits sit on a
  /// baseline about 79% of the way down it, with the remaining ~18px being
  /// empty descent. Positioning the *box* against the frontage edge would
  /// therefore leave the digits barely touching the seam; positioning the
  /// baseline puts the glyph where the eye expects it.
  static const double _plateBox = 96 * 0.9;
  static const double _plateBaseline = _plateBox * 0.792;

  /// How far below the frontage's bottom edge the digits land. The band's
  /// 22px top padding starts the store name 22 below that same edge, so 14
  /// hangs the plate off the image while staying clear of the name.
  static const double _plateDrop = 14;

  static const double _bandTopPad = 22;
  static const double _bandSidePad = AgoraTokens.s16;
  static const double _bandBottomPad = 15;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = AgoraTokens.isArabic(context);

    final hasRating = store.reviewCount > 0 && store.averageRating > 0;
    final confidence = rankConfidence(store.reviewCount);
    final meta = storeMetaLine(context, store, distanceKm: distanceKm);

    final confidenceLabel = store.reviewCount == 0
        ? l10n.noReviewsYet
        : ratingIsAtFullStrength(store.reviewCount)
            ? l10n.rankedRatingFullStrength
            : l10n.rankedRatingBuilding;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AgoraTokens.mobilePageInset,
      ),
      // The card announces as one thing. The InkWell supplies the button role
      // and the tap action; the band's own text supplies the label, so there
      // is no second, hand-written description to drift out of date.
      child: MergeSemantics(
        child: Material(
          color: AgoraTokens.navy,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AgoraTokens.r18),
            side: const BorderSide(color: AgoraTokens.hairlineStrong),
          ),
          child: InkWell(
            onTap: () => openStorefront(context, store.profileId),
            child: Stack(
              children: <Widget>[
                // The Column is the only unpositioned child, so it alone
                // sizes the Stack. Nothing here carries a fixed height
                // except the frontage, which holds no text.
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _Frontage(store: store, isArabic: isArabic, l10n: l10n),
                    _SignageBand(
                      store: store,
                      l10n: l10n,
                      meta: meta,
                      hasRating: hasRating,
                      confidence: confidence,
                      confidenceLabel: confidenceLabel,
                    ),
                  ],
                ),
                // The rank plate paints last so it sits over both the
                // frontage and the band it hangs into.
                PositionedDirectional(
                  start: 12,
                  top: AgoraTokens.heroFrontageMobile +
                      _plateDrop -
                      _plateBaseline,
                  // A 96px display numeral is exempt from text scaling: at
                  // 1.3× it would be 125px and burst the 172px frontage.
                  // Every other string on this card scales normally.
                  child: MediaQuery.withNoTextScaling(
                    child: Text(
                      latinInt(store.currentRank),
                      style: AgoraTokens.numerals(AgoraTokens.numeral96)
                          .copyWith(color: AgoraTokens.accent),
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

class _Frontage extends StatelessWidget {
  final RankedStoreWithMovement store;
  final bool isArabic;
  final AppLocalizations l10n;

  const _Frontage({
    required this.store,
    required this.isArabic,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AgoraTokens.heroFrontageMobile,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          StorefrontFrontage(
            imageUrl: store.photoUrl,
            category: store.category,
            // The frontage is 172 tall; the category mark scales with it
            // rather than sitting on it as a 24px afterthought.
            iconSize: AgoraTokens.icon24 * 1.5,
          ),
          // A scrim, not a shadow: the 96/900 rank plate is accent-coloured
          // and has to hold up over an arbitrary photograph, including a
          // bright one. It spans roughly the lower half, where the plate sits,
          // and clears the top of the frontage entirely. Vertical only, so it
          // does not need mirroring.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: <Color>[
                  Color(0xF50D2136),
                  Color(0xC20D2136),
                  Color(0x000D2136),
                ],
                stops: <double>[0, 0.45, 0.85],
              ),
            ),
          ),
          if (store.currentRank == 1)
            PositionedDirectional(
              top: AgoraTokens.s14,
              start: AgoraTokens.s14,
              child: _TierChip(
                label: l10n.rankedGoldTier,
                isArabic: isArabic,
              ),
            ),
        ],
      ),
    );
  }
}

/// Tier chip — spec page 3: 4–5 × 9–10 pad, r999, 10/700 caps.
/// The fill is light, so the content is navy, never white.
class _TierChip extends StatelessWidget {
  final String label;
  final bool isArabic;

  const _TierChip({required this.label, required this.isArabic});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AgoraTokens.tierGold,
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
      ),
      child: Text(
        isArabic ? label : label.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AgoraTokens.localized(context, AgoraTokens.eyebrow10)
            .copyWith(color: AgoraTokens.navy),
      ),
    );
  }
}

/// The signage band: name, place, score, movement, and what the score is worth.
class _SignageBand extends StatelessWidget {
  final RankedStoreWithMovement store;
  final AppLocalizations l10n;
  final String meta;
  final bool hasRating;
  final double confidence;
  final String confidenceLabel;

  const _SignageBand({
    required this.store,
    required this.l10n,
    required this.meta,
    required this.hasRating,
    required this.confidence,
    required this.confidenceLabel,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = AgoraTokens.isArabic(context);
    final nameStyle =
        AgoraTokens.localized(context, AgoraTokens.title20).copyWith(
      color: AgoraTokens.ink,
      letterSpacing: isArabic ? null : -0.2,
    );

    return Padding(
      // Spec 1a: band pad 22 / 16 / 15.
      padding: const EdgeInsetsDirectional.fromSTEB(
        RankedHeroStorefront._bandSidePad,
        RankedHeroStorefront._bandTopPad,
        RankedHeroStorefront._bandSidePad,
        RankedHeroStorefront._bandBottomPad,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            store.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: nameStyle,
          ),
          if (meta.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              meta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AgoraTokens.localized(context, AgoraTokens.body125)
                  .copyWith(color: AgoraTokens.inkMuted),
            ),
          ],
          const SizedBox(height: AgoraTokens.s14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Text(
                hasRating ? latinScore(store.averageRating) : '—',
                maxLines: 1,
                style: AgoraTokens.numerals(AgoraTokens.numeral30).copyWith(
                  color: hasRating ? AgoraTokens.accent : AgoraTokens.inkMuted,
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: hasRating
                    ? HeroMovementLine(store: store, l10n: l10n)
                    : Text(
                        l10n.rankedNotRatedYet,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AgoraTokens.localized(
                          context,
                          AgoraTokens.label115,
                        ).copyWith(color: AgoraTokens.inkMuted),
                      ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _ConfidenceBar(value: confidence),
          const SizedBox(height: 8),
          // Two flexible children and nothing rigid: the label takes what it
          // needs up to four sixths of the band, the count up to two, and
          // spaceBetween pushes them to the two edges. Neither can overflow
          // the other at any width or text scale — they ellipsise instead.
          // 4:2 rather than 3:2 because "Rating counts at full strength" needs
          // about 160px and a 320-wide frame only offers 252 in the band.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Flexible(
                flex: 4,
                child: Text(
                  confidenceLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AgoraTokens.localized(context, AgoraTokens.label115)
                      .copyWith(color: AgoraTokens.inkMuted),
                ),
              ),
              if (store.reviewCount > 0) ...<Widget>[
                const SizedBox(width: AgoraTokens.s10),
                Flexible(
                  flex: 2,
                  child: Text(
                    l10n.rankedReviewCount(
                      store.reviewCount,
                      localeInt(context, store.reviewCount),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: AgoraTokens.localized(context, AgoraTokens.label115)
                        .copyWith(color: AgoraTokens.ink),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Today's movement — when there is any.
///
/// `rankDelta` is computed inside `rankingStreamProvider` against the previous
/// emission of the same session, so a non-zero delta genuinely means the store
/// moved while the board was open. There is no persisted daily snapshot to
/// call it "today", so it is not called that. Zero movement is the ordinary
/// state of this board and reads as a held position, not as missing data.
class HeroMovementLine extends StatelessWidget {
  final RankedStoreWithMovement store;
  final AppLocalizations l10n;

  const HeroMovementLine({
    super.key,
    required this.store,
    required this.l10n,
  });

  @override
  Widget build(BuildContext context) {
    final labelStyle = AgoraTokens.localized(context, AgoraTokens.label115)
        .copyWith(color: AgoraTokens.inkMuted);

    if (store.rankDelta == 0) {
      return Text(
        l10n.rankedHoldingPosition,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: labelStyle,
      );
    }

    final climbed = store.rankDelta > 0;
    final color = climbed ? AgoraTokens.movementUp : AgoraTokens.movementDown;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // Vertical arrows carry no reading direction, so they do not mirror.
        Icon(
          climbed ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
          size: AgoraTokens.icon15,
          color: color,
        ),
        const SizedBox(width: 2),
        Text(
          latinInt(store.rankDelta.abs()),
          maxLines: 1,
          style: AgoraTokens.numerals(AgoraTokens.numeral17)
              .copyWith(color: color),
        ),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            l10n.rankedJustMoved,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: labelStyle,
          ),
        ),
      ],
    );
  }
}

/// How much the ranking maths trusts this rating: 5h, radius half its height.
class _ConfidenceBar extends StatelessWidget {
  final double value;

  const _ConfidenceBar({required this.value});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AgoraTokens.bar5 / 2),
      child: Container(
        height: AgoraTokens.bar5,
        width: double.infinity,
        color: AgoraTokens.ink.withOpacity(0.14),
        child: FractionallySizedBox(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: value.clamp(0.0, 1.0),
          child: const ColoredBox(color: AgoraTokens.accent),
        ),
      ),
    );
  }
}
