import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Data/fire_store_streams.dart';
import '../../../../Widgets/text_styles.dart';
import '../../../../Widgets/state_builders.dart';
import '../../../../Widgets/empty_states.dart';
import '../../../../helpers/error_mapper.dart';
import '../../../../helpers/streams_providers.dart';
import '../../../../helpers/text_normalizer.dart';

class DiscoveryFilters extends ConsumerWidget {
  final String selectedCategory;
  final RangeValues priceRange;
  final String selectedLocation;
  final String selectedSort;
  final Function(String) onCategoryChanged;
  final Function(RangeValues) onPriceRangeChanged;
  final Function(String) onLocationChanged;
  final Function(String) onSortChanged;

  const DiscoveryFilters({
    super.key,
    required this.selectedCategory,
    required this.priceRange,
    required this.selectedLocation,
    required this.selectedSort,
    required this.onCategoryChanged,
    required this.onPriceRangeChanged,
    required this.onLocationChanged,
    required this.onSortChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.65,
      ),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Category Filter
              _buildCategoryFilter(context, ref),
              const SizedBox(height: 16),

              // Price Range Filter
              _buildPriceRangeFilter(context),
              const SizedBox(height: 16),

              // Location Filter
              _buildLocationFilter(context, ref),
              const SizedBox(height: 16),

              // Sort Filter
              _buildSortFilter(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryFilter(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Categories',
          style: labelStyle.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        AsyncValueBuilder<List<QueryDocumentSnapshot<Map<String, dynamic>>>>(
          value: ref.watch(allProductsStreamProvider),
          data: (docs) {
            // Extract unique categories from products
            final Set<String> categories = {'All'};
            for (var doc in docs) {
              final data = doc.data();
              final productType = data['productType']?.toString();
              final storeCategory = data['storeCategory']?.toString();

              if (productType != null && productType.trim().isNotEmpty) {
                final normalized = TextNormalizer.toTitleCase(productType);
                if (_isValidFilter(normalized)) {
                  categories.add(normalized);
                }
              }
              if (storeCategory != null && storeCategory.trim().isNotEmpty) {
                final normalized = TextNormalizer.toTitleCase(storeCategory);
                if (_isValidFilter(normalized)) {
                  categories.add(normalized);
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
                return FilterChip(
                  showCheckmark: false,
                  label: Text(
                    category,
                    style: bodySmall.copyWith(
                      color: isSelected ? cs.onPrimary : cs.onSurface,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                  avatar: isSelected
                      ? Icon(Icons.check, size: 18, color: cs.onPrimary)
                      : null,
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected) {
                      onCategoryChanged(category);
                    }
                  },
                  backgroundColor: cs.surface,
                  selectedColor: cs.primary,
                  side: BorderSide(
                    color: isSelected
                        ? Colors.transparent
                        : cs.outline.withOpacity(0.3),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                  elevation: isSelected ? 2 : 0,
                  pressElevation: 2,
                );
              }).toList(),
            );
          },
          error: (error, stack) => _buildCompactError(
            context,
            'Error loading categories',
            () => ref.refresh(allProductsStreamProvider),
          ),
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(8.0),
              child: CircularProgressIndicator(),
            ),
          ),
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
            max: 5000,
            divisions: 50,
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

  Widget _buildLocationFilter(BuildContext context, WidgetRef ref) {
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
        AsyncValueBuilder<QuerySnapshot<Map<String, dynamic>>>(
          value: ref.watch(allStoresLocationsProvider),
          data: (snapshot) {
            // Extract unique locations from stores
            final Set<String> locations = {'All'};
            for (var doc in snapshot.docs) {
              final data = doc.data();
              final city = data['city']?.toString();
              if (city != null && city.trim().isNotEmpty) {
                final normalized = TextNormalizer.toTitleCase(city);
                if (_isValidFilter(normalized)) {
                  locations.add(normalized);
                }
              }
            }

            final locationList = locations.toList()..sort();
            final theme = Theme.of(context);
            final cs = theme.colorScheme;

            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: locationList.map((location) {
                final isSelected = selectedLocation == location;
                return FilterChip(
                  showCheckmark: false,
                  label: Text(
                    location,
                    style: bodySmall.copyWith(
                      color: isSelected ? cs.onPrimary : cs.onSurface,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                  avatar: isSelected
                      ? Icon(Icons.check, size: 16, color: cs.onPrimary)
                      : null,
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected) {
                      onLocationChanged(location);
                    }
                  },
                  backgroundColor: cs.surface,
                  selectedColor: cs.primary,
                  side: BorderSide(
                    color: isSelected
                        ? Colors.transparent
                        : cs.outline.withOpacity(0.3),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                  elevation: isSelected ? 2 : 0,
                  pressElevation: 2,
                );
              }).toList(),
            );
          },
          error: (error, stack) => _buildCompactError(
            context,
            'Error loading locations',
            () => ref.refresh(allStoresLocationsProvider),
          ),
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(8.0),
              child: CircularProgressIndicator(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSortFilter(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sort By',
          style: labelStyle.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: selectedSort,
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
          items: const [
            DropdownMenuItem(
              value: 'newest',
              child: Text('Newest First'),
            ),
            DropdownMenuItem(
              value: 'oldest',
              child: Text('Oldest First'),
            ),
            DropdownMenuItem(
              value: 'price_low_high',
              child: Text('Price: Low to High'),
            ),
            DropdownMenuItem(
              value: 'price_high_low',
              child: Text('Price: High to Low'),
            ),
            DropdownMenuItem(
              value: 'name_a_z',
              child: Text('Name: A to Z'),
            ),
            DropdownMenuItem(
              value: 'name_z_a',
              child: Text('Name: Z to A'),
            ),
          ],
          onChanged: (value) {
            if (value != null) {
              onSortChanged(value);
            }
          },
        ),
      ],
    );
  }

  bool _isValidFilter(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;

    // Filter out obvious noise and testing data
    final lower = trimmed.toLowerCase();
    const noise = {
      'asdf',
      'test',
      'none',
      'null',
      'undefined',
      'werr',
      'qwer',
      'zxcv',
      'unknown'
    };
    if (noise.contains(lower)) return false;

    // Filter out long strings that look like IDs (no spaces, alphanumeric)
    // Most categories and cities are under 20 chars and use spaces if multi-word
    if (trimmed.length > 18 && !trimmed.contains(' ')) {
      return false;
    }

    // High entropy check: if it contains both letters and numbers and is long with no spaces
    // This is a common pattern for automatically generated IDs
    if (trimmed.length > 10 &&
        !trimmed.contains(' ') &&
        RegExp(r'[0-9]').hasMatch(trimmed) &&
        RegExp(r'[a-zA-Z]').hasMatch(trimmed)) {
      return false;
    }

    // Filter out purely numeric strings (unless they are very short categories, but unlikely)
    if (RegExp(r'^\d+$').hasMatch(trimmed) && trimmed.length > 2) {
      return false;
    }

    // Minimum length for a valid entry (avoid "a", "x", etc. unless specific)
    if (trimmed.length < 2) return false;

    return true;
  }

  Widget _buildCompactError(
    BuildContext context,
    String message,
    VoidCallback onRetry,
  ) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.warning_amber_rounded, color: cs.error, size: 24),
            const SizedBox(height: 4),
            Text(
              message,
              style: bodySmall.copyWith(color: cs.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Try Again',
                style: bodySmall.copyWith(color: cs.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
