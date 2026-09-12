import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Models/store.dart';
import '../../../../Widgets/state_builders.dart';
import '../../../../Widgets/text_styles.dart';
import '../../../../helpers/streams_providers.dart';
import '../../../../helpers/text_normalizer.dart';
import '../../../../l10n/app_localizations.dart';
import '../../explore/category_theme.dart';

// This widget was migrated away from Firestore types. It accepts either
// adapter snapshot-like objects or plain Map data produced by Supabase
// providers in `streams_providers.dart`.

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
    final l = AppLocalizations.of(context)!;
    final hasActiveFilters = selectedCategory != 'All' ||
        selectedLocation != 'All' ||
        priceRange.start > 0 ||
        priceRange.end < 5000 ||
        selectedSort != 'newest';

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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l.refineResults,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  if (hasActiveFilters)
                    TextButton.icon(
                      onPressed: () {
                        onCategoryChanged('All');
                        onLocationChanged('All');
                        onPriceRangeChanged(const RangeValues(0, 5000));
                        onSortChanged('newest');
                      },
                      icon: const Icon(Icons.restart_alt_rounded, size: 18),
                      label: Text(l.reset),
                    ),
                ],
              ),
              const SizedBox(height: 12),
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
    final l = AppLocalizations.of(context)!;
    final productsAsync = ref.watch(getProducts);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.categories,
          style: labelStyle.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        productsAsync.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(8.0),
              child: CircularProgressIndicator(),
            ),
          ),
          error: (error, stack) => _buildCompactError(
            context,
            l.errorLoadingCategories,
            () => ref.refresh(getProducts),
          ),
          data: (snap) {
            final docs = snap.docs;
            final Set<String> categories = {'All'};

            for (var raw in docs) {
              final data = _docData(raw);
              final productType =
                  (data['product_type'] ?? data['productType'])?.toString();
              final productCategory = data['category']?.toString();

              if (productType?.toUpperCase() != 'DELIVERY') {
                continue;
              }

              if (productCategory != null && productCategory.trim().isNotEmpty) {
                final normalized = TextNormalizer.toTitleCase(productCategory);
                if (_isValidFilter(normalized) &&
                    !_isServiceType(normalized)) {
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
                    // `onCategoryChanged` below still receives the raw
                    // `category`, so the filter keeps comparing the stored
                    // English token. A category with no translation (this
                    // list is built from whatever `products.category` holds,
                    // not from a fixed set) comes back through unchanged.
                    localizedCategoryTitle(l, category),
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
                    if (selected) onCategoryChanged(category);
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
        ),
      ],
    );
  }

  Widget _buildPriceRangeFilter(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.priceRange,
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
              '${priceRange.start.round()} ${l.egp}',
              '${priceRange.end.round()} ${l.egp}',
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
              '${priceRange.start.round()} ${l.egp}',
              style: bodySmall.copyWith(color: cs.onSurface),
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              textScaleFactor: 1.0,
            ),
            Text(
              '${priceRange.end.round()} ${l.egp}',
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
    final l = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.location,
          style: labelStyle.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        AsyncValueBuilder<List<StoreModel>>(
          value: ref.watch(allStoresLocationsProvider),
          data: (items) {
            final Set<String> locations = {'All'};
            for (var store in items) {
              final city = store.city;
              if (city.trim().isNotEmpty) {
                final normalized = TextNormalizer.toTitleCase(city);
                if (_isValidFilter(normalized)) locations.add(normalized);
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
                    if (selected) onLocationChanged(location);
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
            l.errorLoadingLocations,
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
    final l = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.sortBy,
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
          items: [
            DropdownMenuItem(
              value: 'newest',
              child: Text(l.newestFirst),
            ),
            DropdownMenuItem(
              value: 'oldest',
              child: Text(l.oldestFirst),
            ),
            DropdownMenuItem(
              value: 'price_low_high',
              child: Text(l.priceLowToHigh),
            ),
            DropdownMenuItem(
              value: 'price_high_low',
              child: Text(l.priceHighToLow),
            ),
            DropdownMenuItem(
              value: 'name_a_z',
              child: Text(l.nameAToZ),
            ),
            DropdownMenuItem(
              value: 'name_z_a',
              child: Text(l.nameZToA),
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

  bool _isServiceType(String text) {
    final normalized =
        text.toLowerCase().replaceAll('_', ' ').replaceAll('-', ' ').trim();
    return normalized == 'delivery' ||
        normalized == 'in store' ||
        normalized == 'dine in';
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

  Map<String, dynamic> _docData(dynamic raw) {
    if (raw == null) return <String, dynamic>{};
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    try {
      final dyn = raw as dynamic;
      final data = dyn.data();
      if (data is Map<String, dynamic>) return data;
      if (data is Map) return Map<String, dynamic>.from(data);
    } catch (_) {}
    try {
      // Some adapters expose a `toMap` or `map`-like property
      final dyn = raw as dynamic;
      final maybe = dyn.toMap?.call();
      if (maybe is Map<String, dynamic>) return maybe;
    } catch (_) {}
    return <String, dynamic>{};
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
