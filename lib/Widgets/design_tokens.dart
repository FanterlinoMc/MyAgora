import 'package:flutter/material.dart';

/// Design tokens for the 2026-09 screen specification
/// (`docs/design/SCREEN_SPECS.txt`, pages 2–3).
///
/// This is the single source of truth for the redesign. Screen work must pull
/// values from here rather than hardcoding them — 26 screens each inventing
/// their own spacing and type scale is how a design system dies.
///
/// Values are transcribed from the spec's measured sizes. Where the spec gives
/// a range (e.g. "content card r16–18"), both ends are exposed rather than a
/// midpoint being invented.
class AgoraTokens {
  const AgoraTokens._();

  // ── Canvas ────────────────────────────────────────────────────────────────

  /// The shipped web-mobile viewport the mobile frames were drawn at.
  static const Size mobileFrame = Size(424, 764);
  static const Size webCanvas = Size(1440, 900);

  static const double mobilePageInset = 18;
  static const double webContentInset = 32;

  static const double bottomNavHeight = 64;

  /// Added for screen 2d: "Sheet top 120" — the gap left above a full-height
  /// modal sheet, so the page behind it stays visible and the sheet reads as
  /// sitting *over* the store rather than replacing it. It is a maximum, not
  /// a height: a sheet with less content is shorter.
  static const double sheetTopInset = 120;
  static const double webTopBarHeight = 64;

  /// Max content width on web; the spec calls this the "spine".
  static const double webSpineMin = 1200;
  static const double webSpineMax = 1376;

  /// Fixed side column on web split layouts (flex + fixed).
  static const double webSideColumnMin = 326;
  static const double webSideColumnMax = 436;

  /// Added for screen 3a: that board's split is "flex + 376 fixed, gap 28".
  /// 376 sits inside the [webSideColumnMin]–[webSideColumnMax] band rather
  /// than at either end, so it is named rather than derived — the decision
  /// column carries three stacked panels and the width is what makes a
  /// three-tile stat row fit across it without wrapping.
  static const double webSideColumn376 = 376;

  /// Added for screen 4g: "Overview column 396 w". Like [webSideColumn376] it
  /// sits inside the side-column band and is named rather than derived; it is
  /// the width at which the breakdown bars keep a useful length beside their
  /// star and count columns at the 52px average's scale.
  static const double webSideColumn396 = 396;

  /// Added for screen 4a: the product page's "Buy column 412 w". Like
  /// [webSideColumn376] and [webSideColumn396] it sits inside the side-column
  /// band and is named rather than derived; it is the width at which the
  /// store's three stat tiles, a 34/900 price and a 150-wide secondary action
  /// beside a flexible primary all fit one line each. Any web purchase column
  /// (4c's summary is a different, 400-wide role) should not borrow it.
  static const double webBuyColumn412 = 412;

  /// Added for screen 4c: "summary pinned at 400px". Inside the side-column
  /// band like [webSideColumn376] and [webSideColumn396], and named rather
  /// than derived for the same reason: it is the width at which a totals row
  /// carries a 26/900 total beside its label with room to spare, and a
  /// summary line's name, store and figure share one row.
  static const double webSideColumn400 = 400;

  /// Added for screen 4c: "Forms at 700px". The widest a column of form
  /// fields may grow on web. Deliberately not [webReadingColumnMax] (720):
  /// that is a *prose* measure, sized for sentences, and this is a field
  /// measure — past 700 a single-line input is mostly empty box. The two move
  /// independently. Screen-agnostic: any web form beside a fixed column
  /// should cap here.
  static const double webFormColumnMax = 700;

  /// Added for screen 4b: "Store card 352 w". Narrower than
  /// [webSideColumnMin] on purpose — the band is for a panel of commentary
  /// beside the spine, and this is a store's identity card beside its own
  /// catalogue, which is the column the page exists to show. Named like
  /// [webSideColumn376] / [webSideColumn396] rather than derived.
  static const double webSideColumn352 = 352;

  /// Added for screen 4g: the widest a column of running prose may grow on
  /// web. 4g asks for the review list "at real prose width" — wide enough that
  /// two or three sentences read as a paragraph, not so wide the eye loses the
  /// line. At 1440 the spine would hand the list 952; capped here, a card's
  /// text measure is 680 (720 less 20 + 20 padding), about 95 characters of
  /// 13.5px body. Screen-agnostic: any web column of user-written text (4b's
  /// store profile reviews, a post caption) should cap at this.
  static const double webReadingColumnMax = 720;

  /// Added for screen 3b: "Filter rail 264 w with 1px divider". Deliberately
  /// narrower than [webSideColumnMin] — that band is for a *panel* of content
  /// beside the spine (3a's decision column), and this is a column of
  /// controls. A rail at 326 would take a quarter of the 1440 canvas away
  /// from the grid it exists to narrow.
  static const double filterRailWidth = 264;

  /// Added for screen 3c: the business dashboard's "Side nav 236 w". Narrower
  /// than [filterRailWidth] because it carries short labels beside a 19px
  /// glyph rather than controls, and wider than 4d's [webFeedRailWidth]
  /// because it also carries the store's own identity at the top. Named for
  /// its role so the other business screens on web can reuse the same rail.
  static const double webSideNavWidth = 236;

  /// Added for screen 4f: the shopper's "Account rail 256 w". Not
  /// [webSideNavWidth]: that rail carries short business labels under a
  /// store's logo, and this one carries a 48px avatar profile card and the
  /// 2g reviews callout — prose that needs the extra 20. Narrower than
  /// [filterRailWidth] because it holds rows and a card, not controls.
  static const double webAccountRailWidth = 256;

  /// Added for the messaging screens (no spec screen covers them): the
  /// conversation list beside an open conversation on web.
  ///
  /// Not [webAccountRailWidth] (256): that rail carries rows and a profile
  /// card, and this one carries a 48px avatar beside a name, a clock value and
  /// a line of the last message — running text, which needs the extra 84. Not
  /// [webMapListRail] (452) either: that is a page's *own* list, with a 56px
  /// thumbnail, a rank plate and a score column per row, and here the list is
  /// the index and the conversation is the page.
  ///
  /// Inside it: 340 − 2 × [s16] = 308; less a 48 avatar and a 14 gap, 246 for
  /// the text column, which holds a name against a clock value and an unread
  /// badge on one line and the preview on the next. It leaves 559 for the
  /// conversation at [webBreakpoint] and 1099 at the 1440 canvas, where the
  /// thread itself caps at [webReadingColumnMax] — messages are user-written
  /// text like 4g's reviews, and obey the same measure.
  ///
  /// Screen-agnostic: any web list-beside-a-thread composition should use it.
  static const double webConversationRailWidth = 340;

  /// Added for the shared onboarding frame
  /// (`lib/features/onboarding/onboarding_scaffold.dart`): spec 4h's "Value
  /// panel 520 w". The half of a desktop window a phone does not have, which
  /// carries the product's case beside the form. Deliberately outside the
  /// [webSideColumnMin]–[webSideColumnMax] band: that band is a panel of
  /// commentary beside a page's *spine*, and this is one half of a two-field
  /// composition with no spine at all. It is a token rather than a screen
  /// constant because four onboarding screens share one frame.
  static const double onboardingPanelWidth = 520;

  /// The onboarding form column beside [onboardingPanelWidth] (spec 4h).
  ///
  /// [onboardingFormColumnMax] is the cap: at 1440 the form side is 920, and
  /// without a cap it would hand a single card 792px, which reads as a banner
  /// rather than a choice. [onboardingFormColumnMin] is the narrowest column
  /// the side-by-side split will accept — below it a card's copy drops under
  /// ~240 beside a 50 icon box and a 22 badge.
  static const double onboardingFormColumnMax = 460;
  static const double onboardingFormColumnMin = 360;

  /// Spec 4h: "Form side pad 44/64" — vertical then horizontal, the way 2h
  /// reads "pad 15/16".
  static const double onboardingFormPadV = 44;
  static const double onboardingFormPadH = 64;

  /// Where the value panel and the form stop fitting side by side:
  /// 520 + 2×64 + 360 = 1008. This is a layout threshold *inside* the
  /// onboarding frame and not an app breakpoint — between [webBreakpoint] and
  /// here the panel stacks as a band over the form and the page scrolls as
  /// one.
  static const double onboardingSplitFloor = onboardingPanelWidth +
      onboardingFormPadH * 2 +
      onboardingFormColumnMin;

  /// The spec's mobile grid gap is a range, "2 columns, gap 12–13" (page 2).
  /// [mobileGridGap] is the tight end, used by screen 2b's store grid;
  /// [mobileGridGapMax] is the open end, which screen 1c's search results ask
  /// for by name ("Grid 2-col gap 13").
  static const double mobileGridGap = 12;
  static const double mobileGridGapMax = 13;

  static const double webGridGap = 18;
  static const double webColumnGap = 26;

  /// The open end of the spec's "Column gap 26–28" (page 2). Screen 3a asks
  /// for it by name; both ends are exposed rather than a midpoint being
  /// invented, the same way [mobileGridGap] and [mobileGridGapMax] are.
  static const double webColumnGapMax = 28;

  static const int mobileGridColumns = 2;
  static const int webGridColumns = 4;

  /// Breakpoint between the mobile and web compositions. The mobile frame is
  /// 424 wide and the web canvas 1440; 900 is the point where the spec's
  /// desktop screens (3a–4h) take over.
  static const double webBreakpoint = 900;

  /// Added for screen 4d: "Left rail 210 w · feed column 620 w · right 326 w".
  /// The right column is [webSideColumnMin] and is not restated here.
  ///
  /// The rail carries navigation and the follow list; the feed column is sized
  /// so a caption reads as a sentence rather than as a column of five words,
  /// which is the whole reason the desktop feed is not simply the mobile one
  /// stretched.
  static const double webFeedRailWidth = 210;
  static const double webFeedColumnWidth = 620;

  /// 210 + 26 + 620 + 26 + 326. Eight px wider than [webSpineMin], so the
  /// three-column feed is laid out at its own measured width rather than
  /// squeezed into the generic spine — clamping it to 1200 would overflow the
  /// row by exactly those 8 px.
  static const double webFeedThreeColumnWidth = webFeedRailWidth +
      webColumnGap +
      webFeedColumnWidth +
      webColumnGap +
      webSideColumnMin;

  /// The viewport at which each feed composition takes over, content width
  /// plus the 32 inset on both sides.
  static const double webFeedThreeColumnMin =
      webFeedThreeColumnWidth + (webContentInset * 2);
  static const double webFeedTwoColumnMin = webFeedRailWidth +
      webColumnGap +
      webFeedColumnWidth +
      (webContentInset * 2);

  // ── Colour ────────────────────────────────────────────────────────────────

  static const Color navy = Color(0xFF0F2A1D);
  static const Color accent = Color(0xFFE8B6DB);

  /// The spec's dark page and the panel that sits on it (page 2, "Page /
  /// surface"). These are the signage surfaces the dark frames were drawn on;
  /// a screen that follows the theme should use `colorScheme.surface` instead.
  static const Color pageDark = Color(0xFF0D1F17);
  static const Color surfaceDark = Color(0xFF132A20);

  /// Added for screen 2i: onboarding is drawn on its own canvas, darker than
  /// [pageDark] ("Background #020817"). It is a fixed signage surface in both
  /// themes — first run happens before anyone has expressed a theme
  /// preference, and the spec's first impression is this one. Content on it
  /// uses the [ink] roles, whose contrast is measured against dark.
  static const Color onboardingCanvas = Color(0xFF0A1A12);

  /// Added for screen 4h: the desktop value panel is "520 w #04101F", one
  /// step lighter than [onboardingCanvas] so the half of the window that
  /// argues for the product reads as its own field beside the form. Fixed in
  /// both themes for the same first-run reason. Measured on it: [ink] about
  /// 16:1, [inkMuted] 7.3:1, and [accent] 8.6:1 — accent text is legible
  /// here, unlike on a light page.
  static const Color onboardingPanel = Color(0xFF0F2A1D);

  /// Text/icon colour to place ON [accent].
  ///
  /// White on #4FB8F0 measures 2.22:1 — far below the 4.5:1 body-text bar
  /// PRODUCT.md commits to. Navy on accent measures 7.33:1. Filled primary
  /// buttons therefore carry navy content, not white. Do not override this
  /// per-screen.
  static const Color onAccent = navy;

  /// The accent shifted for light surfaces (spec page 2: "Accent #4FB8F0 ·
  /// light #0166A0"). [accent] itself measures about 2:1 on a white page, so
  /// accent-coloured *text* on a light surface uses this instead. Filled
  /// accent surfaces keep [accent] with [onAccent] content in both themes.
  static const Color accentLight = Color(0xFF6B2D5C);

  /// The accent to use for text and icons on the current theme's page surface.
  static Color accentOn(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light ? accentLight : accent;

  /// Hairline rule. The spec gives rgba(143,203,238,.14–.18).
  ///
  /// This is a light-blue overlay drawn for the spec's dark page. On [navy] or
  /// another dark signage surface it reads correctly; over a light M3 surface
  /// it computes to about #EFF8FD — roughly 1.05:1 — and disappears. On a
  /// themed page surface use [hairlineOn] instead.
  static const Color hairline = Color(0x298FD6A8);
  static const Color hairlineStrong = Color(0x388FD6A8);

  /// The hairline to use on the current theme's page surface. Same weight as
  /// [hairline] in dark, and a real rule rather than a ghost in light.
  static Color hairlineOn(BuildContext context) {
    final theme = Theme.of(context);
    return theme.colorScheme.outlineVariant
        .withOpacity(theme.brightness == Brightness.light ? 0.9 : 0.4);
  }

  // ── Colour: the 2026-09-13 Search / Near me specs (9a · 9b · 8f) ───────────
  //
  // The design team's vault note "Design System Tokens" names its roles one
  // step apart from the ones in this file: its `surface-raised` #121820 is
  // [surfaceDark], and its `ink-dim` #92A2B0 is [inkMuted]. Its own `surface`
  // and `ink-muted` are different, newer colours. Importing the names as
  // written would put two "surface"s and two "muted" inks in this file that
  // mean different things, so the new roles below are named by what they do.
  //
  // Each is the spec's value in dark, where the app's page is already the
  // spec's #0A0E12 (`main.dart` darkTheme), and follows the theme in light:
  // the app follows the system theme and the spec gives no light values yet.
  // Replace the light halves when Design's light pass lands.

  /// Spec `surface` #141C24 — the fill of controls sitting on the page: the
  /// search field, chips, the sort chip, icon buttons.
  static Color controlSurfaceOn(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light
          ? Theme.of(context).colorScheme.surfaceContainerHigh
          : const Color(0xFF1A3529);

  /// Spec `surface-raised` (= [surfaceDark]) — cards that sit on the page:
  /// the permission card, the fallback ranked rows.
  static Color raisedSurfaceOn(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light
          ? Theme.of(context).colorScheme.surfaceContainerLow
          : surfaceDark;

  /// Spec `placeholder-fill` #1B242D — an image box before a real asset.
  static Color placeholderFillOn(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light
          ? Theme.of(context).colorScheme.surfaceContainerHighest
          : const Color(0xFF20402F);

  /// Spec `ink-secondary` #C7D3DD — inactive chip labels.
  static Color chipInkOn(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light
          ? Theme.of(context).colorScheme.onSurface.withOpacity(0.82)
          : const Color(0xFFC9DACF);

  /// Spec `ink-muted` #8FA0AE — metadata: result counts, units (EGP, m, km),
  /// store and area lines, hours.
  static Color metaInkOn(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light
          ? Theme.of(context).colorScheme.onSurfaceVariant
          : const Color(0xFFA9BDB1);

  /// Spec `ink-dim` (= [inkMuted]) — supporting copy inside cards.
  static Color supportInkOn(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light
          ? Theme.of(context).colorScheme.onSurfaceVariant
          : inkMuted;

  /// Spec `ink-faint` #7E8B98 — right-hand qualifiers ("no distance").
  /// About 5.2:1 on [pageDark], at the floor the spec sets: never below
  /// 10.5px, never for anything a shopper must read to act. Not [inkFaint],
  /// which is decoration-only at 3.6:1.
  static Color qualifierInkOn(BuildContext context) =>
      Theme.of(context).brightness == Brightness.light
          ? Theme.of(context).colorScheme.onSurface.withOpacity(0.62)
          : const Color(0xFF8FA699);

  /// Spec `accent-soft` #8FCBEE — secondary map pins.
  static const Color accentSoft = Color(0xFF8FD6A8);

  /// Spec `sale` #C0392B — the discount badge fill, and nothing else. White
  /// text on it measures about 5.4:1. Fixed in both themes: it is a badge on
  /// a photograph, not on the page.
  static const Color saleFill = Color(0xFFA3262F);

  /// The spec's rules and borders, all `rgba(143,203,238,α)` in dark:
  /// `.10` list dividers · `.16` card and map-band border · `.18` chip and
  /// icon-button border · `.20` search-field border · `.22` map overlay pill
  /// · `.26` the "Go" button border. In light the same weights are drawn from
  /// `outlineVariant`, scaled so `.10` is still a visible rule.
  static Color ruleOn(BuildContext context, double alpha) {
    final theme = Theme.of(context);
    if (theme.brightness == Brightness.light) {
      return theme.colorScheme.outlineVariant
          .withOpacity((alpha * 4.5).clamp(0.0, 1.0));
    }
    return accentSoft.withOpacity(alpha);
  }

  static const double hairlineWidth = 1;

  /// Focus ring: 1.5px accent.
  static const double focusRingWidth = 1.5;

  /// Movement roles (spec page 2, "Movement"). A rank that climbed wears
  /// [movementUp]; one that fell wears [movementDown]. The arrows beside them
  /// are vertical, so they do not mirror in RTL.
  static const Color movementUp = Color(0xFF8FD6A8);
  static const Color movementDown = Color(0xFFFFB3B3);

  /// Tier roles (spec page 2, "Tier"). Rank 1 wears [tierGold]; the rest of
  /// the podium wears [tierSilver]. Both are light fills, so content on them
  /// is [navy] — see [onAccent] for the same reasoning.
  static const Color tierGold = Color(0xFFF2C35B);
  static const Color tierSilver = Color(0xFFA9BDB1);

  /// Ink roles for content sitting on [navy] or another dark signage surface
  /// (spec page 2, "Ink"). These are *not* theme colours: on a themed page
  /// surface use `colorScheme.onSurface`. Measured on navy, [ink] is 13.4:1
  /// and [inkMuted] 6.0:1; [inkFaint] is 3.6:1 and is for rules and decoration
  /// only, never body text.
  static const Color ink = Color(0xFFEAF3ED);
  static const Color inkMuted = Color(0xFFA9BDB1);
  static const Color inkFaint = Color(0xFF6F8C7C);

  /// Added for the business-setup step: the danger role for content on a fixed
  /// dark signage surface. `colorScheme.error` cannot serve here — onboarding
  /// is drawn on [onboardingCanvas] in *both* themes, so in light mode the
  /// theme's error red (#B3261E) would sit at about 3.4:1 on a near-black
  /// page. Measured: 7.9:1 on [onboardingCanvas] and 7.1:1 on [surfaceDark].
  ///
  /// The same value as [movementDown] and deliberately not that one — that is
  /// a rank that fell, this is a field the owner has to fix, and conflating
  /// them would make a validation message read as a ranking signal.
  static const Color inkDanger = Color(0xFFFFB3B3);

  /// State roles: whether a thing is free to use, in use, or unusable.
  ///
  /// Added for the POS table screens, where a table is available, occupied,
  /// reserved or out of order and the floor has to tell them apart across a
  /// counter. Screen-agnostic: a store that is open or closed, a delivery slot
  /// that is taken, a printer that is offline all read the same way.
  ///
  /// The values are those of [movementUp], [tierGold] and [movementDown], and
  /// they are named separately for the reason [inkDanger] gives: those three
  /// mean *a rank that climbed*, *the top of the podium* and *a rank that
  /// fell*, and a table that is simply free should not borrow the board's
  /// language for it. Same value, different role, so the two can move apart
  /// later without one dragging the other.
  ///
  /// These are **fills, not type colours**: [stateReady] on a white page is
  /// about 1.9:1 and is illegible as text. Draw them as a filled pill or dot
  /// and put [onAccent] (navy) on them — navy measures about 9:1 on
  /// [stateReady], 8.6:1 on [stateBusy] and 6.5:1 on [stateBlocked], in both
  /// themes. A fourth state — *held for someone* — uses [accentOn] instead,
  /// because a reservation is a promise rather than a condition.
  static const Color stateReady = Color(0xFF8FD6A8);
  static const Color stateBusy = Color(0xFFF2C35B);
  static const Color stateBlocked = Color(0xFFFFB3B3);

  // ── Colour schemes: the MyAgora redesign (2026-11-22) ─────────────────────
  //
  // `docs/design/redesign/shared/tokens.css`, role for role. Light is paper
  // #F6FAF7 with white cards, ink #0F2A1D text and plum #6B2D5C for primary
  // actions; dark maps the same roles. Mint #8FD6A8 is a surface colour only,
  // never text on a light page. The constants above are the values for fixed
  // dark signage (onboarding, photo scrims) and follow the dark roles.

  static const ColorScheme lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF6B2D5C),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFF4E6F0),
    onPrimaryContainer: Color(0xFF6B2D5C),
    secondary: Color(0xFF1E6B43),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFE2F5E8),
    onSecondaryContainer: Color(0xFF0F2A1D),
    tertiary: Color(0xFF9A6700),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFFFFE9B8),
    onTertiaryContainer: Color(0xFF0F2A1D),
    error: Color(0xFFA3262F),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFBE6E6),
    onErrorContainer: Color(0xFFA3262F),
    surface: Color(0xFFF6FAF7),
    onSurface: Color(0xFF0F2A1D),
    onSurfaceVariant: Color(0xFF4F6157),
    surfaceDim: Color(0xFFE6EFE9),
    surfaceBright: Color(0xFFFFFFFF),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFFFFFFF),
    surfaceContainer: Color(0xFFEDF4EF),
    surfaceContainerHigh: Color(0xFFE6EFE9),
    surfaceContainerHighest: Color(0xFFDCE8E0),
    outline: Color(0xFF738479),
    outlineVariant: Color(0xFFDCE8E0),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFF0F2A1D),
    onInverseSurface: Color(0xFFEAF3ED),
    inversePrimary: Color(0xFFE8B6DB),
    surfaceTint: Color(0x00000000),
  );

  static const ColorScheme darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFE8B6DB),
    onPrimary: Color(0xFF2B0E23),
    primaryContainer: Color(0xFF3A2034),
    onPrimaryContainer: Color(0xFFF2CDE8),
    secondary: Color(0xFF8FD6A8),
    onSecondary: Color(0xFF0F2A1D),
    secondaryContainer: Color(0xFF183E2B),
    onSecondaryContainer: Color(0xFFEAF3ED),
    tertiary: Color(0xFFF2C35B),
    onTertiary: Color(0xFF0F2A1D),
    tertiaryContainer: Color(0xFF433923),
    onTertiaryContainer: Color(0xFFEAF3ED),
    error: Color(0xFFFFB3B3),
    onError: Color(0xFF4A1D21),
    errorContainer: Color(0xFF4A1D21),
    onErrorContainer: Color(0xFFFFB3B3),
    surface: Color(0xFF0D1F17),
    onSurface: Color(0xFFEAF3ED),
    onSurfaceVariant: Color(0xFFA9BDB1),
    surfaceDim: Color(0xFF0A1A12),
    surfaceBright: Color(0xFF20402F),
    surfaceContainerLowest: Color(0xFF0A1A12),
    surfaceContainerLow: Color(0xFF132A20),
    surfaceContainer: Color(0xFF1A3529),
    surfaceContainerHigh: Color(0xFF1E3B2E),
    surfaceContainerHighest: Color(0xFF20402F),
    outline: Color(0xFF6F8C7C),
    outlineVariant: Color(0xFF2A4537),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: Color(0xFFEAF3ED),
    onInverseSurface: Color(0xFF0F2A1D),
    inversePrimary: Color(0xFF6B2D5C),
    surfaceTint: Color(0x00000000),
  );

  // ── Radius ────────────────────────────────────────────────────────────────
  // The spec's radius scale: 5 · 8 · 9 · 11 · 13 · 14 · 16 · 18 · 20, pill 999.

  /// Added for screen 2i: the onboarding progress rail is "100×5 r3". Bars
  /// carry a radius of about half their height so they read as lozenges, and
  /// 3 is below the page radius scale for that reason.
  static const double r3 = 3;

  static const double r5 = 5;

  /// Added for screen 1c: the rank badge on a search result's media is
  /// "3×7 r6". Like [r3], it sits below the page radius scale because it
  /// belongs to a box only ~16px tall — a 9 there would read as a circle.
  static const double r6 = 6;

  static const double r8 = 8;
  static const double r9 = 9;

  /// Added for screen 2a: the feed's header icon buttons are "34 r10". 10 was
  /// missing from the transcribed scale on pages 2–3.
  static const double r10 = 10;

  static const double r11 = 11;

  /// Added for screen 1c. The spec's own control table asks for it — "Search
  /// field 42 h r12 mobile" (page 3), repeated on 1c — but 12 was missing from
  /// the transcribed radius scale on page 2.
  static const double r12 = 12;

  static const double r13 = 13;
  static const double r14 = 14;

  /// Added for screen 2g: the You tab's tile grid and its reviews callout are
  /// both "r15". The transcribed scale on pages 2–3 jumps 14 → 16, and the
  /// difference matters at this size — the tiles sit directly beside the r18
  /// profile card above them, so a 16 would read as the same corner.
  static const double r15 = 15;
  static const double r16 = 16;
  static const double r18 = 18;
  static const double r20 = 20;
  static const double pill = 999;

  /// Top radius for bottom sheets (spec: 22–24).
  static const double sheetTopRadius = 22;

  /// Added for screen 2d: the write-review sheet names the open end of that
  /// range by itself — "Sheet top 120 · r24". Both ends are exposed rather
  /// than a midpoint being invented, the same way [mobileGridGap] and
  /// [mobileGridGapMax] are. A sheet that fills most of the screen wears the
  /// larger corner; a sheet that peeks over a map wears [sheetTopRadius].
  static const double sheetTopRadiusMax = 24;

  /// Added for screen 1e: the drag handle on a bottom sheet is "40×4". The
  /// height is [bar4] and the radius half of it, so the handle reads as the
  /// same lozenge the score bars do.
  static const double sheetHandleWidth = 40;

  /// Added for screen 2d: that sheet's handle is "44×4". Wider than
  /// [sheetHandleWidth] because this sheet is dismissed rather than dragged
  /// between detents — the handle is the only exit from a three-step form, so
  /// it is drawn to be found.
  static const double sheetHandleWidthWide = 44;

  // ── Spacing rhythm ────────────────────────────────────────────────────────
  // The spec's rhythm: 10 · 14 · 16 · 18 · 22 · 26.

  static const double s10 = 10;
  static const double s14 = 14;
  static const double s16 = 16;
  static const double s18 = 18;
  static const double s22 = 22;
  static const double s26 = 26;

  // ── Icons, avatars, media ─────────────────────────────────────────────────

  static const double icon13 = 13;
  static const double icon15 = 15;
  static const double icon17 = 17;
  static const double icon19 = 19;

  /// Added for screen 2g: settings rows carry a 20px leading glyph. The
  /// transcribed sizes step 19 → 21; 20 is the settings-list weight, one notch
  /// under the 21 the tile grid uses, so a row reads as quieter than a tile.
  static const double icon20 = 20;

  /// Added for screen 2d: the rating strip's stars are "18px". One notch under
  /// the [icon19] the reviews overview uses for its own stars — a summary of a
  /// rating you already chose is quieter than the rating itself.
  static const double icon18 = 18;

  static const double icon21 = 21;

  /// Added for screen 2a: the feed post's share glyph is 22 against a 24 heart.
  static const double icon22 = 22;
  static const double icon24 = 24;

  /// Square icon-button box in page headers (spec 2a: "icon buttons 34 r10").
  /// Distinct from [avatar34], which is a circular image of the same size —
  /// same number, different thing, and they should not be confused at the call
  /// site. Note this is under Material's 48dp target; header buttons are
  /// secondary actions, and [primaryButtonMin] still governs anything a user
  /// must hit reliably.
  static const double iconButton34 = 34;

  /// Added for screen 1c: the add-to-cart control on a search result is
  /// "30×30 r9". That is below [minTarget], so the *visual* box is 30 and the
  /// hit area around it is expanded to the spec's minimum — see the card.
  static const double iconButton30 = 30;

  /// Added for screen 2i: the role card's icon box is "44 r13". It is
  /// decoration inside a tappable card, not a target of its own.
  static const double iconBox44 = 44;

  /// Added for screen 2i: the 22px selection check badge on a role card.
  static const double checkBadge22 = 22;

  /// Added for screen 4c: the desktop step badge is "24 circle". The desktop
  /// step of [checkBadge22] — the same numbered/ticked mark, one notch up
  /// beside an 18-padded step card.
  static const double checkBadge24 = 24;

  /// Added for screen 4h: on desktop the role card's icon box is "50 r15".
  /// Same number as [logoTile50] and deliberately not that one — a logo tile
  /// carries a store's mark, this carries a role glyph, and the two move
  /// independently. The desktop step of [iconBox44].
  static const double iconBox50 = 50;

  static const double avatar32 = 32;
  static const double avatar34 = 34;
  static const double avatar38 = 38;
  static const double avatar40 = 40;
  static const double avatar48 = 48;
  static const double avatar62 = 62;

  /// Post media height — full-bleed in the feed.
  static const double postMediaMobile = 392;
  static const double postMediaWeb = 420;

  /// Hero storefront frontage height.
  static const double heroFrontageMobile = 172;
  static const double heroFrontageWebMin = 216;
  static const double heroFrontageWebMax = 508;

  /// Added for screen 3a: on desktop the #1 storefront turns on its side and
  /// the frontage becomes "300 × 216" — a fixed *width* beside the signage
  /// band rather than a fixed height above it. The height is
  /// [heroFrontageWebMin]; this is the other axis, which only the horizontal
  /// composition has.
  static const double heroFrontageWebWidth = 300;

  /// Added for screen 2b: the store profile's cover is "216 h". Kept distinct
  /// from [heroFrontageMobile] even though both are storefront photography —
  /// a cover identifies one store at the top of its own page, a frontage is a
  /// card in a list, and the two sizes move independently.
  static const double storeCoverMobile = 216;

  /// Added for screen 2b: product grid media is "122 h r14" on mobile. The
  /// tile's *total* height is deliberately not a token — it depends on how
  /// tall the name and price render at the active locale and text scale.
  static const double productMediaMobile = 122;

  /// Added for screen 1d: the product detail's lead image is "Media full-bleed
  /// 330 h". Deliberately not folded into [productMediaMobile] (122) — that is
  /// a grid tile's thumbnail and this is a page's lead, and a screen that
  /// confused the two would be off by 208.
  static const double productDetailMedia = 330;

  /// Added for screen 4a: the desktop product hero is "508 h r20". The same
  /// number as [heroFrontageWebMax] and deliberately not that one — that is a
  /// storefront frontage on the ranked board, this is a product photograph on
  /// its own page, and the two move independently.
  static const double productDetailMediaWeb = 508;

  /// Added for screen 1d: the circular buttons floating on that media are
  /// "overlay buttons 36 circle". Larger than [iconButton34], which sits on a
  /// page: a control over photography has no surface behind it to help a
  /// reader find it.
  static const double overlayButton36 = 36;

  /// Added for screen 4a: on the desktop hero the same buttons are "38
  /// circle" — a step up with the larger photograph. Not [minTarget] (which
  /// was 38 until 2026-11-30): [minTarget] is a floor for any control, this
  /// is the painted size of a control floating on photography.
  static const double overlayButton38 = 38;
  /// Added for screen 1c: search results are "media 132 h" — the next step up
  /// the spec's own product-media scale (122 · 132 · 168 · 186, page 2). A
  /// search result is browsed colder than a store's own grid, so it gets the
  /// larger photograph.
  static const double productMedia132 = 132;

  /// Added for screen 3b: the desktop search grid is "media 186 h" — the top
  /// of the spec's own product-media scale (122 · 132 · 168 · 186, page 2).
  /// A 4-up desktop column is about 258 wide against 197 on mobile, so the
  /// photograph grows with the column rather than floating in it.
  static const double productMedia186 = 186;

  /// Added for screen 4b: the desktop store catalogue is "media 168 h r16" —
  /// the third step of the spec's product-media scale (122 · 132 · 168 · 186,
  /// page 2). A store's own grid sits beside a 352 card, so its columns are
  /// narrower than 3b's search grid and the photograph is one step smaller.
  static const double productMedia168 = 168;

  /// Added for screen 4b: the desktop store profile's cover is "228 h". The
  /// web counterpart of [storeCoverMobile]; the two move independently.
  static const double storeCoverWeb = 228;

  // ── Controls ──────────────────────────────────────────────────────────────

  /// Minimum interactive target: 44 (CTO, 2026-11-30, the redesign's floor;
  /// it was 38). The spec reserves 48–52 for primary actions. Prefer
  /// [primaryButtonMin] for anything a user must hit reliably.
  static const double minTarget = 44;

  static const double primaryButtonMin = 48;
  static const double primaryButtonMax = 52;
  static const double secondaryButtonMin = 40;
  static const double secondaryButtonMax = 48;

  static const double searchFieldMobile = 42;
  static const double searchFieldWeb = 38;
  static const double searchFieldWebMaxWidth = 440;

  /// The narrowest a web search field may be drawn before it should collapse
  /// to a glyph button. Added for the web shell's top bar
  /// (`lib/Widgets/tab.dart`), where the field shares one 64px row with the
  /// wordmark, three destinations and the trailing controls.
  ///
  /// The spec gives the field's maximum (440) and never its floor, but a field
  /// stops being an invitation once its hint is ellipsed to two words: the
  /// hint runs about 150 at 13/400, and with a 17px glyph and 10+10 padding
  /// that lands at 200. Below this the control is drawn as an icon instead —
  /// still the same destination, just no longer pretending to be a field.
  /// Screen-agnostic: any web search field competing with other chrome for a
  /// row should collapse here rather than inventing its own floor.
  static const double searchFieldWebMin = 200;

  /// Added for screen 1e: the search bar floating over the map is "46 h r14".
  /// Taller than [searchFieldMobile] (42) because it sits on photography
  /// rather than on a page — a control with no surface behind it needs more
  /// body to read as a control. Deliberately not [textInputMax], which is the
  /// same number in a different role: that one is a form field in a column,
  /// and the two move independently.
  static const double searchFieldFloating = 46;

  /// Added for screen 4e: "List rail 452 w · map fills remainder". The list
  /// beside a full-bleed map on web. Wider than [webSideColumnMax] because it
  /// is not commentary beside a spine — it *is* the page's list, carrying a
  /// 56px thumbnail, a name with its rank plate, and a score column per row.
  /// Screen-agnostic: any web list-plus-map composition should use it.
  static const double webMapListRail = 452;

  /// Added for screen 4e: "Floating card 330 w pad 16 r18" — the card that
  /// floats over a map for the selected pin. A maximum; a map narrower than
  /// 330 plus its two insets hands the card less.
  static const double mapFloatingCardWidth = 330;

  /// Added for screen 4e: "Map controls 40 r11, stacked gap 8". Zoom and
  /// location buttons over a map. 40 is the same number as
  /// [secondaryButtonMin] in a different role — that one is a labelled
  /// button in a row, this is a square glyph control floating on tiles.
  static const double mapControlSize = 40;
  static const double mapControlGap = 8;

  static const double textInputMin = 44;
  static const double textInputMax = 46;
  static const double textareaHeight = 104;

  /// The painted edge of a QR symbol that a phone camera has to resolve from
  /// across a table.
  ///
  /// Added for the POS table editor, where it was a bare `200.0`. It is a
  /// *maximum* as well as a target: a symbol drawn wider than its column
  /// overflows, and one drawn much smaller stops scanning — a table link
  /// carries a store id, a table id and a token, which puts it around version
  /// 7 (45×45 modules), so 200 leaves each module about 4.4px before the quiet
  /// zone. Clamp it to the available width rather than shrinking the number.
  ///
  /// Screen-agnostic: any screen that prints a scannable code should use it.
  /// Note the plate behind a QR symbol stays white in **both** themes — the
  /// code is read by a camera, not by a reader, and inverting it stops scans
  /// on many devices. Caption it in [navy], not in `onSurface`.
  static const double qrSymbolSize = 200;

  /// Added for the merchant content forms: the narrowest column that will hold
  /// two form fields side by side.
  ///
  /// Below it each half of a price-and-stock pair is about 110px of text
  /// measure — 320 less a 2×18 page inset is 284, less a 16 gap is 134 each,
  /// less 2×12 of field padding — and a floating "Units in stock" label in
  /// Arabic at a raised text scale does not fit 110px on one line. At 336 each
  /// half is 160 painted and 136 of measure, which it does.
  ///
  /// Screen-agnostic: any pair of fields that shares a row should stack below
  /// it rather than inventing its own threshold. It is a *layout* floor and
  /// deliberately not a breakpoint — it is compared against the column's own
  /// width, not the window's.
  static const double formFieldPairFloor = 336;

  static const double filterChipHeight = 29;
  static const double bottomNavIcon = 21;

  /// Added for the onboarding profile step: a multi-select chip's padding,
  /// "7/12 r999". At 1× a 12.5px label lands the painted height on
  /// [filterChipHeight] (29), so the two read as the same family — but this one
  /// carries a *minimum* of [minTarget] rather than that fixed 29, because it is
  /// a form control the reader must hit and not a decorative filter, and because
  /// a label that wraps at a raised text scale has to be allowed to grow the
  /// chip. Named rather than borrowed from [statusPillPadV] / [statusPillPadH]
  /// (6/11), which is a word printed on a card and moves independently.
  /// Screen-agnostic: any chip a reader selects should use it.
  static const double selectChipPadV = 7;
  static const double selectChipPadH = 12;

  /// Added for screen 1d: "CTA dock: primary 50 h r13 · secondary 118×50".
  /// 50 sits inside the [primaryButtonMin]–[primaryButtonMax] band; both
  /// actions in a dock share it, so the row reads as one bar rather than as
  /// two buttons that happen to be adjacent.
  static const double dockedActionHeight = 50;

  /// Added for screen 1d: the secondary action in a CTA dock is a fixed 118
  /// wide and the primary takes what is left. A dock's two actions are not
  /// equals, so they are not equal columns.
  static const double dockedSecondaryWidth = 118;

  /// Added for screen 4a: the desktop sibling of [dockedSecondaryWidth] —
  /// "Add to cart flex 52 h r13 · Checkout 150×52". The same unequal pair,
  /// wider because the buy column is 412 rather than a 424 frame's dock, and
  /// the height is [primaryButtonMax].
  static const double webSecondaryActionWidth = 150;
  /// Segmented control (spec page 3): "34 h buttons in 3px tray, r8 in r11".
  /// The tray's radius is [r11] and each button's is [r8]; the 3px inset
  /// between them is what makes the selected button read as sitting *in* the
  /// tray rather than replacing it.
  static const double segmentedButtonHeight = 34;
  static const double segmentedTrayPad = 3;

  /// Added for screen 3b: the filter rail's own controls — "Range track 4 h ·
  /// handles 14 · checkbox 17 r5 · radio 17". The track height is [bar4] by
  /// another name and is not re-declared; the handle and the box are.
  ///
  /// Both boxes are well under [minTarget]. They are the *painted* size — the
  /// row around them supplies the target, the same arrangement
  /// [iconButton30] documents for the add-to-cart control.
  static const double rangeHandle14 = 14;
  static const double checkbox17 = 17;

  /// Added for screen 2b: "tab underline 3px". A section switcher marks its
  /// selection with a rule this thick under the label, not with a filled pill
  /// — that treatment belongs to the feed's filter chips.
  static const double tabUnderline = 3;

  /// Score and progress bars (spec page 3). The radius is always half the
  /// height, so a bar reads as a lozenge rather than a rectangle.
  static const double bar4 = 4;
  static const double bar5 = 5;
  static const double bar6 = 6;
  static const double bar10 = 10;
  static const double bar11 = 11;

  /// Added for screen 1e: the rank badge painted onto a map pin. The leader's
  /// pin is larger and filled ("leader 6×10 r10"), everyone else's is smaller
  /// and outlined ("others 5×9 r9") — that size step is what makes the
  /// strongest nearby store findable without reading the list, so it is a
  /// measurement and not a decoration. Radii come from [r10] and [r9].
  static const double rankPinLeaderPadV = 6;
  static const double rankPinLeaderPadH = 10;
  static const double rankPinPadV = 5;
  static const double rankPinPadH = 9;

  /// Added for screen 2f: the status pill on an order card is "6×11 r999".
  /// Deliberately not folded into the rank-pin padding above (5×9 / 6×10):
  /// that badge is painted onto a map pin over photography, this one is a
  /// word on a card, and the two move independently.
  static const double statusPillPadV = 6;
  static const double statusPillPadH = 11;

  /// Added for screen 2f: the order card's progress track is "timeline dots
  /// 9px · connector 2 h". The connector is the thinnest rule in the system —
  /// thinner than [hairlineWidth] would look wrong beside a 9px dot, and
  /// thicker would read as a [bar4] score bar, which means something else.
  static const double timelineDot = 9;
  static const double timelineConnector = 2;

  /// Added for screen 4f: the desktop order card's track is "dots 10". One
  /// step up from [timelineDot] because the track there spans a 380 block
  /// beside the items rather than a 424 phone card's full width, and a 9px
  /// dot reads as a bullet at that spacing. Same [timelineConnector].
  static const double timelineDotDesktop = 10;
  /// Added for screen 2d: the rating strip that summarises step 1 while you
  /// type on step 2 is "pad 11/13 r12". Named rather than borrowed from
  /// [listRowPadMin] / [listRowPadSheet] — those are list rows, and a strip
  /// that carries one control is not a row in a list. Same reasoning as the
  /// [rankPinLeaderPadV] pair.
  static const double reviewRatingStripPadV = 11;
  static const double reviewRatingStripPadH = 13;

  /// Added for screen 2d: the sheet footer is "Back 104×48 · Next flex 48 h".
  /// Back is a fixed 104 and Next takes what is left, so the two actions are
  /// visibly unequal — the same arrangement [dockedSecondaryWidth] gives the
  /// CTA dock on 1d, at the narrower width a two-word label needs.
  static const double sheetBackWidth = 104;

  /// Added for screen 2i: the onboarding step rail is "100×5". Width is fixed
  /// rather than fluid — it is a step counter, not a loading bar, and a rail
  /// that spans the page reads as progress through a download.
  static const double onboardingRailWidth = 100;

  /// Added for screen 4h: the same rail on desktop is "120×5". Still fixed,
  /// for the reason above; it grows with the type around it, not with the
  /// window.
  static const double onboardingRailWidthWeb = 120;

  /// List row vertical padding, on top of a 1px rule (spec page 3).
  static const double listRowPadMin = 11;
  static const double listRowPadMax = 14;

  /// Added for screen 1e: the map sheet's rows are "13 pad". It sits inside
  /// the [listRowPadMin]–[listRowPadMax] band rather than at either end — a
  /// row carrying a 52px thumbnail needs more air than the 44px ladder row at
  /// 11, and the sheet has less height to spend than a page at 14.
  ///
  /// Screen 3a's desktop ladder is also "13 pad" and reuses this rather than
  /// declaring a second 13: its 48px thumbnail is the same case the name
  /// describes — a row whose leading box is larger than the 44 that [listRowPadMin]
  /// was measured against. A screen wanting a *third* 13 should reuse this too.
  static const double listRowPadSheet = 13;

  /// Logo and thumbnail tiles (spec page 3), radius from the r11–r20 scale.
  static const double logoTile42 = 42;
  static const double logoTile46 = 46;
  static const double logoTile50 = 50;

  /// Added for screen 1e: the map sheet's row thumbnail is "52 r14".
  static const double logoTile52 = 52;

  /// Added for screen 2f: an order card's thumbnail is "thumb 56 r13". It is
  /// deliberately not [logoTile58] — that one is a *store* mark and this is a
  /// photograph of the thing that was bought, and the order card's 56 sits
  /// against a 14/16 header pad that a 58 would push out of rhythm.
  static const double logoTile56 = 56;

  /// Added for screen 4f: a desktop order card's per-item thumbnail is
  /// "thumb 54 r13". Not [logoTile56]: on desktop the card lists every item
  /// with its own photograph, so the tile is one line of a list rather than
  /// the card's single image, and it moves independently of 2f's.
  static const double logoTile54 = 54;

  /// Added for screen 3a: the desktop ladder's thumbnail is "48 r12". Same
  /// number as [avatar48] and deliberately not that one — an avatar is a
  /// circular portrait of a person, this is a rounded tile carrying a shop's
  /// frontage, and the two move independently.
  static const double logoTile48 = 48;

  static const double logoTile58 = 58;
  static const double logoTile76 = 76;

  /// Added for screen 3a: "name col 220" in the desktop ladder. It is a cap,
  /// not a fixed width — the column shrinks below it on a narrow board and
  /// simply stops growing past it on a wide one, which is what keeps the
  /// score and the delta in the same place down the whole ladder.
  static const double webLadderNameColumn = 220;

  /// Added for screen 3a: "stat tiles pad 11 r12". Named rather than borrowed
  /// from [reviewRatingStripPadV], which is the same number in a different
  /// role — that one is a strip carrying a control, this is a tile carrying a
  /// numeral and its label.
  static const double statTilePad = 11;

  // ── Type ──────────────────────────────────────────────────────────────────
  // MyAgora redesign (2026-11-22): Readex Pro for headings and numbers, IBM
  // Plex Sans Arabic for everything else (the app theme's family, both
  // locales). Both faces carry Latin and Arabic. Readex Pro ships 400-700, so
  // the spec's w900 resolves to its Bold cut.
  static const String headingFamily = 'Readex Pro';
  static const String bodyFamily = 'IBM Plex Sans Arabic';

  // Families are resolved by the app theme; these carry size/weight/height
  // only, so they inherit Roboto for Latin and Alexandria for Arabic.

  /// Display, weight 900.
  static const TextStyle displayWeb40 =
      TextStyle(fontFamily: headingFamily, fontSize: 40, fontWeight: FontWeight.w900, height: 1.05);
  static const TextStyle displayWeb34 =
      TextStyle(fontFamily: headingFamily, fontSize: 34, fontWeight: FontWeight.w900, height: 1.08);

  /// Added for screen 4a: the desktop product title is "28/900". [title28] is
  /// the same size at weight 700 — both exist in the spec and they are not
  /// interchangeable.
  static const TextStyle displayWeb28 =
      TextStyle(fontFamily: headingFamily, fontSize: 28, fontWeight: FontWeight.w900, height: 1.12);
  static const TextStyle displayMobile30 =
      TextStyle(fontFamily: headingFamily, fontSize: 30, fontWeight: FontWeight.w900, height: 1.1);
  static const TextStyle displayMobile27 =
      TextStyle(fontFamily: headingFamily, fontSize: 27, fontWeight: FontWeight.w900, height: 1.1);

  /// Added for screen 2a: the mobile page title is "22/900". [title22] is the
  /// same size at weight 700 — both exist in the spec and they are not
  /// interchangeable.
  static const TextStyle displayMobile22 =
      TextStyle(fontFamily: headingFamily, fontSize: 22, fontWeight: FontWeight.w900, height: 1.15);

  /// Added for screen 2d: the sheet's question is "24/900". A question asked
  /// of the reader sits one step above a page title ([displayMobile22]) —
  /// the sheet has no app bar, so this line is the whole heading.
  static const TextStyle displayMobile24 =
      TextStyle(fontFamily: headingFamily, fontSize: 24, fontWeight: FontWeight.w900, height: 1.15);

  /// Numerals, weight 900. Used for rank plates and scores.
  static const TextStyle numeral96 =
      TextStyle(fontFamily: headingFamily, fontSize: 96, fontWeight: FontWeight.w900, height: 0.9);

  /// Added for screen 3a: the desktop hero's rank plate is "86/900". The
  /// mobile plate is [numeral96] against a 172-tall frontage; on desktop the
  /// frontage is 216 tall but only 300 wide, so the plate steps down to stay
  /// a number painted on a building rather than one covering it.
  static const TextStyle numeral86 =
      TextStyle(fontFamily: headingFamily, fontSize: 86, fontWeight: FontWeight.w900, height: 0.9);
  static const TextStyle numeral52 =
      TextStyle(fontFamily: headingFamily, fontSize: 52, fontWeight: FontWeight.w900, height: 0.95);
  static const TextStyle numeral44 =
      TextStyle(fontFamily: headingFamily, fontSize: 44, fontWeight: FontWeight.w900, height: 0.95);

  /// Added for screen 4a: the desktop product price is "34/900". Same size as
  /// [displayWeb34] and not interchangeable with it — that is a page title and
  /// sets its leading for a line of prose; a price plate sits at height 1.
  static const TextStyle numeral34 =
      TextStyle(fontFamily: headingFamily, fontSize: 34, fontWeight: FontWeight.w900, height: 1);
  static const TextStyle numeral30 =
      TextStyle(fontFamily: headingFamily, fontSize: 30, fontWeight: FontWeight.w900, height: 1);
  static const TextStyle numeral24 =
      TextStyle(fontFamily: headingFamily, fontSize: 24, fontWeight: FontWeight.w900, height: 1);

  /// Added for screen 4c: the desktop order total is "26/900" — one step
  /// above the mobile total's [numeral22], in a 400 summary column rather
  /// than a 424 bar.
  static const TextStyle numeral26 =
      TextStyle(fontFamily: headingFamily, fontSize: 26, fontWeight: FontWeight.w900, height: 1);

  /// Added for screen 2b: the store profile's stat tiles are "numerals 22/900".
  /// Same size as [displayMobile22] and not interchangeable with it — that one
  /// is a page title and sets its leading for a line of prose.
  static const TextStyle numeral22 =
      TextStyle(fontFamily: headingFamily, fontSize: 22, fontWeight: FontWeight.w900, height: 1);
  static const TextStyle numeral19 =
      TextStyle(fontFamily: headingFamily, fontSize: 19, fontWeight: FontWeight.w900, height: 1);
  static const TextStyle numeral17 =
      TextStyle(fontFamily: headingFamily, fontSize: 17, fontWeight: FontWeight.w900, height: 1);

  /// Titles, weight 700.
  static const TextStyle title28 =
      TextStyle(fontFamily: headingFamily, fontSize: 28, fontWeight: FontWeight.w700, height: 1.15);
  static const TextStyle title22 =
      TextStyle(fontFamily: headingFamily, fontSize: 22, fontWeight: FontWeight.w700, height: 1.2);
  static const TextStyle title20 =
      TextStyle(fontFamily: headingFamily, fontSize: 20, fontWeight: FontWeight.w700, height: 1.2);
  static const TextStyle title17 =
      TextStyle(fontFamily: headingFamily, fontSize: 17, fontWeight: FontWeight.w700, height: 1.25);
  static const TextStyle title15 =
      TextStyle(fontFamily: headingFamily, fontSize: 15, fontWeight: FontWeight.w700, height: 1.3);
  static const TextStyle title14 =
      TextStyle(fontFamily: headingFamily, fontSize: 14, fontWeight: FontWeight.w700, height: 1.3);

  /// Added for the web top bar: the spec's control table gives it by name —
  /// "Top bar (web) 64 h · nav 13.5/700 · underline 3" (page 3). [body135] is
  /// the same size at weight 400 and the two are not interchangeable: that one
  /// is a sentence, this is a destination. Screen-agnostic — any persistent
  /// navigation row that wants a weight between [title14] and [label13] should
  /// use it rather than declaring a second 13.5.
  static const TextStyle title135 =
      TextStyle(fontFamily: headingFamily, fontSize: 13.5, fontWeight: FontWeight.w700, height: 1.3);

  /// Body, weight 400, line height 1.5–1.7.
  static const TextStyle body145 =
      TextStyle(fontSize: 14.5, fontWeight: FontWeight.w400, height: 1.55);
  static const TextStyle body135 =
      TextStyle(fontSize: 13.5, fontWeight: FontWeight.w400, height: 1.55);
  static const TextStyle body13 =
      TextStyle(fontSize: 13, fontWeight: FontWeight.w400, height: 1.6);
  static const TextStyle body125 =
      TextStyle(fontSize: 12.5, fontWeight: FontWeight.w400, height: 1.6);

  /// Labels, weight 600.
  static const TextStyle label13 =
      TextStyle(fontSize: 13, fontWeight: FontWeight.w600);
  static const TextStyle label125 =
      TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600);
  static const TextStyle label12 =
      TextStyle(fontSize: 12, fontWeight: FontWeight.w600);
  static const TextStyle label115 =
      TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600);

  /// Added for screen 1d: the stock line under the price is "11/600".
  /// [eyebrow11] is the same size at weight 700 with caps tracking; a label
  /// and an eyebrow are not interchangeable.
  static const TextStyle label11 =
      TextStyle(fontSize: 11, fontWeight: FontWeight.w600);

  /// Added for screen 2f: the timeline stage labels are "10.5/500".
  ///
  /// The exception to "labels are weight 600" above, and named for its role
  /// rather than its size so the exception cannot spread by accident: these
  /// three words sit under three dots and have to read as a scale, not as
  /// three labels competing with the status pill directly above them.
  static const TextStyle timelineLabel105 =
      TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, height: 1.3);

  /// Added for screen 2f: the status pill's word is "11.5/700".
  ///
  /// Not interchangeable with [label115], which is the same size at weight
  /// 600: that one is a label on a surface, this one is the single loudest
  /// word on the card and the reason the card can be read at a glance.
  static const TextStyle title115 =
      TextStyle(fontFamily: headingFamily, fontSize: 11.5, fontWeight: FontWeight.w700, height: 1.2);

  /// Added for screen 2i: the footnote under a primary action is "11.5/400
  /// centred". [label115] is the same size at weight 600 — a label, not a
  /// sentence — and the two are not interchangeable.
  static const TextStyle footnote115 =
      TextStyle(fontSize: 11.5, fontWeight: FontWeight.w400, height: 1.5);

  /// Eyebrows: caps, weight 700, letter-spacing .1–.16em.
  static const TextStyle eyebrow11 =
      TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.1);
  static const TextStyle eyebrow10 =
      TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.2);
  static const TextStyle eyebrow95 =
      TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, letterSpacing: 1.4);

  /// Arabic keeps the Latin size (CTO, 2026-11-30: the −2px rule dated from
  /// Alexandria; with IBM Plex Sans Arabic it put Arabic body text below the
  /// redesign's 16/14 floor). It keeps the 1.45 leading. Apply to any style
  /// when the active locale is Arabic. Letter-spacing is also cleared, not
  /// just reduced.
  ///
  /// Arabic is a cursive script: its letters join. Positive tracking pulls
  /// those joins apart, so a word set with the eyebrow styles' 1.1–1.4
  /// tracking renders as a row of disconnected letterforms rather than a
  /// word. The Latin tracking is a Latin-only refinement and has no Arabic
  /// equivalent, so it is dropped rather than scaled.
  ///
  /// This lives here, in the one funnel every localized style passes through,
  /// because the alternative is remembering it at ~26 screens' worth of call
  /// sites. Found by the design/orders-list child, which noticed every caps
  /// eyebrow in the shipped redesign was already rendering this way.
  static TextStyle arabic(TextStyle base) => base.copyWith(
        height: 1.45,
        letterSpacing: 0,
      );

  /// True when the active locale is Arabic, which is what selects the
  /// Alexandria / −2px treatment. Prefer this over reading `Directionality`:
  /// writing direction and typeface are separate concerns, and a screen can
  /// be mirrored without being Arabic.
  static bool isArabic(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'ar';

  /// [base] in Latin, [arabic] of it when the locale is Arabic. This is the
  /// call a screen should make; [arabic] is the raw transform behind it.
  static TextStyle localized(BuildContext context, TextStyle base) =>
      isArabic(context) ? arabic(base) : base;

  /// Numerals stay Western digits in Roboto 900 even in Arabic — the spec's
  /// 1f page and the existing `DiscoveryProductCard` price treatment both do
  /// this. Wrap any rank plate, score or price style in it.
  static TextStyle numerals(TextStyle base) =>
      base.copyWith(fontFamily: headingFamily);

  /// True when the layout should use the web composition.
  static bool isWeb(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= webBreakpoint;
}
