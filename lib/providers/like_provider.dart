import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../helpers/app_logger.dart';

import '../Models/like_model.dart';
import '../helpers/change_notifiiers.dart';

class LikeProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final List<LikeModel> _likes = [];
  String _currentPostId = '';
  String _currentUserId = '';
  int _likeCount = 0;

  // Getters
  List<LikeModel> get likes => List.unmodifiable(_likes);
  String get currentPostId => _currentPostId;
  String get currentUserId => _currentUserId;
  int get likeCount => _likeCount;
  bool get isLiked => hasLiked(_currentPostId, _currentUserId);

  // Setters
  void setCurrentPost(String postId) {
    _currentPostId = postId;
    _updateLikeCount();
    notifyListeners();
  }

  void setCurrentUser(String userId) {
    _currentUserId = userId;
    notifyListeners();
  }

  // Helper Methods
  void _updateLikeCount() {
    _likeCount = _likes.where((like) => like.postId == _currentPostId).length;
    notifyListeners();
  }

  bool hasLiked(String postId, String userId) {
    return _likes.any((like) => like.postId == postId && like.userId == userId);
  }

  List<LikeModel> getLikesForPost(String postId) {
    return _likes.where((like) => like.postId == postId).toList();
  }

  // Like Actions
  Future<void> toggleLike() async {
    if (_currentPostId.isEmpty || _currentUserId.isEmpty) return;

    if (hasLiked(_currentPostId, _currentUserId)) {
      await removeLike();
    } else {
      await addLike();
    }
  }

  Future<void> addLike() async {
    if (hasLiked(_currentPostId, _currentUserId)) {
      AppLogger.debug('Already liked this post');
      return;
    }

    try {
      final like = LikeModel(
        likeId: DateTime.now().millisecondsSinceEpoch.toString(),
        postId: _currentPostId,
        userId: _currentUserId,
        likeCount: _likeCount + 1,
        timestamp: Timestamp.now(),
      );

      await firestoreService.addLike(_currentPostId, _currentUserId, like);
      _likes.add(like);
      _updateLikeCount();
      notifyListeners();
    } catch (e) {
      AppLogger.debug('Error adding like: $e');
    }
  }

  Future<void> removeLike() async {
    try {
      await firestoreService.removeLike(_currentPostId, _currentUserId);
      _likes.removeWhere(
        (like) =>
            like.postId == _currentPostId && like.userId == _currentUserId,
      );
      _updateLikeCount();
      notifyListeners();
    } catch (e) {
      AppLogger.debug('Error removing like: $e');
    }
  }

  void clearLikes() {
    _likes.clear();
    _likeCount = 0;
    notifyListeners();
  }
}








