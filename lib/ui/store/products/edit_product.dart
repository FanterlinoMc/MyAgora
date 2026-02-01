import 'package:Myagoraz/Widgets/card.dart';
import 'package:Myagoraz/Widgets/text_styles.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/responsive.dart';
import '../../../helpers/streams_providers.dart';
import '../../pages/profile/product_row.dart';

class EditProduct extends ConsumerStatefulWidget {
  const EditProduct({super.key});

  @override
  ConsumerState<EditProduct> createState() => _EditProductState();
}

class _EditProductState extends ConsumerState<EditProduct> {
  String? selectedType;
  List<String> productTypes = [];
  bool loadingTypes = true;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _fetchProductTypes();
  }

  Future<void> _fetchProductTypes() async {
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
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(
            ref.l((localizations) =>
                localizations.editProduct ?? 'Edit Products'),
            style: appBarTitle.copyWith(
                color: Theme.of(context).colorScheme.onSurface)),
        automaticallyImplyLeading: false,
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: () {
              if (context.mounted) {
                context.push(
                  '/AddProduct',
                );
              }
            },
            icon: const Icon(Icons.add),
            iconSize: 30,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ProductRow(
              actionType: true,
              onRefresh: () => ref.refresh(getProducts),
            ),
          ),
          Expanded(
            child: products.when(
              data: (QuerySnapshot value) {
                if (value.docs.isEmpty) {
                  return Center(
                      child: Text(
                          ref.l((localizations) =>
                              localizations.noProductsFound ??
                              'No products found'),
                          style: bodySmall.copyWith(
                              color: Theme.of(context).colorScheme.onSurface)));
                }
                return GridView.builder(
                  padding: ResponsiveHelper.responsivePadding(context,
                      small: 6, large: 16),
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent:
                        MediaQuery.of(context).size.width < 400 ? 210 : 220.0,
                    mainAxisSpacing:
                        MediaQuery.of(context).size.width < 400 ? 4 : 6.0,
                    crossAxisSpacing:
                        MediaQuery.of(context).size.width < 400 ? 4 : 6.0,
                    childAspectRatio:
                        MediaQuery.of(context).size.width < 400 ? 0.55 : 0.60,
                  ),
                  itemCount: value.docs.length,
                  itemBuilder: (context, index) {
                    final doc = value.docs[index];
                    final data = doc.data() as Map<String, dynamic>? ?? {};
                    final photoUrl = data['photoUrl'] as String? ?? '';
                    final name = data['name'] as String? ??
                        ref.l((localizations) =>
                            localizations.noName ?? 'No Name');
                    final price = data['price'].toString() ??
                        ref.l((localizations) =>
                            localizations.noPrice ?? 'No Price');
                    final description = data['description'] as String? ??
                        ref.l((localizations) =>
                            localizations.noDescription ?? 'No Description');
                    final storeId = data['storeId'] as String?;
                    final productId = data['productId'] as String?;
                    return CloudCard(
                      // width:
                      // ResponsiveHelper.responsiveValue(context, 120, 175),
                      // height:
                      // ResponsiveHelper.responsiveValue(context, 180, 250),
                      child: Padding(
                        padding: EdgeInsets.all(isSmall ? 6.0 : 12.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Product Image - Wrapped with Expanded
                            Expanded(
                              flex: 5,
                              child: ClipRRect(
                                borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(isSmall ? 8 : 12)),
                                child: photoUrl.isNotEmpty
                                    ? ExtendedImage.network(
                                        photoUrl,
                                        fit: BoxFit.cover,
                                        cache: true,
                                        width: double.infinity,
                                        loadStateChanged: (state) {
                                          if (state.extendedImageLoadState ==
                                              LoadState.failed) {
                                            return Icon(Icons.broken_image,
                                                size: 48,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurface);
                                          }
                                          return null;
                                        },
                                      )
                                    : Icon(Icons.image_not_supported,
                                        size: 48,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface),
                              ),
                            ),

                            // Product Details - Wrapped with Expanded
                            Expanded(
                              flex: 2,
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                    vertical: isSmall ? 4 : 8),
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    Text(
                                      name,
                                      style: bodyMedium.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                          fontSize: ResponsiveHelper.fontSize(
                                              context, 12, 14)),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      '${'price'} ${ref.l((localizations) => localizations.egp ?? 'EGP')}',
                                      style: bodyMedium.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                          fontSize: ResponsiveHelper.fontSize(
                                              context, 12, 14)),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      description,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: bodySmall.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurface,
                                          fontSize: ResponsiveHelper.fontSize(
                                              context, 10, 12)),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // Action Buttons - Fixed height section
                            Wrap(
                              alignment: WrapAlignment.spaceAround,
                              runAlignment: WrapAlignment.spaceBetween,
                              spacing: 2,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(right: 12.0),
                                  child: IconButton(
                                    icon: Icon(Icons.edit,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                        size: ResponsiveHelper.responsiveValue(
                                            context, 18, 24)),
                                    onPressed: (storeId != null &&
                                            productId != null)
                                        ? () {
                                            router
                                                .chanageCollectionName(storeId);
                                            router.chanageDocId(productId);
                                            router.routeSates();
                                            if (context.mounted) {
                                              context.push('/EditProductFields',
                                                  extra: doc);
                                            }
                                          }
                                        : null,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(left: 15.0),
                                  child: IconButton(
                                    icon: Icon(Icons.delete,
                                        color:
                                            Theme.of(context).colorScheme.error,
                                        size: ResponsiveHelper.responsiveValue(
                                            context, 18, 24)),
                                    onPressed: (storeId != null &&
                                            productId != null &&
                                            !_isDeleting)
                                        ? () async {
                                            final confirm =
                                                await showDialog<bool>(
                                              context: context,
                                              builder: (context) =>
                                                  AnimatedPadding(
                                                duration: const Duration(
                                                    milliseconds: 200),
                                                curve: Curves.easeOut,
                                                padding: MediaQuery.of(context)
                                                    .viewInsets,
                                                child: AlertDialog(
                                                  title: Text(
                                                      ref.l((localizations) =>
                                                          localizations
                                                              .deleteProduct ??
                                                          'Delete Product'),
                                                      style: bodySmall.copyWith(
                                                          color:
                                                              Theme.of(context)
                                                                  .colorScheme
                                                                  .onSurface)),
                                                  content: Text(
                                                      ref.l((localizations) =>
                                                          localizations
                                                              .areYouSureYouWantToDeleteThisProduct ??
                                                          'Are you sure you want to delete this product?'),
                                                      style: bodySmall.copyWith(
                                                          color:
                                                              Theme.of(context)
                                                                  .colorScheme
                                                                  .onSurface)),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.of(context)
                                                              .pop(false),
                                                      child: Text(
                                                          ref.l((localizations) =>
                                                                  localizations
                                                                      .dismiss) ??
                                                              'Cancel',
                                                          style: bodySmall.copyWith(
                                                              color: Theme.of(
                                                                      context)
                                                                  .colorScheme
                                                                  .onSurface)),
                                                    ),
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.of(context)
                                                              .pop(true),
                                                      child: Text(
                                                          ref.l(
                                                              (localizations) =>
                                                                  localizations
                                                                      .delete ??
                                                                  'Delete'),
                                                          style: bodySmall.copyWith(
                                                              color: Theme.of(
                                                                      context)
                                                                  .colorScheme
                                                                  .onSurface)),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                            if (confirm == true) {
                                              setState(
                                                  () => _isDeleting = true);
                                              try {
                                                await FirebaseFirestore.instance
                                                    .collection('product')
                                                    .doc(storeId)
                                                    .collection('product')
                                                    .doc(productId)
                                                    .delete();
                                                ref.refresh(getProducts);
                                              } catch (e) {
                                                if (context.mounted) {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    SnackBar(
                                                        content: Text(
                                                            'Failed to delete product: $e',
                                                            style: bodySmall.copyWith(
                                                                color: Theme.of(
                                                                        context)
                                                                    .colorScheme
                                                                    .onSurface)),
                                                        backgroundColor:
                                                            Theme.of(context)
                                                                .colorScheme
                                                                .error),
                                                  );
                                                }
                                              }
                                              setState(
                                                  () => _isDeleting = false);
                                            }
                                          }
                                        : null,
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
              error: (error, stack) => Center(
                  child: Text('Error: $error',
                      style: bodySmall.copyWith(
                          color: Theme.of(context).colorScheme.onSurface))),
            ),
          ),
        ],
      ),
    );
  }
}
