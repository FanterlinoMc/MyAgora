// One product's row on the checkout list — spec 2e, "thumb 52 r12".
//
// The file keeps its old name because the parent's task names it; the class no
// longer does. `ProductWidget` used to be the direct-checkout path's *whole*
// product panel — a 210px image, a description and a price — sitting beside a
// completely different card for the cart path. The two paths now render the
// same row (see `checkout_data.dart`), because "how did this product get here"
// is not something a shopper checking out should be able to see.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../../Notification/commerce_ui.dart';
import '../checkout_data.dart';
import 'checkout_metrics.dart';
import 'money_text.dart';

/// Gap between the thumbnail and the text column, and between the price and
/// the quantity beside it.
///
/// [AgoraTokens.s10] is the spec's own rhythm step; the 8 is the tighter gap
/// inside a single line of type, where a 10 would read as a column break.
const double _thumbGap = AgoraTokens.s10;
const double _priceToQuantityGap = 8;

/// Leading when the multiplier drops onto its own run under the figure.
const double _multiplierRunGap = 2;

/// How far the "2 × 500" multiplier may grow with the text setting — the same
/// ceiling `MoneyText` puts on the figure it sits beside, and the same one
/// 4c's summary line uses for the identical string.
const double _multiplierMaxScale = 1.3;

/// Vertical rhythm inside the text column. Below the spec's spacing scale
/// because this is leading between three lines of one paragraph, not spacing
/// between blocks — the same reasoning `DiscoveryProductCard` states for its
/// own 8 / 2 / 6.
const double _nameToMeta = 2;
const double _metaToPrice = 6;

/// One line of the checkout list.
class CheckoutProductRow extends ConsumerWidget {
  const CheckoutProductRow({super.key, required this.line});

  final CheckoutLine line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          width: AgoraTokens.logoTile52,
          height: AgoraTokens.logoTile52,
          child: AdaptiveRemoteImage(
            imageUrl: line.photoUrl,
            // Stated rather than left to the widget's default, which is a
            // different radius and would cut a second, mismatched corner.
            borderRadius: BorderRadius.circular(AgoraTokens.r12),
            placeholderIcon: Icons.shopping_bag_outlined,
            errorIcon: Icons.broken_image_outlined,
          ),
        ),
        const SizedBox(width: _thumbGap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                CommerceFallbacks.productName(line.name, localizations: l10n),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                // The shopper order card's item name (title15).
                style: ref
                    .localizedStyle(AgoraTokens.title15)
                    .copyWith(color: colorScheme.onSurface),
              ),
              const SizedBox(height: _nameToMeta),
              Text(
                // "Store name · delivery". `product_type` is the only
                // fulfilment fact the schema holds per item; the design's
                // delivery window does not exist and is not invented here.
                _metaLine(l10n),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(checkoutSmallStyle)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: _metaToPrice),
              // A `Wrap`, not a `Row` with an `Expanded` figure. Both children
              // are money; a price that ellipsises is a wrong price ("1,17…"
              // reads as a number), so when the pair cannot share the 196 a
              // 320 phone leaves this column the multiplier takes its own run
              // rather than squeezing the figure. Same shape, same reason, as
              // 4c's `_SummaryLine`.
              Wrap(
                spacing: _priceToQuantityGap,
                runSpacing: _multiplierRunGap,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  MoneyText(
                    // THE LINE TOTAL — what these units cost together, which
                    // is the figure that reconciles with the subtotal on the
                    // bar below and with 4c's summary. The unit price is not
                    // lost: above one unit the multiplier beside it spells out
                    // "2 × 500", so neither figure can be read as the other,
                    // and at one unit the two ARE the same number and the row
                    // is the spec's own "500 · × 1". This used to print the
                    // unit price with only "× 2" beside it, leaving the
                    // shopper to do the multiplication before they could check
                    // what they were about to pay.
                    amount: line.lineTotal,
                    numeralStyle: AgoraTokens.numeral17,
                    currencyStyle: AgoraTokens.label115.copyWith(fontSize: 10),
                    // Ink, not plum: in the redesign plum marks actions and
                    // links, and money is printed in `onSurface`, as on the
                    // shopper's order card and this page's totals.
                    color: colorScheme.onSurface,
                  ),
                  Text(
                    _multiplier(l10n),
                    maxLines: 1,
                    // A multiplier beside a price, not prose: Western digits
                    // and left-to-right in both languages, so "2 × 500" cannot
                    // render as "500 × 2" on the Arabic composition.
                    textDirection: TextDirection.ltr,
                    // Capped where the figure it stands beside is capped
                    // (`MoneyText` clamps at the same 1.3). Unclamped, a
                    // "2 × 100,000" at a 3× text setting is wider than the
                    // whole column.
                    textScaler: MediaQuery.textScalerOf(context)
                        .clamp(maxScaleFactor: _multiplierMaxScale),
                    style: AgoraTokens.numerals(AgoraTokens.label12)
                        .copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
              if (line.blockedReason != null) ...<Widget>[
                const SizedBox(height: _metaToPrice),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.error_outline_rounded,
                      size: AgoraTokens.icon15,
                      color: colorScheme.error,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        // The repository's verdict, in the reader's
                        // language: the condition `marketplace_checkout`
                        // would reject the order on.
                        cartBlockedLabel(l10n, line),
                        style: ref
                            .localizedStyle(checkoutSmallStyle)
                            .copyWith(color: colorScheme.error),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// "× 1", or "2 × 500" once there is more than one unit.
  ///
  /// Identical to the rule 4c's `_SummaryLine` states, because the figure
  /// beside it is now the same figure: with one unit the line total is the
  /// unit price and "× 1" is the whole story; above one, the unit price has to
  /// be named or "1,000" beside "× 2" is ambiguous.
  String _multiplier(AppLocalizations l10n) {
    if (line.quantity == 1) return l10n.checkoutLineQuantity(latinInt(1));
    return '${latinInt(line.quantity)} × ${latinPrice(line.unitPrice)}';
  }

  /// "Store name · delivery", or the store's name alone when it is all we
  /// have. A separator with nothing before it reads as a missing field.
  String _metaLine(AppLocalizations l10n) {
    final fulfilment =
        line.isDelivery ? l10n.checkoutLineDelivery : l10n.checkoutLinePickup;
    final store = line.storeName.trim();
    if (store.isEmpty) return fulfilment;
    return '$store · $fulfilment';
  }
}
