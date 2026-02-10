import 'package:Myagoraz/Widgets/adaptive_appbar.dart';
import 'package:cache_manager/cache_manager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/app_logger.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/media_uploader.dart';
import '../../helpers/streams_providers.dart';
import '../../helpers/text_normalizer.dart';
import '../../helpers/snackbar_helper.dart';
import '../../providers/validator_provider.dart';
import '../../core/utils/store_type_resolver.dart';
import '../button.dart';
import '../product_drop.dart';
import '../text_filed.dart';

class AddProduct extends StatefulWidget {
  const AddProduct({
    super.key,
  });

  @override
  State<AddProduct> createState() => _ProductState();
}

class _ProductState extends State<AddProduct> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _price = TextEditingController();
  final TextEditingController _quantity = TextEditingController();
  final TextEditingController _offerController = TextEditingController();

  bool _isLoading = false;

  String? _uploadedImageUrl;
  String? _cachedMediaPath;
  String? _cachedFileName;
  bool _isVideo = false;
  bool _hasOffer = false;

  int _mediaKey = 0;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _quantity.dispose();
    _offerController.dispose();
    super.dispose();
  }

  bool _validateForm(ValidatorProvider validators) {
    return validators.isProductNameValid &&
        validators.isDescriptionValid &&
        validators.isPriceValid &&
        validators.isQuantityValid;
  }

  void _triggerAllValidation(ValidatorProvider validators) {
    validators.validateAll({
      'productName': _name.text,
      'description': _description.text,
      'price': _price.text,
      'quantity': _quantity.text,
    });
  }

  void _showFeedback(String message, bool isSuccess) {
    if (isSuccess) {
      SnackBarHelper.success(context, message);
    } else {
      SnackBarHelper.error(context, message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isMobile = size.width < 600;

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      resizeToAvoidBottomInset: true,
      body: Consumer(
        builder: (BuildContext context, ref, child) {
          final authState = ref.watch(authStateStraem);
          final product = ref.watch(productPro);
          final existingProducts = ref.watch(productRow);
          final validators = ref.watch(validatorProvider);
          final storeData = ref.watch(getStore);

          return authState.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(child: Text('Error: $err')),
            data: (user) {
              if (user == null) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.lock_outline, size: 64),
                      const SizedBox(height: 16),
                      Text(ref.l((l) => l.authenticationRequired) ??
                          'Authentication Required'),
                      const SizedBox(height: 24),
                      CloudButton(
                        name: ref.l((l) => l.signIn) ?? 'Sign In',
                        onPressed: () {
                          if (context.mounted) {
                            GoRouter.of(context).push('/SignInPage');
                          }
                        },
                      ),
                    ],
                  ),
                );
              }

              return existingProducts.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, s) => Center(child: Text('Error: $e')),
                data: (docs) {
                  return Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      width: isMobile ? size.width : size.width * 0.5,
                      child: CustomScrollView(
                        slivers: [
                          AdaptiveSliverAppBar(
                            automaticallyImplyLeading: false,
                            title: Text(ref.l((l) => l.addProduct) ??
                                'Add Your First Product'),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.all(16.0),
                            sliver: SliverList(
                              delegate: SliverChildListDelegate([
                                // Service Mode Display
                                storeData.when(
                                  data: (snap) {
                                    if (snap.docs.isEmpty)
                                      return const SizedBox.shrink();
                                    final data = snap.docs.first.data()
                                        as Map<String, dynamic>;
                                    final category =
                                        data['storeCategory'] ?? '';
                                    if (category.isEmpty)
                                      return const SizedBox.shrink();
                                    final type = resolveProductType(category);
                                    final isDelivery =
                                        type == ProductType.delivery;

                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 20),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: isDelivery
                                            ? Colors.blue.withOpacity(0.1)
                                            : Colors.green
                                                .withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: isDelivery
                                              ? Colors.blue
                                              : Colors.green,
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            isDelivery
                                                ? Icons.delivery_dining
                                                : Icons.storefront,
                                            color: isDelivery
                                                ? Colors.blue
                                                : Colors.green,
                                          ),
                                          const SizedBox(width: 12),
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Service Mode: ${isDelivery ? "Delivery" : "In-store"}',
                                                style: const TextStyle(
                                                    fontWeight:
                                                        FontWeight.bold),
                                              ),
                                              Text(
                                                'Based on category: $category',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSurface
                                                      .withOpacity(0.7),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                  loading: () => const SizedBox.shrink(),
                                  error: (_, __) => const SizedBox.shrink(),
                                ),
                                MyTextfiled(
                                  prefixIcon: Icons.shopping_bag_outlined,
                                  color: validators.isProductNameValid
                                      ? Theme.of(context).colorScheme.secondary
                                      : Theme.of(context).colorScheme.error,
                                  validator: (value) =>
                                      validators.validateProductName(value!),
                                  maxLength: 30,
                                  labelText: ref.l((l) => l.productName) ??
                                      'Product Name',
                                  hintText: ref.l((l) => l.productName) ??
                                      'Enter product name',
                                  controller: _name,
                                  onChanged: (value) {
                                    final normalizedName =
                                        TextNormalizer.normalizeForStorage(
                                            value);
                                    product.changeName(normalizedName);
                                  },
                                ),
                                MyTextfiled(
                                  prefixIcon: Icons.description_outlined,
                                  color: validators.isDescriptionValid
                                      ? Theme.of(context).colorScheme.secondary
                                      : Theme.of(context).colorScheme.error,
                                  validator: (value) =>
                                      validators.validateDescription(value!),
                                  labelText:
                                      ref.l((l) => l.productDescription) ??
                                          'Description',
                                  hintText: ref.l((l) => l.enterDescription) ??
                                      'Enter product description',
                                  controller: _description,
                                  onChanged: (value) {
                                    final normalizedDescription =
                                        TextNormalizer.normalizeForStorage(
                                            value);
                                    product.changeDescription(
                                        normalizedDescription);
                                  },
                                ),
                                MyTextfiled(
                                  prefixIcon: Icons.payments_outlined,
                                  color: validators.isPriceValid
                                      ? Theme.of(context).colorScheme.secondary
                                      : Theme.of(context).colorScheme.error,
                                  validator: (value) =>
                                      validators.validatePrice(value!),
                                  keyboardType: TextInputType.number,
                                  controller: _price,
                                  onChanged: (value) =>
                                      product.changePrice(value),
                                  labelText:
                                      ref.l((l) => l.price) ?? 'Price (EGP)',
                                  hintText:
                                      ref.l((l) => l.enterPrice) ?? '0.00',
                                ),
                                MyTextfiled(
                                  prefixIcon: Icons.inventory_2_outlined,
                                  color: validators.isQuantityValid
                                      ? Theme.of(context).colorScheme.secondary
                                      : Theme.of(context).colorScheme.error,
                                  validator: (value) =>
                                      validators.validateQuantity(value!),
                                  keyboardType: TextInputType.number,
                                  controller: _quantity,
                                  onChanged: (value) =>
                                      product.changeQuantity(value),
                                  labelText: ref.l((l) => l.quantity) ??
                                      'Stock Quantity',
                                  hintText: ref.l((l) => l.enterQuantity) ??
                                      'How many available?',
                                ),
                                const ProDrop(),
                                const SizedBox(height: 12),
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
                                    hintText:
                                        ref.l((l) => l.describeOfferHint) ??
                                            'Describe your offer',
                                    controller: _offerController,
                                    maxLines: 2,
                                  ),
                                const SizedBox(height: 20),
                                MediaUploader(
                                  key: ValueKey('media_$_mediaKey'),
                                  storageFolder: 'products',
                                  onMediaSelected: (String localPath,
                                      String fileName, bool isVideo) {
                                    setState(() {
                                      _cachedMediaPath = localPath;
                                      _cachedFileName = fileName;
                                      _isVideo = isVideo;
                                      _uploadedImageUrl = null;
                                    });
                                  },
                                  onUploadSuccess: (_) {},
                                  maxFileSizeMB: 30.0,
                                  allowedExtensions: const [
                                    'jpg',
                                    'jpeg',
                                    'png',
                                    'gif'
                                  ],
                                ),
                                if (_uploadedImageUrl != null &&
                                    _uploadedImageUrl!.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 16.0),
                                    child: Column(
                                      children: [
                                        Container(
                                          height: 200,
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Theme.of(context)
                                                    .shadowColor
                                                    .withOpacity(0.1),
                                                blurRadius: 8,
                                                offset: const Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            child: Image.network(
                                                _uploadedImageUrl!,
                                                fit: BoxFit.cover),
                                          ),
                                        ),
                                        TextButton.icon(
                                          onPressed: () {
                                            setState(() {
                                              _uploadedImageUrl = null;
                                              product.uploadPhoto('');
                                            });
                                          },
                                          icon: Icon(Icons.delete_outline,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .error),
                                          label: Text(
                                            ref.l((l) => l.remove) ?? 'Remove',
                                            style: TextStyle(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .error),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                const SizedBox(height: 16),
                                CloudButton(
                                  isPrimary: true,
                                  state: _isLoading
                                      ? CloudButtonState.processing
                                      : CloudButtonState.idle,
                                  name: ref.l((l) => l.addProduct) ??
                                      'Save Product',
                                  onPressed: () async {
                                    final snap = ref.read(getStore).value;
                                    final storeCategory =
                                        (snap != null && snap.docs.isNotEmpty)
                                            ? (snap.docs.first
                                                    .data()['categories'] ??
                                                '')
                                            : '';

                                    _triggerAllValidation(validators);
                                    if (_validateForm(validators)) {
                                      setState(() => _isLoading = true);
                                      try {
                                        await _handleSubmit(
                                            product, storeCategory);
                                        _showFeedback(
                                            ref.l((l) => l
                                                    .productSavedSuccessfully) ??
                                                'Product saved!',
                                            true);
                                        _clearForm();
                                      } catch (e) {
                                        _showFeedback(
                                            '${ref.l((l) => l.error) ?? 'Error'}: ${e.toString()}',
                                            false);
                                      } finally {
                                        if (mounted) {
                                          setState(() => _isLoading = false);
                                        }
                                      }
                                    } else {
                                      _showFeedback(
                                          ref.l((l) => l.fillFields) ??
                                              'Check fields',
                                          false);
                                    }
                                  },
                                ),
                                const SizedBox(height: 32),
                              ]),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  bool isImageFile(String fileName) {
    final ext = fileName.toLowerCase();
    return ext.endsWith('.jpg') ||
        ext.endsWith('.jpeg') ||
        ext.endsWith('.png') ||
        ext.endsWith('.gif');
  }

  Future<void> _handleSubmit(dynamic product, String storeCategory) async {
    product.changeCity(await ReadCache.getString(key: 'city') ?? '');
    product.changeStoreName(await ReadCache.getString(key: 'name') ?? '');
    product.changeLat(await ReadCache.getDouble(key: 'lat') ?? 0.0);
    product.changeLon(await ReadCache.getDouble(key: 'lng') ?? 0.0);
    product.changeStoreCategory(storeCategory);
    product
        .changeStorePhotoUrl(await ReadCache.getString(key: 'photoUrl') ?? '');

    if (_uploadedImageUrl == null &&
        _cachedMediaPath != null &&
        _cachedFileName != null &&
        isImageFile(_cachedFileName!)) {
      String? downloadUrl;
      try {
        downloadUrl = await MediaUploaderHelper.uploadToFirebaseStorage(
          localPath: _cachedMediaPath!,
          fileName: _cachedFileName!,
          storageFolder: 'products',
          isVideo: _isVideo,
          onProgress: (progress) {},
        );
      } catch (e) {
        AppLogger.debug('Upload failed: $e');
        _showFeedback('Image upload failed. Please try again.', false);
        return;
      }
      if (downloadUrl.isEmpty) return;
      if (mounted) setState(() => _uploadedImageUrl = downloadUrl);
      product.uploadPhoto(downloadUrl);
    }
    await product.saveProduct();

    if (_cachedMediaPath != null) {
      await MediaUploaderHelper.clearCache(_cachedMediaPath!);
    }
  }

  void _clearForm() {
    if (mounted) {
      setState(() {
        _name.clear();
        _price.clear();
        _description.clear();
        _quantity.clear();
        _offerController.clear();
        _uploadedImageUrl = null;
        _cachedMediaPath = null;
        _cachedFileName = null;
        _isVideo = false;
        _mediaKey++;
      });
    }
  }
}
