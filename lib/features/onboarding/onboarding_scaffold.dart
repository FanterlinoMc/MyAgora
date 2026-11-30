// DIRECTION CONTRACT — the shared onboarding frame (no spec screen of its own;
// it is 2i/4h's composition lifted out so four screens read as one flow)
//
// THESIS: Onboarding is four screens — sign in, choose a side, set up a store,
//   set up a shopper — and every one of them asks the reader for something
//   before they have seen the product. They therefore share one frame: on
//   desktop the half of the window a phone does not have argues for the
//   product while the form beside it asks its question; on mobile the form is
//   the whole page, as 2i draws it. Only the question changes between screens.
// REDESIGN (2026-11-30, `docs/design/redesign/BRIEF.md` Part 1 and 1d): the
//   dark `onboardingCanvas` / `onboardingPanel` signage is retired. The frame
//   is the paper page (`surface`), cards are white (`surfaceContainerLow`) with
//   a 1px `outlineVariant` edge, the desktop value panel is the mint brand
//   surface (`secondaryContainer`), text is ink (`onSurface`,
//   `onSurfaceVariant`), and plum (`primary`) is kept for the one primary
//   action per screen, links and the selected state. Flat colour, no
//   gradients, no shadows.
// OWN-WORLD: first run keeps MyAgora's own colours. [OnboardingBrandTheme]
//   swaps the shopper's chosen palette (Settings → Colour theme,
//   `app_palettes.dart`) for `AgoraTokens.lightScheme` / `darkScheme`, picked
//   by the brightness the app is in, so light and dark both work and a custom
//   palette never reaches the welcome and sign-in screens. Everything in this
//   file reads `Theme.of(context).colorScheme` below that wrapper.
// HONESTY: The value panel is public copy and MARKETING_BRIEF.md §8 governs
//   it. It reuses 4h's *existing* keys verbatim — `roleValueHeadline`,
//   `roleValueBody`, `roleValueReviewsLabel`, `roleValueRtlLabel` — rather
//   than minting a second headline, so there is one public claim about this
//   product and not two that can drift apart. §8 bans any merchant count, so
//   no store count is drawn; in its place is the review count at which the
//   shipped confidence term stops discounting a rating, computed from
//   [RealtimeRankingService] rather than typed. Role selection draws the same
//   panel ([OnboardingValuePanel]), so there is one copy of it in the code too.
//
// WIDTHS THIS WAS BUILT AGAINST (identical to 4h, because it *is* 4h)
//   Branching is on LayoutBuilder constraints, never MediaQuery: an embedded
//   host (the You tab renders sign-in inside the shell) can hand this frame a
//   narrow box inside a 1440 window, and the panel must not appear there.
//   1440: panel 520 (content 424), form side 920 → column capped at 460 and
//     centred.
//   1272: form side 752 → column 460, same as 1440.
//   1024: form side 504 → column 376.
//   1008: column 360 — [AgoraTokens.onboardingSplitFloor], the narrowest
//     split. Below it the panel becomes a band over the form.
//   900–1007: band over form, panel content still 424, form column 460.
//   899 and below: the 2i mobile composition on the same page.
//   424: page inset 22 each side → 380 of content.
//   320: 276 of content. The head row's rail sits in an [Expanded] so it
//     clamps instead of overflowing when a raised text scale grows the
//     language switch beside it.
//   Height: the body scrolls and [footer] is pinned, so Arabic at a raised
//   text scale runs longer rather than putting the action out of reach.

import '../../config/app_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../providers/language_provider.dart';
import '../../ui/reviews/realtime_ranking_service.dart';

/// Spec 4h: "Value panel 520 w · pad 44/48". The width is
/// [AgoraTokens.onboardingPanelWidth]; the pads belong to the panel alone.
const double _panelPadV = 44;
const double _panelPadH = 48;

/// The panel's content width: 520 − 2×48.
const double _panelContent = AgoraTokens.onboardingPanelWidth - _panelPadH * 2;

/// The panel body's measure, about 60 characters at 16px.
const double _panelBodyMeasure = 400;

/// Each of the two facts at the panel's foot. Two of them plus the 26 gap fit
/// the 424 content side by side; the [Wrap] stacks them if they ever cannot.
const double _panelFactWidth = 190;

/// The redesign's minimum tap target (BRIEF Part 1: "at least 44x44px").
/// `AgoraTokens.minTarget` is 38 and belongs to the lead's token file, so the
/// onboarding controls carry their own floor.
const double kOnboardingTapTarget = AgoraTokens.minTarget;

/// The language switch's tray padding. Each option is a full 44 target.
const double _languageTrayPad = 2;

/// The fewest reviews at which the shipped formula counts a rating at full
/// strength, i.e. its confidence term reaches 1. It is 9 today, because
/// log₁₀(9 + 1) = 1. Derived from [RealtimeRankingService] rather than typed,
/// so the value panel's public claim follows the formula if the formula
/// changes. Null means the term never saturates, and the fact is not drawn.
final int? _reviewsToFullStrength = () {
  for (var n = 1; n <= 1000; n++) {
    final terms = RealtimeRankingService.calculateExplainability(
      averageRating: 5,
      reviewCount: n,
      helpfulCount: 0,
      reviewsLast30Days: 0,
    );
    if ((terms['confidence'] as double) >= 1.0) return n;
  }
  return null;
}();

/// The type sizes the redesign sets for reading (BRIEF Part 1, "Readability
/// rules"): body 16, secondary 14, never lighter than regular. Pass them
/// through `ref.localizedStyle` like every other style, so Arabic takes the
/// app-wide treatment (`AgoraTokens.arabic`).
abstract final class OnboardingType {
  /// Sentences: subtitles, card bodies, notices.
  static const TextStyle body =
      TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.55);

  /// Footnotes and supporting lines.
  static const TextStyle secondary =
      TextStyle(fontSize: 14, fontWeight: FontWeight.w400, height: 1.5);

  /// Short labels: the step caption, list items, link text.
  static const TextStyle label =
      TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.4);
}

/// MyAgora's own colour scheme for the brightness [base] is in.
///
/// `ThemeData.copyWith(colorScheme:)` does not re-derive what `main.dart`
/// baked from the shopper's palette, so the page colour and the default text
/// colours are set here too. Buttons and fields on these screens set their
/// colours explicitly from the scheme for the same reason.
ThemeData onboardingBrandTheme(ThemeData base, {Brightness? brightness}) {
  final Brightness resolved = brightness ?? base.brightness;
  final ColorScheme scheme = resolved == Brightness.dark
      ? AgoraTokens.darkScheme
      : AgoraTokens.lightScheme;
  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    canvasColor: scheme.surface,
    textTheme: base.textTheme.apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    ),
  );
}

/// Draws [child] in MyAgora's colours whatever palette the shopper chose
/// (commit dcd7d875: "Welcome and sign-in keep the MyAgora colours").
/// [brightness] pins light or dark; null follows the app.
class OnboardingBrandTheme extends StatelessWidget {
  const OnboardingBrandTheme({
    super.key,
    required this.child,
    this.brightness,
  });

  final Widget child;
  final Brightness? brightness;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: onboardingBrandTheme(Theme.of(context), brightness: brightness),
      child: child,
    );
  }
}

/// The plum primary action, 52 tall and full width of its box. One per
/// screen. [child] is the label (or a spinner while busy).
ButtonStyle onboardingPrimaryButtonStyle(ColorScheme scheme) {
  return ElevatedButton.styleFrom(
    backgroundColor: scheme.primary,
    foregroundColor: scheme.onPrimary,
    disabledBackgroundColor: scheme.surfaceContainer,
    disabledForegroundColor: scheme.onSurfaceVariant,
    elevation: 0,
    shadowColor: Colors.transparent,
    padding: const EdgeInsets.symmetric(horizontal: AgoraTokens.s22),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AgoraTokens.r12),
    ),
  ).copyWith(
    // Disabled keeps a hairline edge (`.ma-btn:disabled`), so a Continue that
    // waits for a choice still reads as a button on the white footer bar.
    side: WidgetStateProperty.resolveWith<BorderSide?>(
      (Set<WidgetState> states) => states.contains(WidgetState.disabled)
          ? BorderSide(
              color: scheme.outlineVariant,
              width: AgoraTokens.hairlineWidth,
            )
          : null,
    ),
  );
}

/// The frame every onboarding screen is drawn in.
///
/// Above [AgoraTokens.webBreakpoint] it is spec 4h: the mint value panel
/// beside a capped form column. Below it, spec 2i: the form column alone on
/// the paper page. In Arabic the panel and the form swap sides, because the
/// [Row] that holds them is laid out start-to-end and nothing in it is
/// positioned absolutely.
///
/// It does **not** carry `PopScope`. Pop semantics differ per screen — sign-in
/// must refuse a pop while OAuth is in flight, a setup form must not lose a
/// half-typed profile — so each screen wraps its own.
class OnboardingScaffold extends ConsumerWidget {
  const OnboardingScaffold({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.stepLabel,
    this.stepProgress,
    this.footer,
    this.onBack,
  });

  /// The headline on the form side. 30 on mobile, 34 on desktop, Readex Pro;
  /// Arabic takes the −2px step and no negative tracking.
  final String title;

  /// The body: a form, or a screen's actions.
  final Widget child;

  /// One supporting line under [title], or null.
  final String? subtitle;

  /// The rail's caption, e.g. "Step 1 of 2". Null, together with
  /// [stepProgress], draws no rail.
  final String? stepLabel;

  /// How far along onboarding this screen sits, 0–1, for the 100×5 rail on
  /// mobile and the 120×5 rail on desktop. Null draws the caption without a
  /// bar; null for both draws no rail at all.
  final double? stepProgress;

  /// The pinned action area at the foot of the form side. It sits outside the
  /// scroll view, so a long Arabic form cannot push the primary action out of
  /// reach, and above the keyboard, because the scaffold resizes.
  final Widget? footer;

  /// Shows a back affordance at the head of the form side when non-null.
  final VoidCallback? onBack;

  bool get _hasRail => stepLabel != null || stepProgress != null;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The brand theme goes on first, and everything below reads it through
    // the Builder's context, never this one (which still holds the palette).
    return OnboardingBrandTheme(
      child: Builder(
        builder: (BuildContext themed) {
          final ColorScheme scheme = Theme.of(themed).colorScheme;
          // Constraints, not MediaQuery: see the header. An embedded host can
          // give this frame a 424 box inside a 1440 window, and it must then
          // be 2i.
          return LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) =>
                constraints.maxWidth >= AgoraTokens.webBreakpoint
                    ? _buildDesktop(ref, scheme)
                    : _buildMobile(ref, scheme),
          );
        },
      ),
    );
  }

  // ── Spec 2i — mobile ──────────────────────────────────────────────────────

  Widget _buildMobile(WidgetRef ref, ColorScheme scheme) {
    // Negative tracking is a Latin device — Arabic is a connected script and
    // pulling its letters together damages the joins — so Arabic takes the
    // −2px size step alone.
    final TextStyle headlineStyle = ref.isArabic
        ? AgoraTokens.arabic(AgoraTokens.displayMobile30)
        : AgoraTokens.displayMobile30.copyWith(letterSpacing: -1.2);

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // The body scrolls; the action does not. At 424×764 most of these
            // screens fit, but Arabic wraps longer and a short viewport must
            // never put the footer out of reach.
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AgoraTokens.s22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // The head row is drawn on every mobile onboarding screen,
                    // rail or not, because it carries the EN/ع switch
                    // (founder decision 5, 2026-09-13). A phone starts in its
                    // system language, and many Arabic readers in Egypt keep
                    // their phone in English. It shows on all four screens,
                    // the auth callback included: its failure branch asks the
                    // reader to act. With no rail and no back, the Expanded is
                    // empty and the switch sits alone at the trailing edge.
                    _HeadRow(
                      onBack: onBack,
                      rail: _hasRail
                          ? OnboardingStepRail(
                              label: stepLabel,
                              progress: stepProgress,
                              railWidth: AgoraTokens.onboardingRailWidth,
                            )
                          : null,
                    ),
                    const SizedBox(height: AgoraTokens.s22),
                    Text(
                      title,
                      style: headlineStyle.copyWith(color: scheme.onSurface),
                    ),
                    if (subtitle != null) ...<Widget>[
                      const SizedBox(height: AgoraTokens.s10),
                      Text(
                        subtitle!,
                        style: ref
                            .localizedStyle(OnboardingType.body)
                            .copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                    const SizedBox(height: AgoraTokens.s22),
                    child,
                  ],
                ),
              ),
            ),
            if (footer != null)
              DecoratedBox(
                // The pinned action bar is the page's own bar: a white strip
                // with a hairline over it, so the scrolled form reads as
                // passing under it rather than being cut.
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLow,
                  border: Border(
                    top: BorderSide(
                      color: scheme.outlineVariant,
                      width: AgoraTokens.hairlineWidth,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AgoraTokens.s22,
                    AgoraTokens.s14,
                    AgoraTokens.s22,
                    AgoraTokens.s18,
                  ),
                  child: footer,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ── Spec 4h — desktop ─────────────────────────────────────────────────────

  Widget _buildDesktop(WidgetRef ref, ColorScheme scheme) {
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            if (constraints.maxWidth >= AgoraTokens.onboardingSplitFloor) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const SizedBox(
                    width: AgoraTokens.onboardingPanelWidth,
                    child: OnboardingValuePanel(fillHeight: true),
                  ),
                  Expanded(
                    child: Column(
                      children: <Widget>[
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              AgoraTokens.onboardingFormPadH,
                              AgoraTokens.onboardingFormPadV,
                              AgoraTokens.onboardingFormPadH,
                              AgoraTokens.s22,
                            ),
                            child: OnboardingFormColumn(
                              child: _buildDesktopForm(ref, scheme),
                            ),
                          ),
                        ),
                        if (footer != null)
                          Padding(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              AgoraTokens.onboardingFormPadH,
                              0,
                              AgoraTokens.onboardingFormPadH,
                              AgoraTokens.onboardingFormPadV,
                            ),
                            child: OnboardingFormColumn(child: footer!),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            }

            // 900–1007: too narrow to give the form a readable column beside a
            // 520 panel, so the panel becomes a band and the page scrolls.
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const OnboardingValuePanel(fillHeight: false),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AgoraTokens.onboardingFormPadH,
                      vertical: AgoraTokens.onboardingFormPadV,
                    ),
                    child: OnboardingFormColumn(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          _buildDesktopForm(ref, scheme),
                          if (footer != null) ...<Widget>[
                            const SizedBox(height: AgoraTokens.s26),
                            footer!,
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDesktopForm(WidgetRef ref, ColorScheme scheme) {
    // Same treatment as the mobile headline, one step up the display scale.
    final TextStyle headlineStyle = ref.isArabic
        ? AgoraTokens.arabic(AgoraTokens.displayWeb34)
        : AgoraTokens.displayWeb34.copyWith(letterSpacing: -1.2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _HeadRow(
          onBack: onBack,
          rail: _hasRail
              ? OnboardingStepRail(
                  label: stepLabel,
                  progress: stepProgress,
                  railWidth: AgoraTokens.onboardingRailWidthWeb,
                )
              : null,
        ),
        const SizedBox(height: AgoraTokens.s26),
        Text(
          title,
          style: headlineStyle.copyWith(color: scheme.onSurface),
        ),
        if (subtitle != null) ...<Widget>[
          const SizedBox(height: AgoraTokens.s10),
          Text(
            subtitle!,
            style: ref
                .localizedStyle(OnboardingType.body)
                .copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: AgoraTokens.s26),
        child,
      ],
    );
  }
}

/// The row above the headline: the back affordance, the step rail, and the
/// EN/ع switch (both compositions).
///
/// The rail sits in an [Expanded] rather than at its intrinsic width. That is
/// what makes the row safe at 320 with a raised text scale: the switch keeps
/// its size and the rail is handed a tight maximum, so a 100 or 120 bar clamps
/// to whatever is left instead of overflowing the row.
///
/// Mobile widths (page inset 22 each side). The switch is 2 tray pad and 1
/// border each side plus two options of max(44, 2×10 + glyph) → 94 at 1×,
/// about 112 at 1.5× and about 134 at 3× (the widest option is "EN").
///   424 → 380 content: 380 − 16 − 94 = 270 for the rail; 100 fits.
///   320 → 276 content: 276 − 16 − 94 = 166 at 1×, about 126 at 3×.
///   320 with a back button (no caller passes one today): 276 − 44 − 14 − 16
///     − 94 = 108 at 1×, about 68 at 3×, where the bar clamps rather than
///     overflowing.
class _HeadRow extends StatelessWidget {
  final VoidCallback? onBack;
  final Widget? rail;

  const _HeadRow({required this.onBack, required this.rail});

  @override
  Widget build(BuildContext context) {
    final VoidCallback? back = onBack;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        if (back != null) ...<Widget>[
          _BackButton(onBack: back),
          const SizedBox(width: AgoraTokens.s14),
        ],
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: rail ?? const SizedBox.shrink(),
          ),
        ),
        const SizedBox(width: AgoraTokens.s16),
        const OnboardingLanguageToggle(),
      ],
    );
  }
}

/// A 44px back affordance.
///
/// "Back" is leading-ward, and in Arabic that is to the right.
/// `Icons.arrow_back_rounded` declares `matchTextDirection`, so `Icon` mirrors
/// it in RTL on its own.
class _BackButton extends ConsumerWidget {
  final VoidCallback onBack;

  const _BackButton({required this.onBack});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: ref.l((l) => l.back),
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onBack,
          borderRadius: BorderRadius.circular(AgoraTokens.r12),
          child: Container(
            width: kOnboardingTapTarget,
            height: kOnboardingTapTarget,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AgoraTokens.r12),
              border: Border.all(
                color: scheme.outline,
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            child: Icon(
              Icons.arrow_back_rounded,
              size: AgoraTokens.icon20,
              color: scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

/// "Step 1 of 2" over a 100×5 rail (spec 2i), 120×5 on desktop (spec 4h).
///
/// The bar fills from the leading edge, so it runs right-to-left in Arabic
/// without a mirrored asset. Plum marks progress, as the order steps do in the
/// redesign's component sheet (`.ma-step.is-done`).
class OnboardingStepRail extends ConsumerWidget {
  final String? label;
  final double? progress;
  final double railWidth;

  const OnboardingStepRail({
    super.key,
    required this.label,
    required this.progress,
    required this.railWidth,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final String? caption = label;
    final double? value = progress;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (caption != null)
          Text(
            caption,
            style: ref
                .localizedStyle(OnboardingType.label)
                .copyWith(color: scheme.onSurfaceVariant),
          ),
        if (caption != null && value != null) const SizedBox(height: 6),
        if (value != null)
          Container(
            width: railWidth,
            height: AgoraTokens.bar5,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AgoraTokens.r3),
            ),
            child: FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: value.clamp(0.0, 1.0),
              heightFactor: 1,
              child: ColoredBox(color: scheme.primary),
            ),
          ),
      ],
    );
  }
}

/// Centres the form at [AgoraTokens.onboardingFormColumnMax] and lets it
/// shrink to the space it is given. The explicit infinite width is what makes
/// the column fill up to the cap instead of shrink-wrapping to its widest
/// line.
class OnboardingFormColumn extends StatelessWidget {
  final Widget child;

  const OnboardingFormColumn({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AgoraTokens.onboardingFormColumnMax,
        ),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}

/// The half of the window a phone does not have, on the mint brand surface:
/// the wordmark, the product's case in one line, the two sentences that make
/// it specific, and two facts.
///
/// Every string here is one of screen 4h's existing keys. The copy is a public
/// claim governed by MARKETING_BRIEF.md §8 — see the HONESTY note in the
/// header — and there is deliberately only one copy of it in the product:
/// the frame and role selection both draw this widget.
///
/// [fillHeight] is the split layout, where the panel is full height, its facts
/// sit at the foot and it scrolls on its own. Otherwise it is the band stacked
/// over the form, and it takes only the height its content needs.
class OnboardingValuePanel extends ConsumerWidget {
  final bool fillHeight;

  const OnboardingValuePanel({super.key, required this.fillHeight});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    // On the mint surface: ink and muted ink measure 13.5:1 and 5.8:1 in
    // light (tokens.css, brand-tint), plum about 8:1.
    final Color ink = scheme.onSecondaryContainer;
    final Color muted = scheme.onSurfaceVariant;

    // "Headline 40/900 (−1.8px)". The tracking is Latin only.
    final TextStyle headlineStyle = ref.isArabic
        ? AgoraTokens.arabic(AgoraTokens.displayWeb40)
        : AgoraTokens.displayWeb40.copyWith(letterSpacing: -1.8);

    // Body at the redesign's 16. Arabic keeps the leading `arabic()` sets;
    // 1.7 is Latin leading.
    final TextStyle bodyStyle = ref.isArabic
        ? AgoraTokens.arabic(OnboardingType.body)
        : OnboardingType.body.copyWith(height: 1.7);

    final Widget pitch = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // The wordmark: [AppConfig.appName], Latin in both languages (BRIEF
        // Part 1, "The wordmark stays Latin"). Not translated: it is a name.
        Text(
          AppConfig.appName,
          style: AgoraTokens.title20.copyWith(color: scheme.primary),
        ),
        const SizedBox(height: AgoraTokens.s26),
        Text(
          ref.l((l) => l.roleValueHeadline),
          style: headlineStyle.copyWith(color: ink),
        ),
        const SizedBox(height: AgoraTokens.s18),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _panelBodyMeasure),
          child: Text(
            ref.l((l) => l.roleValueBody),
            style: bodyStyle.copyWith(color: muted),
          ),
        ),
      ],
    );

    final int? reviews = _reviewsToFullStrength;
    final Widget facts = Wrap(
      spacing: AgoraTokens.s26,
      runSpacing: AgoraTokens.s18,
      children: <Widget>[
        if (reviews != null)
          _ValueFact(
            value: Text(
              '$reviews',
              style: AgoraTokens.numerals(AgoraTokens.numeral44)
                  .copyWith(color: scheme.primary),
            ),
            label: ref.l((l) => l.roleValueReviewsLabel),
          ),
        _ValueFact(
          // Always "EN / ع", in both languages, so the fact reads the same in
          // either. Readex Pro carries both scripts.
          value: Text(
            'EN / ع',
            style: AgoraTokens.numerals(AgoraTokens.numeral44)
                .copyWith(color: ink),
            textDirection: TextDirection.ltr,
          ),
          label: ref.l((l) => l.roleValueRtlLabel),
        ),
      ],
    );

    // In the split, [minHeight] is the panel's inner height and the facts are
    // pushed to its foot. The column is unbounded inside the scroll view, so
    // `spaceBetween` spends only what `minHeight` adds and never asserts. The
    // fixed 26 keeps the facts off the body when there is nothing to spend.
    Widget content(double minHeight) {
      return ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: _panelContent,
          minHeight: minHeight,
        ),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              pitch,
              const SizedBox(height: AgoraTokens.s26),
              facts,
            ],
          ),
        ),
      );
    }

    if (!fillHeight) {
      // The stacked band spans the window, so its content is centred at the
      // same 424 it has in the split rather than running 800 wide.
      return ColoredBox(
        color: scheme.secondaryContainer,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: _panelPadH,
            vertical: _panelPadV,
          ),
          child: Center(child: content(0)),
        ),
      );
    }

    return ColoredBox(
      color: scheme.secondaryContainer,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double inner = constraints.maxHeight - _panelPadV * 2;
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: _panelPadH,
              vertical: _panelPadV,
            ),
            child: content(inner > 0 ? inner : 0),
          );
        },
      ),
    );
  }
}

/// One of the panel's two facts: a figure over the sentence that says what it
/// counts.
class _ValueFact extends ConsumerWidget {
  final Widget value;
  final String label;

  const _ValueFact({required this.value, required this.label});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _panelFactWidth),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // A figure is one line. FittedBox shrinks it rather than letting a
          // raised text scale break "EN / ع" across two.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: value,
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: ref
                .localizedStyle(OnboardingType.label)
                .copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// The EN | ع switch. This is a real control: it writes the same preference as
/// the You tab's language row, and the app's locale, direction and type follow
/// it. A segmented control on the redesign's terms: a white tray with a
/// control edge (`outline`), 44px options, the chosen one on the plum tint.
class OnboardingLanguageToggle extends ConsumerWidget {
  const OnboardingLanguageToggle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Semantics(
      container: true,
      label: ref.l((l) => l.language),
      child: Container(
        padding: const EdgeInsets.all(_languageTrayPad),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AgoraTokens.r12),
          border: Border.all(
            color: scheme.outline,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _LanguageOption(code: 'en', glyph: 'EN'),
            _LanguageOption(code: 'ar', glyph: 'ع'),
          ],
        ),
      ),
    );
  }
}

class _LanguageOption extends ConsumerWidget {
  final String code;

  /// Each option names itself in its own script, so neither depends on the
  /// reader already being able to read the other. Readex Pro carries both.
  final String glyph;

  const _LanguageOption({required this.code, required this.glyph});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool isSelected = ref.watch(currentLanguageProvider) == code;

    return Semantics(
      button: true,
      selected: isSelected,
      label: LanguageProvider.languageNames[code],
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AgoraTokens.r10),
          onTap: isSelected
              ? null
              : () => ref.read(languageProviderInstance).changeLanguage(code),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            height: kOnboardingTapTarget,
            constraints:
                const BoxConstraints(minWidth: kOnboardingTapTarget),
            padding: const EdgeInsets.symmetric(horizontal: AgoraTokens.s10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? scheme.primaryContainer : Colors.transparent,
              borderRadius: BorderRadius.circular(AgoraTokens.r10),
            ),
            child: Text(
              glyph,
              maxLines: 1,
              style: TextStyle(
                fontFamily: AgoraTokens.headingFamily,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 1,
                color: isSelected
                    ? scheme.onPrimaryContainer
                    : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
