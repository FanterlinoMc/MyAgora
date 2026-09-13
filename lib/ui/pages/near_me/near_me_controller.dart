import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the Near me screen (specs 9b / 8f) keeps for the session.
///
/// `nearMeProvider` is not auto-disposed, so everything here survives tab
/// switches and rebuilds for as long as the app runs — which is what "the map
/// band's collapsed state persists between visits" asks for.
///
/// The category filter lives here, not in `selectedCategoryProvider`. That
/// one is shared with the Ranked tab and feeds the ranking stream, so a chip
/// tap on this screen would silently change the board and refetch; these
/// chips narrow the shops already loaded instead.
class NearMeState {
  /// The header search: shop names only.
  final String searchQuery;

  /// Whether the header search field is showing.
  final bool searchOpen;

  /// The store whose pin is emphasised, or null.
  final String? selectedStoreId;

  /// The category chip in force, or null for "Nearest" (every shop).
  final String? categoryFilter;

  /// The 150px map band is folded away.
  final bool mapCollapsed;

  /// The map is showing at full height in place of the list.
  final bool fullMap;

  const NearMeState({
    this.searchQuery = '',
    this.searchOpen = false,
    this.selectedStoreId,
    this.categoryFilter,
    this.mapCollapsed = false,
    this.fullMap = false,
  });

  NearMeState copyWith({
    String? searchQuery,
    bool? searchOpen,
    String? selectedStoreId,
    bool clearSelected = false,
    String? categoryFilter,
    bool clearCategory = false,
    bool? mapCollapsed,
    bool? fullMap,
  }) {
    return NearMeState(
      searchQuery: searchQuery ?? this.searchQuery,
      searchOpen: searchOpen ?? this.searchOpen,
      selectedStoreId:
          clearSelected ? null : (selectedStoreId ?? this.selectedStoreId),
      categoryFilter:
          clearCategory ? null : (categoryFilter ?? this.categoryFilter),
      mapCollapsed: mapCollapsed ?? this.mapCollapsed,
      fullMap: fullMap ?? this.fullMap,
    );
  }
}

class NearMeController extends StateNotifier<NearMeState> {
  NearMeController() : super(const NearMeState());

  void setSearch(String value) => state = state.copyWith(searchQuery: value);

  void setSearchOpen(bool open) => state = open
      ? state.copyWith(searchOpen: true)
      : state.copyWith(searchOpen: false, searchQuery: '');

  void selectStore(String? storeId) => state = storeId == null
      ? state.copyWith(clearSelected: true)
      : state.copyWith(selectedStoreId: storeId);

  /// Null selects "Nearest".
  void setCategory(String? category) => state = category == null
      ? state.copyWith(clearCategory: true)
      : state.copyWith(categoryFilter: category);

  void setMapCollapsed(bool collapsed) =>
      state = state.copyWith(mapCollapsed: collapsed, fullMap: false);

  void setFullMap(bool full) =>
      state = state.copyWith(fullMap: full, mapCollapsed: false);
}

final nearMeProvider =
    StateNotifierProvider<NearMeController, NearMeState>((ref) {
  return NearMeController();
});
