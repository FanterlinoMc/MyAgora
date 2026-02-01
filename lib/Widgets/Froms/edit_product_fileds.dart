import 'package:Myagoraz/Widgets/adaptive_appbar.dart';
import 'package:Myagoraz/helpers/media_uploader.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/app_logger.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';
import '../../helpers/text_normalizer.dart';
import '../button.dart';
import '../card.dart';
import '../product_drop.dart';
import '../text_filed.dart';
import '../text_styles.dart';

class EditProductFields extends StatefulWidget {
  /// Final dynamic updateProduct;
  const EditProductFields({
    super.key,
  });

  @override
  State<EditProductFields> createState() => _EditProductFieldsState();
}

class _EditProductFieldsState extends State<EditProductFields> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _price = TextEditingController();
  final TextEditingController _quantity = TextEditingController();
  final TextEditingController _productTypeController = TextEditingController();
  final TextEditingController _offerController = TextEditingController();
  String? _cachedMediaPath;
  String? _cachedFileName;
  bool _isVideo = false;
  bool _isSaving = false;
  bool _hasOffer = false;
  bool _isInitialized = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _quantity.dispose();
    _productTypeController.dispose();
    _offerController.dispose();
    super.dispose();
  }

  bool isImageFile(String fileName) {
    final ext = fileName.toLowerCase();
    return ext.endsWith('.jpg') ||
        ext.endsWith('.jpeg') ||
        ext.endsWith('.png') ||
        ext.endsWith('.gif');
  }

  bool _validateFields(BuildContext context, WidgetRef ref) {
    if (_name.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(ref.l((localizations) =>
                localizations.nameIsRequired ?? 'Name is required.'))),
      );
      return false;
    }
    if (_price.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(ref.l((localizations) =>
                localizations.priceRequired ?? 'Price is required.'))),
      );
      return false;
    }
    if (double.tryParse(_price.text.trim()) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(ref.l((localizations) =>
                localizations.priceValidNumber ??
                'Price must be a valid number.'))),
      );
      return false;
    }
    if (_quantity.text.trim().isNotEmpty &&
        int.tryParse(_quantity.text.trim()) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(ref.l((localizations) =>
                localizations.quantityValidInteger ??
                'Quantity must be a valid integer.'))),
      );
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: const AdaptiveAppBar(automaticallyImplyLeading: false),
      body: KeyboardVisibilityBuilder(
        builder: (context, isKeyboardVisible) {
          return AnimatedPadding(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Consumer(
              builder: (BuildContext context, ref, child) {
                final product = ref.read(productPro);
                final productType = ref.watch(getProductDetail);
                final router = ref.read(cacheState.notifier);

                return productType.when(
                  data: (QuerySnapshot value) {
                    if (value.docs.isEmpty) {
                      return Center(
                          child: Text(ref.l((l) => l.noProductDataFound) ??
                              'No product data found.'));
                    }
                    final data = value.docs[0];
                    final originalData =
                        (data.data() as Map<String, dynamic>? ?? {});
                    _name.text = originalData['name'] ?? '';
                    _description.text = originalData['description'] ?? '';
                    _price.text = originalData['price'] != null
                        ? originalData['price'].toString()
                        : '';
                    _quantity.text = originalData['quantity'] != null
                        ? originalData['quantity'].toString()
                        : '';
                    _productTypeController.text =
                        originalData['productType'] ?? '';
                    // Initialize offer state only once
                    if (!_isInitialized) {
                      _hasOffer = originalData['hasOffer'] ?? false;
                      _offerController.text = originalData['offerText'] ?? '';
                      _isInitialized = true;
                    }

                    final requiredFields = [
                      'name',
                      'description',
                      'photoUrl',
                      'storeId',
                      'productId'
                    ];
                    final dataMap = data.data() as Map<String, dynamic>?;
                    final missingFields = requiredFields
                        .where((field) =>
                            dataMap == null ||
                            !dataMap.containsKey(field) ||
                            data[field] == null ||
                            (data[field] is String &&
                                (data[field] as String).isEmpty))
                        .toList();

                    if (missingFields.isNotEmpty) {
                      return CloudCard(
                        // width: 120,
                        // height: 100,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.warning,
                                color: Theme.of(context).colorScheme.error,
                                size: 40),
                            const SizedBox(height: 8),
                            Text(
                              ref.l((l) => l.incompleteProductData) ??
                                  'Incomplete product data!',
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                  fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              ref.l((l) => l.missingFieldsLabel).replaceAll(
                                  '{fields}', missingFields.join(', ')),
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.error),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton(
                              onPressed: () {
                                router.chanageCollectionName(data['storeId']);
                                router.chanageDocId(data['productId']);
                                router.routeSates();
                                if (context.mounted) {
                                  context.push('/EditProductFields',
                                      extra: data);
                                }
                              },
                              child: Text(ref.l((l) => l.fillMissingInfo) ??
                                  'Fill Missing Info'),
                            ),
                          ],
                        ),
                      );
                    }
                    return CustomScrollView(slivers: [
                      SliverList(
                        delegate: SliverChildListDelegate(
                          [
                            MyTextfiled(
                              maxLength: 15,
                              labelText: ref.l((l) => l.productName) ?? 'Name',
                              hintText: ref.l((l) => l.productName) ?? 'Name',
                              controller: _name,
                              onChanged: (value) {
                                final normalizedName =
                                    TextNormalizer.normalizeForStorage(value);
                                product.changeName(normalizedName);
                              },
                              //    onChanged: (value) => product.changeName(value),
                            ),
                            MyTextfiled(
                              labelText: ref.l((l) => l.productDescription) ??
                                  'Description',
                              hintText: ref.l((l) => l.enterDescription) ??
                                  'Enter product description',
                              controller: _description,
                              // onChanged: (value) =>
                              // product.changeDescription(value),
                              onChanged: (value) {
                                final normalizedName =
                                    TextNormalizer.normalizeForStorage(value);
                                product.changeDescription(normalizedName);
                              },
                            ),
                            const SizedBox(height: 20),
                            MyTextfiled(
                              keyboardType: TextInputType.number,
                              controller: _price,
                              onChanged: (value) => product.changePrice(value),
                              labelText: ref.l((l) => l.price) ?? 'Price',
                              hintText:
                                  ref.l((l) => l.enterPrice) ?? 'Enter price',
                            ),
                            const SizedBox(
                              height: 30,
                            ),
                            MyTextfiled(
                              keyboardType: TextInputType.number,
                              controller: _quantity,
                              onChanged: (value) =>
                                  product.changeQuantity(value),
                              labelText: ref.l((l) => l.quantity) ?? 'Quantity',
                              hintText: ref.l((l) => l.enterQuantity) ??
                                  'Enter quantity',
                            ),
                            const ProDrop(),
                            Container(height: 20),
                            MediaUploader(
                              updateUpload: data['photoUrl'],
                              storageFolder: 'products',
                              onMediaSelected: (String localPath,
                                  String fileName, bool isVideo) {
                                setState(() {
                                  _cachedMediaPath = localPath;
                                  _cachedFileName = fileName;
                                  _isVideo = isVideo;
                                });
                              },
                              onUploadSuccess: (String url) {
                                // Optionally handle the download URL
                                AppLogger.debug('File uploaded: $url');
                              },
                              maxFileSizeMB: 10.0,
                              allowedExtensions: const [
                                'jpg',
                                'jpeg',
                                'png',
                                'gif'
                              ],
                            ),
                            const SizedBox(height: 12),
                            // Offer toggle and input
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(ref.l((l) => l.createOffer) ??
                                  'Create Offer'),
                              value: _hasOffer,
                              onChanged: (val) {
                                setState(() => _hasOffer = val);
                              },
                            ),
                            if (_hasOffer)
                              MyTextfiled(
                                labelText: ref.l((l) => l.offerDetails) ??
                                    'Offer Details',
                                hintText: ref.l((l) => l.describeOfferHint) ??
                                    'Describe your offer (e.g., 20% off)',
                                controller: _offerController,
                                maxLines: 2,
                              ),
                            const SizedBox(height: 12),
                            Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: _isSaving
                                  ? const CircularProgressIndicator()
                                  : CloudButton(
                                      isPrimary: false,
                                      name: ref.l((l) => l.saveProduct) ??
                                          'Save Product',
                                      onPressed: () async {
                                        if (!_validateFields(context, ref))
                                          return;
                                        setState(() => _isSaving = true);
                                        Map<String, dynamic> updateData = {};

                                        if (_name.text !=
                                            (originalData['name'] ?? '')) {
                                          updateData['name'] = _name.text;
                                        }
                                        if (_description.text !=
                                            (originalData['description'] ??
                                                '')) {
                                          updateData['description'] =
                                              _description.text;
                                        }
                                        if (_price.text !=
                                            (originalData['price']
                                                    ?.toString() ??
                                                '')) {
                                          updateData['price'] =
                                              double.tryParse(_price.text) ??
                                                  _price.text;
                                        }
                                        if (_quantity.text !=
                                            (originalData['quantity']
                                                    ?.toString() ??
                                                '')) {
                                          updateData['quantity'] =
                                              int.tryParse(_quantity.text) ??
                                                  _quantity.text;
                                        }
                                        if (_productTypeController.text !=
                                            (originalData['productType'] ??
                                                '')) {
                                          updateData['productType'] =
                                              _productTypeController.text;
                                        }
                                        if (_hasOffer !=
                                            (originalData['hasOffer'] ??
                                                false)) {
                                          updateData['hasOffer'] = _hasOffer;
                                        }
                                        if (_offerController.text !=
                                            (originalData['offerText'] ?? '')) {
                                          updateData['offerText'] =
                                              _offerController.text;
                                        }

                                        if (_cachedMediaPath != null &&
                                            _cachedFileName != null &&
                                            isImageFile(_cachedFileName!)) {
                                          String? downloadUrl;
                                          try {
                                            downloadUrl =
                                                await MediaUploaderHelper
                                                    .uploadToFirebaseStorage(
                                              localPath: _cachedMediaPath!,
                                              fileName: _cachedFileName!,
                                              storageFolder: 'products',
                                              isVideo: _isVideo,
                                              onProgress: (progress) {},
                                            );
                                          } catch (e) {
                                            AppLogger.debug(
                                                'Upload failed: $e');
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                    content: Text(ref.l((l) => l
                                                            .imageUploadFailed) ??
                                                        'Image upload failed. Please try again.')),
                                              );
                                            }
                                            setState(() => _isSaving = false);
                                            return;
                                          }
                                          if (downloadUrl.isNotEmpty) {
                                            updateData['photoUrl'] =
                                                downloadUrl;
                                          }
                                        }

                                        if (updateData.isNotEmpty) {
                                          try {
                                            await FirebaseFirestore.instance
                                                .collection('product')
                                                .doc(data['storeId'])
                                                .collection('product')
                                                .doc(data['productId'])
                                                .update(updateData);

                                            // Clear local cache after successful upload and save
                                            if (_cachedMediaPath != null) {
                                              await MediaUploaderHelper
                                                  .clearCache(
                                                      _cachedMediaPath!);
                                            }

                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                      ref.l((localizations) =>
                                                          localizations
                                                              .storeUpdatedSuccessfully ??
                                                          'Product updated successfully!'),
                                                      style: bodySmall.copyWith(
                                                          color:
                                                              Theme.of(context)
                                                                  .colorScheme
                                                                  .onSurface)),
                                                  backgroundColor:
                                                      Theme.of(context)
                                                          .colorScheme
                                                          .secondary,
                                                ),
                                              );
                                            }
                                          } catch (e) {
                                            if (context.mounted) {
                                              ScaffoldMessenger.of(context)
                                                  .showSnackBar(
                                                SnackBar(
                                                  content: Text(ref
                                                          .l((l) => l
                                                              .failedToUpdateProduct)
                                                          .replaceAll('{error}',
                                                              e.toString()) ??
                                                      'Failed to update product: $e'),
                                                  backgroundColor:
                                                      Theme.of(context)
                                                          .colorScheme
                                                          .error,
                                                ),
                                              );
                                            }
                                          }
                                        } else {
                                          if (context.mounted) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(ref.l((l) =>
                                                        l.noChangesToUpdate) ??
                                                    'No changes to update.'),
                                                backgroundColor:
                                                    Theme.of(context)
                                                        .colorScheme
                                                        .tertiary,
                                              ),
                                            );
                                          }
                                        }

                                        setState(() => _isSaving = false);
                                      },
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ]);
                  },
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (value, stack) => Center(
                    child: Text(
                      'Error',
                      style:
                          TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
