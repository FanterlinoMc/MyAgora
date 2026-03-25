import 'dart:convert';

import '../helpers/media_url_resolver.dart';

class CustomerModel {
  final String id;
  final String name;
  final String? phone;
  final String? photoUrl;
  final Map<String, dynamic> metadata;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  CustomerModel({
    required this.id,
    required this.name,
    this.phone,
    this.photoUrl,
    this.metadata = const {},
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'photo_url': photoUrl,
      'metadata': metadata,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }

  factory CustomerModel.fromMap(Map<String, dynamic> map) {
    return CustomerModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      phone: map['phone'],
      photoUrl: resolveMediaUrl(
        map['photo_url'] ?? map['photoUrl'],
        bucketCandidates: profileImageBuckets,
      ),
      metadata: map['metadata'] ?? {},
      createdAt: map['created_at'] != null ? DateTime.parse(map['created_at']) : null,
      updatedAt: map['updated_at'] != null ? DateTime.parse(map['updated_at']) : null,
    );
  }

  String toJson() => json.encode(toMap());

  factory CustomerModel.fromJson(String source) =>
      CustomerModel.fromMap(json.decode(source));
}
