import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../helpers/change_notifiiers.dart';
import '../../helpers/firestore_utils.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/near_me_service.dart';
import '../../helpers/streams_providers.dart' as streams;
import '../../l10n/app_localizations.dart';
import '../../providers/store_porvider.dart';
import '../../Models/store.dart';
import '../../systems/providers.dart';
import 'near_me/near_me_category_chips.dart';
import 'near_me/near_me_controller.dart';
import 'near_me/near_me_store_list.dart';
import '../../Widgets/state_builders.dart';
import '../../helpers/error_mapper.dart';
import '../../Widgets/empty_states.dart';

class NearMePage extends ConsumerStatefulWidget {
  const NearMePage({super.key});

  @override
  ConsumerState<NearMePage> createState() => _NearMePageState();
}

class _NearMePageState extends ConsumerState<NearMePage>
    with AutomaticKeepAliveClientMixin {
  static const CameraPosition _fallbackCameraPosition = CameraPosition(
    target: LatLng(29.9712422, 31.2740701),
    zoom: 14,
  );

  final _controller = Completer<GoogleMapController>();
  GoogleMapController? _mapController;
  late final TextEditingController _searchController;
  LatLng? _initialCenter;
  bool _mobileShowList = true;
  bool _mapDisposed = false;
  bool _mapViewReady = false;
  bool _hasAlignedInitialCamera = false;
  // NOTE: _mapDisposed is used to prevent attempting to drive the
  // GoogleMaps controller after the widget (or map) has been disposed.

  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchController.addListener(() {
      if (!mounted) return;

      _searchDebounce?.cancel();
      _searchDebounce = Timer(const Duration(milliseconds: 500), () {
        if (mounted) {
          ref
              .read(nearMeProvider.notifier)
              .setSearch(_searchController.text, initialize: false);
        }
      });
    });

    // Load cached/user location as initial center if available
    try {
      final cache = ref.read(cacheState);
      final lat = cache.lat;
      final lng = cache.lng;
      if (lat != 0 && lng != 0) {
        _initialCenter = LatLng(lat, lng);
      }
      // Sync cached provider-backed state AFTER first frame to avoid
      // modifying Riverpod state during the first widget build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final nearMeNotifier = ref.read(nearMeProvider.notifier);
        if (_initialCenter != null) {
          nearMeNotifier.setUserLocation(_initialCenter);
        }
        final cachedCat = cache.randomMap?.toString();
        if (cachedCat != null && cachedCat.isNotEmpty && cachedCat != 'All') {
          // Use systems provider for UI state
          ref.read(selectedCategoryProvider.notifier).state = cachedCat;
          nearMeNotifier.setCategory(cachedCat, initialize: false);
        } else {
          ref.read(selectedCategoryProvider.notifier).state = null; // All
          nearMeNotifier.setCategory('all', initialize: false);
        }
      });
    } catch (e, st) {
      if (kDebugMode)
        debugPrint('near_me.initState: cache load failed: $e\n$st');
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _mapViewReady = true;
      });
    });
  }

  @override
  void dispose() {
    // Mark disposed first so any async retries stop early
    _mapDisposed = true;

    // Note: We do NOT manually dispose _mapController here.
    // The GoogleMap widget handles the platform view disposal.
    // Manually disposing the controller on Web can cause "Maps cannot be retrieved before calling buildView!" crashes.
    _mapController = null;

    try {
      _searchController.dispose();
    } catch (e) {
      if (kDebugMode)
        debugPrint('near_me.dispose: searchController.dispose failed: $e');
    }

    _searchDebounce?.cancel();
    super.dispose();
  }

  /// Helper that retries a map action until the web map view is ready.
  /// Prevents plugin assertions like "Maps cannot be retrieved before calling buildView!".
  /// Returns `null` when operation can't be performed (disposed or controller not ready).
  Future<T?> _runWhenMapReady<T>(
    Future<T> Function() action, {
    int retries = 6,
    Duration delay = const Duration(milliseconds: 250),
    Duration controllerWaitTimeout = const Duration(milliseconds: 500),
  }) async {
    // Quick guard: if widget already disposed, bail out.
    if (!mounted || _mapDisposed) return null;

    for (var attempt = 0; attempt < retries; attempt++) {
      try {
        if (!mounted || _mapDisposed) return null;

        // If concrete controller is present, execute safely.
        if (_mapController != null) {
          try {
            if (!mounted || _mapDisposed) return null;
            return await action();
          } catch (e) {
            // action itself might throw due to plugin; catch and retry.
            if (kDebugMode)
              debugPrint(
                  'near_me._runWhenMapReady: action failed attempt $attempt: $e');
            if (!mounted || _mapDisposed) return null;
            await Future.delayed(delay);
            continue;
          }
        }

        // Wait for the completer to complete but with a timeout so we don't block forever.
        try {
          await Future.any([
            _controller.future,
            Future.delayed(controllerWaitTimeout),
          ]);
        } catch (_) {
          // ignore
        }

        // Wait for a frame so the underlying platform view can finish building.
        try {
          final completer = Completer<void>();
          WidgetsBinding.instance
              .addPostFrameCallback((_) => completer.complete());
          await Future.any([
            completer.future,
            Future.delayed(const Duration(milliseconds: 80))
          ]);
        } catch (_) {}

        if (!mounted || _mapDisposed) return null;

        if (_mapController != null) {
          try {
            return await action();
          } catch (e) {
            if (kDebugMode)
              debugPrint(
                  'near_me._runWhenMapReady: action failed after controller ready: $e');
            if (!mounted || _mapDisposed) return null;
            await Future.delayed(delay);
            continue;
          }
        }

        // Controller still not ready - wait and retry.
        await Future.delayed(delay);
      } catch (e, st) {
        // Unexpected exception in helper - don't crash the app. Retry unless disposed.
        if (kDebugMode)
          debugPrint('near_me._runWhenMapReady: unexpected error: $e\n$st');
        if (!mounted || _mapDisposed) return null;
        await Future.delayed(delay);
      }
    }

    // Final: couldn't get controller or action failed repeatedly.
    if (kDebugMode)
      debugPrint('near_me._runWhenMapReady: giving up after $retries attempts');
    return null;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);

    // ROOT Optimization: We do NOT watch the whole nearMeProvider here.
    // This prevents the entire Scaffold (and Google Map) from rebuilding
    // when only the list results or category changes.
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: _buildResponsive(theme),
    );
  }

  Widget _buildResponsive(ThemeData theme) {
    final isMobile = MediaQuery.of(context).size.width < 1000;

    if (isMobile) {
      return Column(
        children: [
          Consumer(builder: (context, ref, child) {
            final state = ref.watch(nearMeProvider);
            return _buildTopBar(theme, state);
          }),
          Expanded(
            child: Consumer(builder: (context, ref, child) {
              final state = ref.watch(nearMeProvider);
              return _buildBody(theme, state);
            }),
          ),
        ],
      );
    }

    // Desktop/large screens: Google Maps-like overlay UI
    return Stack(
      children: [
        Positioned.fill(
          child: Consumer(builder: (context, ref, child) {
            final isInitialized =
                ref.watch(nearMeProvider.select((s) => s.isInitialized));
            if (!isInitialized) {
              return Container(
                color: theme.colorScheme.surfaceVariant.withOpacity(0.1),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.map_outlined,
                          size: 48,
                          color: theme.colorScheme.primary.withOpacity(0.4)),
                      const SizedBox(height: 16),
                      Text(
                        ref.l((l) => l.selectCategoryToViewMap),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }
            // Optimization: Watch only what affects markers directly,
            // to avoid full map widget identity changes on every zoom/pan.
            final bounds =
                ref.watch(nearMeProvider.select((s) => s.visibleBounds));

            return _buildMap(theme, visibleBounds: bounds);
          }),
        ),
        // Top search/category bar overlay
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Consumer(builder: (context, ref, child) {
            final state = ref.watch(nearMeProvider);
            return _buildTopBar(theme, state);
          }),
        ),
        // Left side store panel overlay
        Positioned(
          top: 170,
          left: 16,
          bottom: 16,
          child: SizedBox(
            width: 380,
            height: MediaQuery.of(context).size.height - 136,
            child: Card(
              elevation: 6,
              margin: EdgeInsets.zero,
              clipBehavior: Clip.hardEdge,
              child: Padding(
                padding: const EdgeInsets.only(top: 0),
                child: Consumer(builder: (context, ref, child) {
                  final state = ref.watch(nearMeProvider);
                  return _buildSideList(theme, state);
                }),
              ),
            ),
          ),
        ),
        // Locate-me button on map
        Positioned(
          right: 24,
          bottom: 24,
          child: FloatingActionButton.small(
            onPressed: _centerOnUser,
            tooltip: ref.l((l) => l.locateMe),
            child: const Icon(Icons.my_location_rounded),
          ),
        ),
      ],
    );
  }

  Widget _buildTopBar(ThemeData theme, NearMeState state) {
    final isDesktop = MediaQuery.of(context).size.width >= 1000;
    final content = Column(
      children: [
        _buildSearchBar(theme),
        const SizedBox(height: 12),
        NearMeCategoryChips(
          selectedCategory: state.selectedCategory,
          onCategoryChange: (cat) {
            // Update both Riverpod category state and cache for persistence
            ref.read(nearMeProvider.notifier).setCategory(cat);
            ref.read(selectedCategoryProvider.notifier).state =
                (cat == 'All' || cat == 'all') ? null : cat;
            try {
              final cache = ref.read(cacheState);
              cache.chanageRandomMap(cat);
              cache.routeSates();
            } catch (e) {
              if (kDebugMode)
                debugPrint('near_me.onCategoryChange cache update failed: $e');
            }
          },
        ),
      ],
    );

    if (!isDesktop) {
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
              color: theme.shadowColor.withOpacity(0.1),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: content,
      );
    }

    // Desktop frosted bar
    return Padding(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 12,
        left: 16,
        right: 16,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.all(16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface.withOpacity(0.7),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: theme.colorScheme.outline.withOpacity(0.2),
              ),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: content,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar(ThemeData theme) {
    return KeyboardVisibilityBuilder(builder: (context, isKeyboardVisible) {
      return AnimatedPadding(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.only(
            bottom: isKeyboardVisible
                ? MediaQuery.of(context).viewInsets.bottom
                : 0),
        child: Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.colorScheme.outline.withOpacity(0.2),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  cursorColor: theme.colorScheme.primary,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 16),
                    hintText: ref.l((l) => l.searchStoresHint),
                    prefixIcon: Icon(Icons.search_rounded,
                        color: theme.colorScheme.primary),
                    border: InputBorder.none,
                  ),
                ),
              ),
              IconButton(
                tooltip: ref.l((l) => l.locateMe),
                onPressed: _centerOnUser,
                icon: const Icon(Icons.my_location_rounded),
              ),
            ],
          ),
        ),
      );
    });
  }

  // Simple autocomplete suggestions under search bar using streams provider
  Widget _buildSearchSuggestions(ThemeData theme, NearMeState state) {
    if (_searchController.text.isEmpty) return const SizedBox.shrink();
    final storesAsync =
        ref.watch(streams.storeSearchProvider(_searchController.text));
    return SizedBox(
      height: 140,
      child: storesAsync.when(
        loading: () => const SizedBox.shrink(),
        error: (_, __) => const SizedBox.shrink(),
        data: (snapshot) {
          final q = _searchController.text.toLowerCase();
          final docs = snapshot
              .where((d) {
                final name = d.businessName.toLowerCase();
                final cat = d.categories.toLowerCase();
                final addr = d.address.toLowerCase();
                return name.contains(q) || cat.contains(q) || addr.contains(q);
              })
              .take(8)
              .toList();
          if (docs.isEmpty) return const SizedBox.shrink();
          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, __) => Divider(
                height: 1, color: theme.colorScheme.outline.withOpacity(0.1)),
            itemBuilder: (context, i) {
              final d = docs[i];
              return ListTile(
                dense: true,
                leading: const Icon(Icons.store_rounded),
                title: Text(d.businessName),
                subtitle: Text(d.address),
                onTap: () async {
                  // early bail if disposed
                  if (!mounted) return;

                  _searchController.text = d.businessName;
                  ref
                      .read(nearMeProvider.notifier)
                      .setSearch(_searchController.text);
                  try {
                    // Attempt to animate the camera safely; ignore if controller isn't ready
                    await _runWhenMapReady(() async {
                      if (!mounted || _mapDisposed || _mapController == null)
                        return;
                      try {
                        return await _mapController!.animateCamera(
                          CameraUpdate.newLatLngZoom(
                            LatLng(d.latitude, d.longitude),
                            17,
                          ),
                        );
                      } catch (e) {
                        if (kDebugMode)
                          debugPrint(
                              'near_me.search tap animateCamera failed: $e');
                        return;
                      }
                    });
                  } catch (e) {
                    if (kDebugMode)
                      debugPrint(
                          'near_me.search tap _runWhenMapReady threw: $e');
                  }

                  NearMeService.updateCacheFromDoc(ref, d.toMap());
                  _showStoreSheet(d.toMap());
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildBody(ThemeData theme, NearMeState state) {
    final isMobile = MediaQuery.of(context).size.width < 768;
    if (isMobile) {
      return Column(
        children: [
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            alignment: Alignment.centerLeft,
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                    value: true,
                    label: Text(ref.l((l) => l.list)),
                    icon: const Icon(Icons.list_rounded)),
                ButtonSegment(
                    value: false,
                    label: Text(ref.l((l) => l.map)),
                    icon: const Icon(Icons.map_rounded)),
              ],
              selected: {_mobileShowList},
              onSelectionChanged: (set) {
                if (set.isNotEmpty) {
                  if (!mounted) return;
                  setState(() => _mobileShowList = set.first);
                }
              },
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _mobileShowList ? 0 : 1,
              children: [
                _buildSideList(theme, state),
                _buildMap(theme, visibleBounds: state.visibleBounds),
              ],
            ),
          ),
        ],
      );
    }

    // Tablet/Desktop layout
    return Row(
      children: [
        AspectRatio(
          aspectRatio: 2,
          child: _buildMap(theme, visibleBounds: state.visibleBounds),
        ),
        Flexible(
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 380,
              // Expanded cannot be used here because its parent is not a Flex.
              // Provide the side list directly; the surrounding Flexible/Align
              // will handle sizing.
              child: _buildSideList(theme, state),
            ),
          ),
        ),
      ],
    );
  }

  LatLng? _resolveQueryAnchor(NearMeState state) {
    return state.userLocation ?? state.mapCenter ?? _initialCenter;
  }

  double _distanceKmBetween(LatLng start, LatLng end) {
    const earthRadiusKm = 6371.0;
    final dLat = _toRadians(end.latitude - start.latitude);
    final dLng = _toRadians(end.longitude - start.longitude);
    final a = (math.sin(dLat / 2) * math.sin(dLat / 2)) +
        math.cos(_toRadians(start.latitude)) *
            math.cos(_toRadians(end.latitude)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  double _toRadians(double degrees) => degrees * (3.14159265359 / 180.0);

  double _radiusKmForState(NearMeState state) {
    final anchor = _resolveQueryAnchor(state);
    final bounds = state.visibleBounds;
    if (anchor == null || bounds == null) {
      return 15.0;
    }

    final northEast = bounds.northeast;
    final southWest = bounds.southwest;
    final radius = [
      _distanceKmBetween(anchor, northEast),
      _distanceKmBetween(anchor, southWest),
    ].fold<double>(0, (current, value) => value > current ? value : current);

    return radius.clamp(3.0, 35.0);
  }

  AsyncValue<List<StoreModel>> _watchActiveStores(NearMeState state) {
    if (state.visibleBounds != null) {
      return ref.watch(
        streams.storeMapFiltered(
          streams.MapBounds(
            north: state.visibleBounds!.northeast.latitude,
            south: state.visibleBounds!.southwest.latitude,
            east: state.visibleBounds!.northeast.longitude,
            west: state.visibleBounds!.southwest.longitude,
            category: state.selectedCategory,
          ),
        ),
      );
    }

    final anchor = _resolveQueryAnchor(state);
    if (anchor != null) {
      return ref.watch(
        streams.nearbyStoresMapProvider(
          streams.NearbyStoreQuery(
            latitude: anchor.latitude,
            longitude: anchor.longitude,
            radiusKm: _radiusKmForState(state),
            category: state.selectedCategory,
          ),
        ),
      );
    }

    return const AsyncValue.data(<StoreModel>[]);
  }

  List<StoreModel> _filterAndSortStores(
    List<StoreModel> stores,
    NearMeState state,
  ) {
    final q = state.searchQuery.trim().toLowerCase();
    final filtered = stores.where((store) {
      if (store.latitude.abs() < 0.000001 && store.longitude.abs() < 0.000001) {
        return false;
      }

      if (q.isEmpty) {
        return true;
      }

      return store.businessName.toLowerCase().contains(q) ||
          store.categories.toLowerCase().contains(q) ||
          store.address.toLowerCase().contains(q) ||
          store.city.toLowerCase().contains(q);
    }).toList();

    final anchor = _resolveQueryAnchor(state);
    if (anchor == null) {
      return filtered;
    }

    filtered.sort((left, right) {
      final leftDistance = _distanceKmBetween(
        anchor,
        LatLng(left.latitude, left.longitude),
      );
      final rightDistance = _distanceKmBetween(
        anchor,
        LatLng(right.latitude, right.longitude),
      );
      return leftDistance.compareTo(rightDistance);
    });

    return filtered;
  }

  void _scheduleInitialCameraAlignment(
    List<StoreModel> stores,
    EdgeInsets mapPadding,
  ) {
    if (_hasAlignedInitialCamera || !_mapViewReady || !mounted || _mapDisposed) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _mapDisposed || _hasAlignedInitialCamera) return;

      if (stores.isNotEmpty) {
        final result = await _runWhenMapReady(
          () => _fitCameraToStores(stores, mapPadding: mapPadding),
        );
        if (result != null) {
          _hasAlignedInitialCamera = true;
          return;
        }
      }

      final target = _initialCenter ?? ref.read(nearMeProvider).userLocation;
      if (target == null) return;

      final result = await _runWhenMapReady(() async {
        if (!mounted || _mapDisposed || _mapController == null) {
          return false;
        }
        await _mapController!.moveCamera(
          CameraUpdate.newCameraPosition(
            CameraPosition(target: target, zoom: 15),
          ),
        );
        return true;
      });

      if (result == true) {
        _hasAlignedInitialCamera = true;
      }
    });
  }

  Future<bool> _fitCameraToStores(
    List<StoreModel> stores, {
    required EdgeInsets mapPadding,
  }) async {
    if (!mounted || _mapDisposed || _mapController == null || stores.isEmpty) {
      return false;
    }

    if (stores.length == 1) {
      final onlyStore = stores.first;
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(onlyStore.latitude, onlyStore.longitude),
          16,
        ),
      );
      return true;
    }

    var minLat = stores.first.latitude;
    var maxLat = stores.first.latitude;
    var minLng = stores.first.longitude;
    var maxLng = stores.first.longitude;

    for (final store in stores.skip(1)) {
      minLat = math.min(minLat, store.latitude);
      maxLat = math.max(maxLat, store.latitude);
      minLng = math.min(minLng, store.longitude);
      maxLng = math.max(maxLng, store.longitude);
    }

    if ((maxLat - minLat).abs() < 0.0001 && (maxLng - minLng).abs() < 0.0001) {
      await _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(minLat, minLng),
          16,
        ),
      );
      return true;
    }

    final padding = math.max(
      48.0,
      math.max(mapPadding.left + mapPadding.right, mapPadding.top + mapPadding.bottom),
    );

    await _mapController!.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        padding,
      ),
    );

    return true;
  }

  Widget _buildMap(ThemeData theme, {LatLngBounds? visibleBounds}) {
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width >= 1000;
    final mapPadding = isDesktop
        ? const EdgeInsets.fromLTRB(380 + 32, 120, 24, 96)
        : const EdgeInsets.fromLTRB(8, 8, 8, 96);

    // Optimized: watch the data for the current viewport only
    final state = ref.watch(nearMeProvider);
    final storesAsync = _watchActiveStores(state);
    final snapshot = storesAsync.value;

    final markers = <Marker>{};
    final stores = snapshot == null
        ? <StoreModel>[]
        : _filterAndSortStores(snapshot, state);
    final hasUserLocation = state.userLocation != null;

    for (final data in stores) {
      final id = data.id;
      final lat = data.latitude;
      final lng = data.longitude;
      if (lat.abs() < 0.000001 && lng.abs() < 0.000001) {
        continue;
      }

      if (visibleBounds != null) {
        final withinLat = lat >= visibleBounds.southwest.latitude &&
            lat <= visibleBounds.northeast.latitude;
        final withinLng = lng >= visibleBounds.southwest.longitude &&
            lng <= visibleBounds.northeast.longitude;
        if (!(withinLat && withinLng)) {
          continue;
        }
      }

      markers.add(
        Marker(
          markerId: MarkerId(id),
          position: LatLng(lat, lng),
          onTap: () {
            NearMeService.updateCacheFromDoc(ref, data);
            _showStoreSheet(data);
          },
          infoWindow: InfoWindow(title: data.businessName),
        ),
      );
    }

    _scheduleInitialCameraAlignment(stores, mapPadding);

    if (!_mapViewReady) {
      return const Center(child: CircularProgressIndicator());
    }

    return GoogleMap(
      key: const PageStorageKey<String>('near-me-google-map'),
      initialCameraPosition: _fallbackCameraPosition,
      myLocationEnabled: hasUserLocation,
      myLocationButtonEnabled: hasUserLocation,
      padding: mapPadding,
      onCameraMoveStarted: () {
        _hasAlignedInitialCamera = true;
      },
      onMapCreated: (c) {
        // Map has been created; clear disposed flag and keep a reference.
        _mapDisposed = false;
        _mapController = c;
        _hasAlignedInitialCamera = false;
        try {
          if (!_controller.isCompleted) _controller.complete(c);
        } catch (e) {
          // ignore; completing twice can throw - safe to ignore.
        }

        // If we have an initial center, attempt a safe camera move via helper.
        if (_initialCenter != null) {
          // don't await here (onMapCreated callback) but use helper which will
          // short-circuit if widget disposed.
          _runWhenMapReady(() async {
            if (!mounted || _mapDisposed || _mapController == null) return;
            try {
              return await _mapController!.moveCamera(
                CameraUpdate.newCameraPosition(
                  CameraPosition(target: _initialCenter!, zoom: 15),
                ),
              );
            } catch (e) {
              if (kDebugMode)
                debugPrint('near_me.onMapCreated moveCamera failed: $e');
              return;
            }
          });
        }
      },
      onCameraIdle: () async {
        try {
          final b =
              await _runWhenMapReady(() => _mapController!.getVisibleRegion());
          if (b == null) return;

          final center = LatLng(
            (b.northeast.latitude + b.southwest.latitude) / 2,
            (b.northeast.longitude + b.southwest.longitude) / 2,
          );

          final zoom =
              await _runWhenMapReady(() => _mapController!.getZoomLevel());
          if (zoom == null) return;

          // Guard provider/UI updates behind `mounted` to avoid setState-after-dispose
          if (!mounted) return;
          ref
              .read(nearMeProvider.notifier)
              .setMapViewport(bounds: b, center: center, zoom: zoom);
        } catch (e) {
          if (kDebugMode) debugPrint('near_me.onCameraIdle error: $e');
          // ignore errors from the map plugin during camera idle handling.
        }
      },
      markers: markers,
    );
  }

  Widget _buildSideList(ThemeData theme, NearMeState state) {
    return Column(
      children: [
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(
              bottom: BorderSide(
                color: theme.colorScheme.outline.withOpacity(0.1),
              ),
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.storefront_rounded),
              const SizedBox(width: 8),
              Text(ref.l((l) => l.storesLabel),
                  style: theme.textTheme.titleMedium),
              const Spacer(),
              IconButton(
                tooltip: ref.l((l) => l.refresh),
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () async {
                  try {
                    final cache = ref.read(cacheState);
                    cache.chanageRandomMap('All');
                    cache.chanageRandomString('');
                    cache.chanageName('');
                    cache.chanagePhotoUrl('');
                    cache.chanageLat(0);
                    cache.chanageLng(0);
                    await cache.routeSates();
                  } catch (e) {
                    if (kDebugMode)
                      debugPrint('near_me.refresh cache.routeSates failed: $e');
                  }

                  // Reset providers and UI state
                  if (!mounted) return;
                  ref.read(selectedCategoryProvider.notifier).state =
                      null; // All
                  ref.read(nearMeProvider.notifier).setCategory('all');
                  ref.read(nearMeProvider.notifier).selectStore(null);
                  _searchController.clear();
                  ref.read(nearMeProvider.notifier).setSearch('');

                  if (mounted) setState(() {});
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: AsyncValueBuilder<List<StoreModel>>(
            value: _watchActiveStores(state),
            data: (snapshot) {
              if (snapshot.isEmpty) {
                return EmptyStates.noStores(context);
              }

              final docs = _filterAndSortStores(snapshot, state);
              if (docs.isEmpty) {
                return state.searchQuery.trim().isNotEmpty
                    ? EmptyStates.noSearchResults(
                        context,
                        query: state.searchQuery,
                      )
                    : EmptyStates.noStores(context);
              }

              return NearMeStoreList(
                stores: docs,
                selectedStoreId: state.selectedStoreId,
                onTapStore: (doc) async {
                  if (!mounted) return;
                  final data = NearMeService.dataFromDoc(doc);
                  final id = NearMeService.idFromDoc(doc);
                  ref.read(nearMeProvider.notifier).selectStore(id);
                  NearMeService.updateCacheFromDoc(ref, doc);
                  try {
                    await _runWhenMapReady(() async {
                      if (!mounted || _mapDisposed || _mapController == null)
                        return;
                      try {
                        return await _mapController!.animateCamera(
                          CameraUpdate.newLatLngZoom(
                            LatLng(
                              (data['latitude'] as num?)?.toDouble() ?? 0,
                              (data['longitude'] as num?)?.toDouble() ?? 0,
                            ),
                            17,
                          ),
                        );
                      } catch (e) {
                        if (kDebugMode)
                          debugPrint(
                              'near_me.sideList animateCamera failed: $e');
                        return;
                      }
                    });
                  } catch (e) {
                    if (kDebugMode)
                      debugPrint('near_me.sideList _runWhenMapReady threw: $e');
                  }
                  _showStoreSheet(doc);
                },
                onViewProfile: (doc) {
                  if (!mounted) return;
                  NearMeService.updateCacheFromDoc(ref, doc);
                  context.push('/ProfileView');
                },
              );
            },
            error: (error, stack) => ErrorRetryWidget(
              message: ErrorMapper.mapFirebaseException(error),
              onRetry: () {
                final anchor = _resolveQueryAnchor(state);
                if (anchor != null) {
                  ref.refresh(
                    streams.nearbyStoresMapProvider(
                      streams.NearbyStoreQuery(
                        latitude: anchor.latitude,
                        longitude: anchor.longitude,
                        radiusKm: _radiusKmForState(state),
                        category: state.selectedCategory,
                      ),
                    ),
                  );
                } else if (state.visibleBounds != null) {
                  ref.refresh(streams.storeMapFiltered(streams.MapBounds(
                    north: state.visibleBounds!.northeast.latitude,
                    south: state.visibleBounds!.southwest.latitude,
                    east: state.visibleBounds!.northeast.longitude,
                    west: state.visibleBounds!.southwest.longitude,
                    category: state.selectedCategory,
                  )));
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  // Cache updates handled by NearMeService.updateCacheFromDoc(ref, doc)

  void _showStoreSheet(dynamic doc) {
    // Use the Scaffold/BuildContext at the time of call; the modal's context is separate.
    if (!mounted) return;
    final data = NearMeService.dataFromDoc(doc);

    showModalBottomSheet(
      isScrollControlled: true,
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        final l = AppLocalizations.of(context)!;
        final name =
            (data['businessName'] ?? data['business_name'] ?? '').toString();
        final category =
            (data['categories'] ?? data['category'] ?? '').toString();
        final ratingVal = () {
          try {
            final r = data['rating'];
            if (r is num) return r.toDouble();
            if (r is String) return double.tryParse(r) ?? 4.5;
            return 4.5;
          } catch (_) {
            return 4.5;
          }
        }();
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(category, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.star, color: Colors.amber),
                  const SizedBox(width: 4),
                  Text(ratingVal.toStringAsFixed(1)),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    // The modal's context is valid here; navigator.pop will close it.
                    Navigator.of(context).pop();
                    final lat = (data['latitude'] as num?)?.toDouble();
                    final lng = (data['longitude'] as num?)?.toDouble();
                    if (lat != null && lng != null) {
                      try {
                        await _runWhenMapReady(() async {
                          if (!mounted ||
                              _mapDisposed ||
                              _mapController == null) return;
                          try {
                            return await _mapController!.animateCamera(
                              CameraUpdate.newLatLngZoom(LatLng(lat, lng), 17),
                            );
                          } catch (e) {
                            if (kDebugMode)
                              debugPrint(
                                  'near_me.viewOnMap animateCamera failed: $e');
                            return;
                          }
                        });
                      } catch (e) {
                        if (kDebugMode)
                          debugPrint(
                              'near_me.viewOnMap _runWhenMapReady threw: $e');
                      }
                    }
                  },
                  child: Text(l.viewOnMap),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    // push profile only if still mounted
                    if (mounted) {
                      context.push('/ProfileView');
                    }
                  },
                  child: Text(l.storeProfile),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _centerOnUser() async {
    try {
      // Use existing provider to resolve user location and cache
      await ref.read(storeManagerProvider).getLocation();
      final cache = ref.read(cacheState);
      final lat = cache.lat;
      final lng = cache.lng;
      if (lat != 0 && lng != 0) {
        try {
          await _runWhenMapReady(() async {
            if (!mounted || _mapDisposed || _mapController == null) return;
            try {
              return await _mapController!.animateCamera(
                CameraUpdate.newLatLngZoom(LatLng(lat, lng), 16),
              );
            } catch (e) {
              if (kDebugMode)
                debugPrint('near_me._centerOnUser animateCamera failed: $e');
              return;
            }
          });
        } catch (e) {
          if (kDebugMode)
            debugPrint('near_me._centerOnUser _runWhenMapReady threw: $e');
        }

        if (mounted) {
          ref.read(nearMeProvider.notifier).setUserLocation(LatLng(lat, lng));
          _hasAlignedInitialCamera = true;
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('near_me._centerOnUser failed: $e');
    }
  }

  @override
  bool get wantKeepAlive => true;
}
