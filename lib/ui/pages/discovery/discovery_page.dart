import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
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
  RangeValues _priceRange = const RangeValues(0, 10000);
  String _selectedLocation = 'All';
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

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: Text(ref.l((localizations) => localizations.productDiscovery)),
        backgroundColor: appBarColor,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Search field
          Padding(
            padding: const EdgeInsets.all(16),
            child: _buildSearchField(),
          ),

          // Expandable Filters
          _buildExpandableFilters(),

          // Products - Now scrollable
          Expanded(
            child: _productStream == null
                ? _buildErrorState(ref
                    .l((localizations) => localizations.unableToLoadProducts))
                : (isSearching ? _buildSearchResults() : _buildAllProducts()),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      cursorColor: appBarColor,
      style: bodyMedium,
      decoration: InputDecoration(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        hintText: ref.l((localizations) => localizations.searcProducthHint),
        hintStyle: bodyMedium.copyWith(color: priceCardColor),
        prefixIcon: const Icon(Icons.search_outlined, color: appBarColor),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, color: appBarColor),
                onPressed: _clearSearch,
              )
            : null,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: lightGreenBackground),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: appBarColor),
        ),
      ),
      onChanged: _onSearchChanged,
    );
  }

  Widget _buildExpandableFilters() {
    return ExpansionTile(
      initiallyExpanded: _filtersExpanded,
      onExpansionChanged: (expanded) {
        setState(() {
          _filtersExpanded = expanded;
        });
      },
      title: Row(
        children: [
          Icon(Icons.filter_list, color: appBarColor),
          const SizedBox(width: 8),
          Text(
            ref.l((localizations) => localizations.filters),
            style: headingSmall.copyWith(
              fontWeight: FontWeight.bold,
              color: darkText,
            ),
          ),
          const Spacer(),
          if (_selectedCategory != 'All' || _selectedLocation != 'All')
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: appBarColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                ref.l((localizations) => localizations.active),
                style: bodySmall.copyWith(
                  color: Colors.white,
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
          onCategoryChanged: _onCategoryChanged,
          onPriceRangeChanged: _onPriceRangeChanged,
          onLocationChanged: _onLocationChanged,
        ),
      ],
    );
  }

  Widget _buildSearchResults() {
    return Consumer(
      builder: (context, ref, _) {
        if (_productStream == null) {
          return _buildErrorState(
              ref.l((localizations) => localizations.noProductStreamAvailable));
        }

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _productStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              AppLogger.debug('Search StreamBuilder error: ${snapshot.error}');
              return _buildErrorState(
                  ref.l((localizations) => localizations.errorOccurred));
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
          return _buildErrorState(
              ref.l((localizations) => localizations.noProductStreamAvailable));
        }

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _productStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              AppLogger.debug('StreamBuilder error: ${snapshot.error}');
              return _buildErrorState(
                  ref.l((localizations) => localizations.errorOccurred));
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
            );
          },
        );
      },
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
          const SizedBox(height: 16),
          Text(
            message,
            style: headingMedium,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off_outlined, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            ref.l((localizations) => localizations.noProductFound),
            style: headingMedium.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            ref.l((localizations) => localizations.tryAdjustingYourSearch),
            style: bodyMedium.copyWith(color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }
}
