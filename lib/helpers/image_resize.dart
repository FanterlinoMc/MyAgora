// Resize a picked photo before it is cached for upload.
//
// On the web the browser decodes and scales it (`image_resize_web.dart`).
// Everywhere else this is a no-op (`image_resize_stub.dart`): Android and iOS
// photos already pass through the native cropper, which `MediaUploader` asks
// for the capped size. The conditional mirrors `address_geocoder.dart`.

export 'image_resize_rules.dart';
export 'image_resize_stub.dart'
    if (dart.library.js_interop) 'image_resize_web.dart';
