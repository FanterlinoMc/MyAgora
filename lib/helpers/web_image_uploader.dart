// Helper for web image upload guidance and small utility stubs.
// Note: This module contains guidance and a utility stub. Fully enabling web
// uploads may require adding `file_picker` or `image_picker_for_web` to
// `pubspec.yaml` and handling `Uint8List` uploads to Firebase Storage.

import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';

class WebImageUploader {
  /// Upload bytes to predictable path and return download URL.
  static Future<String> uploadProfileBytes({
    required String uid,
    required Uint8List bytes,
    String path = 'users',
  }) async {
    final ref = FirebaseStorage.instance.ref('$path/$uid/profile.jpg');
    // Overwrite existing file to avoid multiple versions
    final uploadTask =
        ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    final snapshot = await uploadTask;
    final url = await snapshot.ref.getDownloadURL();
    return url;
  }
}
