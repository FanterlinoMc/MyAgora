// DIRECTION CONTRACT — the shared onboarding frame (no spec screen of its own;
// it is 2i/4h's composition lifted out so four screens read as one flow)
//
// THESIS: Onboarding is four screens — sign in, choose a side, set up a store,
//   set up a shopper — and every one of them asks the reader for something
//   before they have seen the product. They therefore share one frame: on
//   desktop the half of the window a phone does not have argues for the
//   product while the form beside it asks its question; on mobile the form is
//   the whole page, as 2i draws it. Only the question changes between screens.
// OWN-WORLD: Onboarding is fixed signage in BOTH themes. First run happens
//   before anyone has expressed a theme preference, so the frame is
//   [AgoraTokens.onboardingCanvas] with an [AgoraTokens.onboardingPanel] panel
//   in light mode too, and everything on it uses the `ink` roles. No
//   `Theme.of(context)` colour appears in this file; that is deliberate and is
//   what screen 2i documents.
// HONESTY: The value panel is public copy and MARKETING_BRIEF.md §8 governs
//   it. It reuses 4h's *existing* keys verbatim — `roleValueHeadline`,
//   `roleValueBody`, `roleValueReviewsLabel`, `roleValueRtlLabel` — rather
//   than minting a second headline, so there is one public claim about this
//   product and not two that can drift apart. §8 bans any merchant count, so
//   no store count is drawn; in its place is the review count at which the
//   shipped confidence term stops discounting a rating, computed from
//   [RealtimeRankingService] rather than typed.
//
// WIDTHS THIS WAS BUILT AGAINST (identical to 4h, because it *is* 4h)
//   Branching is on LayoutBuilder constraints, never MediaQuery: an embedded
//   host (the You tab renders sign-in inside the five-tab shell) can hand this
//   frame a narrow box inside a 1440 window, and the panel must not appear
//   there.
//   1440: panel 520 (content 424), form side 920 → column capped at 460 and
//     centred. A 460 column less 2×0 is the form's own measure.
//   1272: form side 752 → column 460, same as 1440.
//   1024: form side 504 → column 376.
//   1008: column 360 — [AgoraTokens.onboardingSplitFloor], the narrowest
//     split. Below it the panel becomes a band over the form.
//   900–1007: band over form, panel content still 424, form column 460.
//   899 and below: the 2i mobile composition on the same canvas.
//   424: page inset 22 each side → 380 of content.
//   320: 276 of content. The rail row's rail sits in an [Expanded] so it
//     clamps instead of overflowing when a raised text scale grows the
//     language toggle beside it.
//   Height: the body scrolls and [footer] is pinned, so Arabic at a raised
//   text scale runs longer rather than putting the action out of reach.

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

/// Spec 4h: "body 14.5/1.7 max 380".
const double _panelBodyMeasure = 380;

/// Each of the two facts at the panel's foot. Two of them plus the 26 gap fit
/// the 424 content side by side; the [Wrap] stacks them if they ever cannot.
const double _panelFactWidth = 190;

/// Each EN / ع option is at least this wide, so the two-letter and one-letter
/// labels sit in buttons of the same size.
const double _languageOptionMinWidth = 40;

/// The back affordance's tap target. Below the 48 comfort size on purpose —
/// it is a secondary escape from a screen whose primary action is pinned, and
/// 40 is the size the redesign gives every other icon button that is not a
/// primary action.
const double _backButtonSize = 40;

/// The fewest reviews at which the shipped formula counts a rating at full
/// strength, i.e. its confidence term reaches 1. It is 9 today, because
/// log₁₀(9 + 1) = 1. Derived from [RealtimeRankingService] rather than typed,
/// so the value panel's public claim follows the formula if the formula
/// changes. Null means the term never saturates, and the fact is not drawn.
///
/// This repeats the derivation in `features/roles/role_selection_screen.dart`,
/// which owns screens 2i/4h and was merged before this frame existed. Whoever
/// next owns 2i/4h should move that screen onto [OnboardingScaffold] and
/// delete its copy; doing it from here would mean editing a file three agents
/// are working around.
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

/// The frame every onboarding screen is drawn in.
///
/// Above [AgoraTokens.webBreakpoint] it is spec 4h: the value panel beside a
/// capped form column. Below it, spec 2i: the form column alone on the same
/// canvas. In Arabic the panel and the form swap sides, because the [Row] that
/// holds them is laid out start-to-end and nothing in it is positioned
/// absolutely.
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

  /// The headline on the form side. One line of 30/900 on mobile, 34/900 on
  /// desktop; Arabic takes the −2px step and no negative tracking.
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
    // Constraints, not MediaQuery: see the header. An embedded host can give
    // this frame a 424 box inside a 1440 window, and it must then be 2i.
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) =>
          constraints.maxWidth >= AgoraTokens.webBreakpoint
              ? _buildDesktop(ref)
              : _buildMobile(ref),
    );
  }

  // ── Spec 2i — mobile ──────────────────────────────────────────────────────

  Widget _buildMobile(WidgetRef ref) {
    // The spec sets the headline at 30/900 with −1.2px tracking. Negative
    // tracking is a Latin device — Arabic is a connected script and pulling
    // its letters together damages the joins — so Arabic takes the −2px size
    // step alone.
    final TextStyle headlineStyle = ref.isArabic
        ? AgoraTokens.arabic(AgoraTokens.displayMobile30)
        : AgoraTokens.displayMobile30.copyWith(letterSpacing: -1.2);

    return Scaffold(
      backgroundColor: AgoraTokens.onboardingCanvas,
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
                    // rail or not, because it carries the language toggle.
                    // Spec 2i draws no toggle; the founder added one
                    // (2026-09-13). A phone starts in its system language, and
                    // many Arabic readers in Egypt keep their phone in
                    // English, so without it they would sign up in English
                    // with no way out until the You tab. It shows on all four
                    // screens, the auth callback included: its failure branch
                    // asks the reader to act, and a stalled sign-in is exactly
                    // when someone wants to read it in their own language.
                    // With no rail and no back, the Expanded is empty and the
                    // toggle sits alone at the trailing edge (the right in
                    // English, the left in Arabic), as on desktop sign-in.
                    _HeadRow(
                      onBack: onBack,
                      rail: _hasRail
                          ? _StepRail(
                              label: stepLabel,
                              progress: stepProgress,
                              railWidth: AgoraTokens.onboardingRailWidth,
                            )
                          : null,
                      showLanguageToggle: true,
                    ),
                    const SizedBox(height: AgoraTokens.s22),
                    Text(
                      title,
                      style: headlineStyle.copyWith(color: AgoraTokens.ink),
                    ),
                    if (subtitle != null) ...<Widget>[
                      const SizedBox(height: AgoraTokens.s10),
                      Text(
                        subtitle!,
                        style: ref
                            .localizedStyle(AgoraTokens.body135)
                            .copyWith(color: AgoraTokens.inkMuted),
                      ),
                    ],
                    const SizedBox(height: AgoraTokens.s22),
                    child,
                  ],
                ),
              ),
            ),
            if (footer != null)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AgoraTokens.s22,
                  0,
                  AgoraTokens.s22,
                  AgoraTokens.s22,
                ),
                child: footer,
              ),
          ],
        ),
      ),
    );
  }

  // ── Spec 4h — desktop ─────────────────────────────────────────────────────

  Widget _buildDesktop(WidgetRef ref) {
    return Scaffold(
      backgroundColor: AgoraTokens.onboardingCanvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            if (constraints.maxWidth >= AgoraTokens.onboardingSplitFloor) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const SizedBox(
                    width: AgoraTokens.onboardingPanelWidth,
                    child: ColoredBox(
                      color: AgoraTokens.onboardingPanel,
                      child: _ValuePanel(fillHeight: true),
                    ),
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
                            child: _FormColumn(child: _buildDesktopForm(ref)),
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
                            child: _FormColumn(child: footer!),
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
                  const ColoredBox(
                    color: AgoraTokens.onboardingPanel,
                    child: _ValuePanel(fillHeight: false),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AgoraTokens.onboardingFormPadH,
                      vertical: AgoraTokens.onboardingFormPadV,
                    ),
                    child: _FormColumn(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          _buildDesktopForm(ref),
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

  Widget _buildDesktopForm(WidgetRef ref) {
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
              ? _StepRail(
                  label: stepLabel,
                  progress: stepProgress,
                  railWidth: AgoraTokens.onboardingRailWidthWeb,
                )
              : null,
          showLanguageToggle: true,
        ),
        const SizedBox(height: AgoraTokens.s26),
        Text(
          title,
          style: headlineStyle.copyWith(color: AgoraTokens.ink),
        ),
        if (subtitle != null) ...<Widget>[
          const SizedBox(height: AgoraTokens.s10),
          Text(
            subtitle!,
            style: ref
                .localizedStyle(AgoraTokens.body145)
                .copyWith(color: AgoraTokens.inkMuted),
          ),
        ],
        const SizedBox(height: AgoraTokens.s26),
        child,
      ],
    );
  }
}

/// The row above the headline: the back affordance, the step rail, and the
/// language toggle (both compositions).
///
/// The rail sits in an [Expanded] rather than at its intrinsic width. That is
/// what makes the row safe at 320 with a raised text scale: the toggle keeps
/// its size and the rail is handed a tight maximum, so a 100 or 120 bar clamps
/// to whatever is left instead of overflowing the row. A `Container` with a
/// width is still bound by its parent's maximum, so a 100 bar offered 80 draws
/// 80, and the caption above it wraps.
///
/// Mobile widths (page inset 22 each side). The toggle is 3 tray pad and 1
/// border each side, plus two options of max(40, 2×10 + glyph) → 88 at 1×,
/// about 108 at 1.5× and about 130 at 3× (the widest option is "EN").
///   424 → 380 content: 380 − 16 − 88 = 276 for the rail; 100 fits.
///   320 → 276 content: 276 − 16 − 88 = 172 at 1×, 152 at 1.5×, 130 at 3×.
///   320 with a back button (no caller passes one today): 276 − 40 − 14 − 16
///     − 88 = 118 at 1×, about 76 at 3×, where the bar clamps rather than
///     overflowing.
/// Arabic changes none of this: the glyphs are fixed ("EN" in Roboto, "ع" in
/// Alexandria) and the caption wraps inside the Expanded.
class _HeadRow extends StatelessWidget {
  final VoidCallback? onBack;
  final Widget? rail;
  final bool showLanguageToggle;

  const _HeadRow({
    required this.onBack,
    required this.rail,
    required this.showLanguageToggle,
  });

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
        if (showLanguageToggle) ...<Widget>[
          const SizedBox(width: AgoraTokens.s16),
          const _LanguageToggle(),
        ],
      ],
    );
  }
}

/// A 40px back affordance.
///
/// The glyph is chosen by writing direction rather than mirrored: "back" is
/// leading-ward, and in Arabic that is to the right. `Icons.arrow_back` does
/// not mirror itself, so picking the forward glyph in RTL is the fix, not a
/// transform.
class _BackButton extends ConsumerWidget {
  final VoidCallback onBack;

  const _BackButton({required this.onBack});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isRtl = Directionality.of(context) == TextDirection.rtl;

    return Semantics(
      button: true,
      label: ref.l((l) => l.back),
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onBack,
          borderRadius: BorderRadius.circular(AgoraTokens.r11),
          child: Container(
            width: _backButtonSize,
            height: _backButtonSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AgoraTokens.surfaceDark,
              borderRadius: BorderRadius.circular(AgoraTokens.r11),
              border: Border.all(color: AgoraTokens.hairlineStrong),
            ),
            child: Icon(
              isRtl ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
              size: AgoraTokens.icon19,
              color: AgoraTokens.ink,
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
/// without a mirrored asset.
class _StepRail extends ConsumerWidget {
  final String? label;
  final double? progress;
  final double railWidth;

  const _StepRail({
    required this.label,
    required this.progress,
    required this.railWidth,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
                .localizedStyle(AgoraTokens.label115)
                .copyWith(color: AgoraTokens.inkMuted),
          ),
        if (caption != null && value != null) const SizedBox(height: 6),
        if (value != null)
          Container(
            width: railWidth,
            height: AgoraTokens.bar5,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AgoraTokens.hairlineStrong,
              borderRadius: BorderRadius.circular(AgoraTokens.r3),
            ),
            child: FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: value.clamp(0.0, 1.0),
              heightFactor: 1,
              child: const ColoredBox(color: AgoraTokens.accent),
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
class _FormColumn extends StatelessWidget {
  final Widget child;

  const _FormColumn({required this.child});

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

/// The half of the window a phone does not have: the product's case in one
/// line, the two sentences that make it specific, and two facts.
///
/// Every string here is one of screen 4h's existing keys. The copy is a public
/// claim governed by MARKETING_BRIEF.md §8 — see the HONESTY note in the
/// header — and there is deliberately only one copy of it in the product.
///
/// [fillHeight] is the split layout, where the panel is full height, its facts
/// sit at the foot and it scrolls on its own. Otherwise it is the band stacked
/// over the form, and it takes only the height its content needs.
class _ValuePanel extends ConsumerWidget {
  final bool fillHeight;

  const _ValuePanel({required this.fillHeight});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // "Headline 40/900 (−1.8px)". The tracking is Latin only.
    final TextStyle headlineStyle = ref.isArabic
        ? AgoraTokens.arabic(AgoraTokens.displayWeb40)
        : AgoraTokens.displayWeb40.copyWith(letterSpacing: -1.8);

    // "body 14.5/1.7". Arabic keeps the 1.45 leading `arabic()` sets; 1.7 is
    // Latin leading.
    final TextStyle bodyStyle = ref.isArabic
        ? AgoraTokens.arabic(AgoraTokens.body145)
        : AgoraTokens.body145.copyWith(height: 1.7);

    final Widget pitch = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // The package and domain spelling. Not translated: it is a name.
        Text(
          'myagoraz',
          style: AgoraTokens.title17.copyWith(
            fontWeight: FontWeight.w900,
            color: AgoraTokens.accent,
          ),
        ),
        const SizedBox(height: AgoraTokens.s26),
        Text(
          ref.l((l) => l.roleValueHeadline),
          style: headlineStyle.copyWith(color: AgoraTokens.ink),
        ),
        const SizedBox(height: AgoraTokens.s18),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _panelBodyMeasure),
          child: Text(
            ref.l((l) => l.roleValueBody),
            style: bodyStyle.copyWith(color: AgoraTokens.inkMuted),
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
                  .copyWith(color: AgoraTokens.accent),
            ),
            label: ref.l((l) => l.roleValueReviewsLabel),
          ),
        _ValueFact(
          // Always "EN / ع", in both languages, so the fact reads the same in
          // either. Each half is set in the face that owns its script, because
          // the Roboto that `numerals` selects has no Arabic glyphs.
          value: Text.rich(
            TextSpan(
              style: AgoraTokens.numerals(AgoraTokens.numeral44)
                  .copyWith(color: AgoraTokens.ink),
              children: const <InlineSpan>[
                TextSpan(text: 'EN / '),
                TextSpan(text: 'ع', style: TextStyle(fontFamily: 'Alexandria')),
              ],
            ),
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
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: _panelPadH,
          vertical: _panelPadV,
        ),
        child: Center(child: content(0)),
      );
    }

    return LayoutBuilder(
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
                .localizedStyle(AgoraTokens.label125)
                .copyWith(color: AgoraTokens.inkMuted),
          ),
        ],
      ),
    );
  }
}

/// "EN | ع" on the form side (spec 4h). This is a real control: it writes the
/// same preference as the You tab's language row, and the app's locale,
/// direction and type follow it. Spec page 3's segmented control: 34 h buttons
/// in a 3px tray, r8 in r11.
class _LanguageToggle extends ConsumerWidget {
  const _LanguageToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      container: true,
      label: ref.l((l) => l.language),
      child: Container(
        padding: const EdgeInsets.all(AgoraTokens.segmentedTrayPad),
        decoration: BoxDecoration(
          color: AgoraTokens.surfaceDark,
          borderRadius: BorderRadius.circular(AgoraTokens.r11),
          border: Border.all(color: AgoraTokens.hairlineStrong),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _LanguageOption(code: 'en', glyph: 'EN', fontFamily: 'Roboto'),
            _LanguageOption(code: 'ar', glyph: 'ع', fontFamily: 'Alexandria'),
          ],
        ),
      ),
    );
  }
}

class _LanguageOption extends ConsumerWidget {
  final String code;

  /// Each option names itself in its own script, so neither depends on the
  /// reader already being able to read the other.
  final String glyph;
  final String fontFamily;

  const _LanguageOption({
    required this.code,
    required this.glyph,
    required this.fontFamily,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isSelected = ref.watch(currentLanguageProvider) == code;

    return Semantics(
      button: true,
      selected: isSelected,
      label: LanguageProvider.languageNames[code],
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AgoraTokens.r8),
          onTap: isSelected
              ? null
              : () => ref.read(languageProviderInstance).changeLanguage(code),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            height: AgoraTokens.segmentedButtonHeight,
            constraints:
                const BoxConstraints(minWidth: _languageOptionMinWidth),
            padding: const EdgeInsets.symmetric(horizontal: AgoraTokens.s10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? AgoraTokens.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(AgoraTokens.r8),
            ),
            child: Text(
              glyph,
              maxLines: 1,
              style: AgoraTokens.label13.copyWith(
                fontFamily: fontFamily,
                color: isSelected ? AgoraTokens.onAccent : AgoraTokens.inkMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
