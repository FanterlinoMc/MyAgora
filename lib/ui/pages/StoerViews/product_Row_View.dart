import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/Widgets/button.dart';
import 'package:clowdstores/Widgets/card.dart';
import 'package:clowdstores/helpers/change_notifiiers.dart';
import 'package:clowdstores/helpers/streams_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ProductRowView extends StatefulWidget {
  Function()? onRefresh;
  final bool? actionType;
  final String? productProfile;
  ProductRowView({
    this.actionType,
    super.key,
    this.productProfile,
    this.onRefresh,
  });

  @override
  State<ProductRowView> createState() => _ProductRowViewState();
}

class _ProductRowViewState extends State<ProductRowView>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;
  int _currentTabIndex = 0;
  List<String> _productTypes = ["Type 1", "Type 2", "Type 3"];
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
      final product = ref.watch(productRowView);
      final router = ref.read(cacheState);

      return product.when(
        data: (QuerySnapshot val) {
          if (val.docs.isEmpty) {
            return Center(
              child: CloudButton(
                name: "add Product",
                isPrimary: true,
                onPressed: () => context.push("/ProductType"),
              ),
            );
          }

          _storeId = val.docs[0]["storeId"];
          _productTypes = [
            val.docs[0]["productType0"] ?? "Type 1",
            val.docs[0]["productType1"] ?? "Type 2",
            val.docs[0]["productType2"] ?? "Type 3",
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
                labelColor: Theme.of(context).primaryColor,
                unselectedLabelColor: Colors.grey,
                indicatorColor: Theme.of(context).primaryColor,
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
        loading: () => const Center(child: SizedBox()),
        error: (val, stack) => const Center(child: Text("Erorr")),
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
    final isSmall = MediaQuery.of(context).size.width <= 350;
    return products.when(
      data: (QuerySnapshot value) {
        final filtered = value.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          return data['productType'] == productType;
        }).toList();
        if (filtered.isEmpty) {
          return const Center(child: CircularProgressIndicator.adaptive());
        }
        return GridView.builder(
          padding: EdgeInsets.all(isSmall ? 6.0 : 16.0),
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: isSmall ? 180.0 : 300.0,
            mainAxisSpacing: isSmall ? 2.0 : 8.0,
            crossAxisSpacing: isSmall ? 2.0 : 8.0,
            childAspectRatio: isSmall ? 0.55 : 0.65,
          ),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final doc = filtered[index];
            final data = doc.data() as Map<String, dynamic>;
            return CloudCard(
              width: double.infinity,
              height: isSmall ? 180 : 250,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  final router = ref.read(cacheState.notifier);
                  router.chanageCollectionName(data["storeId"]);
                  router.chanageDocId(data["productId"]);
                  router.routeSates();
                  ref.invalidate(getProductDetail);
                  context.push('/DetaliPage');
                },
                child: Padding(
                  padding: EdgeInsets.all(isSmall ? 6.0 : 12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 3,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: data['photoUrl'] != null
                              ? Image.network(
                                  data['photoUrl'],
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                )
                              : Container(
                                  color: Colors.grey[200],
                                  child: const Icon(Icons.image,
                                      size: 48, color: Colors.grey),
                                ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data['name'] ?? 'No Name',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              data['description'] ?? '',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: Colors.grey[700]),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              data['price'] != null
                                  ? '${data['price']} EGP'
                                  : '',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelLarge
                                  ?.copyWith(
                                      color: Theme.of(context).primaryColor,
                                      fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(child: Text('Error: $error')),
    );
  }
}
