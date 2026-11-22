import 'package:flutter/material.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../explore/category_theme.dart' show localizedCategoryTitle;
import '../explore/components/ranked_formatting.dart';
import 'near_me_data.dart' show nearMeCategoryKey;

/// The filter chips (spec 9b): **Nearest** first, active by default, then
/// **Open now** when any shop has structured hours, then one chip per category
/// the loaded shops actually list.
///
/// "Open now" (feature 11, CTO-approved 2026-09-15) lifts the earlier
/// departure from 9b recorded here and in founder decision 7 ("Near me has no
/// Open now"). That departure stood because `working_hours` is free text; the
/// chip reads only the structured `stores.opening_hours`
/// (`OpeningHours.statusAt`, Cairo time). A shop without structured hours,
/// or an instant outside the known Cairo offset window, is never claimed
/// open: it is left out while the chip is on and listed as before when it is
/// off. The free text is still never parsed.
///
/// Open now is a toggle beside the category choice, not one of the exclusive
/// category chips: the two combine. It is offered only while some loaded shop
/// has structured hours (or while it is on, so it can be turned off), so on a
/// database without the column it never appears as a chip that empties the
/// list.
///
/// Selection is local to this screen — see `NearMeState.categoryFilter` and
/// `NearMeState.openNow`.
class NearMeFilterChips extends StatelessWidget {
  final List<String> categories;

  /// The active category, or null for Nearest.
  final String? selected;
  final ValueChanged<String?> onSelected;

  /// Whether the Open now chip is drawn at all.
  final bool showOpenNow;

  /// Whether the Open now chip is on.
  final bool openNow;
  final ValueChanged<bool>? onOpenNowChanged;

  /// Desktop only: how many shops are open now under the other filters.
  final int? openNowCount;

  /// Per-category counts (desktop, "because on desktop there is room for
  /// them"), keyed like [categories], plus [nearestCount]. Null on phone.
  final Map<String, int>? counts;
  final int? nearestCount;

  /// Wrap onto several lines (desktop rail) instead of scrolling sideways.
  final bool wrap;

  /// The start/end inset of the sideways strip, so the first chip lines up
  /// with the page while the strip still scrolls edge to edge.
  final double inset;

  const NearMeFilterChips({
    super.key,
    required this.categories,
    required this.selected,
    required this.onSelected,
    this.showOpenNow = false,
    this.openNow = false,
    this.onOpenNowChanged,
    this.openNowCount,
    this.counts,
    this.nearestCount,
    this.wrap = false,
    this.inset = 0,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final onOpenNow = onOpenNowChanged;

    final chips = <Widget>[
      _Chip(
        label: l10n.rankedSortNearest,
        count: nearestCount,
        isSelected: selected == null,
        onTap: () => onSelected(null),
      ),
      if (showOpenNow && onOpenNow != null)
        _Chip(
          label: l10n.nearMeOpenNowChip,
          count: openNowCount,
          isSelected: openNow,
          toggle: true,
          onTap: () => onOpenNow(!openNow),
        ),
      for (final category in categories)
        _Chip(
          // Localised for display only: the selection and the comparison
          // below keep the stored spelling the filter matches against.
          label: localizedCategoryTitle(l10n, category),
          count: counts?[category],
          isSelected: selected != null &&
              nearMeCategoryKey(selected!) == nearMeCategoryKey(category),
          onTap: () => onSelected(category),
        ),
    ];

    if (wrap) {
      // Rows of 44-tall hit areas already carry their own vertical air, so
      // the wrap adds none between runs.
      return Wrap(spacing: 7, children: chips);
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsetsDirectional.symmetric(horizontal: inset),
      child: Row(
        children: <Widget>[
          for (var i = 0; i < chips.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 7),
            chips[i],
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final int? count;
  final bool isSelected;
  final VoidCallback onTap;

  /// An on/off chip (Open now): tapping it while on turns it off. The
  /// category chips are exclusive, so tapping the selected one does nothing.
  final bool toggle;

  const _Chip({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
    this.toggle = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // Redesign `.ma-chip`: a pill on the card surface with a control edge;
    // pressed is the plum tint with a plum edge, plum label and a check.
    final ink = isSelected ? colorScheme.primary : colorScheme.onSurface;
    final style = AgoraTokens.localized(
      context,
      TextStyle(
        fontSize: 13,
        height: 1.3,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
      ),
    ).copyWith(color: ink);

    return Semantics(
      button: true,
      selected: isSelected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: isSelected && !toggle ? null : onTap,
        // The chip is drawn about 34 tall; the hit area is 44.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(
            widthFactor: 1,
            child: Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 14,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: isSelected
                    ? colorScheme.primaryContainer
                    : colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AgoraTokens.pill),
                border: Border.all(
                  color: isSelected ? colorScheme.primary : colorScheme.outline,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (isSelected) ...<Widget>[
                    Icon(Icons.check_rounded, size: 16, color: ink),
                    const SizedBox(width: 4),
                  ],
                  Text(label, maxLines: 1, style: style),
                  if (count != null) ...<Widget>[
                    const SizedBox(width: 6),
                    Text(
                      latinInt(count!),
                      maxLines: 1,
                      style: AgoraTokens.numerals(style).copyWith(
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? ink
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
