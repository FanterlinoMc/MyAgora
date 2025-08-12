import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

class ShoppingFeedModel {
  // final String postTitle;
  final String postImage;
  final String postVideo;
  final String postContent;
  final String postCategory;
  final String storeProfile;
  // final double likePost;
  final String storeName;
  final String postId;
  final String userpostId;
  final int likeCount;
  final Timestamp onCreated;
  ShoppingFeedModel({
    required this.storeProfile,
    // required this.likePost,
    required this.storeName,
    required this.postId,
    required this.postImage,
    required this.postVideo,
    required this.postContent,
    required this.postCategory,
    required this.userpostId,
    required this.onCreated,
    this.likeCount = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'postCategory': postCategory,
      'postImage': postImage,
      'postVideo': postVideo,
      'postContent': postContent,
      'storeName': storeName,
      'storeProfile': storeProfile,
      // // 'likePost': likePost,
      'postId': postId,
      'userpostId': userpostId,
      'onCreated': onCreated,
      'likeCount': likeCount,
    };
  }

  factory ShoppingFeedModel.fromMap(Map<String, dynamic> map) {
    return ShoppingFeedModel(
      // postTitle: map['postTitle'] ?? '',
      postImage: map['postImage'] ?? '',
      postVideo: map['postVideo'] ?? '',
      postContent: map['postContent'] ?? '',
      postCategory: map['postCategory'] ?? '',
      storeName: map['storeName'] ?? '',
      storeProfile: map['storeProfile'] ?? '',
      // // likePost: map['likePost'] ?? '',
      postId: map['postId'] ?? '',
      userpostId: map['userpostId'] ?? '',
      onCreated: map['onCreated'] ?? '',
      likeCount: map['likeCount'] ?? 0,
    );
  }

  String toJson() => json.encode(toMap());

  factory ShoppingFeedModel.fromJson(String source) =>
      ShoppingFeedModel.fromMap(json.decode(source));
}







