import 'package:cache_manager/cache_manager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/Widgets/button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/streams_providers.dart';

class ProductSuggestonPro extends StatefulWidget {
  final String pro;
  const ProductSuggestonPro({
    super.key,
    this.pro = 'Selcet',
    //  required this.storeId,
  });

  @override
  State<ProductSuggestonPro> createState() => _ProductSuggestonPro();
}

class _ProductSuggestonPro extends State<ProductSuggestonPro> {
  dynamic selectedType;

  // Function to filter out duplicate product types
  List<String> getUniqueProductTypes(QuerySnapshot snapshot) {
    Set<String> uniqueTypes = {};

    for (var doc in snapshot.docs) {
      // Add all product types from each document to the set
      if (doc['productType0'] != null &&
          doc['productType0'].toString().isNotEmpty) {
        uniqueTypes.add(doc['productType0']);
      }
      if (doc['productType1'] != null &&
          doc['productType1'].toString().isNotEmpty) {
        uniqueTypes.add(doc['productType1']);
      }
      if (doc['productType2'] != null &&
          doc['productType2'].toString().isNotEmpty) {
        uniqueTypes.add(doc['productType2']);
      }
    }

    // Convert set back to list and sort for consistent ordering
    return uniqueTypes.toList()..sort();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: ((context, ref, child) {
        final productT = ref.watch(getProductSuggtion);
        // final productTypeChange = ref(productPro);
        return productT.when(
            data: (QuerySnapshot value) {
              // Get unique product types
              List<String> uniqueProductTypes = getUniqueProductTypes(value);

              return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: uniqueProductTypes.length,
                  itemBuilder: (BuildContext context, int index) {
                    return Padding(
                      padding: const EdgeInsets.symmetric( horizontal: 4.0,),
                      child: CloudButton(
                        isPrimary: false,
                        name: uniqueProductTypes[index],
                        onPressed: () {
                          WriteCache.setString(
                            key: 'proType',
                            value: uniqueProductTypes[index],
                          );
                          return ref.refresh(getRandomProduct);
                        },
                      ),
                    );
                  });
            },
            loading: () => const SizedBox.shrink(),
            error: (value, erorr) {
              return const Center(
                child: Text('No data available'),
              );
            });
      }),
    );
  }
}







