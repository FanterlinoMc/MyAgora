// DIRECTION CONTRACT — the product manager and the product editor. Routed at
// `/EditProduct`. The add-product form returns here after a save (a pop when
// it was opened from here, else it replaces itself with this route), and the
// header's group action opens `/ProductType`, whose save pops back.
//
// THERE IS NO SPEC SCREEN FOR EITHER. The specification is 26 screens and none
//   of them is a seller-side catalogue. Both compositions here extend the
//   system through the shared parts in `merchant_form_parts.dart`, so the four
//   tools a store has read as one product.
//
// THE GROUP FILTER WAS COMPARING THE WRONG COLUMN. `_CategoryProductGrid`
//   filtered on `product.productType == category`, where `category` is one of
//   the store's own group names and `product.productType` is
//   `'DELIVERY'` or `'IN_STORE'`. Those two can never be equal, so every tab
//   except All was permanently empty — a store with four groups saw four empty
//   screens and one full one. The store's filing lives in `products.category`,
//   which is what `_handleSubmit` writes, and that is what this compares now.
//   Rows written through the old fallback chain may hold a store-category
//   token or `'General'` and so land under no group; All still shows
//   everything, so nothing becomes invisible, and no "Other" group is invented
//   to hide the fact.
//
// THE TABS ARE CHIPS. A `TabController` whose length is rebuilt from a stream
//   needed a vsync, a dispose-and-recreate dance and a post-frame callback to
//   avoid building mid-frame. Chips need none of that, they wrap instead of
//   scrolling at 320, and they are the control the rest of the redesign
//   already uses to choose one of a set.
//
// THE EDITOR HAD NO VALIDATION AT ALL. `double.tryParse(_price.text) ?? 0`
//   published a 0 price from an empty or mistyped field, and `?? 0` on the
//   stock did the same. Both are now checked before the write, with the same
//   thresholds the add form's `ValidatorProvider` uses — except that stock is
//   allowed to be 0 here, because 0 is what "sold out" means and this is the
//   screen where a store says it.
//
// STOCK IS NOW READ AND WRITTEN. The editor never loaded `stock_count` and
//   never wrote it; it round-trips `productEffectiveStock` — the larger of the
//   two columns, which is the figure every shopper-facing screen already acts
//   on — and writes that one number back to both. See the note on
//   `ProductModel.toInsertMap`, whose `stock_count > 0` guard had to go with
//   it: as a partial update a guarded 0 would have left a stale stock level
//   behind while `quantity` went to 0.
//
// THE EDITOR IS ONE PLAIN COLUMN (CTO, 2026-12-01, "make them simple"), in
//   the add form's order: photo (`MerchantPhotoField`), name, price beside
//   stock, "Available to order", the group dropdown with "Manage your groups",
//   description, then a quiet Delete (the manager card's confirm and
//   `deleteProduct`, `_confirmAndDeleteProduct`). No section titles or notes,
//   no live preview card. Fulfilment is asked only when the owner's store
//   spans both kinds or the row disagrees with the store; otherwise the
//   row's word is written back unchanged.
//
// WHAT WAS NOT TOUCHED: the media upload and its progress callback, the
//   lost-update guard in `_handleSave` (stock and `is_available` sent only
//   when changed), `_availableAfterSave`, the search debounce, and the
//   back-out of the editor.
//
// WIDTHS. The manager is a catalogue and is capped at the web spine rather
//   than the 700 form column: 1440 − 2×32 = 1376 → 1376; 1272 → 1208; 1024 →
//   960; 900 → 836, all four columns at [AgoraTokens.webGridGap] 18, so a
//   column is 320 / 288 / 226 / 195. Below 900 it is two columns at gap 12
//   inside the 424 frame: 388 − 12 = 188 each, and at 320 it is 284 − 12 = 136
//   each. The editor is a form and uses the frame's own 700 cap.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:myagoraz/Models/product.dart';
import 'package:myagoraz/Models/store.dart';
import 'package:myagoraz/helpers/media_uploader.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/store_type_resolver.dart'
    show productTypeWordForStore, storeCategoriesSpanBothTypes;
import '../../helpers/app_logger.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/remote_image_decode.dart';
import '../../helpers/search_text.dart';
import '../../helpers/snackbar_helper.dart';
import '../../helpers/streams_providers.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/language_provider.dart';
import '../../providers/repository_providers.dart';
import '../../services/supabase/database/db_service.dart';
import '../../systems/cafe/cafe_menu_manager.dart' show showCafeMenuManager;
import '../../ui/pages/explore/category_theme.dart';
import '../../ui/store/components/dashboard_data.dart';
import '../../ui/store/products/components/product_detail_data.dart';
import '../design_tokens.dart';
import 'merchant_form_parts.dart';

/// The store's own groups, read off the store row.
///
/// In the owner's order.
List<String> _storeGroupsFrom(Map<String, dynamic> data) =>
    StoreModel.fromMap(data).productGroups;

class EditProductFields extends ConsumerStatefulWidget {
  const EditProductFields({super.key});

  @override
  ConsumerState<EditProductFields> createState() => _EditProductFieldsState();
}

class _EditProductFieldsState extends ConsumerState<EditProductFields> {
  ProductModel? _editingProduct;

  /// The empty string is All; anything else is one of the store's groups.
  String _group = '';

  String _searchQuery = '';
  Timer? _debounce;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _searchQuery = query);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_editingProduct != null) {
      return _ProductEditor(
        product: _editingProduct!,
        onBack: () => setState(() => _editingProduct = null),
      );
    }

    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));
    // A café's items have one editor, the café menu manager (CTO, 2026-11-30,
    // decision D): it holds the On/Off flag the till and the QR menu read,
    // and its item panel edits price, stock, group and options. Here a café
    // owner still sees, searches and deletes items, but a tap opens the menu
    // manager instead of this file's editor. Same café test as the dashboard's
    // Tables tile (`dashboardHasInStoreService`).
    final cafeStore = ref.watch(dashboardStoreProvider).valueOrNull;
    final cafeStoreId = cafeStore != null &&
            cafeStore.id.isNotEmpty &&
            dashboardHasInStoreService(cafeStore)
        ? cafeStore.id
        : null;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final isWide = constraints.maxWidth >= AgoraTokens.webBreakpoint;
            final inset = isWide
                ? AgoraTokens.webContentInset
                : AgoraTokens.mobilePageInset;
            final contentMax = isWide
                ? AgoraTokens.webSpineMax
                : AgoraTokens.mobileFrame.width;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _buildHeader(l10n, inset, contentMax, isWide, cafeStoreId),
                Expanded(
                  child: _CategoryProductGrid(
                    group: _group,
                    searchQuery: _searchQuery,
                    isWide: isWide,
                    inset: inset,
                    contentMax: contentMax,
                    onEdit: (ProductModel product) {
                      // The café menu lists only active IN_STORE rows
                      // (`CafeMenuReads`); anything else stays editable here.
                      if (cafeStoreId != null &&
                          product.isActive &&
                          product.productType.trim().toUpperCase() ==
                              'IN_STORE') {
                        showCafeMenuManager(context, storeId: cafeStoreId);
                        return;
                      }
                      setState(() => _editingProduct = product);
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(
    AppLocalizations l10n,
    double inset,
    double contentMax,
    bool isWide,
    String? cafeStoreId,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding:
          EdgeInsets.fromLTRB(inset, AgoraTokens.s14, inset, AgoraTokens.s14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: contentMax),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          l10n.productManagerTitle,
                          style: ref
                              .localizedStyle(isWide
                                  ? AgoraTokens.displayWeb28
                                  : AgoraTokens.displayMobile22)
                              .copyWith(color: colorScheme.onSurface),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.productManagerSubtitle,
                          style: ref
                              .localizedStyle(kMerchantSmallStyle)
                              .copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: kMerchantControlGap),
                  MerchantPanelAction(
                    label: l10n.addProduct,
                    icon: Icons.add_rounded,
                    isPrimary: true,
                    onPressed: () => context.push('/AddProduct'),
                  ),
                ],
              ),
              if (cafeStoreId != null) ...<Widget>[
                const SizedBox(height: AgoraTokens.s14),
                MerchantNote(text: l10n.productManagerCafeNote),
                const SizedBox(height: kMerchantControlGap),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: MerchantPanelAction(
                    label: l10n.tableGoToMenuAction,
                    icon: Icons.restaurant_menu_rounded,
                    isPrimary: true,
                    onPressed: () =>
                        showCafeMenuManager(context, storeId: cafeStoreId),
                  ),
                ),
              ],
              const SizedBox(height: AgoraTokens.s14),
              _buildSearchField(l10n),
              const SizedBox(height: AgoraTokens.s14),
              _buildGroupChips(l10n),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField(AppLocalizations l10n) {
    final colorScheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(AgoraTokens.r12);

    return SizedBox(
      height: kMerchantFieldMinHeight,
      child: TextField(
        controller: _searchController,
        onChanged: (String value) {
          _onSearchChanged(value);
          setState(() {});
        },
        cursorColor: colorScheme.primary,
        style: ref
            .localizedStyle(kMerchantBodyStyle)
            .copyWith(color: colorScheme.onSurface),
        decoration: InputDecoration(
          hintText: l10n.productManagerSearch,
          hintStyle: ref
              .localizedStyle(kMerchantBodyStyle)
              .copyWith(color: colorScheme.onSurfaceVariant),
          // Same reason as the merchant field's suffix: Material's unstated
          // 48×48 minimum for an icon box would otherwise decide this field's
          // height instead of [kMerchantFieldMinHeight].
          prefixIconConstraints: const BoxConstraints(
            minWidth: kMerchantTapMin,
            minHeight: 0,
          ),
          prefixIcon: Padding(
            padding: const EdgeInsetsDirectional.only(start: 10, end: 4),
            child: Icon(
              Icons.search_rounded,
              size: AgoraTokens.icon19,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          suffixIconConstraints: const BoxConstraints(
            minWidth: kMerchantTapMin,
            minHeight: 0,
          ),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: kMerchantTapMin,
                    minHeight: kMerchantTapMin,
                  ),
                  icon: Icon(
                    Icons.clear_rounded,
                    size: AgoraTokens.icon17,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  onPressed: () {
                    _searchController.clear();
                    _onSearchChanged('');
                    setState(() {});
                  },
                ),
          isDense: true,
          filled: true,
          fillColor: colorScheme.surfaceContainerLow,
          contentPadding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
          border: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: colorScheme.outlineVariant),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: colorScheme.outline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(
              color: colorScheme.primary,
              width: AgoraTokens.focusRingWidth,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGroupChips(AppLocalizations l10n) {
    final categoriesAsync = ref.watch(getStoreProductCategories);

    return categoriesAsync.when(
      loading: () => const SizedBox(
        height: kMerchantTapMin,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: SizedBox(
            width: AgoraTokens.icon19,
            height: AgoraTokens.icon19,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      ),
      // A failed read is not "no groups". These chips only filter the grid
      // below (`_group`); nothing on this screen saves groups, and the
      // editor's own chooser reads `selectedStoreStream`, so no Save needs
      // blocking here.
      error: (Object e, StackTrace s) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MerchantNote(
            text: l10n.errorLoadingCategories,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: kMerchantControlGap),
          MerchantPanelAction(
            label: l10n.retry,
            icon: Icons.refresh_rounded,
            onPressed: () => ref.invalidate(getStoreProductCategories),
          ),
        ],
      ),
      data: (value) {
        final groups = value.docs.isEmpty
            ? <String>[]
            : _storeGroupsFrom(value.docs.first.data());

        return Wrap(
          spacing: AgoraTokens.s10,
          runSpacing: AgoraTokens.s10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            MerchantChoiceChip(
              label: l10n.productManagerAll,
              isSelected: _group.isEmpty,
              onTap: () => setState(() => _group = ''),
            ),
            for (final String group in groups)
              MerchantChoiceChip(
                // A passthrough for the owner's own words; a real translation
                // for the `'General'` fallback and for a store-category value
                // that reached this column.
                label: localizedCategoryTitle(l10n, group),
                isSelected: _group == group,
                onTap: () => setState(() => _group = group),
              ),
            // Naming the groups, beside the groups. Before this the only way
            // to `/ProductType` was the add form's empty state. Its save pops
            // back here, after invalidating `getStoreProductCategories`, so
            // these chips redraw with the new names.
            MerchantPanelAction(
              label: l10n.productCategoryAction,
              icon: Icons.sell_outlined,
              onPressed: () async {
                await context.push('/ProductType');
                // The filter may name a group that was renamed or deleted.
                if (mounted) setState(() => _group = '');
              },
            ),
          ],
        );
      },
    );
  }
}

class _CategoryProductGrid extends ConsumerWidget {
  const _CategoryProductGrid({
    required this.group,
    required this.searchQuery,
    required this.isWide,
    required this.inset,
    required this.contentMax,
    required this.onEdit,
  });

  /// The empty string is All.
  final String group;

  final String searchQuery;
  final bool isWide;
  final double inset;
  final double contentMax;
  final void Function(ProductModel) onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));
    final productsAsync = ref.watch(productRow);

    final int columns =
        isWide ? AgoraTokens.webGridColumns : AgoraTokens.mobileGridColumns;
    final double gap =
        isWide ? AgoraTokens.webGridGap : AgoraTokens.mobileGridGap;
    final double mediaHeight =
        isWide ? AgoraTokens.productMedia168 : AgoraTokens.productMediaMobile;

    // The card's text block grows with the reader's text scale; a fixed extent
    // would clip it. This reads the scale, not the width — the composition
    // branch above is the LayoutBuilder's.
    final double rawScale = MediaQuery.textScalerOf(context).scale(1.0);
    final double scale = rawScale < 1.0
        ? 1.0
        : rawScale > 1.8
            ? 1.8
            : rawScale;
    final double extent = mediaHeight + (112 * scale);

    final delegate = SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns,
      mainAxisSpacing: gap,
      crossAxisSpacing: gap,
      mainAxisExtent: extent,
    );

    Widget wrap(Widget child) {
      return Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: contentMax),
          child: child,
        ),
      );
    }

    return productsAsync.when(
      data: (List<ProductModel> products) {
        final filtered = products.where((ProductModel product) {
          // `products.category` is the store's own group. The shipped filter
          // compared `product.productType`, which holds DELIVERY / IN_STORE
          // and therefore never matched a group name.
          final matchesGroup = group.isEmpty || product.category == group;
          final matchesSearch = searchMatches(product.name, searchQuery);
          return matchesGroup && matchesSearch;
        }).toList();

        if (filtered.isEmpty) {
          return wrap(
            Padding(
              padding: EdgeInsets.all(inset),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    Icons.inventory_2_outlined,
                    size: AgoraTokens.logoTile50,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: AgoraTokens.s16),
                  Text(
                    l10n.noProductsFound,
                    textAlign: TextAlign.center,
                    style: ref
                        .localizedStyle(AgoraTokens.title17)
                        .copyWith(color: colorScheme.onSurface),
                  ),
                  const SizedBox(height: 6),
                  MerchantNote(text: l10n.productManagerEmptyNote),
                ],
              ),
            ),
          );
        }

        return wrap(
          GridView.builder(
            padding: EdgeInsets.fromLTRB(
              inset,
              AgoraTokens.s18,
              inset,
              AgoraTokens.s26,
            ),
            gridDelegate: delegate,
            itemCount: filtered.length,
            itemBuilder: (BuildContext context, int index) {
              final product = filtered[index];
              return PremiumProductCard(
                product: product,
                mediaHeight: mediaHeight,
                onEdit: () => onEdit(product),
                onDelete: () =>
                    _confirmAndDeleteProduct(context, ref, product, l10n),
              );
            },
          ),
        );
      },
      loading: () => wrap(
        GridView.builder(
          padding: EdgeInsets.fromLTRB(
            inset,
            AgoraTokens.s18,
            inset,
            AgoraTokens.s26,
          ),
          gridDelegate: delegate,
          itemCount: 6,
          itemBuilder: (BuildContext context, int index) =>
              _SkeletonCard(mediaHeight: mediaHeight),
        ),
      ),
      error: (Object e, StackTrace s) => wrap(
        Padding(
          padding: EdgeInsets.all(inset),
          child: Center(
            child: MerchantNote(
              text: e.toString(),
              color: colorScheme.error,
            ),
          ),
        ),
      ),
    );
  }
}

/// Asks, then deletes [product] (`deleteProduct`: select, then a hard
/// DELETE). True when the row was deleted. Used by the manager card and the
/// editor's Delete.
Future<bool> _confirmAndDeleteProduct(
  BuildContext context,
  WidgetRef ref,
  ProductModel product,
  AppLocalizations l10n,
) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (BuildContext context) => AlertDialog(
      title: Text(l10n.deleteProduct),
      content: Text(l10n.confirmDeleteProduct),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          child: Text(l10n.delete),
        ),
      ],
    ),
  );

  if (confirm != true) return false;
  try {
    final productRepo = ref.read(productRepositoryProvider);
    await productRepo.deleteProduct(product.id);
    if (context.mounted) {
      SnackBarHelper.success(context, l10n.productDeleted);
    }
    return true;
  } catch (e) {
    if (context.mounted) {
      SnackBarHelper.error(context, l10n.productDeleteFailed);
    }
    return false;
  }
}

/// One product in the manager's grid.
///
/// The stock line is the reason this card is worth reading: it says
/// "N in stock" or "Sold out" from `productEffectiveStock`, which is the same
/// rule `DiscoveryProductCard` and screen 1d apply. Before the forms wrote
/// `stock_count` this could only ever have said "Qty: 0".
class PremiumProductCard extends ConsumerStatefulWidget {
  const PremiumProductCard({
    super.key,
    required this.product,
    required this.onEdit,
    required this.onDelete,
    this.mediaHeight = AgoraTokens.productMediaMobile,
  });

  final ProductModel product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final double mediaHeight;

  @override
  ConsumerState<PremiumProductCard> createState() => _PremiumProductCardState();
}

class _PremiumProductCardState extends ConsumerState<PremiumProductCard> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));
    final product = widget.product;
    final stock = productEffectiveStock(product);
    final soldOut = stock <= 0;
    // `is_available = false` (switched Off in the café menu manager, or by the
    // café trigger at stock 0): checkout refuses it, so the card says Off
    // rather than "N in stock".
    final isOff = !product.isAvailable;
    final stockLine = soldOut
        ? l10n.productStockSoldOut
        : l10n.productStockUnits.replaceAll('{count}', '$stock');

    return Semantics(
      label: product.name,
      button: true,
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovering = true),
        onExit: (_) => setState(() => _isHovering = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AgoraTokens.r16),
            border: Border.all(
              color: _isHovering
                  ? colorScheme.primary
                  : colorScheme.outlineVariant,
              width: _isHovering
                  ? AgoraTokens.focusRingWidth
                  : AgoraTokens.hairlineWidth,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AgoraTokens.r16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SizedBox(
                  height: widget.mediaHeight,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      _buildMedia(colorScheme),
                      // The card's own tap, for touch. It sits BELOW the hover
                      // overlay in the stack: above it, this ink would swallow
                      // every press meant for the two quick actions.
                      Material(
                        color: Colors.transparent,
                        child: InkWell(onTap: widget.onEdit),
                      ),
                      // The quick actions only appear under a pointer, which
                      // is why the tap above exists at all.
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 160),
                        opacity: _isHovering ? 1.0 : 0.0,
                        child: IgnorePointer(
                          ignoring: !_isHovering,
                          child: Container(
                            // The theme's scrim, so the two white buttons
                            // read over any photo in either theme.
                            color: colorScheme.scrim.withOpacity(0.45),
                            child: Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  _QuickActionBtn(
                                    icon: Icons.edit_rounded,
                                    color: colorScheme.primary,
                                    onTap: widget.onEdit,
                                    tooltip: l10n.edit,
                                  ),
                                  const SizedBox(width: AgoraTokens.s16),
                                  _QuickActionBtn(
                                    icon: Icons.delete_outline_rounded,
                                    color: colorScheme.error,
                                    onTap: widget.onDelete,
                                    tooltip: l10n.delete,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(kMerchantControlGap),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: ref
                                .localizedStyle(AgoraTokens.title14)
                                .copyWith(color: colorScheme.onSurface),
                          ),
                        ),
                        const SizedBox(height: 6),
                        // "250.00 EGP" in both languages, pinned LTR as the
                        // dashboard's amounts are.
                        Row(
                          textDirection: TextDirection.ltr,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                product.price.toStringAsFixed(2),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                // Western digits in both languages.
                                textDirection: TextDirection.ltr,
                                style:
                                    AgoraTokens.numerals(AgoraTokens.numeral17)
                                        .copyWith(color: colorScheme.primary),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              l10n.egp,
                              style: AgoraTokens.numerals(kMerchantSmallStrongStyle)
                                  .copyWith(
                                      color: colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isOff ? '${l10n.cafeMenuOff} · $stockLine' : stockLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              ref.localizedStyle(kMerchantSmallStrongStyle).copyWith(
                                    color: soldOut || isOff
                                        ? colorScheme.error
                                        : colorScheme.onSurfaceVariant,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMedia(ColorScheme colorScheme) {
    final url = widget.product.photoUrl ?? '';
    final Widget placeholder = Container(
      color: colorScheme.surfaceContainerHighest,
      child: Icon(
        Icons.shopping_bag_outlined,
        color: colorScheme.onSurfaceVariant,
        size: AgoraTokens.icon24,
      ),
    );

    if (url.isEmpty) return placeholder;

    // Decoded at the card's media box, not at camera size. `Image.network`
    // honours `cacheWidth` on the web as-is (see `remote_image_decode.dart`).
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return Image.network(
          url,
          fit: BoxFit.cover,
          cacheWidth: coverDecodeWidth(
            context,
            constraints.maxWidth,
            constraints.maxHeight,
          ),
          loadingBuilder:
              (BuildContext context, Widget child, ImageChunkEvent? progress) {
            if (progress == null) return child;
            return Container(color: colorScheme.surfaceContainerHighest);
          },
          errorBuilder: (_, __, ___) => placeholder,
        );
      },
    );
  }
}

class _QuickActionBtn extends StatelessWidget {
  const _QuickActionBtn({
    required this.icon,
    required this.color,
    required this.onTap,
    required this.tooltip,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              HapticFeedback.lightImpact();
              onTap();
            },
            child: Container(
              width: kMerchantTapMin,
              height: kMerchantTapMin,
              alignment: Alignment.center,
              // A white disc with the action's colour on its glyph and
              // edge: legible over the scrim on any photo.
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                shape: BoxShape.circle,
                border: Border.all(color: color),
              ),
              child: Icon(icon, color: color, size: AgoraTokens.icon19),
            ),
          ),
        ),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({required this.mediaHeight});

  final double mediaHeight;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    Widget block(double height, double width) {
      return Container(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(AgoraTokens.r5),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              height: mediaHeight,
              color: colorScheme.surfaceContainer,
            ),
            Padding(
              padding: const EdgeInsets.all(kMerchantControlGap),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  block(14, double.infinity),
                  const SizedBox(height: 8),
                  block(18, 60),
                  const SizedBox(height: 8),
                  block(10, 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── The editor ──────────────────────────────────────────────────────────────

class _ProductEditor extends ConsumerStatefulWidget {
  const _ProductEditor({required this.product, required this.onBack});

  final ProductModel product;
  final VoidCallback onBack;

  @override
  ConsumerState<_ProductEditor> createState() => _ProductEditorState();
}

class _ProductEditorState extends ConsumerState<_ProductEditor> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _stock = TextEditingController();

  final FocusNode _nameFocus = FocusNode();
  final FocusNode _descriptionFocus = FocusNode();
  final FocusNode _priceFocus = FocusNode();
  final FocusNode _stockFocus = FocusNode();

  String? _cachedMediaPath;
  String? _cachedFileName;
  double _uploadProgress = 0.0;
  String _stepStatus = '';
  bool _isSaving = false;
  bool _submitted = false;
  String? _selectedGroup;
  String _selectedProductType = 'DELIVERY';

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _name.text = p.name;
    _description.text = p.description;
    _price.text = p.price.toStringAsFixed(2);
    // The larger of `quantity` and `stock_count` — the figure every
    // shopper-facing screen already acts on. The editor used to load
    // `quantity` alone and write `quantity` alone, so a row whose stock lived
    // in the other column was silently rewritten down to it.
    _stock.text = '${productEffectiveStock(p)}';
    _selectedGroup = p.category;
    _selectedProductType = p.productType;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _stock.dispose();
    _nameFocus.dispose();
    _descriptionFocus.dispose();
    _priceFocus.dispose();
    _stockFocus.dispose();
    super.dispose();
  }

  // ── Validation ────────────────────────────────────────────────────────────
  //
  // The screen shipped with none at all. These are the add form's thresholds
  // (`ValidatorProvider`: a name of at least 4 characters, a price above 0)
  // with one deliberate difference: stock may be 0 here, because 0 is how a
  // store says "sold out" and this is where it says it.

  bool get _nameValid => _name.text.trim().length >= 4;

  double? get _parsedPrice {
    final value = double.tryParse(_price.text.trim());
    if (value == null || value <= 0) return null;
    return value;
  }

  int? get _parsedStock {
    final value = int.tryParse(_stock.text.trim());
    if (value == null || value < 0) return null;
    return value;
  }

  /// The group is required (CTO, 2026-12-01: "make the product group
  /// required and make a dropdown").
  bool get _groupValid => (_selectedGroup ?? '').trim().isNotEmpty;

  bool get _isValid =>
      _nameValid && _parsedPrice != null && _parsedStock != null && _groupValid;

  void _focusNext(FocusNode node) {
    if (!mounted) return;
    FocusScope.of(context).requestFocus(node);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations(ref.watch(currentLanguageProvider));

    String? errorFor(bool isValid, String message) {
      if (!_submitted || isValid) return null;
      return message;
    }

    const Widget gap = SizedBox(height: AgoraTokens.s22);

    // One plain column, the add form's order (CTO, 2026-12-01): photo, name,
    // price and stock, "Available to order", group, description, then a
    // quiet Delete. No section titles, no notes, no preview card.
    return MerchantFormFrame(
      title: l10n.editProduct,
      onBack: widget.onBack,
      footer: _buildFooter(l10n),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _buildPhotoField(l10n),
          gap,
          MerchantTextField(
            controller: _name,
            focusNode: _nameFocus,
            label: l10n.productName,
            hint: l10n.productNameHint,
            textInputAction: TextInputAction.next,
            onSubmitted: (_) => _focusNext(_priceFocus),
            errorText: errorFor(_nameValid, l10n.productNameRequired),
            onChanged: (_) => setState(() {}),
          ),
          gap,
          MerchantFieldPair(
            first: MerchantTextField(
              controller: _price,
              focusNode: _priceFocus,
              label: l10n.price,
              hint: '0.00',
              suffix: l10n.egp,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              textDirection: TextDirection.ltr,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _focusNext(_stockFocus),
              errorText:
                  errorFor(_parsedPrice != null, l10n.productPriceRequired),
              onChanged: (_) => setState(() {}),
            ),
            second: MerchantTextField(
              controller: _stock,
              focusNode: _stockFocus,
              label: l10n.productStockLabel,
              hint: '0',
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => _focusNext(_descriptionFocus),
              errorText:
                  errorFor(_parsedStock != null, l10n.productStockRequired),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: AgoraTokens.s14),
          // "Available to order" (CTO, 2026-12-01): the owner's own On/Off
          // for `is_available`, so an item that is Off with stock can be put
          // back on here, not only from the café menu.
          _buildAvailabilitySwitch(l10n),
          if (!_availableAfterSave(_parsedStock ?? 0) &&
              (_parsedStock ?? 0) <= 0)
            MerchantNote(
              text: '${l10n.cafeMenuOff} · ${l10n.cafeMenuNeedsStock}',
              color: Theme.of(context).colorScheme.error,
            ),
          gap,
          _buildGroupChooser(l10n),
          ..._buildFulfilmentChooser(l10n),
          gap,
          MerchantTextField(
            controller: _description,
            focusNode: _descriptionFocus,
            label: l10n.productDescription,
            hint: l10n.enterDescription,
            helper: l10n.storeSetupOptional,
            maxLines: 3,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => FocusScope.of(context).unfocus(),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AgoraTokens.s26),
          _buildDeleteAction(l10n),
        ],
      ),
    );
  }

  /// Off and out of stock when the editor opened.
  bool get _wasSoldOutOff =>
      !widget.product.isAvailable && productEffectiveStock(widget.product) <= 0;

  /// The `is_available` this save writes. Restocking an Off item from 0 to
  /// more than 0 puts it back on; anything else keeps the row's flag. Once
  /// `20260920_cafe_item_options.sql` is applied its trigger forces Off at
  /// stock 0, so without this a restock here would have left the item Off.
  bool _availableAfterSave(int stock) {
    // The owner's own choice on the switch wins.
    final bool? chosen = _availableChoice;
    if (chosen != null) return chosen;
    if (_wasSoldOutOff && stock > 0) return true;
    return widget.product.isAvailable;
  }

  /// Set only when the owner flips "Available to order"; null keeps the
  /// automatic rule above (restocking a sold-out Off item puts it back on).
  bool? _availableChoice;

  Widget _buildAvailabilitySwitch(AppLocalizations l10n) {
    final scheme = Theme.of(context).colorScheme;
    final bool on = _availableAfterSave(_parsedStock ?? 0);
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                l10n.productAvailableToOrder,
                style: ref.localizedStyle(
                  AgoraTokens.title15.copyWith(color: scheme.onSurface),
                ),
              ),
            ),
            Text(
              on ? l10n.cafeMenuOn : l10n.cafeMenuOff,
              style: ref.localizedStyle(
                AgoraTokens.body125.copyWith(
                  color: on ? scheme.onSurfaceVariant : scheme.error,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Switch(
              value: on,
              onChanged: (bool value) =>
                  setState(() => _availableChoice = value),
            ),
          ],
        ),
      ),
    );
  }

  /// The store's own groups, as a required dropdown (CTO, 2026-12-01) with
  /// "Name your groups" under it. Nothing is picked for the owner: a product
  /// filed under nothing shows the hint and Save asks for a group. (The old
  /// dropdown defaulted a null selection to the first group silently.)
  Widget _buildGroupChooser(AppLocalizations l10n) {
    final storeAsync = ref.watch(selectedStoreStream(widget.product.storeId));
    final selected = (_selectedGroup ?? '').trim();
    final colorScheme = Theme.of(context).colorScheme;

    // `/ProductType` refreshes `getStoreProductCategories` on save, not this
    // editor's `selectedStoreStream`, so re-read it on the way back.
    final Widget nameGroups = Align(
      alignment: AlignmentDirectional.centerStart,
      child: MerchantPanelAction(
        label: l10n.productCategoryAction,
        icon: Icons.sell_outlined,
        onPressed: () async {
          await context.push('/ProductType');
          if (!mounted) return;
          ref.invalidate(selectedStoreStream(widget.product.storeId));
          // This product's group may have been renamed, or deleted and the
          // product moved: show where it is now, unless the owner had already
          // picked another group that still exists.
          try {
            final store = await ref
                .read(selectedStoreStream(widget.product.storeId).future);
            final groups = store?.productGroups ?? const <String>[];
            if (!mounted || groups.contains(_selectedGroup)) return;
            final row = await ref
                .read(productRepositoryProvider)
                .getProductById(widget.product.id);
            if (mounted && row != null) {
              setState(() => _selectedGroup = row.category);
            }
          } catch (_) {
            // Saving is still safe: the server keeps a product in its group
            // when the name sent matches none.
          }
        },
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        storeAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: AgoraTokens.s14),
            child: LinearProgressIndicator(minHeight: AgoraTokens.bar4),
          ),
          error: (Object e, StackTrace s) => Wrap(
            spacing: AgoraTokens.s10,
            runSpacing: AgoraTokens.s10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              MerchantNote(
                text: l10n.errorLoadingCategories,
                color: Theme.of(context).colorScheme.error,
              ),
              MerchantPanelAction(
                label: l10n.retry,
                icon: Icons.refresh_rounded,
                onPressed: () => ref.invalidate(
                  selectedStoreStream(widget.product.storeId),
                ),
              ),
            ],
          ),
          data: (store) {
            final groups = <String>[...?store?.productGroups];
            if (selected.isNotEmpty && !groups.contains(selected)) {
              groups.add(selected);
            }

            if (groups.isEmpty) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  MerchantFieldHeading(label: l10n.productCategoryLabel),
                  const SizedBox(height: kMerchantControlGap),
                  MerchantNote(
                    text: l10n.productCategoryNone,
                    color: _submitted ? colorScheme.error : null,
                  ),
                  const SizedBox(height: kMerchantControlGap),
                  nameGroups,
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                MerchantDropdownField(
                  label: l10n.productCategoryLabel,
                  hint: l10n.productCategoryMissing,
                  value: selected.isEmpty ? null : selected,
                  options: <MerchantDropdownOption>[
                    for (final String group in groups.toSet())
                      MerchantDropdownOption(
                        group,
                        localizedCategoryTitle(l10n, group),
                      ),
                  ],
                  onChanged: (String? group) {
                    if (group == null) return;
                    setState(() => _selectedGroup = group);
                  },
                  errorText: _submitted && selected.isEmpty
                      ? l10n.productCategoryMissing
                      : null,
                ),
                const SizedBox(height: kMerchantControlGap),
                nameGroups,
              ],
            );
          },
        ),
      ],
    );
  }

  /// Fulfilment, which decides whether this product travels to an address or
  /// is collected in person. It is the store's (CTO, 2026-12-01), so it is
  /// asked only when the owner's store genuinely does both
  /// (`storeCategoriesSpanBothTypes`), or when this row's word disagrees with
  /// the store's (`productTypeWordForStore`), so a mis-filed row can be put
  /// right. Otherwise nothing is drawn and the save writes the row's own word
  /// back unchanged: re-deriving it would silently retype existing rows and
  /// move items in or out of the café menu.
  List<Widget> _buildFulfilmentChooser(AppLocalizations l10n) {
    final store = ref.watch(dashboardStoreProvider).valueOrNull;
    if (store == null) return const <Widget>[];
    final storeWord = productTypeWordForStore(
      storedType: store.productType,
      categories: store.categories,
    );
    final rowWord = widget.product.productType.trim().toUpperCase();
    if (!storeCategoriesSpanBothTypes(store.categories) &&
        rowWord == storeWord) {
      return const <Widget>[];
    }
    final isDelivery = _selectedProductType == 'DELIVERY';

    return <Widget>[
      const SizedBox(height: AgoraTokens.s16),
      Wrap(
        spacing: AgoraTokens.s10,
        runSpacing: AgoraTokens.s10,
        children: <Widget>[
          MerchantChoiceChip(
            label: l10n.productFulfilmentDelivery,
            icon: Icons.local_shipping_rounded,
            isSelected: isDelivery,
            onTap: () => setState(() => _selectedProductType = 'DELIVERY'),
          ),
          MerchantChoiceChip(
            label: l10n.productFulfilmentInStore,
            icon: Icons.storefront_rounded,
            isSelected: !isDelivery,
            onTap: () => setState(() => _selectedProductType = 'IN_STORE'),
          ),
        ],
      ),
    ];
  }

  /// The photo on file (or the one just chosen) drawn large, and the
  /// uploader's "Change photo" / "Add photo" button under it. A stored photo
  /// cannot be removed here: `toInsertMap` skips an empty `photo_url`, so the
  /// clear would never reach the row (known issue 6).
  Widget _buildPhotoField(AppLocalizations l10n) {
    return MerchantPhotoField(
      label: l10n.productPhotoLabel,
      pickedPath: _cachedMediaPath,
      storedUrl: widget.product.photoUrl,
      uploader: MediaUploader(
        storageFolder: 'product-images',
        pickLabel: (widget.product.photoUrl ?? '').trim().isEmpty
            ? l10n.storeSetupPhotoAdd
            : l10n.storeSetupPhotoChange,
        changeLabel: l10n.storeSetupPhotoChange,
        selectedLabel: l10n.storeSetupPhotoSelected,
        removeTooltip: l10n.storeSetupPhotoRemove,
        onMediaSelected: (String p, String f, bool v) {
          setState(() {
            _cachedMediaPath = p;
            _cachedFileName = f;
          });
        },
        // Without this the editor kept a path to a cache entry the picker had
        // already cleared, and the save would try to upload it.
        onCleared: () {
          setState(() {
            _cachedMediaPath = null;
            _cachedFileName = null;
          });
        },
        onUploadSuccess: (String url) {
          AppLogger.debug('Media uploaded: $url');
        },
      ),
    );
  }

  /// Delete, quiet and last: a text action, not a second filled button. The
  /// same confirm and `deleteProduct` as the manager card's delete; on
  /// success the editor closes (the grid refreshes through realtime).
  Widget _buildDeleteAction(AppLocalizations l10n) {
    final colorScheme = Theme.of(context).colorScheme;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        onPressed: _isSaving
            ? null
            : () async {
                final deleted = await _confirmAndDeleteProduct(
                  context,
                  ref,
                  widget.product,
                  l10n,
                );
                if (deleted && mounted) widget.onBack();
              },
        style: TextButton.styleFrom(
          foregroundColor: colorScheme.error,
          minimumSize: const Size(kMerchantTapMin, kMerchantTapMin),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AgoraTokens.s10,
          ),
        ),
        icon: const Icon(Icons.delete_outline_rounded, size: AgoraTokens.icon19),
        label: Text(
          l10n.productDeleteAction,
          style: ref.localizedStyle(kMerchantControlStyle),
        ),
      ),
    );
  }

  Widget _buildFooter(AppLocalizations l10n) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (_isSaving) ...<Widget>[
          MerchantProgressLine(progress: _uploadProgress, status: _stepStatus),
          const SizedBox(height: AgoraTokens.s14),
        ],
        MerchantPrimaryButton(
          label: l10n.save,
          isBusy: _isSaving,
          onPressed: () => _handleSave(context, ref, l10n),
        ),
      ],
    );
  }

  /// The shipped save sequence, with validation in front of it and stock
  /// written to both columns.
  Future<void> _handleSave(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    if (_isSaving) return;

    if (!_submitted && mounted) setState(() => _submitted = true);
    if (!_isValid) {
      SnackBarHelper.error(context, l10n.fillFields);
      return;
    }

    final price = _parsedPrice!;
    final stock = _parsedStock!;

    setState(() {
      _isSaving = true;
      _uploadProgress = 0.0;
      _stepStatus = _cachedMediaPath == null
          ? l10n.productSavingRecord
          : l10n.productSavingUpload;
    });

    try {
      String? photoUrl = widget.product.photoUrl;

      // Upload new media if selected
      if (_cachedMediaPath != null && _cachedFileName != null) {
        try {
          // Under the store this product is saved against (its own
          // `store_id`, which `copyWith` below keeps), as
          // `<storeId>/<uuid>_<fileName>`: the storage rules tie the file to
          // that store (20260917_scope_store_folders.sql). A new name on every
          // upload, never upserted: only the original uploader may replace
          // an object.
          final storeId = widget.product.storeId.trim();
          if (storeId.isEmpty) {
            throw StateError('Product ${widget.product.id} has no store id');
          }
          final safeName = _cachedFileName!.replaceAll('/', '_');
          photoUrl = await MediaUploaderHelper.uploadToSupabaseStorage(
            localPath: _cachedMediaPath!,
            fileName: _cachedFileName!,
            objectPath: '$storeId/${const Uuid().v4()}_$safeName',
            bucketName: 'product-images',
            onProgress: (progress) {
              if (mounted) {
                setState(() {
                  _uploadProgress = progress / 100;
                });
              }
            },
          );
        } catch (e) {
          AppLogger.error('Media upload failed in EditProduct: $e');
          if (context.mounted) {
            SnackBarHelper.error(context, l10n.productMediaUploadFailed);
          }
          if (mounted) setState(() => _isSaving = false);
          return;
        }
        if (mounted) setState(() => _stepStatus = l10n.productSavingRecord);
      }

      final updatedProduct = widget.product.copyWith(
        name: _name.text,
        description: _description.text,
        price: price,
        // One number, two columns — see the file header.
        quantity: stock,
        stockCount: stock,
        isAvailable: _availableAfterSave(stock),
        // Offers were dropped from the forms (CTO, 2026-11-30); saving
        // clears one left on the row, so no badge outlives its control.
        hasOffer: false,
        offerText: '',
        category: _selectedGroup ?? widget.product.category,
        productType: _selectedProductType,
        photoUrl: photoUrl,
        updatedAt: DateTime.now(),
      );

      // LOST UPDATE GUARD (2026-11-30, before `20261130_orders_reduce_stock.sql`,
      // where orders decrement stock). `toInsertMap` always carries
      // `quantity` / `stock_count` / `is_available`, so a price-only save
      // wrote back the stock loaded when this editor opened and undid every
      // order placed meanwhile (and an Off the café trigger set at stock 0).
      // The row is written here instead of through
      // `ProductRepository.updateProduct` (storefront's, which sends the whole
      // map), with the same table, filter and `updated_at`:
      //   * stock unchanged -> neither stock column is sent; changed -> both,
      //     from the one field (the stock rule is unchanged);
      //   * `is_available` only when this save changes it (`_availableAfterSave`).
      final updates = updatedProduct.toInsertMap()
        ..['updated_at'] = DateTime.now().toIso8601String();
      if (stock == productEffectiveStock(widget.product)) {
        updates
          ..remove('quantity')
          ..remove('stock_count');
      }
      if (updatedProduct.isAvailable == widget.product.isAvailable) {
        updates.remove('is_available');
      }
      if (widget.product.id.isEmpty) {
        throw StateError('Product has no id');
      }
      await SupabaseDBService().update(
        table: 'products',
        data: updates,
        filters: <String, dynamic>{'id': widget.product.id},
        returnData: false,
      );
      if (context.mounted) {
        SnackBarHelper.success(context, l10n.productChangesSaved);
        widget.onBack();
      }
    } catch (e) {
      if (context.mounted) {
        SnackBarHelper.error(context, l10n.productSaveFailed);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _stepStatus = '';
        });
      }
    }
  }
}
