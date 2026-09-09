import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../Widgets/design_tokens.dart';

/// The rank, painted onto the map pin (spec 1e).
///
/// This is the screen's whole idea: standing and proximity are read in one
/// glance because the number rides on the marker rather than waiting in a
/// list. The leader's pin is the only filled one — "leader 6×10 r10 · others
/// 5×9 r9" — so the strongest nearby store is findable without reading
/// anything.
///
/// A store with no ranking row gets a plain dot. There is no "#—" pin: an
/// unranked store is a fact about the data, and a pin showing a blank rank
/// would be a pin that lies about having one.

/// Everything that changes what a pin looks like.
///
/// Used as the cache key, so it has to name every input to the painting —
/// including the theme, or a light/dark flip leaves stale bitmaps on the map.
@immutable
class NearMePinSpec {
  /// The store's position on the board, or null for an unranked dot.
  final int? rank;

  /// The one filled pin on the map.
  final bool isLeader;
  final Brightness brightness;

  const NearMePinSpec({
    required this.rank,
    required this.isLeader,
    required this.brightness,
  });

  String get key => '${rank ?? 'dot'}|$isLeader|${brightness.name}';

  @override
  bool operator ==(Object other) =>
      other is NearMePinSpec &&
      other.rank == rank &&
      other.isLeader == isLeader &&
      other.brightness == brightness;

  @override
  int get hashCode => Object.hash(rank, isLeader, brightness);
}

/// Where the marker's position sits inside the bitmap.
///
/// A badge-and-tail pin points at its store from above, so it is anchored at
/// the bottom centre; a dot is centred on it.
Offset nearMePinAnchor(NearMePinSpec spec) =>
    spec.rank == null ? const Offset(0.5, 0.5) : const Offset(0.5, 1);

/// The colours a pin needs, resolved from the theme by the caller — the
/// painting happens off-frame, where there is no `BuildContext` to read.
@immutable
class NearMePinPalette {
  final Color leaderFill;
  final Color leaderInk;
  final Color fill;
  final Color ink;
  final Color border;

  const NearMePinPalette({
    required this.leaderFill,
    required this.leaderInk,
    required this.fill,
    required this.ink,
    required this.border,
  });

  factory NearMePinPalette.of(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return NearMePinPalette(
      // The one filled surface on the map. Content on it is navy, never
      // white: white on #4FB8F0 measures 2.22:1.
      leaderFill: AgoraTokens.accent,
      leaderInk: AgoraTokens.onAccent,
      fill: colorScheme.surface,
      ink: colorScheme.onSurface,
      border: AgoraTokens.hairlineOn(context),
    );
  }
}

/// Builds pin bitmaps and remembers them.
///
/// `toImage` is asynchronous, so a pin cannot be painted inside `build`. The
/// map asks for what it has, [ensure] fills in what is missing, and the
/// caller rebuilds the marker set when [ensure] reports something new.
class NearMePinCache {
  final Map<String, BitmapDescriptor> _icons = <String, BitmapDescriptor>{};
  final Set<String> _pending = <String>{};

  /// The pin for [spec], or null if it has not been painted yet. Callers fall
  /// back to the platform's default marker for that one frame rather than
  /// dropping the store off the map.
  BitmapDescriptor? iconFor(NearMePinSpec spec) => _icons[spec.key];

  /// Paints whatever [specs] are missing.
  ///
  /// Returns true when at least one new pin landed, which is the caller's cue
  /// to rebuild its markers. Specs already painted or already in flight cost
  /// nothing.
  Future<bool> ensure(
    Iterable<NearMePinSpec> specs, {
    required NearMePinPalette palette,
    required double devicePixelRatio,
  }) async {
    final wanted = <NearMePinSpec>[];
    for (final spec in specs) {
      if (_icons.containsKey(spec.key) || _pending.contains(spec.key)) continue;
      _pending.add(spec.key);
      wanted.add(spec);
    }
    if (wanted.isEmpty) return false;

    var painted = false;
    for (final spec in wanted) {
      try {
        _icons[spec.key] = await _paint(spec, palette, devicePixelRatio);
        painted = true;
      } catch (_) {
        // A pin that will not paint is not worth losing the map over; the
        // store keeps the default marker and stays tappable.
      } finally {
        _pending.remove(spec.key);
      }
    }
    return painted;
  }

  /// Drops every painted pin. Called when the theme flips, so nothing stale
  /// survives the change.
  void clear() {
    _icons.clear();
    _pending.clear();
  }
}

Future<BitmapDescriptor> _paint(
  NearMePinSpec spec,
  NearMePinPalette palette,
  double devicePixelRatio,
) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  // Painted at logical size and scaled up once, so the geometry below can be
  // read against the spec's numbers rather than against a pixel grid.
  canvas.scale(devicePixelRatio);

  final Size logicalSize = spec.rank == null
      ? _paintDot(canvas, palette)
      : _paintRankPin(canvas, spec, palette);

  final picture = recorder.endRecording();
  final image = await picture.toImage(
    (logicalSize.width * devicePixelRatio).ceil(),
    (logicalSize.height * devicePixelRatio).ceil(),
  );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();

  if (bytes == null) {
    throw StateError('near me pin ${spec.key} produced no bytes');
  }

  return BitmapDescriptor.bytes(
    bytes.buffer.asUint8List(),
    imagePixelRatio: devicePixelRatio,
  );
}

/// The unranked store's marker: a dot, and no number.
Size _paintDot(Canvas canvas, NearMePinPalette palette) {
  // Derived from the pin's own padding rather than picked: a dot the width of
  // a rank pin's side padding reads as the same family of mark, one step
  // quieter.
  const double diameter = AgoraTokens.rankPinPadV * 2 + AgoraTokens.bar4;
  const double radius = diameter / 2;
  const Offset centre = Offset(radius, radius);

  canvas.drawCircle(centre, radius, Paint()..color = palette.fill);
  canvas.drawCircle(
    centre,
    radius - AgoraTokens.hairlineWidth / 2,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AgoraTokens.hairlineWidth
      ..color = palette.border,
  );

  return const Size(diameter, diameter);
}

/// The ranked store's marker: `#3` on a badge with a tail pointing at the shop.
Size _paintRankPin(
  Canvas canvas,
  NearMePinSpec spec,
  NearMePinPalette palette,
) {
  final bool leader = spec.isLeader;
  final double padV =
      leader ? AgoraTokens.rankPinLeaderPadV : AgoraTokens.rankPinPadV;
  final double padH =
      leader ? AgoraTokens.rankPinLeaderPadH : AgoraTokens.rankPinPadH;
  final double radius = leader ? AgoraTokens.r10 : AgoraTokens.r9;

  final painter = TextPainter(
    text: TextSpan(
      text: '#${spec.rank}',
      style: TextStyle(
        // Rank numerals stay Western digits in Roboto 900 in both languages,
        // per the spec. Named explicitly because painting off-frame inherits
        // no theme.
        fontFamily: 'Roboto',
        fontSize: leader ? 13 : 12,
        fontWeight: FontWeight.w900,
        height: 1,
        color: leader ? palette.leaderInk : palette.ink,
      ),
    ),
    // A rank plate does not mirror; `#3` is `#3` in Arabic too.
    textDirection: TextDirection.ltr,
  )..layout();

  final double badgeWidth = painter.width + padH * 2;
  final double badgeHeight = painter.height + padV * 2;
  // The tail is sized off the same padding as the badge, so the pin scales as
  // one shape between the leader's step and everyone else's.
  final double tailHeight = padV;
  final double tailWidth = padH;
  final Size size = Size(badgeWidth, badgeHeight + tailHeight);

  final badge = RRect.fromRectAndRadius(
    Rect.fromLTWH(0, 0, badgeWidth, badgeHeight),
    Radius.circular(radius),
  );
  final tail = Path()
    ..moveTo(badgeWidth / 2 - tailWidth / 2, badgeHeight - 1)
    ..lineTo(badgeWidth / 2 + tailWidth / 2, badgeHeight - 1)
    ..lineTo(badgeWidth / 2, badgeHeight + tailHeight)
    ..close();

  final fill = Paint()..color = leader ? palette.leaderFill : palette.fill;
  canvas.drawRRect(badge, fill);
  canvas.drawPath(tail, fill);

  // The leader is filled and needs no outline; everyone else is an outline,
  // which is the whole distinction the screen turns on.
  if (!leader) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AgoraTokens.hairlineWidth
      ..color = palette.border;
    canvas.drawRRect(badge.deflate(AgoraTokens.hairlineWidth / 2), stroke);
    canvas.drawPath(tail, stroke);
  }

  painter.paint(canvas, Offset(padH, padV));
  painter.dispose();

  return size;
}
