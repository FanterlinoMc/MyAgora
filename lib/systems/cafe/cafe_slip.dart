// CAFÉ BAR SLIP — 80 mm / 302 px (spec §5E, anchor #slip).
//
// ONE JOB. The bar reads it, makes the drinks, and throws it away. It is not a
// bill: "BAR SLIP — NOT A RECEIPT" sits directly under the shop name, verbatim
// (§8), because a café that hands this to a guest has handed them something
// that looks like a receipt and is not — the tab is settled in cash at the
// counter, at its own total.
//
// WHAT IT PRINTS, AND WHERE EVERY FIGURE COMES FROM. The slip re-reads the TAB
// (`cafeTableTabProvider`) and prints the round the server recorded. It never
// prints what the till punched: the client sends no prices, `pos_submit_order`
// prices each line from `products`, and a slip that showed the menu's price
// would be a different number from the one the counter will charge. That is
// the spec's "price frozen at send" (§6.1) made structural rather than
// promised — including on a REPRINT, which reads the same recorded round
// however long afterwards.
//
// WHEN THERE IS NO ROUND. `20260920_cafe_rounds.sql` is not applied, so today
// every tab arrives as ONE synthetic round. The slip then prints the tab as
// one round and SAYS SO (`cafeRoundsNotOnBody`) instead of inventing a round
// number and a send time it does not have.
//
// THE KITCHEN NOTE IS BOXED IN A 1.5 px RULE. §5E names it as the line that
// gets missed, so it is not a paragraph among paragraphs: it is a box with a
// heavier rule than any other rule on the slip.
//
// TYPE — THE ONE DECISION WORTH WRITING DOWN. §3.2 says "slip in
// ui-monospace", and no monospace family is bundled (`pubspec.yaml` is
// platform's, and a team does not add a font). So:
//   * the COLUMNS — quantity, price, the rules that align with them — use the
//     platform's generic monospace, where alignment is the whole point;
//   * the WORDS — the shop name, the verbatim lines, the labels — go through
//     `cafeProse`, so Arabic keeps Alexandria and its taller line box rather
//     than falling back to whatever the platform picks for a generic mono,
//     which has no Arabic at all.
// Digits stay Western in both languages, as everywhere else (§I), because the
// STRINGS are built that way (`latinInt`, `latinPrice`) — not because a family
// is pinned over them.
//
// `cafeProse` rather than `ref.localizedStyle` since the Arabic pass
// (2026-09-21): `AgoraTokens.arabic` takes 2 px off, which rendered the slip's
// labels at 9.5 px, and §I asks for the opposite. The CURRENCY WORD on the
// running-tab line moved out of the mono span at the same time, for the reason
// two paragraphs up; the figure beside it stayed mono so the column still
// lines up with the prices above.
//
// NO PRINTER. Nothing in this app talks to a thermal printer, so the slip is
// drawn on screen and the print control says why it is disabled rather than
// pretending. Wiring a printer is a platform job with a real device behind it.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Widgets/cafe_palette.dart';
import '../../Widgets/design_tokens.dart';
// No `localization_helper` import any more: every style on this file goes
// through `cafeProse` (`cafe_floor_parts.dart`), which owns the locale call.
import '../../l10n/app_localizations.dart';
import '../../ui/checkout/checkout_data.dart' show latinInt, latinPrice;
import '../providerstable_providers.dart';
import '../table_models.dart';
import 'cafe_floor_core.dart';
import 'cafe_floor_parts.dart';
import 'cafe_floor_providers.dart';
import 'cafe_till_core.dart';

/// The slip's paper width: 80 mm at the density the design file draws it.
const double cafeSlipWidth = 302;

/// The platform's generic monospace. Named once, so the day a face is bundled
/// there is a single line to change.
const List<String> cafeSlipMonoFallback = <String>[
  'Courier New',
  'Roboto Mono',
  'monospace',
];

TextStyle cafeSlipMono({
  required Color color,
  double size = 12,
  FontWeight weight = FontWeight.w400,
  double height = 1.35,
}) =>
    TextStyle(
      fontFamily: 'monospace',
      fontFamilyFallback: cafeSlipMonoFallback,
      fontSize: size,
      fontWeight: weight,
      height: height,
      color: color,
    );

/// Show the slip for a table's newest round, or for [roundId] on a reprint.
void showCafeSlip(
  BuildContext context, {
  required String storeId,
  required String tableId,
  String? roundId,
}) {
  showDialog<void>(
    context: context,
    barrierColor: CafePalette.warm.dark.withValues(alpha: 0.4),
    builder: (dialogContext) => CafeSurface(
      child: Builder(
        builder: (context) {
          final palette = CafePalette.of(context);
          return Dialog(
            backgroundColor: palette.page,
            // Flat, per the redesign: no M3 surface tint and no lift.
            surfaceTintColor: palette.page,
            elevation: 0,
            insetPadding: const EdgeInsets.all(AgoraTokens.s22),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: cafeSlipWidth + AgoraTokens.s22 * 2,
              ),
              child: CafeSlipSheet(
                storeId: storeId,
                tableId: tableId,
                roundId: roundId,
              ),
            ),
          );
        },
      ),
    ),
  );
}

/// The slip, its caption and its two controls.
class CafeSlipSheet extends ConsumerWidget {
  const CafeSlipSheet({
    super.key,
    required this.storeId,
    required this.tableId,
    this.roundId,
  });

  final String storeId;
  final String tableId;
  final String? roundId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final tabAsync =
        ref.watch(cafeTableTabProvider((storeId: storeId, tableId: tableId)));
    final settings = ref.watch(cafeShopSettingsProvider(storeId)).value;

    // The table's number and zone. A lookup, never string surgery on the id
    // (pos map, "The table's number is a lookup").
    var tableNumber = '';
    var zone = '';
    for (final table
        in ref.watch(tablesProvider).value ?? const <CoffeeShopTable>[]) {
      if (table.id != tableId) continue;
      tableNumber = table.tableNumber;
      zone = table.zone;
    }

    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          tabAsync.when(
            // The slip is usually opened one frame after a send, so the tab
            // is still arriving. That is LOADING, never "no tab open".
            loading: () => SizedBox(
              height: 160,
              child: Center(
                child: CircularProgressIndicator(color: palette.accent),
              ),
            ),
            error: (error, stack) => _SlipMessage(
              message: l10n.posFloorOrdersFailed,
            ),
            data: (state) {
              final tab = state.tab;
              if (tab == null) {
                return _SlipMessage(message: l10n.cafeNoTabOpen);
              }
              return CafeSlip(
                shopName: (settings?.name ?? '').trim(),
                tableNumber: tableNumber,
                zone: zone,
                tab: tab,
                round: cafeSlipRound(tab, roundId: roundId),
              );
            },
          ),
          const SizedBox(height: AgoraTokens.s14),
          Row(
            children: <Widget>[
              Expanded(
                child: CafeButton(
                  label: l10n.cafeQrPrint,
                  compact: true,
                  expand: true,
                  disabledReason: l10n.cafeSlipPrintUnavailable,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: CafeButton(
                  label: l10n.close,
                  compact: true,
                  expand: true,
                  tone: CafeButtonTone.primary,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The slip itself: 302 px of paper.
class CafeSlip extends ConsumerWidget {
  const CafeSlip({
    super.key,
    required this.shopName,
    required this.tableNumber,
    required this.zone,
    required this.tab,
    required this.round,
  });

  final String shopName;
  final String tableNumber;
  final String zone;
  final CafeTab tab;

  /// The round being printed, or null when the tab carries none at all.
  final CafeRound? round;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final printed = round;
    final synthetic = printed == null || printed.synthetic;
    final served = cafeServedRounds(tab);

    return Container(
      width: cafeSlipWidth,
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusBadge),
        border: Border.all(
          color: palette.hairline(0.14),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (shopName.isNotEmpty)
            Text(
              shopName,
              textAlign: TextAlign.center,
              style: cafeProse(ref, AgoraTokens.title15)
                  .copyWith(color: palette.ink),
            ),
          const SizedBox(height: 2),
          // §8, verbatim, directly under the shop name.
          Text(
            l10n.cafeSlipNotAReceipt,
            textAlign: TextAlign.center,
            style: cafeProse(ref, CafeType.label)
                .copyWith(color: palette.ink, fontWeight: FontWeight.w900),
          ),
          const _SlipRule(),

          // The table number is the biggest thing on the paper: 700 44/1.
          Text(
            tableNumber.trim().isEmpty
                ? l10n.posFloorUnnumbered
                : l10n.posFloorTableNumber(tableNumber.trim()),
            textAlign: TextAlign.center,
            // §3.2 pins "700 44/1" for this line, and §9 asks in the same
            // breath that Alexandria's taller line box is not clipped. Both
            // branches are localised phrases ("Table 12", "طاولة بلا رقم"), so
            // [cafeFigured] keeps Roboto's 44/1 in Latin and opens the leading
            // in Arabic without taking Alexandria off the word.
            style: cafeFigured(
              ref,
              TextStyle(
                fontSize: tableNumber.trim().isEmpty ? 22 : 44,
                fontWeight: FontWeight.w700,
                height: 1,
                color: palette.ink,
              ),
            ),
          ),
          const SizedBox(height: 6),

          // Round · zone · time, then the server. Every part that cannot be
          // sourced is left out rather than filled in.
          Text(
            <String>[
              if (!synthetic) l10n.cafeRoundNumber(latinInt(printed.number)),
              if (zone.trim().isNotEmpty) zone.trim(),
              if (printed != null)
                cafeClockTime(context, printed.sentAt)
              else
                cafeClockTime(context, tab.openedAt),
            ].join(' · '),
            textAlign: TextAlign.center,
            style: cafeProse(ref, CafeType.label)
                .copyWith(color: palette.inkSecondary),
          ),
          if ((tab.serverName ?? '').trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              '${l10n.cafeSlipServer}: ${tab.serverName!.trim()}',
              textAlign: TextAlign.center,
              style: cafeProse(ref, CafeType.label)
                  .copyWith(color: palette.inkMuted),
            ),
          ],
          if (printed != null && printed.source == CafeRoundSource.qr) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              l10n.cafeOrderedByQr,
              textAlign: TextAlign.center,
              style: cafeProse(ref, CafeType.label)
                  .copyWith(color: palette.accentDeep),
            ),
          ],
          if (synthetic) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              l10n.cafeRoundsNotOnBody,
              textAlign: TextAlign.center,
              style: cafeProse(ref, CafeType.label)
                  .copyWith(color: palette.inkDim),
            ),
          ],
          const _SlipRule(),

          // The lines, with their modifiers indented under them.
          if (printed == null || printed.lines.isEmpty)
            Text(
              l10n.posOrderNoLines,
              style: cafeProse(ref, CafeType.label)
                  .copyWith(color: palette.inkMuted),
            )
          else
            for (final line in printed.lines) _SlipLine(line: line),

          // THE KITCHEN NOTE, boxed in a 1.5 px rule (§5E).
          if ((printed?.note ?? '').trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: AgoraTokens.s10),
            Container(
              width: double.infinity,
              padding: const EdgeInsetsDirectional.all(AgoraTokens.s10),
              decoration: BoxDecoration(
                border: Border.all(color: palette.ink, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    l10n.cafeSlipKitchenNote,
                    style: cafeProse(ref, CafeType.label)
                        .copyWith(
                          color: palette.ink,
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    printed!.note!.trim(),
                    style: cafeProse(ref, CafeType.body)
                        .copyWith(color: palette.ink),
                  ),
                ],
              ),
            ),
          ],
          const _SlipRule(),

          // FOOTER (§5E): what is already served, the running tab, and the
          // one line that must ship word for word.
          Text(
            served.isEmpty
                ? (synthetic
                    ? l10n.cafeSlipServedUnknown
                    : l10n.cafeSlipNothingServedYet)
                : l10n.cafeSlipAlreadyServed(
                    served
                        .map((round) =>
                            l10n.cafeRoundNumber(latinInt(round.number)))
                        .join(' · '),
                  ),
            style: cafeProse(ref, CafeType.label)
                .copyWith(color: palette.inkMuted),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.cafeSlipRunningTab,
                  style: cafeProse(ref, CafeType.label)
                      .copyWith(color: palette.ink),
                ),
              ),
              // The figure stays monospaced so it lines up with the prices in
              // `_SlipLine` above it; the CURRENCY WORD does not, because this
              // file's own rule is that words never go into a generic
              // monospace — it has no Arabic at all. `ltr` and the order of
              // the two spans are `MoneyText`'s, deliberately: one suite may
              // not render money two ways in Arabic.
              Text.rich(
                TextSpan(
                  children: <InlineSpan>[
                    TextSpan(
                      text: latinPrice(tab.totalDue),
                      style: cafeSlipMono(
                        color: palette.ink,
                        size: 15,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const TextSpan(text: ' '),
                    TextSpan(
                      text: l10n.egp,
                      style: cafeProse(ref, CafeType.label),
                    ),
                  ],
                ),
                maxLines: 1,
                textDirection: TextDirection.ltr,
                style: TextStyle(color: palette.ink),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // §8, verbatim.
          Text(
            l10n.cafeSlipPayAtCounter,
            textAlign: TextAlign.center,
            style: cafeProse(ref, CafeType.label)
                .copyWith(color: palette.ink),
          ),
        ],
      ),
    );
  }
}

/// One line: quantity, name, price — and its modifiers indented under it.
class _SlipLine extends ConsumerWidget {
  const _SlipLine({required this.line});

  final CafeRoundLine line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final options = line.options
        .map((option) => option.name.trim())
        .where((name) => name.isNotEmpty)
        .toList();

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // The quantity column is fixed and monospaced, so a column of
              // lines reads as a column.
              SizedBox(
                width: 26,
                child: Text(
                  latinInt(line.quantity),
                  style: cafeSlipMono(
                    color: palette.ink,
                    size: 14,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  line.name.trim().isEmpty
                      ? l10n.posOrderItemsColumn
                      : line.name.trim(),
                  style: cafeProse(ref, CafeType.body)
                      .copyWith(color: palette.ink),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                latinPrice(line.subtotal),
                style: cafeSlipMono(color: palette.ink, size: 13),
              ),
            ],
          ),
          // Modifiers, indented under their line.
          for (final option in options)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 26, top: 1),
              child: Text(
                '· $option',
                style: cafeProse(ref, CafeType.label)
                    .copyWith(color: palette.inkSecondary),
              ),
            ),
        ],
      ),
    );
  }
}

/// A slip's rule: a dashed line, as thermal paper prints one.
class _SlipRule extends StatelessWidget {
  const _SlipRule();

  @override
  Widget build(BuildContext context) {
    final palette = CafePalette.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: AgoraTokens.s10),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : cafeSlipWidth;
          final dashes = (width / 6).floor().clamp(4, 80);
          return Text(
            List<String>.filled(dashes, '-').join(),
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: cafeSlipMono(
              color: palette.hairline(0.35),
              size: 12,
              height: 1,
            ),
          );
        },
      ),
    );
  }
}

class _SlipMessage extends ConsumerWidget {
  const _SlipMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    return SizedBox(
      width: cafeSlipWidth,
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AgoraTokens.s22),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: cafeProse(ref, CafeType.body)
              .copyWith(color: palette.inkMuted),
        ),
      ),
    );
  }
}
