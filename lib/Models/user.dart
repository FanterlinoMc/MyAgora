import 'dart:convert';

import '../helpers/media_url_resolver.dart';

class UserModel {
  final String userName;
  final String userId;
  final String email;
  final String photoUrl;
  final String role;
  final bool isActive;

  UserModel({
    //required this.isUser,
    required this.userName,
    required this.userId,
    required this.email,
    required this.photoUrl,
    this.role = 'customer',
    this.isActive = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': userName,
      'id': userId,
      'email': email,
      'photo_url': photoUrl,
      'role': role,
      'is_active': isActive,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      //  isUser: map['isStoreOwner'] ?? '',
      userName: map['name'] ?? '',
      userId: map['id'] ?? '',
      email: map['email'] ?? '',
      photoUrl: resolveMediaUrl(
        map['photo_url'] ?? map['photoUrl'] ?? '',
        bucketCandidates: profileImageBuckets,
      ),
      role: map['role'] ?? 'customer',
      isActive: map['is_active'] ?? true,
    );
  }

  String toJson() => json.encode(toMap());

  factory UserModel.fromJson(String source) =>
      UserModel.fromMap(json.decode(source));
}

class ChangeUseModel {
  bool? isUser;
  // final String userName;
  final String? userId;
  // final String email;
  // final String photoUrl;

  ChangeUseModel({
    this.isUser,
    // required this.userName,
    this.userId,
    // required this.email,
    // required this.photoUrl,
  });

  Map<String, dynamic> toMap() {
    return {
      // 'userName': fUserN,
      'is_store_owner': isUser,
      'user_id': userId,
      // 'email': fUserE,
      // 'photoUrl': fUserP,
    };
  }

  factory ChangeUseModel.fromMap(Map<String, dynamic> map) {
    return ChangeUseModel(
      isUser: map['is_store_owner'] ?? false,
      // userName: map['userName'] ?? '',
      userId: map['user_id'] ?? '',
      // email: map['email'] ?? '',
      // photoUrl: map['photoUrl'] ?? '',
    );
  }

  String toJson() => json.encode(toMap());

  factory ChangeUseModel.fromJson(String source) =>
      ChangeUseModel.fromMap(json.decode(source));
}
