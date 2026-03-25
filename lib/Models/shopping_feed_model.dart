import '../helpers/media_url_resolver.dart';

class ShoppingFeedModel {
  final String id;
  final String storeId;
  final String userId;
  final String content;
  final List<String> photos;
  final String? videoUrl;
  final String category;
  final String storeName;
  final String storeProfile;
  final int likesCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  ShoppingFeedModel({
    required this.id,
    required this.storeId,
    required this.userId,
    required this.content,
    this.photos = const [],
    this.videoUrl,
    required this.category,
    required this.storeName,
    required this.storeProfile,
    this.likesCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  ShoppingFeedModel copyWith({
    String? id,
    String? storeId,
    String? userId,
    String? content,
    List<String>? photos,
    String? videoUrl,
    String? category,
    String? storeName,
    String? storeProfile,
    int? likesCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ShoppingFeedModel(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      userId: userId ?? this.userId,
      content: content ?? this.content,
      photos: photos ?? this.photos,
      videoUrl: videoUrl ?? this.videoUrl,
      category: category ?? this.category,
      storeName: storeName ?? this.storeName,
      storeProfile: storeProfile ?? this.storeProfile,
      likesCount: likesCount ?? this.likesCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'store_id': storeId,
      'user_id': userId,
      'content': content,
      'photos': photos,
      'video_url': videoUrl,
      'category': category,
      'store_name': storeName,
      'store_profile': storeProfile,
      'likes_count': likesCount,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory ShoppingFeedModel.fromMap(Map<String, dynamic> map) {
    final rawPhotos = map['photos'];
    final photosList = rawPhotos is List
        ? rawPhotos
        : (rawPhotos is String && rawPhotos.trim().isNotEmpty)
            ? <String>[rawPhotos]
            : const <String>[];

    return ShoppingFeedModel(
      id: map['id'] ?? '',
      storeId: map['store_id'] ?? '',
      userId: map['user_id'] ?? '',
      content: map['content'] ?? '',
      photos: List<String>.from(photosList)
          .map(
            (photo) => resolveMediaUrl(
              photo,
              bucketCandidates: postMediaBuckets,
            ),
          )
          .where((photo) => photo.isNotEmpty)
          .toList(),
      videoUrl: resolveMediaUrl(
        map['video_url'],
        bucketCandidates: postMediaBuckets,
      ),
      category: map['category'] ?? '',
      storeName: map['store_name'] ?? '',
      storeProfile: resolveMediaUrl(
        map['store_profile'] ?? '',
        bucketCandidates: storeImageBuckets,
      ),
      likesCount: map['likes_count'] ?? 0,
      createdAt: map['created_at'] != null 
          ? DateTime.parse(map['created_at']) 
          : DateTime.now(),
      updatedAt: map['updated_at'] != null 
          ? DateTime.parse(map['updated_at']) 
          : DateTime.now(),
    );
  }

  // --- Compatibility Getters ---
  String get postImage => photos.isNotEmpty ? photos.first : '';
  String get postVideo => videoUrl ?? '';
  String get postContent => content;
  String get postCategory => category;
  String get postId => id;
  String get userpostId => userId;
  int get likeCount => likesCount;
  DateTime get onCreated => createdAt;
}









