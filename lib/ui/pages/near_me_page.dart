import 'dart:async';

import 'package:cache_manager/cache_manager.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/Data/fire_store_streams.dart';
import 'package:clowdstores/helpers/change_notifiiers.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';
import '../../providers/store_porvider.dart';

const double _kInitialZoom = 16.4746;
const LatLng _kInitialPosition = LatLng(29.9712422, 31.2740701);

class NearMe extends ConsumerStatefulWidget {
  const NearMe({super.key});

  @override
  ConsumerState<NearMe> createState() => _NearMeState();
}

class _NearMeState extends ConsumerState<NearMe>
    with SingleTickerProviderStateMixin {
  // Controllers
  late final TextEditingController _searchController;
  final _controller = Completer<GoogleMapController>();
  GoogleMapController? _mapController;
  bool _mapReady = false;
  Timer? _mapReadyTimeout;
  bool _mapFailed = false;
  int _mapInstanceId = 0;

  // State management
  final ValueNotifier<DocumentSnapshot?> _selectedStore = ValueNotifier(null);
  final ValueNotifier<bool> _isSearching = ValueNotifier(false);
  final ValueNotifier<String> _sortBy = ValueNotifier('recommended');
  final ValueNotifier<String> _selectedCategory = ValueNotifier('all');
  final ValueNotifier<bool> _mobileShowList = ValueNotifier(true);

  // Search and filter state
  Stream<QuerySnapshot>? _searchResults;
  String _searchQuery = '';
  final List<DocumentSnapshot> _filteredStores = [];

  // Cache marker icon
  BitmapDescriptor _markerIcon = BitmapDescriptor.defaultMarker;

  // Layout state
  bool _isMapExpanded = false;
  final ValueNotifier<bool> _mapReadyNotifier = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initializeMap());
  }

  void _initializeControllers() {
    _searchController = TextEditingController();
    _searchController.addListener(() {
      // If user starts typing on mobile, prefer showing list
      final size = MediaQuery.of(context).size;
      if (size.width <= 768) {
        _mobileShowList.value = true;
      }
    });
  }

  // Optimize map initialization
  Future<void> _initializeMap() async {
    try {
      // Reset loading state before initializing
      _mapReady = false;
      _mapReadyNotifier.value = false;
      _mapFailed = false;
      _mapReadyTimeout?.cancel();
      _mapReadyTimeout = Timer(const Duration(seconds: 10), () {
        if (!_mapReady) {
          _mapFailed = true;
          _mapReadyNotifier.value = false;
        }
      });
      await Future.wait<void>(
        [
          _loadMarkerIcon(),
          StoreProvider().getLocationPro(),
        ],
      );

      // Wait a bit for the map to be ready before moving to location
      await Future.delayed(const Duration(milliseconds: 500));
      await _moveToInitialLocation();
    } catch (e) {
      debugPrint('Error initializing map: $e');
    }
  }

  // Optimize marker loading
  Future<void> _loadMarkerIcon() async {
    final icon = await BitmapDescriptor.asset(
      const ImageConfiguration(size: Size(50, 50)),
      'assets/icon-192.png',
    );
    _markerIcon = icon;
  }

  Future<void> _moveToInitialLocation() async {
    if (!_controller.isCompleted || !_mapReady || _mapController == null) {
      debugPrint('Map not ready for location move');
      return;
    }

    try {
      final lat =
          await ReadCache.getDouble(key: 'lat') ?? _kInitialPosition.latitude;
      final lng =
          await ReadCache.getDouble(key: 'lng') ?? _kInitialPosition.longitude;

      final controller = _mapController!;
      final position = CameraPosition(
        target: LatLng(lat, lng),
        tilt: 0,
        bearing: 0,
        zoom: 14.0,
      );

      await controller.animateCamera(CameraUpdate.newCameraPosition(position));
      debugPrint('Map moved to location: $lat, $lng');
    } catch (e) {
      debugPrint('Error moving to initial location: $e');
    }
  }

  // Removed unused _moveToLocation method

  @override
  void dispose() {
    _searchController.dispose();
    _selectedStore.dispose();
    _isSearching.dispose();
    _sortBy.dispose();
    _selectedCategory.dispose();
    _mapReadyNotifier.dispose();
    _mapReadyTimeout?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenSize = MediaQuery.of(context).size;
    final isTablet = screenSize.width > 768;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      // floatingActionButton: _buildLocationButton(),
      // floatingActionButtonLocation: FloatingActionButtonLocation.endTop,
      // floatingActionButtonAnimator: FloatingActionButtonAnimator.scaling,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          _buildTopBar(theme),
          Expanded(
            child: isTablet ? _buildTabletLayout() : _buildMobileLayout(),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(ThemeData theme) {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 8,
        left: 16,
        right: 16,
        bottom: 8,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildSearchBar(theme),
          const SizedBox(height: 12),
          _buildFilterChips(theme),
        ],
      ),
    );
  }

  Widget _buildSearchBar(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: theme.shadowColor.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        cursorColor: theme.colorScheme.primary,
        decoration: InputDecoration(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          hintText: ref.l((localizations) => localizations.searchHint),
          prefixIcon: Icon(Icons.search, color: theme.colorScheme.primary),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    setState(() {
                      _searchController.clear();
                      _searchResults = null;
                      _searchQuery = '';
                    });
                  },
                )
              : IconButton(
                  icon: const Icon(Icons.tune),
                  onPressed: _showFilterBottomSheet,
                ),
          border: InputBorder.none,
        ),
        onChanged: (input) {
          setState(() {
            _searchQuery = input;
            _searchResults =
                input.isNotEmpty ? CloudStreams.searchStores(input) : null;
            _isSearching.value = input.isNotEmpty;
          });
        },
      ),
    );
  }

  Widget _buildFilterChips(ThemeData theme) {
    final categories = [
      'all',
      'active_life',
      'art_entertainment',
      'beauty_spa',
      'cinema',
      'event_planning',
      'food',
      'fashion',
      'health_medical',
      'home_services',
      'hotels_travel',
      'local_flavor',
      'pets',
      'shopping',
      'tech_stores',
    ];

    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = _selectedCategory.value == category;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(
                _getCategoryDisplayName(category),
                style: TextStyle(
                  color: isSelected
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.onSurface,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              selected: isSelected,
              onSelected: (selected) {
                _selectedCategory.value = selected ? category : 'all';
                _filterStoresByCategory();
              },
              backgroundColor: theme.colorScheme.surface,
              selectedColor: theme.colorScheme.primary,
              checkmarkColor: theme.colorScheme.onPrimary,
              side: BorderSide(
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.outline.withValues(alpha: 0.3),
              ),
            ),
          );
        },
      ),
    );
  }

  String _getCategoryDisplayName(String category) {
    switch (category) {
      case 'all':
        return 'All';
      case 'active_life':
        return 'Active Life';
      case 'art_entertainment':
        return 'Art & Entertainment';
      case 'beauty_spa':
        return 'Beauty & Spa';
      case 'cinema':
        return 'Cinema';
      case 'event_planning':
        return 'Event Planning';
      case 'food':
        return 'Food';
      case 'fashion':
        return 'Fashion';
      case 'health_medical':
        return 'Health & Medical';
      case 'home_services':
        return 'Home Services';
      case 'hotels_travel':
        return 'Hotels & Travel';
      case 'local_flavor':
        return 'Local & Flavor';
      case 'pets':
        return 'Pets';
      case 'shopping':
        return 'Shopping';
      case 'tech_stores':
        return 'Tech Stores';
      default:
        return category.replaceAll('_', ' ').toUpperCase();
    }
  }

  Widget _buildTabletLayout() {
    return Stack(
      children: [
        Expanded(
          flex: 3,
          child: SizedBox(
            width: 1200,
            child: _buildMapConsumer(),
          ),
        ),
        SizedBox(width: 400, child: _buildStoreList()),
      ],
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      children: [
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: ValueListenableBuilder<bool>(
                  valueListenable: _mobileShowList,
                  builder: (context, showList, _) {
                    return SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: true, label: Text('List')),
                        ButtonSegment(value: false, label: Text('Map')),
                      ],
                      selected: <bool>{showList},
                      onSelectionChanged: (set) {
                        if (set.isNotEmpty) {
                          _mobileShowList.value = set.first;
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ValueListenableBuilder<bool>(
            valueListenable: _mobileShowList,
            builder: (context, showList, _) {
              if (showList) {
                return _buildStoreList();
              }
              return _buildMapConsumer();
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStoreList() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          right: BorderSide(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Column(
        children: [
          _buildStoreListHeader(),
          Expanded(flex: 1, child: _buildStoresList()),
        ],
      ),
    );
  }

  Widget _buildStoreListHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: ValueListenableBuilder<String>(
              valueListenable: _selectedCategory,
              builder: (context, selectedCategory, _) {
                String title;
                if (_searchQuery.isNotEmpty) {
                  title = 'Search Results';
                } else if (selectedCategory == 'all') {
                  title = ref.l((localizations) => localizations.nearbyStores);
                } else {
                  title = _getCategoryDisplayName(selectedCategory);
                }

                return Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                );
              },
            ),
          ),
          ValueListenableBuilder<String>(
            valueListenable: _sortBy,
            builder: (context, sortBy, _) {
              return DropdownButton<String>(
                value: sortBy,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(
                      value: 'recommended', child: Text('Recommended')),
                  DropdownMenuItem(value: 'distance', child: Text('Distance')),
                  DropdownMenuItem(value: 'rating', child: Text('Rating')),
                  DropdownMenuItem(value: 'newest', child: Text('Newest')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    _sortBy.value = value;
                  }
                },
              );
            },
          ),
        ],
      ),
    );
  }

  // Widget _buildMapControls() {
  // return Positioned(
  // top: 16,
  // right: 16,
  // child: Column(
  // children: [
  // Container(
  // decoration: BoxDecoration(
  // color: Theme.of(context).colorScheme.surface,
  // borderRadius: BorderRadius.circular(8),
  // boxShadow: [
  // BoxShadow(
  // color: Theme.of(context).shadowColor.withValues(alpha: 0.2),
  // blurRadius: 4,
  // offset: const Offset(0, 2),
  // ),
  // ],
  // ),
  // child: IconButton(
  // onPressed: () => _moveToCurrentLocation(
  // ProviderScope.containerOf(context).read(storeProvider)),
  // icon: Icon(
  // Icons.my_location,
  // color: Theme.of(context).colorScheme.primary,
  // ),
  // ),
  // ),
  // const SizedBox(height: 8),
  // Container(
  // decoration: BoxDecoration(
  // color: Theme.of(context).colorScheme.surface,
  // borderRadius: BorderRadius.circular(8),
  // boxShadow: [
  // BoxShadow(
  // color: Theme.of(context).shadowColor.withValues(alpha: 0.2),
  // blurRadius: 4,
  // offset: const Offset(0, 2),
  // ),
  // ],
  // ),
  // child: IconButton(
  // onPressed: _toggleMapExpanded,
  // icon: Icon(
  // _isMapExpanded ? Icons.fullscreen_exit : Icons.fullscreen,
  // color: Theme.of(context).colorScheme.primary,
  // ),
  // ),
  // ),
  // ],
  // ),
  // );
  // }

  void _toggleMapExpanded() {
    setState(() {
      _isMapExpanded = !_isMapExpanded;
    });
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildFilterBottomSheet(),
    );
  }

  Widget _buildFilterBottomSheet() {
    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color:
                  Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Filters',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ),
          Expanded(
            child: ListView(
              //    padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildFilterSection('Sort By', [
                  'Recommended',
                  'Distance',
                  'Rating',
                  'Newest',
                ]),
                const SizedBox(height: 24),
                _buildFilterSection('Price Range', [
                  '\$',
                  '\$\$',
                  '\$\$\$',
                  '\$\$\$\$',
                ]),
                const SizedBox(height: 24),
                _buildFilterSection('Features', [
                  'Open Now',
                  'Free Wi-Fi',
                  'Parking',
                  'Delivery',
                ]),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Clear All'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Apply Filters'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterSection(String title, List<String> options) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((option) {
            return FilterChip(
              label: Text(option),
              selected: false,
              onSelected: (selected) {
                // Handle filter selection
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildStoresList() {
    if (_searchQuery.isNotEmpty && _searchResults != null) {
      return StreamBuilder<QuerySnapshot>(
        stream: _searchResults,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return _buildEmptyState();
          }

          final stores = snapshot.data!.docs;
          final filteredStores =
              stores.where((doc) => _matchesCategory(doc)).toList();

          if (filteredStores.isEmpty) {
            return _buildEmptyState();
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: filteredStores.length,
            itemBuilder: (context, index) => _EnhancedStoreCard(
              key: ValueKey(filteredStores[index].id),
              doc: filteredStores[index],
              isSelected: _selectedStore.value?.id == filteredStores[index].id,
              onTap: _handleStoreSelection,
            ),
          );
        },
      );
    } else {
      return Consumer(
        builder: (context, ref, _) {
          final storesMap = ref.watch(storeMap);
          return storesMap.when(
            data: (snapshot) {
              if (snapshot.docs.isEmpty) {
                return _buildEmptyState();
              }

              final filteredStores =
                  snapshot.docs.where((doc) => _matchesCategory(doc)).toList();

              if (filteredStores.isEmpty) {
                return _buildEmptyState();
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filteredStores.length,
                itemBuilder: (context, index) => _EnhancedStoreCard(
                  key: ValueKey(filteredStores[index].id),
                  doc: filteredStores[index],
                  isSelected:
                      _selectedStore.value?.id == filteredStores[index].id,
                  onTap: _handleStoreSelection,
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => Center(
              child: Text(ref.l((localizations) => localizations.errorLoading)),
            ),
          );
        },
      );
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.store_outlined,
            size: 64,
            color:
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 16),
          ValueListenableBuilder<String>(
            valueListenable: _selectedCategory,
            builder: (context, selectedCategory, _) {
              String title;
              String subtitle;

              if (_searchQuery.isNotEmpty) {
                title = ref.l((localizations) => localizations.noStoresFound);
                subtitle = 'Try adjusting your search or filters';
              } else if (selectedCategory == 'all') {
                title = ref.l((localizations) => localizations.noStores);
                subtitle = 'No stores found in your area';
              } else {
                final categoryName = _getCategoryDisplayName(selectedCategory);
                title = 'No $categoryName found';
                subtitle =
                    'Try selecting a different category or check back later';
              }

              return Column(
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.6),
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.5),
                        ),
                    textAlign: TextAlign.center,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  void _handleStoreSelection(DocumentSnapshot doc) async {
    _selectedStore.value = doc;
    await _moveToStore(doc);

    // On mobile, switch to map view when store is selected
    final screenSize = MediaQuery.of(context).size;
    if (screenSize.width <= 768) {
      _mobileShowList.value = false;
    }

    // If map ready and markers exist, fit to the selected store marker
    try {
      if (_mapReady && _mapController != null) {
        await _mapController!.animateCamera(
          CameraUpdate.newLatLngZoom(
            LatLng(doc['latitude'], doc['longitude']),
            18,
          ),
        );
      }
    } catch (_) {}
  }

  Future<void> _moveToStore(DocumentSnapshot doc) async {
    final storeLocation = CameraPosition(
      target: LatLng(
        doc['latitude'],
        doc['longitude'],
      ),
      tilt: 45,
      bearing: 90,
      zoom: 18,
    );

    if (!_mapReady || _mapController == null) return;
    try {
      await _mapController!.animateCamera(
        CameraUpdate.newCameraPosition(storeLocation),
      );
    } catch (_) {}
  }

  void _clearSelection() {
    _selectedStore.value = null;
  }

  void _filterStoresByCategory() {
    // This method will be called when category selection changes
    // The actual filtering will be handled in the store list builder
    setState(() {});
  }

  bool _matchesCategory(DocumentSnapshot doc) {
    final selectedCategory = _selectedCategory.value;
    if (selectedCategory == 'all') return true;

    final storeCategory = doc['categories']?.toString().toLowerCase() ?? '';
    final categoryMap = {
      'active_life': ['active life', 'sports', 'fitness', 'gym'],
      'art_entertainment': ['art', 'entertainment', 'music', 'theater'],
      'beauty_spa': ['beauty', 'spa', 'salon', 'cosmetics'],
      'cinema': ['cinema', 'movie', 'theater', 'film'],
      'event_planning': ['event', 'planning', 'wedding', 'party'],
      'food': ['food', 'restaurant', 'cafe', 'dining'],
      'fashion': ['fashion', 'clothing', 'apparel', 'style'],
      'health_medical': ['health', 'medical', 'doctor', 'clinic'],
      'home_services': ['home', 'repair', 'cleaning', 'maintenance'],
      'hotels_travel': ['hotel', 'travel', 'accommodation', 'tourism'],
      'local_flavor': ['local', 'flavor', 'culture', 'community'],
      'pets': ['pet', 'animal', 'veterinary', 'dog', 'cat'],
      'shopping': ['shopping', 'store', 'retail', 'market'],
      'tech_stores': ['tech', 'technology', 'electronics', 'computer'],
    };

    final keywords = categoryMap[selectedCategory] ?? [];
    return keywords.any((keyword) => storeCategory.contains(keyword));
  }

  Widget _buildMapConsumer() {
    return Consumer(
      builder: (context, ref, _) {
        final storesMap = ref.watch(storeMap);
        final router = ref.read(cacheState);

        return storesMap.when(
          data: (snapshot) => ValueListenableBuilder<DocumentSnapshot?>(
            valueListenable: _selectedStore,
            builder: (context, _, __) => _buildMapStack(snapshot, router),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => Center(
            child: Text(ref.l((localizations) => localizations.errorLoading)),
          ),
        );
      },
    );
  }

  Widget _buildMapStack(QuerySnapshot snapshot, dynamic router) {
    final markers = _buildMarkers(snapshot, router);

    return Stack(
      children: [
        _buildGoogleMap(markers),
        // ValueListenableBuilder<bool>(
        // valueListenable: _mapReadyNotifier,
        // builder: (context, isReady, _) => AnimatedOpacity(
        // opacity: isReady ? 1 : 0,
        // duration: const Duration(milliseconds: 300),
        // child: IgnorePointer(
        // ignoring: !isReady,
        // child: _buildGoogleMap(markers),
        // ),
        // ),
        // ),
        // Positioned(
        // top: 50,
        // right: 0,
        // bottom: 30,
        // left: 800,
        // child: Column(
        // children: [
        // Container(
        // decoration: BoxDecoration(
        // color: Theme.of(context).colorScheme.surface,
        // borderRadius: BorderRadius.circular(8),
        // boxShadow: [
        // BoxShadow(
        // color:
        // Theme.of(context).shadowColor.withValues(alpha: 0.2),
        // blurRadius: 4,
        // offset: const Offset(0, 2),
        // ),
        // ],
        // ),
        // child: IconButton(
        // onPressed: () => _moveToCurrentLocation(
        // ProviderScope.containerOf(context).read(storeProvider)),
        // icon: Icon(
        // Icons.my_location,
        // color: Theme.of(context).colorScheme.primary,
        // ),
        // ),
        // ),
        // const SizedBox(height: 8),
        // Container(
        // decoration: BoxDecoration(
        // color: Theme.of(context).colorScheme.surface,
        // borderRadius: BorderRadius.circular(8),
        // boxShadow: [
        // BoxShadow(
        // color:
        // Theme.of(context).shadowColor.withValues(alpha: 0.2),
        // blurRadius: 4,
        // offset: const Offset(0, 2),
        // ),
        // ],
        // ),
        // child: IconButton(
        // onPressed: _toggleMapExpanded,
        // icon: Icon(
        // _isMapExpanded ? Icons.fullscreen_exit : Icons.fullscreen,
        // color: Theme.of(context).colorScheme.primary,
        // ),
        // ),
        // ),
        // ],
        // ),
        // ),
        Positioned.fill(child: _buildMapFallback()),
      ],
    );
  }

  Widget _buildMapFallback() {
    return ValueListenableBuilder<bool>(
      valueListenable: _mapReadyNotifier,
      builder: (context, isReady, _) {
        return IgnorePointer(
          ignoring: isReady,
          child: AnimatedOpacity(
            opacity: isReady ? 0 : 1,
            duration: const Duration(milliseconds: 250),
            child: Container(
              color: Theme.of(context).colorScheme.surface,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!_mapFailed) ...[
                      CircularProgressIndicator(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Loading map...',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.7),
                            ),
                        textAlign: TextAlign.center,
                      ),
                    ] else ...[
                      Icon(
                        Icons.map_outlined,
                        size: 40,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.6),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Map is taking longer than expected.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.7),
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          OutlinedButton(
                            onPressed: _retryMap,
                            child: const Text('Retry'),
                          ),
                          const SizedBox(width: 12),
                          TextButton(
                            onPressed: () {
                              // allow user to continue without map
                              _mapFailed = false;
                              _mapReady = true;
                              _mapReadyNotifier.value = true;
                            },
                            child: const Text('Continue'),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Set<Marker> _buildMarkers(QuerySnapshot snapshot, dynamic router) {
    return snapshot.docs.map((doc) {
      return Marker(
        icon: _markerIcon,
        markerId: MarkerId(doc['userId']),
        position: LatLng(doc['latitude'], doc['longitude']),
        onTap: () => _handleMarkerTap(doc, router),
        infoWindow: InfoWindow(title: doc['businessName']),
      );
    }).toSet();
  }

  void _handleMarkerTap(DocumentSnapshot doc, dynamic router) {
    router.chanageRandomString(doc['userId']);
    router.routeSates();
    if (context.mounted) {
      context.push('/ProfileView');
    }
  }

  Widget _buildGoogleMap(Set<Marker> markers) {
    debugPrint('Building Google Map with ${markers.length} markers');
    return Expanded(
      child: GoogleMap(
        key: ValueKey('map-instance-$_mapInstanceId'),
        mapType: MapType.normal,
        initialCameraPosition: const CameraPosition(
          target: _kInitialPosition,
          tilt: 0,
          bearing: 0,
          zoom: _kInitialZoom,
        ),
        myLocationEnabled: true,
        myLocationButtonEnabled: false,
        zoomControlsEnabled: true,
        mapToolbarEnabled: false,
        compassEnabled: true,
        buildingsEnabled: true,
        trafficEnabled: false,
        minMaxZoomPreference: const MinMaxZoomPreference(3.0, 20.0),
        onCameraMove: (position) {},
        onMapCreated: (GoogleMapController controller) async {
          debugPrint('Google Map created successfully');
          if (!_controller.isCompleted) {
            _controller.complete(controller);
          }
          _mapController = controller;
          _mapReady = true;
          _mapReadyNotifier.value = true;
          _mapFailed = false;
          _mapReadyTimeout?.cancel();

          // Ensure map is properly initialized
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _moveToInitialLocation();
            // Fit markers once data is available
            if (markers.isNotEmpty) {
              _fitMarkers(markers);
            }
          });
        },
        markers: markers,
      ),
    );
  }

  void _retryMap() {
    _mapFailed = false;
    _mapReady = false;
    _mapReadyNotifier.value = false;
    _mapController = null;
    _mapInstanceId++;
    setState(() {});
    // Re-run init shortly to allow rebuild to take effect
    WidgetsBinding.instance.addPostFrameCallback((_) => _initializeMap());
  }

  Future<void> _fitMarkers(Set<Marker> markers) async {
    if (_mapController == null || markers.isEmpty) return;
    try {
      LatLngBounds? bounds;
      for (final m in markers) {
        bounds = bounds == null
            ? LatLngBounds(southwest: m.position, northeast: m.position)
            : LatLngBounds(
                southwest: LatLng(
                  _min(bounds.southwest.latitude, m.position.latitude),
                  _min(bounds.southwest.longitude, m.position.longitude),
                ),
                northeast: LatLng(
                  _max(bounds.northeast.latitude, m.position.latitude),
                  _max(bounds.northeast.longitude, m.position.longitude),
                ),
              );
      }

      if (bounds != null) {
        await _mapController!.animateCamera(
          CameraUpdate.newLatLngBounds(bounds, 60),
        );
      }
    } catch (e) {
      debugPrint('Error fitting markers: $e');
    }
  }

  double _min(double a, double b) => a < b ? a : b;
  double _max(double a, double b) => a > b ? a : b;

  Widget _buildLocationButton() {
    return FloatingActionButton(
      backgroundColor: Theme.of(context).colorScheme.surface,
      child:
          Icon(Icons.my_location, color: Theme.of(context).colorScheme.primary),
      onPressed: () => _moveToCurrentLocation(
          ProviderScope.containerOf(context).read(storeProvider)),
    );
  }

  Future<void> _moveToCurrentLocation(dynamic liveLocation) async {
    if (liveLocation == null) return;

    await liveLocation.getLocationPro();

    final position = CameraPosition(
      target: LatLng(
        liveLocation.liveLatitude ?? _kInitialPosition.latitude,
        liveLocation.liveLongitude ?? _kInitialPosition.longitude,
      ),
      tilt: 20,
      bearing: 20,
      zoom: 17.4746,
    );

    final controller = await _controller.future;
    await controller.moveCamera(CameraUpdate.newCameraPosition(position));
  }
}

class Debouncer {
  final int milliseconds;
  Timer? _timer;

  Debouncer({required this.milliseconds});

  void run(VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: milliseconds), action);
  }
}

// Enhanced store card with Yelp-style design
class _EnhancedStoreCard extends StatelessWidget {
  final DocumentSnapshot doc;
  final bool isSelected;
  final ValueChanged<DocumentSnapshot> onTap;

  const _EnhancedStoreCard({
    super.key,
    required this.doc,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(bottom: 16),
      child: Card(
        elevation: isSelected ? 8 : 2,
        shadowColor: theme.shadowColor.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: isSelected
              ? BorderSide(color: theme.colorScheme.primary, width: 2)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: () => onTap(doc),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildStoreImage(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildStoreTitle(theme),
                          const SizedBox(height: 4),
                          _buildRatingRow(theme),
                          const SizedBox(height: 8),
                          _buildCategoryAndDistance(theme),
                          const SizedBox(height: 8),
                          _buildAddress(theme),
                        ],
                      ),
                    ),
                    _buildActionButton(theme),
                  ],
                ),
                if (isSelected) ...[
                  const SizedBox(height: 12),
                  _buildSelectedStoreInfo(theme),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStoreImage() {
    return Hero(
      tag: doc.id,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: ExtendedImage.network(
          doc['photoUrl'],
          width: 80,
          height: 80,
          fit: BoxFit.cover,
          cache: true,
        ),
      ),
    );
  }

  Widget _buildStoreTitle(ThemeData theme) {
    return Text(
      doc['businessName'],
      style: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.bold,
        color: isSelected
            ? theme.colorScheme.primary
            : theme.colorScheme.onSurface,
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildRatingRow(ThemeData theme) {
    // Mock rating - replace with actual rating from your data
    final rating = 4.5;
    final reviewCount = 23;

    return Row(
      children: [
        ...List.generate(5, (index) {
          return Icon(
            index < rating.floor() ? Icons.star : Icons.star_border,
            size: 16,
            color: Colors.amber,
          );
        }),
        const SizedBox(width: 4),
        Text(
          '$rating ($reviewCount)',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryAndDistance(ThemeData theme) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            doc['categories'],
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Icon(
          Icons.location_on,
          size: 14,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
        ),
        const SizedBox(width: 2),
        Text(
          '0.5 mi', // Mock distance - implement actual distance calculation
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
      ],
    );
  }

  Widget _buildAddress(ThemeData theme) {
    return Text(
      doc['businesaddress'],
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildActionButton(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: IconButton(
        icon: Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: theme.colorScheme.primary,
        ),
        onPressed: () => onTap(doc),
      ),
    );
  }

  Widget _buildSelectedStoreInfo(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            Icons.access_time,
            size: 16,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Text(
            'Open until 9:00 PM',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          Text(
            'Call',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
