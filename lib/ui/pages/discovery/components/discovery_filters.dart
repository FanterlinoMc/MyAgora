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
          _buildCategoryFilter(context),
          const SizedBox(height: 16),

          // Price Range Filter
          _buildPriceRangeFilter(context),
          const SizedBox(height: 16),

          // Location Filter
          _buildLocationFilter(context),
        ],
      ),
    );
  }

  Widget _buildCategoryFilter(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Product Type',
          style: labelStyle.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: CloudStreams.getProductCategories(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(
                'Error loading categories',
                style: bodyMedium.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              );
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

            final theme = Theme.of(context);
            final cs = theme.colorScheme;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categoryList.map((category) {
                final isSelected = selectedCategory == category;
                return ChoiceChip(
                  label: Text(
                    category,
                    style: bodySmall.copyWith(
                      color: isSelected ? cs.onPrimary : cs.onSurface,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected) {
                      onCategoryChanged(category);
                    }
                  },
                  backgroundColor: cs.surfaceContainerHighest,
                  selectedColor: cs.primary,
                  side: BorderSide(
                    color: isSelected ? cs.primary : cs.outline,
                  ),
                  shape: const StadiumBorder(),
                  elevation: isSelected ? 2 : 0,
                  pressElevation: 4,
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildPriceRangeFilter(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Price Range',
          style: labelStyle.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Builder(builder: (context) {
          return RangeSlider(
            values: priceRange,
            min: 0,
            max: 10000,
            divisions: 100,
            labels: RangeLabels(
              '${priceRange.start.round()} EGP',
              '${priceRange.end.round()} EGP',
            ),
            onChanged: onPriceRangeChanged,
            activeColor: cs.primary,
            inactiveColor: cs.outline,
          );
        }),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${priceRange.start.round()} EGP',
              style: bodySmall.copyWith(color: cs.onSurface),
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              textScaleFactor: 1.0,
            ),
            Text(
              '${priceRange.end.round()} EGP',
              style: bodySmall.copyWith(color: cs.onSurface),
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              textScaleFactor: 1.0,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLocationFilter(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Location',
          style: labelStyle.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: CloudStreams.getStoreLocations(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(
                'Error loading locations',
                style: bodyMedium.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              );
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

            final theme = Theme.of(context);
            final cs = theme.colorScheme;
            return DropdownButtonFormField<String>(
              value: selectedLocation,
              decoration: InputDecoration(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: cs.outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: cs.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: cs.primary, width: 2),
                ),
                filled: true,
                fillColor: cs.surface,
              ),
              items: locationList.map((location) {
                return DropdownMenuItem(
                  value: location,
                  child: Text(
                    location,
                    style: bodyMedium.copyWith(color: cs.onSurface),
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
