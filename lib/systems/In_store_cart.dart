// DIRECTION CONTRACT — screen "POS · Table order", routed `/cloudehub/cart`.
//
// THE DESIGN SPEC DOES NOT COVER THIS SCREEN. `docs/design/SCREEN_SPECS.txt`
// is 29 pages and exactly 26 marketplace screens; there is no till in it. This
// file EXTENDS the design system: every measurement is an existing
// `AgoraTokens` value, every figure goes through the marketplace checkout's
// `MoneyText` / `latinPrice`, and the composition is screen 2e's — one card
// holding every line, a pinned totals bar, 2e's empty state — because 2e is
// the nearest thing this product has to "a list of things you are about to pay
// for".
//
// A POS RUNS ON A COUNTER TABLET IN LANDSCAPE. Below
// `AgoraTokens.webBreakpoint` (900) the lines scroll over a docked bar. At and
// above it the lines and the summary sit side by side, so the total never
// scrolls out of sight while a barista edits a quantity. The branch is taken
// from this screen's own `LayoutBuilder` constraints, not `MediaQuery`.
//
// ── WHAT THIS FILE DID NOT CHANGE ──────────────────────────────────────────
//
// This is a till. Every data path below is the one that was here:
//
//   * WHERE IT WRITES. Supabase, not Firestore. `CoffeeShopService` puts cart
//     lines in `cart_items` (table id in `metadata.table_id`). Sending calls
//     the server function `pos_submit_order`, which writes the order in
//     `orders` (`order_type: 'in_store'`, `metadata.table_id`), `order_items`,
//     `user_orders` / `store_orders` and `table_orders` in one transaction;
//     until that function is deployed the service writes them directly, as
//     before. Either way it then flips `tables.status` to `occupied`. `lib/systems/models.dart` still imports
//     `cloud_firestore`, but only for `Timestamp` in its map codecs — no write
//     on this screen reaches Firestore.
//   * `cartStreamProvider` — same provider, same key record, still declared at
//     the foot of this file.
//   * Hydration: when the server stream has lines and `cartProvider` is empty,
//     the local notifier is still cleared and refilled in a post-frame
//     callback; the list rendered is still `items.isNotEmpty ? items : cart`.
//   * Totals: still `items.fold(sum + item.total)` over the SERVER lines, where
//     `CoffeeShopService._cartItemFromRow` sets `total = price × quantity`.
//   * `_updateQuantity` → `updateCartItemQuantity` then the local notifier;
//     quantity 0 still falls through to removal. `_removeItem` →
//     `removeItemFromCart`. `_clearCart` → `saveCart(items: [])` then clear.
//   * `_placeOrder` — same order: the details dialog,
//     `createOrder(existingOrderId: currentOrderProvider)`, `saveCart([])`,
//     clear, set `currentOrderProvider` to the id `createOrder` returned,
//     invalidate `tablesProvider`, then `context.go('/cloudehub/order', …)`.
//     Since 2026-09-15 it also passes an idempotency key (`_sendKey`, kept
//     across a transport failure) and maps the server's refusal codes
//     (`PosOrderRejected`) to strings.
//
// ── WHAT THIS SCREEN IS NOW ALLOWED TO SAY ABOUT MONEY ─────────────────────
//
//   1. ONE LABEL, ONE FIGURE. The bar used to print "Subtotal" AND "Total
//      (Prices are VAT inclusive)" above a single number. Nothing in the schema
//      records tax: `orders` has `total_price` and nothing else, and
//      `marketplace_checkout` has no tax term. A VAT claim is a tax assertion
//      this app cannot source, so it is gone. The figure is labelled as what it
//      provably is — the total the order row will record, items only.
//   2. A SECOND ROUND ADDS TO THE BILL. It did not always: `createOrder`
//      rewrote `orders.items` / `orders.total_price` from THE CURRENT CART
//      ALONE and re-inserted every `order_items` row, while the cart is
//      emptied after each send — so round one's lines did not survive round
//      two and the table was undercharged. This screen said "replace" for as
//      long as that was true. `CoffeeShopService.createOrder` now reads the
//      order's existing lines and merges them with the cart by product and
//      customisations, so the button says "add to order" and means it.
//      It also refuses an attached order belonging to another table, or one
//      already closed — see the guard in that method.
//   3. NO PROMO BLOCK. The "PROMO CODE" field and its APPLY / SEE PROMOS
//      buttons answered every tap with "Promo support will be added soon".
//      There is no discount anywhere in this schema. Removed rather than
//      restyled — the house rule is to render nothing that cannot be sourced.
//   4. The location card no longer draws a downward chevron. It was decoration
//      on a row that does not expand, i.e. an affordance for nothing.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../Widgets/adaptive_appbar.dart';
import '../Widgets/design_tokens.dart';
import '../helpers/localization_helper.dart';
import '../helpers/router.dart' show signInLocation;
import '../l10n/app_localizations.dart';
import '../ui/Notification/commerce_ui.dart';
import '../ui/checkout/checkout_data.dart' show latinInt, latinPrice;
import '../ui/checkout/widgets/money_text.dart';
import 'models.dart';
import 'providers.dart';
import 'providerstable_providers.dart' as table_providers;
import 'servicescoffee_shop_service.dart' show PosOrderRejected;

class CartScreenV2 extends ConsumerStatefulWidget {
  final String storeId;
  final String tableId;
  final String? orderId;

  /// The table's code from the link (`qr=`). The router does not pass it yet;
  /// until it does, the token the menu remembered for this table is used.
  final String? qrToken;

  const CartScreenV2({
    super.key,
    required this.storeId,
    required this.tableId,
    this.orderId,
    this.qrToken,
  });

  @override
  ConsumerState<CartScreenV2> createState() => _CartScreenV2State();
}

class _CartScreenV2State extends ConsumerState<CartScreenV2> {
  bool _isPlacingOrder = false;

  /// The idempotency key of the send in flight, for `pos_submit_order`.
  ///
  /// Made when a send starts and kept only when that send ends in a transport
  /// failure (timeout, dropped connection, anything that is not an answer),
  /// because the server may have stored the round and only the response was
  /// lost: tapping Send again then replays the stored order instead of adding
  /// the round a second time. Cleared on success and on a refusal
  /// ([PosOrderRejected]: the function rolled back, so the next send is new).
  String? _sendKey;

  /// The Supabase user. There is no Firebase fallback: this app signs in
  /// through Supabase only, and `cart_items.user_id` is a uuid that references
  /// `users`, so a Firebase uid could never have written a line.
  String? get _userId => Supabase.instance.client.auth.currentUser?.id;

  /// The table's code from this screen's own link. The router does not hand
  /// `qr` to this route yet, so the URL is read directly: the menu puts `qr`
  /// in the cart link, and a reload or the sign-in round trip (which returns
  /// to this full URL) would otherwise lose the in-memory token and tell a
  /// guest who did scan to scan again.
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.tableId.trim().isNotEmpty) {
        ref.read(currentTableProvider.notifier).state = widget.tableId;
        posRememberQrToken(ref, widget.tableId, _linkQrToken);
      }
      if (widget.orderId != null && widget.orderId!.trim().isNotEmpty) {
        ref.read(currentOrderProvider.notifier).state = widget.orderId;
      } else {
        // Opened for this table with no order in the URL, so this cart starts
        // a new one. `currentOrderProvider` is session-wide and nothing else
        // clears it, so without this the till carried the LAST table's order
        // id into this screen: the notice offered to add to another table's
        // bill, and `createOrder` was handed that id. The write is guarded too
        // (`CoffeeShopService.createOrder` refuses an order that belongs to a
        // different table), but a screen that states the wrong order number is
        // its own defect.
        ref.read(currentOrderProvider.notifier).state = null;
      }
    });
  }

  /// The order this cart will be written INTO, or null for a new one.
  ///
  /// Resolved the same way `_placeOrder` resolves it — `currentOrderProvider`
  /// first, because the menu screen may have set it from a deep link after this
  /// screen's own `widget.orderId` was read. If the notice and the write
  /// disagreed about this, the notice would be the lie.
  String? _resolveAttachedOrderId(String? fromProvider) {
    if (fromProvider != null && fromProvider.trim().isNotEmpty) {
      return fromProvider.trim();
    }
    final fromRoute = widget.orderId?.trim();
    return (fromRoute == null || fromRoute.isEmpty) ? null : fromRoute;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final userId = _userId;

    if (userId == null) {
      return Scaffold(
        backgroundColor: colorScheme.surface,
        appBar: AdaptiveAppBar(
          centerTitle: false,
          automaticallyImplyLeading: true,
          title: Text(l10n.posCartTitle),
        ),
        body: Center(
          child: _PosEmptyState(
            icon: Icons.lock_outline_rounded,
            title: l10n.posCartSignInTitle,
            body: l10n.posCartSignInBody,
            action: FilledButton(
              // Back to this cart (store, table and order in the URL) after
              // signing in, instead of losing the table.
              onPressed: () => context.go(
                signInLocation(from: GoRouterState.of(context).uri.toString()),
              ),
              child: Text(l10n.signIn),
            ),
          ),
        ),
      );
    }

    // Every `ref.watch` this State makes happens HERE, in `build`. A
    // `LayoutBuilder`'s builder runs during LAYOUT, and `ConsumerState.ref`
    // reconciles its subscriptions inside `build`'s own `finally` — a watch
    // that lands after build returned takes a fresh subscription every layout
    // pass instead of reusing the last one. The breakpoint still comes from the
    // constraints; only the reads moved.
    final storeAsync = ref.watch(storeStreamProvider(widget.storeId));
    final cart = ref.watch(cartProvider);
    final cartStream = ref.watch(
      cartStreamProvider(
        (storeId: widget.storeId, tableId: widget.tableId, userId: userId),
      ),
    );
    final attachedOrderId =
        _resolveAttachedOrderId(ref.watch(currentOrderProvider));
    // Watched so `_placeOrder` can read a settled answer without awaiting an
    // autoDispose future: is this the store's owner (exempt from the code)?
    ref.watch(posIsStoreOwnerProvider(widget.storeId));
    final qrToken = posResolveQrToken(
      ref.watch(posTableQrTokensProvider),
      widget.tableId,
      _linkQrToken,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= AgoraTokens.webBreakpoint;

        return Scaffold(
          backgroundColor: colorScheme.surface,
          appBar: AdaptiveAppBar(
            centerTitle: false,
            automaticallyImplyLeading: true,
            title: _CartTitle(tableId: widget.tableId),
            actions: <Widget>[
              if (cart.isNotEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () => _clearCart(context),
                    tooltip: l10n.clearCart,
                    iconSize: AgoraTokens.icon22,
                  ),
                ),
            ],
          ),
          body: cartStream.when(
            data: (items) {
              if (items.isEmpty && cart.isEmpty) {
                return Center(
                  child: _PosEmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: l10n.posCartEmptyTitle,
                    body: l10n.posCartEmptyBody,
                    // `context.go`, not `Navigator.pop`: this screen is a
                    // routable URL and a barista who reached it directly has
                    // nothing to pop back to.
                    action: FilledButton.icon(
                      onPressed: () => context.go(
                        _menuUri(
                          widget.storeId,
                          widget.tableId,
                          attachedOrderId,
                          qrToken,
                        ),
                      ),
                      icon: const Icon(Icons.restaurant_menu),
                      label: Text(l10n.posCartBrowseMenu),
                    ),
                  ),
                );
              }

              if (items.isNotEmpty && cart.isEmpty) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  ref.read(cartProvider.notifier).clear();
                  for (final item in items) {
                    ref.read(cartProvider.notifier).addItem(item);
                  }
                });
              }

              final displayItems = items.isNotEmpty ? items : cart;
              final store = storeAsync.asData?.value;

              return _buildCartContent(
                context,
                store,
                displayItems,
                isWide: isWide,
                attachedOrderId: attachedOrderId,
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => Center(
              child: _PosEmptyState(
                icon: Icons.error_outline,
                title: l10n.posCartLoadFailed,
                body: error.toString(),
                isError: true,
                action: FilledButton(
                  onPressed: () => ref.invalidate(
                    cartStreamProvider(
                      (
                        storeId: widget.storeId,
                        tableId: widget.tableId,
                        userId: userId,
                      ),
                    ),
                  ),
                  child: Text(l10n.retry),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCartContent(
    BuildContext context,
    CoffeeShop? store,
    List<CartItem> items, {
    required bool isWide,
    required String? attachedOrderId,
  }) {
    // Unchanged arithmetic: the sum of the SERVER lines, each of which is
    // `price × quantity`.
    final total = items.fold(0.0, (sum, item) => sum + item.total);
    final itemCount = items.fold(0, (sum, item) => sum + item.quantity);
    final inset =
        isWide ? AgoraTokens.webContentInset : AgoraTokens.mobilePageInset;

    final lines = ListView(
      padding: EdgeInsetsDirectional.fromSTEB(
        inset,
        AgoraTokens.s16,
        inset,
        AgoraTokens.s26,
      ),
      children: <Widget>[
        // On the phone composition the notice rides in the scrolling list, not
        // in the docked bar: the bar does not scroll, and three lines of
        // warning at a raised text scale would push the list's `Expanded` to a
        // negative height. The counter-tablet summary panel scrolls, so it
        // keeps the notice beside the button it is warning about.
        if (!isWide && attachedOrderId != null) ...<Widget>[
          _AttachedOrderNotice(orderNumber: _shortOrderId(attachedOrderId)),
          const SizedBox(height: AgoraTokens.s16),
        ],
        _LocationCard(store: store, tableId: widget.tableId),
        const SizedBox(height: AgoraTokens.s16),
        _PosPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (var i = 0; i < items.length; i++) ...<Widget>[
                if (i > 0) ...<Widget>[
                  const SizedBox(height: AgoraTokens.s14),
                  Divider(
                    height: AgoraTokens.hairlineWidth,
                    thickness: AgoraTokens.hairlineWidth,
                    color: AgoraTokens.hairlineOn(context),
                  ),
                  const SizedBox(height: AgoraTokens.s14),
                ],
                _CartLine(
                  item: items[i],
                  onIncrement: () =>
                      _updateQuantity(items[i], items[i].quantity + 1),
                  onDecrement: () =>
                      _updateQuantity(items[i], items[i].quantity - 1),
                  onRemove: () => _removeItem(context, items[i]),
                ),
              ],
            ],
          ),
        ),
      ],
    );

    if (!isWide) {
      return Column(
        children: <Widget>[
          Expanded(child: lines),
          _SummaryBlock(
            total: total,
            itemCount: itemCount,
            attachedOrderId: attachedOrderId,
            isPlacingOrder: _isPlacingOrder,
            onSubmit: () => _placeOrder(context, items, total),
            docked: true,
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(child: lines),
        Container(
          width: AgoraTokens.webSideColumn400,
          decoration: BoxDecoration(
            border: BorderDirectional(
              start: BorderSide(color: AgoraTokens.hairlineOn(context)),
            ),
          ),
          child: SingleChildScrollView(
            child: _SummaryBlock(
              total: total,
              itemCount: itemCount,
              attachedOrderId: attachedOrderId,
              isPlacingOrder: _isPlacingOrder,
              onSubmit: () => _placeOrder(context, items, total),
              docked: false,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _updateQuantity(CartItem item, int newQuantity) async {
    if (newQuantity <= 0) {
      await _removeItem(context, item);
      return;
    }

    if (_userId == null) return;

    final l10n = AppLocalizations.of(context)!;
    final service = ref.read(coffeeShopServiceProvider);
    try {
      await service.updateCartItemQuantity(
        storeId: widget.storeId,
        tableId: widget.tableId,
        userId: _userId!,
        cartItemId: item.cartItemId,
        quantity: newQuantity,
      );

      ref
          .read(cartProvider.notifier)
          .updateQuantity(item.cartItemId, newQuantity);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.posCartUpdateFailed),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _removeItem(BuildContext context, CartItem item) async {
    if (_userId == null) return;

    final l10n = AppLocalizations.of(context)!;
    final service = ref.read(coffeeShopServiceProvider);
    try {
      await service.removeItemFromCart(
        storeId: widget.storeId,
        tableId: widget.tableId,
        userId: _userId!,
        cartItemId: item.cartItemId,
      );

      ref.read(cartProvider.notifier).removeItem(item.cartItemId);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.posCartRemoveFailed),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  void _clearCart(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (context) => AnimatedPadding(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding: MediaQuery.viewInsetsOf(context),
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AgoraTokens.r20),
          ),
          title: Text(l10n.clearCartQuestion),
          content: Text(l10n.clearCartConfirmationMessage),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.of(context).pop();
                if (_userId != null) {
                  final service = ref.read(coffeeShopServiceProvider);
                  await service.saveCart(
                    storeId: widget.storeId,
                    tableId: widget.tableId,
                    userId: _userId!,
                    items: [],
                  );
                }
                ref.read(cartProvider.notifier).clear();
              },
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
              ),
              child: Text(l10n.clearCart),
            ),
          ],
        ),
      ),
    );
  }

  void _showSignInDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Read from the screen's context before the dialog opens: after the pop
    // below, the dialog's own context is gone.
    final from = GoRouterState.of(context).uri.toString();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r20),
        ),
        title: Text(l10n.posCartSignInTitle),
        content: Text(l10n.posCartSignInBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              context.go(signInLocation(from: from));
            },
            child: Text(l10n.signIn),
          ),
        ],
      ),
    );
  }

  /// Unchanged write path — see the file header.
  Future<void> _placeOrder(
    BuildContext context,
    List<CartItem> items,
    double total,
  ) async {
    if (items.isEmpty) return;

    if (_userId == null) {
      _showSignInDialog(context);
      return;
    }

    // Café orders require the table's code. A guest whose link carried none
    // is told to scan before the details dialog, not after a refused send. The
    // owner is exempt, and an unsettled owner check leaves it to the server.
    final qrToken = posResolveQrToken(
      ref.read(posTableQrTokensProvider),
      widget.tableId,
      _linkQrToken,
    );
    final isOwner =
        ref.read(posIsStoreOwnerProvider(widget.storeId)).asData?.value;
    if (qrToken == null && isOwner == false) {
      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.posOrderScanTableCode),
          duration: const Duration(seconds: 5),
        ),
      );
      return;
    }

    final result = await showDialog<Map<String, String?>>(
      context: context,
      builder: (context) => _OrderCustomizationDialog(
        total: total,
        itemCount: items.fold(0, (sum, item) => sum + item.quantity),
      ),
    );

    if (result == null) return;

    setState(() {
      _isPlacingOrder = true;
    });

    try {
      final service = ref.read(coffeeShopServiceProvider);
      final existingOrderId = ref.read(currentOrderProvider);
      _sendKey ??= const Uuid().v4();
      final orderId = await service.createOrder(
        storeId: widget.storeId,
        tableId: widget.tableId,
        userId: _userId!,
        items: items,
        customerName: result['customerName'],
        notes: result['notes'],
        existingOrderId: existingOrderId,
        idempotencyKey: _sendKey,
        qrToken: qrToken,
      );

      await service.saveCart(
        storeId: widget.storeId,
        tableId: widget.tableId,
        userId: _userId!,
        items: [],
      );
      _sendKey = null;
      ref.read(cartProvider.notifier).clear();
      // The order the round actually landed on. It differs from
      // `existingOrderId` when that order was closed, another table's, or not
      // this user's, and a new one was started (server or direct path alike),
      // so "Add to order #x" follows the new id from here on.
      ref.read(currentOrderProvider.notifier).state = orderId;
      ref.invalidate(table_providers.tablesProvider);

      if (mounted) {
        final l10n = AppLocalizations.of(context)!;
        final startedNew = existingOrderId != null &&
            existingOrderId.trim().isNotEmpty &&
            existingOrderId.trim() != orderId;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              startedNew
                  ? l10n.posCartOrderStartedNew(_shortOrderId(orderId))
                  : l10n.posCartOrderSent(_shortOrderId(orderId)),
            ),
            duration: Duration(seconds: startedNew ? 5 : 3),
          ),
        );

        final orderUri = Uri(
          path: '/cloudehub/order',
          queryParameters: {
            'storeId': widget.storeId,
            'tableId': widget.tableId,
            'orderId': orderId,
            // So the order page's "Order more" returns with the table's code.
            if (qrToken != null) 'qr': qrToken,
          },
        );
        context.go(orderUri.toString());
      }
    } catch (e) {
      // A refusal rolled back on the server: the next send is a new request.
      // Anything else may have been stored, so the key stays for the retry.
      if (e is PosOrderRejected) {
        _sendKey = null;
        // A refused code is stale (regenerated or disabled): mark THIS token
        // as refused, so it stops resolving even though the URL still carries
        // it. The menu then shows the scan notice and the next tap gets the
        // guidance before sending, instead of the same refusal again.
        if (e.code == 'invalid_table_token' && mounted) {
          posForgetQrToken(ref, widget.tableId, qrToken);
        }
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_orderPlacementErrorMessage(context, e, items)),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isPlacingOrder = false;
        });
      }
    }
  }

  /// `pos_submit_order`'s refusals first, by code (the server's own wording is
  /// English only), then the direct path's two branches as before.
  String _orderPlacementErrorMessage(
    BuildContext context,
    Object error,
    List<CartItem> sent,
  ) {
    final l10n = AppLocalizations.of(context)!;
    if (error is PosOrderRejected) {
      switch (error.code) {
        case 'unauthorized':
          return l10n.posOrderErrorUnauthorized;
        case 'empty_order':
          return l10n.posOrderErrorEmpty;
        case 'invalid_request':
          return l10n.posOrderErrorInvalidRequest;
        case 'invalid_item':
          final index = error.index;
          if (index != null && index >= 0 && index < sent.length) {
            final name = sent[index].name.trim();
            if (name.isNotEmpty) return l10n.posOrderErrorInvalidItemNamed(name);
          }
          return l10n.posOrderErrorInvalidItem;
        case 'store_not_found':
          return l10n.posOrderErrorStoreNotFound;
        case 'store_closed':
          return l10n.posOrderErrorStoreClosed;
        case 'table_not_found':
          return l10n.posOrderErrorTableNotFound;
        case 'invalid_table_token':
          return l10n.posOrderScanTableCode;
        case 'product_unavailable':
          final productId = error.productId?.trim() ?? '';
          for (final line in sent) {
            final name = line.name.trim();
            if (productId.isNotEmpty &&
                line.menuItemId.trim() == productId &&
                name.isNotEmpty) {
              return l10n.posOrderErrorProductUnavailableNamed(name);
            }
          }
          return l10n.posOrderErrorProductUnavailable;
        case 'pos_order_internal_failure':
          return l10n.posOrderErrorInternal;
        default:
          // `idempotency_key_conflict` (the key is cleared, so Send again
          // works) and any code this build does not know.
          return l10n.posCartSendFailed;
      }
    }
    final message = error.toString().toLowerCase();
    if (message.contains('row-level security') ||
        message.contains('order_items') ||
        message.contains('42501')) {
      return l10n.posCartSendFailedSync;
    }
    return l10n.posCartSendFailed;
  }
}

/// "Table 4" over "Order #1a2b3c4d" when this cart is attached to one.
class _CartTitle extends ConsumerWidget {
  const _CartTitle({required this.tableId});

  final String tableId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final orderId = ref.watch(currentOrderProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          l10n.posCartTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref
              .localizedStyle(AgoraTokens.title17)
              .copyWith(color: colorScheme.onSurface),
        ),
        Text(
          orderId != null && orderId.trim().isNotEmpty
              ? l10n.orderLabelWithNumber(_shortOrderId(orderId))
              : l10n.tableWithNumber(_posTableNumber(tableId)),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref
              .localizedStyle(AgoraTokens.label115)
              .copyWith(color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Where this order is being eaten. Store name, table, address when there is
/// one — no chevron, because nothing opens.
class _LocationCard extends ConsumerWidget {
  const _LocationCard({required this.store, required this.tableId});

  final CoffeeShop? store;
  final String tableId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final storeName = store?.name.trim() ?? '';
    final address = store?.address?.trim() ?? '';
    final tableLabel = l10n.tableWithNumber(_posTableNumber(tableId));

    return _PosPanel(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: AgoraTokens.logoTile48,
            height: AgoraTokens.logoTile48,
            decoration: BoxDecoration(
              color: AgoraTokens.accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(AgoraTokens.r14),
            ),
            child: Icon(
              Icons.table_restaurant_rounded,
              size: AgoraTokens.icon22,
              color: AgoraTokens.accentOn(context),
            ),
          ),
          const SizedBox(width: AgoraTokens.s14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  ref.eyebrow(l10n.posCartDineInAt),
                  style: ref
                      .localizedStyle(AgoraTokens.eyebrow11)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 4),
                Text(
                  storeName.isEmpty ? tableLabel : '$storeName · $tableLabel',
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: colorScheme.onSurface),
                ),
                if (address.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 4),
                  Text(
                    address,
                    style: ref
                        .localizedStyle(AgoraTokens.label115)
                        .copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One line on the till.
///
/// Two rows, at every width. A single row carrying a thumbnail, a name, a
/// price and a three-control stepper needs about 560px before the name column
/// stops being a truncated stub, and the narrow case is the one that has to
/// work: at 320 the inner width is 260, of which the stepper alone is 132.
class _CartLine extends ConsumerWidget {
  const _CartLine({
    required this.item,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  final CartItem item;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final extras = _posCustomizationLine(item.customizations);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              width: AgoraTokens.logoTile52,
              height: AgoraTokens.logoTile52,
              child: AdaptiveRemoteImage(
                imageUrl: item.imageUrl ?? '',
                borderRadius: BorderRadius.circular(AgoraTokens.r12),
                placeholderIcon: Icons.restaurant_menu_outlined,
                errorIcon: Icons.broken_image_outlined,
              ),
            ),
            const SizedBox(width: AgoraTokens.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    item.name.trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.title14)
                        .copyWith(color: colorScheme.onSurface),
                  ),
                  if (extras != null) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      extras,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.label115)
                          .copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                  if (item.quantity > 1) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      l10n.posCartEachPrice(_posPlainPrice(item.basePrice)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.label115)
                          .copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              onPressed: onRemove,
              icon: const Icon(Icons.close_rounded),
              iconSize: AgoraTokens.icon20,
              tooltip: l10n.remove,
              color: colorScheme.onSurfaceVariant,
              constraints: const BoxConstraints(
                minWidth: AgoraTokens.iconBox44,
                minHeight: AgoraTokens.iconBox44,
              ),
            ),
          ],
        ),
        const SizedBox(height: AgoraTokens.s10),
        Row(
          children: <Widget>[
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: MoneyText(
                    // The LINE total. The unit price sits above it, labelled
                    // "each", whenever the quantity is more than one — so no
                    // figure on this row is ambiguous about what it multiplies.
                    amount: item.total,
                    numeralStyle: AgoraTokens.numeral19,
                    color: AgoraTokens.accentOn(context),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AgoraTokens.s10),
            _PosStepperButton(
              icon: Icons.remove_rounded,
              onPressed: onDecrement,
            ),
            SizedBox(
              width: 44,
              child: Text(
                latinInt(item.quantity),
                textAlign: TextAlign.center,
                textDirection: TextDirection.ltr,
                style: AgoraTokens.numerals(AgoraTokens.numeral19)
                    .copyWith(color: colorScheme.onSurface),
              ),
            ),
            _PosStepperButton(
              icon: Icons.add_rounded,
              onPressed: onIncrement,
            ),
          ],
        ),
      ],
    );
  }
}

/// The total, what it includes, and the one button that writes the order.
class _SummaryBlock extends ConsumerWidget {
  const _SummaryBlock({
    required this.total,
    required this.itemCount,
    required this.attachedOrderId,
    required this.isPlacingOrder,
    required this.onSubmit,
    required this.docked,
  });

  final double total;
  final int itemCount;
  final String? attachedOrderId;
  final bool isPlacingOrder;
  final VoidCallback onSubmit;

  /// True on the phone composition, where this is pinned under a scrolling
  /// list and needs the rule and the safe-area inset that come with that.
  final bool docked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final replacing = attachedOrderId != null;
    final shortId = replacing ? _shortOrderId(attachedOrderId!) : '';

    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (replacing && !docked) ...<Widget>[
          _AttachedOrderNotice(orderNumber: shortId),
          const SizedBox(height: AgoraTokens.s16),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    l10n.posCartOrderTotal,
                    style: ref
                        .localizedStyle(AgoraTokens.title15)
                        .copyWith(color: colorScheme.onSurface),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.checkoutItemCount(itemCount, latinInt(itemCount)),
                    style: ref
                        .localizedStyle(AgoraTokens.label115)
                        .copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AgoraTokens.s10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 180),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: MoneyText(
                  amount: total,
                  numeralStyle: AgoraTokens.numeral24,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AgoraTokens.s10),
        Text(
          // One claim, and a sourceable one: `orders.total_price` is the sum
          // of the lines and nothing else.
          l10n.posCartTotalNote,
          style: ref
              .localizedStyle(AgoraTokens.label115)
              .copyWith(color: colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: AgoraTokens.s16),
        SizedBox(
          height: AgoraTokens.primaryButtonMax,
          child: FilledButton(
            onPressed: isPlacingOrder ? null : onSubmit,
            style: FilledButton.styleFrom(
              backgroundColor: AgoraTokens.accent,
              foregroundColor: AgoraTokens.onAccent,
              disabledBackgroundColor: AgoraTokens.accent.withOpacity(0.4),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AgoraTokens.r14),
              ),
            ),
            child: isPlacingOrder
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AgoraTokens.onAccent,
                    ),
                  )
                : Text(
                    replacing
                        ? l10n.posCartAddToOrder(shortId)
                        : l10n.posCartSendToKitchen,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.title135)
                        .copyWith(color: AgoraTokens.onAccent),
                  ),
          ),
        ),
      ],
    );

    if (!docked) {
      return Padding(
        padding: const EdgeInsetsDirectional.all(AgoraTokens.webContentInset),
        child: body,
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: BorderDirectional(
          top: BorderSide(color: AgoraTokens.hairlineOn(context)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AgoraTokens.s16),
          child: body,
        ),
      ),
    );
  }
}

/// Says what sending will actually do to an order that already exists.
///
/// See point 2 of the file header. This is a warning about a defect in
/// `CoffeeShopService.createOrder`, worded so that a barista is not surprised
/// by it; it is not a claim that the defect has been fixed.
class _AttachedOrderNotice extends ConsumerWidget {
  const _AttachedOrderNotice({required this.orderNumber});

  final String orderNumber;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer.withOpacity(0.45),
        borderRadius: BorderRadius.circular(AgoraTokens.r14),
        border: Border.all(color: colorScheme.error.withOpacity(0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            // Information, not a warning: a second round now adds to the bill
            // rather than overwriting it, so there is nothing to warn about.
            Icons.receipt_long_outlined,
            size: AgoraTokens.icon20,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Text(
              l10n.posCartAddToOrderNote(orderNumber),
              style: ref
                  .localizedStyle(AgoraTokens.label125)
                  .copyWith(color: colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

/// Name and notes, collected before the order is written.
///
/// Unchanged contract: pops `{'customerName': …, 'notes': …}`, each null when
/// its field is blank, and `null` outright when cancelled.
class _OrderCustomizationDialog extends ConsumerStatefulWidget {
  final double total;
  final int itemCount;

  const _OrderCustomizationDialog({
    required this.total,
    required this.itemCount,
  });

  @override
  ConsumerState<_OrderCustomizationDialog> createState() =>
      _OrderCustomizationDialogState();
}

class _OrderCustomizationDialogState
    extends ConsumerState<_OrderCustomizationDialog> {
  final _nameController = TextEditingController();
  final _notesController = TextEditingController();
  late FocusNode _nameFocusNode;
  late FocusNode _notesFocusNode;

  @override
  void initState() {
    super.initState();
    _nameFocusNode = FocusNode();
    _notesFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    _nameFocusNode.dispose();
    _notesFocusNode.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context).pop({
      'customerName': _nameController.text.trim().isEmpty
          ? null
          : _nameController.text.trim(),
      'notes': _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AgoraTokens.r14),
      borderSide: BorderSide(color: AgoraTokens.hairlineOn(context)),
    );

    return AnimatedPadding(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      padding: MediaQuery.viewInsetsOf(context),
      child: AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r20),
        ),
        backgroundColor: colorScheme.surface,
        titlePadding: const EdgeInsetsDirectional.fromSTEB(
          AgoraTokens.s22,
          AgoraTokens.s22,
          AgoraTokens.s22,
          AgoraTokens.s10,
        ),
        contentPadding: const EdgeInsetsDirectional.fromSTEB(
          AgoraTokens.s22,
          AgoraTokens.s10,
          AgoraTokens.s22,
          AgoraTokens.s10,
        ),
        actionsPadding: const EdgeInsetsDirectional.fromSTEB(
          AgoraTokens.s16,
          0,
          AgoraTokens.s16,
          AgoraTokens.s16,
        ),
        title: Text(
          l10n.posCartDetailsTitle,
          style: ref
              .localizedStyle(AgoraTokens.title17)
              .copyWith(color: colorScheme.onSurface),
        ),
        content: SizedBox(
          width: AgoraTokens.onboardingFormColumnMax,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
                decoration: BoxDecoration(
                  color: AgoraTokens.accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AgoraTokens.r14),
                ),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.checkoutItemCount(
                          widget.itemCount,
                          latinInt(widget.itemCount),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ref
                            .localizedStyle(AgoraTokens.title135)
                            .copyWith(color: colorScheme.onSurface),
                      ),
                    ),
                    const SizedBox(width: AgoraTokens.s10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 160),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerEnd,
                        child: MoneyText(
                          amount: widget.total,
                          numeralStyle: AgoraTokens.numeral19,
                          color: AgoraTokens.accentOn(context),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AgoraTokens.s18),
              TextField(
                controller: _nameController,
                focusNode: _nameFocusNode,
                decoration: InputDecoration(
                  labelText: l10n.posCartCustomerName,
                  hintText: l10n.posCartCustomerNameHint,
                  prefixIcon: const Icon(Icons.person_outline),
                  border: border,
                  enabledBorder: border,
                ),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofocus: true,
                onSubmitted: (_) =>
                    FocusScope.of(context).requestFocus(_notesFocusNode),
              ),
              const SizedBox(height: AgoraTokens.s14),
              TextField(
                controller: _notesController,
                focusNode: _notesFocusNode,
                decoration: InputDecoration(
                  labelText: l10n.notes,
                  hintText: l10n.posCartNotesHint,
                  prefixIcon: const Icon(Icons.note_outlined),
                  border: border,
                  enabledBorder: border,
                  alignLabelWithHint: true,
                ),
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: _submit,
            style: FilledButton.styleFrom(
              backgroundColor: AgoraTokens.accent,
              foregroundColor: AgoraTokens.onAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AgoraTokens.r14),
              ),
            ),
            child: Text(l10n.posCartSend),
          ),
        ],
      ),
    );
  }
}

// ── Shared POS presentation ─────────────────────────────────────────────────
// Deliberately file-local rather than a fourth shared widget file: three agents
// are editing this tree at once and a new shared import is a merge conflict
// waiting to happen. The menu and order screens carry their own copies at the
// same measurements.

/// A surface panel — `colorScheme.surface`, r16, one hairline.
class _PosPanel extends StatelessWidget {
  const _PosPanel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(color: AgoraTokens.hairlineOn(context)),
      ),
      child: child,
    );
  }
}

/// An empty / failed state, composed the way screen 2e's is.
class _PosEmptyState extends ConsumerWidget {
  const _PosEmptyState({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.isError = false,
  });

  final IconData icon;
  final String title;
  final String body;
  final Widget? action;
  final bool isError;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 56,
              color: isError ? colorScheme.error : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: AgoraTokens.s16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.title17)
                  .copyWith(color: colorScheme.onSurface),
            ),
            const SizedBox(height: AgoraTokens.s10),
            Text(
              body,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.body135)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
            if (action != null) ...<Widget>[
              const SizedBox(height: AgoraTokens.s22),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// A quantity step. [AgoraTokens.iconBox44], not the app's usual 34: this is a
/// till, tapped at speed.
class _PosStepperButton extends StatelessWidget {
  const _PosStepperButton({
    required this.icon,
    required this.onPressed,
  });

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final enabled = onPressed != null;

    return Material(
      color: enabled
          ? colorScheme.surfaceVariant.withOpacity(0.45)
          : colorScheme.surfaceVariant.withOpacity(0.18),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: AgoraTokens.iconBox44,
          height: AgoraTokens.iconBox44,
          child: Icon(
            icon,
            size: AgoraTokens.icon20,
            color: enabled
                ? colorScheme.onSurface
                : colorScheme.onSurface.withOpacity(0.32),
          ),
        ),
      ),
    );
  }
}

// ── Small shared strings/helpers ────────────────────────────────────────────

/// The menu for this table, carrying the attached order id when there is one —
/// the same URI shape `menue_screens.dart` and `in_store_order_page.dart` build.
String _menuUri(
  String storeId,
  String tableId,
  String? orderId, [
  String? qrToken,
]) =>
    Uri(
      path: '/cloudehub/menu',
      queryParameters: <String, String>{
        'storeId': storeId,
        'tableId': tableId,
        if (orderId != null && orderId.trim().isNotEmpty) 'orderId': orderId,
        // The menu route already reads `qr`, so the table's code survives the
        // trip back for another round.
        if (qrToken != null && qrToken.trim().isNotEmpty) 'qr': qrToken.trim(),
      },
    ).toString();

/// The first eight characters of an order id — the same short form
/// `CoffeeShopService` stamps into `order_number` as `IN-XXXXXXXX`.
String _shortOrderId(String orderId) =>
    orderId.length > 8 ? orderId.substring(0, 8) : orderId;

/// The table's number, without the word "table" in any language.
///
/// See the note in `menue_screens.dart`: the old code built a localised label
/// and then tried to strip `'Table '` back off it, which is a no-op in Arabic.
String _posTableNumber(String rawTableId) {
  final normalized = rawTableId.trim();
  if (normalized.isEmpty) return '';
  final compact = normalized.split('_').last.replaceAll('-', ' ').trim();
  final value = compact.isEmpty ? normalized : compact;
  if (value.toLowerCase().startsWith('table')) {
    return value.substring(5).trim();
  }
  return value;
}

/// "Large · Almond", or null when nothing was chosen.
String? _posCustomizationLine(Map<String, String>? customizations) {
  if (customizations == null || customizations.isEmpty) return null;
  final parts = customizations.values
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toList();
  if (parts.isEmpty) return null;
  return parts.join(' · ');
}

/// A price with its currency word, for the middle of a sentence.
///
/// [MoneyText] is the right renderer wherever a figure stands alone; inside a
/// phrase like "120 EGP each" the figure has to be a `String`. Same numeral
/// treatment — `latinPrice` — so the two cannot disagree about how a number is
/// written.
String _posPlainPrice(double amount) => latinPrice(amount);

final cartStreamProvider = StreamProvider.autoDispose
    .family<List<CartItem>, ({String storeId, String tableId, String userId})>(
        (ref, params) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getCartStream(params.storeId, params.tableId, params.userId);
});
