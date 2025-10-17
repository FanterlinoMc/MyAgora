import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class NearMeState {
  final bool isLoading;
  final String selectedCategory;
  final String searchQuery;
  final LatLng? userLocation;
  final LatLngBounds? visibleBounds;
  final LatLng? mapCenter;
  final double zoom;
  final String? selectedStoreId;

  const NearMeState({
    this.isLoading = false,
    this.selectedCategory = 'all',
    this.searchQuery = '',
    this.userLocation,
    this.visibleBounds,
    this.mapCenter,
    this.zoom = 16.0,
    this.selectedStoreId,
  });

  NearMeState copyWith({
    bool? isLoading,
    String? selectedCategory,
    String? searchQuery,
    LatLng? userLocation,
    LatLngBounds? visibleBounds,
    LatLng? mapCenter,
    double? zoom,
    String? selectedStoreId,
    bool clearSelected = false,
  }) {
    return NearMeState(
      isLoading: isLoading ?? this.isLoading,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      searchQuery: searchQuery ?? this.searchQuery,
      userLocation: userLocation ?? this.userLocation,
      visibleBounds: visibleBounds ?? this.visibleBounds,
      mapCenter: mapCenter ?? this.mapCenter,
      zoom: zoom ?? this.zoom,
      selectedStoreId:
          clearSelected ? null : (selectedStoreId ?? this.selectedStoreId),
    );
  }
}

class NearMeController extends StateNotifier<NearMeState> {
  NearMeController() : super(const NearMeState());

  void setLoading(bool value) => state = state.copyWith(isLoading: value);
  void setCategory(String value) =>
      state = state.copyWith(selectedCategory: value);
  void setSearch(String value) => state = state.copyWith(searchQuery: value);
  void setUserLocation(LatLng? loc) =>
      state = state.copyWith(userLocation: loc);
  void setMapViewport({LatLngBounds? bounds, LatLng? center, double? zoom}) =>
      state =
          state.copyWith(visibleBounds: bounds, mapCenter: center, zoom: zoom);
  void selectStore(String? storeId) =>
      state = state.copyWith(selectedStoreId: storeId);
}

final nearMeProvider =
    StateNotifierProvider<NearMeController, NearMeState>((ref) {
  return NearMeController();
});
