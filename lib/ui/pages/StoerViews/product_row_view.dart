import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:myagoraz/Widgets/card.dart';
import 'package:myagoraz/core/utils/product_category_display.dart';
import 'package:myagoraz/helpers/localization_helper.dart';
import 'package:myagoraz/helpers/streams_providers.dart';

import '../../../Models/product.dart';
import '../../../Models/store.dart';
import '../../../Widgets/empty_states.dart';
import '../../../Widgets/state_builders.dart';

class ResponsiveCardGrid extends StatelessWidget {
  final List<Widget> cards;
  final double cardSpacing;

  const ResponsiveCardGrid({
    super.key,
    required this.cards,
    this.cardSpacing = 12,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: EdgeInsets.all(cardSpacing),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220.0,
        mainAxisSpacing: 12.0,
        crossAxisSpacing: 12.0,
        childAspectRatio: 0.72,
      ),
      itemCount: cards.length,
      itemBuilder: (context, index) => cards[index],
    );
  }
}

class ProductRowView extends ConsumerStatefulWidget {
  final Function()? onRefresh;
  final bool? actionType;
  final String? productProfile;
  final StoreModel? storeData;

  const ProductRowView({
    this.actionType,
    super.key,
    this.productProfile,
    this.onRefresh,
    this.storeData,
  });

  @override
  ConsumerState<ProductRowView> createState() => _ProductRowViewState();
}

class _ProductRowViewState extends ConsumerState<ProductRowView>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;
  List<_StoreProductTab> _tabs = const <_StoreProductTab>[];

  String get _storeId => widget.storeData?.id ?? '';

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_storeId.isEmpty) {
      return EmptyStates.noProducts(context, false);
    }

    final allProductsAsync =
        ref.watch(getProductsFamily((storeId: _storeId, productType: '')));

    return AsyncValueBuilder<List<ProductModel>>(
      value: allProductsAsync,
      data: (products) {
        final activeProducts =
            products.where((product) => product.isActive).toList();
        final tabs = _buildTabs(activeProducts, widget.storeData);

        if (tabs.isEmpty) {
          return EmptyStates.noProducts(context, false);
        }

        _syncTabController(tabs);

        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color:
                        Theme.of(context).colorScheme.outline.withOpacity(0.16),
                  ),
                ),
              ),
              child: TabBar(
                tabAlignment: TabAlignment.center,
                controller: _tabController,
                isScrollable: products.length > 4,
                labelPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                tabs: [
                  for (final tab in tabs)
                    Tab(
                      height: 46,
                      child: Text(
                        tab.label,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                labelColor: Theme.of(context).colorScheme.primary,
                unselectedLabelColor:
                    Theme.of(context).colorScheme.onSurface.withOpacity(0.72),
                indicatorColor: Theme.of(context).colorScheme.primary,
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
                    for (final tab in tabs)
                      _ProductTypeGrid(
                        products: tab.products,
                        storeId: _storeId,
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
      error: (error, stack) => EmptyStates.noProducts(
        context,
        false,
        onRetry: () => ref.refresh(
          getProductsFamily((storeId: _storeId, productType: '')),
        ),
      ),
    );
  }

  void _syncTabController(List<_StoreProductTab> tabs) {
    final previousIndex = _tabController?.index ?? 0;
    final nextIndex = previousIndex >= tabs.length ? 0 : previousIndex;

    if (_tabController == null || _tabController!.length != tabs.length) {
      _tabController?.dispose();
      _tabController = TabController(
        length: tabs.length,
        vsync: this,
        initialIndex: nextIndex,
      );
      _tabs = tabs;
      return;
    }

    _tabs = tabs;
  }

  List<_StoreProductTab> _buildTabs(
    List<ProductModel> products,
    StoreModel? store,
  ) {
    final normalizedBuckets = <String, List<ProductModel>>{};
    for (final product in products) {
      final label = normalizeProductCategoryLabel(product.category);
      if (!isCustomerFacingProductCategory(label)) {
        continue;
      }

      normalizedBuckets.putIfAbsent(label, () => <ProductModel>[]).add(product);
    }

    final orderedLabels = buildStoreProductTabLabels(
      store: store,
      products: products,
    );

    final tabs = <_StoreProductTab>[];
    for (final label in orderedLabels) {
      tabs.add(
        _StoreProductTab(
          label: label,
          products: List<ProductModel>.from(
            normalizedBuckets[label] ?? const <ProductModel>[],
          ),
        ),
      );
    }

    return tabs;
  }
}

class _ProductTypeGrid extends StatelessWidget {
  final List<ProductModel> products;
  final String storeId;

  const _ProductTypeGrid({
    required this.products,
    required this.storeId,
  });

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) {
      return EmptyStates.noProducts(context, false);
    }

    return ResponsiveCardGrid(
      cards: List.generate(products.length, (index) {
        final product = products[index];
        return _ProductCard(product: product);
      }),
    );
  }
}

class _ProductCard extends ConsumerWidget {
  final ProductModel product;

  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CloudCard(
      onTap: () {
        if (context.mounted) {
          context.push('/product/${product.id}?storeId=${product.storeId}');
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
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(12)),
                  child: product.photoUrl != null &&
                          product.photoUrl!.isNotEmpty
                      ? Image.network(
                          product.photoUrl!,
                          fit: BoxFit.cover,
                        )
                      : Container(
                          color: Theme.of(context).colorScheme.surfaceVariant,
                          child: Icon(
                            Icons.broken_image,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                ),
                if (product.hasOffer &&
                    (product.offerText?.isNotEmpty ?? false))
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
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
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name.isNotEmpty ? product.name : 'Untitled',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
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
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              product.price.toStringAsFixed(2),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            ref.l((l) => l.egp ?? 'EGP'),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Theme.of(context)
                                .colorScheme
                                .primary
                                .withOpacity(0.3),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.open_in_new_rounded,
                        color: Colors.white,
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
  }
}

class _StoreProductTab {
  final String label;
  final List<ProductModel> products;

  const _StoreProductTab({
    required this.label,
    required this.products,
  });
}
