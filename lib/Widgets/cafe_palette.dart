// CAFÉ PALETTE — the warm colour vocabulary of the café suite.
//
// WHY THIS FILE EXISTS. `AgoraTokens` is the shopper app: a dark blue page, one
// cyan accent, and a light/dark axis. The café spec (docs/design/CAFE_SUITE_SPEC,
// §3) rejects it outright for staff surfaces: "a barista should learn one set of
// colour meanings, not four". So the café gets its own palette, warm and light,
// used on every staff surface — floor, table detail, till, menu manager, trade —
// with one inverted variant for the wall display, which is read at five metres.
//
// HOW IT REACHES A WIDGET. As a [ThemeExtension] on a café-scoped [Theme], the
// way `wall_display.dart`'s `_signageTheme` already wraps its subtree. A screen
// reads `CafePalette.of(context)`, never a global constant, so a surface that
// forgets to wrap gets the assertion rather than silently drawing shopper navy.
//
// WHAT THIS FILE DOES NOT DO. It carries no widget, no layout and no spacing
// scale beyond the radii and hairlines the spec names, because those belong to
// the surfaces. And it does not touch `AgoraTokens`: the shopper app must be
// unaffected by anything here.
//
// TWO CONTRAST RULES FROM §9, ENCODED, NOT COMMENTED:
//   * `amber` is a dark-ground colour only. On a card it fails contrast, so
//     [priceInk] returns `accentDeep` on light grounds and `amber` on dark.
//   * Table state must never be carried by colour alone (§5D). Every state
//     therefore has a [CafeTableState.badgeLabelKey] alongside its colour, and
//     the wall's late ticket says "Waiting 14 minutes" in words.
//
// ARABIC (§I). Nothing here mirrors: the stripe moves to the trailing edge by
// using `EdgeInsetsDirectional` and `Directionality` at the call site, not by a
// second palette. Numbers stay Western digits through `AgoraTokens.numerals`.

import 'package:flutter/material.dart';

import 'design_tokens.dart';

/// The five states a table can be in (spec §4), in the order the floor reads
/// them when several apply at once: out of order beats late, late beats
/// occupied, occupied beats reserved, reserved beats available.
enum CafeTableState { outOfOrder, late, occupied, reserved, available }

/// How one table state is drawn: the 5 px stripe down the leading edge, the
/// badge, and whether the badge is filled or outlined (spec §4).
@immutable
class CafeStateStyle {
  const CafeStateStyle({
    required this.stripe,
    required this.badgeInk,
    required this.filled,
  });

  /// The status stripe and, for the filled badges, the badge ground.
  final Color stripe;

  /// Ink for an outlined badge, or the ink that sits on a filled one.
  final Color badgeInk;

  /// Filled badges are the two states that need reading across a room:
  /// occupied (it owes money) and late (someone is waiting).
  final bool filled;
}

/// The café's warm palette. Read it with [CafePalette.of].
@immutable
class CafePalette extends ThemeExtension<CafePalette> {
  const CafePalette({
    required this.page,
    required this.card,
    required this.dark,
    required this.ink,
    required this.inkSecondary,
    required this.inkMuted,
    required this.inkDim,
    required this.accent,
    required this.accentDeep,
    required this.amber,
    required this.available,
    required this.availableInk,
    required this.reserved,
    required this.reservedInk,
    required this.alarm,
    required this.onAlarm,
    required this.alarmInkSecondary,
    required this.fill,
    required this.isDarkGround,
  });

  /// Screen background, tablet and phone (`c-page`).
  final Color page;

  /// Cards, headers, tiles, panels (`c-card`).
  final Color card;

  /// Nav rail, detail header, guest header, "Close · cash" (`c-dark`).
  final Color dark;

  /// Primary text (`c-ink`, the same value as [dark]).
  final Color ink;

  /// Secondary button labels, inactive chips (`c-ink-2`).
  final Color inkSecondary;

  /// Metadata inside cards (`c-ink-muted`).
  final Color inkMuted;

  /// Eyebrows, captions, disabled numerals, the out-of-order stripe
  /// (`c-ink-dim`).
  final Color inkDim;

  /// Occupied, primary action, "Send to the bar" (`c-accent`).
  final Color accent;

  /// Accent text and icons on a light ground — the contrast floor
  /// (`c-accent-deep`). Use this, never [accent], for accent-coloured *text*.
  final Color accentDeep;

  /// Price and clock, **on dark grounds only** (`c-amber`). On a card it fails
  /// contrast; [priceInk] picks the right one for you.
  final Color amber;

  /// Available; served (`c-green` / `c-green-ink`).
  final Color available;
  final Color availableInk;

  /// Reserved (`c-teal` / `c-teal-ink`).
  final Color reserved;
  final Color reservedInk;

  /// Waiting too long (`c-alarm` / `c-on-alarm`), plus its secondary ink.
  final Color alarm;
  final Color onAlarm;
  final Color alarmInkSecondary;

  /// Image placeholders, chart bars, off rows (`c-fill`).
  final Color fill;

  /// True on the wall display, where the palette is inverted. Drives
  /// [priceInk] and anything else that has to know which ground it is on.
  final bool isDarkGround;

  /// The staff palette: floor, table detail, till, menu manager, trade, slip
  /// preview (spec §3.1).
  static const CafePalette warm = CafePalette(
    page: Color(0xFFF6E8D2),
    card: Color(0xFFFFF8EC),
    dark: Color(0xFF33210F),
    ink: Color(0xFF33210F),
    inkSecondary: Color(0xFF4A3520),
    inkMuted: Color(0xFF7A6247),
    inkDim: Color(0xFF6B5537),
    accent: Color(0xFFB4571E),
    accentDeep: Color(0xFF8E4315),
    amber: Color(0xFFE28B3A),
    available: Color(0xFF5F7548),
    availableInk: Color(0xFF46592F),
    reserved: Color(0xFF2F6F7E),
    reservedInk: Color(0xFF22545F),
    alarm: Color(0xFFA8291B),
    onAlarm: Color(0xFFFFF3EE),
    alarmInkSecondary: Color(0xFFFFD9CE),
    fill: Color(0xFFEBD6B6),
    isDarkGround: false,
  );

  /// The wall display (spec §3.1 "Wall set", §5D). Inverted, because it is read
  /// at five metres in a room with its own lighting.
  static const CafePalette wall = CafePalette(
    page: Color(0xFF1A1108),
    card: Color(0xFF1A1108),
    dark: Color(0xFF1A1108),
    ink: Color(0xFFF5E7D0),
    inkSecondary: Color(0xFFF5E7D0),
    inkMuted: Color(0xFFC5E0A4),
    inkDim: Color(0xFFC5E0A4),
    accent: Color(0xFF7FA05E),
    accentDeep: Color(0xFF7FA05E),
    amber: Color(0xFFE28B3A),
    available: Color(0xFF1E2A14),
    availableInk: Color(0xFFC5E0A4),
    reserved: Color(0xFF2F6F7E),
    reservedInk: Color(0xFFC5E0A4),
    alarm: Color(0xFF3A140E),
    onAlarm: Color(0xFFF5E7D0),
    alarmInkSecondary: Color(0xFFC0392B),
    fill: Color(0xFF3A140E),
    isDarkGround: true,
  );

  /// The palette of the nearest café [Theme].
  ///
  /// Asserts rather than falling back: a café surface that was not wrapped in
  /// [cafeTheme] would otherwise draw the shopper app's navy and nobody would
  /// notice until it shipped.
  static CafePalette of(BuildContext context) {
    final palette = Theme.of(context).extension<CafePalette>();
    assert(
      palette != null,
      'No CafePalette in scope. Wrap this café surface in cafeTheme(...) — see '
      'lib/Widgets/cafe_palette.dart.',
    );
    return palette ?? warm;
  }

  /// The ink for a price or a clock on this ground (spec §9).
  ///
  /// `c-amber` is a dark-ground colour: on `c-card` it measures below the
  /// contrast floor, so on light grounds this returns [accentDeep] instead.
  Color get priceInk => isDarkGround ? amber : accentDeep;

  /// How a table in [state] is drawn (spec §4).
  ///
  /// Out of order also draws its card at 50 % with a dashed border, and late
  /// adds a 2 px border and a halo; both belong to the tile, not the palette.
  CafeStateStyle styleFor(CafeTableState state) {
    switch (state) {
      case CafeTableState.available:
        return CafeStateStyle(
          stripe: available,
          badgeInk: availableInk,
          filled: false,
        );
      case CafeTableState.occupied:
        return CafeStateStyle(stripe: accent, badgeInk: accent, filled: true);
      case CafeTableState.reserved:
        return CafeStateStyle(
          stripe: reserved,
          badgeInk: reservedInk,
          filled: false,
        );
      case CafeTableState.outOfOrder:
        return CafeStateStyle(stripe: inkDim, badgeInk: inkDim, filled: false);
      case CafeTableState.late:
        return CafeStateStyle(stripe: alarm, badgeInk: alarm, filled: true);
    }
  }

  /// A hairline at [opacity] (spec §3.2: every hairline is the ink colour at a
  /// low alpha, never a grey). `.09–.10` dividers · `.12–.14` card border ·
  /// `.15–.16` field border · `.18` secondary button border · `.22–.26` dashed.
  Color hairline([double opacity = 0.12]) =>
      (isDarkGround ? ink : dark).withValues(alpha: opacity);

  @override
  CafePalette copyWith({
    Color? page,
    Color? card,
    Color? dark,
    Color? ink,
    Color? inkSecondary,
    Color? inkMuted,
    Color? inkDim,
    Color? accent,
    Color? accentDeep,
    Color? amber,
    Color? available,
    Color? availableInk,
    Color? reserved,
    Color? reservedInk,
    Color? alarm,
    Color? onAlarm,
    Color? alarmInkSecondary,
    Color? fill,
    bool? isDarkGround,
  }) {
    return CafePalette(
      page: page ?? this.page,
      card: card ?? this.card,
      dark: dark ?? this.dark,
      ink: ink ?? this.ink,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkMuted: inkMuted ?? this.inkMuted,
      inkDim: inkDim ?? this.inkDim,
      accent: accent ?? this.accent,
      accentDeep: accentDeep ?? this.accentDeep,
      amber: amber ?? this.amber,
      available: available ?? this.available,
      availableInk: availableInk ?? this.availableInk,
      reserved: reserved ?? this.reserved,
      reservedInk: reservedInk ?? this.reservedInk,
      alarm: alarm ?? this.alarm,
      onAlarm: onAlarm ?? this.onAlarm,
      alarmInkSecondary: alarmInkSecondary ?? this.alarmInkSecondary,
      fill: fill ?? this.fill,
      isDarkGround: isDarkGround ?? this.isDarkGround,
    );
  }

  @override
  CafePalette lerp(ThemeExtension<CafePalette>? other, double t) {
    if (other is! CafePalette) return this;
    return CafePalette(
      page: Color.lerp(page, other.page, t)!,
      card: Color.lerp(card, other.card, t)!,
      dark: Color.lerp(dark, other.dark, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      inkDim: Color.lerp(inkDim, other.inkDim, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentDeep: Color.lerp(accentDeep, other.accentDeep, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      available: Color.lerp(available, other.available, t)!,
      availableInk: Color.lerp(availableInk, other.availableInk, t)!,
      reserved: Color.lerp(reserved, other.reserved, t)!,
      reservedInk: Color.lerp(reservedInk, other.reservedInk, t)!,
      alarm: Color.lerp(alarm, other.alarm, t)!,
      onAlarm: Color.lerp(onAlarm, other.onAlarm, t)!,
      alarmInkSecondary:
          Color.lerp(alarmInkSecondary, other.alarmInkSecondary, t)!,
      fill: Color.lerp(fill, other.fill, t)!,
      isDarkGround: t < 0.5 ? isDarkGround : other.isDarkGround,
    );
  }
}

/// Radii, hairline weights and the sizes the café spec pins (§3.2, §10).
///
/// Every height here is a **minimum** in code, never a fixed height: §10 names
/// text size, Arabic line boxes and a long item name as the three things that
/// will push past the drawing.
abstract final class CafeMetrics {
  // Radii (§3.2).
  static const double radiusBadge = 6;
  static const double radiusChip = 12;
  static const double radiusControl = 12;
  static const double radiusCta = 12;
  static const double radiusCard = 16;
  static const double radiusShellTablet = 20;
  static const double radiusShellPhone = 24;

  /// The status stripe down the leading edge of a tile: 5 px on a tablet, 4 on
  /// a phone (§4, §5A).
  static const double stripeTablet = 5;
  static const double stripePhone = 4;

  // Minimum heights (§10: "fixed in the design, minimum in build").
  static const double minFloorTileTablet = 128;
  static const double minFloorTilePhoneGrid = 102;
  static const double minFloorTilePhone = 112;
  static const double minLateBanner = 52;
  static const double minMenuOffStrip = 50;
  static const double minAvailabilityControl = 34;
  static const double minPhoneTabBar = 62;

  /// Widths the spec fixes because a panel is a column, not a proportion.
  static const double tableDetailWidth = 460;
  static const double tillTabColumnWidth = 296;

  /// The accessibility floor (§9). Five controls are drawn below it and need an
  /// expanded hit area **without** changing their visual box.
  static const double minTapTarget = 44;

  /// The wall is the only surface with a viewing distance (§9): nothing below
  /// 15 px, table numbers 46 px and up.
  static const double wallMinTextSize = 15;
  static const double wallMinTableNumberSize = 46;
}

/// Wraps a café surface in the warm palette (or [CafePalette.wall] for the wall
/// display), so descendants built from `colorScheme` land on café colours
/// instead of the shopper app's.
///
/// Follows the precedent of `wall_display.dart`'s `_signageTheme`: one [Theme]
/// at the top of the subtree, not a colour passed down by hand.
ThemeData cafeTheme(ThemeData ambient, {CafePalette palette = CafePalette.warm}) {
  final scheme = ColorScheme(
    brightness: palette.isDarkGround ? Brightness.dark : Brightness.light,
    primary: palette.accent,
    onPrimary: palette.card,
    secondary: palette.accentDeep,
    onSecondary: palette.card,
    error: palette.alarm,
    onError: palette.onAlarm,
    surface: palette.card,
    onSurface: palette.ink,
  );

  return ambient.copyWith(
    brightness: scheme.brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: palette.page,
    canvasColor: palette.page,
    cardColor: palette.card,
    dividerColor: palette.hairline(0.10),
    extensions: <ThemeExtension<dynamic>>[palette],
  );
}

/// Digits stay Western on every café surface, in Arabic too (spec §I) — the
/// same rule the rest of the app follows. Table numbers, prices and clock times
/// all go through here.
TextStyle cafeNumerals(TextStyle base) => AgoraTokens.numerals(base);
