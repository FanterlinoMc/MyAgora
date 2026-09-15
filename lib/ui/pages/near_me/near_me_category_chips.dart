import 'package:flutter/material.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../l10n/app_localizations.dart';
import '../explore/category_theme.dart' show localizedCategoryTitle;
import '../explore/components/ranked_formatting.dart';
import 'near_me_data.dart' show nearMeCategoryKey;

/// The filter chips (spec 9b): **Nearest** first, active by default, then one
/// chip per category the loaded shops actually list.
///
/// There is deliberately no "Open now" chip, though the spec draws one.
/// `working_hours` is the owner's free text, validated only for length, and
/// the spec's own guardrail says nothing on this screen may say open or
/// closed. A filter that kept every shop whose hours do not parse would be
/// labelled "Open now" while listing shops that may be shut — a claim the
/// data cannot support. (`discoverOpenNowFilterProvider` exists and is left
/// unwired for the same reason.)
///
/// Selection is local to this screen — see `NearMeState.categoryFilter`.
class NearMeFilterChips extends StatelessWidget {
  final List<String> categories;

  /// The active category, or null for Nearest.
  final String? selected;
  final ValueChanged<String?> onSelected;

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
    this.counts,
    this.nearestCount,
    this.wrap = false,
    this.inset = 0,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final chips = <Widget>[
      _Chip(
        label: l10n.rankedSortNearest,
        count: nearestCount,
        isSelected: selected == null,
        onTap: () => onSelected(null),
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

  const _Chip({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink =
        isSelected ? AgoraTokens.onAccent : AgoraTokens.chipInkOn(context);
    final style = AgoraTokens.localized(
      context,
      TextStyle(
        fontSize: 12,
        height: 1.3,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
      ),
    ).copyWith(color: ink);

    return Semantics(
      button: true,
      selected: isSelected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: isSelected ? null : onTap,
        // The chip is drawn about 30 tall; the hit area is 44.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Center(
            widthFactor: 1,
            child: Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 13,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                // Spec 9b: active is an accent fill with navy content;
                // inactive is transparent with a `.20` border.
                color: isSelected ? AgoraTokens.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(AgoraTokens.r9),
                border: Border.all(
                  color: isSelected
                      ? AgoraTokens.accent
                      : AgoraTokens.ruleOn(context, 0.20),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(label, maxLines: 1, style: style),
                  if (count != null) ...<Widget>[
                    const SizedBox(width: 6),
                    Text(
                      latinInt(count!),
                      maxLines: 1,
                      style: AgoraTokens.numerals(style)
                          .copyWith(fontWeight: FontWeight.w800),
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
