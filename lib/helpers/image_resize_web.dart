// Web half of `image_resize.dart`: the browser decodes, scales and encodes.
//
// Why the browser and not a Dart decoder: a 12 MP JPEG decoded in Dart runs on
// the page's only thread for seconds and freezes it, worst on a phone browser.
// `createImageBitmap` decodes off the main thread, the canvas scales with the
// browser's own filter, and `toBlob` encodes asynchronously.
//
// Written with `dart:js_interop_unsafe` property access, like
// `address_geocoder_web.dart`: the app's language version is 3.0, and the
// typed `package:web` bindings are extension types, which need 3.3. No
// package is added.
//
// Every failure throws. The caller (`MediaUploader`) catches, logs, and keeps
// the original bytes, so a resize can never lose an upload.

import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'image_resize_rules.dart';

/// [bytes] resized so the longest displayed edge is [maxEdge], or null when
/// the file should be uploaded as picked: not JPEG or PNG, or already small
/// enough (never upscaled).
///
/// - EXIF orientation is applied by the decoder, so the result is upright and
///   carries no orientation tag.
/// - JPEG is re-encoded as JPEG at [kUploadJpegQuality].
/// - PNG stays PNG when any pixel is transparent. An opaque PNG is written as
///   JPEG, and its name's extension changes to `.jpg` to match.
Future<ResizedUploadImage?> resizeImageForUpload(
  Uint8List bytes,
  String fileName, {
  int maxEdge = kUploadMaxEdge,
}) async {
  final format = webResizableFormat(fileName);
  if (format == null) return null;

  final blob = _newBlob(bytes, _mimeType(format));
  final urlClass = globalContext.getProperty<JSObject>('URL'.toJS);
  final url = urlClass.callMethod<JSString>('createObjectURL'.toJS, blob);
  _Decoded? decoded;
  JSObject? canvas;
  try {
    decoded = await _decode(blob, url);
    final target = uploadResizeTarget(
      width: decoded.width,
      height: decoded.height,
      maxEdge: maxEdge,
    );
    if (target == null) return null;

    final document = globalContext.getProperty<JSObject>('document'.toJS);
    canvas = document.callMethod<JSObject>('createElement'.toJS, 'canvas'.toJS);
    canvas
      ..setProperty('width'.toJS, target.width.toJS)
      ..setProperty('height'.toJS, target.height.toJS);
    final context =
        canvas.callMethod<JSObject?>('getContext'.toJS, '2d'.toJS);
    if (context == null) {
      throw StateError('No 2D canvas context');
    }
    context
      ..setProperty('imageSmoothingEnabled'.toJS, true.toJS)
      ..setProperty('imageSmoothingQuality'.toJS, 'high'.toJS);
    context.callMethodVarArgs('drawImage'.toJS, <JSAny?>[
      decoded.source,
      0.toJS,
      0.toJS,
      target.width.toJS,
      target.height.toJS,
    ]);

    var output = format;
    if (format == UploadImageFormat.png &&
        !_hasTransparency(context, target.width, target.height)) {
      output = UploadImageFormat.jpeg;
    }

    final encoded = await _encode(canvas, output);
    final buffer = await encoded
        .callMethod<JSPromise<JSArrayBuffer>>('arrayBuffer'.toJS)
        .toDart;
    return ResizedUploadImage(
      bytes: buffer.toDart.asUint8List(),
      fileName: uploadFileNameFor(fileName, output),
      width: target.width,
      height: target.height,
    );
  } finally {
    urlClass.callMethod<JSAny?>('revokeObjectURL'.toJS, url);
    if (decoded != null && decoded.isBitmap) {
      decoded.source.callMethod<JSAny?>('close'.toJS);
    }
    // Safari keeps a canvas's backing store until it is sized to zero.
    canvas
      ?..setProperty('width'.toJS, 0.toJS)
      ..setProperty('height'.toJS, 0.toJS);
  }
}

class _Decoded {
  const _Decoded(this.source, this.width, this.height, {required this.isBitmap});

  /// An `ImageBitmap` or a decoded `HTMLImageElement`, drawable either way.
  final JSObject source;

  /// Displayed size, orientation already applied.
  final int width;
  final int height;

  /// An `ImageBitmap` holds decoded pixels until `close()` is called.
  final bool isBitmap;
}

String _mimeType(UploadImageFormat format) =>
    format == UploadImageFormat.png ? 'image/png' : 'image/jpeg';

JSObject _newObject() =>
    globalContext.getProperty<JSFunction>('Object'.toJS).callAsConstructor();

JSObject _newBlob(Uint8List bytes, String mimeType) {
  final options = _newObject()..setProperty('type'.toJS, mimeType.toJS);
  return globalContext
      .getProperty<JSFunction>('Blob'.toJS)
      .callAsConstructor<JSObject>(<JSAny?>[bytes.toJS].toJS, options);
}

int _intProperty(JSObject object, String name) =>
    object.getProperty<JSNumber>(name.toJS).toDartDouble.round();

/// Decodes with EXIF orientation applied.
///
/// First `createImageBitmap(blob, {imageOrientation: 'from-image'})`, which
/// decodes off the main thread. A browser that does not know that option value
/// rejects it (WebIDL enum), and then the image element is used: since
/// Chrome 81, Firefox 77 and Safari 13.1 an `<img>` and its `drawImage` follow
/// the EXIF orientation by default.
Future<_Decoded> _decode(JSObject blob, JSString url) async {
  final hasBitmap =
      globalContext.getProperty<JSAny?>('createImageBitmap'.toJS) != null;
  if (hasBitmap) {
    try {
      final options = _newObject()
        ..setProperty('imageOrientation'.toJS, 'from-image'.toJS);
      final bitmap = await globalContext
          .callMethod<JSPromise<JSObject>>(
              'createImageBitmap'.toJS, blob, options)
          .toDart;
      return _Decoded(
        bitmap,
        _intProperty(bitmap, 'width'),
        _intProperty(bitmap, 'height'),
        isBitmap: true,
      );
    } catch (_) {
      // Fall through to the image element.
    }
  }

  final document = globalContext.getProperty<JSObject>('document'.toJS);
  final image = document.callMethod<JSObject>('createElement'.toJS, 'img'.toJS)
    ..setProperty('decoding'.toJS, 'async'.toJS)
    ..setProperty('src'.toJS, url);
  await image.callMethod<JSPromise<JSAny?>>('decode'.toJS).toDart;
  return _Decoded(
    image,
    _intProperty(image, 'naturalWidth'),
    _intProperty(image, 'naturalHeight'),
    isBitmap: false,
  );
}

/// True when any pixel of the drawn canvas is not fully opaque.
bool _hasTransparency(JSObject context, int width, int height) {
  final imageData = context.callMethod<JSObject>(
      'getImageData'.toJS, 0.toJS, 0.toJS, width.toJS, height.toJS);
  final data =
      imageData.getProperty<JSUint8ClampedArray>('data'.toJS).toDart;
  for (var i = 3; i < data.length; i += 4) {
    if (data[i] != 255) return true;
  }
  return false;
}

/// `canvas.toBlob`, which encodes off the main thread and reports through a
/// callback. A null blob (the canvas could not be encoded) is an error.
Future<JSObject> _encode(JSObject canvas, UploadImageFormat format) {
  final completer = Completer<JSObject>();
  void onBlob(JSObject? blob) {
    if (completer.isCompleted) return;
    if (blob == null) {
      completer.completeError(StateError('canvas.toBlob returned no blob'));
    } else {
      completer.complete(blob);
    }
  }

  canvas.callMethodVarArgs('toBlob'.toJS, <JSAny?>[
    onBlob.toJS,
    _mimeType(format).toJS,
    if (format == UploadImageFormat.jpeg) kUploadJpegQuality.toJS,
  ]);
  return completer.future;
}
