import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
// `latinInt` only — a Western-digit formatter, nothing to do with rank.
import '../../explore/components/ranked_formatting.dart';
import '../search_providers.dart';

/// Spec 9a: the field is 44 high on the phone.
const double kSearchFieldHeight = 44;

/// The field — spec 9a: "height 44, radius 12, surface fill, border
/// rgba(143,203,238,.20), padding 0 13, gap 10 · search Outlined 20 accent ·
/// query 500 15/1 ink · close Filled 19 ink-muted".
///
/// `close` clears the query and returns to the pre-typing state; it does not
/// dismiss the screen — that is the back arrow's job.
class SearchQueryField extends ConsumerWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  /// A minimum, not a fixed height: at a large text scale a fixed box would
  /// clip the line the user is typing. The desktop header passes 3b's 38/r11.
  final double minHeight;
  final double radius;

  const SearchQueryField({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.onClear,
    this.minHeight = kSearchFieldHeight,
    this.radius = AgoraTokens.r12,
  });

  static const TextStyle _queryStyle =
      TextStyle(fontSize: 15, fontWeight: FontWeight.w500, height: 1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final accent = AgoraTokens.accentOn(context);

    final queryStyle =
        ref.localizedStyle(_queryStyle).copyWith(color: colorScheme.onSurface);
    final lineHeight = MediaQuery.textScalerOf(context)
            .scale(queryStyle.fontSize ?? 15) *
        (queryStyle.height ?? 1);
    // Centres the line in the box at any scale, never collapsing to nothing.
    final verticalPad = math.max(6.0, (minHeight - lineHeight) / 2);
    final hasText = controller.text.isNotEmpty;

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide(color: AgoraTokens.ruleOn(context, 0.20)),
    );

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        cursorColor: accent,
        style: queryStyle,
        decoration: InputDecoration(
          isDense: true,
          contentPadding: EdgeInsetsDirectional.fromSTEB(
            0,
            verticalPad,
            hasText ? 0 : 13,
            verticalPad,
          ),
          hintText: l10n.searchSplitHint,
          hintStyle:
              queryStyle.copyWith(color: AgoraTokens.metaInkOn(context)),
          prefixIcon: Padding(
            padding: const EdgeInsetsDirectional.only(start: 13, end: 10),
            child: Icon(Icons.search_outlined, size: 20, color: accent),
          ),
          prefixIconConstraints: const BoxConstraints(),
          suffixIcon: hasText
              ? Tooltip(
                  message: l10n.searchClearQuery,
                  child: Semantics(
                    button: true,
                    label: l10n.searchClearQuery,
                    excludeSemantics: true,
                    child: InkResponse(
                      onTap: onClear,
                      radius: kSearchFieldHeight / 2,
                      // A 44 target around a 19 glyph.
                      child: SizedBox(
                        width: kSearchFieldHeight,
                        height: kSearchFieldHeight,
                        child: Icon(
                          Icons.close,
                          size: 19,
                          color: AgoraTokens.metaInkOn(context),
                        ),
                      ),
                    ),
                  ),
                )
              : null,
          suffixIconConstraints: const BoxConstraints(
            minWidth: kSearchFieldHeight,
            minHeight: kSearchFieldHeight,
          ),
          filled: true,
          fillColor: AgoraTokens.controlSurfaceOn(context),
          border: border,
          enabledBorder: border,
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(radius),
            borderSide: BorderSide(
              color: accent,
              width: AgoraTokens.focusRingWidth,
            ),
          ),
        ),
      ),
    );
  }
}

/// The tray's height at the user's current text scale. Derived rather than
/// fixed: the 34px button clips its own label at a large text scale.
double searchSegmentsTrayHeight(BuildContext context) {
  final labelHeight = MediaQuery.textScalerOf(context).scale(13) * 1.35;
  final button = math.max(AgoraTokens.segmentedButtonHeight, labelHeight + 14);
  return button + AgoraTokens.segmentedTrayPad * 2;
}

/// A result count in Western digits, or null while it is unknown.
///
/// [atLimit] appends a "+": the server has another page after the rows loaded
/// (feature 8's paging), so the list has not counted everything. The number
/// is still the exact length of the list on screen — the "+" says there are
/// more than it — never an estimate.
String? searchCountLabel(int? count, {bool atLimit = false}) {
  if (count == null) return null;
  return atLimit ? '${latinInt(count)}+' : latinInt(count);
}

/// Spec 9a's "{n} items" — `400 12.5/1 ink-muted`, one line. On the Stores
/// half the same slot reads "{n} stores": it always counts what is on screen.
///
/// The number is its own span in Western digits (`AgoraTokens.numerals`),
/// isolated LTR so a "200+" keeps its "+" on the right inside an Arabic
/// sentence; the words around it take the Arabic type treatment.
class SearchResultCount extends ConsumerWidget {
  final int? count;
  final bool atLimit;
  final SearchSegment segment;

  const SearchResultCount({
    super.key,
    required this.count,
    required this.segment,
    this.atLimit = false,
  });

  static const TextStyle _style =
      TextStyle(fontSize: 12.5, fontWeight: FontWeight.w400, height: 1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = count;
    if (n == null) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final color = AgoraTokens.metaInkOn(context);
    final formatted = searchCountLabel(n, atLimit: atLimit)!;

    // The sentence is built around a marker so the digits can be styled as a
    // span of their own; the singular forms carry no number and no marker.
    const marker = '\uE000';
    final sentence = segment == SearchSegment.products
        ? l10n.searchGridItems(n, marker)
        : l10n.searchGridStores(n, marker);
    final parts = sentence.split(marker);

    return Text.rich(
      TextSpan(
        style: ref.localizedStyle(_style).copyWith(color: color),
        children: <InlineSpan>[
          TextSpan(text: parts.first),
          if (parts.length > 1) ...<InlineSpan>[
            TextSpan(
              // LEFT-TO-RIGHT ISOLATE … POP DIRECTIONAL ISOLATE, as escapes:
              // the literal code points trip the analyzer's bidi warning.
              text: '\u2066$formatted\u2069',
              style: AgoraTokens.numerals(_style).copyWith(color: color),
            ),
            TextSpan(text: parts.sublist(1).join()),
          ],
        ],
      ),
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// Products | Stores.
///
/// Kept from 1c (spec 9a is silent on it), without the counts it used to
/// wear: 9a's meta row carries the one count on the screen, for whichever half
/// is showing.
class SearchSegments extends ConsumerWidget {
  const SearchSegments({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final selected = ref.watch(searchSegmentProvider);

    return Container(
      height: searchSegmentsTrayHeight(context),
      padding: const EdgeInsets.all(AgoraTokens.segmentedTrayPad),
      decoration: BoxDecoration(
        color: AgoraTokens.controlSurfaceOn(context),
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        border: Border.all(color: AgoraTokens.ruleOn(context, 0.18)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _SegmentButton(
              label: l10n.searchSegmentProducts,
              selected: selected == SearchSegment.products,
              onTap: () => ref.read(searchSegmentProvider.notifier).state =
                  SearchSegment.products,
            ),
          ),
          const SizedBox(width: AgoraTokens.segmentedTrayPad),
          Expanded(
            child: _SegmentButton(
              label: l10n.searchSegmentStores,
              selected: selected == SearchSegment.stores,
              onTap: () => ref.read(searchSegmentProvider.notifier).state =
                  SearchSegment.stores,
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends ConsumerWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        // A filled accent surface carries navy content, never white.
        color: selected ? AgoraTokens.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 8),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref.localizedStyle(AgoraTokens.label13).copyWith(
                      color: selected
                          ? AgoraTokens.onAccent
                          : AgoraTokens.chipInkOn(context),
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
