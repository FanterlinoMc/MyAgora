import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the Near me screen (specs 9b / 8f) keeps for the session.
///
/// `nearMeProvider` is not auto-disposed, so everything here survives tab
/// switches and rebuilds for as long as the app runs — which is what "the map
/// band's collapsed state persists between visits" asks for.
///
/// The category filter lives here, not in `rankedCategoryProvider`. That
/// one belongs to the Ranked tab and feeds the ranking stream, so a chip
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

  /// The "Open now" chip is on (feature 11): only stores whose structured
  /// hours say they are open at [nearMeClockProvider]'s minute are listed.
  /// Independent of [categoryFilter]; the two combine.
  final bool openNow;

  const NearMeState({
    this.searchQuery = '',
    this.searchOpen = false,
    this.selectedStoreId,
    this.categoryFilter,
    this.mapCollapsed = false,
    this.fullMap = false,
    this.openNow = false,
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
    bool? openNow,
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
      openNow: openNow ?? this.openNow,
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

  void setOpenNow(bool on) => state = state.copyWith(openNow: on);
}

final nearMeProvider =
    StateNotifierProvider<NearMeController, NearMeState>((ref) {
  return NearMeController();
});

/// The minute Near me judges "open" and "closed" at (feature 11).
///
/// One clock for the whole screen, so the "Open now" chip's result and every
/// row's "Open · closes …" line always agree. `NearMePage` writes it at each
/// minute boundary while its tab is visible, stops while the shell pauses the
/// tab (`TickerMode`), and catches up at once when the tab returns. Only the
/// row status lines watch it; the page rebuilds on a tick only when the chip
/// is on and the set of open stores actually changed.
final nearMeClockProvider = StateProvider<DateTime>((ref) => DateTime.now());
