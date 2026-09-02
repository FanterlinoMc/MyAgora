import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../services/supabase/realtime/supabase_realtime_service.dart';

import '../../../Widgets/empty_states.dart';
import '../../../Widgets/guidance_bar.dart';
import '../../../Widgets/state_builders.dart';
import '../../../Widgets/text_styles.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';
import 'components/discovery_filters.dart';
import 'components/product_grid.dart';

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
    final l = AppLocalizations.of(context)!;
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
                  message: l
                      .discoverUniqueLocalStoresNearbyUseFiltersToFindExactlyWhatYouNeed,
                  icon: Icons.tips_and_updates_outlined,
                  actionLabel: l.viewMap,
                  onAction: () => context.push('/NearMe'),
                ),

              // Products
              Expanded(
                child: AsyncValueBuilder<List<Map<String, dynamic>>>(
                  value: productsAsync,
                  data: (items) {
                    if (items.isEmpty) {
                      return Center(child: EmptyStates.noProducts(context, false));
                    }

                    return ProductGrid(products: items);
                  },
                  error: (error, stack) => EmptyStates.noProducts(
                    context,
                    false,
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
        suffixIcon: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // REAL-TIME INDICATOR
            _buildRealtimeStatus(colorScheme),
            if (_searchController.text.isNotEmpty)
              IconButton(
                icon: Icon(
                  Icons.clear,
                  color: colorScheme.onSurfaceVariant,
                  size: isSmallScreen ? 20 : 24,
                ),
                onPressed: _clearSearch,
                padding: EdgeInsets.all(isSmallScreen ? 8 : 12),
                constraints: const BoxConstraints(),
              ),
          ],
        ),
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
            ref.l((localizations) => localizations.filters),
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

  Widget _buildRealtimeStatus(ColorScheme colorScheme) {
    final statusAsync = ref.watch(realtimeStatusProvider);
    
    return statusAsync.when(
      data: (status) {
        Color statusColor;
        String label;
        bool pulse;

        if (status == RealtimeSubscribeStatus.subscribed) {
          statusColor = colorScheme.primary;
          label = 'LIVE';
          pulse = true;
        } else {
          statusColor = colorScheme.error;
          label = 'OFFLINE';
          pulse = false;
        }

        return Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: statusColor.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              if (pulse) _LivePulseDot(color: statusColor)
              else Container(width: 6, height: 6, decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  color: statusColor,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        );
      },
      loading: () => Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.orange.withOpacity(0.1),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text('...', style: TextStyle(fontSize: 9)),
      ),
      error: (_, __) => const SizedBox.shrink(),
    );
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
      final dyn = raw as dynamic;
      final maybe = dyn.toMap?.call();
      if (maybe is Map<String, dynamic>) return maybe;
    } catch (_) {}
    return <String, dynamic>{};
  }
}

class _LivePulseDot extends StatefulWidget {
  final Color color;
  const _LivePulseDot({required this.color});

  @override
  State<_LivePulseDot> createState() => _LivePulseDotState();
}

class _LivePulseDotState extends State<_LivePulseDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.4, end: 1.0).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _animation,
      child: Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: widget.color.withOpacity(0.4),
              blurRadius: 4,
              spreadRadius: 2,
            ),
          ],
        ),
      ),
    );
  }
}
