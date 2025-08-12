import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Data/fire_store_streams.dart';
import '../../../../Widgets/text_styles.dart';

class DiscoveryFilters extends ConsumerWidget {
  final String selectedCategory;
  final RangeValues priceRange;
  final String selectedLocation;
  final Function(String) onCategoryChanged;
  final Function(RangeValues) onPriceRangeChanged;
  final Function(String) onLocationChanged;

  const DiscoveryFilters({
    super.key,
    required this.selectedCategory,
    required this.priceRange,
    required this.selectedLocation,
    required this.onCategoryChanged,
    required this.onPriceRangeChanged,
    required this.onLocationChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category Filter
          _buildCategoryFilter(),
          const SizedBox(height: 16),

          // Price Range Filter
          _buildPriceRangeFilter(),
          const SizedBox(height: 16),

          // Location Filter
          _buildLocationFilter(),
        ],
      ),
    );
  }

  Widget _buildCategoryFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Product Type',
          style: labelStyle.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: CloudStreams.getProductCategories(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('Error loading categories');
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const CircularProgressIndicator();
            }

            // Extract unique categories from products
            final Set<String> categories = {'All'};
            if (snapshot.hasData) {
              for (var doc in snapshot.data!.docs) {
                final data = doc.data();
                final category = data['productType']?.toString();
                if (category != null && category.isNotEmpty) {
                  categories.add(category);
                }
              }
            }

            final categoryList = categories.toList()..sort();

            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categoryList.map((category) {
                final isSelected = selectedCategory == category;
                return FilterChip(
                  label: Text(
                    category,
                    style: bodySmall.copyWith(
                      color: isSelected ? Colors.white : darkText,
                    ),
                  ),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected) {
                      onCategoryChanged(category);
                    }
                  },
                  backgroundColor: Colors.grey[100],
                  selectedColor: appBarColor,
                  checkmarkColor: Colors.white,
                  side: BorderSide(
                    color: isSelected ? appBarColor : Colors.grey[300]!,
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildPriceRangeFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Price Range',
          style: labelStyle.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        RangeSlider(
          values: priceRange,
          min: 0,
          max: 10000,
          divisions: 100,
          labels: RangeLabels(
            '${priceRange.start.round()} EGP',
            '${priceRange.end.round()} EGP',
          ),
          onChanged: onPriceRangeChanged,
          activeColor: appBarColor,
          inactiveColor: Colors.grey[300],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${priceRange.start.round()} EGP',
              style: bodySmall.copyWith(color: lightText),
            ),
            Text(
              '${priceRange.end.round()} EGP',
              style: bodySmall.copyWith(color: lightText),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLocationFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Location',
          style: labelStyle.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: CloudStreams.getStoreLocations(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('Error loading locations');
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const CircularProgressIndicator();
            }

            // Extract unique locations from stores
            final Set<String> locations = {'All'};
            if (snapshot.hasData) {
              for (var doc in snapshot.data!.docs) {
                final data = doc.data();
                final location = data['city']?.toString();
                if (location != null && location.isNotEmpty) {
                  locations.add(location);
                }
              }
            }

            final locationList = locations.toList()..sort();

            return DropdownButtonFormField<String>(
              value: selectedLocation,
              decoration: InputDecoration(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.grey),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: appBarColor),
                ),
              ),
              items: locationList.map((location) {
                return DropdownMenuItem(
                  value: location,
                  child: Text(
                    location,
                    style: bodyMedium,
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  onLocationChanged(value);
                }
              },
            );
          },
        ),
      ],
    );
  }
}







