import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Data/fire_store_streams.dart';
import '../../../Widgets/text_styles.dart';
import '../../../helpers/app_logger.dart';
import '../../../helpers/localization_helper.dart';
import 'components/discovery_filters.dart';
import 'components/product_grid.dart';

class DiscoveryPage extends ConsumerStatefulWidget {
  const DiscoveryPage({super.key});

  @override
  ConsumerState<DiscoveryPage> createState() => _DiscoveryPageState();
}

class _DiscoveryPageState extends ConsumerState<DiscoveryPage> {
  final TextEditingController _searchController = TextEditingController();
  Stream<QuerySnapshot<Map<String, dynamic>>>? _productStream;

  // Filter states
  String _selectedCategory = 'All';
  RangeValues _priceRange = const RangeValues(0, 5000);
  String _selectedLocation = 'All';
  String _selectedSort = 'newest';
  bool _filtersExpanded = false;

  static const _debounceDelay = Duration(milliseconds: 500);
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    // Start with all products
    try {
      _productStream = CloudStreams.getAllProducts();
      AppLogger.debug('DiscoveryPage initialized with all products stream');
    } catch (e) {
      AppLogger.debug('Error initializing product stream: $e');
      _productStream = null;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _clearSearch() {
    setState(() {
      _searchController.clear();
      _productStream = CloudStreams.getAllProducts();
    });
  }

  void _onSearchChanged(String input) {
    _debounceTimer?.cancel();
    if (input.isEmpty) {
      setState(() => _productStream = CloudStreams.getAllProducts());
      return;
    }

    _debounceTimer = Timer(_debounceDelay, () {
      setState(() => _productStream = CloudStreams.getFilteredProducts(
            searchQuery: input,
            category: _selectedCategory,
            priceRange: _priceRange,
            location: _selectedLocation,
          ));
    });
  }

  void _onCategoryChanged(String category) {
    setState(() {
      _selectedCategory = category;
    });
    _applyFilters();
  }

  void _onPriceRangeChanged(RangeValues range) {
    setState(() {
      _priceRange = range;
    });
    _applyFilters();
  }

  void _onLocationChanged(String location) {
    setState(() {
      _selectedLocation = location;
    });
    _applyFilters();
  }

  void _onSortChanged(String sort) {
    setState(() {
      _selectedSort = sort;
    });
    _applyFilters();
  }

  void _applyFilters() {
    setState(() {
      if (_searchController.text.isNotEmpty) {
        _productStream = CloudStreams.getFilteredProducts(
          searchQuery: _searchController.text,
          category: _selectedCategory,
          priceRange: _priceRange,
          location: _selectedLocation,
        );
      } else {
        _productStream = CloudStreams.getFilteredProducts(
          category: _selectedCategory,
          priceRange: _priceRange,
          location: _selectedLocation,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isSearching = _searchController.text.isNotEmpty;

    AppLogger.debug(
        'DiscoveryPage build - isSearching: $isSearching, productStream: ${_productStream != null}');
    final theme = Theme.of(context);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: theme.colorScheme.background,
      appBar: AppBar(
        flexibleSpace: Padding(
          padding: EdgeInsets.only(top: kIsWeb ? 10 : 30),
          child: _buildSearchField(),
        ),
      ),
      body: AnimatedPadding(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          color: theme.colorScheme.background,
          child: Column(
            children: [
              // Expandable Filters
              _buildExpandableFilters(),

              // Products - Now scrollable
              Expanded(
                child: _productStream == null
                    ? _buildErrorState('Unable to load products')
                    : (isSearching
                        ? _buildSearchResults()
                        : _buildAllProducts()),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return TextField(
      controller: _searchController,
      cursorColor: colorScheme.primary,
      style: bodyMedium.copyWith(color: colorScheme.onSurface),
      decoration: InputDecoration(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        hintText: ref.l(
            (localizations) => localizations.searchForProductsBrandsCategories),
        hintStyle: bodyMedium.copyWith(color: colorScheme.onSurfaceVariant),
        prefixIcon: Icon(Icons.search_outlined, color: colorScheme.primary),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: Icon(Icons.clear, color: colorScheme.onSurfaceVariant),
                onPressed: _clearSearch,
              )
            : null,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        filled: true,
        fillColor: colorScheme.surface,
      ),
      onChanged: _onSearchChanged,
    );
  }

  Widget _buildExpandableFilters() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return ExpansionTile(
      initiallyExpanded: _filtersExpanded,
      onExpansionChanged: (expanded) {
        setState(() {
          _filtersExpanded = expanded;
        });
      },
      title: Row(
        children: [
          Icon(Icons.filter_list, color: colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            'Filters',
            style: headingSmall.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
          ),
          const Spacer(),
          if (_selectedCategory != 'All' || _selectedLocation != 'All')
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                ref.l((localizations) => localizations.active),
                style: bodySmall.copyWith(
                  color: colorScheme.onPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      children: [
        DiscoveryFilters(
          selectedCategory: _selectedCategory,
          priceRange: _priceRange,
          selectedLocation: _selectedLocation,
          selectedSort: _selectedSort,
          onCategoryChanged: _onCategoryChanged,
          onPriceRangeChanged: _onPriceRangeChanged,
          onLocationChanged: _onLocationChanged,
          onSortChanged: _onSortChanged,
        ),
      ],
    );
  }

  Widget _buildSearchResults() {
    return Consumer(
      builder: (context, ref, _) {
        if (_productStream == null) {
          return _buildErrorState('No product stream available');
        }

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _productStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              AppLogger.debug('Search StreamBuilder error: ${snapshot.error}');
              return _buildErrorState(
                  ref.l((localizations) => localizations.error));
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return _buildEmptyState();
            }
            // Apply client-side search filtering (case-insensitive substring match)
            final query = _searchController.text.toLowerCase();
            final filteredDocs = snapshot.data!.docs.where((doc) {
              try {
                final data = doc.data();
                final name = (data['name'] ?? '').toString().toLowerCase();
                return name.contains(query);
              } catch (_) {
                return false;
              }
            }).toList();

            if (filteredDocs.isEmpty) {
              return _buildEmptyState();
            }

            return ProductGrid(
              products: filteredDocs,
              ref: ref,
              priceRange: _priceRange,
              selectedLocation: _selectedLocation,
              selectedSort: _selectedSort,
            );
          },
        );
      },
    );
  }

  Widget _buildAllProducts() {
    return Consumer(
      builder: (context, ref, _) {
        if (_productStream == null) {
          return _buildErrorState('No product stream available');
        }

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _productStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              AppLogger.debug('StreamBuilder error: ${snapshot.error}');
              return _buildErrorState(
                  ref.l((localizations) => localizations.error));
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return _buildEmptyState();
            }

            return ProductGrid(
              products: snapshot.data!.docs,
              ref: ref,
              priceRange: _priceRange,
              selectedLocation: _selectedLocation,
              selectedSort: _selectedSort,
            );
          },
        );
      },
    );
  }

  Widget _buildErrorState(String message) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 48, color: colorScheme.error),
          const SizedBox(height: 16),
          Text(
            message,
            style: headingMedium.copyWith(
              color: colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_outlined,
              size: 48, color: colorScheme.onSurfaceVariant),
          const SizedBox(height: 16),
          Text(
            'No products found',
            style: headingMedium.copyWith(color: colorScheme.onSurface),
          ),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your search or filters',
            style: bodyMedium.copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  // Helper method to convert text to title case
  String _toTitleCase(String text) {
    if (text.isEmpty) return text;

    // Split by spaces and capitalize each word
    final words = text.toLowerCase().split(' ');
    final titleCaseWords = words.map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1);
    }).toList();

    return titleCaseWords.join(' ');
  }
}
