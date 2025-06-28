import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/ui/pages/profile/product_row.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/card.dart';
import '../../../Widgets/grid_delegate.dart';
import '../../../Widgets/text-styles.dart';
import '../../../helpers/change_notifiiers.dart';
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
    final size = MediaQuery.of(context).size.width < 600;
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Products')),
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
                  padding: const EdgeInsets.all(16),
                  gridDelegate: ResponsiveGridConfiguration.forScreen(
                    context: context,
                    type: GridType.compact,
                    crossAxisCount: (size ? 2 : 7),
                    childAspectRatio: size ? 66 : .85,
                    mainAxisSpacing: 5,
                    crossAxisSpacing: 5,
                  ),
                  itemCount: value.docs.length,
                  itemBuilder: (context, index) {
                    final doc = value.docs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    return CloudCard(
                      width: 200,
                      height: 190,
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(12)),
                              child: Hero(
                                tag: data['photoUrl'],
                                child: ExtendedImage.network(
                                  data['photoUrl'],
                                  fit: BoxFit.cover,
                                  cache: true,
                                  height: 130,
                                  width: 200,
                                ),
                              ),
                            ),
                            Text(
                              data['name'] ?? 'No Name',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 16),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              data['description'] ?? 'No Description',
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const Spacer(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit,
                                      color: Colors.blue),
                                  onPressed: () {
                                    router
                                        .chanageCollectionName(doc["storeId"]);
                                    router.chanageDocId(doc["productId"]);
                                    router.routeSates();
                                    context.push('/EditProductFilds',
                                        extra: doc);
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete,
                                      color: Colors.red),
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
                                                Navigator.of(context).pop(true),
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