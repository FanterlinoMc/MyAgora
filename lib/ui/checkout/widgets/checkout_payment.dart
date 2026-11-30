// Step 3 of screen 2e — payment.
//
// "Payment states plainly that cash on delivery is the only live method"
// (spec 2e). There is no chooser here because there is nothing to choose:
// both order paths in `order_repository.dart` send `paymentMethod: 'cash'`,
// and `marketplace_checkout` defaults the column to 'cash'.
//
// What was here before was a full card form — holder name, card number, expiry
// and CVC, each with a validator — writing into `CheckoutProvider`'s
// controllers, which nothing ever read. Four fields that took a card number
// and threw it away, on the screen where money changes hands. That is the
// decorative-control class the brief bans, and it is deleted rather than
// restyled.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import 'checkout_metrics.dart';
import 'checkout_step.dart';

/// Step 3 — how it is paid for.
class CheckoutPayment extends ConsumerWidget {
  const CheckoutPayment({super.key, required this.number});

  final int number;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return CheckoutStep(
      number: number,
      title: l10n.checkoutStepPayment,
      // Settled, not pending: there is one method and it is already the one
      // this order will use.
      isComplete: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.payments_outlined,
            size: AgoraTokens.icon19,
            // The theme's primary, so a custom colour theme carries here too
            // (`accentOn` was a fixed plum).
            color: colorScheme.primary,
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Text(
              l10n.checkoutCashOnly,
              style: ref
                  .localizedStyle(checkoutBodyStyle)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}
