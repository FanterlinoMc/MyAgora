import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Models/store.dart';
import '../../../providers/repository_providers.dart';
import '../../../providers/store_follows_provider.dart';

/// Data for the two side rails of screen 4d, the desktop feed.
///
/// Both are `autoDispose`: the rails only exist above 1272, and a narrower
/// window should not keep their subscriptions alive.

/// The stores the signed-in user follows, resolved to names and photos.
///
/// `store_follows` carries ids only, so the rail cannot render a name without
/// this. Empty while signed out or before the follow stream has hydrated — the
/// rail tells those two states apart from [storeFollowsProvider] itself, which
/// is the same distinction the Following tab makes.
///
/// Watched through a value key rather than through the whole state, for the
/// reason `feed_providers.dart` documents: `StoreFollowsState` has no `==`, so
/// every optimistic override is a new instance and watching the object would
/// refetch the rail two or three times per follow tap.
final followedStoresProvider =
    FutureProvider.autoDispose<List<StoreModel>>((ref) async {
  final followKey = ref.watch(storeFollowsProvider.select(_followSetKey));
  if (followKey == null || followKey.isEmpty) return const <StoreModel>[];

  final repository = ref.watch(storeRepositoryProvider);
  final stores = await repository.getStoresByIds(followKey.split(','));

  // Alphabetical, because the ids arrive in whatever order the follow stream
  // emits them and a list that reorders itself on every tick is unreadable.
  stores.sort((a, b) =>
      a.businessName.toLowerCase().compareTo(b.businessName.toLowerCase()));
  return stores;
});

/// A `==`-comparable stand-in for the follow set.
///
/// Null while signed out or unhydrated: the rail must not ask for stores it
/// does not yet know the user follows. Sorted so a set that arrives in a
/// different order does not read as a change.
String? _followSetKey(StoreFollowsState state) {
  if (!state.isSignedIn || !state.isHydrated) return null;
  final ids = state.storeIds.toList()..sort();
  return ids.join(',');
}

/// The newest active stores — the rail's "new stores worth a look".
///
/// Deliberately independent of the follow set, so following one store from the
/// panel does not re-query it. The panel filters out stores the user already
/// follows in the widget instead, which it can do from state it is already
/// watching.
///
/// Over-fetched: the panel shows a handful, and filtering happens after the
/// query.
final newStoresProvider =
    FutureProvider.autoDispose<List<StoreModel>>((ref) async {
  final repository = ref.watch(storeRepositoryProvider);
  return repository.getNewStores(limit: 8);
});
