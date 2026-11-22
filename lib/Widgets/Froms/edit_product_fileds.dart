// DIRECTION CONTRACT — the product manager and the product editor. Routed at
// `/EditProduct`, and pushed by the add-product form the moment a product is
// saved.
//
// THERE IS NO SPEC SCREEN FOR EITHER. The specification is 26 screens and none
//   of them is a seller-side catalogue. Both compositions here extend the
//   system through the shared parts in `merchant_form_parts.dart`, so the four
//   tools a store has read as one product.
//
// THE GROUP FILTER WAS COMPARING THE WRONG COLUMN. `_CategoryProductGrid`
//   filtered on `product.productType == category`, where `category` is one of
//   the store's own `productType0..3` words and `product.productType` is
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
// WHAT WAS NOT TOUCHED: the media upload and its progress callback, the
//   `copyWith` → `updateProduct` write, `deleteProduct`, the search debounce,
//   and the back-out of the editor.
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
import 'package:myagoraz/helpers/media_uploader.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/app_logger.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/remote_image_decode.dart';
import '../../helpers/search_text.dart';
import '../../helpers/snackbar_helper.dart';
import '../../helpers/streams_providers.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/language_provider.dart';
import '../../providers/repository_providers.dart';
import '../../ui/pages/explore/category_theme.dart';
import '../../ui/store/products/components/product_detail_data.dart';
import '../design_tokens.dart';
import 'merchant_form_parts.dart';

/// The store's own groups, read off the store row.
///
/// Every `productType*` key except the bare `productType`, which is the
/// DELIVERY / IN_STORE word and is not a group.
List<String> _storeGroupsFrom(Map<String, dynamic> data) {
  return data.keys
      .where((k) => k.startsWith('productType') && k != 'productType')
      .map((k) => data[k]?.toString())
      .where((v) => v != null && v.isNotEmpty)
      .cast<String>()
      .toSet()
      .toList()
    ..sort();
}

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
                _buildHeader(l10n, inset, contentMax, isWide),
                Expanded(
                  child: _CategoryProductGrid(
                    group: _group,
                    searchQuery: _searchQuery,
                    isWide: isWide,
                    inset: inset,
                    contentMax: contentMax,
                    onEdit: (ProductModel product) =>
                        setState(() => _editingProduct = product),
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
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding:
          EdgeInsets.fromLTRB(inset, AgoraTokens.s14, inset, AgoraTokens.s14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: AgoraTokens.hairlineOn(context),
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
                              .localizedStyle(AgoraTokens.footnote115)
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
      height: AgoraTokens.searchFieldMobile,
      child: TextField(
        controller: _searchController,
        onChanged: (String value) {
          _onSearchChanged(value);
          setState(() {});
        },
        cursorColor: AgoraTokens.accentOn(context),
        style: ref
            .localizedStyle(AgoraTokens.body135)
            .copyWith(color: colorScheme.onSurface),
        decoration: InputDecoration(
          hintText: l10n.productManagerSearch,
          hintStyle: ref
              .localizedStyle(AgoraTokens.body135)
              .copyWith(color: colorScheme.onSurfaceVariant),
          // Same reason as the merchant field's suffix: Material's unstated
          // 48×48 minimum for an icon box would force this 42-high search
          // field to 48.
          prefixIconConstraints: const BoxConstraints(
            minWidth: AgoraTokens.minTarget,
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
            minWidth: AgoraTokens.minTarget,
            minHeight: 0,
          ),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: AgoraTokens.minTarget,
                    minHeight: AgoraTokens.minTarget,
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
            borderSide: BorderSide(color: AgoraTokens.hairlineOn(context)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: colorScheme.outline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(
              color: AgoraTokens.accentOn(context),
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
        height: AgoraTokens.minTarget,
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
                onDelete: () => _handleDelete(context, ref, product, l10n),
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

  Future<void> _handleDelete(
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

    if (confirm == true) {
      try {
        final productRepo = ref.read(productRepositoryProvider);
        await productRepo.deleteProduct(product.id);
        if (context.mounted) {
          SnackBarHelper.success(context, l10n.productDeleted);
        }
      } catch (e) {
        if (context.mounted) {
          SnackBarHelper.error(context, l10n.productDeleteFailed);
        }
      }
    }
  }
}

/// One product in the manager's grid, and the editor's live preview.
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
                  ? AgoraTokens.accentOn(context)
                  : AgoraTokens.hairlineOn(context),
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
                      if (product.hasOffer)
                        PositionedDirectional(
                          top: kMerchantControlGap,
                          start: kMerchantControlGap,
                          child: _OfferBadge(
                            text: (product.offerText ?? '').trim().isEmpty
                                ? l10n.productOfferToggle
                                : product.offerText!,
                          ),
                        ),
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
                            color: AgoraTokens.navy.withOpacity(0.55),
                            child: Center(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: <Widget>[
                                  _QuickActionBtn(
                                    icon: Icons.edit_rounded,
                                    color: AgoraTokens.accent,
                                    onTap: widget.onEdit,
                                    tooltip: l10n.edit,
                                  ),
                                  const SizedBox(width: AgoraTokens.s16),
                                  _QuickActionBtn(
                                    icon: Icons.delete_outline_rounded,
                                    color: AgoraTokens.movementDown,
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
                        Row(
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
                                        .copyWith(
                                            color:
                                                AgoraTokens.accentOn(context)),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              l10n.egp,
                              style: AgoraTokens.numerals(AgoraTokens.label115)
                                  .copyWith(
                                      color: colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          soldOut
                              ? l10n.productStockSoldOut
                              : l10n.productStockUnits
                                  .replaceAll('{count}', '$stock'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              ref.localizedStyle(AgoraTokens.label115).copyWith(
                                    color: soldOut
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

/// The offer word on a product's media.
///
/// The redesign's discount badge: `--danger` on `--danger-tint`
/// (`onErrorContainer` on `errorContainer`). It was `Colors.red` with white
/// text behind a blur, which is neither a system colour nor a legible pair.
class _OfferBadge extends ConsumerWidget {
  const _OfferBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AgoraTokens.statusPillPadH,
        vertical: AgoraTokens.statusPillPadV,
      ),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.pill),
      ),
      child: Text(
        ref.eyebrow(text),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ref
            .localizedStyle(AgoraTokens.title115)
            .copyWith(color: colorScheme.onErrorContainer),
      ),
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
              width: AgoraTokens.minTarget,
              height: AgoraTokens.minTarget,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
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
        border: Border.all(color: AgoraTokens.hairlineOn(context)),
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
  final _offerController = TextEditingController();

  final FocusNode _nameFocus = FocusNode();
  final FocusNode _descriptionFocus = FocusNode();
  final FocusNode _priceFocus = FocusNode();
  final FocusNode _stockFocus = FocusNode();

  String? _cachedMediaPath;
  String? _cachedFileName;
  double _uploadProgress = 0.0;
  String _stepStatus = '';
  bool _isSaving = false;
  bool _hasOffer = false;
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
    _hasOffer = p.hasOffer;
    _offerController.text = p.offerText ?? '';
    _selectedGroup = p.category;
    _selectedProductType = p.productType;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _stock.dispose();
    _offerController.dispose();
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

  bool get _isValid =>
      _nameValid && _parsedPrice != null && _parsedStock != null;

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

    return MerchantFormFrame(
      title: l10n.editProduct,
      subtitle: l10n.productEditorSubtitle,
      onBack: widget.onBack,
      footer: _buildFooter(l10n),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MerchantSection(
            title: l10n.productEditorLivePreview,
            showRule: false,
            children: <Widget>[_buildPreview()],
          ),
          MerchantSection(
            title: l10n.productSectionBasics,
            note: l10n.productSectionBasicsNote,
            children: <Widget>[
              MerchantTextField(
                controller: _name,
                focusNode: _nameFocus,
                label: l10n.productName,
                hint: l10n.productNameHint,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _focusNext(_descriptionFocus),
                errorText: errorFor(_nameValid, l10n.productNameRequired),
                onChanged: (_) => setState(() {}),
              ),
              MerchantTextField(
                controller: _description,
                focusNode: _descriptionFocus,
                label: l10n.productDescription,
                hint: l10n.enterDescription,
                maxLines: 4,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _focusNext(_priceFocus),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
          MerchantSection(
            title: l10n.productSectionPricing,
            note: l10n.productSectionPricingNote,
            children: <Widget>[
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
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => FocusScope.of(context).unfocus(),
                  errorText:
                      errorFor(_parsedStock != null, l10n.productStockRequired),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              MerchantNote(text: l10n.productStockNote),
            ],
          ),
          MerchantSection(
            title: l10n.productSectionCategory,
            note: l10n.productSectionCategoryNote,
            children: <Widget>[
              _buildGroupChooser(l10n),
              _buildFulfilmentChooser(l10n),
            ],
          ),
          MerchantSection(
            title: l10n.productSectionMedia,
            note: l10n.productSectionMediaNote,
            children: <Widget>[_buildMediaPanel(l10n)],
          ),
          MerchantSection(
            title: l10n.productSectionOffer,
            note: l10n.productSectionOfferNote,
            children: <Widget>[_buildOfferPanel(l10n)],
          ),
        ],
      ),
    );
  }

  Widget _buildPreview() {
    // Same extent arithmetic as the grid: the card's text block grows with the
    // reader's text scale, and this box is fixed, so it has to grow with it
    // too or the preview clips the thing it exists to show. At 1.0 the content
    // needs about 99 of the 112 on offer.
    final double rawScale = MediaQuery.textScalerOf(context).scale(1.0);
    final double scale = rawScale < 1.0
        ? 1.0
        : rawScale > 1.8
            ? 1.8
            : rawScale;

    // A preview is a picture of the card, not the card. Without the
    // IgnorePointer the tile's tap, its hover border and its Edit/Delete quick
    // actions all looked live and did nothing; ExcludeSemantics stops a screen
    // reader announcing the same dead "button". The two callbacks below are
    // unreachable under the wrapper and are only there because the card
    // requires them.
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: SizedBox(
            width: 220,
            height: AgoraTokens.productMediaMobile + (112 * scale),
            child: PremiumProductCard(
              product: widget.product.copyWith(
                name: _name.text,
                price: double.tryParse(_price.text) ?? widget.product.price,
                quantity: _parsedStock ?? 0,
                stockCount: _parsedStock ?? 0,
                hasOffer: _hasOffer,
                offerText: _offerController.text,
              ),
              onEdit: () {},
              onDelete: () {},
            ),
          ),
        ),
      ),
    );
  }

  /// The store's own groups, as chips. The dropdown this replaced defaulted a
  /// null selection to the first group silently, so opening a product filed
  /// under nothing and pressing Save refiled it without the owner choosing.
  Widget _buildGroupChooser(AppLocalizations l10n) {
    final storeAsync = ref.watch(selectedStoreStream(widget.product.storeId));
    final selected = (_selectedGroup ?? '').trim();

    return storeAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: AgoraTokens.s14),
        child: LinearProgressIndicator(minHeight: AgoraTokens.bar4),
      ),
      error: (Object e, StackTrace s) => MerchantNote(
        text: e.toString(),
        color: Theme.of(context).colorScheme.error,
      ),
      data: (store) {
        final groups = <String>[
          if (store?.productType0.isNotEmpty ?? false) store!.productType0,
          if (store?.productType1.isNotEmpty ?? false) store!.productType1,
          if (store?.productType2.isNotEmpty ?? false) store!.productType2,
          if (store?.productType3.isNotEmpty ?? false) store!.productType3,
        ];
        if (selected.isNotEmpty && !groups.contains(selected)) {
          groups.add(selected);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            MerchantFieldHeading(label: l10n.productCategoryLabel),
            const SizedBox(height: kMerchantControlGap),
            if (groups.isEmpty)
              MerchantNote(text: l10n.productCategoryNone)
            else
              Wrap(
                spacing: AgoraTokens.s10,
                runSpacing: AgoraTokens.s10,
                children: <Widget>[
                  for (final String group in groups.toSet())
                    MerchantChoiceChip(
                      label: localizedCategoryTitle(l10n, group),
                      isSelected: group == selected,
                      onTap: () => setState(() => _selectedGroup = group),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }

  /// Fulfilment, which decides whether this product travels to an address or
  /// is collected in person. It was two hard-coded English dropdown items with
  /// nothing saying what the choice did.
  Widget _buildFulfilmentChooser(AppLocalizations l10n) {
    final isDelivery = _selectedProductType == 'DELIVERY';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        MerchantFieldHeading(label: l10n.productFulfilmentLabel),
        const SizedBox(height: kMerchantControlGap),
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
      ],
    );
  }

  Widget _buildMediaPanel(AppLocalizations l10n) {
    final hasNewMedia = _cachedMediaPath != null;
    final hasStoredPhoto = (widget.product.photoUrl ?? '').isNotEmpty;

    return MerchantPanel(
      borderColor: hasNewMedia ? Theme.of(context).colorScheme.primary : null,
      borderWidth: hasNewMedia ? AgoraTokens.focusRingWidth : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          MerchantPanelHeader(
            icon: hasNewMedia
                ? Icons.check_circle_rounded
                : Icons.add_photo_alternate_outlined,
            title: l10n.productSectionMedia,
            tint: hasNewMedia
                ? AgoraTokens.accentOn(context)
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          if (hasStoredPhoto && !hasNewMedia) ...<Widget>[
            const SizedBox(height: kMerchantControlGap),
            MerchantNote(text: l10n.productEditorMediaOnFile),
          ],
          MediaUploader(
            storageFolder: 'product-images',
            pickLabel: l10n.storeSetupPhotoAdd,
            changeLabel: l10n.storeSetupPhotoChange,
            selectedLabel: l10n.storeSetupPhotoSelected,
            removeTooltip: l10n.storeSetupPhotoRemove,
            // `updateUpload` was passed here and `MediaUploader` never reads
            // it; dropping it changes nothing and removes a dead argument.
            onMediaSelected: (String p, String f, bool v) {
              setState(() {
                _cachedMediaPath = p;
                _cachedFileName = f;
              });
            },
            // Without this the editor kept a path to a cache entry the picker
            // had already cleared, and the save would try to upload it.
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
        ],
      ),
    );
  }

  Widget _buildOfferPanel(AppLocalizations l10n) {
    final colorScheme = Theme.of(context).colorScheme;

    return MerchantPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      l10n.productOfferToggle,
                      style: ref
                          .localizedStyle(AgoraTokens.title15)
                          .copyWith(color: colorScheme.onSurface),
                    ),
                    const SizedBox(height: 4),
                    MerchantNote(text: l10n.productOfferToggleNote),
                  ],
                ),
              ),
              const SizedBox(width: kMerchantControlGap),
              Switch(
                value: _hasOffer,
                thumbColor: WidgetStateProperty.resolveWith(
                  (Set<WidgetState> states) =>
                      states.contains(WidgetState.selected)
                          ? colorScheme.onPrimary
                          : colorScheme.onSurfaceVariant,
                ),
                trackColor: WidgetStateProperty.resolveWith(
                  (Set<WidgetState> states) =>
                      states.contains(WidgetState.selected)
                          ? colorScheme.primary
                          : colorScheme.surfaceContainer,
                ),
                trackOutlineColor: WidgetStateProperty.resolveWith(
                  (Set<WidgetState> states) =>
                      states.contains(WidgetState.selected)
                          ? colorScheme.primary
                          : colorScheme.outline,
                ),
                onChanged: (bool v) => setState(() => _hasOffer = v),
              ),
            ],
          ),
          if (_hasOffer) ...<Widget>[
            const SizedBox(height: AgoraTokens.s14),
            MerchantTextField(
              controller: _offerController,
              label: l10n.productOfferTextLabel,
              hint: l10n.productOfferTextHint,
              onChanged: (_) => setState(() {}),
            ),
          ],
        ],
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
          label: l10n.saveUpdates,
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

      // Update product using Supabase repository
      final productRepo = ref.read(productRepositoryProvider);
      final updatedProduct = widget.product.copyWith(
        name: _name.text,
        description: _description.text,
        price: price,
        // One number, two columns — see the file header.
        quantity: stock,
        stockCount: stock,
        hasOffer: _hasOffer,
        offerText: _offerController.text,
        category: _selectedGroup ?? widget.product.category,
        productType: _selectedProductType,
        photoUrl: photoUrl,
        updatedAt: DateTime.now(),
      );

      await productRepo.updateProduct(updatedProduct);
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
