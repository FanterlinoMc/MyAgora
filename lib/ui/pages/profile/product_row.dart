import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../Widgets/button.dart';
import '../../../Widgets/card.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/state_builders.dart';
import '../../../Widgets/empty_states.dart';
import '../../../helpers/error_mapper.dart';
import '../../../helpers/localization_helper.dart';

// ResponsiveCardGrid and ResponsiveCard widgets
class ResponsiveCardGrid extends StatelessWidget {
  final List<Widget> cards;
  final double minCardWidth;
  final double cardSpacing;

  const ResponsiveCardGrid({
    super.key,
    required this.cards,
    this.minCardWidth = 220,
    this.cardSpacing = 16,
  });

  int _calculateColumnCount(double width) {
    if (width >= 1200) return 4;
    if (width >= 800) return 3;
    if (width >= 600) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final columns = _calculateColumnCount(size.width);
    return LayoutBuilder(
      builder: (context, constraints) {
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.all(cardSpacing),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent:
                      MediaQuery.of(context).size.width < 400 ? 220 : 220.0,
                  mainAxisSpacing:
                      MediaQuery.of(context).size.width < 400 ? 3.5 : 3.5,
                  crossAxisSpacing:
                      MediaQuery.of(context).size.width < 400 ? 3.5 : 3.5,
                  childAspectRatio:
                      MediaQuery.of(context).size.width < 400 ? 0.70 : 0.70,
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
                    ? Colors.black.withValues(alpha: _hovering ? 0.18 : 0.10)
                    : Colors.grey.withValues(alpha: _hovering ? 0.18 : 0.10),
                blurRadius: _hovering ? 18 : 8,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(
              color: _hovering
                  ? theme.colorScheme.primary.withValues(alpha: 0.18)
                  : Colors.transparent,
              width: 1.5,
            ),
          ),
          transform: transformValue,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              splashColor: theme.colorScheme.primary.withValues(alpha: 0.08),
              highlightColor: Colors.transparent,
              onTap: () {}, // Provide your onTap logic here
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: IntrinsicHeight(
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ProductRow extends ConsumerStatefulWidget {
  final Function()? onRefresh;
  final bool? actionType;
  final String? productProfile;
  const ProductRow({
    this.actionType,
    super.key,
    this.productProfile,
    this.onRefresh,
  });

  @override
  ConsumerState<ProductRow> createState() => _ProductRowState();
}

class _ProductRowState extends ConsumerState<ProductRow>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;
  int _currentTabIndex = 0;
  List<String> _productTypes = ['Type 1', 'Type 2', 'Type 3'];
  String? _storeId;

  void _updateTabController(int tabCount) {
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
    // Do not initialize TabController here. It will be created in build based on product type count.
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Consumer(builder: (context, ref, child) {
      final theme = Theme.of(context);
      final product = ref.watch(productRow);
      final router = ref.read(cacheState);

      return AsyncValueBuilder<QuerySnapshot>(
        value: product,
        data: (val) {
          if (val.docs.isEmpty) {
            return Center(
              child: CloudButton(
                name: ref.l((localizations) =>
                    localizations.addProduct ?? 'Add Product'),
                isPrimary: true,
                onPressed: () => context.push('/ProductType'),
              ),
            );
          }

          _storeId = val.docs[0]['storeId'];
          _productTypes = [
            val.docs[0]['productType0'] ?? 'Type 1',
            val.docs[0]['productType1'] ?? 'Type 2',
            val.docs[0]['productType2'] ?? 'Type 3',
          ]
              .where((e) => e != null && e.toString().isNotEmpty)
              .map((e) => e.toString())
              .toList();

          // Update TabController to match tab count (product types)
          _updateTabController(_productTypes.length);

          // Eagerly set cache and invalidate getProducts for the first tab (only once)
          if (_currentTabIndex == 0 && _productTypes.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              router.chanageRouterId(_storeId);
              router.chanagesubRouterId(_productTypes[0]);
              router.routeSates();
              ref.invalidate(getProducts);
            });
          }

          // Update cache and invalidate provider for the selected tab (if not first tab)
          if (_currentTabIndex > 0 && _currentTabIndex < _productTypes.length) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              router.chanageRouterId(_storeId);
              router.chanagesubRouterId(_productTypes[_currentTabIndex]);
              router.routeSates();
              ref.invalidate(getProducts);
            });
          }

          return Column(
            children: [
              TabBar(
                controller: _tabController!,
                tabs: [
                  for (final type in _productTypes) Tab(text: type),
                ],
                labelColor: theme.colorScheme.onSurface,
                unselectedLabelColor:
                    theme.colorScheme.onSurface.withOpacity(0.6),
                indicatorColor: theme.colorScheme.primary,
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController!,
                  children: [
                    for (int i = 0; i < _productTypes.length; i++)
                      _ProductTypeGrid(
                        productType: _productTypes[i],
                        storeId: _storeId!,
                      ),
                  ],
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
    });
  }
}

class _ProductTypeGrid extends ConsumerWidget {
  final String productType;
  final String storeId;
  const _ProductTypeGrid({required this.productType, required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(getProducts);
    return AsyncValueBuilder<QuerySnapshot>(
      value: products,
      data: (value) {
        final filtered = value.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return data['productType'] == productType;
        }).toList();

        if (filtered.isEmpty) {
          return EmptyStates.noProducts(context);
        }

        return ResponsiveCardGrid(
          cards: List.generate(filtered.length, (index) {
            final doc = filtered[index];
            final data = doc.data() as Map<String, dynamic>;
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
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 10,
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: data['photoUrl'] != null
                                ? Image.network(
                                    data['photoUrl'],
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                    height: 220,
                                  )
                                : Container(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .surfaceVariant,
                                    child: Icon(Icons.image,
                                        size: 48,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant),
                                  ),
                          ),
                          // Offer Badge Overlay
                          if (data['hasOffer'] == true &&
                              (data['offerText']?.toString().isNotEmpty ??
                                  false))
                            Positioned(
                              top: 6,
                              left: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.error,
                                  borderRadius: BorderRadius.circular(8),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.3),
                                      blurRadius: 3,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.local_offer,
                                      color:
                                          Theme.of(context).colorScheme.onError,
                                      size: 10,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      data['offerText']?.toString() ?? '',
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onError,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Text(
                        data['name'] ??
                            ref.l((localizations) =>
                                localizations.noName ?? 'No Name'),
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Text(
                        data['description'] ??
                            ref.l((localizations) =>
                                localizations.noDescription ??
                                'No Description'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.7)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Text(
                        data['price'] != null
                            ? '${data['price']} ${ref.l((localizations) => localizations.egp ?? 'EGP')}'
                            : ref.l((localizations) =>
                                localizations.noPrice ?? 'No Price'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        );
      },
      error: (error, stack) => ErrorRetryWidget(
        message: ErrorMapper.mapFirebaseException(error),
        onRetry: () => ref.refresh(getProducts),
      ),
    );
  }
}
