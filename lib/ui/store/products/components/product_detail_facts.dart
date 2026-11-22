// Two small facts about a product that both compositions state the same way:
// how much of it is left, and how it reaches the shopper.
//
// Moved out of `detail_page.dart` unchanged so screen 1d and screen 4a render
// them from one definition — a stock line that said "Only 3 left" on a phone
// and "In stock" on a laptop would be describing one product two ways.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Models/product.dart';
import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
import 'product_detail_data.dart';

/// "In stock", "Only 3 left", or "Out of stock" — spec 1d, "stock label 11/600".
class ProductStockLine extends ConsumerWidget {
  final ProductModel product;

  const ProductStockLine({super.key, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final soldOut = productIsSoldOut(product);
    final lowStock = productIsLowStock(product);

    final String label;
    if (soldOut) {
      label = ref.l((l) => l.outOfStock);
    } else if (lowStock) {
      label = ref.l((l) => l.onlyNLeft(productEffectiveStock(product)));
    } else {
      label = ref.l((l) => l.productInStock);
    }

    // Scarcity and absence are the two states worth colouring. "In stock" is
    // the default and does not need to shout — and a green would fail contrast
    // on the light theme's page anyway.
    final colour = soldOut || lowStock
        ? theme.colorScheme.error
        : theme.colorScheme.onSurfaceVariant;

    return Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: ref.localizedStyle(AgoraTokens.label11).copyWith(color: colour),
    );
  }
}

/// What happens after the order — "Delivery" or "In-store pickup".
///
/// The spec writes "Delivery 2–4 days". Nothing in this schema records a
/// delivery window, so the chip states the fulfilment method the row does
/// record and stops there rather than inventing an interval a shopper would
/// hold the seller to.
class ProductFulfilmentChip extends ConsumerWidget {
  final ProductModel product;

  const ProductFulfilmentChip({super.key, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final inStore = product.productType.trim().toUpperCase() == 'IN_STORE';

    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 12,
        vertical: 7,
      ),
      // Mint as a surface only: the brand tint (`--brand-tint`) with ink on
      // it, no border.
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.r9),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            inStore ? Icons.storefront_outlined : Icons.local_shipping_outlined,
            size: AgoraTokens.icon15,
            color: theme.colorScheme.onSecondaryContainer,
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              productFulfilmentLabel(l10n, product),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref.localizedStyle(AgoraTokens.label125).copyWith(
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
