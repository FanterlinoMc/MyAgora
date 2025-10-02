import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/Widgets/adaptive_appbar.dart';
import 'package:clowdstores/helpers/media_uploader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../helpers/app_logger.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';
import '../button.dart';
import '../card.dart';
import '../coming_soon.dart';
import '../product_drop.dart';
import '../text_filed.dart';
import '../text_styles.dart';

class EditProductFields extends StatefulWidget {
  final dynamic updateProduct;
  const EditProductFields({super.key, this.updateProduct});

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
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: const AdaptiveAppBar(),
      body: Consumer(
        builder: (BuildContext context, ref, child) {
          final product = ref.read(productPro);
          final productType = ref.watch(getProductDetail);
          final router = ref.read(cacheState.notifier);

          return productType.when(
            data: (QuerySnapshot value) {
              if (value.docs.isEmpty) {
                return const Center(child: Text('No product data found.'));
              }
              final data = value.docs[0];
              final originalData = (data.data() as Map<String, dynamic>? ?? {});
              _name.text = originalData['name'] ?? '';
              _description.text = originalData['description'] ?? '';
              _price.text = originalData['price'] != null
                  ? originalData['price'].toString()
                  : '';
              _quantity.text = originalData['quantity'] != null
                  ? originalData['quantity'].toString()
                  : '';
              _productTypeController.text = originalData['productType'] ?? '';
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
                          color: Theme.of(context).colorScheme.error, size: 40),
                      const SizedBox(height: 8),
                      Text(
                        'Incomplete product data!',
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Missing: ${missingFields.join(', ')}',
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
                            context.push('/EditProductFields', extra: data);
                          }
                        },
                        child: const Text('Fill Missing Info'),
                      ),
                    ],
                  ),
                );
              }
              return Center(
                child: SizedBox(
                  width: ResponsiveValue(context,
                      defaultValue: 500.0,
                      conditionalValues: [
                        const Condition.smallerThan(
                          name: DESKTOP,
                          value: 400.0,
                        ),
                      ]).value,
                  child: CustomScrollView(slivers: [
                    ClowdSliverAppBar(),
                    SliverList(
                      delegate: SliverChildListDelegate(
                        [
                          Column(
                            children: <Widget>[
                              MyTextfiled(
                                maxLength: 15,
                                labelText: 'Name',
                                hintText: 'Name',
                                controller: _name,
                                onChanged: (value) => product.changeName(value),
                              ),
                              MyTextfiled(
                                labelText: 'description',
                                hintText: 'description',
                                controller: _description,
                                onChanged: (value) =>
                                    product.changeDescription(value),
                              ),
                              const SizedBox(height: 20),
                              MyTextfiled(
                                keyboardType: TextInputType.number,
                                controller: _price,
                                onChanged: (value) =>
                                    product.changePrice(value),
                                labelText: 'price',
                                hintText: 'price',
                              ),
                              const SizedBox(
                                height: 30,
                              ),
                              MyTextfiled(
                                keyboardType: TextInputType.number,
                                controller: _quantity,
                                onChanged: (value) =>
                                    product.changeQuantity(value),
                                labelText: 'quantity',
                                hintText: 'quantity',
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
                                title: const Text('Create Offer'),
                                value: _hasOffer,
                                onChanged: (val) {
                                  setState(() => _hasOffer = val);
                                },
                              ),
                              if (_hasOffer)
                                MyTextfiled(
                                  labelText: 'Offer Details',
                                  hintText:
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
                                        name: 'Save Product',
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
                                              (originalData['offerText'] ??
                                                  '')) {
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
                                                  const SnackBar(
                                                      content: Text(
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

                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                        ref.l((localizations) =>
                                                            localizations
                                                                .storeUpdatedSuccessfully ??
                                                            'Product updated successfully!'),
                                                        style:
                                                            bodySmall.copyWith(
                                                                color: Theme.of(
                                                                        context)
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
                                                    content: Text(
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
                                                  content: const Text(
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
                              )
                            ],
                          ),
                        ],
                      ),
                    ),
                  ]),
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (value, stack) => Center(
              child: Text(
                'Error',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          );
        },
      ),
    );
  }
}
