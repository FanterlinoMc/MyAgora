// Colour themes a shopper can choose in Settings (CTO, 2026-11-22: "add more
// colour themes for the user to select from, or a customiser").
//
// The default, MyAgora, is the hand-tuned pair in `AgoraTokens.lightScheme` /
// `darkScheme` and is returned unchanged, so nobody who never opens the picker
// sees a single pixel move. Every other palette, and the custom colour, is a
// Material 3 scheme generated from one seed (`ColorScheme.fromSeed`), which
// keeps text/background contrast inside Material's tonal rules in both light
// and dark without a hand-checked table per palette.
//
// What follows a palette: everything painted from `Theme.of(context)
// .colorScheme`, which is what the redesign moved the screens to. What does
// not: the onboarding and sign-in signage (fixed brand, both themes, by
// design) and the few legacy spots still reading `AgoraTokens` colour
// constants directly.

import 'package:flutter/material.dart';

import 'design_tokens.dart';

/// One choosable palette. [seed] is null only for the default.
class AppPalette {
  final String id;
  final Color? seed;
  final DynamicSchemeVariant variant;

  /// The colour drawn for this palette in the picker.
  final Color swatch;

  const AppPalette({
    required this.id,
    required this.seed,
    required this.swatch,
    this.variant = DynamicSchemeVariant.tonalSpot,
  });

  bool get isDefault => seed == null;

  ColorScheme scheme(Brightness brightness) {
    final seed = this.seed;
    if (seed == null) {
      return brightness == Brightness.dark
          ? AgoraTokens.darkScheme
          : AgoraTokens.lightScheme;
    }
    return ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      dynamicSchemeVariant: variant,
    );
  }
}

/// The id stored for the shopper's own colour (its seed is stored apart).
const String customPaletteId = 'custom';

/// The default palette's id.
const String defaultPaletteId = 'myagora';

/// The ready-made palettes, in the order the picker shows them.
const List<AppPalette> appPalettes = <AppPalette>[
  AppPalette(
    id: defaultPaletteId,
    seed: null,
    swatch: Color(0xFF6B2D5C),
  ),
  AppPalette(id: 'nile', seed: Color(0xFF1E6FA8), swatch: Color(0xFF1E6FA8)),
  AppPalette(id: 'garden', seed: Color(0xFF2E7D4F), swatch: Color(0xFF2E7D4F)),
  AppPalette(id: 'sunset', seed: Color(0xFFC2562B), swatch: Color(0xFFC2562B)),
  AppPalette(id: 'rose', seed: Color(0xFFC2185B), swatch: Color(0xFFC2185B)),
  AppPalette(id: 'desert', seed: Color(0xFFA0782C), swatch: Color(0xFFA0782C)),
  AppPalette(
    id: 'lavender',
    seed: Color(0xFF6750A4),
    swatch: Color(0xFF6750A4),
  ),
  AppPalette(
    id: 'graphite',
    seed: Color(0xFF455A64),
    swatch: Color(0xFF455A64),
    variant: DynamicSchemeVariant.neutral,
  ),
];

/// The palette for [id], with [customSeed] used when [id] is the custom one.
/// An unknown id (a palette removed in a later release) falls back to the
/// default rather than failing.
AppPalette resolvePalette(String id, Color? customSeed) {
  if (id == customPaletteId && customSeed != null) {
    return AppPalette(
      id: customPaletteId,
      seed: customSeed,
      swatch: customSeed,
    );
  }
  for (final palette in appPalettes) {
    if (palette.id == id) return palette;
  }
  return appPalettes.first;
}
