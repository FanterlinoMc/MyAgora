// CAFÉ TILL — TAKING PAYMENT AND CANCELLING A TAB (batch 2A, 2026-09-21).
//
// WHAT IT REPLACES. "Close · cash": a bare confirm dialog that completed every
// open order on the table (`clearTable`) and recorded nothing about the money.
// This file is the ONE place a tab ends, from every surface that ends one: the
// table detail, every till tab card, and the till's "No table" cards.
//
//   Take payment  → [showCafePaySheet]: the amount due, an optional discount,
//                   the net to pay, one or two payment lines (cash / card /
//                   wallet — ruling M-63, "one cash event, two lines"; the
//                   default is ONE cash line for the whole net), the cash
//                   handed over with the change worked out as it is typed,
//                   and Confirm. Afterwards, a short on-screen summary: paid,
//                   the method(s), the change. Nothing is printed.
//   Cancel tab    → [showCafeCancelTab]: a required short reason (three
//                   presets, or free text), then `pos_cancel_tab`.
//
// THE CONTRACT is backend's `pos_close_tab` / `pos_cancel_tab`
// (`supabase/migrations/20260922_pos_close_tab.sql`, backend report
// 2026-09-21), NOT applied on the live database. The arithmetic is
// `CafePayPlan` in `cafe_till_core.dart`, in piastres, `dart run`-checkable.
//
// WHILE `pos_close_tab` IS NOT THERE (`cafeCloseTabLiveProvider` false). The
// sheet shows the amount due and Confirm, and nothing else: a discount, a
// card or wallet line, a split and the cash handed over are all things only
// that function records, and the fallback (`pos_set_order_status`
// 'completed') records none of them. The one client-side home there would be
// `orders.metadata` — a direct PATCH that moves `updated_at`, which Trade's
// server read takes as the close day, and a record Trade could never tell
// from an audited one — so this build writes nothing extra, and says so.
//
// A REFUSAL NEVER FALLS BACK. Only PGRST202 / PGRST203 / 42883 from the RPC
// call itself take the old path (`CoffeeShopService.closeTab` / `cancelTab`).
// On `payments_mismatch` / `payments_required` the server's `data.net` is
// authoritative: the sheet re-prices from it and asks again, with a new key.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../Widgets/cafe_palette.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/checkout/checkout_data.dart' show latinPrice;
import '../../ui/checkout/widgets/money_text.dart';
import '../providers.dart' hide tablesProvider;
import '../providerstable_providers.dart';
import '../servicescoffee_shop_service.dart'
    show
        PosOrderStatusRejected,
        PosTabClosed,
        PosTabPayment,
        PosTabRejected;
import 'cafe_floor_parts.dart';
import 'cafe_floor_providers.dart';
import 'cafe_reads.dart' show cafeCloseTabLiveProvider;
import 'cafe_table_detail.dart' show cafeTabStatusErrorMessage;
import 'cafe_till_core.dart';

/// Refreshes everything that shows a tab once it has ended.
///
/// Takes the CONTAINER, captured before the write's await, not a `WidgetRef`:
/// the sheet may be gone when the answer arrives, and a disposed element's
/// `ref` throws — which would skip the refresh of a tab that did close.
void cafeRefreshAfterTabEnded(
  ProviderContainer container, {
  required String storeId,
  required String tableId,
}) {
  container.invalidate(cafeFloorProvider);
  container.invalidate(tablesProvider);
  if (tableId.trim().isNotEmpty) {
    container.invalidate(
      cafeTableTabProvider((storeId: storeId, tableId: tableId)),
    );
    container.invalidate(
      cafeEarlierTodayProvider((storeId: storeId, tableId: tableId)),
    );
  }
}

/// The word for a payment method.
String cafePayMethodWord(AppLocalizations l10n, CafePayMethod method) {
  switch (method) {
    case CafePayMethod.cash:
      return l10n.cash;
    case CafePayMethod.card:
      return l10n.card;
    case CafePayMethod.wallet:
      return l10n.wallet;
  }
}

/// Takes payment for ONE tab and closes it.
///
/// [due] is the tab's recorded total as the caller shows it
/// (`CafeTab.totalDue`, or `Order.total` for a tab with no table); the server
/// may settle at a different figure (a tab that predates rounds), and then the
/// sheet re-prices from its answer. [title] names the tab ("Table 4", "No
/// table"). [tableId] may be blank.
Future<void> showCafePaySheet(
  BuildContext context, {
  required String orderId,
  required String storeId,
  required String tableId,
  required String title,
  required double due,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => CafeSurface(
      child: CafeSheetFrame(
        child: _CafePaySheet(
          orderId: orderId,
          storeId: storeId,
          tableId: tableId,
          title: title,
          due: due,
        ),
      ),
    ),
  );
}

/// Cancels ONE open tab, with a reason.
Future<void> showCafeCancelTab(
  BuildContext context, {
  required String orderId,
  required String storeId,
  required String tableId,
  required String title,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => CafeSurface(
      child: CafeSheetFrame(
        child: _CafeCancelSheet(
          orderId: orderId,
          storeId: storeId,
          tableId: tableId,
          title: title,
        ),
      ),
    ),
  );
}

/// The sheet's card: rounded top corners, the keyboard's inset, and a height
/// cap so a tall form scrolls instead of overflowing.
class CafeSheetFrame extends StatelessWidget {
  const CafeSheetFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = CafePalette.of(context);
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsetsDirectional.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.9),
        child: ClipRRect(
          borderRadius: const BorderRadiusDirectional.only(
            topStart: Radius.circular(CafeMetrics.radiusShellPhone),
            topEnd: Radius.circular(CafeMetrics.radiusShellPhone),
          ).resolve(Directionality.of(context)),
          child: Material(
            color: palette.card,
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AgoraTokens.s18,
                  AgoraTokens.s16,
                  AgoraTokens.s18,
                  AgoraTokens.s18,
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Only keystrokes that leave a money figure (or nothing) are accepted, so
/// the field can never hold "12.345" or a letter. Built on the same parser
/// the plan uses, rather than a character class.
final TextInputFormatter _moneyFormatter = TextInputFormatter.withFunction(
  (oldValue, newValue) {
    final text = newValue.text;
    if (text.trim().isEmpty) return newValue;
    return cafeParseCents(text) == null ? oldValue : newValue;
  },
);

// ── Take payment ────────────────────────────────────────────────────────────

class _CafePaySheet extends ConsumerStatefulWidget {
  const _CafePaySheet({
    required this.orderId,
    required this.storeId,
    required this.tableId,
    required this.title,
    required this.due,
  });

  final String orderId;
  final String storeId;
  final String tableId;
  final String title;
  final double due;

  @override
  ConsumerState<_CafePaySheet> createState() => _CafePaySheetState();
}

class _CafePaySheetState extends ConsumerState<_CafePaySheet> {
  final TextEditingController _discount = TextEditingController();
  final TextEditingController _firstAmount = TextEditingController();
  final TextEditingController _tendered = TextEditingController();

  late int _dueCents = cafeCents(widget.due);
  CafePayMethod _firstMethod = CafePayMethod.cash;
  CafePayMethod? _secondMethod;

  /// One key per attempt; kept only across a transport failure, so a retry
  /// of the SAME attempt replays the stored answer instead of paying twice.
  String? _key;
  bool _busy = false;

  /// The server re-priced the tab: say so above the figures.
  bool _repriced = false;
  String? _error;
  PosTabClosed? _done;

  @override
  void dispose() {
    _discount.dispose();
    _firstAmount.dispose();
    _tendered.dispose();
    super.dispose();
  }

  CafePayPlan _plan({required bool live}) {
    if (!live) return CafePayPlan(dueCents: _dueCents);
    return CafePayPlan(
      dueCents: _dueCents,
      discountCents: cafeParseCents(_discount.text) ?? 0,
      firstMethod: _firstMethod,
      secondMethod: _secondMethod,
      firstCents: cafeParseCents(_firstAmount.text),
      tenderedCents: cafeParseCents(_tendered.text),
    );
  }

  String? _problemText(AppLocalizations l10n, CafePayProblem? problem) {
    switch (problem) {
      case CafePayProblem.discountTooBig:
        return l10n.cafePayDiscountTooBig;
      case CafePayProblem.splitNotPositive:
        return l10n.cafePaySplitInvalid;
      case CafePayProblem.sameMethodTwice:
        return l10n.cafePaySameMethod;
      case CafePayProblem.cashShort:
        return l10n.cafePayCashShort;
      case null:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final liveAsync = ref.watch(cafeCloseTabLiveProvider);
    final probing = liveAsync.isLoading;
    final live = liveAsync.value == true;

    final done = _done;
    if (done != null) return _receipt(context, l10n, palette, done);

    final plan = _plan(live: live);
    final problem = _problemText(l10n, plan.problem);
    final canConfirm = !_busy && !probing && problem == null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _SheetHeading(title: l10n.cafeTakePayment, subtitle: widget.title),
        const SizedBox(height: AgoraTokens.s14),
        _MoneyRow(label: l10n.cafeTotalDue, cents: _dueCents),
        if (_repriced) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            l10n.cafePayAmountChanged,
            style: cafeProse(ref, AgoraTokens.label125)
                .copyWith(color: palette.alarm),
          ),
        ],
        if (probing) ...<Widget>[
          const SizedBox(height: AgoraTokens.s14),
          Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: palette.accent,
              ),
            ),
          ),
        ] else if (!live) ...<Widget>[
          const SizedBox(height: AgoraTokens.s10),
          Text(
            l10n.cafePayNotRecordedNote,
            style: cafeProse(ref, AgoraTokens.label125)
                .copyWith(color: palette.inkMuted),
          ),
        ] else ...<Widget>[
          const SizedBox(height: AgoraTokens.s14),
          _MoneyField(
            controller: _discount,
            label: l10n.cafePayDiscount,
            onChanged: () => setState(() => _error = null),
          ),
          const SizedBox(height: AgoraTokens.s10),
          _MoneyRow(
            label: l10n.cafePayNet,
            cents: plan.netCents,
            emphasis: true,
          ),
          if (plan.netCents > 0) ...<Widget>[
            const SizedBox(height: AgoraTokens.s14),
            Text(
              l10n.cafePayHow,
              style: cafeProse(ref, AgoraTokens.label125)
                  .copyWith(color: palette.inkSecondary),
            ),
            const SizedBox(height: 6),
            _MethodChoice(
              selected: _firstMethod,
              onPick: (method) => setState(() {
                _firstMethod = method;
                _error = null;
              }),
            ),
            if (plan.isSplit) ...<Widget>[
              const SizedBox(height: AgoraTokens.s10),
              _MoneyField(
                controller: _firstAmount,
                label: cafePayMethodWord(l10n, _firstMethod),
                onChanged: () => setState(() => _error = null),
              ),
              const SizedBox(height: AgoraTokens.s10),
              _MethodChoice(
                selected: _secondMethod!,
                onPick: (method) => setState(() {
                  _secondMethod = method;
                  _error = null;
                }),
              ),
              const SizedBox(height: 6),
              _MoneyRow(
                label: l10n.cafePayRest,
                cents: plan.lines.length > 1 ? plan.lines[1].cents : 0,
              ),
            ],
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: CafeButton(
                label: plan.isSplit ? l10n.cafePayOneMethod : l10n.cafePaySplit,
                compact: true,
                onPressed: () => setState(() {
                  _error = null;
                  if (_secondMethod != null) {
                    _secondMethod = null;
                    _firstAmount.clear();
                  } else {
                    _secondMethod = _firstMethod == CafePayMethod.cash
                        ? CafePayMethod.card
                        : CafePayMethod.cash;
                  }
                }),
              ),
            ),
            if (plan.hasCash) ...<Widget>[
              const SizedBox(height: AgoraTokens.s14),
              _MoneyField(
                controller: _tendered,
                label: l10n.cafePayCashGiven,
                onChanged: () => setState(() => _error = null),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  for (final cents in cafeQuickCashCents(plan.cashCents))
                    CafeButton(
                      label: cents == plan.cashCents
                          ? l10n.cafePayExact
                          : latinPrice(cafeFromCents(cents)),
                      compact: true,
                      tone: cafeParseCents(_tendered.text) == cents
                          ? CafeButtonTone.primary
                          : CafeButtonTone.quiet,
                      onPressed: () => setState(() {
                        _tendered.text = latinPrice(cafeFromCents(cents))
                            .replaceAll(',', '');
                        _error = null;
                      }),
                    ),
                ],
              ),
              if (cafeParseCents(_tendered.text) != null) ...<Widget>[
                const SizedBox(height: AgoraTokens.s10),
                _MoneyRow(
                  label: l10n.cafePayChange,
                  cents: plan.changeCents,
                  emphasis: true,
                ),
              ],
            ],
          ],
        ],
        if (problem != null || _error != null) ...<Widget>[
          const SizedBox(height: AgoraTokens.s10),
          Text(
            _error ?? problem!,
            style: cafeProse(ref, AgoraTokens.label125)
                .copyWith(color: palette.alarm),
          ),
        ],
        const SizedBox(height: AgoraTokens.s16),
        CafeButton(
          label: l10n.cafePayConfirm,
          icon: Icons.payments_outlined,
          tone: CafeButtonTone.primary,
          expand: true,
          onPressed: canConfirm ? () => _confirm(live: live) : null,
          disabledReason: problem,
        ),
      ],
    );
  }

  Future<void> _confirm({required bool live}) async {
    final l10n = AppLocalizations.of(context)!;
    final plan = _plan(live: live);
    if (plan.problem != null) return;

    // While `pos_close_tab` is not there the sheet offers none of the
    // recorded fields; ONE cash line for the whole amount is what a live
    // function would be sent for "cash, no change typed", so a probe that
    // failed while the function is live still settles correctly.
    final payments = plan.paymentsPayload();
    final discount = live ? plan.discountPayload() : 0.0;
    final tendered = live ? plan.tenderedPayload() : null;

    // Read before the await: this sheet may be gone by the time it returns.
    final service = ref.read(coffeeShopServiceProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    final key = _key ??= const Uuid().v4();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await service.closeTab(
        orderId: widget.orderId,
        payments: payments,
        discount: discount,
        tendered: tendered,
        idempotencyKey: key,
      );
      _key = null;
      cafeRefreshAfterTabEnded(
        container,
        storeId: widget.storeId,
        tableId: widget.tableId,
      );
      if (!mounted) return;
      if (!result.recorded) {
        // The fallback, or a tab the old path had already closed: there is
        // no settlement to summarise, so none is shown.
        final navigator = Navigator.of(context);
        // `live` true here means the probe said `pos_close_tab` exists but
        // the call fell back anyway (a schema-cache race): whatever discount
        // or method was typed was NOT recorded, so say that, not just "closed".
        cafeSay(
          context,
          ref,
          result.alreadyClosed
              ? l10n.cafePayAlreadyClosed
              : live
                  ? l10n.cafePayNotRecordedNote
                  : l10n.cafeTabClosed,
        );
        navigator.pop();
        return;
      }
      setState(() {
        _busy = false;
        _done = result;
      });
    } on PosTabRejected catch (error) {
      // The function ran and wrote nothing: the next Confirm is a new
      // attempt with a new key.
      _key = null;
      if (!mounted) return;
      setState(() {
        _busy = false;
        _repriceOrExplain(l10n, error);
      });
    } on PosOrderStatusRejected catch (error) {
      // The fallback's status write was refused. Nothing changed.
      _key = null;
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = cafeTabStatusErrorMessage(l10n, error);
      });
    } catch (error) {
      // Transport, or an answer that was not an envelope: the close may have
      // been stored, so the key is KEPT and Confirm replays it.
      debugPrint('cafe pay: close of ${widget.orderId} not confirmed: $error');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = l10n.cafePayRetrySafe;
      });
    }
  }

  void _repriceOrExplain(AppLocalizations l10n, PosTabRejected error) {
    switch (error.code) {
      case 'payments_mismatch':
      case 'payments_required':
      case 'invalid_discount':
        final due = error.due;
        if (due != null && due >= 0) {
          final changed = cafeCents(due) != _dueCents;
          _dueCents = cafeCents(due);
          // A split's first line and the cash handed over were typed against
          // the old figure; the default is one line for the whole net again.
          _secondMethod = null;
          _firstAmount.clear();
          _tendered.clear();
          _repriced = changed;
          _error = changed
              ? null
              : error.code == 'invalid_discount'
                  ? l10n.cafePayDiscountTooBig
                  : l10n.cafePayFailed;
          return;
        }
        _error = error.code == 'invalid_discount'
            ? l10n.cafePayDiscountTooBig
            : l10n.cafePayFailed;
        return;
      case 'invalid_tendered':
        _error = l10n.cafePayCashShort;
        return;
      case 'order_finalized':
        _error = l10n.cafePayTabWasCancelled;
        return;
      case 'store_only':
      case 'unauthorized':
        _error = l10n.posStatusErrorStoreOnly;
        return;
      default:
        final said = error.message.trim();
        _error =
            said.isEmpty ? l10n.cafePayFailed : '${l10n.cafePayFailed} ($said)';
    }
  }

  /// The on-screen summary after a recorded close: paid, the method(s), the
  /// change. Not a receipt — nothing prints (spec §2 bans a payment claim the
  /// café cannot back, and there is no printer path).
  Widget _receipt(
    BuildContext context,
    AppLocalizations l10n,
    CafePalette palette,
    PosTabClosed done,
  ) {
    final hasCash = done.payments.any((line) => line.method == 'cash');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _SheetHeading(title: l10n.cafePayPaidTitle, subtitle: widget.title),
        if (done.alreadyClosed) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            l10n.cafePayAlreadyClosed,
            style: cafeProse(ref, AgoraTokens.label125)
                .copyWith(color: palette.inkMuted),
          ),
        ],
        const SizedBox(height: AgoraTokens.s14),
        if (done.discount > 0)
          _MoneyRow(label: l10n.cafePayDiscount, cents: cafeCents(done.discount)),
        if (done.paid != null)
          _MoneyRow(
            label: l10n.cafePayPaidTitle,
            cents: cafeCents(done.paid!),
            emphasis: true,
          ),
        for (final PosTabPayment line in done.payments)
          _MoneyRow(
            label: cafePayMethodWord(
              l10n,
              cafePayMethodFrom(line.method) ?? CafePayMethod.cash,
            ),
            cents: cafeCents(line.amount),
          ),
        if (hasCash && done.tendered != null)
          _MoneyRow(
            label: l10n.cafePayCashGiven,
            cents: cafeCents(done.tendered!),
          ),
        if (hasCash)
          _MoneyRow(
            label: l10n.cafePayChange,
            cents: cafeCents(done.change),
            emphasis: true,
          ),
        if (done.tableReason == 'other_tab_open') ...<Widget>[
          const SizedBox(height: AgoraTokens.s10),
          Text(
            l10n.cafePayTableStillOpen,
            style: cafeProse(ref, AgoraTokens.label125)
                .copyWith(color: palette.inkMuted),
          ),
        ],
        const SizedBox(height: AgoraTokens.s16),
        CafeButton(
          label: l10n.done,
          tone: CafeButtonTone.primary,
          expand: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

// ── Cancel tab ──────────────────────────────────────────────────────────────

class _CafeCancelSheet extends ConsumerStatefulWidget {
  const _CafeCancelSheet({
    required this.orderId,
    required this.storeId,
    required this.tableId,
    required this.title,
  });

  final String orderId;
  final String storeId;
  final String tableId;
  final String title;

  @override
  ConsumerState<_CafeCancelSheet> createState() => _CafeCancelSheetState();
}

class _CafeCancelSheetState extends ConsumerState<_CafeCancelSheet> {
  final TextEditingController _reason = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final presets = <String>[
      l10n.cafeCancelReasonWalkedOut,
      l10n.cafeCancelReasonMistake,
      l10n.cafeCancelReasonChangedMind,
    ];
    final ok = cafeCancelReasonOk(_reason.text);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _SheetHeading(title: l10n.cafeCancelTab, subtitle: widget.title),
        const SizedBox(height: AgoraTokens.s10),
        Text(
          l10n.cafeCancelTabBody,
          style: cafeProse(ref, AgoraTokens.body135)
              .copyWith(color: palette.inkSecondary),
        ),
        const SizedBox(height: AgoraTokens.s14),
        Text(
          l10n.cafeCancelReasonLabel,
          style: cafeProse(ref, AgoraTokens.label125)
              .copyWith(color: palette.inkSecondary),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final preset in presets)
              CafeButton(
                label: preset,
                compact: true,
                tone: _reason.text.trim() == preset
                    ? CafeButtonTone.primary
                    : CafeButtonTone.quiet,
                onPressed: () => setState(() {
                  _reason.text = preset;
                  _error = null;
                }),
              ),
          ],
        ),
        const SizedBox(height: AgoraTokens.s10),
        TextField(
          controller: _reason,
          maxLength: cafeCancelReasonMaxLength,
          maxLines: 2,
          minLines: 1,
          onChanged: (_) => setState(() => _error = null),
          decoration: InputDecoration(labelText: l10n.cafeCancelReasonHint),
        ),
        if (_error != null) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            _error!,
            style: cafeProse(ref, AgoraTokens.label125)
                .copyWith(color: palette.alarm),
          ),
        ],
        const SizedBox(height: AgoraTokens.s14),
        CafeButton(
          label: l10n.cafeCancelTab,
          tone: CafeButtonTone.alarm,
          expand: true,
          onPressed: ok && !_busy ? _confirm : null,
          disabledReason: l10n.cafeCancelReasonLabel,
        ),
      ],
    );
  }

  Future<void> _confirm() async {
    final l10n = AppLocalizations.of(context)!;
    final reason = _reason.text.trim();
    if (!cafeCancelReasonOk(reason)) return;
    final service = ref.read(coffeeShopServiceProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result =
          await service.cancelTab(orderId: widget.orderId, reason: reason);
      cafeRefreshAfterTabEnded(
        container,
        storeId: widget.storeId,
        tableId: widget.tableId,
      );
      if (!mounted) return;
      final navigator = Navigator.of(context);
      cafeSay(
        context,
        ref,
        result.reasonRecorded
            ? l10n.cafeTabCancelled
            : l10n.cafeCancelReasonNotRecorded,
      );
      navigator.pop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = _cancelErrorMessage(l10n, error);
      });
    }
  }

  String _cancelErrorMessage(AppLocalizations l10n, Object error) {
    if (error is PosOrderStatusRejected) {
      return cafeTabStatusErrorMessage(l10n, error);
    }
    if (error is PosTabRejected) {
      switch (error.code) {
        case 'order_finalized':
          return l10n.posStatusErrorClosed;
        case 'store_only':
        case 'unauthorized':
          return l10n.posStatusErrorStoreOnly;
      }
      final said = error.message.trim();
      if (said.isNotEmpty) return '${l10n.cafeCancelFailed} ($said)';
    }
    return l10n.cafeCancelFailed;
  }
}

// ── Parts ───────────────────────────────────────────────────────────────────

class _SheetHeading extends ConsumerWidget {
  const _SheetHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                title,
                style: cafeProse(ref, AgoraTokens.title17)
                    .copyWith(color: palette.ink),
              ),
              if (subtitle.trim().isNotEmpty)
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: cafeFigured(ref, AgoraTokens.label125)
                      .copyWith(color: palette.inkMuted),
                ),
            ],
          ),
        ),
        IconButton(
          icon: Icon(Icons.close, color: palette.inkSecondary),
          tooltip: l10n.close,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// A label and a figure on one line. The figure is `MoneyText`, which pins
/// the figure and the currency word LTR the way every café surface does.
class _MoneyRow extends ConsumerWidget {
  const _MoneyRow({
    required this.label,
    required this.cents,
    this.emphasis = false,
  });

  final String label;
  final int cents;
  final bool emphasis;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: cafeProse(
                ref,
                emphasis ? AgoraTokens.title15 : AgoraTokens.body135,
              ).copyWith(color: emphasis ? palette.ink : palette.inkSecondary),
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          MoneyText(
            amount: cafeFromCents(cents),
            numeralStyle:
                emphasis ? AgoraTokens.numeral22 : AgoraTokens.numeral17,
            currencyStyle: AgoraTokens.label125,
            color: emphasis ? palette.priceInk : palette.inkSecondary,
          ),
        ],
      ),
    );
  }
}

/// A money field: Western-digit figure laid out LTR inside a label that
/// follows the reader's direction, the currency word as its suffix.
class _MoneyField extends StatelessWidget {
  const _MoneyField({
    required this.controller,
    required this.label,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: <TextInputFormatter>[_moneyFormatter],
      textDirection: TextDirection.ltr,
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(
        labelText: label,
        suffixText: l10n.egp,
        isDense: true,
      ),
    );
  }
}

/// Cash / card / wallet, one selected.
class _MethodChoice extends StatelessWidget {
  const _MethodChoice({required this.selected, required this.onPick});

  final CafePayMethod selected;
  final ValueChanged<CafePayMethod> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: <Widget>[
        for (final method in CafePayMethod.values)
          CafeButton(
            label: cafePayMethodWord(l10n, method),
            icon: switch (method) {
              CafePayMethod.cash => Icons.payments_outlined,
              CafePayMethod.card => Icons.credit_card,
              CafePayMethod.wallet => Icons.account_balance_wallet_outlined,
            },
            compact: true,
            tone: method == selected
                ? CafeButtonTone.primary
                : CafeButtonTone.quiet,
            onPressed: () => onPick(method),
          ),
      ],
    );
  }
}
