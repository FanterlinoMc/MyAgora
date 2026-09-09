import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What screen 1e keeps between frames: the sheet's search box and which
/// store the map and the sheet are agreeing to point at.
///
/// The category deliberately does not live here. It is
/// `selectedCategoryProvider`, the same value the Ranked tab reads, so
/// switching to Coffee on one tab does not leave the other showing Fashion.
///
/// Nor does the map viewport. The sheet lists stores by rank, not by what
/// happens to be on screen, so the camera is a view onto the data rather than
/// a query against it.
class NearMeState {
  final String searchQuery;

  /// The store the sheet has highlighted and the camera has flown to, or null.
  final String? selectedStoreId;

  const NearMeState({
    this.searchQuery = '',
    this.selectedStoreId,
  });

  NearMeState copyWith({
    String? searchQuery,
    String? selectedStoreId,
    bool clearSelected = false,
  }) {
    return NearMeState(
      searchQuery: searchQuery ?? this.searchQuery,
      selectedStoreId:
          clearSelected ? null : (selectedStoreId ?? this.selectedStoreId),
    );
  }
}

class NearMeController extends StateNotifier<NearMeState> {
  NearMeController() : super(const NearMeState());

  void setSearch(String value) => state = state.copyWith(searchQuery: value);

  void selectStore(String? storeId) => state = storeId == null
      ? state.copyWith(clearSelected: true)
      : state.copyWith(selectedStoreId: storeId);
}

final nearMeProvider =
    StateNotifierProvider<NearMeController, NearMeState>((ref) {
  return NearMeController();
});
