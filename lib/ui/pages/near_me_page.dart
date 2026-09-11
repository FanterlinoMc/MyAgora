// DIRECTION CONTRACT — Near me (spec 1e), the app's third tab
//
// THESIS: The rank rides on the pin. Proximity and standing are one reading,
//   not two, so the map is the page and the leader's pin is the only filled
//   one — the strongest shop nearby is findable without reading a list.
// OWN-WORLD: Accent #4FB8F0 from AgoraTokens on a float layer inset 16;
//   hairline outlines, no shadows, radius off the 9/11/13/16/18 scale. The
//   pins are painted from the same tokens the sheet's rank badges use, so the
//   map and the list are visibly one surface.
// STORY: The shopper opens the tab, sees where the good shops are before
//   reading a single name, taps the filled pin because it is obviously the
//   leader, and gets its distance and its opening hours without leaving the
//   map.
// FIRST VIEWPORT (424 × 764): search and category chips floating at the top,
//   a band of live map, then the sheet at ~42% showing the leader and its
//   nearest challengers. Dragging the sheet up turns the screen into the
//   ranked list — which is also what the shopper gets if the map tiles never
//   draw.
// HONESTY: Distance exists only where the shopper has given a location
//   signal, so it is absent by default rather than estimated, and the sheet
//   says so and offers the real control. Opening hours are the owner's own
//   free-text string, verbatim: `working_hours` is validated only for length,
//   so "open until 23:00" would be a claim the data cannot support. An
//   unranked store gets no rank badge and no numbered pin, only a dot.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../Widgets/design_tokens.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/error_mapper.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/realtime_ranking_providers.dart';
import '../../Widgets/state_builders.dart';
import 'explore/components/ranked_formatting.dart';
import 'explore/components/storefront.dart';
import 'explore/discover_providers.dart';
import 'near_me/near_me_category_chips.dart';
import 'near_me/near_me_controller.dart';
import 'near_me/near_me_data.dart';
import 'near_me/near_me_rank_pin.dart';
import 'near_me/near_me_store_list.dart';
import 'near_me/web/near_me_desktop_layout.dart';

class NearMePage extends ConsumerStatefulWidget {
  const NearMePage({super.key});

  @override
  ConsumerState<NearMePage> createState() => _NearMePageState();
}

class _NearMePageState extends ConsumerState<NearMePage>
    with AutomaticKeepAliveClientMixin {
  /// The sheet's resting height, as a fraction of the page.
  ///
  /// At 424×764 this leaves roughly 300px of live map above it — enough for a
  /// cluster of pins to read as a place rather than as a row of markers.
  static const double _sheetInitial = 0.42;
  static const double _sheetMin = 0.30;
  static const double _sheetMax = 0.94;

  GoogleMapController? _mapController;

  /// Set before the controller is released so any in-flight camera work stops
  /// rather than driving a disposed platform view. Manually disposing the
  /// controller here crashes the web plugin, so the `GoogleMap` widget is left
  /// to tear its own view down.
  bool _mapDisposed = false;

  final NearMePinCache _pins = NearMePinCache();
  Brightness? _pinBrightness;
  bool _pinsScheduled = false;

  late final TextEditingController _searchController;
  Timer? _searchDebounce;

  /// The camera is placed once, and never again after the shopper has moved
  /// it themselves.
  bool _cameraPlaced = false;
  bool _cameraScheduled = false;

  /// Which composition the last frame used — 1e below
  /// `AgoraTokens.webBreakpoint`, 4e at or above it — or null before the
  /// first frame. The map widget changes parent when this flips, so the
  /// platform view is rebuilt and the old controller must not be driven.
  bool? _wasDesktop;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchController.addListener(() {
      _searchDebounce?.cancel();
      _searchDebounce = Timer(const Duration(milliseconds: 300), () {
        if (!mounted) return;
        ref.read(nearMeProvider.notifier).setSearch(_searchController.text);
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    if (_pinBrightness != null && _pinBrightness != brightness) {
      // Pins carry theme colours baked into a bitmap, so a theme flip has to
      // repaint them rather than leave last night's pins on this morning's map.
      _pins.clear();
    }
    _pinBrightness = brightness;
  }

  @override
  void dispose() {
    _mapDisposed = true;
    _mapController = null;
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  /// Runs [action] against the map controller, or does nothing.
  ///
  /// Every camera move on this screen is a convenience: if the platform view
  /// is not ready, or has gone, the screen is still complete without it.
  Future<void> _withMap(
    Future<void> Function(GoogleMapController map) action,
  ) async {
    final map = _mapController;
    if (!mounted || _mapDisposed || map == null) return;
    try {
      await action(map);
    } catch (e) {
      if (kDebugMode) debugPrint('near_me: camera action failed: $e');
    }
  }

  Future<void> _flyTo(NearMeStore store) async {
    final lat = store.latitude;
    final lng = store.longitude;
    if (lat == null || lng == null) return;
    _cameraPlaced = true;
    await _withMap((map) => map.animateCamera(
          CameraUpdate.newLatLngZoom(LatLng(lat, lng), 16),
        ));
  }

  /// Asks the app's one location owner for a fix.
  ///
  /// `DeliveryFeeNotifier` is where the rest of the app reads the shopper's
  /// coordinates from, so filling it here lights up distances on the Ranked
  /// board and the store profile too — rather than this screen keeping a
  /// private location nobody else can see.
  Future<void> _useCurrentLocation() async {
    final delivery = ref.read(deliveryFeeNotifierProvider);
    final located = await delivery.getCurrentLocation(
      languageCode: Localizations.localeOf(context).languageCode,
    );
    if (!mounted || !located) return;

    _cameraPlaced = true;
    await _withMap((map) => map.animateCamera(
          CameraUpdate.newLatLngZoom(
            LatLng(delivery.customerLat, delivery.customerLng),
            14,
          ),
        ));
  }

  /// Places the camera once, on the first frame that has something to look at.
  ///
  /// `initialCameraPosition` has already put the map somewhere truthful; this
  /// is the refinement that frames the whole set. It does not mark itself done
  /// until the platform view actually exists, so a first frame that arrives
  /// before `onMapCreated` is retried rather than lost.
  void _placeCamera(List<NearMeStore> mapped, LatLng? user) {
    if (_cameraPlaced || _cameraScheduled || mapped.isEmpty) return;
    _cameraScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _cameraScheduled = false;
      if (!mounted || _mapDisposed || _mapController == null) return;
      _cameraPlaced = true;

      if (user != null) {
        // The shopper's own position is the honest centre of a "near me" map.
        _withMap((map) => map.animateCamera(
              CameraUpdate.newLatLngZoom(user, 14),
            ));
        return;
      }

      // With no location signal the camera frames the stores themselves —
      // never an invented position. One far outlier is not allowed to set the
      // zoom for everyone, so a span this wide falls back to the leader.
      var minLat = mapped.first.latitude!;
      var maxLat = minLat;
      var minLng = mapped.first.longitude!;
      var maxLng = minLng;
      for (final store in mapped) {
        minLat = minLat < store.latitude! ? minLat : store.latitude!;
        maxLat = maxLat > store.latitude! ? maxLat : store.latitude!;
        minLng = minLng < store.longitude! ? minLng : store.longitude!;
        maxLng = maxLng > store.longitude! ? maxLng : store.longitude!;
      }

      final anchor = nearMeLeader(mapped) ?? mapped.first;
      final spread = (maxLat - minLat).abs() > 1.5 ||
          (maxLng - minLng).abs() > 1.5 ||
          ((maxLat - minLat).abs() < 0.0005 &&
              (maxLng - minLng).abs() < 0.0005);

      if (spread) {
        _withMap((map) => map.animateCamera(
              CameraUpdate.newLatLngZoom(
                LatLng(anchor.latitude!, anchor.longitude!),
                13,
              ),
            ));
        return;
      }

      _withMap((map) => map.animateCamera(
            CameraUpdate.newLatLngBounds(
              LatLngBounds(
                southwest: LatLng(minLat, minLng),
                northeast: LatLng(maxLat, maxLng),
              ),
              AgoraTokens.s26 * 2,
            ),
          ));
    });
  }

  void _schedulePins(List<NearMePinSpec> specs) {
    if (_pinsScheduled) return;
    _pinsScheduled = true;

    final palette = NearMePinPalette.of(context);
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final painted = await _pins.ensure(
        specs,
        palette: palette,
        devicePixelRatio: devicePixelRatio,
      );
      _pinsScheduled = false;
      if (painted && mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final category = ref.watch(selectedDiscoverCategoryProvider);
    final state = ref.watch(nearMeProvider);
    final storesAsync = ref.watch(nearMeStoresProvider(category));
    final delivery = ref.watch(deliveryFeeNotifierProvider);
    final hasLocationSignal =
        delivery.customerLat != 0 && delivery.customerLng != 0;
    final user = hasLocationSignal
        ? LatLng(delivery.customerLat, delivery.customerLng)
        : null;

    final all = storesAsync.value ?? const <NearMeStore>[];
    final visible = filterNearMeStores(all, state.searchQuery);
    final leader = nearMeLeader(visible);
    final mapped =
        visible.where((store) => store.hasPosition).toList(growable: false);

    // The map widget is unmounted whenever nothing can be placed on it — a
    // search that matches only stores without coordinates is enough. Letting
    // the controller outlive its platform view is how the plugin ends up being
    // driven after disposal, so the reference goes when the widget does and
    // the camera re-places itself if the map comes back.
    if (mapped.isEmpty && _mapController != null) {
      _mapController = null;
      _mapDisposed = true;
      _cameraPlaced = false;
    }

    _placeCamera(mapped, user);

    final Widget mapLayer = mapped.isEmpty
        ? _MapAbsent(
            message: storesAsync.isLoading && all.isEmpty
                ? null
                : l10n.nearMeNoMappedStores,
          )
        : _buildMap(mapped, leader, user);

    void onTapStore(NearMeStore store) {
      ref.read(nearMeProvider.notifier).selectStore(store.id);
      _flyTo(store);
    }

    void onRetry() {
      ref.invalidate(rankingStreamProvider(category));
      ref.invalidate(browsingStoresProvider(category));
    }

    return Scaffold(
      backgroundColor: colorScheme.surface,
      // Screen 4e is this page at desktop width: the same state, the same
      // map, a different composition. Decided on the constraints this page is
      // actually given rather than on the window, and at the shared 900
      // breakpoint. Everything in the `Stack` below is 1e, reached unchanged
      // below 900.
      body: LayoutBuilder(
        builder: (context, constraints) {
          final desktop = constraints.maxWidth >= AgoraTokens.webBreakpoint;
          _noteComposition(desktop);

          if (desktop) {
            return NearMeDesktopLayout(
              mapLayer: mapLayer,
              hasMap: mapped.isNotEmpty,
              searchController: _searchController,
              storesAsync: storesAsync,
              stores: visible,
              selectedStoreId: state.selectedStoreId,
              leaderStoreId: leader?.id,
              hasLocationSignal: hasLocationSignal,
              isLocating: delivery.isLoading,
              onTapStore: onTapStore,
              onClearSelection: () =>
                  ref.read(nearMeProvider.notifier).selectStore(null),
              onUseCurrentLocation: _useCurrentLocation,
              onRetry: onRetry,
              onZoomIn: () => _withMap(
                (map) => map.animateCamera(CameraUpdate.zoomIn()),
              ),
              onZoomOut: () => _withMap(
                (map) => map.animateCamera(CameraUpdate.zoomOut()),
              ),
            );
          }

          return _buildMobile(
            mapLayer: mapLayer,
            storesAsync: storesAsync,
            visible: visible,
            state: state,
            leader: leader,
            hasLocationSignal: hasLocationSignal,
            isLocating: delivery.isLoading,
            onTapStore: onTapStore,
            onRetry: onRetry,
          );
        },
      ),
    );
  }

  /// Records which composition this frame uses, and on a flip releases the
  /// map controller.
  ///
  /// The `GoogleMap` changes parent between the two compositions, so Flutter
  /// builds it a new platform view and `onMapCreated` hands over a new
  /// controller. Until then the old one must not be driven, and the camera
  /// is allowed to place itself again so the new view frames the stores
  /// rather than sitting wherever `initialCameraPosition` put it. Fields only,
  /// no `setState`: this runs during layout, and `onMapCreated` rebuilds.
  void _noteComposition(bool desktop) {
    final was = _wasDesktop;
    _wasDesktop = desktop;
    if (was == null || was == desktop) return;
    _mapController = null;
    _mapDisposed = true;
    _cameraPlaced = false;
  }

  /// Screen 1e, exactly as it shipped: the map is the page and the ranked
  /// list is a sheet over it.
  Widget _buildMobile({
    required Widget mapLayer,
    required AsyncValue<List<NearMeStore>> storesAsync,
    required List<NearMeStore> visible,
    required NearMeState state,
    required NearMeStore? leader,
    required bool hasLocationSignal,
    required bool isLocating,
    required ValueChanged<NearMeStore> onTapStore,
    required VoidCallback onRetry,
  }) {
    return Stack(
      children: <Widget>[
        Positioned.fill(child: mapLayer),
        _FloatLayer(
          searchController: _searchController,
          onUseCurrentLocation: _useCurrentLocation,
          isLocating: isLocating,
        ),
        // Filled rather than left to the Stack's loose constraints: the
        // sheet sizes itself as a fraction of the height it is given, and a
        // loose box would hand it the wrong one.
        Positioned.fill(
          child: _Sheet(
            storesAsync: storesAsync,
            stores: visible,
            selectedStoreId: state.selectedStoreId,
            leaderStoreId: leader?.id,
            hasLocationSignal: hasLocationSignal,
            hasLeader: leader != null,
            initialSize: _sheetInitial,
            minSize: _sheetMin,
            maxSize: _sheetMax,
            onTapStore: onTapStore,
            onUseCurrentLocation: _useCurrentLocation,
            onRetry: onRetry,
          ),
        ),
      ],
    );
  }

  Widget _buildMap(
    List<NearMeStore> mapped,
    NearMeStore? leader,
    LatLng? user,
  ) {
    final brightness = Theme.of(context).brightness;
    final markers = <Marker>{};
    final missing = <NearMePinSpec>[];

    for (final store in mapped) {
      final spec = NearMePinSpec(
        rank: store.rank,
        isLeader: store.id == leader?.id,
        brightness: brightness,
      );

      final icon = _pins.iconFor(spec);
      if (icon == null) missing.add(spec);

      markers.add(
        Marker(
          markerId: MarkerId(store.id),
          position: LatLng(store.latitude!, store.longitude!),
          icon: icon ?? BitmapDescriptor.defaultMarker,
          anchor: nearMePinAnchor(spec),
          infoWindow: InfoWindow(title: store.name),
          onTap: () => ref.read(nearMeProvider.notifier).selectStore(store.id),
        ),
      );
    }

    if (missing.isNotEmpty) _schedulePins(missing);

    return GoogleMap(
      key: const PageStorageKey<String>('near-me-google-map'),
      initialCameraPosition: CameraPosition(
        target: user ??
            LatLng(mapped.first.latitude!, mapped.first.longitude!),
        zoom: 13,
      ),
      myLocationEnabled: user != null,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
      markers: markers,
      onMapCreated: (controller) {
        if (!mounted) return;
        // A rebuild, not a bare assignment: the camera placement waits for
        // this controller and only retries on the next frame.
        setState(() {
          _mapDisposed = false;
          _mapController = controller;
        });
      },
      onCameraMoveStarted: () => _cameraPlaced = true,
      onTap: (_) => ref.read(nearMeProvider.notifier).selectStore(null),
    );
  }

  @override
  bool get wantKeepAlive => true;
}

/// The map's stand-in when nothing here can be put on it.
///
/// Not a grey box: it says which of the two things is true — still loading, or
/// this category's stores have never recorded coordinates — and the sheet
/// below it still carries the full ranked list.
class _MapAbsent extends StatelessWidget {
  final String? message;

  const _MapAbsent({required this.message});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ColoredBox(
      color: colorScheme.surfaceContainerHighest.withOpacity(0.35),
      child: Center(
        child: message == null
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AgoraTokens.s26,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.map_outlined,
                      size: AgoraTokens.icon24,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: AgoraTokens.s10),
                    Text(
                      message!,
                      textAlign: TextAlign.center,
                      style: AgoraTokens.localized(
                        context,
                        AgoraTokens.body135,
                      ).copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// Search and categories, floating over the map at the spec's inset of 16.
class _FloatLayer extends StatelessWidget {
  final TextEditingController searchController;
  final VoidCallback onUseCurrentLocation;
  final bool isLocating;

  const _FloatLayer({
    required this.searchController,
    required this.onUseCurrentLocation,
    required this.isLocating,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return PositionedDirectional(
      top: MediaQuery.paddingOf(context).top + AgoraTokens.s16,
      start: AgoraTokens.s16,
      end: AgoraTokens.s16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // Spec 1e: search bar 46 h r14.
          Container(
            height: AgoraTokens.searchFieldFloating,
            decoration: BoxDecoration(
              color: colorScheme.surface.withOpacity(0.96),
              borderRadius: BorderRadius.circular(AgoraTokens.r14),
              border: Border.all(
                color: AgoraTokens.hairlineOn(context),
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            child: Row(
              children: <Widget>[
                const SizedBox(width: 12),
                Icon(
                  Icons.search_rounded,
                  size: AgoraTokens.icon19,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: searchController,
                    textAlignVertical: TextAlignVertical.center,
                    cursorColor: AgoraTokens.accentOn(context),
                    style: AgoraTokens.localized(
                      context,
                      AgoraTokens.body135,
                    ).copyWith(color: colorScheme.onSurface),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: l10n.nearMeSearchHint,
                      hintStyle: AgoraTokens.localized(
                        context,
                        AgoraTokens.body135,
                      ).copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ),
                ),
                // The one control that can turn distances on, kept inside the
                // bar so the map itself carries no floating furniture.
                IconButton(
                  onPressed: isLocating ? null : onUseCurrentLocation,
                  tooltip: l10n.useCurrentLocation,
                  iconSize: AgoraTokens.icon19,
                  visualDensity: VisualDensity.compact,
                  icon: isLocating
                      ? SizedBox(
                          width: AgoraTokens.icon17,
                          height: AgoraTokens.icon17,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AgoraTokens.accentOn(context),
                          ),
                        )
                      : Icon(
                          Icons.my_location_rounded,
                          color: AgoraTokens.accentOn(context),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AgoraTokens.s10),
          const NearMeCategoryChips(),
        ],
      ),
    );
  }
}

/// The ranked sheet (spec 1e: r22 top, handle 40×4).
class _Sheet extends StatelessWidget {
  final AsyncValue<List<NearMeStore>> storesAsync;
  final List<NearMeStore> stores;
  final String? selectedStoreId;
  final String? leaderStoreId;
  final bool hasLocationSignal;
  final bool hasLeader;
  final double initialSize;
  final double minSize;
  final double maxSize;
  final ValueChanged<NearMeStore> onTapStore;
  final VoidCallback onUseCurrentLocation;
  final VoidCallback onRetry;

  const _Sheet({
    required this.storesAsync,
    required this.stores,
    required this.selectedStoreId,
    required this.leaderStoreId,
    required this.hasLocationSignal,
    required this.hasLeader,
    required this.initialSize,
    required this.minSize,
    required this.maxSize,
    required this.onTapStore,
    required this.onUseCurrentLocation,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      initialChildSize: initialSize,
      minChildSize: minSize,
      maxChildSize: maxSize,
      builder: (context, controller) {
        return DecoratedBox(
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AgoraTokens.sheetTopRadius),
            ),
            border: Border(
              top: BorderSide(
                color: AgoraTokens.hairlineOn(context),
                width: AgoraTokens.hairlineWidth,
              ),
            ),
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AgoraTokens.sheetTopRadius),
            ),
            // One scrollable for the whole sheet, so a drag anywhere on it —
            // the handle included — moves the sheet.
            child: CustomScrollView(
              controller: controller,
              // Always scrollable, even when the rows do not fill the sheet.
              // Without this the default physics refuse a drag whenever the
              // content fits — which with two nearby stores, or an empty or
              // failed load, would freeze the sheet at its resting height and
              // take the ranked full-height view away exactly when it is the
              // only thing left.
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: <Widget>[
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      const _Handle(),
                      _SheetHeader(
                        count: stores.length,
                        hasLocationSignal: hasLocationSignal,
                        hasLeader: hasLeader,
                        onUseCurrentLocation: onUseCurrentLocation,
                      ),
                      _SelectedActions(store: _selected()),
                    ],
                  ),
                ),
                ..._bodySlivers(context),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height:
                        MediaQuery.paddingOf(context).bottom + AgoraTokens.s18,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  NearMeStore? _selected() {
    if (selectedStoreId == null) return null;
    for (final store in stores) {
      if (store.id == selectedStoreId) return store;
    }
    return null;
  }

  List<Widget> _bodySlivers(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    if (stores.isNotEmpty) {
      return <Widget>[
        NearMeStoreSliver(
          stores: stores,
          selectedStoreId: selectedStoreId,
          leaderStoreId: leaderStoreId,
          onTapStore: onTapStore,
        ),
      ];
    }

    final error = storesAsync.error;

    return <Widget>[
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AgoraTokens.mobilePageInset,
            vertical: AgoraTokens.s18,
          ),
          child: storesAsync.isLoading
              ? const Center(child: CircularProgressIndicator())
              : error != null
                  ? ErrorRetryWidget(
                      message: ErrorMapper.mapFirebaseException(error),
                      onRetry: onRetry,
                    )
                  : Text(
                      l10n.rankedBoardEmptyBody,
                      textAlign: TextAlign.center,
                      style:
                          AgoraTokens.localized(context, AgoraTokens.body135)
                              .copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
        ),
      ),
    ];
  }
}

/// Spec 1e: handle 40×4.
class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AgoraTokens.s10),
      child: Center(
        child: Container(
          width: AgoraTokens.sheetHandleWidth,
          height: AgoraTokens.bar4,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(
                  0.35,
                ),
            borderRadius: BorderRadius.circular(AgoraTokens.bar4 / 2),
          ),
        ),
      ),
    );
  }
}

class _SheetHeader extends StatelessWidget {
  final int count;
  final bool hasLocationSignal;
  final bool hasLeader;
  final VoidCallback onUseCurrentLocation;

  const _SheetHeader({
    required this.count,
    required this.hasLocationSignal,
    required this.hasLeader,
    required this.onUseCurrentLocation,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final isArabic = AgoraTokens.isArabic(context);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        0,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  isArabic
                      ? l10n.nearMeSheetEyebrow
                      : l10n.nearMeSheetEyebrow.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AgoraTokens.localized(context, AgoraTokens.eyebrow11)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              // Flexible, not bare: at a large text scale the count is the
              // one box in this row that could push past 320.
              Flexible(
                child: Text(
                  l10n.nearMeStoreCount(count, localeInt(context, count)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AgoraTokens.localized(context, AgoraTokens.label12)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          if (!hasLocationSignal)
            // The absence of distance is stated, and the control that fixes it
            // is right there — rather than a distance being guessed.
            Row(
              children: <Widget>[
                Flexible(
                  child: Text(
                    l10n.nearMeNoDistances,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        AgoraTokens.localized(context, AgoraTokens.footnote115)
                            .copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: GestureDetector(
                    onTap: onUseCurrentLocation,
                    child: Text(
                      l10n.useCurrentLocation,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          AgoraTokens.localized(context, AgoraTokens.label115)
                              .copyWith(color: AgoraTokens.accentOn(context)),
                    ),
                  ),
                ),
              ],
            )
          else if (hasLeader)
            Text(
              l10n.nearMeLeaderLegend,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AgoraTokens.localized(context, AgoraTokens.footnote115)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}

/// What a selected store can do, as one bar at the top of the sheet rather
/// than a control on every row — 320px of row has no space for a button, and
/// a per-row action would push the name out.
class _SelectedActions extends StatelessWidget {
  final NearMeStore? store;

  const _SelectedActions({required this.store});

  @override
  Widget build(BuildContext context) {
    final selected = store;
    if (selected == null) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        0,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              selected.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AgoraTokens.localized(context, AgoraTokens.title14)
                  .copyWith(color: colorScheme.onSurface),
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          Flexible(
            child: TextButton(
              onPressed: selected.profileId.isEmpty
                  ? null
                  : () => openStorefront(context, selected.profileId),
              style: TextButton.styleFrom(
                foregroundColor: AgoraTokens.accentOn(context),
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: Text(
                l10n.storeProfile,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AgoraTokens.localized(context, AgoraTokens.label125),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
