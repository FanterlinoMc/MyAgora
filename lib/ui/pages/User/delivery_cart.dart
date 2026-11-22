// DIRECTION CONTRACT — The cart, the step before 2e
//
// THESIS: the cart is not its own design. `docs/design/SCREEN_SPECS.txt` folds
//   cart and checkout into ONE screen (2e, "one scroll of numbered steps with
//   the totals pinned under them"), so there is no separate cart drawing to
//   build from. This page therefore INHERITS 2e's vocabulary rather than
//   inventing a second one: the same 52 r12 thumbnail beside a title14 name
//   and a "Store name · delivery" meta line, the same [MoneyText] treatment,
//   the same one-card-holds-every-line rule that `CartProductWidget` states
//   ("marketplace_checkout refuses a cart spanning two stores, so these items
//   ship together or not at all"), the same empty and failed states in 2e's
//   own words, and — literally, by import — 2e's `CheckoutMoneyRow`, so a
//   figure here obeys the no-truncation rule a figure there obeys. What the
//   cart adds is the one thing checkout deliberately has not got: controls. A
//   line here can change its quantity or leave.
// OWN-WORLD: a page inside the app's chrome, so theme-driven throughout —
//   `colorScheme` roles, `hairlineOn(context)`, `accentOn(context)`. The fixed
//   navy and dark canvases belong to signage (1a) and onboarding (2i). The one
//   filled primary is the Checkout button (`primary` / `onPrimary`, the
//   redesign's plum). Cards and the pinned bar are the `--surface` role
//   (`surfaceContainerLow`), white on the paper page, with 1px rules.
//
// HONESTY — THE FIGURE ON THIS PAGE IS A SUBTOTAL AND SAYS SO.
//   The screen this replaces printed "Total Price: 1,140.00 EGP" and captioned
//   its button "Checkout (1,140.00 EGP)". Neither was a total. The delivery
//   fee is priced at CHECKOUT from the shopper's address
//   (`checkoutMoneyProvider`, 5 EGP per straight-line kilometre) and cannot be
//   known here — the cart has no address field and no business asking for one
//   — and the app must work on a database without the `orders.delivery_fee`
//   migration. So this page prints ONE figure, labelled in 2e's own
//   words (`checkoutSubtotalItems`: "Subtotal, 2 items"), with
//   `cartGoodsOnlyNote` under it saying where the rest is priced. The
//   arithmetic is unchanged from the screen this replaces — Σ price × quantity
//   and Σ quantity — and it now reaches the reader under the name it always
//   deserved. No fee row, no grand total, no fee in the button's caption.
//
//   A BLOCKED CART DISABLES THE BUTTON RATHER THAN LETTING THE SERVER REFUSE.
//   `cart_repository` already computes `isCheckoutBlocked` and
//   `availabilityCode` for the conditions `marketplace_checkout` hard-rejects
//   — unavailable or sold out, store deactivated, a cart split across two
//   stores. The old page carried that check inside its button's `onPressed`
//   and answered a tap with a snackbar; the button is now simply disabled, and
//   the reason is on screen before the tap, worded from that code by
//   `cartBlockedLabel` in the reader's language. See
//   `_showsPerLineReason` for why a split cart states its reason once rather
//   than five times.
//
//   AND IT WILL NOT STAGE A QUANTITY IT HAS NOT SEEN CONFIRMED. The maps this
//   page hands to `cartCheckoutProvider` are the maps the STREAM delivered,
//   and `observeCart` is several round trips slower than the write that
//   provokes it — so between "+ returned" and "the cart says 2" there is a
//   window in which checkout would show one unit and `marketplace_checkout`
//   would charge two. Checkout is disabled across that window, and the gate is
//   a comparison against the delivered data rather than a flag cleared when
//   the write returns: see `_awaiting`.
//
// WHAT THIS SCREEN FOUND AND DID NOT FIX HERE:
//   · (Fixed 2026-09-14.) The repository's reasons used to be hard-coded
//     ENGLISH and were printed verbatim. It now also writes a stable
//     `availabilityCode`, and this page and 2e/4c word it through
//     `cartBlockedLabel`; the English sentence stays on the row for logs.
//   · `cart_items` has a `set_cart_items_updated_at` BEFORE UPDATE trigger and
//     `getCartItemsSnapshot` orders by `updated_at DESC`, so writing a
//     quantity moves that row to the top of the list — under the finger still
//     on the + button. The list is therefore sorted here by `created_at`
//     ascending, which is stable under a quantity write and is also the order
//     `marketplace_checkout` walks the cart in.
//
// SCOPE: below `AgoraTokens.webBreakpoint` (900) this is the mobile
//   composition, clamped to the 424 frame the spec was drawn at. From 900 up
//   it is 4c's split — the list in a form column capped at
//   `webFormColumnMax`, the subtotal and the action pinned beside it in a
//   `webSideColumn400` panel. One page, one set of handlers, two compositions;
//   the money path is not duplicated, and the widths are worked through on
//   `_CartPageState._desktopBody`.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../compat/firestore_adapter.dart';
import '../../../helpers/app_logger.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/snackbar_helper.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/direct_checkout_provider.dart';
import '../../../providers/order_cart_provider.dart'
    show cartItemCountProvider, cartItemsProvider, cartTotalProvider;
import '../../../providers/repository_providers.dart';
import '../../../services/supabase/supabase_client.dart';
import '../../Notification/commerce_ui.dart';
import '../../checkout/checkout_data.dart';
import '../../checkout/widgets/money_text.dart';
import '../../checkout/widgets/show_order_summary.dart';

/// Spec 2e: "Item card pad 12 r16 · 1px split rule".
///
/// The same numbers `cart_product_widget.dart` uses, and deliberately the same
/// file-local constants rather than tokens — that file states why (12 is below
/// the spec's spacing rhythm and is one card's inset on one screen).
const double _itemCardPad = 12;
const double _splitRuleGap = _itemCardPad;

/// Vertical rhythm inside a row's text column — leading between three lines of
/// one paragraph, not spacing between blocks. The same values
/// `widgets/product_widget.dart` uses, so a cart line and a checkout line have
/// the same internal proportions.
const double _nameToMeta = 2;
const double _metaToPrice = 6;

/// Gap between the thumbnail and the text column (2e's own), and the air
/// around the controls on the price line.
const double _thumbGap = AgoraTokens.s10;
const double _controlGap = 8;

/// Between the desktop back row, the heading, and the list under it.
const double _backToHeading = AgoraTokens.s16;
const double _headingToList = AgoraTokens.s22;

/// Spec 2e: "Totals bar pad 16/18/18".
const double _barPadTop = AgoraTokens.s16;
const double _barPadHorizontal = AgoraTokens.s18;
const double _barPadBottom = AgoraTokens.s18;

/// Spec 4c draws its summary panel in the step cards' "pad 18 r18".
const double _summaryPad = AgoraTokens.s18;

/// Leading between the rows of the summary. Spec 2e: 6; spec 4c: "Summary rows
/// 13px rhythm".
const double _rowGap = 6;
const double _summaryRowGap = 13;

/// The gap before the action.
const double _rowsToAction = 12;

/// Air above and below each desktop column's scroll content.
const double _columnPadVertical = AgoraTokens.s26;

/// How far the quantity numeral may grow with the reader's text setting.
///
/// The same 1.3 ceiling `MoneyText` puts on the price it sits beside, and for
/// the same reason: the stepper's two glyph boxes are a fixed 30, so the
/// numeral between them is the only part that can push the control wider than
/// the run it shares with a price.
const double _quantityMaxScale = 1.3;

/// The stepper's parts. The glyph boxes are [AgoraTokens.iconButton30] — below
/// [AgoraTokens.minTarget], the precedent screen 1c sets for a control this
/// size — and the control is [AgoraTokens.minTarget] TALL, so the vertical half
/// of the target is honoured in full and the box lines up with the remove
/// control beside it.
const double _stepperButton = AgoraTokens.iconButton30;
const double _stepperHeight = AgoraTokens.minTarget;
const double _stepperNumeralMin = 22;

/// One line of the cart: the row as the database holds it, the row as checkout
/// reads it, and the id the write paths address it by.
///
/// [raw] is kept untouched. It is the map staged into `cartCheckoutProvider`
/// on the way to checkout, and `checkout_data.dart` reads that staged copy
/// FIRST — so anything this page did to it would become the thing the shopper
/// is charged for. Nothing here rebuilds it.
class _CartLine {
  const _CartLine({
    required this.docId,
    required this.raw,
    required this.line,
    required this.isBlocked,
  });

  /// `cart_items.id`, from the adapter's own document id — the value
  /// `removeFromCart` and `updateCartItemQuantity` take.
  final String docId;

  final Map<String, dynamic> raw;

  /// The row normalised exactly as `/CheckOut` normalises it. Built here so
  /// the cart and the checkout cannot disagree about a name, a price or a
  /// quantity: there is one `CheckoutLine.from`, and both screens call it.
  final CheckoutLine line;

  /// The repository's verdict, read from the raw row rather than from
  /// [CheckoutLine.isBlocked] — that getter is null-reasoned, so a row blocked
  /// without a sentence would read as orderable. Blocked is blocked.
  final bool isBlocked;

  /// The repository's verdict in the reader's language, or the generic
  /// sentence when the row carries no code this app knows.
  String reason(AppLocalizations l10n) => cartBlockedLabel(l10n, line);
}

/// The subtotal and the unit count behind it.
class _CartMoney {
  const _CartMoney({required this.subtotal, required this.itemCount});

  final double subtotal;
  final int itemCount;
}

/// The cart. Routed at `/CartPage`, pushed — never a tab — so it carries its
/// own way back.
class CartPage extends ConsumerStatefulWidget {
  const CartPage({super.key});

  @override
  ConsumerState<CartPage> createState() => _CartPageState();
}

class _CartPageState extends ConsumerState<CartPage> {
  /// The `cart_items.id`s with a write in flight. Disables that row's own
  /// controls so a second tap cannot race the first.
  final Set<String> _pending = <String>{};

  /// docId → the quantity this page last wrote and has NOT yet seen come back.
  ///
  /// This is the gate that matters, and it is about money. The maps staged
  /// into `cartCheckoutProvider` are the maps the STREAM last delivered, and
  /// the stream is slower than the write: `observeCart` answers a
  /// `postgres_changes` event by re-running `getCartItemsSnapshot`, which
  /// re-selects the cart and then a product row and a store row PER LINE. So
  /// the moment `updateCartItemQuantity` returns is several round trips before
  /// `lines` knows about it. Re-enabling Checkout on the write alone would
  /// leave exactly the window it is meant to close: tap +, tap Checkout, and
  /// the screen shows one unit while `marketplace_checkout` charges two.
  ///
  /// So the gate is not a timer and not a flag cleared in a `finally` — it is
  /// a comparison against the data. An entry stands until the cart delivers
  /// that row at the quantity that was written (or stops delivering the row at
  /// all, which is the remove and checkout paths), and Checkout is disabled
  /// while any entry still disagrees. Bounded by the cart's size: a repeat
  /// write to one row replaces its entry.
  final Map<String, int> _awaiting = <String, int>{};

  /// The `cart_items.id`s this page deleted and the cart has not yet stopped
  /// delivering.
  ///
  /// THE BUG THIS FIXES (2026-09-15, "removed items stay on screen"). `getCart`
  /// is `observeCart`, a realtime `.stream().eq('user_id', …)`. Supabase does
  /// not deliver a DELETE to a filtered subscription — the old row carries only
  /// the primary key, so the filter cannot match it — and the `asyncMap`
  /// re-read never ran. "Item removed" showed and the line stayed until some
  /// other cart event arrived. INSERTs carry the whole row, which is why adds
  /// always appeared and only removals looked stuck.
  ///
  /// Since the second 2026-09-15 pass `observeCart` also listens for DELETEs
  /// on an unfiltered channel and re-reads when a deleted id is one of its
  /// rows, so deletes from another device or from `marketplace_checkout` reach
  /// the stream too. That channel is additive and unverified on this project,
  /// so a delete made HERE still does both of the following. It hides the row
  /// here at once, and it invalidates `getCart` so the stream re-subscribes and
  /// re-reads even if realtime never delivers the DELETE.
  /// Hiding is not staging a guess: the server has already confirmed the row
  /// is gone, so a cart without it is the cart `marketplace_checkout` will
  /// walk. An entry is dropped as soon as a delivered snapshot no longer holds
  /// the row (see [_lines]); until then the stale copy the reconnecting stream
  /// still carries is filtered out.
  final Set<String> _removed = <String>{};

  // ── Writes ────────────────────────────────────────────────────────────────

  /// The signed-out guard and `cartRepo.removeFromCart(docId)` as before. On
  /// success the row is hidden and the cart re-read (see [_removed]); a failure
  /// is worded in the reader's language instead of printing the exception.
  Future<void> _removeFromCart(String docId) async {
    if (_pending.contains(docId)) return;

    final l10n = AppLocalizations.of(context)!;
    final userId = ref.read(supabaseProvider).userId;

    if (userId == null || userId.isEmpty) {
      SnackBarHelper.error(context, l10n.userNotAuthenticated);
      return;
    }

    setState(() => _pending.add(docId));
    try {
      await ref.read(cartRepositoryProvider).removeFromCart(docId);
      if (!mounted) return;
      _removed.add(docId);
      // Kept although `observeCart`'s delete channel should now hear this
      // delete: the channel is not verified live, and this re-read is.
      // The stream provider itself, not a derived one: the shell's cart badge
      // and the You tab's cart tile are `youCartItemCountProvider`, which is
      // derived from `getCart` — invalidating only a derived provider would
      // re-map the same stale snapshot. The Future providers are the ones
      // checkout falls back to when nothing is staged.
      ref.invalidate(getCart);
      ref.invalidate(cartItemsProvider(userId));
      ref.invalidate(cartTotalProvider(userId));
      ref.invalidate(cartItemCountProvider(userId));
      SnackBarHelper.success(context, l10n.itemRemovedFromCart);
    } catch (error) {
      AppLogger.warning('Cart line $docId could not be removed: $error');
      if (!mounted) return;
      SnackBarHelper.error(context, l10n.failedToRemoveItem);
    } finally {
      if (mounted) setState(() => _pending.remove(docId));
    }
  }

  /// New. The screen this replaces had no quantity control at all — it read
  /// `quantity` into its totals and offered no way to change it, so a shopper
  /// who wanted two of something had to leave and come back through the
  /// product page.
  ///
  /// There is no ceiling here because the row does not carry one: the stock
  /// figure lives on `products`, and `getCartItemsSnapshot` turns it into a
  /// verdict (`isCheckoutBlocked`) rather than a number. So an increment past
  /// the stock is allowed to happen and comes back as the repository's own
  /// blocked reason on that line, with checkout disabled — the same treatment
  /// a sold-out line gets, and honest about which line is the problem. The
  /// alternative, guessing the ceiling by parsing an English sentence, is
  /// worse.
  Future<void> _setQuantity(String docId, int newQuantity) async {
    if (_pending.contains(docId) || newQuantity < 1) return;

    final l10n = AppLocalizations.of(context)!;
    final userId = ref.read(supabaseProvider).userId;

    if (userId == null || userId.isEmpty) {
      SnackBarHelper.error(context, l10n.userNotAuthenticated);
      return;
    }

    setState(() => _pending.add(docId));
    try {
      await ref.read(cartRepositoryProvider).updateCartItemQuantity(
            cartId: docId,
            newQuantity: newQuantity,
          );
      if (!mounted) return;
      // Recorded only on success, and cleared by the cart agreeing with it —
      // never by this method. See [_awaiting].
      _awaiting[docId] = newQuantity;
    } catch (_) {
      // Nothing was written, so nothing is awaited. Any earlier entry for this
      // row is dropped too: it is no longer something this page knows.
      _awaiting.remove(docId);
      if (!mounted) return;
      SnackBarHelper.error(context, l10n.cartQuantityFailed);
    } finally {
      if (mounted) setState(() => _pending.remove(docId));
    }
  }

  /// True while a quantity this page wrote has not yet come back from the
  /// cart, which is the state in which the staged maps would understate the
  /// order. See [_awaiting] for why this is compared rather than timed.
  ///
  /// Entries that HAVE been confirmed are dropped here rather than in a
  /// post-frame callback. Dropping them cannot change the answer — a satisfied
  /// entry contributes nothing to it — so this mutates a field without
  /// requiring a rebuild, and the map cannot outlive what it describes. That
  /// matters for one case in particular: a confirmed entry left in place would
  /// disagree again the moment the same row changed from another device, and
  /// would disable Checkout for good.
  bool _hasUnconfirmedWrite(List<_CartLine> lines) {
    if (_awaiting.isEmpty) return false;

    var unconfirmed = false;
    _awaiting.removeWhere((docId, written) {
      final matches = lines.where((row) => row.docId == docId);
      // The row is gone — removed, or ordered. There is no stale copy of it
      // left to stage, so the entry has done its job.
      if (matches.isEmpty) return true;
      if (matches.first.line.quantity == written) return true;
      unconfirmed = true;
      return false;
    });
    return unconfirmed;
  }

  /// Preserved verbatim, including the order of the two provider calls.
  /// `checkout_data.dart`'s `checkoutLinesProvider` reads
  /// `cartCheckoutProvider` FIRST, so this staging IS the checkout's input; the
  /// maps handed over are the ones the stream delivered, untouched.
  ///
  /// Checkout opens through the `/CheckOut` route, the way 1d's Buy now does,
  /// not a `MaterialPageRoute`. The pageless route left the web URL at
  /// `/CartPage`, so browser back from checkout skipped the cart. The route
  /// builds the same `const CheckOut()`, and the staging survives the push:
  /// `cartCheckoutProvider` and `directCheckoutProvider` are plain
  /// `StateNotifierProvider`s, not autoDispose.
  ///
  /// The blocked check stays even though the button is disabled when it would
  /// fire. It is the same belt-and-braces 2e keeps on its own Place order —
  /// `/CheckOut` is routable, and 1d's Buy now reaches it without passing
  /// through here at all.
  void _proceedToCheckout(List<_CartLine> lines) {
    final l10n = AppLocalizations.of(context)!;

    if (lines.isEmpty) {
      SnackBarHelper.error(context, l10n.cartEmpty);
      return;
    }

    for (final row in lines) {
      if (row.isBlocked) {
        SnackBarHelper.error(context, row.reason(l10n));
        return;
      }
    }

    ref
        .read(cartCheckoutProvider.notifier)
        .setCartItems(lines.map((row) => row.raw).toList());
    ref.read(directCheckoutProvider.notifier).clear();

    context.push('/CheckOut');
  }

  // ── Reading the cart ──────────────────────────────────────────────────────

  /// The cart in a stable order.
  ///
  /// `getCartItemsSnapshot` orders by `updated_at DESC` and `cart_items` has a
  /// BEFORE UPDATE trigger that bumps `updated_at`, so a quantity write would
  /// otherwise throw its own row to the top of the list mid-tap. `created_at`
  /// does not move, and it is the order `marketplace_checkout` walks the cart
  /// in (`ORDER BY created_at`), so the list, the staged copy and the order the
  /// server builds all agree. Rows with no `created_at` fall back to the
  /// snapshot's own order, which the index tiebreak keeps — Dart's `sort` is
  /// not stable on its own.
  List<_CartLine> _lines(QuerySnapshot<Map<String, dynamic>>? snapshot) {
    if (snapshot == null) return const <_CartLine>[];

    // A removed row stays hidden only while a snapshot still carries it; once
    // one arrives without it, the entry has done its job. Mutated without a
    // rebuild for the reason [_hasUnconfirmedWrite] gives: dropping a satisfied
    // entry cannot change what is drawn.
    if (_removed.isNotEmpty) {
      final delivered = <String>{for (final doc in snapshot.docs) doc.id};
      _removed.removeWhere((docId) => !delivered.contains(docId));
    }

    final rows = <_CartLine>[];
    for (final doc in snapshot.docs) {
      if (_removed.contains(doc.id)) continue;
      final raw = doc.data();
      rows.add(
        _CartLine(
          docId: doc.id,
          raw: raw,
          line: CheckoutLine.from(raw),
          isBlocked: raw['isCheckoutBlocked'] == true,
        ),
      );
    }

    final order = List<int>.generate(rows.length, (index) => index)
      ..sort((a, b) {
        final byAge = _createdAt(rows[a]).compareTo(_createdAt(rows[b]));
        return byAge != 0 ? byAge : a.compareTo(b);
      });
    return <_CartLine>[for (final index in order) rows[index]];
  }

  DateTime _createdAt(_CartLine row) =>
      DateTime.tryParse(row.raw['created_at']?.toString() ?? '') ??
      DateTime.fromMillisecondsSinceEpoch(0);

  /// Why this cart cannot be checked out, or null.
  ///
  /// One reason, not a list — the rule `checkoutBlockedLineProvider` states
  /// for the same three conditions.
  String? _blockedReason(List<_CartLine> lines, AppLocalizations l10n) {
    for (final row in lines) {
      if (row.isBlocked) return row.reason(l10n);
    }
    return null;
  }

  /// Whether each blocked line should also carry its reason.
  ///
  /// A split cart is the case this exists for: `cart_repository` stamps the
  /// SAME code (`mixed_store`) on every row, and repeating its sentence under
  /// all five items would read as five faults
  /// rather than one. So a reason is marked against a line only when it
  /// identifies something — when some lines are fine and some are not, or when
  /// the blocked lines disagree about why. Otherwise the summary states it
  /// once. The cart is the only screen where a split cart can actually be
  /// fixed, so this is the blocked state that most needs to read clearly.
  bool _showsPerLineReason(List<_CartLine> lines, AppLocalizations l10n) {
    final blocked = lines.where((row) => row.isBlocked).toList();
    if (blocked.isEmpty) return false;
    if (blocked.length < lines.length) return true;
    return blocked.map((row) => row.reason(l10n)).toSet().length > 1;
  }

  /// Σ quantity and Σ price × quantity — the arithmetic the screen this
  /// replaces did, routed through `CheckoutLine`'s own coalescing so the cart
  /// and the checkout cannot arrive at two different numbers for one cart.
  _CartMoney _money(List<_CartLine> lines) {
    var subtotal = 0.0;
    var itemCount = 0;
    for (final row in lines) {
      subtotal += row.line.lineTotal;
      itemCount += row.line.quantity;
    }
    return _CartMoney(subtotal: subtotal, itemCount: itemCount);
  }

  /// Loading, a failed load, or an empty cart — 2e's three states in 2e's
  /// words. Null when there are lines to show.
  ///
  /// A cart that has lines is never replaced by any of these: a stream that
  /// reconnects re-enters `AsyncLoading` while still holding its value, and a
  /// spinner over a cart the reader can see is a flicker, not a state.
  Widget? _unavailable(
    AsyncValue<QuerySnapshot<Map<String, dynamic>>> state,
    List<_CartLine> lines,
  ) {
    if (lines.isNotEmpty) return null;
    final l10n = AppLocalizations.of(context)!;

    if (state.hasError) {
      return EmptyStateWidget(
        icon: Icons.error_outline_rounded,
        title: l10n.somethingWentWrong,
        // 2e's sentence, and as true here: nothing has been ordered, because
        // ordering happens on the next screen.
        message: l10n.checkoutLoadFailedBody,
        actionLabel: l10n.retry,
        onAction: () => ref.invalidate(getCart),
      );
    }

    if (!state.hasValue) {
      return const Center(child: CircularProgressIndicator());
    }

    // Signed out and empty are the same thing to `getCart` — it answers a null
    // user with an empty snapshot — so the distinction is drawn from the same
    // provider the write paths check, not from a second source that could
    // disagree with them.
    final signedIn = ref.read(supabaseProvider).userId?.isNotEmpty == true;
    return EmptyStateWidget(
      icon: Icons.shopping_bag_outlined,
      title: l10n.cartEmpty,
      message: signedIn ? l10n.checkoutEmptyBody : l10n.userNotAuthenticated,
    );
  }

  // ── Composition ───────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    final cartState = ref.watch(getCart);
    final lines = _lines(cartState.valueOrNull);
    final money = _money(lines);
    final blockedReason = _blockedReason(lines, l10n);
    final perLineReason = _showsPerLineReason(lines, l10n);
    final unavailable = _unavailable(cartState, lines);

    // One expression, read by both compositions. A quantity the cart has not
    // confirmed yet counts as blocking, for the money reason [_awaiting]
    // gives; a write still in flight counts too, since its row's controls are
    // disabled and the action beside them should not be live either.
    final VoidCallback? onCheckout = lines.isEmpty ||
            blockedReason != null ||
            _pending.isNotEmpty ||
            _hasUnconfirmedWrite(lines)
        ? null
        : () => _proceedToCheckout(lines);

    // Chosen from the width this page was given, not from the window.
    // `/CartPage` is a full-width pushed route outside the tab shell, so the
    // two happen to be the same here — but 900 is the project's breakpoint and
    // a `LayoutBuilder` is what every other screen branches on.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final isWide = constraints.maxWidth >= AgoraTokens.webBreakpoint;

        return Scaffold(
          backgroundColor: theme.colorScheme.surface,
          body: SafeArea(
            // The mobile composition's own bottom inset is added by the totals
            // bar below, so the body must not claim it twice.
            bottom: isWide,
            child: isWide
                // An empty, failed or loading cart still needs its way back:
                // the desktop back control lives inside `_desktopBody`'s
                // heading, so without this header the state stood alone on a
                // routed page with nothing to leave by.
                ? (unavailable != null
                    ? Column(
                        children: <Widget>[
                          _CartHeader(itemCount: money.itemCount),
                          Expanded(child: unavailable),
                        ],
                      )
                    : _desktopBody(
                      lines: lines,
                      money: money,
                      blockedReason: blockedReason,
                      perLineReason: perLineReason,
                      onCheckout: onCheckout,
                    ))
                : _mobileBody(
                    unavailable: unavailable,
                    lines: lines,
                    money: money,
                    perLineReason: perLineReason,
                  ),
          ),
          bottomNavigationBar: isWide || lines.isEmpty
              ? null
              : _mobileTotalsBar(
                  money: money,
                  blockedReason: blockedReason,
                  onCheckout: onCheckout,
                ),
        );
      },
    );
  }

  /// Spec 2e's frame: the header, then one scroll, with the figure pinned
  /// under it.
  ///
  /// WIDTHS. The body is min(424, viewport). At 424 the page inset leaves a
  /// 388 card; its 1px border and 12 pad leave 362 inside; the 52 thumbnail
  /// and its 10 gap leave a 300-wide text column. At 320 the same arithmetic
  /// gives 284 · 258 · 196. What happens in those 196 is worked through on
  /// [_CartRow].
  Widget _mobileBody({
    required Widget? unavailable,
    required List<_CartLine> lines,
    required _CartMoney money,
    required bool perLineReason,
  }) {
    return Center(
      // `SizedBox` still honours the incoming constraints, so this is
      // min(424, viewport) — a clamp on a tablet, a no-op on a 320 phone.
      child: SizedBox(
        width: AgoraTokens.mobileFrame.width,
        child: Column(
          children: <Widget>[
            _CartHeader(itemCount: money.itemCount),
            Expanded(
              child: unavailable ??
                  ListView(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AgoraTokens.mobilePageInset,
                      AgoraTokens.s10,
                      AgoraTokens.mobilePageInset,
                      AgoraTokens.s26,
                    ),
                    children: <Widget>[
                      _CartItemCard(
                        lines: lines,
                        pending: _pending,
                        showsReason: perLineReason,
                        onQuantity: _setQuantity,
                        onRemove: _removeFromCart,
                      ),
                    ],
                  ),
            ),
          ],
        ),
      ),
    );
  }

  /// Spec 2e's pinned bar, holding a subtotal instead of a total.
  Widget _mobileTotalsBar({
    required _CartMoney money,
    required String? blockedReason,
    required VoidCallback? onCheckout,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        // A rule, not a shadow — the spec's system line is "hairline 1px · no
        // shadows".
        border: Border(
          top: BorderSide(
            color: AgoraTokens.hairlineOn(context),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          // ⚠️ `heightFactor: 1` is load-bearing, not styling. The Scaffold
          // lays `bottomNavigationBar` out with `fullWidthConstraints`, whose
          // `maxHeight` is the SCREEN HEIGHT (finite), and `RenderPositionedBox`
          // shrink-wraps its height only when `heightFactor` is set or
          // `maxHeight` is infinite. Without it this `Center` sized itself to
          // the whole screen, so `bottomWidgetsHeight` became the screen height
          // and the Scaffold handed the body a maxHeight of ZERO — the cart
          // list was a zero-height viewport that painted nothing, on every
          // phone. Screen 2e's totals bar had the identical bug and was
          // reported as "checkout doesn't show the full details on mobile".
          heightFactor: 1,
          // The rule spans the viewport; the figures under it stay in the 424
          // frame the body is clamped to, so the two columns of type line up.
          child: SizedBox(
            width: AgoraTokens.mobileFrame.width,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                _barPadHorizontal,
                _barPadTop,
                _barPadHorizontal,
                _barPadBottom,
              ),
              child: _CartTotals(
                subtotal: money.subtotal,
                itemCount: money.itemCount,
                blockedReason: blockedReason,
                onCheckout: onCheckout,
                rowGap: _rowGap,
                numeralStyle: AgoraTokens.numeral22,
                buttonHeight: AgoraTokens.dockedActionHeight,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Spec 4c's split, carrying a cart instead of a form: the list in the form
  /// column, the figure and the action pinned beside it.
  ///
  /// WIDTHS THIS WAS BUILT AGAINST (viewport → list column; summary 400,
  /// gap 26, page inset 32 a side — 4c's own formula, so the two screens either
  /// side of this step have the same shape at every width)
  ///   available = viewport − 2×32;  list = min(available − 426, 700).
  ///   1440 → 1376 available → list 700 (capped), composition 1126, centred.
  ///          Card inner 674, row text column 612.
  ///   1272 → 1208 available → list 700 (capped), composition 1126.
  ///   1024 →  960 available → list 534. Card inner 508, text column 446.
  ///    900 →  836 available → list 410. Card inner 384, text column 322 —
  ///          still wider than the 300 the mobile composition gives the same
  ///          column on the 424 frame, so the split holds at every width this
  ///          branch runs at and there is no stacked fallback to maintain.
  ///          Summary inner width is 362 at every width.
  ///    899 → the mobile composition.
  ///   Vertically each column is its own scrollable, so neither a short window
  ///   nor Arabic at a raised text scale can overflow the page.
  Widget _desktopBody({
    required List<_CartLine> lines,
    required _CartMoney money,
    required String? blockedReason,
    required bool perLineReason,
    required VoidCallback? onCheckout,
  }) {
    const double summaryCost =
        AgoraTokens.webSideColumn400 + AgoraTokens.webColumnGap;

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // Written out rather than `clamp`, which returns `num`.
        final double available =
            constraints.maxWidth - AgoraTokens.webContentInset * 2;
        final double room = available - summaryCost;
        final double list = room <= 0
            ? 0
            : (room > AgoraTokens.webFormColumnMax
                ? AgoraTokens.webFormColumnMax
                : room);

        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: list + summaryCost,
            height: constraints.maxHeight,
            // A `Row` in the ambient direction: the list is at the start, so in
            // Arabic it stands on the right and the summary on the left.
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: list,
                  child: ListView(
                    padding: const EdgeInsetsDirectional.symmetric(
                      vertical: _columnPadVertical,
                    ),
                    children: <Widget>[
                      _CartDesktopHeading(lines: lines),
                      const SizedBox(height: _headingToList),
                      _CartItemCard(
                        lines: lines,
                        pending: _pending,
                        showsReason: perLineReason,
                        onQuantity: _setQuantity,
                        onRemove: _removeFromCart,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AgoraTokens.webColumnGap),
                SizedBox(
                  width: AgoraTokens.webSideColumn400,
                  // Its own scrollable, so a short window can still reach the
                  // action without scrolling the cart away.
                  child: SingleChildScrollView(
                    padding: const EdgeInsetsDirectional.symmetric(
                      vertical: _columnPadVertical,
                    ),
                    child: Container(
                      padding: const EdgeInsetsDirectional.all(_summaryPad),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(AgoraTokens.r18),
                        border: Border.all(
                          color: AgoraTokens.hairlineOn(context),
                        ),
                      ),
                      child: _CartTotals(
                        subtotal: money.subtotal,
                        itemCount: money.itemCount,
                        blockedReason: blockedReason,
                        onCheckout: onCheckout,
                        // Spec 4c: "Summary rows 13px rhythm", "total 26/900",
                        // and a 52-high primary action.
                        rowGap: _summaryRowGap,
                        numeralStyle: AgoraTokens.numeral26,
                        buttonHeight: AgoraTokens.primaryButtonMax,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Back out of the cart. Pushed from 1d and from the You tab, so the Navigator
/// is the thing to ask; nothing to pop means someone typed the URL.
void _leaveCart(BuildContext context) {
  final navigator = Navigator.of(context);
  if (navigator.canPop()) {
    navigator.pop();
  } else {
    context.go('/');
  }
}

/// "← Cart ⋯ 2 items" — 2e's header, with 2e's own item count.
class _CartHeader extends ConsumerWidget {
  const _CartHeader({required this.itemCount});

  final int itemCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
        AgoraTokens.mobilePageInset,
        0,
      ),
      child: Row(
        children: <Widget>[
          _BackBox(onPressed: () => _leaveCart(context)),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Text(
              l10n.cart,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.displayMobile22)
                  .copyWith(color: colorScheme.onSurface),
            ),
          ),
          if (itemCount > 0) ...<Widget>[
            const SizedBox(width: AgoraTokens.s10),
            Text(
              // Prose, so the locale's own digits — unlike the prices below,
              // which stay Western.
              l10n.checkoutItemCount(
                itemCount,
                localeCount(context, itemCount),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.label125)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}

/// "← Cart", then "2 items from Store name" — 4c's heading, one screen before
/// 4c.
class _CartDesktopHeading extends ConsumerWidget {
  const _CartDesktopHeading({required this.lines});

  final List<_CartLine> lines;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    var itemCount = 0;
    for (final row in lines) {
      itemCount += row.line.quantity;
    }
    final count =
        l10n.checkoutItemCount(itemCount, localeCount(context, itemCount));

    // One store by construction — `marketplace_checkout` rejects a split cart
    // — but the name is printed only when the lines actually agree on one. A
    // cart that does span two is blocked, says so in the summary, and gets the
    // count alone here rather than one store's name over another's goods.
    final stores = <String>{
      for (final row in lines)
        if (row.line.storeName.trim().isNotEmpty) row.line.storeName.trim(),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            _BackBox(onPressed: () => _leaveCart(context)),
            const SizedBox(width: AgoraTokens.s10),
            Expanded(
              child: Text(
                l10n.cart,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.title15)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
        const SizedBox(height: _backToHeading),
        // Unbounded lines, deliberately: this is inside the column's scroll, so
        // a long store name in Arabic at a raised text scale wraps rather than
        // ellipsising the one fact the heading exists to state.
        Text(
          stores.length == 1
              ? l10n.checkoutDesktopHeading(count, stores.first)
              : count,
          style: ref
              .localizedStyle(AgoraTokens.title28)
              .copyWith(color: colorScheme.onSurface),
        ),
      ],
    );
  }
}

/// The 34 back box 2e's header draws.
class _BackBox extends StatelessWidget {
  const _BackBox({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Tooltip(
      message: l10n.back,
      child: Material(
        color: colorScheme.surfaceContainerHighest.withOpacity(0.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r12),
          side: BorderSide(color: AgoraTokens.hairlineOn(context)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: AgoraTokens.iconButton34,
            height: AgoraTokens.iconButton34,
            child: Icon(
              // Declares `matchTextDirection`, so it mirrors in Arabic on its
              // own (the rounded variant does too); never swap it by hand.
              Icons.arrow_back,
              size: AgoraTokens.icon19,
              color: colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

/// Every line in the cart, in one card — spec 2e, "Item card pad 12 r16 · 1px
/// split rule". One card and not one per product, for the reason
/// `cart_product_widget.dart` gives: these items ship together or not at all,
/// and two cards would suggest two decisions.
class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.lines,
    required this.pending,
    required this.showsReason,
    required this.onQuantity,
    required this.onRemove,
  });

  final List<_CartLine> lines;
  final Set<String> pending;
  final bool showsReason;
  final void Function(String docId, int newQuantity) onQuantity;
  final void Function(String docId) onRemove;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < lines.length; i++) {
      if (i > 0) {
        children.add(const SizedBox(height: _splitRuleGap));
        children.add(
          Divider(
            height: AgoraTokens.hairlineWidth,
            thickness: AgoraTokens.hairlineWidth,
            // A themed page surface, so the theme's rule — the flat
            // `AgoraTokens.hairline` is a light-blue overlay drawn for the
            // spec's navy signage and computes to roughly 1.05:1 on a light
            // page.
            color: AgoraTokens.hairlineOn(context),
          ),
        );
        children.add(const SizedBox(height: _splitRuleGap));
      }
      final row = lines[i];
      children.add(
        _CartRow(
          row: row,
          isPending: pending.contains(row.docId),
          showsReason: showsReason,
          onQuantity: onQuantity,
          onRemove: onRemove,
        ),
      );
    }

    return Container(
      padding: const EdgeInsetsDirectional.all(_itemCardPad),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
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

/// One line of the cart — 2e's checkout row, plus the two controls checkout
/// does not have.
///
/// WHAT GIVES WAY, AND WHERE. The price, the stepper and the remove control
/// share the third line of the text column, and that column is 300 wide on the
/// 424 frame and 196 on a 320 phone. The stepper is a fixed 84 (two 30 glyph
/// boxes, a numeral floored at 22, a 1px border a side) and remove is a fixed
/// 30, so the controls form an 8-gapped 122-wide block that does not shrink —
/// a target that shrinks is a target that gets missed. The price is the other
/// child, and it is the one that yields.
///
///   424, base scale:  price ≈ 80 + 8 + controls 122 = 210 of 300. One line,
///                     price at the start, controls at the end.
///   320, base scale:  210 wanted, 196 available. The `Wrap` breaks: the price
///                     takes the first run and the controls take their own,
///                     whole.
///   320, Arabic, 1.3: the price is capped at 1.3 by `MoneyText`'s own scaler
///                     (≈ 95) and the quantity numeral at 1.3 here (controls
///                     ≈ 126). Two runs of 95 and 126, both inside 196.
///   320, Arabic, 3.0: identical — both ceilings are already reached at 1.3,
///                     and the name and meta lines are `maxLines: 1` with
///                     ellipsis, so the only thing that grows past here is the
///                     row's HEIGHT, inside a `ListView`. Nothing overflows.
///
/// A `Wrap` rather than a `Row` is the choice 4c's `_SummaryLine` makes for the
/// same reason: when two things cannot share a width, one takes its own run
/// instead of overflowing or being cut. And the price sits in a `FittedBox`
/// rather than being allowed to ellipsise, because a price that ellipsises is
/// a wrong price — "1,17…" is a number a shopper will read as one. That is
/// `show_order_summary`'s rule, applied to the line figure.
class _CartRow extends ConsumerWidget {
  const _CartRow({
    required this.row,
    required this.isPending,
    required this.showsReason,
    required this.onQuantity,
    required this.onRemove,
  });

  final _CartLine row;
  final bool isPending;
  final bool showsReason;
  final void Function(String docId, int newQuantity) onQuantity;
  final void Function(String docId) onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final line = row.line;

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
                // fulfilment fact the schema holds per item; the delivery
                // window the design asked for does not exist and is not
                // invented here. The same line 2e's row prints.
                _metaLine(l10n),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.label115)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: _metaToPrice),
              Wrap(
                spacing: _controlGap,
                runSpacing: _controlGap,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: MoneyText(
                      // Unit price, not the line total: the quantity is on the
                      // control right beside it, and a "1,000" whose figure is
                      // already doubled is a lie a shopper has no way to
                      // catch. 2e's row states the same rule.
                      amount: line.unitPrice,
                      numeralStyle: AgoraTokens.numeral17,
                      currencyStyle:
                          AgoraTokens.label115.copyWith(fontSize: 10),
                      color: AgoraTokens.accentOn(context),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      _QuantityStepper(
                        quantity: line.quantity,
                        isPending: isPending,
                        onChanged: (next) => onQuantity(row.docId, next),
                      ),
                      const SizedBox(width: _controlGap),
                      _RowAction(
                        icon: Icons.delete_outline_rounded,
                        label: l10n.remove,
                        color: colorScheme.error,
                        onPressed: isPending ? null : () => onRemove(row.docId),
                      ),
                    ],
                  ),
                ],
              ),
              if (showsReason && row.isBlocked) ...<Widget>[
                const SizedBox(height: _metaToPrice),
                _BlockedNote(reason: row.reason(l10n)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// "Store name · delivery", or the fulfilment alone when the store's name is
  /// the thing we do not have. A separator with nothing before it reads as a
  /// missing field.
  String _metaLine(AppLocalizations l10n) {
    final fulfilment = row.line.isDelivery
        ? l10n.checkoutLineDelivery
        : l10n.checkoutLinePickup;
    final store = row.line.storeName.trim();
    if (store.isEmpty) return fulfilment;
    return '$store · $fulfilment';
  }
}

/// "− n +".
///
/// Mirrored in Arabic, unlike the "× 2" multiplier 2e prints in the same
/// position: that is part of a price expression and is pinned LTR, while this
/// is a spatial control and an RTL reader expects decrement and increment to
/// swap sides with everything else. The NUMERAL inside it stays Western
/// ([AgoraTokens.numerals]), because it shares a line with a price.
class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.quantity,
    required this.isPending,
    required this.onChanged,
  });

  final int quantity;
  final bool isPending;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Container(
      height: _stepperHeight,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AgoraTokens.r9),
        border: Border.all(color: AgoraTokens.hairlineOn(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _RowAction(
            icon: Icons.remove_rounded,
            label: l10n.cartDecreaseQuantity,
            color: colorScheme.onSurface,
            // One is the floor. Stepping below it would delete the line —
            // `updateCartItemQuantity` forwards a zero to `removeFromCart` —
            // and a control that silently becomes a delete is not a control.
            // The remove action is right beside it and says what it does.
            onPressed: isPending || quantity <= 1
                ? null
                : () => onChanged(quantity - 1),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: _stepperNumeralMin),
            child: Text(
              latinInt(quantity),
              textAlign: TextAlign.center,
              maxLines: 1,
              // Western digits, left to right in both languages: this numeral
              // belongs to the price line it shares.
              textDirection: TextDirection.ltr,
              textScaler: MediaQuery.textScalerOf(context)
                  .clamp(maxScaleFactor: _quantityMaxScale),
              style: AgoraTokens.numerals(AgoraTokens.label125)
                  .copyWith(color: colorScheme.onSurface),
            ),
          ),
          _RowAction(
            icon: Icons.add_rounded,
            label: l10n.cartIncreaseQuantity,
            color: colorScheme.onSurface,
            onPressed: isPending ? null : () => onChanged(quantity + 1),
          ),
        ],
      ),
    );
  }
}

/// A 30-wide, [AgoraTokens.minTarget]-tall control carrying one glyph.
///
/// 30 is screen 1c's precedent for a control this size (its add-to-cart tile is
/// "30×30 r9"); the extra height is what brings the touch area back towards the
/// spec's own minimum on the axis where there is room for it — three of these
/// sit in a row already competing for width with a price.
class _RowAction extends StatelessWidget {
  const _RowAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final Color color;

  /// Null disables the control and mutes its glyph.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Tooltip(
        message: label,
        // A transparent `Material` of its own, not the Scaffold's. These
        // controls sit inside a card whose `Container` paints an opaque
        // `colorScheme.surface`, and an `InkWell` draws its splash on the
        // nearest Material ANCESTOR — which would be the Scaffold's canvas,
        // behind that fill. The ripple would be painted and never seen, so the
        // only feedback on a quantity tap would be the number changing a
        // round-trip later.
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(AgoraTokens.r9),
            child: SizedBox(
              width: _stepperButton,
              height: _stepperHeight,
              child: Icon(
                icon,
                size: AgoraTokens.icon17,
                color: enabled ? color : color.withOpacity(0.35),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The repository's own sentence about why something cannot be ordered, under
/// the error glyph 2e uses for it.
class _BlockedNote extends ConsumerWidget {
  const _BlockedNote({required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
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
            reason,
            style: ref
                .localizedStyle(AgoraTokens.label115)
                .copyWith(color: colorScheme.error),
          ),
        ),
      ],
    );
  }
}

/// The one figure this page prints, why it is not a total, and the action.
///
/// The figure goes through 2e's own [CheckoutMoneyRow] rather than a second
/// money row written here: that widget carries the rule that a figure is capped
/// at a fraction of its row and scales down rather than truncating, and a rule
/// about money must not exist in two versions. It takes its label and amount as
/// parameters and reads no provider, so the cart can hand it the cart's
/// subtotal without going near `checkoutMoneyProvider` — the provider that
/// knows about delivery, and exactly what this screen must not print.
class _CartTotals extends ConsumerWidget {
  const _CartTotals({
    required this.subtotal,
    required this.itemCount,
    required this.blockedReason,
    required this.onCheckout,
    required this.rowGap,
    required this.numeralStyle,
    required this.buttonHeight,
  });

  final double subtotal;
  final int itemCount;
  final String? blockedReason;
  final VoidCallback? onCheckout;
  final double rowGap;
  final TextStyle numeralStyle;
  final double buttonHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        CheckoutMoneyRow(
          // "Subtotal, 2 items" — 4c's label, because it is the honest one: it
          // names what the figure covers in the same breath as the figure.
          label: l10n.checkoutSubtotalItems(
            l10n.checkoutItemCount(itemCount, localeCount(context, itemCount)),
          ),
          amount: subtotal,
          // The headline figure on this page, so it is drawn at the weight a
          // total is drawn at — while the label beside it says, in 2e's own
          // words, that a total is not what it is.
          isTotal: true,
          totalNumeralStyle: numeralStyle,
        ),
        const SizedBox(height: 4),
        Text(
          // Where the rest of the money is. Sits exactly where 2e puts
          // `checkoutTotalNotFinal` and says the same kind of thing: this
          // figure is true, and it is not the whole bill.
          l10n.cartGoodsOnlyNote,
          style: ref
              .localizedStyle(AgoraTokens.footnote115)
              .copyWith(color: colorScheme.onSurfaceVariant),
        ),
        if (blockedReason != null) ...<Widget>[
          SizedBox(height: rowGap),
          _BlockedNote(reason: blockedReason!),
        ],
        const SizedBox(height: _rowsToAction),
        _CheckoutButton(onPressed: onCheckout, height: buttonHeight),
      ],
    );
  }
}

/// Spec 2e: "Place order 50 h r13"; spec 4c: 52. The same button one screen
/// earlier, saying `checkout` instead.
class _CheckoutButton extends ConsumerWidget {
  const _CheckoutButton({required this.onPressed, required this.height});

  /// Null disables it — the page passes null for an empty cart, a blocked
  /// cart, and a quantity write still in flight.
  final VoidCallback? onPressed;

  final double height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final enabled = onPressed != null;

    return Semantics(
      button: true,
      enabled: enabled,
      label: l10n.checkout,
      child: SizedBox(
        height: height,
        child: Material(
          // The screen's one filled primary: plum with `onPrimary` content
          // (white in light, deep plum on the light-plum fill in dark).
          color: enabled
              ? theme.colorScheme.primary
              : theme.disabledColor.withOpacity(0.2),
          borderRadius: BorderRadius.circular(AgoraTokens.r13),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Center(
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AgoraTokens.s14,
                ),
                // The label gives way, not the button. The height is the spec's
                // own measurement and the bar is laid out around it, so it
                // stays fixed while the type inside scales down — title15 at a
                // 3× text setting is 58 tall and would otherwise burst a 50
                // box.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    l10n.checkout,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref.localizedStyle(AgoraTokens.title15).copyWith(
                          color: enabled
                              ? theme.colorScheme.onPrimary
                              : theme.colorScheme.onSurface.withOpacity(0.5),
                        ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
