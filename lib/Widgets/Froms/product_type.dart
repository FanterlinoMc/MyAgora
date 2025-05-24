import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/change_notifiiers.dart';

import '../../providers/validator_provider.dart';
import '../button.dart';
import '../text-styles.dart';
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
      final product = ref.watch(productPro);
      final validators = ref.read(validatorProvider);

      return Scaffold(
        appBar: AppBar(
          centerTitle: true,
          title: const Text(
            "Add Products Categories",
            style: TextStyle(
              fontSize: 25,
              color: Colors.white,
            ),
          ),
          backgroundColor: kIsWeb ? Colors.white : appBarColor,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Padding(
                padding: EdgeInsets.all(15.0),
                child: Text(
                  "Add your product Categories",
                  style: TextStyle(
                    fontSize: 25,
                    color: appBarColor,
                  ),
                ),
              ),
              MyTextfiled(
                width: 400,
                color:
                    validators.isProductType0Valid ? Colors.green : appBarColor,
                validator: (value) => validators.validateProductType(value!, 0),
                controller: _productTypeController0,
                onChanged: (value) => product.changeProductType0(value),
                labelText: "First Product category",
                hintText: "Ex: SmartPhones",
              ),
              MyTextfiled(
                width: 400,
                color:
                    validators.isProductType1Valid ? Colors.green : appBarColor,
                validator: (value) => validators.validateProductType(value!, 1),
                controller: _productTypeController1,
                onChanged: (value) => product.changeProductType1(value),
                labelText: "Second Product category",
                hintText: "Ex: Accessories",
              ),
              MyTextfiled(
                width: 400,
                color:
                    validators.isProductType2Valid ? Colors.green : appBarColor,
                validator: (value) => validators.validateProductType(value!, 2),
                controller: _productTypeController2,
                onChanged: (value) => product.changeProductType2(value),
                labelText: "Third Product category",
                hintText: "Ex: Laptops",
              ),
              CloudButton(
                name: "Done",
                onPressed: () {
                  if (_validateForm(validators)) {
                    product.createProductType();
                    context.go('/');
                  }
                },
              ),
            ],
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
