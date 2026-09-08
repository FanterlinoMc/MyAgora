import 'package:flutter/material.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../l10n/app_localizations.dart';

/// The Ranked board's masthead (spec 1a): a live-status eyebrow, the board's
/// own title, and one line saying what earns a place on it.
///
/// Search is an icon here rather than a tab or a field. The ranking is the
/// page; a search field at the top would say the opposite.
class RankedMasthead extends StatelessWidget {
  /// The city the board is ranking, derived from the ranked stores. Null until
  /// store details have streamed in, or when no ranked store names a city — in
  /// which case the title stays "Ranked live", which reads as the same
  /// heading rather than as a different one.
  final String? city;

  final VoidCallback onSearch;
  final VoidCallback onFilters;

  const RankedMasthead({
    super.key,
    required this.onSearch,
    required this.onFilters,
    this.city,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final isArabic = AgoraTokens.isArabic(context);
    final place = (city ?? '').trim();

    // The spec sets the title at 27/900 with −1px tracking. Negative tracking
    // is a Latin device: Arabic is a connected script and pulling the letters
    // together damages the joins, so Arabic takes the −2px size step alone.
    final titleStyle = isArabic
        ? AgoraTokens.arabic(AgoraTokens.displayMobile27)
        : AgoraTokens.displayMobile27.copyWith(letterSpacing: -1);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s14,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Expanded against a min-sized action row: the copy absorbs every
          // width from 320 up, and the row can never overflow.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AgoraTokens.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        _eyebrow(l10n.rankedUpdatingLive, isArabic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AgoraTokens.localized(
                          context,
                          AgoraTokens.eyebrow10,
                        ).copyWith(color: AgoraTokens.accent),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  place.isEmpty
                      ? l10n.rankedLiveTitle
                      : l10n.rankedInCity(place),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: titleStyle.copyWith(color: colorScheme.onSurface),
                ),
                const SizedBox(height: 5),
                Text(
                  l10n.rankedEarnedByReviews,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AgoraTokens.localized(
                    context,
                    AgoraTokens.body125,
                  ).copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              _MastheadAction(
                icon: Icons.search_rounded,
                tooltip: l10n.rankedSearchTooltip,
                onPressed: onSearch,
              ),
              const SizedBox(width: 8),
              _MastheadAction(
                icon: Icons.tune_rounded,
                tooltip: l10n.rankedFiltersTooltip,
                onPressed: onFilters,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Uppercasing is a Latin typographic device. `toUpperCase` is a no-op on
/// Arabic, but going through this makes the intent explicit rather than
/// accidental.
String _eyebrow(String value, bool isArabic) =>
    isArabic ? value : value.toUpperCase();

class _MastheadAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _MastheadAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // Tooltip already supplies the semantic label and InkWell already supplies
    // the button role and the tap action, so there is no hand-written
    // Semantics node in between to double-announce it.
    return Tooltip(
      message: tooltip,
      child: Material(
        color: colorScheme.surfaceContainerHighest.withOpacity(0.6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r13),
          side: BorderSide(color: AgoraTokens.hairlineOn(context)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            // The spec's minimum target, not Material's 48: the masthead
            // actions are secondary to the board itself.
            width: AgoraTokens.minTarget,
            height: AgoraTokens.minTarget,
            child: Icon(
              icon,
              size: AgoraTokens.icon19,
              color: colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
