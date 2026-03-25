import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:myagoraz/Models/product.dart';
import 'package:myagoraz/Widgets/adaptive_appbar.dart';
import 'package:uuid/uuid.dart';

import '../../core/utils/store_type_resolver.dart';
import '../../helpers/app_logger.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/media_uploader.dart';
import '../../helpers/snackbar_helper.dart';
import '../../helpers/streams_providers.dart';
import '../../providers/product_provider.dart';
import '../../providers/repository_providers.dart';
import '../../providers/validator_provider.dart';
import '../button.dart';
import '../product_drop.dart';
import '../text_filed.dart';

class AddProduct extends ConsumerStatefulWidget {
  const AddProduct({
    super.key,
  });

  @override
  ConsumerState<AddProduct> createState() => _ProductState();
}

class _ProductState extends ConsumerState<AddProduct> {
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
  double _uploadProgress = 0.0;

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
    if (context.mounted) {
      if (isSuccess) {
        SnackBarHelper.success(context, message);
      } else {
        SnackBarHelper.error(context, message);
      }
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
        builder: (BuildContext context, WidgetRef ref, child) {
          final authState = ref.watch(authStateStraem);
          final existingProducts = ref.watch(productRow);
          final validators = ref.watch(validatorProvider);
          final user = authState.value;
          final storeDataAsync = ref.watch(getStore(user?.uid ?? ''));

          // Sync product category with store category if empty
          ref.listen(getStore(user?.uid ?? ''), (previous, next) {
            if (next.hasValue && next.value!.isNotEmpty) {
              final storeData = next.value!.first;
              final storeCategory = storeData.categories;
              if (storeCategory.isNotEmpty &&
                  ref.read(productPro).productType.isEmpty) {
                // Defer to avoid MouseTracker re-entrancy issues
                Future.microtask(() {
                  if (context.mounted) {
                    ref.read(productPro).changeProductType(storeCategory);
                  }
                });
              }
            }
          });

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
                            GoRouter.of(context).go('/SignInPage');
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
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 24),
                            sliver: SliverList(
                              delegate: SliverChildListDelegate([
                                const SizedBox(height: 8),
                                MyTextfiled(
                                  color: validators.isProductNameValid
                                      ? Theme.of(context).colorScheme.secondary
                                      : Theme.of(context).colorScheme.error,
                                  validator: (value) =>
                                      validators.validateProductName(value!),
                                  labelText: ref.l((l) => l.productName) ??
                                      'Product Name *',
                                  hintText: ref.l((l) => l.productName) ??
                                      'Enter product name',
                                  controller: _name,
                                  onChanged: (value) {
                                    // Handle normalization if needed, but we use the controller text for submission
                                  },
                                ),
                                const SizedBox(height: 16),
                                MyTextfiled(
                                  color: validators.isDescriptionValid
                                      ? Theme.of(context).colorScheme.secondary
                                      : Theme.of(context).colorScheme.error,
                                  validator: (value) =>
                                      validators.validateDescription(value!),
                                  labelText:
                                      ref.l((l) => l.productDescription) ??
                                          'Description *',
                                  hintText: ref.l((l) => l.enterDescription) ??
                                      'Tell us about the product',
                                  maxLines: 3,
                                  controller: _description,
                                  onChanged: (value) {
                                    // Handle normalization if needed
                                  },
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: MyTextfiled(
                                        color: validators.isPriceValid
                                            ? Theme.of(context)
                                                .colorScheme
                                                .secondary
                                            : Theme.of(context)
                                                .colorScheme
                                                .error,
                                        validator: (value) =>
                                            validators.validatePrice(value!),
                                        labelText:
                                            ref.l((l) => l.price) ?? 'Price *',
                                        hintText: '0.00',
                                        controller: _price,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: MyTextfiled(
                                        color: validators.isQuantityValid
                                            ? Theme.of(context)
                                                .colorScheme
                                                .secondary
                                            : Theme.of(context)
                                                .colorScheme
                                                .error,
                                        validator: (value) =>
                                            validators.validateQuantity(value!),
                                        labelText: ref.l((l) => l.quantity) ??
                                            'Quantity *',
                                        hintText: '1',
                                        controller: _quantity,
                                        keyboardType: TextInputType.number,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),
                                const ProDrop(),
                                const SizedBox(height: 24),
                                SwitchListTile(
                                  title: const Text('Special Offer'),
                                  subtitle: const Text(
                                      'Highlight this product with a badge'),
                                  value: _hasOffer,
                                  onChanged: (v) =>
                                      setState(() => _hasOffer = v),
                                ),
                                if (_hasOffer)
                                  MyTextfiled(
                                    labelText: 'Offer Text',
                                    hintText: 'e.g., 20% OFF',
                                    controller: _offerController,
                                  ),
                                const SizedBox(height: 24),
                                MediaUploader(
                                  key: ValueKey('media_$_mediaKey'),
                                  storageFolder: 'product-images',
                                  onMediaSelected: (path, name, isVideo) {
                                    setState(() {
                                      _cachedMediaPath = path;
                                      _cachedFileName = name;
                                      _isVideo = isVideo;
                                    });
                                  },
                                  onUploadSuccess: (url) {
                                    setState(() => _uploadedImageUrl = url);
                                  },
                                ),
                                const SizedBox(height: 32),
                                CloudButton(
                                  isPrimary: true,
                                  state: _isLoading
                                      ? CloudButtonState.processing
                                      : CloudButtonState.idle,
                                  progress: _isLoading ? _uploadProgress : null,
                                  name: ref.l((l) => l.addProduct) ??
                                      'Save Product',
                                  onPressed: () async {
                                    if (_isLoading) return;

                                    final user =
                                        ref.read(authStateStraem).value;
                                    final snap = ref
                                        .read(getStore(user?.uid ?? ''))
                                        .value;
                                    final storeData =
                                        (snap != null && snap.isNotEmpty)
                                            ? snap.first
                                            : null;
                                    final storeCategory =
                                        storeData?.categories ?? '';

                                    _triggerAllValidation(validators);
                                    if (_validateForm(validators)) {
                                      setState(() => _isLoading = true);
                                      try {
                                        final createdProduct =
                                            await _handleSubmit(
                                                null, storeCategory);
                                        _showFeedback(
                                            ref.l((l) => l
                                                    .productSavedSuccessfully) ??
                                                'Product saved!',
                                            true);
                                        _clearForm();
                                        if (context.mounted) {
                                          await Future<void>.delayed(
                                            const Duration(milliseconds: 250),
                                          );
                                        }
                                        if (context.mounted) {
                                          context.push(
                                            '/EditProduct',
                                          );
                                        }
                                      } catch (e) {
                                        _showFeedback('Error: $e', false);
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

  Future<ProductModel> _handleSubmit(dynamic _, String storeCategory) async {
    final user = ref.read(authStateStraem).value;
    if (user == null) throw Exception('User not authenticated');

    final stores = ref.read(getStore(user.uid)).value;
    if (stores == null || stores.isEmpty) {
      throw Exception('Store not found. Please complete business setup first.');
    }

    final storeData = stores.first;
    final storeId = storeData.id;
    final storeName = storeData.businessName;
    final storePhoto = storeData.photoUrl;
    final storeCategoryVal = storeData.categories;
    final lat = storeData.latitude;
    final lng = storeData.longitude;

    String? photoUrl;
    if (_cachedMediaPath != null && _cachedFileName != null) {
      photoUrl = await MediaUploaderHelper.uploadToSupabaseStorage(
        localPath: _cachedMediaPath!,
        fileName: _cachedFileName!,
        bucketName: 'product-images',
        onProgress: (p) => setState(() => _uploadProgress = p / 100),
      );
    }

    final productRepo = ref.read(productRepositoryProvider);
    final productId = const Uuid().v4();

    // Get product type (category) from the provider that ProDrop updates
    final manager = ref.read(productPro);
    final selectedCategory = manager.productType;

    // Priority:
    // 1. Manually selected category in ProDrop
    // 2. Store's main category
    // 3. Fallback to 'General'
    String finalCategory = selectedCategory.trim();
    if (finalCategory.isEmpty) {
      finalCategory = storeCategoryVal.toString().trim();
    }
    if (finalCategory.isEmpty) {
      finalCategory = 'General';
    }

    // Resolve type based on the store's properties
    // Favor the explicit product_type field if the store has it, otherwise resolve from main store category
    String typeStr = storeData.productType.toUpperCase();
    if (typeStr != 'DELIVERY' && typeStr != 'IN_STORE') {
      final type = resolveProductType(storeCategoryVal);
      typeStr = type == ProductType.delivery ? 'DELIVERY' : 'IN_STORE';
    }

    AppLogger.info(
        'Saving product with category: $finalCategory and type: $typeStr');

    final now = DateTime.now();
    final product = ProductModel(
      id: productId,
      storeId: storeId,
      name: _name.text,
      description: _description.text,
      price: double.tryParse(_price.text) ?? 0.0,
      quantity: int.tryParse(_quantity.text) ?? 0,
      category: finalCategory,
      productType: typeStr,
      photoUrl: photoUrl,
      storeName: storeName,
      storePhotoUrl: storePhoto,
      latitude: lat,
      longitude: lng,
      hasOffer: _hasOffer,
      offerText: _offerController.text,
      createdAt: now,
      updatedAt: now,
    );

    return await productRepo.createProduct(product);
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
        _uploadProgress = 0.0;
        _mediaKey++;
      });
      ref.read(productPro).clear();
    }
  }
}
