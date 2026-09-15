// Non-web half of `image_resize.dart`: never resizes.
//
// On Android and iOS `MediaUploader` resizes through the native cropper
// (`ImageCropper.cropImage` with `maxWidth`/`maxHeight`), which decodes with
// the platform codec and applies EXIF orientation, so no Dart decode runs.

import 'dart:typed_data';

import 'image_resize_rules.dart';

/// Always null: upload the bytes as they are.
Future<ResizedUploadImage?> resizeImageForUpload(
  Uint8List bytes,
  String fileName, {
  int maxEdge = kUploadMaxEdge,
}) async =>
    null;
