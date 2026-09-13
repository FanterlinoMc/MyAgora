// Decoding remote photos at the size they are drawn, not the size they were
// taken.
//
// Store photos are uploaded exactly as the camera produced them: on the web
// `MediaUploader` neither crops nor resizes, so one live store photo is
// 4608 × 3456 (2.9 MB, about 64 MB once decoded). They are then drawn as
// 40–60 px tiles, avatars, and a 172-high card. Every one of those decodes the
// full image and holds it as a texture. On a budget Android phone that memory
// pressure is felt everywhere, including on screens that are not moving.
//
// Two things are needed, and one alone does nothing on the web:
//
// * a decode width (`memCacheWidth`), and
// * [remoteImageWebRender]. `cached_network_image` defaults to
//   `ImageRenderMethodForWeb.HtmlImage`, whose web loader calls
//   `createImageCodecFromUrl` with no target size and ignores the decode width
//   entirely (`cached_network_image_web.dart`, `_loadAsyncHtmlImage`). `HttpGet`
//   fetches the bytes and decodes them through the provider's decode callback,
//   which honours it.
//
// Flutter's own `NetworkImage` needs only `ResizeImage` / `cacheWidth`: its web
// default (`WebHtmlElementStrategy.never`) already decodes through the callback.
//
// Supabase's image resizing (`/render/image/`) would fix this at the source,
// but it answers `FeatureNotEnabled` for this project.

import 'dart:math' as math;

// `cached_network_image` takes this enum but does not re-export it.
import 'package:cached_network_image_platform_interface/cached_network_image_platform_interface.dart'
    show ImageRenderMethodForWeb;
import 'package:flutter/widgets.dart';

/// The web render method that respects a decode width. See the file comment.
const ImageRenderMethodForWeb remoteImageWebRender =
    ImageRenderMethodForWeb.HttpGet;

/// Decode widths are rounded up to this step, so a box that changes size by a
/// pixel or two does not decode the same photo again.
const int _decodeStep = 64;

/// The largest width any photo is decoded at.
const int _decodeMax = 2048;

/// The physical width to decode a photo at, for a box of [width] × [height]
/// logical pixels drawn with `BoxFit.cover`, or null when the box has no
/// finite size (decode as-is rather than guess).
///
/// The longest side of the box is used as the width. With the aspect ratio
/// preserved, that covers the box for any photo from square to 4:3 landscape
/// and for every portrait photo, which is what shops upload. Only a panorama
/// much wider than 4:3 in a tall box can come out slightly soft.
int? coverDecodeWidth(BuildContext context, double width, double height) {
  final double w = width.isFinite ? width : 0;
  final double h = height.isFinite ? height : 0;
  final double longest = math.max(w, h);
  if (longest <= 0) return null;

  final double dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
  final int physical = (longest * dpr).ceil();
  final int stepped = ((physical + _decodeStep - 1) ~/ _decodeStep) * _decodeStep;
  return math.min(stepped, _decodeMax);
}
