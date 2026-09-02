import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'repository_providers.dart';
import '../Models/store.dart';
import '../services/event_bus/app_event_bus.dart';

Stream<T> _periodicStream<T>(
  Future<T> Function() loader, {
  Duration interval = const Duration(seconds: 15),
}) async* {
  yield await loader();
  yield* Stream.periodic(interval).asyncMap((_) => loader());
}

// ============================================================================
// STORE PROVIDERS
// ============================================================================

class NearbyStoresParams {
  final double latitude;
  final double longitude;
  final double radiusKm;

  NearbyStoresParams({
    required this.latitude,
    required this.longitude,
    required this.radiusKm,
  });
}

// Get nearby stores
final nearbyStoresProvider =
    FutureProvider.family.autoDispose<List<StoreModel>, NearbyStoresParams>(
  (ref, params) async {
    final eventBus = ref.watch(eventBusProvider);
    final sub = eventBus.stream.listen((event) {
      if (event is StoreCreatedEvent || event is StoreUpdatedEvent) {
        ref.invalidateSelf();
      }
    });
    ref.onDispose(() => sub.cancel());

    final storeRepository = ref.watch(storeRepositoryProvider);
    return storeRepository.getStoresNearby(
      latitude: params.latitude,
      longitude: params.longitude,
      radiusKm: params.radiusKm,
    );
  },
);

// Get store details
final storeDetailProvider =
    FutureProvider.family.autoDispose<StoreModel?, String>(
  (ref, storeId) async {
    final eventBus = ref.watch(eventBusProvider);
    final sub = eventBus.stream.listen((event) {
      if (event is StoreUpdatedEvent && event.storeId == storeId) {
        ref.invalidateSelf();
      }
    });
    ref.onDispose(() => sub.cancel());

    final storeRepository = ref.watch(storeRepositoryProvider);
    return storeRepository.getStoreById(storeId);
  },
);

// Search stores
final searchStoresProvider =
    FutureProvider.family.autoDispose<List<StoreModel>, String>(
  (ref, query) async {
    final storeRepository = ref.watch(storeRepositoryProvider);
    return storeRepository.searchStores(query);
  },
);

// Create store provider
final createStoreProvider = FutureProvider.family<void, CreateStoreParams>(
  (ref, params) async {
    final storeRepository = ref.watch(storeRepositoryProvider);
    final model = StoreModel(
      id: params.storeId,
      ownerId: params.ownerId,
      businessName: params.name,
      categories: params.storeType,
      description: params.description,
      address: params.address,
      latitude: params.latitude,
      longitude: params.longitude,
      phone: params.phoneNumber,
      photoUrl: params.photoUrl ?? '',
      city: '', // Default or from params if available
      workingHours: '',
      email: '',
    );
    await storeRepository.createStore(model);
  },
);

// Update store provider
final updateStoreProvider = FutureProvider.family<void, UpdateStoreParams>(
  (ref, params) async {
    final storeRepository = ref.watch(storeRepositoryProvider);
    final existing = await storeRepository.getStoreById(params.storeId);
    if (existing == null) return;

    final updated = existing.copyWith(
      businessName: params.name,
      description: params.description,
      address: params.address,
      latitude: params.latitude,
      longitude: params.longitude,
      phone: params.phoneNumber,
      photoUrl: params.photoUrl,
    );

    await storeRepository.updateStore(updated);
    ref.invalidate(storeDetailProvider(params.storeId));
  },
);

final storeStreamProvider =
    StreamProvider.family.autoDispose<StoreModel?, String>(
  (ref, storeId) {
    final storeRepository = ref.watch(storeRepositoryProvider);
    return _periodicStream(() => storeRepository.getStoreById(storeId));
  },
);

// Get store rating
final storeRatingProvider = FutureProvider.family.autoDispose<double, String>(
  (ref, storeId) async {
    final eventBus = ref.watch(eventBusProvider);
    final sub = eventBus.stream.listen((event) {
      if (event is ReviewCreatedEvent && event.storeId == storeId) {
        ref.invalidateSelf();
      }
    });
    ref.onDispose(() => sub.cancel());

    final reviewRepository = ref.watch(reviewRepositoryProvider);
    return reviewRepository.getStoreAverageRating(storeId);
  },
);

class CreateStoreParams {
  final String storeId;
  final String ownerId;
  final String name;
  final String description;
  final String address;
  final double latitude;
  final double longitude;
  final String phoneNumber;
  final String storeType;
  final String? photoUrl;

  CreateStoreParams({
    required this.storeId,
    required this.ownerId,
    required this.name,
    required this.description,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.phoneNumber,
    required this.storeType,
    this.photoUrl,
  });
}

class UpdateStoreParams {
  final String storeId;
  final String? name;
  final String? description;
  final String? address;
  final double? latitude;
  final double? longitude;
  final String? phoneNumber;
  final String? photoUrl;

  UpdateStoreParams({
    required this.storeId,
    this.name,
    this.description,
    this.address,
    this.latitude,
    this.longitude,
    this.phoneNumber,
    this.photoUrl,
  });
}

// ============================================================================
// REVIEW PROVIDERS
// ============================================================================

// Get store reviews
final storeReviewsProvider =
    FutureProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, storeId) async {
    final eventBus = ref.watch(eventBusProvider);
    final sub = eventBus.stream.listen((event) {
      if (event is ReviewCreatedEvent && event.storeId == storeId) {
        ref.invalidateSelf();
      }
    });
    ref.onDispose(() => sub.cancel());

    final reviewRepository = ref.watch(reviewRepositoryProvider);
    return reviewRepository.getStoreReviews(storeId);
  },
);

// Get product reviews
final productReviewsProvider =
    FutureProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, productId) async {
    final reviewRepository = ref.watch(reviewRepositoryProvider);
    return reviewRepository.getProductReviews(productId);
  },
);

// Create review provider
final createReviewProvider = FutureProvider.family<void, CreateReviewParams>(
  (ref, params) async {
    final reviewRepository = ref.watch(reviewRepositoryProvider);
    final result = await reviewRepository.createReview(
      reviewId: params.reviewId,
      userId: params.userId,
      storeId: params.storeId,
      productId: params.productId,
      rating: params.rating,
      comment: params.comment ?? params.title,
      photoUrl: params.photoUrl,
    );
    if (params.storeId != null && params.storeId!.isNotEmpty) {
      final reviewId =
          (result['id']?.toString().isNotEmpty ?? false)
              ? result['id'].toString()
              : params.reviewId;
      ref.read(eventBusProvider).emit(
            ReviewCreatedEvent(
              storeId: params.storeId!,
              reviewId: reviewId,
            ),
          );
    }
    // Invalidate caches
    if (params.storeId != null) {
      ref.invalidate(storeReviewsProvider(params.storeId!));
      ref.invalidate(storeRatingProvider(params.storeId!));
    }
    if (params.productId != null) {
      ref.invalidate(productReviewsProvider(params.productId!));
    }
  },
);

// Update review provider
final updateReviewProvider = FutureProvider.family<void, UpdateReviewParams>(
  (ref, params) async {
    final reviewRepository = ref.watch(reviewRepositoryProvider);
    await reviewRepository.updateReview(
      reviewId: params.reviewId,
      rating: params.rating,
      comment: params.comment,
      photoUrl: params.photoUrl,
    );
  },
);

// Delete review provider
final deleteReviewProvider = FutureProvider.family<void, String>(
  (ref, reviewId) async {
    final reviewRepository = ref.watch(reviewRepositoryProvider);
    await reviewRepository.deleteReview(reviewId);
  },
);

final reviewStreamProvider =
    StreamProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, storeId) {
    final reviewRepository = ref.watch(reviewRepositoryProvider);
    return _periodicStream(() => reviewRepository.getStoreReviews(storeId));
  },
);

// Get user reviews
final userReviewsProvider =
    FutureProvider.family.autoDispose<List<Map<String, dynamic>>, String>(
  (ref, userId) async {
    final reviewRepository = ref.watch(reviewRepositoryProvider);
    return reviewRepository.getUserReviews(userId);
  },
);

// Product average rating
final productAverageRatingProvider =
    FutureProvider.family.autoDispose<double, String>(
  (ref, productId) async {
    final reviewRepository = ref.watch(reviewRepositoryProvider);
    return reviewRepository.getProductAverageRating(productId);
  },
);

class CreateReviewParams {
  final String reviewId;
  final String userId;
  final String? storeId;
  final String? productId;
  final int rating;
  final String title;
  final String? comment;
  final String? photoUrl;

  CreateReviewParams({
    required this.reviewId,
    required this.userId,
    this.storeId,
    this.productId,
    required this.rating,
    required this.title,
    this.comment,
    this.photoUrl,
  });
}

class UpdateReviewParams {
  final String reviewId;
  final int? rating;
  final String? comment;
  final String? photoUrl;

  UpdateReviewParams({
    required this.reviewId,
    this.rating,
    this.comment,
    this.photoUrl,
  });
}
