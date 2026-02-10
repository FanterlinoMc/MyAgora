import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:Myagoraz/Widgets/card.dart';
import 'package:Myagoraz/helpers/change_notifiiers.dart';
import 'package:Myagoraz/helpers/localization_helper.dart';
import 'package:Myagoraz/helpers/streams_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'dart:ui';
import '../../../helpers/error_mapper.dart';
import '../../../Widgets/state_builders.dart';
import '../../../Widgets/empty_states.dart';

// ResponsiveCardGrid and ResponsiveCard widgets
class ResponsiveCardGrid extends StatelessWidget {
  final List<Widget> cards;
  final double minCardWidth;
  final double cardSpacing;

  const ResponsiveCardGrid({
    super.key,
    required this.cards,
    this.minCardWidth = 220,
    this.cardSpacing = 12,
  });

  int _calculateColumnCount(double width) {
    if (width >= 1200) return 4;
    if (width >= 800) return 3;
    if (width >= 600) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final columns = _calculateColumnCount(MediaQuery.of(context).size.width);
    return LayoutBuilder(
      builder: (context, constraints) {
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.all(cardSpacing),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 220.0,
                  mainAxisSpacing: 8.0,
                  crossAxisSpacing: 8.0,
                  childAspectRatio: 0.63,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => CloudCard(
                    child: cards[index],
                  ),
                  childCount: cards.length,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class ResponsiveCard extends StatefulWidget {
  final Widget child;
  const ResponsiveCard({super.key, required this.child});

  @override
  State<ResponsiveCard> createState() => _ResponsiveCardState();
}

class _ResponsiveCardState extends State<ResponsiveCard> {
  bool _hovering = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    Matrix4 transformValue;
    if (_pressed) {
      transformValue = Matrix4.identity()..scale(0.98);
    } else if (_hovering) {
      transformValue = Matrix4.identity()..scale(1.02);
    } else {
      transformValue = Matrix4.identity();
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: isDark
                    ? theme.colorScheme.onSurface.withOpacity(0.10)
                    : theme.colorScheme.onSurface.withOpacity(0.10),
                blurRadius: _hovering ? 18 : 8,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(
              color: _hovering
                  ? theme.colorScheme.primary.withOpacity(0.18)
                  : theme.colorScheme.onSurface.withOpacity(0.10),
              width: 1.5,
            ),
          ),
          transform: transformValue,
          child: Material(
            color: Theme.of(context).colorScheme.surface.withOpacity(0.0),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              splashColor: theme.colorScheme.primary.withOpacity(0.08),
              highlightColor:
                  Theme.of(context).colorScheme.surface.withOpacity(0.0),
              onTap: () {}, // Provide your onTap logic here
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                // Removed IntrinsicHeight to prevent layout errors with Expanded children
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ProductRowView extends StatefulWidget {
  final Function()? onRefresh;
  final bool? actionType;
  final String? productProfile;
  final Map<String, dynamic>? storeData;
  const ProductRowView({
    this.actionType,
    super.key,
    this.productProfile,
    this.onRefresh,
    this.storeData,
  });

  @override
  State<ProductRowView> createState() => _ProductRowViewState();
}

class _ProductRowViewState extends State<ProductRowView>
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
    _initProductTypes();
  }

  void _initProductTypes() {
    if (widget.storeData != null) {
      final data = widget.storeData!;
      // Dynamically extract all productTypeN fields (excluding the 'productType' service mode field)
      final types = data.keys
          .where((k) => k.startsWith('productType') && k != 'productType')
          .map((k) => data[k]?.toString())
          .where((v) => v != null && v.isNotEmpty)
          .cast<String>()
          .toSet()
          .toList()
        ..sort();

      if (types.isNotEmpty) {
        _productTypes = types;
        _updateTabController(_productTypes.length);
      }
    }
  }

  @override
  void didUpdateWidget(ProductRowView oldWidget) {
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
    return Consumer(builder: (context, ref, child) {
      final productState = ref.watch(productRowView);
      final router = ref.read(cacheState);

      return AsyncValueBuilder<
          List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
        value: productState,
        data: (val) {
          // If product types weren't provided or are empty, try to extract from products
          if (_productTypes.isEmpty && val.isNotEmpty) {
            _storeId = val[0]['storeId'];
            final extractedTypes = val
                .map((doc) => doc['productType']?.toString())
                .where((e) => e != null && e.isNotEmpty)
                .toSet()
                .cast<String>()
                .toList()
              ..sort();

            if (extractedTypes.isNotEmpty) {
              _productTypes = extractedTypes;
              _updateTabController(_productTypes.length);
            }
          }

          if (_storeId == null && val.isNotEmpty) {
            _storeId = val[0]['storeId'];
          } else if (_storeId == null && widget.storeData != null) {
            _storeId =
                widget.storeData!['storeId'] ?? widget.storeData!['userId'];
          }

          // If we still have no product types, we can't show tabs
          if (_productTypes.isEmpty) {
            return EmptyStates.noProducts(context, false);
          }

          _updateTabController(_productTypes.length);

          // Update cache and invalidate providers for the selected tab
          if (_productTypes.isNotEmpty && _storeId != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              if (_currentTabIndex < _productTypes.length) {
                router.chanageRouterId(_storeId);
                router.chanagesubRouterId(_productTypes[_currentTabIndex]);
                router.routeSates();
                ref.invalidate(getProducts);
              }
            });
          }

          return Column(
            children: [
              TabBar(
                controller: _tabController,
                isScrollable: _productTypes.length > 3,
                tabs: [
                  for (final type in _productTypes) Tab(text: type),
                ],
                labelColor: Theme.of(context).colorScheme.primary,
                unselectedLabelColor: Theme.of(context).colorScheme.onSurface,
                indicatorColor: Theme.of(context).colorScheme.primary,
                indicatorWeight: 3,
              ),
              Expanded(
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
            ],
          );
        },
        error: (err, stack) => EmptyStates.noProducts(
          context,
          false,
          onRetry: () => ref.refresh(productRowView),
        ),
      );
    });
  }
}

class _ProductTypeGrid extends ConsumerWidget {
  final String productType;
  final String storeId;
  const _ProductTypeGrid({required this.productType, required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsState = ref.watch(getProducts);

    return AsyncValueBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
      value: productsState,
      data: (docs) {
        final filtered = docs.where((doc) {
          final data = doc.data();
          return data['productType'].toString() == productType;
        }).toList();

        if (filtered.isEmpty) {
          return EmptyStates.noProducts(context, false);
        }

        return ResponsiveCardGrid(
          cards: List.generate(filtered.length, (index) {
            final doc = filtered[index];
            final data = doc.data();
            final theme = Theme.of(context);

            return InkWell(
              onTap: () {
                final router = ref.read(cacheState.notifier);
                router.chanageCollectionName(data['storeId']);
                router.chanageDocId(data['productId']);
                router.routeSates();
                ref.invalidate(getProductDetail);
                if (context.mounted) {
                  context.push('/DetaliPage');
                }
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Image Section with premium badges
                  Expanded(
                    flex: 5,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(16)),
                          child: data['photoUrl'] != null
                              ? Image.network(
                                  data['photoUrl'],
                                  fit: BoxFit.cover,
                                )
                              : Container(
                                  color: theme.colorScheme.surfaceVariant,
                                  child: Icon(Icons.broken_image,
                                      color:
                                          theme.colorScheme.onSurfaceVariant),
                                ),
                        ),
                        // Premium Offer Badge with Blur Effect
                        if (data['hasOffer'] == true &&
                            (data['offerText']?.toString().isNotEmpty ?? false))
                          Positioned(
                            top: 8,
                            left: 8,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: BackdropFilter(
                                filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.error
                                        .withOpacity(0.85),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.2),
                                      width: 0.5,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.local_offer_rounded,
                                        color: Colors.white,
                                        size: 10,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        data['offerText']
                                                ?.toString()
                                                .toUpperCase() ??
                                            '',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.5,
                                        ),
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

                  // Enhanced Content Section
                  Expanded(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            data['name'] ?? 'Untitled Product',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: theme.colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Spacer(),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    ref.l((l) => l.price ?? 'Price'),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: theme.colorScheme.onSurface
                                          .withOpacity(0.5),
                                    ),
                                  ),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(
                                        data['price']?.toString() ?? '0',
                                        style: theme.textTheme.titleLarge
                                            ?.copyWith(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 18,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      Text(
                                        ref.l((l) => l.egp ?? 'EGP'),
                                        style: TextStyle(
                                          color: theme.colorScheme.primary,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),

                              // Quick Add Button
                              Container(
                                height: 36,
                                width: 36,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      color: theme.colorScheme.primary
                                          .withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.add_rounded,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        );
      },
      error: (error, stack) => EmptyStates.noProducts(
        context,
        false,
        onRetry: () => ref.refresh(getProducts),
      ),
    );
  }
}
