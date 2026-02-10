import 'package:Myagoraz/Widgets/adaptive_appbar.dart';
import 'package:Myagoraz/helpers/streams_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/text_normalizer.dart';
import '../../providers/validator_provider.dart';
import '../button.dart';
import '../text_filed.dart';
import '../../helpers/snackbar_helper.dart';
import '../../core/utils/store_type_resolver.dart' as resolver;
import '../../systems/providers.dart';

class ProductType extends StatefulWidget {
  const ProductType({super.key});

  @override
  State<ProductType> createState() => _ProductTypeState();
}

class _ProductTypeState extends State<ProductType> {
  final TextEditingController _productTypeController0 = TextEditingController();
  final TextEditingController _productTypeController1 = TextEditingController();
  final TextEditingController _productTypeController2 = TextEditingController();
  bool _isLoading = false;

  void _showFeedback(BuildContext context, String message, bool isSuccess) {
    if (isSuccess) {
      SnackBarHelper.success(context, message);
    } else {
      SnackBarHelper.error(context, message);
    }
  }

  void _clearForm() {
    _productTypeController0.clear();
    _productTypeController1.clear();
    _productTypeController2.clear();
  }

  @override
  void dispose() {
    _productTypeController0.dispose();
    _productTypeController1.dispose();
    _productTypeController2.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      final product = ref.watch(productTypePro);
      final validators = ref.read(validatorProvider);

      return Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: Theme.of(context).colorScheme.surface,
        appBar: AdaptiveAppBar(
          centerTitle: true,
          title: Column(
            children: [
              Text(
                'Step 3 of 3: Product Categories',
                style: TextStyle(
                  fontSize: 20,
                  color: Theme.of(context).colorScheme.onPrimary,
                ),
              ),
              Text(
                'You\'re almost finished!',
                style: TextStyle(
                  fontSize: 12,
                  color:
                      Theme.of(context).colorScheme.onPrimary.withOpacity(0.8),
                ),
              ),
            ],
          ),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
        body: KeyboardVisibilityBuilder(
          builder: (context, isKeyboardVisible) {
            return AnimatedPadding(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom),
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(15.0),
                        child: Text(
                          'Add your product Categories',
                          style: TextStyle(
                            fontSize: 25,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                      Text(
                        'Enter at least one category to organize your products',
                        style: TextStyle(
                          fontSize: 14,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.6),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Product Separation Feedback
                      Consumer(builder: (context, ref, _) {
                        final category =
                            ref.watch(selectedCategoryProvider) ?? '';
                        final type = resolver.resolveProductType(category);
                        final isDelivery =
                            type == resolver.ProductType.delivery;

                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: isDelivery
                                ? Colors.blue.withOpacity(0.1)
                                : Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isDelivery
                                  ? Colors.blue.withOpacity(0.3)
                                  : Colors.orange.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isDelivery
                                    ? Icons.local_shipping_rounded
                                    : Icons.store_rounded,
                                size: 16,
                                color: isDelivery ? Colors.blue : Colors.orange,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                isDelivery
                                    ? 'Delivery Store Model'
                                    : 'In-Store Model',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color:
                                      isDelivery ? Colors.blue : Colors.orange,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                      const SizedBox(height: 12),
                      MyTextfiled(
                        width: 400,
                        color: validators.isProductType0Valid
                            ? Theme.of(context).colorScheme.secondary
                            : Theme.of(context).colorScheme.error,
                        validator: (value) =>
                            validators.validateProductType(value!, 0),
                        controller: _productTypeController0,
                        //    onChanged: (value) => product.changeProductType0(value),
                        onChanged: (value) {
                          final normalizedName =
                              TextNormalizer.normalizeForStorage(value);
                          product.changeProductType0(normalizedName);
                        },
                        labelText: 'First Product category *',
                        hintText: 'Ex: SmartPhones',
                      ),
                      MyTextfiled(
                        width: 400,
                        color: validators.isProductType1Valid
                            ? Theme.of(context).colorScheme.secondary
                            : Theme.of(context).colorScheme.error,
                        validator: (value) =>
                            validators.validateProductType(value!, 1),
                        controller: _productTypeController1,
                        //    onChanged: (value) => product.changeProductType1(value),
                        onChanged: (value) {
                          final normalizedName =
                              TextNormalizer.normalizeForStorage(value);
                          product.changeProductType1(normalizedName);
                        },
                        labelText: 'Second Product category (Optional)',
                        hintText: 'Ex: Accessories',
                      ),
                      MyTextfiled(
                        width: 400,
                        color: validators.isProductType2Valid
                            ? Theme.of(context).colorScheme.secondary
                            : Theme.of(context).colorScheme.error,
                        validator: (value) =>
                            validators.validateProductType(value!, 2),
                        controller: _productTypeController2,
                        //onChanged: (value) => product.changeProductType2(value),
                        onChanged: (value) {
                          final normalizedName =
                              TextNormalizer.normalizeForStorage(value);
                          product.changeProductType2(normalizedName);
                        },
                        labelText: 'Third Product category (Optional)',
                        hintText: 'Ex: Laptops',
                      ),
                      const SizedBox(height: 20),
                      if (_isLoading)
                        const Padding(
                          padding: EdgeInsets.all(16.0),
                          child: CircularProgressIndicator(),
                        )
                      else
                        // What's Next Hint
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: Text(
                              'Next: Access your Dashboard & List products',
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
                        name: 'Save Categories',
                        // color:
                        // _validateForm(validators) ? Colors.green : appBarColor,
                        onPressed: () async {
                          if (_validateForm(validators)) {
                            setState(() => _isLoading = true);
                            try {
                              await product.createProductType();
                              _showFeedback(
                                context,
                                'Categories saved successfully!',
                                true,
                              );
                              _clearForm();
                              if (context.mounted) {
                                ref.invalidate(getStoreProductCategories);
                                if (context.mounted) {
                                  context.go('/');
                                }
                              }
                            } catch (e) {
                              _showFeedback(
                                context,
                                'Error saving categories: ${e.toString()}',
                                false,
                              );
                            } finally {
                              if (context.mounted) {
                                setState(() => _isLoading = false);
                              }
                            }
                          } else {
                            _showFeedback(
                              context,
                              'Please enter at least one category',
                              false,
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      );
    });
  }

  bool _validateForm(ValidatorProvider validators) {
    return validators.isProductType0Valid &&
        validators.isProductType1Valid &&
        validators.isProductType2Valid;
  }
}
