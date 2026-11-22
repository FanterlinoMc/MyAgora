// DIRECTION CONTRACT — Near me (specs 9b located · 8f no location)
//
// THESIS: Getting there. Which shop, how far, how do I go. Distance is the
//   organising fact; the ranking lives on the Ranked tab. The only rank left
//   on this screen is the no-location fallback, labelled as a substitute.
// TWO DESIGNS: the screen assumes neither a location nor a map. Without a
//   location (8f) it renders a permission card and a ranked "meanwhile" list —
//   never 9b with blank distances. With one (9b) it renders a header naming
//   where the fix resolved to, a collapsible 150px map band of plain dots, the
//   filter chips, and shops by distance.
// HONESTY: Distance only from a real location signal, never estimated.
//   Opening hours verbatim ("Hours as written: …"), never parsed into open or
//   closed — which is also why there is no "Open now" chip. No ETA anywhere.
//   The area name is the reverse-geocoded line the location store already
//   holds; with none (always, on web, until the Geocoding API is enabled) the
//   header states the count alone.
// DESKTOP (≥ 900): screen 4e's composition — rail and map — with the same
//   rules; see `near_me/web/near_me_desktop_layout.dart`.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../Widgets/design_tokens.dart';
import '../../Widgets/state_builders.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/error_mapper.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/delivery_fee.dart';
import '../../providers/realtime_ranking_providers.dart';
import 'explore/components/storefront.dart';
import 'explore/discover_providers.dart';
import 'near_me/near_me_category_chips.dart';
import 'near_me/near_me_controller.dart';
import 'near_me/near_me_data.dart';
import 'near_me/near_me_no_location.dart';
import 'near_me/near_me_pin.dart';
import 'near_me/near_me_store_list.dart';
import 'near_me/web/near_me_desktop_layout.dart';

/// Where the `GoogleMap` is mounted this frame. A change of slot is a change
/// of parent for the platform view, so the old controller must not be driven.
enum _MapSlot { none, band, full, desktop }

// Redesign (2026-11-22): titles in the heading face at semibold, the
// "{n} shops · from {area}" line in muted ink at medium (`.nm-title`,
// `.nm-sub`).
const TextStyle _titleLocated = TextStyle(
  fontFamily: AgoraTokens.headingFamily,
  fontSize: 24,
  fontWeight: FontWeight.w600,
  height: 1.15,
);
const TextStyle _titleNoLocation = TextStyle(
  fontFamily: AgoraTokens.headingFamily,
  fontSize: 24,
  fontWeight: FontWeight.w600,
  height: 1.15,
);
const TextStyle _sub = TextStyle(
  fontSize: 13,
  fontWeight: FontWeight.w500,
  height: 1.4,
);

class NearMePage extends ConsumerStatefulWidget {
  const NearMePage({super.key});

  @override
  ConsumerState<NearMePage> createState() => _NearMePageState();
}

class _NearMePageState extends ConsumerState<NearMePage>
    with AutomaticKeepAliveClientMixin {
  /// Spec 9b: "Map band … Height 150".
  static const double _bandHeight = 150;

  /// How long a mounted map may take to report itself before the band says
  /// "Map unavailable". The list never waits on it.
  static const Duration _mapPatience = Duration(seconds: 10);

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

  /// The camera is placed once per mounted map, and never again after the
  /// shopper has moved it themselves.
  bool _cameraPlaced = false;
  bool _cameraScheduled = false;

  _MapSlot? _mapSlot;
  Timer? _mapWait;
  bool _mapTimedOut = false;

  /// A location failure is only worded once this screen has asked — the
  /// store's issue may otherwise be checkout's.
  bool _askedForLocation = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(nearMeProvider).searchQuery,
    );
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
      // Each pin's ring is the page colour baked into a bitmap, so a theme
      // flip repaints them.
      _pins.clear();
    }
    _pinBrightness = brightness;
    // `TickerMode.of` registers a dependency, so this runs again whenever the
    // shell pauses or resumes the tab.
    _syncClock(TickerMode.of(context));
  }

  // ── The minute clock behind "Open now" (feature 11) ──────────────────────
  //
  // `nearMeClockProvider` is written at each minute boundary (a status can
  // only change on a whole minute) while the tab is visible. A `Timer` is not
  // a ticker, so `TickerMode` does not stop it by itself: the timer is
  // cancelled when the shell pauses the tab and restarted, with an immediate
  // catch-up, when it returns. Only `NearMeHoursText` watches the clock; the
  // page listens, and rebuilds only when the Open now chip is on and the set
  // of open stores changed.

  Timer? _clockTimer;
  bool? _clockActive;

  /// The open store ids the list on screen was filtered with.
  Set<String> _openIdsShown = const <String>{};

  void _syncClock(bool active) {
    if (_clockActive == active) return;
    _clockActive = active;
    _clockTimer?.cancel();
    _clockTimer = null;
    if (!active) return;
    // Not written during this build: a provider may not change while the tree
    // is building. A tab hidden for an hour must not show an hour-old status.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _clockActive == true) _tickClock();
    });
    _scheduleClock();
  }

  void _scheduleClock() {
    final now = DateTime.now();
    final nextMinute = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute + 1,
    );
    // A one-shot per minute, re-aimed at each boundary, so it never drifts.
    _clockTimer = Timer(
      nextMinute.difference(now) + const Duration(milliseconds: 50),
      () {
        if (!mounted || _clockActive != true) return;
        _tickClock();
        _scheduleClock();
      },
    );
  }

  void _tickClock() {
    ref.read(nearMeClockProvider.notifier).state = DateTime.now();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _mapDisposed = true;
    _mapController = null;
    _mapWait?.cancel();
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
  /// coordinates from — checkout included — so filling it here lights up
  /// distances on the Ranked board and the store profile too, rather than
  /// this screen keeping a private location nobody else can see.
  Future<void> _useCurrentLocation() async {
    setState(() => _askedForLocation = true);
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

  /// The location chooser behind the header's area, on native: type an
  /// address, or take the device's fix again.
  void _chooseLocation() {
    showNearMeAddressSheet(context, onUseLocation: _useCurrentLocation);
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
      // zoom for everyone, so a span this wide falls back to one store.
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

      final anchor = nearMeNearest(mapped) ?? mapped.first;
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

  /// Records where the map is mounted this frame, and on a change releases
  /// the controller and restarts the wait for the new view.
  ///
  /// The band, the full-height view and the desktop map are three different
  /// parents, so Flutter builds each a new platform view and `onMapCreated`
  /// hands over a new controller. Until then the old one must not be driven,
  /// and the camera may place itself again. Fields only, no `setState`: this
  /// runs during layout.
  void _noteMapSlot(_MapSlot slot) {
    final was = _mapSlot;
    _mapSlot = slot;
    if (was == slot) return;
    _mapController = null;
    _mapDisposed = true;
    _cameraPlaced = false;
    _mapTimedOut = false;
    _mapWait?.cancel();
    _mapWait = null;
    if (slot == _MapSlot.none) return;
    _mapWait = Timer(_mapPatience, () {
      if (!mounted || _mapController != null) return;
      setState(() => _mapTimedOut = true);
    });
  }

  /// Only the failures of a request this screen made, and only the location
  /// ones — a typed address reports in its own sheet.
  String? _locationIssue(AppLocalizations l10n, DeliveryLocationIssue? issue) {
    if (!_askedForLocation) return null;
    return switch (issue) {
      DeliveryLocationIssue.locationDenied ||
      DeliveryLocationIssue.locationServicesOff ||
      DeliveryLocationIssue.locationFailed =>
        nearMeLocationIssueText(l10n, issue),
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(nearMeProvider);
    // Every store, not the Ranked tab's category: this screen's chips narrow
    // the shops it has, and `rankedCategoryProvider` belongs to the board.
    final storesAsync = ref.watch(nearMeStoresProvider('All'));
    final delivery = ref.watch(deliveryFeeNotifierProvider);
    final hasLocationSignal =
        delivery.customerLat != 0 && delivery.customerLng != 0;
    final user = hasLocationSignal
        ? LatLng(delivery.customerLat, delivery.customerLng)
        : null;

    final all = storesAsync.value ?? const <NearMeStore>[];
    final loading = storesAsync.isLoading && all.isEmpty;
    final categories = nearMeCategoriesPresent(all);
    final activeCategory = _presentCategory(categories, state.categoryFilter);

    // Open now (feature 11). One clock for the chip and the row labels, so
    // they cannot disagree. A tick rebuilds this page only when the chip is
    // on and the set of open stores changed; the labels rebuild themselves.
    final now = ref.read(nearMeClockProvider);
    ref.listen<DateTime>(nearMeClockProvider, (previous, next) {
      if (!ref.read(nearMeProvider).openNow) return;
      final stores =
          ref.read(nearMeStoresProvider('All')).value ?? const <NearMeStore>[];
      if (!setEquals(nearMeOpenIds(stores, next), _openIdsShown)) {
        setState(() {});
      }
    });
    final showOpenNow = state.openNow || nearMeAnyStructuredHours(all);
    _openIdsShown =
        state.openNow ? nearMeOpenIds(all, now) : const <String>{};

    // Search and chips exist only on the located screen. Order: name search,
    // then Open now, then the category chip, so category counts count what
    // the Open now chip leaves.
    final searched = hasLocationSignal
        ? filterNearMeOpenNow(
            filterNearMeStores(all, state.searchQuery),
            openNow: state.openNow,
            now: now,
          )
        : all;
    final listed = hasLocationSignal
        ? filterNearMeByCategory(searched, activeCategory)
        : all;
    // Desktop's Open now count: open stores under the name search and the
    // category chip, whether or not the chip is on.
    final openNowCount = hasLocationSignal
        ? filterNearMeByCategory(
            filterNearMeOpenNow(
              filterNearMeStores(all, state.searchQuery),
              openNow: true,
              now: now,
            ),
            activeCategory,
          ).length
        : 0;
    final mapped =
        listed.where((store) => store.hasPosition).toList(growable: false);
    final selectedId = mapped.any((s) => s.id == state.selectedStoreId)
        ? state.selectedStoreId
        : null;
    final primaryId = selectedId ?? nearMeNearest(mapped)?.id;

    _placeCamera(mapped, user);

    final issue = _locationIssue(l10n, delivery.issue);
    final area = hasLocationSignal ? nearMeAreaLabel(delivery) : null;
    final VoidCallback? onTypeAddress = nearMeCanTypeAddress
        ? () => showNearMeAddressSheet(context)
        : null;
    final VoidCallback? onAreaTap =
        area != null && nearMeCanTypeAddress ? _chooseLocation : null;

    void onRetry() {
      ref.invalidate(rankingStreamProvider('All'));
      ref.invalidate(browsingStoresProvider('All'));
    }

    return Scaffold(
      backgroundColor: colorScheme.surface,
      // Decided on the constraints this page is actually given, at the shared
      // 900 breakpoint.
      body: LayoutBuilder(
        builder: (context, constraints) {
          final desktop = constraints.maxWidth >= AgoraTokens.webBreakpoint;
          // The shells keep this tab mounted once visited and pause it while
          // hidden (TickerMode). A paused Near me holds no map: a hidden
          // Google Map kept fetching tiles behind the other tabs, which on a
          // budget phone is felt everywhere. Returning builds the map again.
          final active = TickerMode.of(context);
          final slot = (mapped.isEmpty || !active)
              ? _MapSlot.none
              : desktop
                  ? _MapSlot.desktop
                  : (!hasLocationSignal || state.mapCollapsed)
                      ? _MapSlot.none
                      : state.fullMap
                          ? _MapSlot.full
                          : _MapSlot.band;
          _noteMapSlot(slot);

          Widget mapArea({required bool interactive}) => _buildMapArea(
                mapped: mapped,
                primaryId: primaryId,
                user: user,
                loading: loading,
                interactive: interactive,
                slot: slot,
              );

          if (desktop) {
            return NearMeDesktopLayout(
              mapLayer: mapArea(interactive: true),
              hasMap: mapped.isNotEmpty,
              searchController: _searchController,
              storesAsync: storesAsync,
              stores: listed,
              searchedStores: searched,
              categories: categories,
              activeCategory: activeCategory,
              onSelectCategory: (category) =>
                  ref.read(nearMeProvider.notifier).setCategory(category),
              showOpenNow: showOpenNow,
              openNow: state.openNow,
              onOpenNowChanged: (on) =>
                  ref.read(nearMeProvider.notifier).setOpenNow(on),
              openNowCount: openNowCount,
              selectedStoreId: selectedId,
              hasLocationSignal: hasLocationSignal,
              isLocating: delivery.isLoading,
              area: area,
              onAreaTap: onAreaTap,
              locationIssue: issue,
              onTypeAddress: onTypeAddress,
              onTapStore: (store) {
                ref.read(nearMeProvider.notifier).selectStore(store.id);
                _flyTo(store);
              },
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

          if (!hasLocationSignal) {
            return _buildNoLocation(
              isLocating: delivery.isLoading,
              issue: issue,
              onTypeAddress: onTypeAddress,
            );
          }

          final header = _LocatedHeader(
            count: loading ? null : listed.length,
            area: area,
            onAreaTap: onAreaTap,
            searchOpen: state.searchOpen,
            onToggleSearch: _toggleSearch,
          );

          if (slot == _MapSlot.full) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                header,
                if (state.searchOpen)
                  _SearchField(
                    controller: _searchController,
                    onClose: () => _toggleSearch(false),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AgoraTokens.mobilePageInset,
                      14,
                      AgoraTokens.mobilePageInset,
                      AgoraTokens.mobilePageInset,
                    ),
                    child: _MapFrame(
                      height: null,
                      map: mapArea(interactive: true),
                      endPill: _MapPill(
                        icon: Icons.close_fullscreen_rounded,
                        label: l10n.nearMeV2BackToList,
                        onTap: () =>
                            ref.read(nearMeProvider.notifier).setFullMap(false),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          return _buildLocated(
            header: header,
            state: state,
            storesAsync: storesAsync,
            listed: listed,
            mapped: mapped,
            categories: categories,
            activeCategory: activeCategory,
            showOpenNow: showOpenNow,
            selectedId: selectedId,
            mapArea: state.mapCollapsed ? null : mapArea(interactive: false),
            onRetry: onRetry,
          );
        },
      ),
    );
  }

  void _toggleSearch(bool open) {
    if (!open) _searchController.clear();
    ref.read(nearMeProvider.notifier).setSearchOpen(open);
  }

  /// The chip in force, spelled as the shops spell it — or null (Nearest)
  /// when the remembered category is no longer present.
  static String? _presentCategory(List<String> categories, String? wanted) {
    if (wanted == null) return null;
    final key = nearMeCategoryKey(wanted);
    for (final category in categories) {
      if (nearMeCategoryKey(category) == key) return category;
    }
    return null;
  }

  /// Spec 8f: title, permission card, and the ranked "meanwhile" list.
  Widget _buildNoLocation({
    required bool isLocating,
    required String? issue,
    required VoidCallback? onTypeAddress,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final padding = MediaQuery.paddingOf(context);

    return CustomScrollView(
      slivers: <Widget>[
        SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.mobilePageInset,
            padding.top + AgoraTokens.s18,
            AgoraTokens.mobilePageInset,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: Semantics(
              header: true,
              child: Text(
                l10n.navNearMe,
                style: AgoraTokens.localized(context, _titleNoLocation)
                    .copyWith(color: Theme.of(context).colorScheme.onSurface),
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.mobilePageInset,
            AgoraTokens.s18,
            AgoraTokens.mobilePageInset,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: NearMePermissionCard(
              onUseLocation: _useCurrentLocation,
              isLocating: isLocating,
              onTypeAddress: onTypeAddress,
              issue: issue,
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.mobilePageInset,
            22,
            AgoraTokens.mobilePageInset,
            padding.bottom + AgoraTokens.s18,
          ),
          sliver: const SliverToBoxAdapter(child: NearMeRankedFallback()),
        ),
      ],
    );
  }

  /// Spec 9b: header, map band, chips, shops by distance — one scrollable, so
  /// a raised text scale on a short screen scrolls instead of overflowing.
  Widget _buildLocated({
    required Widget header,
    required NearMeState state,
    required AsyncValue<List<NearMeStore>> storesAsync,
    required List<NearMeStore> listed,
    required List<NearMeStore> mapped,
    required List<String> categories,
    required String? activeCategory,
    required bool showOpenNow,
    required String? selectedId,
    required Widget? mapArea,
    required VoidCallback onRetry,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final notifier = ref.read(nearMeProvider.notifier);
    final bottom = MediaQuery.paddingOf(context).bottom;

    return CustomScrollView(
      slivers: <Widget>[
        SliverToBoxAdapter(child: header),
        if (state.searchOpen)
          SliverToBoxAdapter(
            child: _SearchField(
              controller: _searchController,
              onClose: () => _toggleSearch(false),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.mobilePageInset,
            14,
            AgoraTokens.mobilePageInset,
            0,
          ),
          sliver: SliverToBoxAdapter(
            child: mapArea == null
                ? _ShowMapButton(onTap: () => notifier.setMapCollapsed(false))
                : _MapFrame(
                    height: _bandHeight,
                    map: mapArea,
                    startPill: _MapPill(
                      icon: Icons.expand_less_rounded,
                      label: l10n.nearMeV2HideMap,
                      onTap: () => notifier.setMapCollapsed(true),
                    ),
                    endPill: mapped.isEmpty
                        ? null
                        : _MapPill(
                            icon: Icons.open_in_full_rounded,
                            label: l10n.nearMeV2FullMap,
                            onTap: () => notifier.setFullMap(true),
                          ),
                  ),
          ),
        ),
        if (categories.isNotEmpty || showOpenNow)
          SliverPadding(
            // Spec 14 above the chips; the chips' 44 hit area supplies 7 of it.
            padding: const EdgeInsets.only(top: 7),
            sliver: SliverToBoxAdapter(
              child: NearMeFilterChips(
                categories: categories,
                selected: activeCategory,
                onSelected: notifier.setCategory,
                showOpenNow: showOpenNow,
                openNow: state.openNow,
                onOpenNowChanged: notifier.setOpenNow,
                inset: AgoraTokens.mobilePageInset,
              ),
            ),
          ),
        if (listed.isNotEmpty)
          NearMeShopSliver(
            stores: listed,
            selectedStoreId: selectedId,
            onTapStore: (store) => openStorefront(context, store.profileId),
          )
        else
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AgoraTokens.mobilePageInset,
                vertical: AgoraTokens.s26,
              ),
              child: storesAsync.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : storesAsync.error != null
                      ? ErrorRetryWidget(
                          message: ErrorMapper.mapFirebaseException(
                            storesAsync.error!,
                          ),
                          onRetry: onRetry,
                        )
                      : Text(
                          state.searchQuery.trim().isNotEmpty
                              ? l10n.nearMeV2NoNameMatch
                              : state.openNow
                                  ? l10n.nearMeOpenNowEmpty
                                  : l10n.rankedBoardEmptyBody,
                          textAlign: TextAlign.center,
                          style: AgoraTokens.localized(
                            context,
                            AgoraTokens.body135,
                          ).copyWith(color: colorScheme.onSurfaceVariant),
                        ),
            ),
          ),
        SliverToBoxAdapter(
          child: SizedBox(height: bottom + AgoraTokens.s18),
        ),
      ],
    );
  }

  /// The map, or the placeholder that holds its place.
  ///
  /// The placeholder sits over the map until the platform view reports
  /// itself, and says "Map unavailable" if it never does — the band keeps its
  /// geometry and the list below is unaffected. `google_maps_flutter` reports
  /// no tile failures, so a map that is created but draws no tiles (Android
  /// without `MAPS_API_KEY`) cannot be detected here.
  ///
  /// Decorative to a screen reader: the list is the content.
  Widget _buildMapArea({
    required List<NearMeStore> mapped,
    required String? primaryId,
    required LatLng? user,
    required bool loading,
    required bool interactive,
    required _MapSlot slot,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final String? caption = mapped.isEmpty
        ? (loading ? null : l10n.nearMeNoMappedStores)
        : (_mapTimedOut ? l10n.nearMeV2MapUnavailable : null);

    return ExcludeSemantics(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (mapped.isNotEmpty && slot != _MapSlot.none)
            _buildMap(
              mapped: mapped,
              primaryId: primaryId,
              user: user,
              interactive: interactive,
              slot: slot,
            ),
          if (mapped.isEmpty || slot == _MapSlot.none || _mapController == null)
            _MapPlaceholder(caption: caption),
        ],
      ),
    );
  }

  Widget _buildMap({
    required List<NearMeStore> mapped,
    required String? primaryId,
    required LatLng? user,
    required bool interactive,
    required _MapSlot slot,
  }) {
    final brightness = Theme.of(context).brightness;
    final markers = <Marker>{};
    final missing = <NearMePinSpec>[];

    for (final store in mapped) {
      final spec = NearMePinSpec(
        primary: store.id == primaryId,
        brightness: brightness,
      );

      final icon = _pins.iconFor(spec);
      if (icon == null) missing.add(spec);

      markers.add(
        Marker(
          markerId: MarkerId(store.id),
          position: LatLng(store.latitude!, store.longitude!),
          icon: icon ?? BitmapDescriptor.defaultMarker,
          anchor: nearMePinAnchor,
          infoWindow: InfoWindow(title: store.name),
          onTap: () => ref.read(nearMeProvider.notifier).selectStore(store.id),
        ),
      );
    }

    if (missing.isNotEmpty) _schedulePins(missing);

    return GoogleMap(
      key: ValueKey<String>('near-me-google-map-${slot.name}'),
      initialCameraPosition: CameraPosition(
        target: user ?? LatLng(mapped.first.latitude!, mapped.first.longitude!),
        zoom: 13,
      ),
      myLocationEnabled: user != null,
      myLocationButtonEnabled: false,
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
      // Google's own camera control (the round arrows button, web only) sat
      // on the band's "Full map" pill. The page has its own controls: zoom
      // and locate on desktop, the pills and pinch on phones.
      webCameraControlEnabled: false,
      // The band is a preview inside a scrolling page: it does not take the
      // page's drags. "Full map" is where the map is handled.
      scrollGesturesEnabled: interactive,
      zoomGesturesEnabled: interactive,
      rotateGesturesEnabled: interactive,
      tiltGesturesEnabled: interactive,
      markers: markers,
      onMapCreated: (controller) {
        if (!mounted) return;
        _mapWait?.cancel();
        // A rebuild, not a bare assignment: the camera placement waits for
        // this controller and only retries on the next frame.
        setState(() {
          _mapDisposed = false;
          _mapTimedOut = false;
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

/// Spec 9b header: "Near me", then "{n} shops · from {area}" in muted ink,
/// and the 38×38 search button with a 44×44 hit area.
class _LocatedHeader extends StatelessWidget {
  /// Null while the first load is in flight — never "0 shops" by accident.
  final int? count;
  final String? area;
  final VoidCallback? onAreaTap;
  final bool searchOpen;
  final ValueChanged<bool> onToggleSearch;

  const _LocatedHeader({
    required this.count,
    required this.area,
    required this.onAreaTap,
    required this.searchOpen,
    required this.onToggleSearch,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final top = MediaQuery.paddingOf(context).top;

    final subParts = <String>[
      if (count != null) nearMeShopCount(context, l10n, count!),
      if (area != null) l10n.nearMeV2FromArea(area!),
    ];
    final subStyle = AgoraTokens.localized(context, _sub)
        .copyWith(color: colorScheme.onSurfaceVariant);

    Widget? sub;
    if (subParts.isNotEmpty) {
      final text = Text(
        subParts.join(' · '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: subStyle,
      );
      sub = onAreaTap == null
          ? Padding(padding: const EdgeInsets.only(top: 6), child: text)
          : Semantics(
              button: true,
              hint: l10n.nearMeV2ChangeLocation,
              child: InkWell(
                onTap: onAreaTap,
                borderRadius: BorderRadius.circular(AgoraTokens.r9),
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(minHeight: nearMeHitTarget),
                  child: Row(
                    children: <Widget>[
                      Flexible(child: text),
                      Icon(
                        Icons.expand_more_rounded,
                        size: 16,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            );
    }

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        top + AgoraTokens.s18,
        // The search button's hit area overhangs its drawn box by 3 on the
        // start side only, so its drawn edge still sits on the page inset.
        AgoraTokens.mobilePageInset,
        0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Semantics(
                  header: true,
                  child: Text(
                    l10n.navNearMe,
                    style: AgoraTokens.localized(context, _titleLocated)
                        .copyWith(color: colorScheme.onSurface),
                  ),
                ),
                if (sub != null) sub,
              ],
            ),
          ),
          const SizedBox(width: 12),
          Tooltip(
            message:
                searchOpen ? l10n.nearMeV2CloseSearch : l10n.nearMeV2SearchShops,
            child: Semantics(
              button: true,
              label: searchOpen
                  ? l10n.nearMeV2CloseSearch
                  : l10n.nearMeV2SearchShops,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onToggleSearch(!searchOpen),
                child: SizedBox(
                  width: nearMeHitTarget,
                  height: nearMeHitTarget,
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    // Redesign `.ma-iconbtn` on a control edge: the card
                    // surface, a 1px outline, radius 12, ink glyph.
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(AgoraTokens.r12),
                        border: Border.all(color: colorScheme.outline),
                      ),
                      child: Icon(
                        searchOpen
                            ? Icons.close_rounded
                            : Icons.search_outlined,
                        size: 20,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The header search, opened by the search button: shop names within the
/// nearby list.
class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onClose;

  const _SearchField({required this.controller, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final style = AgoraTokens.localized(context, AgoraTokens.body135);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        14,
        AgoraTokens.mobilePageInset,
        0,
      ),
      child: Container(
        constraints: const BoxConstraints(minHeight: nearMeHitTarget),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
        // Redesign `.ma-search`: a pill on the card surface, control edge.
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AgoraTokens.pill),
          border: Border.all(color: colorScheme.outline),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              Icons.search_outlined,
              size: AgoraTokens.icon18,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                autofocus: true,
                textInputAction: TextInputAction.search,
                cursorColor: colorScheme.primary,
                style: style.copyWith(color: colorScheme.onSurface),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 11),
                  hintText: l10n.nearMeV2SearchHint,
                  hintStyle:
                      style.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Radius 16, a 1px `outlineVariant` border (redesign `.nm-map`), clipped —
/// the band at 150, or the full-height view when [height] is null. Pills sit
/// inset 10 from the bottom corners.
class _MapFrame extends StatelessWidget {
  final double? height;
  final Widget map;
  final Widget? startPill;
  final Widget? endPill;

  const _MapFrame({
    required this.height,
    required this.map,
    this.startPill,
    this.endPill,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16);

    // The pill's 44 hit area overhangs its ~29 drawn box by about 7.5 above
    // and below, so its box is placed 7.5 lower to keep the drawn inset at 10.
    // Drawn 30 up, not 10: Google's logo (bottom start) and its attribution
    // line (bottom end) occupy the band's bottom ~26px, and its terms require
    // both to stay visible. At 10 the pills covered them.
    const double pillBottom = 30 - 7.5;

    return Container(
      height: height,
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            map,
            if (startPill != null)
              PositionedDirectional(
                start: 10,
                bottom: pillBottom,
                child: startPill!,
              ),
            if (endPill != null)
              PositionedDirectional(
                end: 10,
                bottom: pillBottom,
                child: endPill!,
              ),
          ],
        ),
      ),
    );
  }
}

/// "Full map" pill (redesign `.nm-pill`): the card surface, a control edge,
/// radius 12, a plum icon and a semibold ink label.
class _MapPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MapPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: nearMeHitTarget,
            minWidth: nearMeHitTarget,
          ),
          child: Center(
            widthFactor: 1,
            child: Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 12,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AgoraTokens.r12),
                border: Border.all(color: colorScheme.outline),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(icon, size: 15, color: colorScheme.primary),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    maxLines: 1,
                    style: AgoraTokens.localized(
                      context,
                      const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        height: 1,
                      ),
                    ).copyWith(color: colorScheme.onSurface),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The folded band: one 44-tall control that brings the map back, drawn as
/// the redesign's secondary button (card surface, control edge, plum label).
class _ShowMapButton extends StatelessWidget {
  final VoidCallback onTap;

  const _ShowMapButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final accent = colorScheme.primary;
    final radius = BorderRadius.circular(AgoraTokens.r12);

    return Material(
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: colorScheme.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: nearMeHitTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(Icons.map_outlined, size: 17, color: accent),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    l10n.nearMeV2ShowMap,
                    style: AgoraTokens.localized(context, AgoraTokens.label125)
                        .copyWith(color: accent, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The band's stand-in: the spec's placeholder pattern — 135° stripes over
/// `placeholder-fill` — with an uppercase caption, or nothing while loading.
class _MapPlaceholder extends StatelessWidget {
  final String? caption;

  const _MapPlaceholder({required this.caption});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isArabic = AgoraTokens.isArabic(context);

    return ColoredBox(
      // Redesign `.nm-map`: the inset fill (`--surface-2`) under the stripes.
      color: colorScheme.surfaceContainer,
      child: CustomPaint(
        painter: _StripePainter(colorScheme.onSurface.withOpacity(0.05)),
        child: caption == null
            ? const SizedBox.expand()
            : Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    isArabic ? caption! : caption!.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: AgoraTokens.localized(
                      context,
                      const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w500,
                        height: 1.4,
                        letterSpacing: 0.57, // .06em
                        // No monospace family: none is bundled, and one
                        // would override Alexandria on the Arabic caption.
                      ),
                    ).copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ),
              ),
      ),
    );
  }
}

class _StripePainter extends CustomPainter {
  final Color color;

  const _StripePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      // Stroke width is measured across the line, so the 8px band is 8.
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke;
    // Stripes 8 wide on a 16 period, measured across the 135° diagonal.
    const double step = 16 * 1.4142;
    for (double x = -size.height; x < size.width; x += step) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StripePainter oldDelegate) => oldDelegate.color != color;
}
