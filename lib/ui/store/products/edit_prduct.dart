import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/Widgets/text-styles.dart';
import 'package:clowdstores/ui/pages/profile/product_row.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/card.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/responsive.dart';
import '../../../helpers/streams_providers.dart';

class EditProduct extends ConsumerStatefulWidget {
  const EditProduct({super.key});

  @override
  ConsumerState<EditProduct> createState() => _EditProductState();
}

class _EditProductState extends ConsumerState<EditProduct> {
  String? selectedType;
  List<String> productTypes = [];
  bool loadingTypes = true;

  @override
  void initState() {
    super.initState();
    _fetchProductTypes();
  }

  Future<void> _fetchProductTypes() async {
    // Fetch all product types for the current store
    final snapshot =
        await FirebaseFirestore.instance.collection('product').get();
    final types = <String>{};
    for (var doc in snapshot.docs) {
      final type = doc['productType0'];
      if (type != null && type.toString().isNotEmpty) {
        types.add(type.toString());
      }
    }
    setState(() {
      productTypes = types.toList();
      loadingTypes = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(getProducts);
    final router = ref.read(cacheState.notifier);
    final isSmall = MediaQuery.of(context).size.width <= 350;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Products'),
        leading: const SizedBox.shrink(),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () {
              context.push(
                '/AddProduct',
              );
            },
            icon: const Icon(Icons.add),
            iconSize: 30,
            color: primaryColor,
          ),
        ],
      ),
      body: Column(
        children: [
          ProductRow(
            actionType: true,
            onRefresh: () => ref.refresh(getProducts),
          ),
          Expanded(
            child: products.when(
              data: (QuerySnapshot value) {
                if (value.docs.isEmpty) {
                  return const Center(child: Text('No products found'));
                }
                return GridView.builder(
                  padding: ResponsiveHelper.responsivePadding(context,
                      small: 6, large: 16),
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: isSmall ? 180.0 : 300.0,
                    mainAxisSpacing: isSmall ? 2.0 : 5.0,
                    crossAxisSpacing: isSmall ? 2.0 : 5.0,
                    childAspectRatio: isSmall ? 0.50 : 0.60,
                  ),
                  itemCount: value.docs.length,
                  itemBuilder: (context, index) {
                    final doc = value.docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    return CloudCard(
                      width:
                          ResponsiveHelper.responsiveValue(context, 120, 175),
                      height:
                          ResponsiveHelper.responsiveValue(context, 180, 250),
                      child: Padding(
                        padding: EdgeInsets.all(isSmall ? 6.0 : 12.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(isSmall ? 8 : 12)),
                              child: Hero(
                                tag: data['photoUrl'],
                                child: ExtendedImage.network(
                                  data['photoUrl'],
                                  fit: BoxFit.cover,
                                  cache: true,
                                  height: ResponsiveHelper.responsiveValue(
                                      context, 90, 180),
                                  width: ResponsiveHelper.responsiveValue(
                                      context, 120, 175),
                                ),
                              ),
                            ),
                            SizedBox(height: isSmall ? 4 : 8),
                            Text(
                              data['name'] ?? 'No Name',
                              style: bodyMedium.copyWith(
                                  fontSize: ResponsiveHelper.fontSize(
                                      context, 12, 14)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            SizedBox(height: isSmall ? 1 : 2),
                            Text(
                              data['description'] ?? 'No Description',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: bodySmall.copyWith(
                                  fontSize: ResponsiveHelper.fontSize(
                                      context, 10, 12)),
                            ),
                            const Spacer(),
                            Wrap(
                              alignment: WrapAlignment.spaceAround,
                              runAlignment: WrapAlignment.spaceBetween,
                              spacing: 2,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(right: 12.0),
                                  child: IconButton(
                                    icon: Icon(Icons.edit,
                                        color: Colors.blue,
                                        size: ResponsiveHelper.responsiveValue(
                                            context, 18, 24)),
                                    onPressed: () {
                                      router.chanageCollectionName(
                                          doc["storeId"]);
                                      router.chanageDocId(doc["productId"]);
                                      router.routeSates();
                                      context.push('/EditProductFilds',
                                          extra: doc);
                                    },
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(left: 15.0),
                                  child: IconButton(
                                    icon: Icon(Icons.delete,
                                        color: Colors.red,
                                        size: ResponsiveHelper.responsiveValue(
                                            context, 18, 24)),
                                    onPressed: () async {
                                      final confirm = await showDialog<bool>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: const Text('Delete Product'),
                                          content: const Text(
                                              'Are you sure you want to delete this product?'),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.of(context)
                                                      .pop(false),
                                              child: const Text('Cancel'),
                                            ),
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.of(context)
                                                      .pop(true),
                                              child: const Text('Delete',
                                                  style: TextStyle(
                                                      color: Colors.red)),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (confirm == true) {
                                        await FirebaseFirestore.instance
                                            .collection('product')
                                            .doc(data['storeId'])
                                            .collection('product')
                                            .doc(data['productId'])
                                            .delete();
                                        ref.refresh(getProducts);
                                      }
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(child: Text('Error: $error')),
            ),
          ),
        ],
      ),
    );
  }
}
//
// class _ProductCard extends ConsumerWidget {
  // final DocumentSnapshot document;
//
  // const _ProductCard({required this.document});
//
  // @override
  // Widget build(BuildContext context, WidgetRef ref) {
    // final theme = Theme.of(context);
//
    // return CloudCard(
      // child: InkWell(
        // onTap: () => _handleTap(context, ref),
        // onLongPress: () => _handleLongPress(context, ref),
        // child: Column(
          // crossAxisAlignment: CrossAxisAlignment.stretch,
          // children: [
            // ClipRRect(
              // borderRadius:
                  // const BorderRadius.vertical(top: Radius.circular(12)),
              // child: Hero(
                // tag: document['photoUrl'],
                // child: ExtendedImage.network(
                  // document['photoUrl'],
                  // fit: BoxFit.cover,
                  // cache: true,
                // ),
              // ),
            // ),
            // Expanded(
              // flex: 3,
              // child: Padding(
                // padding: const EdgeInsets.all(12),
                // child: Column(
                  // mainAxisAlignment: MainAxisAlignment.center,
                  // children: [
                    // Text(
                      // document["name"],
                      // maxLines: 2,
                      // overflow: TextOverflow.ellipsis,
                      // style: cardTitle.copyWith(
                        // fontWeight: FontWeight.w500,
                      // ),
                      // textAlign: TextAlign.center,
                    // ),
                    // const SizedBox(height: 8),
                    // Text(
                      // '${document["price"]} EGP',
                      // style: theme.textTheme.labelMedium?.copyWith(
                        // color: theme.primaryColor,
                        // fontWeight: FontWeight.w600,
                      // ),
                    // ),
                  // ],
                // ),
              // ),
            // ),
          // ],
        // ),
      // ),
    // );
  // }
//
  // void _handleLongPress(BuildContext context, WidgetRef ref) {
    // final router = ref.read(cacheState.notifier);
    // router.chanageCollectionName(document["storeId"]);
    // router.chanageDocId(document["productId"]);
    // router.routeSates();
    // ref.invalidate(getProductDetail);
    // context.push('/EditProduct');
  // }
//
  // void _handleTap(BuildContext context, WidgetRef ref) {
    // final router = ref.read(cacheState.notifier);
    // router.chanageCollectionName(document["storeId"]);
    // router.chanageDocId(document["productId"]);
    // router.routeSates();
//
    // ref.invalidate(getProductDetail);
    // context.push('/DetaliPage');
  // }
// }
//