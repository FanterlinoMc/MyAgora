import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
import '../../explore/components/ranked_formatting.dart';
import '../search_providers.dart';

/// The field — spec 1c: "Search field 42 h r12".
///
/// It carries the query and nothing else. The old field wore a live/offline
/// realtime badge inside its own suffix, which put connection telemetry in
/// the one control a shopper is trying to type into.
class SearchQueryField extends ConsumerWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  /// Spec page 3 gives the field two sizes: "42 h r12 mobile" and, on the web
  /// frames, "38 r11". Screen 3b's desktop header asks for the second.
  final double minHeight;
  final double radius;

  const SearchQueryField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onClear,
    this.minHeight = AgoraTokens.searchFieldMobile,
    this.radius = AgoraTokens.r12,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: AgoraTokens.hairlineOn(context)),
    );

    return ConstrainedBox(
      // A minimum, not a fixed height: at a large text scale the 42 box would
      // clip the line the user is typing.
      constraints: BoxConstraints(minHeight: minHeight),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        cursorColor: AgoraTokens.accentOn(context),
        style: ref
            .localizedStyle(AgoraTokens.body135)
            .copyWith(color: colorScheme.onSurface),
        decoration: InputDecoration(
          isDense: true,
          contentPadding: const EdgeInsetsDirectional.symmetric(
            horizontal: 12,
            vertical: 11,
          ),
          hintText: l10n.searchSplitHint,
          hintStyle: ref
              .localizedStyle(AgoraTokens.body135)
              .copyWith(color: colorScheme.onSurfaceVariant),
          prefixIcon: Icon(
            Icons.search_rounded,
            size: AgoraTokens.icon19,
            color: colorScheme.onSurfaceVariant,
          ),
          prefixIconConstraints: BoxConstraints(
            minWidth: AgoraTokens.minTarget,
            minHeight: minHeight,
          ),
          suffixIcon: controller.text.isEmpty
              ? null
              : IconButton(
                  tooltip: l10n.searchClearQuery,
                  onPressed: onClear,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.close_rounded,
                    size: AgoraTokens.icon17,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
          filled: true,
          fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.5),
          border: border,
          enabledBorder: border,
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radius),
            borderSide: BorderSide(
              color: AgoraTokens.accentOn(context),
              width: AgoraTokens.focusRingWidth,
            ),
          ),
        ),
      ),
    );
  }
}

/// Vertical breathing room above and below the segmented control, which is
/// also what the sticky header adds to its extent.
const double searchSegmentsGap = AgoraTokens.s10;

/// The tray's height at the user's current text scale.
///
/// Derived rather than fixed: the spec's 34px button clips its own label at a
/// large accessibility text scale, and the sticky header hosting the tray has
/// to agree with it exactly or the row is cropped or floating. Both callers
/// read this one function — the same arrangement `categoryPillsRowHeight`
/// uses on screen 1a.
double searchSegmentsTrayHeight(BuildContext context) {
  final labelHeight = MediaQuery.textScalerOf(context).scale(13) * 1.35;
  final button = math.max(AgoraTokens.segmentedButtonHeight, labelHeight + 14);
  return button + AgoraTokens.segmentedTrayPad * 2;
}

double searchSegmentsBandHeight(BuildContext context) =>
    searchSegmentsTrayHeight(context) + searchSegmentsGap * 2;

/// A result count, in Western digits at weight 900 — the same treatment
/// `latinInt` gives every plate numeral on the 1a board.
///
/// Null while the count is unknown, so a segment renders its label alone
/// rather than a zero it has to take back a frame later. [atLimit] appends a
/// "+": a query that stopped at [kDiscoveryProductLimit] has not counted
/// everything, and a number that hides that is the ambiguity this screen was
/// drawn to remove.
String? searchCountLabel(int? count, {bool atLimit = false}) {
  if (count == null) return null;
  return atLimit ? '${latinInt(count)}+' : latinInt(count);
}

/// Products | Stores, each carrying its own live count — spec 1c:
/// "segmented 34 h r8 in r11 tray".
///
/// The counts are the point of the screen. They are not decoration and they
/// are not estimates: each is the length of the list the segment will show.
/// A count that has hit the query ceiling renders as "200+" rather than as a
/// flat number, because a number that stopped counting and does not say so is
/// the ambiguity this screen was drawn to remove.
class SearchSegments extends ConsumerWidget {
  final int? productCount;
  final int? storeCount;
  final bool productsAtLimit;

  /// The page inset the tray sits inside. Screen 3b's desktop header supplies
  /// its own, because at that width the tray is one item in a header row
  /// rather than a band across the page.
  final EdgeInsetsGeometry padding;

  const SearchSegments({
    super.key,
    required this.productCount,
    required this.storeCount,
    required this.productsAtLimit,
    this.padding = const EdgeInsetsDirectional.symmetric(
      horizontal: AgoraTokens.mobilePageInset,
      vertical: searchSegmentsGap,
    ),
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final selected = ref.watch(searchSegmentProvider);

    return Padding(
      padding: padding,
      child: Container(
        height: searchSegmentsTrayHeight(context),
        padding: const EdgeInsets.all(AgoraTokens.segmentedTrayPad),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withOpacity(0.45),
          borderRadius: BorderRadius.circular(AgoraTokens.r11),
          border: Border.all(color: AgoraTokens.hairlineOn(context)),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: _SegmentButton(
                label: l10n.searchSegmentProducts,
                count: searchCountLabel(productCount, atLimit: productsAtLimit),
                selected: selected == SearchSegment.products,
                onTap: () => ref.read(searchSegmentProvider.notifier).state =
                    SearchSegment.products,
              ),
            ),
            const SizedBox(width: AgoraTokens.segmentedTrayPad),
            Expanded(
              child: _SegmentButton(
                label: l10n.searchSegmentStores,
                // `getStores` streams the table uncapped, so a store count
                // never needs the "+".
                count: searchCountLabel(storeCount),
                selected: selected == SearchSegment.stores,
                onTap: () => ref.read(searchSegmentProvider.notifier).state =
                    SearchSegment.stores,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentButton extends ConsumerWidget {
  final String label;

  /// Null until the count is known. The button renders the label alone rather
  /// than a zero it would have to take back a frame later.
  final String? count;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    // A filled accent surface carries navy content, never white.
    final ink = selected ? AgoraTokens.onAccent : colorScheme.onSurface;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AgoraTokens.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref.localizedStyle(AgoraTokens.label13).copyWith(
                            color: ink,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w600,
                          ),
                    ),
                  ),
                  if (count != null) ...<Widget>[
                    const SizedBox(width: 6),
                    Text(
                      count!,
                      maxLines: 1,
                      textDirection: TextDirection.ltr,
                      style: AgoraTokens.numerals(AgoraTokens.label13).copyWith(
                        fontWeight: FontWeight.w900,
                        color: selected ? ink : AgoraTokens.accentOn(context),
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

/// Pins the segmented control while the results scroll under it.
///
/// The counts are the screen's answer to "which am I browsing"; scrolling
/// them off the top would take the answer away exactly when the list gets
/// long enough for the question to matter.
class SearchSegmentsHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double extent;
  final Widget child;

  const SearchSegmentsHeaderDelegate({
    required this.extent,
    required this.child,
  });

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SizedBox(height: extent, child: child),
    );
  }

  @override
  bool shouldRebuild(SearchSegmentsHeaderDelegate oldDelegate) =>
      oldDelegate.extent != extent || oldDelegate.child != child;
}
