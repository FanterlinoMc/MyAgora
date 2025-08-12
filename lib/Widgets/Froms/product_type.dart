import 'package:clowdstores/helpers/streams_providers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/change_notifiiers.dart';
import '../../providers/validator_provider.dart';
import '../button.dart';
import '../text_styles.dart';
import '../text_filed.dart';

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isSuccess ? Icons.check_circle : Icons.error_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isSuccess ? Colors.green : Colors.red,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        action: SnackBarAction(
          label: 'Dismiss',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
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
        appBar: AppBar(
          centerTitle: true,
          title: const Text(
            'Add Products Categories',
            style: TextStyle(
              fontSize: 25,
              color: Colors.white,
            ),
          ),
          backgroundColor: kIsWeb ? Colors.white : appBarColor,
        ),
        body: Center(
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Padding(
                  padding: EdgeInsets.all(15.0),
                  child: Text(
                    'Add your product Categories',
                    style: TextStyle(
                      fontSize: 25,
                      color: appBarColor,
                    ),
                  ),
                ),
                const Text(
                  'Enter at least one category to organize your products',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 20),
                MyTextfiled(
                  width: 400,
                  color: validators.isProductType0Valid
                      ? Colors.green
                      : appBarColor,
                  validator: (value) =>
                      validators.validateProductType(value!, 0),
                  controller: _productTypeController0,
                  onChanged: (value) => product.changeProductType0(value),
                  labelText: 'First Product category *',
                  hintText: 'Ex: SmartPhones',
                ),
                MyTextfiled(
                  width: 400,
                  color: validators.isProductType1Valid
                      ? Colors.green
                      : appBarColor,
                  validator: (value) =>
                      validators.validateProductType(value!, 1),
                  controller: _productTypeController1,
                  onChanged: (value) => product.changeProductType1(value),
                  labelText: 'Second Product category (Optional)',
                  hintText: 'Ex: Accessories',
                ),
                MyTextfiled(
                  width: 400,
                  color: validators.isProductType2Valid
                      ? Colors.green
                      : appBarColor,
                  validator: (value) =>
                      validators.validateProductType(value!, 2),
                  controller: _productTypeController2,
                  onChanged: (value) => product.changeProductType2(value),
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
                            ref.invalidate(productRow);
                            if (context.mounted) {

                              context.go('/Profile');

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
    });
  }

  bool _validateForm(ValidatorProvider validators) {
    return validators.isProductType0Valid &&
        validators.isProductType1Valid &&
        validators.isProductType2Valid;
  }
}







