// A sum of money, rendered the one way this app renders money.
//
// Every figure on screen 2e goes through here, so a price on an item line and
// the total on the pinned bar cannot end up formatted two different ways —
// which is what the old checkout did (`toStringAsFixed(2)` with a bare 'EGP'
// in four places, `NumberFormat.currency` in a fifth).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../l10n/app_localizations.dart';
import '../checkout_data.dart';

/// How far a money figure is allowed to grow with the reader's text setting.
///
/// 1.3 is the usual ceiling for a fixed-width element, and these numerals
/// start at 17–22 at weight 900 — large and heavy before any scaling. Above
/// this the figure stops growing rather than pushing its label out of the row.
const double _maxScaleFactor = 1.3;

/// "1,140 EGP" — Western digits at weight 900, currency word localised.
///
/// The spec keeps prices and rank numerals in Western digits in both languages
/// (`AgoraTokens.numerals`), so the numeral is pinned to Roboto and the line is
/// laid out `ltr` regardless of the ambient direction. In Arabic the currency
/// word is Arabic ("ج.م") and still sits after the number, which is how prices
/// are written on Egyptian shelf tickets.
class MoneyText extends ConsumerWidget {
  const MoneyText({
    super.key,
    required this.amount,
    required this.numeralStyle,
    this.currencyStyle,
    this.color,
    this.textAlign,
  });

  final double amount;

  /// One of the `AgoraTokens.numeral*` styles. Wrapped in
  /// [AgoraTokens.numerals] here, so callers pass the plain token.
  final TextStyle numeralStyle;

  /// The currency word's style. Defaults to [AgoraTokens.label115], localised.
  final TextStyle? currencyStyle;

  final Color? color;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final numerals = AgoraTokens.numerals(numeralStyle);

    return Text.rich(
      textScaler: MediaQuery.textScalerOf(context).clamp(
        // A ceiling, not a freeze. A price still grows with the reader's text
        // setting — it is the one thing on this screen they most need to read
        // — but it stops before it eats the row it shares with its label. The
        // figure is a non-flex child of that row (see `CheckoutMoneyRow`), so it is
        // laid out against unbounded width and would otherwise take the space
        // the label needs and turn the remainder negative.
        //
        // This bounds growth from the TEXT SCALE only. Growth from the VALUE
        // — a six-figure total, a longer currency word — is bounded by the
        // caller's `ConstrainedBox` + `FittedBox`, because no scaler ceiling
        // can see how many digits a number has.
        maxScaleFactor: _maxScaleFactor,
      ),
      TextSpan(
        children: <InlineSpan>[
          TextSpan(text: latinPrice(amount), style: numerals),
          const TextSpan(text: ' '),
          TextSpan(
            text: l10n.egp,
            style: ref.localizedStyle(currencyStyle ?? AgoraTokens.label115),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: textAlign,
      // Pinned to the number's own direction. A price is a number followed by
      // a currency word, and mirroring the pair in Arabic would put the word
      // in front of the digits.
      textDirection: TextDirection.ltr,
      // Pinned, not inherited. With only a colour in `style`, the strut would
      // come from the ambient `DefaultTextStyle`, and a theme whose body text
      // is taller than this numeral would grow the line past the height the
      // totals bar reserves for it — an overflow no analyzer can see.
      strutStyle: StrutStyle.fromTextStyle(numerals, forceStrutHeight: true),
      style: TextStyle(color: color ?? Theme.of(context).colorScheme.onSurface),
    );
  }
}
