// The checkout list — spec 2e, "Item card pad 12 r16 · 1px split rule".
//
// One card holding every line, not one card per product. That is what the
// spec draws and it is also what the order is: `marketplace_checkout` refuses
// a cart spanning two stores, so these items ship together or not at all, and
// two separate cards would suggest two separate decisions.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/design_tokens.dart';
import '../checkout_data.dart';
import 'product_widget.dart';

/// Spec 2e: "Item card pad 12".
///
/// 12 is below the spec's spacing rhythm (10 · 14 · 16 · 18 · 22 · 26) and is
/// deliberately not added to `AgoraTokens`: it is one card's inset on one
/// screen, and `AgoraTokens.mobileGridGap` is already 12 in an unrelated role.
/// Screen 2g set this precedent with its own `_editChipPadHorizontal`.
const double _itemCardPad = 12;

/// Air on either side of a split rule, so two lines read as separated rather
/// than as one line with a stripe through it.
const double _splitRuleGap = _itemCardPad;

/// Every product in this checkout, in one card.
class CartProductWidget extends ConsumerWidget {
  const CartProductWidget({super.key, required this.lines});

  final List<CheckoutLine> lines;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    final children = <Widget>[];
    for (var i = 0; i < lines.length; i++) {
      if (i > 0) {
        children.add(const SizedBox(height: _splitRuleGap));
        children.add(
          Divider(
            height: AgoraTokens.hairlineWidth,
            thickness: AgoraTokens.hairlineWidth,
            // A themed page surface, so the theme's rule — the flat
            // `AgoraTokens.hairline` is a light-blue overlay for the spec's
            // navy signage and computes to roughly 1.05:1 on a light page.
            color: AgoraTokens.hairlineOn(context),
          ),
        );
        children.add(const SizedBox(height: _splitRuleGap));
      }
      children.add(CheckoutProductRow(line: lines[i]));
    }

    return Container(
      padding: const EdgeInsetsDirectional.all(_itemCardPad),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(color: AgoraTokens.hairlineOn(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}
