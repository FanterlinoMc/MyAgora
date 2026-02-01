import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Data/fire_store_streams.dart';
import '../../../Widgets/text_styles.dart';
import '../../../helpers/app_logger.dart';
import '../../../helpers/localization_helper.dart';
import 'components/discovery_filters.dart';
import 'components/product_grid.dart';
import '../../../Widgets/state_builders.dart';
import '../../../Widgets/empty_states.dart';
import '../../../helpers/error_mapper.dart';
import '../../../helpers/streams_providers.dart';
import '../../../Widgets/guidance_bar.dart';

class DiscoveryPage extends ConsumerStatefulWidget {
  const DiscoveryPage({super.key});

  @override
  ConsumerState<DiscoveryPage> createState() => _DiscoveryPageState();
}

class _DiscoveryPageState extends ConsumerState<DiscoveryPage> {
  final TextEditingController _searchController = TextEditingController();
  bool _filtersExpanded = false;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    // Synchronize search controller with provider
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _searchController.text = ref.read(discoverySearchQueryProvider);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String input) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      if (mounted) {
        ref.read(discoverySearchQueryProvider.notifier).state = input;
      }
    });
    // Trigger local build to update clear button visibility
    setState(() {});
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(discoverySearchQueryProvider.notifier).state = '';
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final productsAsync = ref.watch(discoveryProductsStreamProvider);
    final searchQuery = ref.watch(discoverySearchQueryProvider);
    final isSearching = searchQuery.isNotEmpty;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        toolbarHeight: MediaQuery.of(context).size.width < 600 ? 60 : 70,
        flexibleSpace: Padding(
          padding: EdgeInsets.only(
            top: kIsWeb
                ? 8
                : (MediaQuery.of(context).size.width < 600 ? 24 : 30),
            left: 12,
            right: 12,
          ),
          child: _buildSearchField(),
        ),
      ),
      body: AnimatedPadding(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          color: theme.colorScheme.surface,
          child: Column(
            children: [
              // Expandable Filters
              _buildExpandableFilters(),

              // Shopping Guidance - Only show on larger screens
              if (MediaQuery.of(context).size.width >= 600)
                GuidanceBar(
                  message:
                      'Discover unique local stores nearby. Tip: Use filters to find exactly what you need.',
                  icon: Icons.tips_and_updates_outlined,
                  actionLabel: 'View Map',
                  onAction: () => context.push('/NearMe'),
                ),

              // Products
              Expanded(
                child: AsyncValueBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  value: productsAsync,
                  data: (snapshot) {
                    if (snapshot.docs.isEmpty) {
                      return Center(
                        child: EmptyStates.noFeedPosts(context),
                      );
                    }

                    // Apply client-side search filtering (case-insensitive substring match)
                    // Note: We also do this even if server-side filtering is partially implemented
                    final query = searchQuery.toLowerCase();
                    final filteredDocs = snapshot.docs.where((doc) {
                      try {
                        final data = doc.data();
                        final name =
                            (data['name'] ?? '').toString().toLowerCase();
                        return name.contains(query);
                      } catch (_) {
                        return false;
                      }
                    }).toList();
                    if (filteredDocs.isEmpty) {
                      return Center(
                        child: EmptyStates.noFeedPosts(context),
                      );
                    }

                    // if (filteredDocs.isEmpty) {
                    //   return _buildEmptyState();
                    // }

                    return ProductGrid(
                      products: filteredDocs,
                      ref: ref,
                      priceRange: ref.watch(discoveryPriceRangeProvider),
                      selectedLocation: ref.watch(discoveryLocationProvider),
                      selectedSort: ref.watch(discoverySortProvider),
                    );
                  },
                  error: (error, stack) => EmptyStates.noFeedPosts(
                    context,
                    onRetry: () => ref.refresh(discoveryProductsStreamProvider),
                  ),
                ),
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
    final isSmallScreen = MediaQuery.of(context).size.width < 600;

    return TextField(
      controller: _searchController,
      cursorColor: colorScheme.primary,
      style: bodyMedium.copyWith(
        color: colorScheme.onSurface,
        fontSize: isSmallScreen ? 13 : 14,
      ),
      decoration: InputDecoration(
        contentPadding: EdgeInsets.symmetric(
          horizontal: isSmallScreen ? 12 : 16,
          vertical: isSmallScreen ? 10 : 12,
        ),
        hintText: ref.l(
            (localizations) => localizations.searchForProductsBrandsCategories),
        hintStyle: bodyMedium.copyWith(
          color: colorScheme.onSurfaceVariant,
          fontSize: isSmallScreen ? 13 : 14,
        ),
        prefixIcon: Icon(
          Icons.search_outlined,
          color: colorScheme.primary,
          size: isSmallScreen ? 20 : 24,
        ),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: Icon(
                  Icons.clear,
                  color: colorScheme.onSurfaceVariant,
                  size: isSmallScreen ? 20 : 24,
                ),
                onPressed: _clearSearch,
                padding: EdgeInsets.all(isSmallScreen ? 8 : 12),
                constraints: const BoxConstraints(),
              )
            : null,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(isSmallScreen ? 10 : 12),
          borderSide: BorderSide(color: colorScheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(isSmallScreen ? 10 : 12),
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
    final selectedCategory = ref.watch(discoveryCategoryProvider);
    final selectedLocation = ref.watch(discoveryLocationProvider);
    final priceRange = ref.watch(discoveryPriceRangeProvider);
    final selectedSort = ref.watch(discoverySortProvider);

    return ExpansionTile(
      initiallyExpanded: _filtersExpanded,
      onExpansionChanged: (expanded) {
        setState(() {
          _filtersExpanded = expanded;
        });
      },
      title: Row(
        children: [
          Icon(
            Icons.filter_list,
            color: colorScheme.primary,
            size: MediaQuery.of(context).size.width < 600 ? 20 : 24,
          ),
          SizedBox(width: MediaQuery.of(context).size.width < 600 ? 6 : 8),
          Text(
            'Filters',
            style: headingSmall.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
              fontSize: MediaQuery.of(context).size.width < 600 ? 15 : 16,
            ),
          ),
          const Spacer(),
          if (selectedCategory != 'All' || selectedLocation != 'All')
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: MediaQuery.of(context).size.width < 600 ? 6 : 8,
                vertical: MediaQuery.of(context).size.width < 600 ? 3 : 4,
              ),
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                ref.l((localizations) => localizations.active),
                style: bodySmall.copyWith(
                  color: colorScheme.onPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: MediaQuery.of(context).size.width < 600 ? 10 : 11,
                ),
              ),
            ),
        ],
      ),
      children: [
        DiscoveryFilters(
          selectedCategory: selectedCategory,
          priceRange: priceRange,
          selectedLocation: selectedLocation,
          selectedSort: selectedSort,
          onCategoryChanged: (cat) =>
              ref.read(discoveryCategoryProvider.notifier).state = cat,
          onPriceRangeChanged: (range) =>
              ref.read(discoveryPriceRangeProvider.notifier).state = range,
          onLocationChanged: (loc) =>
              ref.read(discoveryLocationProvider.notifier).state = loc,
          onSortChanged: (sort) =>
              ref.read(discoverySortProvider.notifier).state = sort,
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    final searchQuery = ref.watch(discoverySearchQueryProvider);
    return EmptyStates.noSearchResults(
      context,
      query: searchQuery.isNotEmpty ? searchQuery : null,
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
