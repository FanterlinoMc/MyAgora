import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../Widgets/button.dart';
import '../../../Widgets/card.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Models/product.dart';
import '../../../Models/store.dart';
import '../../../Widgets/state_builders.dart';
import '../../../Widgets/empty_states.dart';
import '../../../core/utils/product_category_display.dart';
import '../../../helpers/error_mapper.dart';
import '../../../helpers/localization_helper.dart';

// ResponsiveCardGrid and ResponsiveCard widgets
class ResponsiveCardGrid extends StatelessWidget {
  final List<Widget> cards;
  final double cardSpacing;

  const ResponsiveCardGrid({
    super.key,
    required this.cards,
    this.cardSpacing = 16,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: EdgeInsets.all(cardSpacing),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220.0,
        mainAxisSpacing: 16.0,
        crossAxisSpacing: 16.0,
        childAspectRatio: 0.72,
      ),
      itemCount: cards.length,
      itemBuilder: (context, index) => cards[index],
    );
  }
}

// ResponsiveCard removed in favor of direct CloudCard usage

class ProductRow extends ConsumerStatefulWidget {
  final Function()? onRefresh;
  final bool? actionType;
  final String? productProfile;
  final StoreModel? storeData;
  const ProductRow({
    this.actionType,
    super.key,
    this.productProfile,
    this.onRefresh,
    this.storeData,
  });

  @override
  ConsumerState<ProductRow> createState() => _ProductRowState();
}

class _ProductRowState extends ConsumerState<ProductRow>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;
  int _currentTabIndex = 0;
  List<String> _productTypes = [];
  String? _storeId;

  void _updateTabController(int tabCount) {
    if (tabCount == 0) return;
    if (_tabController == null || _tabController!.length != tabCount) {
      _tabController?.dispose();
      final controller = TabController(length: tabCount, vsync: this);
      controller.addListener(() {
        if (controller.indexIsChanging) return;
        final router = ref.read(cacheState);
        if (_storeId != null && controller.index < _productTypes.length) {
          router.chanageRouterId(_storeId);
          router.chanagesubRouterId(_productTypes[controller.index]);
          router.routeSates();
        }
        setState(() {
          _currentTabIndex = controller.index;
        });
      });
      _tabController = controller;
    }
  }

  @override
  void initState() {
    super.initState();
    // Initialize product types from store data if available
    _initProductTypes();
  }

  void _initProductTypes() {
    if (widget.storeData != null) {
      final types = buildStoreProductTabLabels(
        store: widget.storeData,
        products: const <ProductModel>[],
      );

      if (types.isNotEmpty) {
        _productTypes = types;
        _updateTabController(_productTypes.length);
      }
    }
  }

  @override
  void didUpdateWidget(ProductRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.storeData != oldWidget.storeData) {
      _initProductTypes();
    }
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final product = ref.watch(productRow);
    final router = ref.read(cacheState);

    return AsyncValueBuilder<List<ProductModel>>(
      value: product,
      data: (val) {
        // If product types weren't provided or are empty, try to extract from products
        if (_productTypes.isEmpty && val.isNotEmpty) {
          _storeId = val[0].storeId;
          final extractedTypes = buildStoreProductTabLabels(
            store: widget.storeData,
            products: val,
          );

          if (extractedTypes.isNotEmpty) {
            _productTypes = extractedTypes;
            _updateTabController(_productTypes.length);
          }
        }

        if (_storeId == null && val.isNotEmpty) {
          _storeId = val[0].storeId;
        } else if (_storeId == null && widget.storeData != null) {
          final storeData = widget.storeData!;
          _storeId = storeData.id.isEmpty ? storeData.ownerId : storeData.id;
        }


        // If we still have no product types, we can't show tabs
        if (_productTypes.isEmpty) {
          return Center(
            child: ListView(
              //  mainAxisAlignment: MainAxisAlignment.center,
              children: [
                EmptyStates.noProducts(
                    context, false), // Disable default button
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.all(15.0),
                  child: CloudButton(
                    name: ref.l((localizations) =>
                        localizations.selectProductCategory ??
                        'Add Product Category'),
                    isPrimary: true,
                    onPressed: () => context.push('/ProductType'),
                  ),
                ),
              ],
            ),
          );
        }

        _updateTabController(_productTypes.length);

        // State updates are now handled by the TabController listener

        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: theme.colorScheme.outline.withOpacity(0.14),
                  ),
                ),
              ),
              child: TabBar(
                controller: _tabController,
                isScrollable: _productTypes.length > 4,
                labelPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                tabs: [
                  for (final type in _productTypes)
                    Tab(
                      height: 46,
                      child: Text(
                        type,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                labelColor: theme.colorScheme.primary,
                unselectedLabelColor:
                    theme.colorScheme.onSurface.withOpacity(0.6),
                indicatorColor: theme.colorScheme.primary,
                indicatorWeight: 3,
                dividerColor: Colors.transparent,
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    for (int i = 0; i < _productTypes.length; i++)
                      _ProductTypeGrid(
                        productType: _productTypes[i],
                        storeId: _storeId ?? '',
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
      error: (error, stack) => ErrorRetryWidget(
        message: ErrorMapper.mapFirebaseException(error),
        onRetry: () => ref.refresh(productRow),
      ),
    );
  }
}

class _ProductTypeGrid extends ConsumerWidget {
  final String productType;
  final String storeId;
  const _ProductTypeGrid({required this.productType, required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref
        .watch(getProductsFamily((storeId: storeId, productType: productType)));
    return AsyncValueBuilder<List<ProductModel>>(
      value: products,
      data: (items) {
        if (items.isEmpty) {
          return EmptyStates.noProducts(context, true);
        }

        return ResponsiveCardGrid(
          cards: List.generate(items.length, (index) {
            final product = items[index];
            return CloudCard(
              onTap: () {
                final router = ref.read(cacheState.notifier);
                router.chanageCollectionName(product.storeId);
                router.chanageDocId(product.id);
                router.routeSates();
                ref.invalidate(getProductDetail);
                if (context.mounted) {
                  context.push('/EditProduct');
                }
              },

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 3,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(12)),
                          child: product.photoUrl != null
                              ? Image.network(
                                  product.photoUrl!,
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceVariant,
                                  child: Icon(Icons.broken_image,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant),
                                ),
                        ),
                        if (product.hasOffer &&
                            (product.offerText?.isNotEmpty ?? false))
                          Positioned(
                            top: 8,
                            left: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.error,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                product.offerText!.toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Content Section
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        product.price.toString(),
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 14,
                                            ),
                                      ),

                                      const SizedBox(width: 2),
                                      Text(
                                        ref.l((l) => l.egp ?? 'EGP'),
                                        style: TextStyle(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .primary,
                                          fontSize: 8,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .primaryContainer,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Icon(
                                Icons.edit_note_rounded,
                                color: Theme.of(context).colorScheme.primary,
                                size: 16,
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
          }),
        );
      },
      error: (error, stack) => ErrorRetryWidget(
        message: ErrorMapper.mapFirebaseException(error),
        // The family this grid watches, not the all-products stream: since
        // 2026-09-15 it reports failures, so this Retry is reachable.
        onRetry: () => ref.invalidate(
          getProductsFamily((storeId: storeId, productType: productType)),
        ),
      ),
    );
  }
}
