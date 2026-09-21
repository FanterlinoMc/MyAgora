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
import 'cafe/cafe_guest.dart';
import 'components/menu_grid.dart' show MenuItemCard, PosMenuMetrics;
import 'models.dart';
import 'optimize_widgets.dart' show ItemDetailsBottomSheet;
import 'pos/pos_table_number.dart';
import 'providers.dart';

/// "Scan the QR code on your table": shown to a guest whose link carried no
/// table code, because `pos_submit_order` refuses a guest order without one.
class _ScanTableCodeNotice extends ConsumerWidget {
  const _ScanTableCodeNotice();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
      decoration: BoxDecoration(
        // An alarm ground, not `fill`: this is the notice that tells a guest
        // with no table code that they must scan before they build a round —
        // the precondition for the one write on this screen. `fill` at any
        // alpha over `card` is a tan rectangle that reads as decoration.
        color: cafeGuestPalette.alarm.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AgoraTokens.r14),
        border: Border.all(color: cafeGuestPalette.alarm.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.qr_code_scanner_rounded,
            size: AgoraTokens.icon20,
            // `accentDeep`, so the glyph is not the same weight as body copy.
            color: cafeGuestPalette.accentDeep,
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Text(
              l10n.posOrderScanTableCode,
              style: ref
                  .localizedStyle(AgoraTokens.label125)
                  .copyWith(color: cafeGuestPalette.ink),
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
    // The four fixed groups (spec §6): the store's own
    // `stores."productType0..3"`, the same four slots the menu manager names
    // and the item migration backfills `group_index` from. A store that has
    // named none of them keeps the free-text category rail it has today.
    final groupNames =
        ref.watch(cafeGuestGroupNamesProvider(widget.storeId)).asData?.value ??
            const <String?>[null, null, null, null];
    final selectedCategory = ref.watch(posMenuCategoryProvider);
    final menuItems = ref.watch(
      selectedCategory == null
          ? menuItemsProvider(widget.storeId)
          : menuItemsByCategoryProvider(
              (storeId: widget.storeId, categoryId: selectedCategory)),
    );

    return CafeGuestSurface(
      child: LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= AgoraTokens.webBreakpoint;

        return Scaffold(
          backgroundColor: cafeGuestPalette.page,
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
                          groupNames: groupNames,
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
                    groupNames: groupNames,
                  ),
          ),
        );
      },
    ));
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
    required List<String?> groupNames,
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
            // Spec §5G: the table number is the first thing the guest sees,
            // and the cash rule is on every guest surface (§2).
            SliverPadding(
              padding: EdgeInsetsDirectional.fromSTEB(
                inset,
                AgoraTokens.s14,
                inset,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    CafeGuestTableBanner(tableId: widget.tableId),
                    const SizedBox(height: AgoraTokens.s10),
                    const CafeGuestCashLine(),
                  ],
                ),
              ),
            ),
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
                groupNames: groupNames,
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

  /// This table's menu as a URL a sign-in can come back to: store, table, the
  /// attached order and the table's `qr` code, which the router hands the
  /// menu again. Built here because the menu may have been opened through
  /// `extra`, leaving nothing in the page URL (café pass 2B).
  String _menuReturnUri() {
    final currentOrderId = ref.read(currentOrderProvider);
    final qrToken = posResolveQrToken(
      ref.read(posTableQrTokensProvider),
      widget.tableId,
      widget.qrToken,
    );
    return Uri(
      path: '/cloudehub/menu',
      queryParameters: <String, String>{
        'storeId': widget.storeId,
        'tableId': widget.tableId,
        if (currentOrderId != null && currentOrderId.isNotEmpty)
          'orderId': currentOrderId,
        if (qrToken != null) 'qr': qrToken,
      },
    ).toString();
  }

  void _showItemDetails(BuildContext context, MenuItem item) {
    final signInReturnTo = _menuReturnUri();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: cafeGuestPalette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AgoraTokens.sheetTopRadius),
        ),
      ),
      builder: (context) => CafeGuestSurface(
        child: ItemDetailsBottomSheet(
        item: item,
        storeId: widget.storeId,
        tableId: widget.tableId,
        signInReturnTo: signInReturnTo,
        onAddToCart: (cartItem) {
          ref.read(cartProvider.notifier).addItem(cartItem);
        },
          onAddedToCart: () {
            // Navigate to cart screen for coffee shop ordering flow
            _navigateToCart(context);
          },
        ),
      ),
    );
  }
}

/// "Table 4" over the store's name.
///
/// The store line used to be `Colors.white70`, which is a dark-app-bar colour
/// on a bar that takes `cafeGuestPalette.card` — in the light theme it was white
/// text on a white bar.
class _MenuTitle extends ConsumerWidget {
  const _MenuTitle({required this.tableId});

  final String tableId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final storeName = ref.watch(currentStoreProvider)?.name.trim() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          posTableLabel(ref, l10n, tableId),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref
              .localizedStyle(AgoraTokens.title17)
              .copyWith(color: cafeGuestPalette.ink),
        ),
        if (storeName.isNotEmpty)
          Text(
            storeName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.label115)
                .copyWith(color: cafeGuestPalette.inkMuted),
          ),
      ],
    );
  }
}

/// The group filter — **the four fixed groups** of spec §6, not a list that
/// grows with whatever a category field happens to say.
///
/// The four names are the store's own `stores."productType0..3"`, which is
/// where the menu manager reads them and where the item migration backfills
/// `group_index` from. They are category NAMES, and `getCategoriesStream`
/// builds every `MenuCategory` with `id == name`, so selecting one filters
/// through the existing `menuItemsByCategoryProvider` unchanged.
///
/// A store that has named none of its four slots keeps the free-text rail it
/// has today: four empty chips would be worse than the categories a guest can
/// actually use. An item whose category matches no slot is not lost either —
/// it is on "All", which is the rail's default.
class _CategoryRail extends ConsumerWidget {
  const _CategoryRail({
    required this.categories,
    required this.groupNames,
    required this.selectedCategoryId,
    required this.inset,
    required this.onSelect,
  });

  final AsyncValue<List<MenuCategory>> categories;

  /// The four slots, in order; an entry is null when that slot is unnamed.
  final List<String?> groupNames;

  final String? selectedCategoryId;
  final double inset;
  final void Function(String? categoryId) onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    final groups = <String>[
      for (final name in groupNames)
        if ((name ?? '').trim().isNotEmpty) name!.trim(),
    ];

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
                  .copyWith(color: cafeGuestPalette.inkMuted),
            ),
          ),
        );

    // The four groups win whenever the store has named any of them.
    if (groups.isNotEmpty) {
      return SizedBox(
        height: AgoraTokens.minTarget + AgoraTokens.s14,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsetsDirectional.symmetric(horizontal: inset),
          children: <Widget>[
            _CategoryChip(
              label: l10n.posMenuCategoryAll,
              isSelected: selectedCategoryId == null,
              onSelected: () => onSelect(null),
            ),
            for (final group in groups)
              _CategoryChip(
                label: group,
                // Case-folded, the same fold `CafeMenuList.groupOf` uses on
                // the counter's side — the two must agree about which group a
                // drink is in.
                isSelected: (selectedCategoryId ?? '').trim().toLowerCase() ==
                    group.toLowerCase(),
                onSelected: () => onSelect(group),
              ),
          ],
        ),
      );
    }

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

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      // `widthFactor: 1` so the chip sizes to its label: this sits in a
      // horizontally scrolling list, where width is unbounded and a plain
      // `Center` would try to fill it.
      child: Align(
        alignment: Alignment.center,
        widthFactor: 1,
        child: Material(
          color: isSelected ? cafeGuestPalette.accent : cafeGuestPalette.card,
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
                      : cafeGuestPalette.hairline(),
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
                          ? cafeGuestPalette.card
                          : cafeGuestPalette.ink,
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
    final l10n = AppLocalizations.of(context)!;
    final total = lines.fold<double>(0, (sum, line) => sum + line.total);
    final units = lines.fold<int>(0, (sum, line) => sum + line.quantity);

    return Container(
      decoration: BoxDecoration(
        color: cafeGuestPalette.card,
        border: BorderDirectional(
          start: BorderSide(color: cafeGuestPalette.hairline()),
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
                      .copyWith(color: cafeGuestPalette.ink),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.posMenuThisRoundBody,
                  style: ref
                      .localizedStyle(AgoraTokens.label115)
                      .copyWith(color: cafeGuestPalette.inkMuted),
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
                            .copyWith(color: cafeGuestPalette.inkMuted),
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
                      color: cafeGuestPalette.hairline(),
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
                          .copyWith(color: cafeGuestPalette.ink),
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
                        color: cafeGuestPalette.ink,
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
                    backgroundColor: cafeGuestPalette.accent,
                    foregroundColor: cafeGuestPalette.card,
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
                        .copyWith(color: cafeGuestPalette.card),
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
                    .copyWith(color: cafeGuestPalette.ink),
              ),
              if (extras != null) ...<Widget>[
                const SizedBox(height: 2),
                Text(
                  extras,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.label115)
                      .copyWith(color: cafeGuestPalette.inkMuted),
                ),
              ],
              const SizedBox(height: 4),
              Text(
                l10n.checkoutLineQuantity(latinInt(line.quantity)),
                textDirection: TextDirection.ltr,
                style: AgoraTokens.numerals(AgoraTokens.label12)
                    .copyWith(color: cafeGuestPalette.inkMuted),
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
              color: cafeGuestPalette.priceInk,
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
    return CafeGuestSurface(
        child: Scaffold(
      backgroundColor: cafeGuestPalette.page,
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
    ));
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
                    ? cafeGuestPalette.alarm
                    : cafeGuestPalette.inkMuted,
              ),
              const SizedBox(height: AgoraTokens.s16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: ref
                    .localizedStyle(AgoraTokens.title17)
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

    return Container(
      decoration: BoxDecoration(
        color: cafeGuestPalette.card,
        border: BorderDirectional(
          top: BorderSide(color: cafeGuestPalette.hairline()),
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
//
// The table's number is `pos/pos_table_number.dart`'s `posTableNumber` /
// `posTableLabel` now: looked up from `tables.id` via `tableProvider`
// (`public_tables`), never guessed from the id's shape. See that file's doc
// comment and Known issue 23 in the map.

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
