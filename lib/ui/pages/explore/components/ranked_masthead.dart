import 'package:flutter/material.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../l10n/app_localizations.dart';

/// The Ranked board's masthead (spec 1a): a live-status eyebrow, the board's
/// own title, and one line saying what earns a place on it.
///
/// Search is an icon here rather than a tab or a field. The ranking is the
/// page; a search field at the top would say the opposite.
class RankedMasthead extends StatelessWidget {
  final VoidCallback onSearch;
  final VoidCallback onFilters;

  const RankedMasthead({
    super.key,
    required this.onSearch,
    required this.onFilters,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final isArabic = AgoraTokens.isArabic(context);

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
                    // The live dot: a mint fill (a surface colour, never
                    // text) ringed in the success role so it holds on white.
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: colorScheme.brightness == Brightness.light
                            ? colorScheme.secondaryContainer
                            : colorScheme.secondary,
                        shape: BoxShape.circle,
                        border: Border.all(color: colorScheme.secondary),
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
                        ).copyWith(color: colorScheme.primary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.rankedLiveTitle,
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
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r13),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            // The redesign's minimum tap target.
            width: AgoraTokens.iconBox44,
            height: AgoraTokens.iconBox44,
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
