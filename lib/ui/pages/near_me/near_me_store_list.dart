import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../explore/category_theme.dart' show localizedCategoryTitle;
import '../explore/components/storefront.dart';
// Storefront's helper (feature 11): "Open · closes …" / "Closed · opens …",
// or null when there are no structured hours or the Cairo offset is unknown.
import 'package:myagoraz/ui/pages/StoerViews/components/opening_status_text.dart'
    show openingHoursStatusText;
import 'near_me_controller.dart' show nearMeClockProvider;
import 'near_me_data.dart';

/// A shop's hours line: its opening status at [nearMeClockProvider]'s minute
/// when it has structured hours ("Open · closes 23:00"), otherwise the
/// owner's `working_hours` as written, exactly as before (feature 11).
///
/// The only Near me widget that watches the clock, so a minute tick rebuilds
/// these lines and nothing else. Shared by the phone row, the desktop rail
/// card and the desktop floating card.
class NearMeHoursText extends ConsumerWidget {
  final NearMeStore store;
  final TextStyle style;

  const NearMeHoursText({super.key, required this.store, required this.style});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final now = ref.watch(nearMeClockProvider);
    // `openingHours` comes from the store's own row (`NearMeStore.source`);
    // null claims nothing, and the free text below is shown instead.
    final status =
        openingHoursStatusText(context, store.openingHours, now: now);

    // Redesign `.nm-row__hours.is-open`: a shop the structured hours call
    // open reads in the success role at medium weight. Free text is never
    // coloured, because it is never parsed.
    final open = status != null && nearMeIsOpenAt(store, now);
    final shown = open
        ? style.copyWith(
            color: Theme.of(context).colorScheme.secondary,
            fontWeight: FontWeight.w500,
          )
        : style;

    // Never truncated: the owner's words are shown whole, so "10–9, closed
    // Fridays" cannot lose its second half.
    return Text(status ?? nearMeHoursLine(l10n, store), style: shown);
  }
}

/// The located list (spec 9b): shops by distance, each with the owner's hours
/// verbatim, its distance, and a "Go" hand-off to the device's maps app.
///
/// No row carries a fixed height. The thumbnail is the only fixed box; the
/// text lives in an `Expanded` and wraps rather than clipping, and the
/// trailing distance scales down inside a width that grows with the text
/// scale — so a raised system text size makes rows taller, never clipped.

/// Spec 9b type. Inline rather than tokens: these are the screen's own sizes
/// and nothing else in the app shares them.
// Redesign (2026-11-22): the name in the heading face (`.nm-row__name`),
// the distance number in the numeral face at semibold (`.nm-dist__n`).
const TextStyle _name = TextStyle(
  fontFamily: AgoraTokens.headingFamily,
  fontSize: 15,
  fontWeight: FontWeight.w600,
  height: 1.25,
);
const TextStyle _meta = TextStyle(
  fontSize: 12.5,
  fontWeight: FontWeight.w400,
  height: 1.4,
);
const TextStyle _distanceNumber = TextStyle(
  fontSize: 20,
  fontWeight: FontWeight.w600,
  height: 1,
);
const TextStyle _distanceUnit = TextStyle(
  fontSize: 12,
  fontWeight: FontWeight.w500,
  height: 1,
);
const TextStyle _goLabel = TextStyle(
  fontSize: 11.5,
  fontWeight: FontWeight.w600,
  height: 1,
);

/// The accessibility floor for a tap target. `AgoraTokens.minTarget` is 38,
/// so the spec's 44 is written out.
const double nearMeHitTarget = 44;

/// The text scale, clamped to what a fixed-width box should grow by.
double nearMeTextScale(BuildContext context) => math.min(
      1.6,
      math.max(1.0, MediaQuery.textScalerOf(context).scale(14) / 14),
    );

/// Opens directions in the device's maps app. A link that will not open
/// leaves the screen exactly as it was.
Future<void> openNearMeDirections(Uri uri) async {
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (e) {
    if (kDebugMode) debugPrint('near_me: directions link failed: $e');
  }
}

/// The rows, as a sliver, with a `.10` rule between rows and none after the
/// last.
class NearMeShopSliver extends StatelessWidget {
  final List<NearMeStore> stores;
  final String? selectedStoreId;
  final ValueChanged<NearMeStore> onTapStore;

  const NearMeShopSliver({
    super.key,
    required this.stores,
    required this.selectedStoreId,
    required this.onTapStore,
  });

  @override
  Widget build(BuildContext context) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final store = stores[index];
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (index > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  color: Theme.of(context).colorScheme.outlineVariant,
                  indent: AgoraTokens.mobilePageInset,
                  endIndent: AgoraTokens.mobilePageInset,
                ),
              NearMeShopRow(
                store: store,
                isSelected: store.id == selectedStoreId,
                onTap: () => onTapStore(store),
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AgoraTokens.mobilePageInset,
                  vertical: 16,
                ),
              ),
            ],
          );
        },
        childCount: stores.length,
      ),
    );
  }
}

/// One shop (spec 9b): thumb 60 r14 · name · "{category} · {address}" ·
/// "Hours as written: …" · distance and "Go" at the end.
///
/// The row opens the store; "Go" is its only secondary action.
class NearMeShopRow extends StatelessWidget {
  final NearMeStore store;
  final bool isSelected;
  final VoidCallback onTap;
  final EdgeInsetsGeometry padding;
  final double thumbSize;

  const NearMeShopRow({
    super.key,
    required this.store,
    required this.isSelected,
    required this.onTap,
    required this.padding,
    this.thumbSize = 60,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final meta = nearMeRowMeta(l10n, store);
    final distance = store.distanceKm;
    final directions = nearMeDirectionsUri(store);
    final scale = nearMeTextScale(context);

    return Material(
      // Selection is a tint, not a ring: a border would change the row's
      // height and shuffle every row below it each time a pin is tapped.
      // Redesign `.nm-row.is-selected`: the plum tint.
      color: isSelected
          ? colorScheme.primaryContainer
          : Colors.transparent,
      child: InkWell(
        onTap: store.profileId.isEmpty ? null : onTap,
        child: Padding(
          padding: padding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(AgoraTokens.r16),
                child: ColoredBox(
                  color: colorScheme.surfaceContainer,
                  child: SizedBox(
                    width: thumbSize,
                    height: thumbSize,
                    child: StorefrontFrontage(
                      imageUrl: store.photoUrl,
                      category: store.category,
                      iconSize: AgoraTokens.icon22,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      store.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AgoraTokens.localized(context, _name)
                          .copyWith(color: colorScheme.onSurface),
                    ),
                    if (meta.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 5),
                      Text(
                        meta,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AgoraTokens.localized(context, _meta)
                            .copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                    const SizedBox(height: 2),
                    NearMeHoursText(
                      store: store,
                      style: AgoraTokens.localized(context, _meta)
                          .copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (distance != null || directions != null) ...<Widget>[
                const SizedBox(width: 12),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 96 * scale),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (distance != null) NearMeDistance(km: distance),
                      if (directions != null) ...<Widget>[
                        // Spec margin-top 9, less the hit area's overhang.
                        SizedBox(height: distance != null ? 2 : 0),
                        NearMeGoButton(uri: directions, storeName: store.name),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// "350 m" / "1.4 km" — the number in ink at 20/600, the unit in muted ink
/// with a 3px gap on its start side.
///
/// The two sit in a `Row` that follows the ambient direction, so in Arabic
/// the number is on the right and "كم" to its left — the order the Arabic
/// line `rankedKmAway` ("{km} كم") already renders in. Announced as one
/// phrase with the unit spelled out.
class NearMeDistance extends StatelessWidget {
  final double km;
  final double numberSize;

  const NearMeDistance({super.key, required this.km, this.numberSize = 20});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final parts = NearMeDistanceParts.of(l10n, km);

    return Semantics(
      label: parts.spoken,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerEnd,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            Text(
              parts.number,
              maxLines: 1,
              textDirection: TextDirection.ltr,
              style: AgoraTokens.numerals(_distanceNumber).copyWith(
                fontSize: numberSize,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 3),
              child: Text(
                parts.unit,
                maxLines: 1,
                style: AgoraTokens.localized(context, _distanceUnit)
                    .copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Go" (redesign `.nm-go`): drawn about 31 tall on the card surface with a
/// control edge, radius 12, a plum glyph and label — with a hit area of at
/// least 44×44 around the drawn box.
class NearMeGoButton extends StatelessWidget {
  final Uri uri;
  final String storeName;

  const NearMeGoButton({
    super.key,
    required this.uri,
    required this.storeName,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final accent = colorScheme.primary;
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return Semantics(
      button: true,
      label: l10n.nearMeV2GoTo(storeName),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => openNearMeDirections(uri),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: nearMeHitTarget,
            minHeight: nearMeHitTarget,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 12,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AgoraTokens.r12),
                border: Border.all(color: colorScheme.outline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  // `directions` does not mirror on its own; the turn it
                  // draws should point the way the line reads.
                  Transform.flip(
                    flipX: rtl,
                    child: Icon(
                      Icons.directions_rounded,
                      size: 15,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      l10n.nearMeV2Go,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AgoraTokens.localized(context, _goLabel)
                          .copyWith(color: accent),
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

/// The located list when nothing is left to show, phone and desktop rail
/// (redesign near-me `.nm-msg`): why it is empty, and a quiet way back.
///
/// In order: a name search that found nothing keeps its own line and no
/// action (the search field clears itself); with Open now on, "none open
/// right now" and "Show everything nearby", which turns Open now off (even
/// with a category chip on, as the prototype does); with a category chip
/// on, "No {category} near you yet" and "Show all nearby", which clears the
/// chip; else the generic empty line.
class NearMeEmptyMessage extends StatelessWidget {
  final bool searching;
  final bool openNow;

  /// The category chip in force, spelled as the shops spell it, or null.
  final String? activeCategory;
  final VoidCallback onOpenNowOff;
  final VoidCallback onShowAllCategories;

  const NearMeEmptyMessage({
    super.key,
    required this.searching,
    required this.openNow,
    required this.activeCategory,
    required this.onOpenNowOff,
    required this.onShowAllCategories,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final category = activeCategory;

    final String text;
    String? actionLabel;
    VoidCallback? onAction;
    if (searching) {
      text = l10n.nearMeV2NoNameMatch;
    } else if (openNow) {
      text = l10n.nearMeOpenNowEmpty;
      actionLabel = l10n.nearMeOpenNowEmptyShowAll;
      onAction = onOpenNowOff;
    } else if (category != null) {
      text = l10n.nearMeCategoryEmpty(localizedCategoryTitle(l10n, category));
      actionLabel = l10n.nearMeCategoryEmptyShowAll;
      onAction = onShowAllCategories;
    } else {
      text = l10n.rankedBoardEmptyBody;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          text,
          textAlign: TextAlign.center,
          style: AgoraTokens.localized(context, AgoraTokens.body135)
              .copyWith(color: colorScheme.onSurfaceVariant),
        ),
        if (actionLabel != null && onAction != null) ...<Widget>[
          const SizedBox(height: AgoraTokens.s10),
          Center(
            child: TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: colorScheme.primary,
                minimumSize: const Size(nearMeHitTarget, nearMeHitTarget),
              ),
              child: Text(actionLabel, textAlign: TextAlign.center),
            ),
          ),
        ],
      ],
    );
  }
}
