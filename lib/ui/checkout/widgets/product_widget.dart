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
import 'money_text.dart';

/// Gap between the thumbnail and the text column, and between the price and
/// the quantity beside it.
///
/// [AgoraTokens.s10] is the spec's own rhythm step; the 8 is the tighter gap
/// inside a single line of type, where a 10 would read as a column break.
const double _thumbGap = AgoraTokens.s10;
const double _priceToQuantityGap = 8;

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
                style: ref
                    .localizedStyle(AgoraTokens.title14)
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
                    .localizedStyle(AgoraTokens.label115)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: _metaToPrice),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: <Widget>[
                  // The price takes the room and ellipsises under pressure;
                  // the quantity beside it is two glyphs and never shrinks.
                  Expanded(
                    child: MoneyText(
                      // Unit price, not the line total: the quantity is
                      // printed right beside it, and a "1,000 × 2" whose
                      // first number is already doubled is a lie a shopper
                      // has no way to catch.
                      amount: line.unitPrice,
                      numeralStyle: AgoraTokens.numeral17,
                      currencyStyle:
                          AgoraTokens.label115.copyWith(fontSize: 10),
                      color: AgoraTokens.accentOn(context),
                    ),
                  ),
                  const SizedBox(width: _priceToQuantityGap),
                  Text(
                    l10n.checkoutLineQuantity(latinInt(line.quantity)),
                    maxLines: 1,
                    // A multiplier beside a price, not prose: Western digits
                    // and left-to-right in both languages, so "× 2" cannot
                    // render as "2 ×" on the Arabic composition.
                    textDirection: TextDirection.ltr,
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
                        // The repository's own sentence, not a paraphrase:
                        // it is the same one `marketplace_checkout` would
                        // reject the order with.
                        line.blockedReason!,
                        style: ref
                            .localizedStyle(AgoraTokens.label115)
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
