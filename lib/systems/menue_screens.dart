// DIRECTION CONTRACT — screen "POS · Menu", routed `/cloudehub/menu`.
//
// THE DESIGN SPEC DOES NOT COVER THIS SCREEN. `docs/design/SCREEN_SPECS.txt`
// is 29 pages and exactly 26 marketplace screens (1a–1f, 2a–2i, 3a–3c, 4a–4h);
// searching it for "menu", "table", "till" or "POS" returns nothing. This file
// therefore EXTENDS the design system rather than implementing a drawn frame.
// The extension rule it follows: every measurement is an existing
// `AgoraTokens` value, every price goes through the marketplace checkout's
// `MoneyText` / `latinPrice`, and where the spec has no answer the nearest
// marketplace composition is copied rather than invented — the item tile is
// screen 2e's item row stood upright, the empty states are 2e's.
//
// A POS RUNS ON A COUNTER TABLET IN LANDSCAPE. Below
// `AgoraTokens.webBreakpoint` (900) this is a phone menu with a cart badge.
// At and above it the menu shares the window with the round being built, which
// is the shape a counter actually works in — 1024×768 and 1280×800 are the
// first-class cases. The branch is taken from this screen's own `LayoutBuilder`
// constraints, never `MediaQuery` / `AgoraTokens.isWeb`, because the grid is
// laid out inside a pane narrower than the window and window width would
// overstate it by the width of the rail.
//
// WHAT THIS FILE DID NOT CHANGE
//
//   * `initState` / `dispose` — the store, table and deep-linked order id are
//     still pushed into `currentStoreProvider`, `currentTableProvider` and
//     `currentOrderProvider` in the same post-frame callback, in the same order.
//   * Adding an item is still `ItemDetailsBottomSheet` →
//     `CoffeeShopService.addItemToCart` (a `cart_items` row on Supabase) with
//     `cartProvider.addItem` as the local echo, and still hands off to the cart
//     route afterwards.
//   * `_navigateToCart` builds the same URI with the same query parameters.
//   * The category filter writes a category id into the pos-local
//     `posMenuCategoryProvider` (it used the shared `selectedCategoryProvider`
//     until 2026-09-14, which reset other screens' category whenever a menu
//     opened or closed). It now passes the id it already has instead
//     of looking the category back up by its display name — the lookup's
//     `orElse: () => categories.first` meant a name that failed to match
//     silently selected the WRONG category. `getCategoriesStream` builds every
//     `MenuCategory` with `id == name`, so the id is what the lookup returned
//     whenever it was right.
//
// WHAT THE RUNNING-ORDER RAIL IS ALLOWED TO CLAIM. It reads `cartProvider`,
// which is an in-memory list this screen fills as items are tapped — it is not
// hydrated from `cart_items`, so it does NOT know what the table already has.
// (The old cart badge had the same blind spot and said nothing about it.) The
// rail is therefore titled and worded as THIS ROUND, and the honest total of
// the table sits one tap away on `/cloudehub/cart`, which does read the server.
// `CartNotifier.addItem` also merges lines by `menuItemId` alone while the
// server merges by product *and* matching customizations, so the two can
// legitimately disagree on line count; "this round" is true of both.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../Widgets/adaptive_appbar.dart';
import '../Widgets/design_tokens.dart';
import '../helpers/localization_helper.dart';
import '../l10n/app_localizations.dart';
import '../ui/checkout/checkout_data.dart' show latinInt;
import '../ui/checkout/widgets/money_text.dart';
import 'components/menu_grid.dart' show MenuItemCard, PosMenuMetrics;
import 'models.dart';
import 'optimize_widgets.dart' show ItemDetailsBottomSheet;
import 'providers.dart';

/// "Scan the QR code on your table": shown to a guest whose link carried no
/// table code, because `pos_submit_order` refuses a guest order without one.
class _ScanTableCodeNotice extends ConsumerWidget {
  const _ScanTableCodeNotice();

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
            Icons.qr_code_scanner_rounded,
            size: AgoraTokens.icon20,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Text(
              l10n.posOrderScanTableCode,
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

class MenuScreenV2 extends ConsumerStatefulWidget {
  final String storeId;
  final String tableId;
  final String? orderId;
  final String? qrToken;

  const MenuScreenV2({
    super.key,
    required this.storeId,
    required this.tableId,
    this.orderId,
    this.qrToken,
  });

  @override
  ConsumerState<MenuScreenV2> createState() => _MenuScreenV2State();
}

class _MenuScreenV2State extends ConsumerState<MenuScreenV2> {
  @override
  void initState() {
    super.initState();
    ref.read(posMenuCategoryProvider.notifier).state = null;

    // Initialize store context
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        if (widget.storeId.trim().isNotEmpty) {
          final storeAsync = ref.read(storeStreamProvider(widget.storeId));
          storeAsync.whenData((storeValue) {
            if (storeValue != null && mounted) {
              ref.read(currentStoreProvider.notifier).state = storeValue;
            }
          });
        }
        if (widget.tableId.trim().isNotEmpty) {
          ref.read(currentTableProvider.notifier).state = widget.tableId;
          // The table's code from the scanned link, kept for this table so
          // the cart and every later round can send it (`pos_submit_order`
          // requires it from a guest).
          posRememberQrToken(ref, widget.tableId, widget.qrToken);
          // If we have a reserved orderId passed via deep link, set it in provider
          if (widget.orderId != null && widget.orderId!.isNotEmpty) {
            ref.read(currentOrderProvider.notifier).state = widget.orderId;
          }
        }
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    ref.read(posMenuCategoryProvider.notifier).state = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    if (widget.storeId.trim().isEmpty || widget.tableId.trim().isEmpty) {
      return _InvalidLinkScaffold(l10n: l10n);
    }

    // Every `ref.watch` this State makes happens HERE, in `build`, and the
    // values are closed over by the `LayoutBuilder` below. A `LayoutBuilder`'s
    // builder runs during LAYOUT, and `ConsumerState.ref` reconciles its
    // subscriptions inside `build`'s own `finally` — a watch that lands after
    // build returned takes a fresh subscription every layout pass instead of
    // reusing the last one. `in_store_order_page.dart` is composed the same
    // way. The breakpoint still comes from the constraints; only the reads
    // moved.
    final cart = ref.watch(cartProvider);
    // A guest with no table code cannot order (the server refuses it), so they
    // are told before they build a round. Only on a RESOLVED "not the owner":
    // the owner at the till is exempt, and while that check loads or fails the
    // server stays the judge.
    final qrToken = posResolveQrToken(
      ref.watch(posTableQrTokensProvider),
      widget.tableId,
      widget.qrToken,
    );
    final isOwner =
        ref.watch(posIsStoreOwnerProvider(widget.storeId)).asData?.value;
    final needsTableCode = qrToken == null && isOwner == false;
    final categories = ref.watch(menuCategoriesProvider(widget.storeId));
    final selectedCategory = ref.watch(posMenuCategoryProvider);
    final menuItems = ref.watch(
      selectedCategory == null
          ? menuItemsProvider(widget.storeId)
          : menuItemsByCategoryProvider(
              (storeId: widget.storeId, categoryId: selectedCategory)),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= AgoraTokens.webBreakpoint;

        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          appBar: AdaptiveAppBar(
            centerTitle: false,
            automaticallyImplyLeading: true,
            title: _MenuTitle(tableId: widget.tableId),
            actions: <Widget>[
              // The rail carries the round on the counter-tablet composition,
              // so a second copy of the same count in the bar would be two
              // places to read one number.
              if (!isWide)
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: IconButton(
                    tooltip: l10n.posOpenOrder,
                    icon: Badge(
                      isLabelVisible: cart.isNotEmpty,
                      label: Text(latinInt(cart.length)),
                      child: const Icon(Icons.receipt_long_outlined),
                    ),
                    onPressed: () => _navigateToCart(context),
                  ),
                ),
            ],
          ),
          body: SafeArea(
            top: false,
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Expanded(
                        child: _menuPane(
                          isWide: true,
                          categories: categories,
                          selectedCategory: selectedCategory,
                          menuItems: menuItems,
                          needsTableCode: needsTableCode,
                        ),
                      ),
                      SizedBox(
                        width: AgoraTokens.webSideColumn352,
                        child: _RoundRail(
                          lines: cart,
                          onReview: () => _navigateToCart(context),
                        ),
                      ),
                    ],
                  )
                : _menuPane(
                    isWide: false,
                    categories: categories,
                    selectedCategory: selectedCategory,
                    menuItems: menuItems,
                    needsTableCode: needsTableCode,
                  ),
          ),
        );
      },
    );
  }

  /// The category rail and the grid. Identical either side of the breakpoint
  /// apart from the page inset and the tile target — the counter tablet is not
  /// a different menu, it is the same menu with more room.
  ///
  /// The provider values arrive as arguments rather than being watched here:
  /// this runs inside the `LayoutBuilder` above, which is the layout phase.
  Widget _menuPane({
    required bool isWide,
    required AsyncValue<List<MenuCategory>> categories,
    required String? selectedCategory,
    required AsyncValue<List<MenuItem>> menuItems,
    required bool needsTableCode,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final inset =
        isWide ? AgoraTokens.webContentInset : AgoraTokens.mobilePageInset;

    return LayoutBuilder(
      builder: (context, constraints) {
        final paneWidth =
            (constraints.maxWidth - (inset * 2)).clamp(0.0, 4000.0).toDouble();

        return CustomScrollView(
          slivers: <Widget>[
            if (needsTableCode)
              SliverPadding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  inset,
                  AgoraTokens.s14,
                  inset,
                  0,
                ),
                sliver: const SliverToBoxAdapter(child: _ScanTableCodeNotice()),
              ),
            SliverToBoxAdapter(
              child: _CategoryRail(
                categories: categories,
                selectedCategoryId: selectedCategory,
                inset: inset,
                onSelect: (categoryId) => ref
                    .read(posMenuCategoryProvider.notifier)
                    .state = categoryId,
              ),
            ),
            SliverPadding(
              padding: EdgeInsetsDirectional.fromSTEB(
                inset,
                AgoraTokens.s14,
                inset,
                AgoraTokens.s26,
              ),
              sliver: menuItems.when(
                data: (items) {
                  if (items.isEmpty) {
                    return SliverToBoxAdapter(
                      child: _PosEmptyState(
                        icon: Icons.restaurant_menu_outlined,
                        title: l10n.posMenuEmptyTitle,
                        body: l10n.posMenuEmptyBody,
                      ),
                    );
                  }

                  return SliverGrid(
                    gridDelegate: PosMenuMetrics.delegate(
                      context,
                      paneWidth: paneWidth,
                      isWide: isWide,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => MenuItemCard(
                        item: items[index],
                        onTap: () => _showItemDetails(context, items[index]),
                      ),
                      childCount: items.length,
                    ),
                  );
                },
                loading: () => const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsetsDirectional.all(48),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ),
                error: (error, stackTrace) => SliverToBoxAdapter(
                  child: _PosEmptyState(
                    icon: Icons.error_outline,
                    title: l10n.posMenuLoadFailed,
                    body: error.toString(),
                    isError: true,
                    action: FilledButton.icon(
                      onPressed: () {
                        ref.invalidate(menuItemsProvider(widget.storeId));
                        ref.invalidate(menuCategoriesProvider(widget.storeId));
                      },
                      icon: const Icon(Icons.refresh),
                      label: Text(l10n.retry),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _navigateToCart(BuildContext context) {
    final currentOrderId = ref.read(currentOrderProvider);
    final qrToken = posResolveQrToken(
      ref.read(posTableQrTokensProvider),
      widget.tableId,
      widget.qrToken,
    );
    final cartUri = Uri(
      path: '/cloudehub/cart',
      queryParameters: {
        'storeId': widget.storeId,
        'tableId': widget.tableId,
        if (currentOrderId != null && currentOrderId.isNotEmpty)
          'orderId': currentOrderId,
        // Carried in the URL too, so the sign-in round trip and a reload keep
        // it once the router passes `qr` to the cart.
        if (qrToken != null) 'qr': qrToken,
      },
    );
    context.push(cartUri.toString());
  }

  void _showItemDetails(BuildContext context, MenuItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AgoraTokens.sheetTopRadius),
        ),
      ),
      builder: (context) => ItemDetailsBottomSheet(
        item: item,
        storeId: widget.storeId,
        tableId: widget.tableId,
        onAddToCart: (cartItem) {
          ref.read(cartProvider.notifier).addItem(cartItem);
        },
        onAddedToCart: () {
          // Navigate to cart screen for coffee shop ordering flow
          _navigateToCart(context);
        },
      ),
    );
  }
}

/// "Table 4" over the store's name.
///
/// The store line used to be `Colors.white70`, which is a dark-app-bar colour
/// on a bar that takes `colorScheme.surface` — in the light theme it was white
/// text on a white bar.
class _MenuTitle extends ConsumerWidget {
  const _MenuTitle({required this.tableId});

  final String tableId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final storeName = ref.watch(currentStoreProvider)?.name.trim() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          l10n.tableWithNumber(_posTableNumber(tableId)),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref
              .localizedStyle(AgoraTokens.title17)
              .copyWith(color: colorScheme.onSurface),
        ),
        if (storeName.isNotEmpty)
          Text(
            storeName,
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

/// The horizontal category filter.
class _CategoryRail extends ConsumerWidget {
  const _CategoryRail({
    required this.categories,
    required this.selectedCategoryId,
    required this.inset,
    required this.onSelect,
  });

  final AsyncValue<List<MenuCategory>> categories;
  final String? selectedCategoryId;
  final double inset;
  final void Function(String? categoryId) onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    Widget note(String text) => Padding(
          padding: EdgeInsetsDirectional.symmetric(horizontal: inset),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.label115)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ),
        );

    return SizedBox(
      height: AgoraTokens.minTarget + AgoraTokens.s14,
      child: categories.when(
        data: (list) {
          if (list.isEmpty) return note(l10n.posMenuNoCategories);
          return ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsetsDirectional.symmetric(horizontal: inset),
            children: <Widget>[
              _CategoryChip(
                label: l10n.posMenuCategoryAll,
                isSelected: selectedCategoryId == null,
                onSelected: () => onSelect(null),
              ),
              for (final category in list)
                _CategoryChip(
                  label: category.name,
                  isSelected: selectedCategoryId == category.id,
                  // `getCategoriesStream` builds every category with
                  // `id == name`; passing the id avoids the old name lookup,
                  // whose `orElse` silently selected the first category when
                  // the name did not match.
                  onSelected: () => onSelect(category.id),
                ),
            ],
          );
        },
        loading: () => const SizedBox.shrink(),
        error: (_, __) => note(l10n.posMenuCategoriesUnavailable),
      ),
    );
  }
}

class _CategoryChip extends ConsumerWidget {
  const _CategoryChip({
    required this.label,
    required this.isSelected,
    required this.onSelected,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      // `widthFactor: 1` so the chip sizes to its label: this sits in a
      // horizontally scrolling list, where width is unbounded and a plain
      // `Center` would try to fill it.
      child: Align(
        alignment: Alignment.center,
        widthFactor: 1,
        child: Material(
          color: isSelected ? AgoraTokens.accent : colorScheme.surface,
          borderRadius: BorderRadius.circular(AgoraTokens.pill),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onSelected,
            child: Container(
              constraints: const BoxConstraints(
                minHeight: AgoraTokens.minTarget,
              ),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AgoraTokens.s14,
                vertical: AgoraTokens.selectChipPadV,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AgoraTokens.pill),
                border: Border.all(
                  color: isSelected
                      ? Colors.transparent
                      : AgoraTokens.hairlineOn(context),
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref.localizedStyle(AgoraTokens.title135).copyWith(
                      // Content on a filled accent surface is navy, never
                      // white — white on #4FB8F0 measures 2.22:1.
                      color: isSelected
                          ? AgoraTokens.onAccent
                          : colorScheme.onSurface,
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What has been added on this screen since it opened.
///
/// See the file header for why it says "this round" and not "the table's
/// order": `cartProvider` is in-memory and does not read `cart_items`.
class _RoundRail extends ConsumerWidget {
  const _RoundRail({required this.lines, required this.onReview});

  final List<CartItem> lines;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final total = lines.fold<double>(0, (sum, line) => sum + line.total);
    final units = lines.fold<int>(0, (sum, line) => sum + line.quantity);

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: BorderDirectional(
          start: BorderSide(color: AgoraTokens.hairlineOn(context)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AgoraTokens.s18,
              AgoraTokens.s18,
              AgoraTokens.s18,
              AgoraTokens.s10,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.posMenuThisRoundTitle,
                  style: ref
                      .localizedStyle(AgoraTokens.title17)
                      .copyWith(color: colorScheme.onSurface),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.posMenuThisRoundBody,
                  style: ref
                      .localizedStyle(AgoraTokens.label115)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          Expanded(
            child: lines.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.all(
                        AgoraTokens.s18,
                      ),
                      child: Text(
                        l10n.posMenuThisRoundEmpty,
                        textAlign: TextAlign.center,
                        style: ref
                            .localizedStyle(AgoraTokens.body135)
                            .copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AgoraTokens.s18,
                      AgoraTokens.s10,
                      AgoraTokens.s18,
                      AgoraTokens.s18,
                    ),
                    itemCount: lines.length,
                    separatorBuilder: (_, __) => Divider(
                      height: AgoraTokens.s22,
                      thickness: AgoraTokens.hairlineWidth,
                      color: AgoraTokens.hairlineOn(context),
                    ),
                    itemBuilder: (context, index) =>
                        _RoundRailLine(line: lines[index]),
                  ),
          ),
          _PosDockedBar(
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.posRoundTotal,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.title15)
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
                        amount: total,
                        numeralStyle: AgoraTokens.numeral22,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AgoraTokens.s14),
              SizedBox(
                height: AgoraTokens.primaryButtonMax,
                child: FilledButton(
                  onPressed: onReview,
                  style: FilledButton.styleFrom(
                    backgroundColor: AgoraTokens.accent,
                    foregroundColor: AgoraTokens.onAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AgoraTokens.r14),
                    ),
                  ),
                  child: Text(
                    units > 0
                        ? '${l10n.posMenuReviewOrder} · '
                            '${l10n.checkoutItemCount(units, latinInt(units))}'
                        : l10n.posMenuReviewOrder,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.title135)
                        .copyWith(color: AgoraTokens.onAccent),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoundRailLine extends ConsumerWidget {
  const _RoundRailLine({required this.line});

  final CartItem line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final extras = _posCustomizationLine(line.customizations);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                line.name.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ref
                    .localizedStyle(AgoraTokens.title135)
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
              const SizedBox(height: 4),
              Text(
                l10n.checkoutLineQuantity(latinInt(line.quantity)),
                textDirection: TextDirection.ltr,
                style: AgoraTokens.numerals(AgoraTokens.label12)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const SizedBox(width: AgoraTokens.s10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 120),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerEnd,
            child: MoneyText(
              amount: line.total,
              numeralStyle: AgoraTokens.numeral17,
              currencyStyle: AgoraTokens.label115.copyWith(fontSize: 10),
              color: AgoraTokens.accentOn(context),
            ),
          ),
        ),
      ],
    );
  }
}

class _InvalidLinkScaffold extends StatelessWidget {
  const _InvalidLinkScaffold({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AdaptiveAppBar(
        centerTitle: false,
        automaticallyImplyLeading: true,
        title: Text(l10n.inStoreOrder),
      ),
      body: Center(
        child: _PosEmptyState(
          icon: Icons.link_off_rounded,
          title: l10n.posMenuLinkInvalidTitle,
          body: l10n.posMenuLinkInvalidBody,
          isError: true,
          action: FilledButton(
            onPressed: () => context.go('/'),
            child: Text(l10n.posMenuGoHome),
          ),
        ),
      ),
    );
  }
}

// ── Shared POS presentation ─────────────────────────────────────────────────
// These are deliberately file-local rather than a fourth shared widget file:
// three agents are editing this tree at once, and a new shared import is a
// merge conflict waiting to happen. The cart and order screens carry their own
// copies with the same measurements.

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

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                icon,
                size: 56,
                color: isError
                    ? colorScheme.error
                    : colorScheme.onSurfaceVariant,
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
      ),
    );
  }
}

/// The pinned action block at the foot of a pane.
class _PosDockedBar extends StatelessWidget {
  const _PosDockedBar({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

// ── Table and customization helpers, shared by the three POS screens ────────

/// The table's number as the rest of the app writes it.
///
/// `tableId` arrives as an opaque id, sometimes suffixed (`store_12`). The old
/// code produced a whole localised label and then tried to un-prefix it with
/// `replaceFirst('Table ', '')`, which is a no-op in Arabic — so the "table
/// number" row printed the entire formatted label. The number and the label are
/// now separate: this returns the number, `l10n.tableWithNumber` makes the
/// label, and neither is derived from the other by string surgery.
String _posTableNumber(String rawTableId) {
  final normalized = rawTableId.trim();
  if (normalized.isEmpty) return '';
  final compact = normalized.split('_').last.replaceAll('-', ' ').trim();
  final value = compact.isEmpty ? normalized : compact;
  // A value that already spells out "table 4" carries its own word; strip it so
  // the label does not read "Table Table 4".
  final lower = value.toLowerCase();
  if (lower.startsWith('table')) {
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
