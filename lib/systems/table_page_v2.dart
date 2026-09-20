// DIRECTION CONTRACT — the table landing page. Routed at `/table/:tableId`
// with `?storeId=`, which is the URL a guest's phone opens after scanning the
// code printed on a table.
//
// THERE IS NO SPEC SCREEN FOR THIS. The specification is 29 pages and exactly
//   26 screens (1a–1f, 2a–2i, 3a–3c, 4a–4h) and every one of them is a
//   marketplace surface; there is no point-of-sale screen anywhere in it. So
//   this is an *extension* of the system rather than a transcription of a
//   frame, and it follows the rule the merchant forms set this week: the same
//   tokens, the same type scale, the same directional insets, no colour and no
//   measurement that is not in `AgoraTokens`.
//
// WHAT THIS PAGE IS SINCE 2026-09-20 (café suite phase 3): **#guest-confirm**,
//   the spec's "confirm the table" surface (§5G). It used to be a doorway —
//   `initState` reserved an order and `pushReplacement`d to `/cloudehub/menu`
//   500 ms later, whether or not `tableProvider` had ever produced a table, so
//   "Table not found" flashed and the guest was pushed into the menu for a
//   table that does not exist (Known issue 12). The redirect is now a TAP:
//   the table number is the first and largest thing on the screen, §8's
//   "Wrong table? Scan the card in front of you again." sits under it, and
//   "See the menu" carries the same URL and the same `extra` the timer used
//   to. Ordering onto the wrong table is the one mistake this flow can make.
//
// BEHAVIOUR PRESERVED VERBATIM. The order reservation through
//   `coffeeShopServiceProvider.reserveOrderForTable` with an empty `userId`
//   and its swallow-everything `catch`, the `Uri`-built `/cloudehub/menu` path
//   with `tableId` and `storeId` as query parameters *and* the same three
//   values passed again through `extra`, the blank-identifier gate, and all
//   three `tableProvider` states. Only the trigger moved, and the 500 ms
//   settle went with it: a guest's own tap is the settle now.
//
// ⚠️ WHAT THIS SCREEN CANNOT HONESTLY SHOW, AND SO DOES NOT.
//   * `table.status` here is the *stored* column. `providerstable_providers`
//     computes an `_resolveEffectiveTableStatus` from live orders for the
//     floor grid and this page does not — so the word is labelled as the
//     table's setting, never as "there are people sitting here".
//   * No order, no total and no item count is drawn. The reserved order id is
//     not read back and there is nothing truthful to print from it.
//
// WIDTHS THIS WAS REASONED AGAINST. The branch is on the `LayoutBuilder`'s own
//   constraints, never on `MediaQuery`.
//   1440 / 1280×800 / 1024×768 landscape: inset [AgoraTokens.webContentInset]
//     (32), card capped at [AgoraTokens.onboardingFormColumnMax] (460) and
//     centred. 1024 − 64 = 960 available, card 460. A counter tablet in
//     landscape is the first-class case and 460 is comfortably inside it.
//   900: 900 − 64 = 836 available, card 460.
//   899 → 320: the mobile composition, inset
//     [AgoraTokens.mobilePageInset] (18), card capped at the 424 mobile frame.
//     424 gives 388 of content; 320 gives 284, and the QR-scale glyph box (56)
//     plus its gap still leaves 214 for the sentence beside nothing — every
//     row here is a `Column`, so there is no fixed-width row to overflow.
//   The one fixed-width thing on the page is the status pill, and it is inside
//   a `Wrap`, so an Arabic status at a raised text scale takes its own line
//   rather than pushing the row.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../Widgets/cafe_palette.dart';
import '../Widgets/design_tokens.dart';
import '../helpers/localization_helper.dart';
import '../l10n/app_localizations.dart';
import 'cafe/cafe_guest.dart';
import 'providers.dart';
import 'providerstable_providers.dart';
import 'table_models.dart';

class TablePageV2 extends ConsumerStatefulWidget {
  final String tableId;
  final String storeId;

  /// The table's code from the link (`qr=`), forwarded to the menu. Café
  /// orders require it. The router does not pass it yet; until it does, the
  /// page's own URL is read at redirect time.
  final String? qrToken;

  const TablePageV2({
    super.key,
    required this.tableId,
    required this.storeId,
    this.qrToken,
  });

  @override
  ConsumerState<TablePageV2> createState() => _TablePageV2State();
}

class _TablePageV2State extends ConsumerState<TablePageV2> {
  bool _hasPrepared = false;

  /// The id `reserveOrderForTable` handed back, carried to the menu exactly as
  /// it was before. It is not read for anything on this screen.
  String? _reservedOrderId;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  /// Everything the old `_initializeCacheAndRedirect` did **except the
  /// redirect** (see the header's ⚠️ note, and Known issue 12): the current
  /// table, the table's code, and the order reservation still happen here, in
  /// the same order, with the same swallow-everything `catch`.
  Future<void> _prepare() async {
    if (_hasPrepared || !mounted) return;
    _hasPrepared = true;

    // Set current table
    ref.read(currentTableProvider.notifier).state = widget.tableId;
    posRememberQrToken(ref, widget.tableId, _linkQrToken);

    // Reserve an order for this table so we have an orderId across the flow.
    // This creates a lightweight "open" order and marks the table occupied.
    String? reservedOrderId;
    try {
      final service = ref.read(coffeeShopServiceProvider);
      // No authenticated customer id in public table flow; pass empty userId
      reservedOrderId = await service.reserveOrderForTable(
        storeId: widget.storeId,
        tableId: widget.tableId,
        userId: '',
      );
    } catch (_) {
      // If reservation fails, continue without an orderId.
      reservedOrderId = null;
    }

    if (mounted) setState(() => _reservedOrderId = reservedOrderId);
  }

  /// The table's code: the route's `qr` first, then this page's own URL, which
  /// is where it actually arrives today — `router.dart` is the lead's file and
  /// does not hand `qr` to this route (Known issue 3).
  String? get _linkQrToken {
    final fromWidget = widget.qrToken?.trim() ?? '';
    if (fromWidget.isNotEmpty) return fromWidget;
    try {
      final fromUrl =
          GoRouterState.of(context).uri.queryParameters['qr']?.trim() ?? '';
      return fromUrl.isEmpty ? null : fromUrl;
    } catch (_) {
      return null;
    }
  }

  /// "See the menu" — the redirect that used to fire on a timer, now on a tap.
  /// The URL is built exactly as before, `extra` included.
  void _openMenu() {
    final qrToken = _linkQrToken ?? '';
    final menuUrl = Uri(
      path: '/cloudehub/menu',
      queryParameters: {
        'tableId': widget.tableId,
        'storeId': widget.storeId,
        if (qrToken.isNotEmpty) 'qr': qrToken,
      },
    ).toString();
    // Pass reserved orderId via extras so MenuScreen can pick it up
    context.pushReplacement(menuUrl, extra: {
      'tableId': widget.tableId,
      'storeId': widget.storeId,
      if (_reservedOrderId != null) 'orderId': _reservedOrderId,
      if (qrToken.isNotEmpty) 'qr': qrToken,
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context)!;

    // Preserved exactly: a blank store or table identifier never reaches the
    // provider, because a `.eq('id', '')` stream answers with nothing and the
    // guest would be told the table was deleted rather than that the link is
    // broken.
    if (widget.storeId.trim().isEmpty || widget.tableId.trim().isEmpty) {
      return _frame(
        _TableMessage(
          icon: Icons.link_off_rounded,
          tint: cafeGuestPalette.alarm,
          title: l.invalidLink,
          body: l.missingStoreOrTableIdentifierPleaseScanTheQrCodeAgain,
          onBack: _canPop ? () => Navigator.of(context).pop() : null,
          backLabel: l.goBack,
        ),
      );
    }

    final AsyncValue<CoffeeShopTable?> tableAsync =
        ref.watch(tableProvider(widget.tableId));

    return _frame(
      tableAsync.when(
        data: (CoffeeShopTable? table) {
          if (table == null) {
            return _TableMessage(
              icon: Icons.search_off_rounded,
              tint: cafeGuestPalette.alarm,
              title: l.tableNotFound,
              body: l.thisTableMayHaveBeenRemovedOrTheLinkIsInvalid,
              onBack: _canPop ? () => Navigator.of(context).pop() : null,
              backLabel: l.goBack,
            );
          }
          return _TableWelcome(
            table: table,
            tableId: widget.tableId,
            onOpenMenu: _openMenu,
          );
        },
        loading: () => _TableProgress(title: l.loadingMenu),
        error: (Object error, StackTrace stack) => _TableMessage(
          icon: Icons.wifi_off_rounded,
          tint: cafeGuestPalette.inkDim,
          title: l.connectionError,
          body: l.unableToLoadTableInformationPleaseCheckYourConnection,
          onBack: _canPop ? () => Navigator.of(context).pop() : null,
          backLabel: l.goBack,
        ),
      ),
    );
  }

  /// A guest who arrived by scanning a code has nothing behind them, so the
  /// back action is offered only where it would actually go somewhere. The
  /// original called `Navigator.pop` unconditionally, which on a deep link is
  /// a button that does nothing.
  bool get _canPop => Navigator.of(context).canPop();

  /// One centred card, on the page, at the width the composition allows.
  ///
  /// [CafeGuestSurface] is the guest theme (spec §5G); it is applied here, at
  /// the one place every state of this screen passes through.
  Widget _frame(Widget child) {
    return CafeGuestSurface(child: _scaffold(child));
  }

  Widget _scaffold(Widget child) {
    return Scaffold(
      backgroundColor: cafeGuestPalette.page,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool isWide =
                constraints.maxWidth >= AgoraTokens.webBreakpoint;
            final double inset = isWide
                ? AgoraTokens.webContentInset
                : AgoraTokens.mobilePageInset;
            final double columnMax = isWide
                ? AgoraTokens.onboardingFormColumnMax
                : AgoraTokens.mobileFrame.width;

            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: inset,
                vertical: AgoraTokens.s26,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: columnMax),
                  child: SizedBox(
                    width: double.infinity,
                    child: _TableLandingScope(isWide: isWide, child: child),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Hands the composition down without any part below re-reading the window.
class _TableLandingScope extends InheritedWidget {
  const _TableLandingScope({required this.isWide, required super.child});

  final bool isWide;

  static bool of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_TableLandingScope>()
          ?.isWide ??
      false;

  @override
  bool updateShouldNotify(_TableLandingScope oldWidget) =>
      isWide != oldWidget.isWide;
}

/// The card every state is drawn in: a hairline box on the page surface, at
/// the panel measurements the merchant forms use ("pad 18 r18").
class _TableCard extends StatelessWidget {
  const _TableCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final bool isWide = _TableLandingScope.of(context);

    return Container(
      padding: EdgeInsets.all(isWide ? AgoraTokens.s22 : AgoraTokens.s18),
      decoration: BoxDecoration(
        color: cafeGuestPalette.fill.withOpacity(0.3),
        borderRadius: BorderRadius.circular(AgoraTokens.r18),
        border: Border.all(
          color: cafeGuestPalette.hairline(),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

/// The round glyph plate every state leads with. Centred, because this page is
/// read at arm's length while something else is loading.
class _TableGlyph extends StatelessWidget {
  const _TableGlyph({required this.icon, required this.tint});

  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: AgoraTokens.logoTile56,
        height: AgoraTokens.logoTile56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: tint.withOpacity(0.18),
          shape: BoxShape.circle,
        ),
        // The glyph is drawn on a 18%-opacity wash of its own tint over the
        // page, not on the tint itself — a filled plate would need
        // `cafeGuestPalette.card` content and a navy glyph reads as disabled.
        child: Icon(icon, size: AgoraTokens.icon24, color: tint),
      ),
    );
  }
}

/// A titled state with a sentence and, where there is somewhere to go back to,
/// one action.
///
/// There is deliberately no eyebrow over the title. The obvious keys to put
/// there are the ones the original used as its app-bar titles — `tableLoading`
/// ("Table Loading…") and `invalidTable` ("Invalid Table") — and above
/// `tableNotFound` the first reads "TABLE LOADING… / Table Not Found", which
/// tells a guest two different things at once. The glyph, the title and the
/// sentence say all of it.
class _TableMessage extends ConsumerWidget {
  const _TableMessage({
    required this.icon,
    required this.tint,
    required this.title,
    required this.body,
    required this.backLabel,
    this.onBack,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String body;
  final String backLabel;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isWide = _TableLandingScope.of(context);
    final VoidCallback? back = onBack;

    return _TableCard(
      children: <Widget>[
        _TableGlyph(icon: icon, tint: tint),
        const SizedBox(height: AgoraTokens.s16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: ref
              .localizedStyle(isWide
                  ? AgoraTokens.displayWeb28
                  : AgoraTokens.displayMobile22)
              .copyWith(color: cafeGuestPalette.ink),
        ),
        const SizedBox(height: AgoraTokens.s10),
        Text(
          body,
          textAlign: TextAlign.center,
          style: ref
              .localizedStyle(AgoraTokens.body135)
              .copyWith(color: cafeGuestPalette.inkMuted),
        ),
        if (back != null) ...<Widget>[
          const SizedBox(height: AgoraTokens.s22),
          SizedBox(
            height: AgoraTokens.primaryButtonMin,
            child: ElevatedButton(
              onPressed: back,
              style: ElevatedButton.styleFrom(
                // Navy on accent, never white: white on #4FB8F0 is 2.22:1.
                backgroundColor: cafeGuestPalette.accent,
                foregroundColor: cafeGuestPalette.card,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AgoraTokens.r13),
                ),
              ),
              child: Text(
                backLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref.localizedStyle(AgoraTokens.title15),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The waiting state, while the table's own row is still in flight.
class _TableProgress extends ConsumerWidget {
  const _TableProgress({required this.title});

  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    return _TableCard(
      children: <Widget>[
        Center(
          child: SizedBox(
            width: AgoraTokens.icon24,
            height: AgoraTokens.icon24,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor:
                  AlwaysStoppedAnimation<Color>(cafeGuestPalette.priceInk),
            ),
          ),
        ),
        const SizedBox(height: AgoraTokens.s16),
        Text(
          title,
          textAlign: TextAlign.center,
          style: ref
              .localizedStyle(AgoraTokens.title17)
              .copyWith(color: cafeGuestPalette.ink),
        ),
      ],
    );
  }
}

/// **#guest-confirm** — the table a guest is about to order onto.
///
/// This used to be a welcome card under a spinner, because the screen
/// redirected to the menu 500 ms after it opened whether or not the table
/// existed (Known issue 12, and this file's own ⚠️ note). Spec §5G makes the
/// same moment a decision instead: the table number is the first and largest
/// thing, "Wrong table? Scan the card in front of you again." sits directly
/// under it, and the guest taps to go on. Ordering onto the wrong table is the
/// one mistake this flow can make, and nothing else on the screen is worth a
/// second of a guest's attention beside it.
class _TableWelcome extends ConsumerWidget {
  const _TableWelcome({
    required this.table,
    required this.tableId,
    required this.onOpenMenu,
  });

  final CoffeeShopTable table;

  /// The `tables.id` from the link, which is what every later screen keys on.
  final String tableId;

  final VoidCallback onOpenMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        CafeGuestTableBanner(
          tableId: tableId,
          numberHint: table.tableNumber,
        ),
        const SizedBox(height: AgoraTokens.s10),
        // Spec §8, verbatim.
        Text(
          l.cafeGuestWrongTable,
          style: ref
              .localizedStyle(AgoraTokens.label125)
              .copyWith(color: cafeGuestPalette.accentDeep),
        ),
        const SizedBox(height: AgoraTokens.s18),
        _TableCard(
          children: <Widget>[
            // Only what the row actually holds. The original drew this list
            // inside a hard `SizedBox(height: 150)`, which five facts and four
            // rules cannot fit in — a guaranteed overflow that no analyzer can
            // see.
            _TableFact(
              icon: Icons.numbers_rounded,
              label: l.tableNumberLabel,
              value: table.tableNumber,
              isNumeral: true,
            ),
            if (table.capacity != null)
              _TableFact(
                icon: Icons.people_alt_rounded,
                label: l.capacity,
                value: l.seatsLabel(table.capacity!),
              ),
            _TableStatusFact(status: table.status),
            if (table.location != null && table.location!.trim().isNotEmpty)
              _TableFact(
                icon: Icons.location_on_rounded,
                label: l.location,
                value: table.location!,
              ),
            if (table.notes != null && table.notes!.trim().isNotEmpty)
              _TableFact(
                icon: Icons.sticky_note_2_rounded,
                label: l.notes,
                value: table.notes!,
              ),
          ],
        ),
        const SizedBox(height: AgoraTokens.s18),
        const CafeGuestCashLine(),
        const SizedBox(height: AgoraTokens.s18),
        // The redirect, on a tap. It used to fire on a 500 ms timer whether
        // or not the table existed.
        SizedBox(
          height: AgoraTokens.primaryButtonMax,
          child: FilledButton.icon(
            onPressed: onOpenMenu,
            icon: const Icon(Icons.restaurant_menu),
            label: Text(
              l.cafeGuestSeeMenu,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            style: FilledButton.styleFrom(
              backgroundColor: cafeGuestPalette.accent,
              foregroundColor: cafeGuestPalette.card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(CafeMetrics.radiusCta),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// One fact about the table: a glyph, what it is, and what it says.
class _TableFact extends ConsumerWidget {
  const _TableFact({
    required this.icon,
    required this.label,
    required this.value,
    this.isNumeral = false,
  });

  final IconData icon;
  final String label;
  final String value;

  /// A table number stays in Western digits in both languages, the way every
  /// rank plate and price in the system does.
  final bool isNumeral;

  @override
  Widget build(BuildContext context, WidgetRef ref) {

    return Padding(
      padding: const EdgeInsets.only(bottom: AgoraTokens.s14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            icon,
            size: AgoraTokens.icon20,
            color: cafeGuestPalette.inkMuted,
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  label,
                  style: ref
                      .localizedStyle(AgoraTokens.label115)
                      .copyWith(color: cafeGuestPalette.inkMuted),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: isNumeral
                      ? AgoraTokens.numerals(AgoraTokens.title15)
                          .copyWith(color: cafeGuestPalette.ink)
                      : ref
                          .localizedStyle(AgoraTokens.body135)
                          .copyWith(color: cafeGuestPalette.ink),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The table's stored status, drawn as a filled pill with navy on it.
///
/// This is the `tables.status` column and nothing else. The floor grid derives
/// a live status from open orders; this page has no order list to derive one
/// from, so it prints the setting and labels it as the setting.
class _TableStatusFact extends ConsumerWidget {
  const _TableStatusFact({required this.status});

  final String status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l = AppLocalizations.of(context)!;

    late final Color fill;
    late final String label;
    switch (status) {
      case 'available':
        fill = cafeGuestPalette.available;
        label = l.available;
        break;
      case 'occupied':
        fill = cafeGuestPalette.inkDim;
        label = l.occupied;
        break;
      case 'reserved':
        fill = cafeGuestPalette.accent;
        label = l.reserved;
        break;
      case 'out_of_order':
        fill = cafeGuestPalette.alarm;
        label = l.outOfOrder;
        break;
      default:
        // An unknown value from the row is printed as it stands rather than
        // guessed at. A status nobody in this app writes is still real data.
        fill = AgoraTokens.tierSilver;
        label = status;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AgoraTokens.s14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.info_outline_rounded,
            size: AgoraTokens.icon20,
            color: cafeGuestPalette.inkMuted,
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  l.tableStatusLabel,
                  style: ref
                      .localizedStyle(AgoraTokens.label115)
                      .copyWith(color: cafeGuestPalette.inkMuted),
                ),
                const SizedBox(height: 4),
                // A `Wrap` rather than a `Row`: an Arabic status at a raised
                // text scale takes its own line instead of stretching the pill
                // past the card.
                Wrap(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AgoraTokens.statusPillPadH,
                        vertical: AgoraTokens.statusPillPadV,
                      ),
                      decoration: BoxDecoration(
                        color: fill,
                        borderRadius: BorderRadius.circular(AgoraTokens.pill),
                      ),
                      child: Text(
                        label,
                        // Navy on a filled state colour in both themes:
                        // about 9:1 on ready, 8.6:1 on busy, 6.5:1 on blocked.
                        style: ref
                            .localizedStyle(AgoraTokens.title115)
                            .copyWith(color: cafeGuestPalette.card),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
