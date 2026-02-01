import 'package:Myagoraz/Widgets/adaptive_appbar.dart';
import 'package:cache_manager/cache_manager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helpers/app_logger.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/media_uploader.dart';
import '../../helpers/streams_providers.dart';
import '../../helpers/text_normalizer.dart';
import '../../providers/validator_provider.dart';
import '../button.dart';
import '../product_drop.dart';
import '../text_filed.dart';

class AddProduct extends StatefulWidget {
  // final dynamic storeInfo;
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
  String? _feedbackMessage;
  bool _isSuccess = false;
  String? _uploadedImageUrl;
  String? _cachedMediaPath;
  String? _cachedFileName;
  bool _isVideo = false;
  bool _hasOffer = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _quantity.dispose();
    super.dispose();
  }

  bool _validateForm(ValidatorProvider validators) {
    return validators.isProductNameValid &&
        validators.isDescriptionValid &&
        validators.isPriceValid &&
        validators.isQuantityValid;
  }

  void _showFeedback(String message, bool isSuccess, {String? dismissLabel}) {
    setState(() {
      _feedbackMessage = message;
      _isSuccess = isSuccess;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess
            ? Theme.of(context).colorScheme.secondary
            : Theme.of(context).colorScheme.error,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        action: SnackBarAction(
          label: dismissLabel ?? 'Dismiss',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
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
                final productType = ref.watch(productRow);
                final validators = ref.read(validatorProvider);

                return productType.when(
                  data: (QuerySnapshot value) {
                    if (value.docs.isEmpty) {
                      return Text(ref.l((localizations) =>
                              localizations.noProductsAvailable) ??
                          'No products available');
                    }

                    return CustomScrollView(
                      slivers: [
                        AdaptiveSliverAppBar(
                          title: Text(ref.l((localizations) =>
                                  localizations.addProduct) ??
                              'Add Your First Product'),
                        ),
                        SliverList(
                          delegate: SliverChildListDelegate([
                            const SizedBox(height: 15),
                            MyTextfiled(
                              color: validators.isProductNameValid
                                  ? Theme.of(context).colorScheme.secondary
                                  : Theme.of(context).colorScheme.error,
                              validator: (value) =>
                                  validators.validateProductName(value!),
                              maxLength: 30,
                              labelText: ref.l((localizations) =>
                                      localizations.productName) ??
                                  'Name',
                              hintText: ref.l((localizations) =>
                                      localizations.productName) ??
                                  'Name',
                              controller: _name,
                              onChanged: (value) {
                                final normalizedName =
                                    TextNormalizer.normalizeForStorage(value);
                                product.changeName(normalizedName);
                              },
                            ),
                            MyTextfiled(
                              color: validators.isDescriptionValid
                                  ? Theme.of(context).colorScheme.secondary
                                  : Theme.of(context).colorScheme.error,
                              validator: (value) =>
                                  validators.validateDescription(value!),
                              labelText: ref.l((localizations) =>
                                      localizations.productDescription) ??
                                  'Description',
                              hintText: ref.l((localizations) =>
                                      localizations.enterDescription) ??
                                  'Enter product description',
                              controller: _description,
                              onChanged: (value) {
                                final normalizedDescription =
                                    TextNormalizer.normalizeForStorage(value);
                                product
                                    .changeDescription(normalizedDescription);
                              },
                            ),
                            MyTextfiled(
                              color: validators.isPriceValid
                                  ? Theme.of(context).colorScheme.secondary
                                  : Theme.of(context).colorScheme.error,
                              validator: (value) =>
                                  validators.validatePrice(value!),
                              keyboardType: TextInputType.number,
                              controller: _price,
                              onChanged: (value) => product.changePrice(value),
                              labelText: ref.l(
                                      (localizations) => localizations.price) ??
                                  'Price',
                              hintText: ref.l((localizations) =>
                                      localizations.enterPrice) ??
                                  'Enter price',
                            ),
                            MyTextfiled(
                              color: validators.isQuantityValid
                                  ? Theme.of(context).colorScheme.secondary
                                  : Theme.of(context).colorScheme.error,
                              validator: (value) =>
                                  validators.validateQuantity(value!),
                              keyboardType: TextInputType.number,
                              controller: _quantity,
                              onChanged: (value) =>
                                  product.changeQuantity(value),
                              labelText: ref.l((localizations) =>
                                      localizations.quantity) ??
                                  'Quantity',
                              hintText: ref.l((localizations) =>
                                      localizations.enterQuantity) ??
                                  'Enter quantity',
                            ),
                            const ProDrop(),

                            const SizedBox(height: 12),
                            // Offer toggle and input
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(ref.l((localizations) =>
                                      localizations.createOffer) ??
                                  'Create Offer'),
                              value: _hasOffer,
                              onChanged: (val) {
                                setState(() => _hasOffer = val);
                              },
                            ),
                            if (_hasOffer)
                              MyTextfiled(
                                labelText: ref.l((localizations) =>
                                        localizations.offerDetails) ??
                                    'Offer Details',
                                hintText: ref.l((localizations) =>
                                        localizations.describeOfferHint) ??
                                    'Describe your offer (e.g., 20% off)',
                                controller: _offerController,
                                maxLines: 2,
                              ),
                            const SizedBox(height: 20),
                            MediaUploader(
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
                              onUploadSuccess: (_) {}, // Not used here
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
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16.0),
                                child: Column(
                                  children: [
                                    Container(
                                      height: 200,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Theme.of(context)
                                                .shadowColor
                                                .withValues(alpha: 0.1),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.network(
                                          _uploadedImageUrl!,
                                          fit: BoxFit.cover,
                                        ),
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
                                        ref.l((localizations) =>
                                                localizations.remove) ??
                                            'Remove',
                                        style: TextStyle(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .error),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 20),
                            // What's Next Hint
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: Text(
                                  'Next: Your product will be live on Agora Market',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary
                                            .withOpacity(0.8),
                                        fontWeight: FontWeight.w500,
                                      ),
                                ),
                              ),
                            ),
                            CloudButton(
                              isPrimary: false,
                              // color: _validateForm(validators)
                              // ? Colors.green
                              // : appBarColor,
                              name: _isLoading
                                  ? (ref.l((localizations) =>
                                          localizations.savingProduct) ??
                                      'Saving...')
                                  : (ref.l((localizations) =>
                                          localizations.addProduct) ??
                                      'Save Product'),
                              onPressed: _isLoading
                                  ? null
                                  : () async {
                                      if (_validateForm(validators)) {
                                        setState(() {
                                          _isLoading = true;
                                          _feedbackMessage = null;
                                        });

                                        try {
                                          await _handleSubmit(product);
                                          _showFeedback(
                                              ref.l((localizations) => localizations
                                                      .productSavedSuccessfully) ??
                                                  'Product saved successfully!',
                                              true);
                                          _clearForm();
                                        } catch (e) {
                                          _showFeedback(
                                              '${ref.l((localizations) => localizations.error) ?? 'Error'}: ${e.toString()}',
                                              false);
                                        } finally {
                                          setState(() {
                                            _isLoading = false;
                                          });
                                        }
                                      } else {
                                        _showFeedback(
                                            ref.l((localizations) =>
                                                    localizations.fillFields) ??
                                                'Please fill all required fields correctly',
                                            false);
                                      }
                                    },
                            ),
                            if (_isLoading)
                              Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  children: [
                                    const CircularProgressIndicator(),
                                    const SizedBox(height: 8),
                                    Text(
                                      ref.l((localizations) =>
                                              localizations.savingProduct) ??
                                          'Saving product...',
                                      style: TextStyle(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (_feedbackMessage != null)
                              Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Text(
                                  _feedbackMessage!,
                                  style: TextStyle(
                                    color: _isSuccess
                                        ? Theme.of(context)
                                            .colorScheme
                                            .secondary
                                        : Theme.of(context).colorScheme.error,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ]),
                        ),
                      ],
                    );
                  },
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, __) => Center(
                      child: Text(
                          ref.l((localizations) =>
                                  localizations.errorLoading) ??
                              'Error loading data',
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error))),
                );
              },
            ),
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

  Future<void> _handleSubmit(dynamic product) async {
    product.changeCity(await ReadCache.getString(key: 'city') ?? '');
    product.changeStoreName(await ReadCache.getString(key: 'name') ?? '');
    product.changeLat(await ReadCache.getDouble(key: 'lat') ?? 0.0);
    product.changeLon(await ReadCache.getDouble(key: 'lng') ?? 0.0);
    product
        .changeStoreCategory(await ReadCache.getString(key: 'routeId') ?? '');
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
          onProgress: (progress) {
            // Optionally update UI
          },
        );
      } catch (e) {
        AppLogger.debug('Upload failed: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Image upload failed. Please try again.')),
        );
        return;
      }
      if (downloadUrl.isEmpty) return;
      setState(() {
        _uploadedImageUrl = downloadUrl;
      });
      product.uploadPhoto(downloadUrl);
    }
    await product.saveProduct();

    // Clear local cache after successful upload and save
    if (_cachedMediaPath != null) {
      await MediaUploaderHelper.clearCache(_cachedMediaPath!);
    }
  }

  void _clearForm() {
    setState(() {
      _name.clear();
      _price.clear();
      _description.clear();
      _quantity.clear();
      _uploadedImageUrl = null;
      _feedbackMessage = null;
      _isSuccess = false;
      _cachedMediaPath = null;
      _cachedFileName = null;
      _isVideo = false;
    });
  }
}
