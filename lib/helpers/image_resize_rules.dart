// Sizing and format rules for photos resized before upload (`MediaUploader`).
//
// Pure Dart: no Flutter, `dart:io` or JS interop import, so this file can be
// copied out and `dart run` on its own to check the arithmetic (Flutter tests
// cannot load in this checkout, see CLAUDE.md). Both platform halves use it:
// `image_resize_web.dart` in the browser, and `MediaUploader._cropImage`
// through the cropper's `maxWidth`/`maxHeight` on Android and iOS.

import 'dart:typed_data';

/// Longest edge, in pixels, of a store cover, product photo or post photo.
///
/// Photos arrive at camera size (4608 x 3456, about 64 MB once decoded) and
/// are drawn as 40-60 px tiles or, at most, a desktop cover about 1200 px
/// wide. 1600 keeps a 2x cover sharp and decodes at about 7.7 MB.
const int kUploadMaxEdge = 1600;

/// Longest edge for a logo or avatar. No logo or avatar goes through
/// `MediaUploader` today (avatars use `image_picker` in accounts' forms); a
/// host that adds one passes this as `MediaUploader.maxImageEdge`.
const int kUploadMaxEdgeLogo = 512;

/// JPEG quality for a re-encoded photo, as a fraction (the canvas takes 0-1,
/// the cropper takes [kUploadJpegQualityPercent]).
const double kUploadJpegQuality = 0.82;
const int kUploadJpegQualityPercent = 82;

/// The encodings a resized photo is written in.
enum UploadImageFormat { jpeg, png }

/// A photo after resizing: its new bytes and the file name that matches them.
///
/// The name matters. Supabase storage derives the object's content type from
/// the object path's extension, and the store form derives its object key's
/// extension from this name, so re-encoded bytes must carry a matching one.
class ResizedUploadImage {
  const ResizedUploadImage({
    required this.bytes,
    required this.fileName,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final String fileName;
  final int width;
  final int height;
}

/// A width and height in pixels.
class UploadImageSize {
  const UploadImageSize(this.width, this.height);

  final int width;
  final int height;

  @override
  bool operator ==(Object other) =>
      other is UploadImageSize && other.width == width && other.height == height;

  @override
  int get hashCode => Object.hash(width, height);

  @override
  String toString() => '${width}x$height';
}

/// EXIF orientations 5 to 8 turn the picture a quarter turn, so the stored
/// width is the displayed height.
bool exifOrientationSwapsAxes(int orientation) =>
    orientation >= 5 && orientation <= 8;

/// The displayed size a photo should be resized to, or null when it must be
/// uploaded untouched.
///
/// - [width] and [height] are the stored pixel size. [exifOrientation] is the
///   EXIF tag (1 when absent). A browser that has already applied the
///   orientation reports displayed sizes, and passes 1.
/// - The longest displayed edge becomes [maxEdge]; the other edge keeps the
///   aspect ratio, rounded to the nearest pixel and never below 1.
/// - Null when the longest edge is already at or under [maxEdge] (never
///   upscale), or when any input is not positive.
UploadImageSize? uploadResizeTarget({
  required int width,
  required int height,
  int maxEdge = kUploadMaxEdge,
  int exifOrientation = 1,
}) {
  if (width <= 0 || height <= 0 || maxEdge <= 0) return null;
  final swap = exifOrientationSwapsAxes(exifOrientation);
  final shownWidth = swap ? height : width;
  final shownHeight = swap ? width : height;
  if (shownWidth <= maxEdge && shownHeight <= maxEdge) return null;
  if (shownWidth >= shownHeight) {
    return UploadImageSize(maxEdge, _scaledEdge(shownHeight, maxEdge, shownWidth));
  }
  return UploadImageSize(_scaledEdge(shownWidth, maxEdge, shownHeight), maxEdge);
}

/// `side * maxEdge / longest`, rounded half up in integers, at least 1.
int _scaledEdge(int side, int maxEdge, int longest) {
  final scaled = (2 * side * maxEdge + longest) ~/ (2 * longest);
  return scaled < 1 ? 1 : scaled;
}

/// The lower-case extension of [fileName], or '' when it has none.
String uploadFileExtension(String fileName) {
  final dot = fileName.lastIndexOf('.');
  final slash = fileName.lastIndexOf('/');
  if (dot <= slash + 1 || dot == fileName.length - 1) return '';
  return fileName.substring(dot + 1).toLowerCase();
}

/// The format the browser resizes a picked file into, or null when the file
/// must be uploaded exactly as picked.
///
/// Only JPEG and PNG are touched. GIF can be animated and a canvas keeps only
/// its first frame; WebP, HEIC and anything else are left alone rather than
/// guessed at.
UploadImageFormat? webResizableFormat(String fileName) {
  switch (uploadFileExtension(fileName)) {
    case 'jpg':
    case 'jpeg':
      return UploadImageFormat.jpeg;
    case 'png':
      return UploadImageFormat.png;
    default:
      return null;
  }
}

/// The format the native cropper writes for a picked file. It always
/// re-encodes, so a PNG stays PNG (keeping transparency) and every other
/// input comes out as JPEG.
UploadImageFormat nativeCropFormat(String fileName) =>
    uploadFileExtension(fileName) == 'png'
        ? UploadImageFormat.png
        : UploadImageFormat.jpeg;

/// [fileName] with an extension that matches [format]. A name already in the
/// right family (`.jpg`/`.jpeg` for JPEG, `.png` for PNG) is returned as it
/// is; any other extension is replaced, and a missing one is added.
String uploadFileNameFor(String fileName, UploadImageFormat format) {
  final extension = uploadFileExtension(fileName);
  switch (format) {
    case UploadImageFormat.jpeg:
      if (extension == 'jpg' || extension == 'jpeg') return fileName;
      return '${_stem(fileName, extension)}.jpg';
    case UploadImageFormat.png:
      if (extension == 'png') return fileName;
      return '${_stem(fileName, extension)}.png';
  }
}

String _stem(String fileName, String extension) => extension.isEmpty
    ? (fileName.endsWith('.')
        ? fileName.substring(0, fileName.length - 1)
        : fileName)
    : fileName.substring(0, fileName.length - extension.length - 1);
