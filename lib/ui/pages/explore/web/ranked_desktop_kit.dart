// Shared vocabulary for screen 3a (Ranked — desktop).
//
// The spec's measurement line for this screen names two containers that recur
// across every part of it: "Panels pad 18 r18 · stat tiles pad 11 r12". They
// live here so the board, the hero and the decision rail cannot drift apart on
// the two shapes the whole screen is built from.

import 'package:flutter/material.dart';

import '../../../../Widgets/design_tokens.dart';

/// Movement colour that holds its contrast on a *themed* surface.
///
/// [AgoraTokens.movementUp] / [AgoraTokens.movementDown] are the spec's roles
/// and are measured against the dark page. On a light M3 surface #56D364
/// measures about 1.8:1 and disappears. The hue is kept and the lightness
/// tracks the background, the same treatment `monthly_movers_section.dart`
/// already applies for the same reason.
///
/// The hero's signage band is exempt: it is navy in both themes, so content on
/// it uses the raw tokens.
Color movementInk(BuildContext context, {required bool climbing}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  if (climbing) {
    return dark ? AgoraTokens.movementUp : const Color(0xFF10693F);
  }
  return dark ? AgoraTokens.movementDown : const Color(0xFFB3261E);
}

/// A bonus term as the ranking's own arithmetic produces it: "+0.18".
///
/// Always signed and always two decimals, so a zero reads as "+0.00" — a term
/// this store has not earned — rather than as a missing value. Western digits,
/// like every other numeral on this board.
String bonusTerm(double value) => '+${value.toStringAsFixed(2)}';

/// One of the spec's panels: "pad 18 r18".
///
/// Header is a title plus an optional trailing eyebrow ("last hour", "This
/// month" in the drawing). The eyebrow is [Flexible] against an [Expanded]
/// title, so a long translation ellipsises instead of overflowing the row.
class RankedPanel extends StatelessWidget {
  final String title;
  final String? eyebrow;
  final Widget child;

  const RankedPanel({
    super.key,
    required this.title,
    required this.child,
    this.eyebrow,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isArabic = AgoraTokens.isArabic(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AgoraTokens.s18),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withOpacity(
          Theme.of(context).brightness == Brightness.dark ? 0.35 : 0.5,
        ),
        borderRadius: BorderRadius.circular(AgoraTokens.r18),
        border: Border.all(color: AgoraTokens.hairlineOn(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AgoraTokens.localized(context, AgoraTokens.title17)
                      .copyWith(color: colorScheme.onSurface),
                ),
              ),
              if (eyebrow != null) ...<Widget>[
                const SizedBox(width: AgoraTokens.s10),
                Flexible(
                  child: Text(
                    isArabic ? eyebrow! : eyebrow!.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: AgoraTokens.localized(context, AgoraTokens.eyebrow95)
                        .copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AgoraTokens.s14),
          child,
        ],
      ),
    );
  }
}

/// One of the spec's stat tiles: "pad 11 r12", a numeral over its label.
///
/// The numeral may carry a leading glyph (the ▲ / ▼ of the movement tiles).
/// Nothing here is a fixed width — tiles are laid out by their parent, and
/// both lines ellipsise rather than overflow.
class RankedStatTile extends StatelessWidget {
  /// The numeral itself, already formatted and already in Western digits.
  final String value;

  final String label;

  /// Colour for [value]; the label always takes the muted ink of its surface.
  final Color? valueColor;

  /// Optional glyph before the numeral, for the climbing / sliding tiles.
  final IconData? glyph;

  /// True when this tile sits on the hero's navy signage band rather than on
  /// a themed page surface — which changes both ink roles.
  final bool onSignage;

  const RankedStatTile({
    super.key,
    required this.value,
    required this.label,
    this.valueColor,
    this.glyph,
    this.onSignage = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final labelInk =
        onSignage ? AgoraTokens.inkMuted : colorScheme.onSurfaceVariant;
    final defaultValueInk = onSignage ? AgoraTokens.ink : colorScheme.onSurface;
    final fill = onSignage
        ? AgoraTokens.ink.withOpacity(0.08)
        : colorScheme.surfaceContainerHighest.withOpacity(
            Theme.of(context).brightness == Brightness.dark ? 0.5 : 0.7,
          );
    final border = onSignage
        ? AgoraTokens.hairline
        : AgoraTokens.hairlineOn(context);

    return Container(
      padding: const EdgeInsets.all(AgoraTokens.statTilePad),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              if (glyph != null) ...<Widget>[
                // Vertical arrows carry no reading direction; they do not
                // mirror under RTL.
                Icon(
                  glyph,
                  size: AgoraTokens.icon15,
                  color: valueColor ?? defaultValueInk,
                ),
                const SizedBox(width: 3),
              ],
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AgoraTokens.numerals(AgoraTokens.numeral19)
                      .copyWith(color: valueColor ?? defaultValueInk),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AgoraTokens.localized(context, AgoraTokens.label115)
                .copyWith(color: labelInk),
          ),
        ],
      ),
    );
  }
}

/// Tier chip — spec page 3: "4–5 × 9–10 pad, r999, 10/700 caps".
///
/// The fill is light in both tiers, so the content is [AgoraTokens.navy] and
/// never white, for the same reason [AgoraTokens.onAccent] exists.
class RankedTierChip extends StatelessWidget {
  final String label;
  final bool gold;

  const RankedTierChip({super.key, required this.label, required this.gold});

  @override
  Widget build(BuildContext context) {
    final isArabic = AgoraTokens.isArabic(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: gold ? AgoraTokens.tierGold : AgoraTokens.tierSilver,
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
