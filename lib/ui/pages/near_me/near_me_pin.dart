import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../Widgets/design_tokens.dart';

/// Near me's map pins (spec 9b): plain dots. Distance organises this screen,
/// so a pin marks where a shop is and nothing about its standing.
///
/// "Pins: selected/nearest 14px accent; others 12px accent-soft; every pin
/// has a 2.5px bg-coloured ring so pins never merge against the tiles."

/// Spec 9b pin diameters, ring included.
const double _primaryDiameter = 14;
const double _secondaryDiameter = 12;
const double _ringWidth = 2.5;

/// Everything that changes what a pin looks like. The cache key, so it names
/// every input to the painting — the theme included, since the ring is the
/// page colour.
@immutable
class NearMePinSpec {
  /// The selected store, or failing that the nearest one.
  final bool primary;
  final Brightness brightness;

  const NearMePinSpec({required this.primary, required this.brightness});

  String get key => '$primary|${brightness.name}';

  @override
  bool operator ==(Object other) =>
      other is NearMePinSpec &&
      other.primary == primary &&
      other.brightness == brightness;

  @override
  int get hashCode => Object.hash(primary, brightness);
}

/// A dot is centred on its store.
const Offset nearMePinAnchor = Offset(0.5, 0.5);

/// The colours a pin needs, resolved from the theme by the caller — the
/// painting happens off-frame, where there is no `BuildContext` to read.
@immutable
class NearMePinPalette {
  final Color primary;
  final Color secondary;
  final Color ring;

  const NearMePinPalette({
    required this.primary,
    required this.secondary,
    required this.ring,
  });

  factory NearMePinPalette.of(BuildContext context) {
    return NearMePinPalette(
      primary: AgoraTokens.accent,
      secondary: AgoraTokens.accentSoft,
      // The spec's `bg`: the page colour, which is the theme's surface.
      ring: Theme.of(context).colorScheme.surface,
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

  /// Paints whatever [specs] are missing. Returns true when at least one new
  /// pin landed, which is the caller's cue to rebuild its markers.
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

  /// Drops every painted pin. Called when the theme flips, so no ring in
  /// last theme's page colour survives the change.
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
  // Painted at logical size and scaled once, so the geometry reads against
  // the spec's numbers rather than a pixel grid.
  canvas.scale(devicePixelRatio);

  final double diameter =
      spec.primary ? _primaryDiameter : _secondaryDiameter;
  final double radius = diameter / 2;
  final Offset centre = Offset(radius, radius);

  canvas.drawCircle(centre, radius, Paint()..color = palette.ring);
  canvas.drawCircle(
    centre,
    radius - _ringWidth,
    Paint()..color = spec.primary ? palette.primary : palette.secondary,
  );

  final picture = recorder.endRecording();
  final side = (diameter * devicePixelRatio).ceil();
  final image = await picture.toImage(side, side);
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
