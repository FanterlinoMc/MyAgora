import 'package:cache_manager/cache_manager.dart';
// import 'package:cloud_firestore/cloud_firestore.dart'; // DEPRECATED - Use Supabase
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/change_notifiiers.dart';
import '../helpers/streams_providers.dart';
import '../helpers/text_normalizer.dart';
import '../providers/product_provider.dart';
import 'text_styles.dart';

class ProDrop extends StatefulWidget {
  final String pro;
  const ProDrop({
    super.key,
    this.pro = 'Selcet',
    //  required this.storeId,
  });

  @override
  State<ProDrop> createState() => _ProDropState();
}

class _ProDropState extends State<ProDrop> {
  dynamic selectedType;

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: ((context, ref, child) {
        final productT = ref.watch(getStoreProductCategories);
        final productProvider = ref.watch(productPro);
        final currentType = productProvider.productType;

        return productT.when(
            data: (QuerySnapshot value) {
              if (value.docs.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Center(
                    child: Text(
                      'Please set up product categories in your store profile first.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                );
              }
              final data = value.docs[0].data() as Map<String, dynamic>;
              final mainCategory = data['category'] ?? data['categories'] ?? '';
              
              List productTypeList = data.keys
                  .where(
                      (k) => k.startsWith('productType') && k != 'productType')
                  .map((k) => data[k]?.toString())
                  .where((v) => v != null && v.isNotEmpty)
                  .cast<String>()
                  .toSet()
                  .toList();

              // If no custom types found, use main category and some defaults
              if (productTypeList.isEmpty) {
                if (mainCategory.isNotEmpty) {
                  productTypeList.add(mainCategory);
                  // Add some generic defaults based on common usage
                  productTypeList.addAll(['General', 'New Arrivals', 'Featured']);
                } else {
                  productTypeList.addAll(['General', 'Delivery', 'In-Store']);
                }
              }
              
              productTypeList = productTypeList.toSet().toList()..sort();

              // Ensure the current selection exists in the list or add it if it's not there but not empty
              if (currentType.isNotEmpty &&
                  !productTypeList.contains(currentType)) {
                productTypeList.add(currentType);
              }

              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Product Type',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.8),
                          ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 60,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceVariant
                            .withOpacity(0.2),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Theme.of(context)
                              .colorScheme
                              .outlineVariant
                              .withOpacity(0.3),
                        ),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          icon: Icon(Icons.keyboard_arrow_down_rounded,
                              color: Theme.of(context).colorScheme.primary),
                          style: Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                          items: productTypeList
                              .map<DropdownMenuItem<String>>(
                                (value) => DropdownMenuItem<String>(
                                  value: value.toString(),
                                  child: Text(
                                    value.toString(),
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (selectedtype) {
                            if (selectedtype != null) {
                              final normalizedType =
                                  TextNormalizer.normalizeForStorage(
                                      selectedtype);
                              WriteCache.setString(
                                  key: 'proType', value: normalizedType);
                              productProvider.changeProductType(normalizedType);
                            }
                          },
                          value: currentType.isNotEmpty ? currentType : null,
                          hint: Text(
                            'Select Product Type',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface
                                      .withOpacity(0.3),
                                ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (value, erorr) {
              return const Center(
                child: Text('Erorr'),
              );
            });
      }),
    );
  }
}
