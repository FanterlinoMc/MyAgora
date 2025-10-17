import 'dart:async';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../Data/fire_store_streams.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/streams_providers.dart';
import '../../providers/store_porvider.dart';
import 'near_me/near_me_category_chips.dart';
import 'near_me/near_me_controller.dart';
import 'near_me/near_me_store_list.dart';

class NearMePage extends ConsumerStatefulWidget {
  const NearMePage({super.key});

  @override
  ConsumerState<NearMePage> createState() => _NearMePageState();
}

class _NearMePageState extends ConsumerState<NearMePage> {
  final _controller = Completer<GoogleMapController>();
  GoogleMapController? _mapController;
  late final TextEditingController _searchController;
  LatLng? _initialCenter;
  bool _mobileShowList = true;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchController.addListener(() {
      ref.read(nearMeProvider.notifier).setSearch(_searchController.text);
    });

    // Load cached/user location as initial center if available
    try {
      final cache = ref.read(cacheState);
      final lat = cache.lat;
      final lng = cache.lng;
      if (lat != 0 && lng != 0) {
        _initialCenter = LatLng(lat, lng);
      }
      // Sync selected category from cache to streams provider AFTER first frame
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final cachedCat = cache.randomMap?.toString();
        if (cachedCat != null && cachedCat.isNotEmpty && cachedCat != 'All') {
          ref.read(selectedCategoryProvider.notifier).state = cachedCat;
          ref.read(nearMeProvider.notifier).setCategory(cachedCat);
        } else {
          ref.read(selectedCategoryProvider.notifier).state = null; // All
          ref.read(nearMeProvider.notifier).setCategory('all');
        }
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(nearMeProvider);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: _buildResponsive(theme, state),
    );
  }

  Widget _buildResponsive(ThemeData theme, NearMeState state) {
    final isMobile = MediaQuery.of(context).size.width < 1000;
    if (isMobile) {
      return Column(
        children: [
          _buildTopBar(theme, state),
          Expanded(child: _buildBody(theme, state)),
        ],
      );
    }

    // Desktop/large screens: Google Maps-like overlay UI
    return Stack(
      children: [
        Positioned.fill(child: _buildMap(theme, state)),
        // Top search/category bar overlay
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _buildTopBar(theme, state),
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
                child: _buildSideList(theme, state),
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
            tooltip: 'Locate me',
            child: const Icon(Icons.my_location),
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
            } catch (_) {}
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
              color: theme.shadowColor.withValues(alpha: 0.1),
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
              color: theme.colorScheme.surface.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: theme.colorScheme.outline.withValues(alpha: 0.2),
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
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              cursorColor: theme.colorScheme.primary,
              decoration: InputDecoration(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                hintText: 'Search stores, categories, locations',
                prefixIcon:
                    Icon(Icons.search, color: theme.colorScheme.primary),
                border: InputBorder.none,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Locate me',
            onPressed: _centerOnUser,
            icon: const Icon(Icons.my_location),
          ),
        ],
      ),
    );
  }

  // Simple autocomplete suggestions under search bar using streams provider
  Widget _buildSearchSuggestions(ThemeData theme, NearMeState state) {
    if (_searchController.text.isEmpty) return const SizedBox.shrink();
    final storesAsync = ref.watch(storeMapFiltered);
    return SizedBox(
      height: 140,
      child: storesAsync.when(
        loading: () => const SizedBox.shrink(),
        error: (_, __) => const SizedBox.shrink(),
        data: (snapshot) {
          final q = _searchController.text.toLowerCase();
          final docs = snapshot.docs
              .where((d) {
                final name = (d['businessName'] ?? '').toString().toLowerCase();
                final cat = (d['categories'] ?? '').toString().toLowerCase();
                final addr =
                    (d['businesaddress'] ?? '').toString().toLowerCase();
                return name.contains(q) || cat.contains(q) || addr.contains(q);
              })
              .take(8)
              .toList();
          if (docs.isEmpty) return const SizedBox.shrink();
          return ListView.separated(
            itemCount: docs.length,
            separatorBuilder: (_, __) => Divider(
                height: 1,
                color: theme.colorScheme.outline.withValues(alpha: 0.1)),
            itemBuilder: (context, i) {
              final d = docs[i];
              return ListTile(
                dense: true,
                leading: const Icon(Icons.store),
                title: Text(d['businessName'] ?? ''),
                subtitle: Text(d['businesaddress'] ?? ''),
                onTap: () async {
                  _searchController.text = d['businessName'] ?? '';
                  ref
                      .read(nearMeProvider.notifier)
                      .setSearch(_searchController.text);
                  await _mapController?.animateCamera(
                    CameraUpdate.newLatLngZoom(
                      LatLng((d['latitude'] as num).toDouble(),
                          (d['longitude'] as num).toDouble()),
                      17,
                    ),
                  );
                  _updateCacheWithDoc(d);
                  _showStoreSheet(d);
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
              segments: const [
                ButtonSegment(value: true, label: Text('List')),
                ButtonSegment(value: false, label: Text('Map')),
              ],
              selected: {_mobileShowList},
              onSelectionChanged: (set) {
                if (set.isNotEmpty) {
                  setState(() => _mobileShowList = set.first);
                }
              },
            ),
          ),
          Expanded(
            child: _mobileShowList
                ? _buildSideList(theme, state)
                : _buildMap(theme, state),
          ),
        ],
      );
    }

    // Tablet/Desktop layout
    return Row(
      children: [
        AspectRatio(
          aspectRatio: 2,
          child: _buildMap(theme, state),
        ),
        Flexible(
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 380,
              child: Expanded(child: _buildSideList(theme, state)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMap(ThemeData theme, NearMeState state) {
    final cache = ref.watch(cacheState);
    final selectedCat = (cache.randomMap?.toString().isEmpty ?? true)
        ? 'All'
        : cache.randomMap.toString();
    final stream = CloudStreams().storeMapByCategory(selectedCat);
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width >= 1000;
    final mapPadding = isDesktop
        ? const EdgeInsets.fromLTRB(380 + 32, 120, 24, 96)
        : const EdgeInsets.fromLTRB(8, 8, 8, 96);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        final markers = <Marker>{};
        if (snapshot.hasData) {
          final q = state.searchQuery.toLowerCase();
          for (final d in snapshot.data!.docs) {
            final name = (d['businessName'] ?? '').toString().toLowerCase();
            final cat = (d['categories'] ?? '').toString().toLowerCase();
            final addr = (d['businesaddress'] ?? '').toString().toLowerCase();
            // Bounds filter
            if (state.visibleBounds != null) {
              final lat = (d['latitude'] as num?)?.toDouble();
              final lng = (d['longitude'] as num?)?.toDouble();
              if (lat == null || lng == null) continue;
              final withinLat =
                  lat >= state.visibleBounds!.southwest.latitude &&
                      lat <= state.visibleBounds!.northeast.latitude;
              final withinLng =
                  lng >= state.visibleBounds!.southwest.longitude &&
                      lng <= state.visibleBounds!.northeast.longitude;
              if (!(withinLat && withinLng)) continue;
            }
            if (q.isNotEmpty &&
                !name.contains(q) &&
                !cat.contains(q) &&
                !addr.contains(q)) {
              continue;
            }
            markers.add(
              Marker(
                markerId: MarkerId(d.id),
                position: LatLng((d['latitude'] as num).toDouble(),
                    (d['longitude'] as num).toDouble()),
                onTap: () {
                  _updateCacheWithDoc(d);
                  _showStoreSheet(d);
                },
                infoWindow: InfoWindow(title: d['businessName']),
              ),
            );
          }
        }

        return GoogleMap(
          initialCameraPosition: const CameraPosition(
            target: LatLng(29.9712422, 31.2740701),
            zoom: 14,
          ),
          myLocationEnabled: true,
          myLocationButtonEnabled: true,
          padding: mapPadding,
          onMapCreated: (c) {
            _mapController = c;
            if (!_controller.isCompleted) _controller.complete(c);
            if (_initialCenter != null) {
              _mapController!.moveCamera(
                CameraUpdate.newCameraPosition(
                  CameraPosition(target: _initialCenter!, zoom: 15),
                ),
              );
            }
          },
          onCameraIdle: () async {
            if (_mapController == null) return;
            final b = await _mapController!.getVisibleRegion();
            final center = LatLng(
              (b.northeast.latitude + b.southwest.latitude) / 2,
              (b.northeast.longitude + b.southwest.longitude) / 2,
            );
            final zoom = await _mapController!.getZoomLevel();
            ref
                .read(nearMeProvider.notifier)
                .setMapViewport(bounds: b, center: center, zoom: zoom);
          },
          markers: markers,
        );
      },
    );
  }

  Widget _buildSideList(ThemeData theme, NearMeState state) {
    final cache = ref.watch(cacheState);
    final selectedCatForList = (cache.randomMap?.toString().isEmpty ?? true)
        ? 'All'
        : cache.randomMap.toString();
    final stream = CloudStreams().storeMapByCategory(selectedCatForList);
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
                color: theme.colorScheme.outline.withValues(alpha: 0.1),
              ),
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.storefront),
              const SizedBox(width: 8),
              Text('Stores', style: theme.textTheme.titleMedium),
              const Spacer(),
              IconButton(
                tooltip: 'Refresh',
                icon: const Icon(Icons.refresh),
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
                  } catch (_) {}

                  // Reset providers and UI state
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
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: stream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text('No stores'));
              }
              var docs = snapshot.data!.docs;
              // Apply current map bounds filter to list for consistency
              if (state.visibleBounds != null) {
                docs = docs.where((d) {
                  final lat = (d['latitude'] as num?)?.toDouble();
                  final lng = (d['longitude'] as num?)?.toDouble();
                  if (lat == null || lng == null) return false;
                  final withinLat =
                      lat >= state.visibleBounds!.southwest.latitude &&
                          lat <= state.visibleBounds!.northeast.latitude;
                  final withinLng =
                      lng >= state.visibleBounds!.southwest.longitude &&
                          lng <= state.visibleBounds!.northeast.longitude;
                  return withinLat && withinLng;
                }).toList();
              }
              // Apply search query to side list
              final q = ref.read(nearMeProvider).searchQuery.toLowerCase();
              if (q.isNotEmpty) {
                docs = docs.where((d) {
                  final name =
                      (d['businessName'] ?? '').toString().toLowerCase();
                  final cat = (d['categories'] ?? '').toString().toLowerCase();
                  final addr =
                      (d['businesaddress'] ?? '').toString().toLowerCase();
                  return name.contains(q) ||
                      cat.contains(q) ||
                      addr.contains(q);
                }).toList();
              }
              if (docs.isEmpty) {
                return const Center(child: Text('No stores match your search'));
              }
              return NearMeStoreList(
                stores: docs,
                selectedStoreId: state.selectedStoreId,
                onTapStore: (doc) async {
                  ref.read(nearMeProvider.notifier).selectStore(doc.id);
                  _updateCacheWithDoc(doc);
                  await _mapController?.animateCamera(
                    CameraUpdate.newLatLngZoom(
                      LatLng((doc['latitude'] as num).toDouble(),
                          (doc['longitude'] as num).toDouble()),
                      17,
                    ),
                  );
                  _showStoreSheet(doc);
                },
                onViewProfile: (doc) {
                  _updateCacheWithDoc(doc);
                  context.push('/ProfileView');
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _updateCacheWithDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    try {
      final cache = ref.read(cacheState);
      if (d.data().containsKey('userId')) {
        cache.chanageRandomString(d['userId']);
      }
      cache.chanageName(d['businessName'] ?? '');
      final lat = (d['latitude'] as num?)?.toDouble();
      final lng = (d['longitude'] as num?)?.toDouble();
      if (lat != null) cache.chanageLat(lat);
      if (lng != null) cache.chanageLng(lng);
      cache.chanageRandomMap(d['categories'] ?? '');
      if (d.data().containsKey('photoUrl')) {
        cache.chanagePhotoUrl(d['photoUrl']);
      }
      cache.routeSates();
    } catch (_) {}
  }

  void _showStoreSheet(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        final data = doc.data();
        final name = (data['businessName'] ?? '').toString();
        final category = (data['categories'] ?? '').toString();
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
                    Navigator.of(context).pop();
                    final lat = (doc['latitude'] as num?)?.toDouble();
                    final lng = (doc['longitude'] as num?)?.toDouble();
                    if (lat != null && lng != null) {
                      await _mapController?.animateCamera(
                        CameraUpdate.newLatLngZoom(LatLng(lat, lng), 17),
                      );
                    }
                  },
                  child: const Text('View on Map'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.push('/ProfileView');
                  },
                  child: const Text('Store Profile'),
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
      await StoreProvider().getLocationPro();
      final cache = ref.read(cacheState);
      final lat = cache.lat;
      final lng = cache.lng;
      if (lat != 0 && lng != 0) {
        await _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(LatLng(lat, lng), 16),
        );
        ref.read(nearMeProvider.notifier).setUserLocation(LatLng(lat, lng));
      }
    } catch (_) {}
  }
}
