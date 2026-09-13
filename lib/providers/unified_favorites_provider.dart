import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../services/supabase/database/repositories/favorite_repository.dart';
import 'language_provider.dart';
import 'repository_providers.dart';
import 'supabase_auth_providers.dart';

enum FavoriteTargetType { store, product }

class FavoriteToggleResult {
  final bool success;
  final bool isFavorited;
  final String message;
  final Object? error;

  const FavoriteToggleResult({
    required this.success,
    required this.isFavorited,
    required this.message,
    this.error,
  });
}

class FavoritesState {
  final String? userId;
  final bool isHydrated;
  final Set<String> remoteStoreIds;
  final Set<String> remoteProductIds;
  final Map<String, bool> pendingOverrides;

  const FavoritesState({
    required this.userId,
    required this.isHydrated,
    required this.remoteStoreIds,
    required this.remoteProductIds,
    required this.pendingOverrides,
  });

  factory FavoritesState.empty() {
    return const FavoritesState(
      userId: null,
      isHydrated: false,
      remoteStoreIds: <String>{},
      remoteProductIds: <String>{},
      pendingOverrides: <String, bool>{},
    );
  }

  Set<String> get storeIds {
    final ids = Set<String>.from(remoteStoreIds);
    for (final entry in pendingOverrides.entries) {
      if (!entry.key.startsWith('store:')) {
        continue;
      }
      final id = entry.key.substring('store:'.length);
      if (entry.value) {
        ids.add(id);
      } else {
        ids.remove(id);
      }
    }
    return ids;
  }

  Set<String> get productIds {
    final ids = Set<String>.from(remoteProductIds);
    for (final entry in pendingOverrides.entries) {
      if (!entry.key.startsWith('product:')) {
        continue;
      }
      final id = entry.key.substring('product:'.length);
      if (entry.value) {
        ids.add(id);
      } else {
        ids.remove(id);
      }
    }
    return ids;
  }

  bool isStoreFavorite(String storeId) => storeIds.contains(storeId);
  bool isProductFavorite(String productId) => productIds.contains(productId);

  bool isPendingStore(String storeId) => pendingOverrides
      .containsKey(_favoriteKey(FavoriteTargetType.store, storeId));

  bool isPendingProduct(String productId) => pendingOverrides.containsKey(
        _favoriteKey(FavoriteTargetType.product, productId),
      );

  FavoritesState copyWith({
    String? userId,
    bool? isHydrated,
    Set<String>? remoteStoreIds,
    Set<String>? remoteProductIds,
    Map<String, bool>? pendingOverrides,
    bool clearUserId = false,
  }) {
    return FavoritesState(
      userId: clearUserId ? null : (userId ?? this.userId),
      isHydrated: isHydrated ?? this.isHydrated,
      remoteStoreIds: remoteStoreIds ?? this.remoteStoreIds,
      remoteProductIds: remoteProductIds ?? this.remoteProductIds,
      pendingOverrides: pendingOverrides ?? this.pendingOverrides,
    );
  }
}

class FavoritesController extends StateNotifier<FavoritesState> {
  FavoritesController(
    this._repository, {
    AppLocalizations Function()? localizations,
  })  : _localizations = localizations ?? (() => AppLocalizations('en')),
        super(FavoritesState.empty());

  final FavoriteRepository _repository;

  /// Resolved on every message, not once, so the EN/ع switch applies to the
  /// next toggle without re-subscribing the favourites stream.
  final AppLocalizations Function() _localizations;

  /// `{name}` when a name is known, else the name-less sentence: an English
  /// "store" or "product" noun dropped into an Arabic sentence reads badly.
  String _addedMessage(String? name) {
    final l10n = _localizations();
    final trimmed = name?.trim() ?? '';
    return trimmed.isEmpty
        ? l10n.favoriteAdded
        : l10n.favoriteAddedNamed(trimmed);
  }

  String _removedMessage(String? name) {
    final l10n = _localizations();
    final trimmed = name?.trim() ?? '';
    return trimmed.isEmpty
        ? l10n.favoriteRemoved
        : l10n.favoriteRemovedNamed(trimmed);
  }
  StreamSubscription<List<Map<String, dynamic>>>? _subscription;

  Future<void> bindUser(String? userId) async {
    if (state.userId == userId && (_subscription != null || userId == null)) {
      return;
    }

    await _subscription?.cancel();
    _subscription = null;

    if (userId == null || userId.isEmpty) {
      state = FavoritesState.empty();
      return;
    }

    state = FavoritesState(
      userId: userId,
      isHydrated: false,
      remoteStoreIds: const <String>{},
      remoteProductIds: const <String>{},
      pendingOverrides: const <String, bool>{},
    );

    _subscription = _repository.observeFavorites(userId).listen(
      _applyRemoteRows,
      onError: (_) {
        state = state.copyWith(isHydrated: true);
      },
    );
  }

  FavoriteToggleResult _unauthenticatedResult() {
    return FavoriteToggleResult(
      success: false,
      isFavorited: false,
      message: _localizations().favoriteSignInToManage,
    );
  }

  Future<FavoriteToggleResult> toggleStore({
    required String storeId,
    String? storeName,
  }) async {
    final userId = state.userId;
    if (userId == null || userId.isEmpty) {
      return _unauthenticatedResult();
    }

    final key = _favoriteKey(FavoriteTargetType.store, storeId);
    if (state.pendingOverrides.containsKey(key)) {
      return FavoriteToggleResult(
        success: true,
        isFavorited: state.isStoreFavorite(storeId),
        message: '',
      );
    }

    final shouldFavorite = !state.isStoreFavorite(storeId);
    _setOverride(key, shouldFavorite);

    try {
      if (shouldFavorite) {
        await _repository.addFavorite(
          userId: userId,
          storeId: storeId,
        );
      } else {
        await _repository.removeFavorite(
          userId: userId,
          storeId: storeId,
        );
      }

      final nextRemoteStoreIds = Set<String>.from(state.remoteStoreIds);
      if (shouldFavorite) {
        nextRemoteStoreIds.add(storeId);
      } else {
        nextRemoteStoreIds.remove(storeId);
      }

      state = state.copyWith(
        isHydrated: true,
        remoteStoreIds: nextRemoteStoreIds,
        pendingOverrides: _withoutOverride(key),
      );

      return FavoriteToggleResult(
        success: true,
        isFavorited: shouldFavorite,
        message: shouldFavorite
            ? _addedMessage(storeName)
            : _removedMessage(storeName),
      );
    } catch (error) {
      state = state.copyWith(
        pendingOverrides: _withoutOverride(key),
      );
      return FavoriteToggleResult(
        success: false,
        isFavorited: !shouldFavorite,
        message: _localizations().favoriteUpdateFailed,
        error: error,
      );
    }
  }

  Future<FavoriteToggleResult> toggleProduct({
    required String productId,
    required String storeId,
    String? productName,
  }) async {
    final userId = state.userId;
    if (userId == null || userId.isEmpty) {
      return _unauthenticatedResult();
    }

    final key = _favoriteKey(FavoriteTargetType.product, productId);
    if (state.pendingOverrides.containsKey(key)) {
      return FavoriteToggleResult(
        success: true,
        isFavorited: state.isProductFavorite(productId),
        message: '',
      );
    }

    final shouldFavorite = !state.isProductFavorite(productId);
    _setOverride(key, shouldFavorite);

    try {
      if (shouldFavorite) {
        await _repository.addFavoriteProduct(
          favoriteId: '${userId}_$productId',
          userId: userId,
          storeId: storeId,
          productId: productId,
        );
      } else {
        await _repository.removeFavoriteProduct(
          userId: userId,
          productId: productId,
        );
      }

      final nextRemoteProductIds = Set<String>.from(state.remoteProductIds);
      if (shouldFavorite) {
        nextRemoteProductIds.add(productId);
      } else {
        nextRemoteProductIds.remove(productId);
      }

      state = state.copyWith(
        isHydrated: true,
        remoteProductIds: nextRemoteProductIds,
        pendingOverrides: _withoutOverride(key),
      );

      return FavoriteToggleResult(
        success: true,
        isFavorited: shouldFavorite,
        message: shouldFavorite
            ? _addedMessage(productName)
            : _removedMessage(productName),
      );
    } catch (error) {
      state = state.copyWith(
        pendingOverrides: _withoutOverride(key),
      );
      return FavoriteToggleResult(
        success: false,
        isFavorited: !shouldFavorite,
        message: _localizations().favoriteUpdateFailed,
        error: error,
      );
    }
  }

  void _setOverride(String key, bool desired) {
    final overrides = Map<String, bool>.from(state.pendingOverrides);
    overrides[key] = desired;
    state = state.copyWith(pendingOverrides: overrides);
  }

  Map<String, bool> _withoutOverride(String key) {
    final overrides = Map<String, bool>.from(state.pendingOverrides);
    overrides.remove(key);
    return overrides;
  }

  void _applyRemoteRows(List<Map<String, dynamic>> rows) {
    final storeIds = <String>{};
    final productIds = <String>{};

    for (final row in rows) {
      final type = row['type']?.toString() ?? '';
      if (type == 'store') {
        final id =
            row['store_id']?.toString() ?? row['storeId']?.toString() ?? '';
        if (id.isNotEmpty) {
          storeIds.add(id);
        }
      } else if (type == 'product') {
        final id =
            row['product_id']?.toString() ?? row['productId']?.toString() ?? '';
        if (id.isNotEmpty) {
          productIds.add(id);
        }
      }
    }

    state = state.copyWith(
      isHydrated: true,
      remoteStoreIds: storeIds,
      remoteProductIds: productIds,
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

String _favoriteKey(FavoriteTargetType type, String id) {
  return '${type.name}:$id';
}

final unifiedFavoritesProvider =
    StateNotifierProvider<FavoritesController, FavoritesState>((ref) {
  final controller = FavoritesController(
    ref.watch(favoriteRepositoryProvider),
    localizations: () => AppLocalizations(ref.read(currentLanguageProvider)),
  );

  ref.listen<AsyncValue<dynamic>>(
    supabaseUserStreamProvider,
    (_, next) {
      controller.bindUser(next.value?.id);
    },
    fireImmediately: true,
  );

  ref.onDispose(controller.dispose);
  return controller;
});

final favoriteStoreIdsProvider = Provider<Set<String>>((ref) {
  return ref.watch(
    unifiedFavoritesProvider.select((state) => state.storeIds),
  );
});

final favoriteProductIdsProvider = Provider<Set<String>>((ref) {
  return ref.watch(
    unifiedFavoritesProvider.select((state) => state.productIds),
  );
});

final isStoreFavoritedProvider = Provider.family<bool, String>((ref, storeId) {
  return ref.watch(
    unifiedFavoritesProvider.select((state) => state.isStoreFavorite(storeId)),
  );
});

final isProductFavoritedProvider =
    Provider.family<bool, String>((ref, productId) {
  return ref.watch(
    unifiedFavoritesProvider.select(
      (state) => state.isProductFavorite(productId),
    ),
  );
});

final isStoreFavoritePendingProvider =
    Provider.family<bool, String>((ref, storeId) {
  return ref.watch(
    unifiedFavoritesProvider.select((state) => state.isPendingStore(storeId)),
  );
});

final isProductFavoritePendingProvider =
    Provider.family<bool, String>((ref, productId) {
  return ref.watch(
    unifiedFavoritesProvider
        .select((state) => state.isPendingProduct(productId)),
  );
});

final storeFavoriteCustomersProvider =
    StreamProvider.family<List<Map<String, dynamic>>, String>((ref, storeId) {
  return ref
      .watch(favoriteRepositoryProvider)
      .observeStoreFavoriteCustomers(storeId);
});

final storeFavoriteCountProvider = Provider.family<int, String>((ref, storeId) {
  return ref.watch(storeFavoriteCustomersProvider(storeId)).maybeWhen(
        data: (customers) => customers.length,
        orElse: () => 0,
      );
});
