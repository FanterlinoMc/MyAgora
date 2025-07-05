import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/Widgets/adaptive_appbar.dart';
import 'package:clowdstores/helpers/media_uploader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../helpers/change_notifiiers.dart';
import '../../helpers/streams_providers.dart';
import '../button.dart';
import '../card.dart';
import '../coming_soon.dart';
import '../product_drop.dart';
import '../text_filed.dart';

class EditProductFilds extends StatefulWidget {
  final dynamic updateProduct;
  const EditProductFilds({super.key, this.updateProduct});

  @override
  State<EditProductFilds> createState() => _EditProductFildsState();
}

class _EditProductFildsState extends State<EditProductFilds> {
  final TextEditingController _name = TextEditingController();

  final TextEditingController _description = TextEditingController();

  final TextEditingController _price = TextEditingController();

  final TextEditingController _quantity = TextEditingController();

  final TextEditingController _productTypeController = TextEditingController();
  @override
  void dispose() {
    _name.dispose();
    _description.dispose();

    _price.dispose();
    _quantity.dispose();
    _productTypeController.dispose();
    super.dispose();
  }

  // @override
  // void initState() {
  // if (widget.updateProduct != null) {
  // _name.text = widget.updateProduct["name"] ?? "";
  // _description.text = widget.updateProduct["description"] ?? "";
//
  // _price.text = widget.updateProduct["price"].toString();
  // _quantity.text = widget.updateProduct["quantity"].toString();
  // _productTypeController.text = widget.updateProduct["productType"] ?? "";
  // } else {
  // _name.text = "";
  // _description.text = "";
//
  // _price.text = "";
  // _quantity.text = "";
  // _productTypeController.text = "";
  // }
  // super.initState();
  // }
//
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AdaptiveAppBar(),
      body: Consumer(
        builder: (BuildContext context, ref, child) {
          final product = ref.read(productPro);
          final productType = ref.watch(getProductDetail);
          final router = ref.read(cacheState.notifier);

          return productType.when(
              data: (QuerySnapshot value) {
                final data = value.docs[0];
                final docId = data.id;
                final originalData = data.data() as Map<String, dynamic>;
                _name.text = originalData["name"] ?? "";
                _description.text = originalData["description"] ?? "";
                _price.text = originalData["price"] != null
                    ? originalData["price"].toString()
                    : "";
                _quantity.text = originalData["quantity"].toString() ?? "";
                _productTypeController.text = originalData["productType"] ?? "";

                final requiredFields = [
                  'name',
                  'description',
                  'photoUrl',
                  'storeId',
                  'productId'
                ];
                final missingFields = requiredFields
                    .where((field) =>
                        data[field] == null ||
                        (data[field] is String &&
                            (data[field] as String).isEmpty))
                    .toList();

                if (missingFields.isNotEmpty) {
                  return CloudCard(
                    width: 120,
                    height: 100,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.warning, color: Colors.red, size: 40),
                        const SizedBox(height: 8),
                        const Text(
                          'Incomplete product data!',
                          style: TextStyle(
                              color: Colors.red, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Missing: ${missingFields.join(', ')}',
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () {
                            // Optionally, navigate to edit page for this product
                            router.chanageCollectionName(data["storeId"]);
                            router.chanageDocId(data["productId"]);
                            router.routeSates();
                            context.push('/EditProductFilds', extra: data);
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
                                  labelText: "Name",
                                  hintText: "Name",
                                  controller: _name,
                                  onChanged: (value) =>
                                      product.changeName(value),
                                ),
                                MyTextfiled(
                                  labelText: "description",
                                  hintText: "description",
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
                                  labelText: "price",
                                  hintText: "price",
                                ),
                                const SizedBox(
                                  height: 30,
                                ),
                                MyTextfiled(
                                  keyboardType: TextInputType.number,
                                  controller: _quantity,
                                  onChanged: (value) =>
                                      product.changeQuantity(value),
                                  labelText: "quantity",
                                  hintText: "quantity",
                                ),
                                const ProDrop(),
                                Container(height: 20),
                                // Example usage in a widget
                                MediaUploader(
                                  updateUpload: data["photoUrl"],
                                  storageFolder: 'products',
                                  onUploadSuccess: (String url) {
                                    product.uploadPhoto(url);
                                    // Handle the download URL
                                    print('File uploaded: $url');
                                  },
                                  maxFileSizeMB: 10.0,
                                  allowedExtensions: const [
                                    'jpg',
                                    'jpeg',
                                    'png',
                                    'gif'
                                  ],
                                ),
                                // CloudButton(
                                //   name: "Pick an Image",
                                //   onPressed: () {
                                //     // product.changePhoto() ??
                                //     //     product.changePhoto(
                                //     //         value: data[
                                //     //             "storephotoUrl"]);
                                //   },
                                // ),
                                const SizedBox(height: 12),
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: CloudButton(
                                    isPrimary: false,
                                    name: "Save Product",
                                    onPressed: () async {
                                      Map<String, dynamic> updateData = {};

                                      if (_name.text !=
                                          (originalData["name"] ?? "")) {
                                        updateData["name"] = _name.text;
                                      }
                                      if (_description.text !=
                                          (originalData["description"] ?? "")) {
                                        updateData["description"] =
                                            _description.text;
                                      }
                                      if (_price.text !=
                                          (originalData["price"] ?? "")) {
                                        updateData["price"] = _price.text;
                                      }
                                      if (_quantity.text !=
                                          (originalData["quantity"] ?? "")) {
                                        updateData["quantity"] = _quantity.text;
                                      }
                                      if (_productTypeController.text !=
                                          (originalData["productType"] ?? "")) {
                                        updateData["productType"] =
                                            _productTypeController.text;
                                      }
                                      // Add other fields as needed, e.g. photoUrl, etc.

                                      // If you want to allow updating the photoUrl, add logic here
                                      // if (newPhotoUrl != (originalData["photoUrl"] ?? "")) {
                                      //   updateData["photoUrl"] = newPhotoUrl;
                                      // }

                                      if (updateData.isNotEmpty) {
                                        await FirebaseFirestore.instance
                                            .collection("product")
                                            .doc(data["storeId"])
                                            .collection("product")
                                            .doc(data["productId"])
                                            .update(updateData);

                                        // Show feedback
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                  'Product updated successfully!'),
                                              backgroundColor: Colors.green,
                                            ),
                                          );
                                        }
                                      }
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
              error: (value, stack) => const Center(child: Text("Error")));
        },
      ),
    );
  }
}
