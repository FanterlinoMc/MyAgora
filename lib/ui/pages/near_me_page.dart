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

import '../../Widgets/drop_down.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';
import '../../providers/store_porvider.dart';

const double _kMinHeight = 180.0;
const double _kMaxHeight = 600.0;
const double _kPreviewHeight = 240.0;
const double _kInitialZoom = 16.4746;
const LatLng _kInitialPosition = LatLng(29.9712422, 31.2740701);

class NearMe extends ConsumerStatefulWidget {
  const NearMe({super.key});

  @override
  ConsumerState<NearMe> createState() => _NearMeState();
}

class _NearMeState extends ConsumerState<NearMe>
    with SingleTickerProviderStateMixin {
  // Cache controllers and values
  late final PageController _pageController;
  late final AnimationController _bottomSheetController;
  late final TextEditingController _searchController;
  final _controller = Completer<GoogleMapController>();
  GoogleMapController? _mapController;
  bool _mapReady = false;

  // Use ValueNotifier for reactive state management
  final ValueNotifier<double> _currentHeight = ValueNotifier(_kMinHeight);
  final ValueNotifier<DocumentSnapshot?> _selectedStore = ValueNotifier(null);
  final ValueNotifier<bool> _isDragging = ValueNotifier(false);
  // final ValueNotifier<Stream<QuerySnapshot>?> _searchResults =
  // ValueNotifier(null);
  Stream<QuerySnapshot>? _searchResults;

  // Cache marker icon
  BitmapDescriptor _markerIcon = BitmapDescriptor.defaultMarker;

  // Removed unused fields _debounceTimer and _mapLoaded
  final bool showWhat = false;

  @override
  void initState() {
    super.initState();
    _initializeControllers();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initializeMap());
  }

  void _initializeControllers() {
    _searchController = TextEditingController();
    _bottomSheetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _pageController = PageController(initialPage: 0);
  }

  // Optimize map initialization
  Future<void> _initializeMap() async {
    await Future.wait<void>(
      [
        _loadMarkerIcon(),
        _moveToInitialLocation(),
        StoreProvider().getLocationPro(),
      ],
    );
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
    if (!_controller.isCompleted || !_mapReady || _mapController == null)
      return;

    final lat =
        await ReadCache.getDouble(key: 'lat') ?? _kInitialPosition.latitude;
    final lng =
        await ReadCache.getDouble(key: 'lng') ?? _kInitialPosition.longitude;

    final controller = _mapController!;
    final position = CameraPosition(
      target: LatLng(lat, lng),
      tilt: 20,
      bearing: 20,
      zoom: 14.4746,
    );

    try {
      await controller.moveCamera(CameraUpdate.newCameraPosition(position));
    } catch (_) {}
  }

  // Removed unused _moveToLocation method

  @override
  void dispose() {
    _searchController.dispose();
    _bottomSheetController.dispose();
    _pageController.dispose();
    _currentHeight.dispose();
    _selectedStore.dispose();
    _isDragging.dispose();
    //  _searchResults.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: Stack(
        children: [
          _buildMapConsumer(),
          // if (!_mapLoaded) const Center(child: CircularProgressIndicator()),
          _buildSearchBar(theme),
          _buildBottomControls(),
        ],
      ),
    );
  }

  Widget _buildSearchBar(ThemeData theme) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 5,
      left: 16,
      right: 16,
      child: Card(
        elevation: 4,
        shadowColor: Theme.of(context).shadowColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: TextField(
          controller: _searchController,
          cursorColor: theme.colorScheme.primary,
          decoration: InputDecoration(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            hintText: ref.l((localizations) => localizations.searchHint),
            prefixIcon: Icon(Icons.search, color: theme.colorScheme.primary),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      setState(() {
                        _searchController.clear();
                        _searchResults = null;
                      });
                    },
                  )
                : null,
            border: InputBorder.none,
          ),
          onChanged: (input) {
            setState(() {
              _searchResults =
                  input.isNotEmpty ? CloudStreams.searchStores(input) : null;
            });
          },
        ),
      ),
    );
  }

  Widget _buildBottomControls() {
    return ValueListenableBuilder<double>(
      valueListenable: _currentHeight,
      builder: (context, height, _) {
        return Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: height,
          child: GestureDetector(
            onVerticalDragStart: (_) => _isDragging.value = true,
            onVerticalDragUpdate: _handleDragUpdate,
            onVerticalDragEnd: _handleDragEnd,
            child: AnimatedContainer(
              duration: Duration(milliseconds: _isDragging.value ? 0 : 300),
              curve: Curves.easeInOut,
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [
                  BoxShadow(
                    color: Theme.of(context).shadowColor.withValues(alpha: 0.1),
                    blurRadius: 10,
                    offset: const Offset(0, -5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  _buildBottomSheetHandle(),
                  _buildHeaderInfo(),
                  _buildCategoriesList(),
                  Expanded(child: showData()),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    _currentHeight.value = (_currentHeight.value - details.delta.dy)
        .clamp(_kMinHeight, _kMaxHeight);
  }

  void _handleDragEnd(DragEndDetails details) {
    _isDragging.value = false;
    final isExpanding = details.velocity.pixelsPerSecond.dy < 0;
    if (isExpanding) {
      _currentHeight.value = _kMaxHeight;
    } else if (_currentHeight.value < (_kMaxHeight + _kMinHeight) / 2) {
      _currentHeight.value = _kMinHeight;
    } else {
      _currentHeight.value = _kMaxHeight;
    }
  }

  Widget _buildHeaderInfo() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            _selectedStore.value != null
                ? ref.l((localizations) => localizations.storeDetails)
                : ref.l((localizations) => localizations.nearbyStores),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          if (_selectedStore.value != null)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: _clearSelection,
            )
          else
            Consumer(
              builder: (context, ref, _) {
                final storesMap = ref.watch(storeMap);
                return storesMap.when(
                  data: (snapshot) => Text(
                    ref.l((localizations) => localizations.noStoresFound),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.6),
                        ),
                  ),
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => Text(
                    ref.l((localizations) => localizations.errorLoading),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.error,
                        ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildBottomSheetHandle() {
    return Container(
      width: 40,
      height: 4,
      margin: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }

  Widget _buildCategoriesList() {
    final size = MediaQuery.of(context).size;
    return SizedBox(
      height: 50,
      width: size.width,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          SizedBox(height: 50, width: size.width, child: const MapListOption()),
          // _buildCategoryChip('All', isSelected: true),
          // _buildCategoryChip('Restaurants'),
          // _buildCategoryChip('Shopping'),
          // _buildCategoryChip('Services'),
          // _buildCategoryChip('Pets'),
          // _buildCategoryChip('Tech Stores'),
          // _buildCategoryChip('Entertainment'),
        ],
      ),
    );
  }

  showData() {
    if (_searchController.text.isEmpty) {
      return _storeMap();
    } else if (_selectedStore.value == null) {
      return _buildStoresList();
    } else if (_selectedStore.value != null) {
      return _buildStoresList();
    } else {
      return _buildEmptyState();
    }
  }

  Widget _storeMap() {
    return Consumer(
      builder: (context, ref, _) {
        final storesMap = ref.watch(storeMap);
        // if (_selectedStore.value == null) {
        // return _buildStoresList();
        // }

        return storesMap.when(
          data: (snapshot) {
            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: snapshot.docs.length,
              itemBuilder: (context, index) => _StoreListItem(
                key: ValueKey(snapshot.docs[index].id),
                doc: snapshot.docs[index],
                isSelected: _selectedStore.value?.id == snapshot.docs[index].id,
                onTap: _handleStoreSelection,
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => Consumer(
            builder: (context, ref, _) => Center(
              child: Text(ref.l((localizations) => localizations.errorLoading)),
            ),
          ),
        );
      },
    );
  }

  // Optimize store list building with caching
  Widget _buildStoresList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _searchResults,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Consumer(
            builder: (context, ref, _) => Center(
              child: Text(ref.l((localizations) => localizations.nearbyStores)),
            ),
          );
        }

        final stores = snapshot.data!.docs;
        // if (stores.) {
        // return _storeMap();
        // }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: stores.length,
          itemBuilder: (context, index) => _StoreListItem(
            key: ValueKey(stores[index].id),
            doc: stores[index],
            isSelected: _selectedStore.value?.id == stores[index].id,
            onTap: _handleStoreSelection,
          ),
        );
      },
    );
  }

  // Extract store list item to separate widget for better performance
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.store_outlined,
              size: 30,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.4)),
          const SizedBox(height: 2),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: _searchController,
            builder: (context, value, _) => Consumer(
              builder: (context, ref, _) => Text(
                value.text.isEmpty
                    ? ref.l((localizations) => localizations.noStores)
                    : ref.l((localizations) => localizations.noStoresFound),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6),
                      fontSize: 16,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Add this new method to handle store selection
  void _handleStoreSelection(DocumentSnapshot doc) async {
    _selectedStore.value = doc;
    _currentHeight.value = _kPreviewHeight;
    await _moveToStore(doc);
    await Future.delayed(const Duration(milliseconds: 100));
  }

  // Update the _moveToStore method
  Future<void> _moveToStore(DocumentSnapshot doc) async {
    final storeLocation = CameraPosition(
      target: LatLng(
        doc['latitude'],
        doc['longitude'],
      ),
      tilt: 45,
      bearing: 90,
      zoom: 18, // Slightly zoomed out for better context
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
    _currentHeight.value = _kMinHeight;
  }

  Widget _buildMapConsumer() {
    return Consumer(
      builder: (context, ref, _) {
        final storesMap = ref.watch(storeMap);
        final router = ref.read(cacheState);

        return storesMap.when(
          data: (snapshot) => _buildMapStack(snapshot, router),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => Consumer(
            builder: (context, ref, _) => Center(
              child: Text(ref.l((localizations) => localizations.errorLoading)),
            ),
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
        //  _buildStoresList(),
        _buildLocationButton(),
      ],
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
    return GoogleMap(
      // mapType: MapType.normal,
      initialCameraPosition: const CameraPosition(
        target: _kInitialPosition,
        tilt: 20,
        bearing: 20,
        zoom: _kInitialZoom,
      ),

      myLocationEnabled: true,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
      compassEnabled: true,

      minMaxZoomPreference: MinMaxZoomPreference.unbounded,
      onCameraMove: (position) {},
      onMapCreated: (GoogleMapController controller) async {
        if (!_controller.isCompleted) {
          _controller.complete(controller);
        }
        _mapController = controller;
        _mapReady = true;
      },
      markers: markers,
    );
  }

  Widget _buildLocationButton() {
    return Positioned(
      right: 16,
      bottom: _currentHeight.value + 16,
      child: FloatingActionButton(
        backgroundColor: Theme.of(context).colorScheme.surface,
        child: Icon(Icons.my_location,
            color: Theme.of(context).colorScheme.primary),
        onPressed: () => _moveToCurrentLocation(
            ProviderScope.containerOf(context).read(storeProvider)),
      ),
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

// Extract store list item to separate widget
class _StoreListItem extends StatelessWidget {
  final DocumentSnapshot doc;
  final bool isSelected;
  final ValueChanged<DocumentSnapshot> onTap;

  const _StoreListItem({
    super.key,
    required this.doc,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      margin: const EdgeInsets.only(bottom: 8),
      child: Card(
        elevation: isSelected ? 4 : 2,
        color: isSelected
            ? Theme.of(context).canvasColor.withValues(alpha: 0.5)
            : null,
        child: ListTile(
          onTap: () => onTap(doc),
          contentPadding: const EdgeInsets.all(8),
          leading: _buildStoreImage(),
          title: _buildStoreTitle(context),
          subtitle: _buildStoreSubtitle(context),
          trailing: _buildTrailingIcon(context),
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
          width: 60,
          height: 60,
          fit: BoxFit.cover,
          cache: true,
        ),
      ),
    );
  }

  Widget _buildStoreTitle(BuildContext context) {
    return Text(
      doc['businessName'],
      style: TextStyle(
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.onSurface,
      ),
    );
  }

  Widget _buildStoreSubtitle(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(doc['categories']),
        const SizedBox(height: 4),
        Row(
          children: [
            Icon(Icons.location_on,
                size: 16,
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6)),
            const SizedBox(width: 4),
            Text(
              'To DO ',
              //  AppLocalizations.delegat.distanceAway('2.3'),
              //! to DO: Implement distance Translation
              style: TextStyle(
                  color: isSelected
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.6)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTrailingIcon(BuildContext context) {
    return Icon(
      Icons.arrow_forward_ios,
      size: 16,
      color: isSelected
          ? Theme.of(context).colorScheme.primary
          : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
    );
  }
}
