import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../Models/review_model.dart';
import '../helpers/app_logger.dart';
import '../services/supabase/database/repositories/review_repository.dart';
import '../services/supabase/database/repositories/user_repository.dart';
import '../services/supabase/supabase_client.dart';

class ReviewManager {
  final _supabase = SupabaseClientManager();
  final ReviewRepository _reviewRepository = ReviewRepository();
  final UserRepository _userRepository = UserRepository();

  Future<bool> addReview({
    required String storeId,
    required String reviewText,
    required double rating,
  }) async {
    final userId = _supabase.userId;
    if (userId == null) {
      AppLogger.error('User not authenticated');
      return false;
    }

    try {
      AppLogger.debug('Adding review for store: $storeId');
      final user = await _userRepository.getUserById(userId);
      await _reviewRepository.createReview(
        reviewId: const Uuid().v4(),
        userId: userId,
        storeId: storeId,
        rating: rating.round().clamp(1, 5),
        comment: reviewText.trim(),
        displayName: user?['name']?.toString(),
        photoUrl: user?['photo_url']?.toString(),
      );
      return true;
    } catch (e) {
      AppLogger.error('Failed to add review: $e');
      return false;
    }
  }

  Future<List<ReviewModel>> getStoreReviews(String storeId) async {
    try {
      AppLogger.debug('Fetching reviews for store: $storeId');
      final reviews = await _reviewRepository.getStoreReviews(storeId);
      return reviews
          .map(
            (review) => ReviewModel(
              review: review['comment']?.toString() ?? '',
              name: (review['metadata'] as Map?)?['display_name']?.toString() ??
                  review['display_name']?.toString(),
              userPic: (review['metadata'] as Map?)?['photo_url']?.toString() ??
                  review['photo_url']?.toString(),
              storeId: review['store_id']?.toString() ?? storeId,
              reviewID: review['id']?.toString() ?? '',
            ),
          )
          .toList();
    } catch (e) {
      AppLogger.error('Failed to fetch reviews: $e');
      return [];
    }
  }
}

final reviewManagerProvider = Provider((ref) => ReviewManager());
