// DIRECTION CONTRACT — the merchant content forms: add a product, edit a
// product, compose a feed post, name the catalogue's categories.
//
// THERE IS NO SPEC SCREEN FOR ANY OF THEM. The specification is 29 pages and
//   exactly 26 screens (1a–1f, 2a–2i, 3a–3c, 4a–4h); none of them is an
//   add-product screen or a compose screen. So this is an *extension* of the
//   system rather than a transcription of a frame, and the rule it follows is
//   the one the store setup step set this week: the same field, the same
//   section rhythm, the same required marker, the same media panel and the
//   same pinned footer, so a store's four tools read as one product.
//
// WHY A SHARED FILE. Four screens need the same field, section and panel.
//   `add_business_from.dart` already owns a set of these, but they are painted
//   for the fixed onboarding canvas (`AgoraTokens.ink` on
//   `AgoraTokens.surfaceDark`, correct in *both* themes because first run
//   happens before anyone has chosen one) and cannot be lifted verbatim: these
//   four screens are themed pages inside the app's own chrome, launched from
//   the business dashboard, so a light-theme reader would get near-black type
//   on a near-black box. These are the same shapes repainted from
//   `colorScheme` roles only, so the dark theme and the user's colour palettes
//   carry through.
//
// REDESIGN (2026-11-30, `docs/design/redesign/shared/components.css` .ma-field,
//   .ma-input, .ma-chip, .ma-btn; BRIEF Part 1 readability, Part 1d colours):
//   the page is `surface` (paper), fields, chips and panels are
//   `surfaceContainerLow` (white) with a 1px edge (`outline` for a control,
//   `outlineVariant` for a rule or a card), no shadow and no gradient. Plum
//   (`primary`) is the focus ring, the selected edge and the one filled
//   button; a selected chip is the plum tint (`primaryContainer`). A field's
//   label sits above it (it used to float on the border), with the helper or
//   the error under it. Type is the prototype's: 16 for field text, labels,
//   chips and buttons, 14 for helpers, errors and notes ([kMerchantBodyStyle],
//   [kMerchantSmallStyle], ...), and every control is at least
//   [kMerchantTapMin] (44) high. `localizedStyle` keeps the Latin size in
//   Arabic and clears letterSpacing, as everywhere in the app.
//
// WIDTHS THIS WAS BUILT AGAINST. The frame owns the page inset and the column
//   cap; nothing below it re-reads MediaQuery. The branch is on the
//   LayoutBuilder's own constraints, so a form rendered inside a panel is
//   measured by the panel and not by the window.
//   1440: 1440 − 2×32 = 1376 available → column caps at 700
//         ([AgoraTokens.webFormColumnMax], documented screen-agnostic for
//         exactly this). Field text measure 700 − 2×16 = 668.
//   1272: 1208 → 700.  1024: 960 → 700.  900: 836 → 700.
//   899: the mobile composition, inset 18 → 863 available, capped at the
//        424 mobile frame. This cap is the only thing between an owner and an
//        863-wide single-line input, so it matters most here. Content 388.
//   424: 388 content. Field text measure 388 − 32 = 356.
//   320: 284 content. Field text measure 252.
//   The price-and-stock pair is the one row that cannot simply wrap: two
//   `Expanded` fields at 284 are 134 each, about 100 of text measure, which
//   does not hold a 16px value plus the unit, nor "Units in stock" in Arabic
//   at a raised text scale. [MerchantFieldPair] therefore stacks below
//   [AgoraTokens.formFieldPairFloor] (336) and rows above it — 424 gives 194
//   each, 320 stacks.

import 'dart:io' show File;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helpers/localization_helper.dart';
import '../../helpers/media_uploader.dart' show MediaUploaderHelper;
import '../../helpers/remote_image_decode.dart';
import '../design_tokens.dart';

/// Gap between two controls inside one group, and between a group's heading
/// and its first control. The same 10 the checkout puts between two fields.
const double kMerchantControlGap = AgoraTokens.s10;

/// A panel's box: "pad 18 r18", the box 4c gives a desktop step card and the
/// store setup step gives its pin and photo panels.
const double kMerchantPanelPad = AgoraTokens.s18;
const double kMerchantPanelRadius = AgoraTokens.r18;

/// The sticky index a form may draw beside its column
/// ([MerchantFormFrame.aside]), and the gap between the two. At 900 the
/// frame has 836 inside its inset: 200 + 26 + a 610 column.
const double kMerchantAsideWidth = 200;
const double kMerchantAsideGap = AgoraTokens.s26;

/// Field content padding: the prototype's `.ma-input` (12 / 16).
const double kMerchantFieldPadH = 16;
const double kMerchantFieldPadV = 12;

/// The redesign's tap floor (tokens.css `--tap`, 44px). [AgoraTokens.minTarget]
/// is 38, so the form controls use this instead.
const double kMerchantTapMin = AgoraTokens.minTarget;

/// A field's floor: `.ma-input` `min-block-size: 3rem`.
const double kMerchantFieldMinHeight = 48;

/// Buttons, inputs and chips' boxes: `--radius-md` (12).
const double kMerchantControlRadius = AgoraTokens.r12;

/// Field text and sentences: `--fs-body` 16, line height 1.6. The body
/// family, as the [AgoraTokens] body styles have.
const TextStyle kMerchantBodyStyle =
    TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.6);

/// Helpers, errors, notes and markers: `--fs-small` 14, the floor for
/// secondary text.
const TextStyle kMerchantSmallStyle =
    TextStyle(fontSize: 14, fontWeight: FontWeight.w400, height: 1.5);

/// [kMerchantSmallStyle] at semibold: a marker, a status line, a group's
/// eyebrow, an inline error count.
const TextStyle kMerchantSmallStrongStyle =
    TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.5);

/// A field's or a chooser's label, above it: `.ma-field__label`, 16 medium.
const TextStyle kMerchantLabelStyle =
    TextStyle(fontSize: 16, fontWeight: FontWeight.w500, height: 1.5);

/// Chips and buttons: `.ma-btn` / `.ma-chip`, 16 semibold.
const TextStyle kMerchantControlStyle =
    TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.3);

/// The measurements a merchant form is drawn at.
///
/// Read through [MerchantFormMetrics.of], which falls back to the mobile set
/// when no scope is present — so a part used outside a [MerchantFormFrame]
/// still renders at the phone's measurements rather than throwing.
///
/// This is `CheckoutMetrics` applied to a second family of screens: one set of
/// field and section widgets serves both compositions, and what differs
/// between them is only how roomy the boxes are.
@immutable
class MerchantFormMetrics {
  const MerchantFormMetrics({
    required this.isWide,
    required this.pageInset,
    required this.columnMax,
    required this.fieldMinHeight,
    required this.titleStyle,
    required this.sectionTitleStyle,
  });

  /// True above [AgoraTokens.webBreakpoint], measured from the frame's own
  /// constraints rather than the window.
  final bool isWide;

  final double pageInset;

  /// The widest the form column may grow.
  final double columnMax;

  /// A floor, not a fixed height: at a large text scale an enforced height
  /// clips the text it exists to hold. 44 on mobile (2e), 46 on web (4c).
  final double fieldMinHeight;

  /// The page's own title.
  final TextStyle titleStyle;

  /// A group's heading inside the page.
  final TextStyle sectionTitleStyle;

  static const MerchantFormMetrics mobile = MerchantFormMetrics(
    isWide: false,
    pageInset: AgoraTokens.mobilePageInset,
    columnMax: 424,
    fieldMinHeight: kMerchantFieldMinHeight,
    titleStyle: AgoraTokens.displayMobile22,
    sectionTitleStyle: AgoraTokens.title17,
  );

  static const MerchantFormMetrics desktop = MerchantFormMetrics(
    isWide: true,
    pageInset: AgoraTokens.webContentInset,
    columnMax: AgoraTokens.webFormColumnMax,
    fieldMinHeight: kMerchantFieldMinHeight,
    titleStyle: AgoraTokens.displayWeb28,
    sectionTitleStyle: AgoraTokens.title17,
  );

  static MerchantFormMetrics of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<MerchantFormMetricsScope>()
          ?.metrics ??
      mobile;
}

/// Hands [metrics] to every part below it.
class MerchantFormMetricsScope extends InheritedWidget {
  const MerchantFormMetricsScope({
    super.key,
    required this.metrics,
    required super.child,
  });

  final MerchantFormMetrics metrics;

  @override
  bool updateShouldNotify(MerchantFormMetricsScope oldWidget) =>
      !identical(metrics, oldWidget.metrics);
}

/// The page a merchant form is drawn on: a heading, a scrolling column capped
/// at the metrics' column width, and a footer that never scrolls.
///
/// The action is pinned for the reason the store setup step pins its own: the
/// owner presses it from the bottom of a long form, and a progress bar a
/// thousand pixels above the press is a progress bar nobody sees.
class MerchantFormFrame extends ConsumerWidget {
  const MerchantFormFrame({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.footer,
    this.onBack,
    this.trailing,
    this.pinnedHeader,
    this.aside,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  /// Pinned below the scroll. Null for a page whose action lives inline.
  final Widget? footer;

  /// Null hides the back affordance entirely — correct for a screen that is a
  /// gate rather than a push.
  final VoidCallback? onBack;

  final Widget? trailing;

  /// Pinned between the header and the scroll, at the column's width: a
  /// step bar or a jump bar, which must stay in reach however far the form
  /// scrolls. Null draws nothing, as before. The caller decides at which
  /// widths to pass one.
  final Widget? pinnedHeader;

  /// A sticky index beside the column, on its leading side: it does not
  /// scroll with the form, and the footer's content lines up with the column
  /// rather than the index. [kMerchantAsideWidth] wide. Null draws the
  /// centred column alone, as before. The caller decides at which widths to
  /// pass one (a phone has no room for it).
  final Widget? aside;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final Widget? index = aside;
    final Widget? pinned = pinnedHeader;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final metrics = constraints.maxWidth >= AgoraTokens.webBreakpoint
                ? MerchantFormMetrics.desktop
                : MerchantFormMetrics.mobile;
            final double indexSpan =
                index == null ? 0 : kMerchantAsideWidth + kMerchantAsideGap;

            final Widget body = index == null
                ? SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      metrics.pageInset,
                      AgoraTokens.s18,
                      metrics.pageInset,
                      AgoraTokens.s26,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(maxWidth: metrics.columnMax),
                        child: SizedBox(width: double.infinity, child: child),
                      ),
                    ),
                  )
                // The index scrolls on its own only if it is taller than the
                // window; the column beside it scrolls under it.
                : Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: metrics.pageInset,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: metrics.columnMax + indexSpan,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            SizedBox(
                              width: kMerchantAsideWidth,
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.only(
                                  top: AgoraTokens.s18,
                                  bottom: AgoraTokens.s26,
                                ),
                                child: index,
                              ),
                            ),
                            const SizedBox(width: kMerchantAsideGap),
                            Expanded(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.only(
                                  top: AgoraTokens.s18,
                                  bottom: AgoraTokens.s26,
                                ),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: child,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );

            return MerchantFormMetricsScope(
              metrics: metrics,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _MerchantFormHeader(
                    title: title,
                    subtitle: subtitle,
                    onBack: onBack,
                    trailing: trailing,
                    indexSpan: indexSpan,
                  ),
                  if (pinned != null)
                    _MerchantFormPinned(indexSpan: indexSpan, child: pinned),
                  Expanded(child: body),
                  if (footer != null)
                    _MerchantFormFooter(indexSpan: indexSpan, child: footer!),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Centres [child] at the column's width. With an index ([indexSpan] > 0)
/// the box grows by the index and [child] keeps to the column's part of it
/// when [alignToColumn], so a footer's button sits under the fields.
class _MerchantColumnBox extends StatelessWidget {
  const _MerchantColumnBox({
    required this.indexSpan,
    required this.alignToColumn,
    required this.child,
  });

  final double indexSpan;
  final bool alignToColumn;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final metrics = MerchantFormMetrics.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: metrics.columnMax + indexSpan),
        child: indexSpan > 0 && alignToColumn
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SizedBox(width: indexSpan),
                  Expanded(child: child),
                ],
              )
            : SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}

/// The band [MerchantFormFrame.pinnedHeader] sits in, ruled off from the
/// scroll below it.
class _MerchantFormPinned extends StatelessWidget {
  const _MerchantFormPinned({required this.indexSpan, required this.child});

  final double indexSpan;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final metrics = MerchantFormMetrics.of(context);

    return Container(
      padding: EdgeInsets.fromLTRB(
        metrics.pageInset,
        AgoraTokens.s10,
        metrics.pageInset,
        AgoraTokens.s10,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: _MerchantColumnBox(
        indexSpan: indexSpan,
        alignToColumn: true,
        child: child,
      ),
    );
  }
}

class _MerchantFormHeader extends ConsumerWidget {
  const _MerchantFormHeader({
    required this.title,
    required this.subtitle,
    required this.onBack,
    required this.trailing,
    this.indexSpan = 0,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;

  /// The index's width plus its gap, or 0. The heading spans both.
  final double indexSpan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final metrics = MerchantFormMetrics.of(context);
    final note = subtitle;

    return Container(
      padding: EdgeInsets.fromLTRB(
        metrics.pageInset,
        AgoraTokens.s14,
        metrics.pageInset,
        AgoraTokens.s14,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: colorScheme.outlineVariant,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxWidth: metrics.columnMax + indexSpan),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (onBack != null) ...<Widget>[
                MerchantIconButton(
                  // `arrow_back_rounded` declares `matchTextDirection`, so
                  // `Icon` mirrors it for RTL on its own.
                  icon: Icons.arrow_back_rounded,
                  onPressed: onBack,
                ),
                const SizedBox(width: kMerchantControlGap),
              ],
              // Expanded against two fixed boxes: at the narrow floor the
              // title still has room and nothing in this row can overflow.
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      title,
                      style: ref
                          .localizedStyle(metrics.titleStyle)
                          .copyWith(color: colorScheme.onSurface),
                    ),
                    if (note != null && note.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        note,
                        style: ref
                            .localizedStyle(kMerchantSmallStyle)
                            .copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: kMerchantControlGap),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MerchantFormFooter extends StatelessWidget {
  const _MerchantFormFooter({required this.child, this.indexSpan = 0});

  final Widget child;

  /// The index's width plus its gap, or 0. The action keeps to the column.
  final double indexSpan;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final metrics = MerchantFormMetrics.of(context);

    return Container(
      padding: EdgeInsets.fromLTRB(
        metrics.pageInset,
        AgoraTokens.s14,
        metrics.pageInset,
        AgoraTokens.s14,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: colorScheme.outlineVariant,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: _MerchantColumnBox(
        indexSpan: indexSpan,
        alignToColumn: true,
        child: child,
      ),
    );
  }
}

/// One group of a form: what it is called, what it is for, and its controls.
///
/// Groups are separated by a rule rather than drawn as cards, for the reason
/// the store setup step gives: the fields carry their own fill, and a card of
/// the same surface behind them would leave a field with no edge to be seen
/// against.
class MerchantSection extends ConsumerWidget {
  const MerchantSection({
    super.key,
    required this.title,
    required this.children,
    this.note,
    this.showRule = true,
  });

  final String title;
  final String? note;
  final List<Widget> children;

  /// False for the first group, which has the frame's own heading above it.
  final bool showRule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final metrics = MerchantFormMetrics.of(context);
    final subtitle = note;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (showRule) ...<Widget>[
          const SizedBox(height: AgoraTokens.s26),
          Divider(
            height: AgoraTokens.hairlineWidth,
            thickness: AgoraTokens.hairlineWidth,
            color: colorScheme.outlineVariant,
          ),
          const SizedBox(height: AgoraTokens.s22),
        ],
        Text(
          title,
          style: ref
              .localizedStyle(metrics.sectionTitleStyle)
              .copyWith(color: colorScheme.onSurface),
        ),
        if (subtitle != null && subtitle.isNotEmpty) ...<Widget>[
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: ref
                .localizedStyle(kMerchantSmallStyle)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: AgoraTokens.s16),
        for (int i = 0; i < children.length; i++) ...<Widget>[
          if (i > 0) const SizedBox(height: AgoraTokens.s14),
          children[i],
        ],
      ],
    );
  }
}

/// A field in a merchant form, as the redesign's `.ma-field`: the label above,
/// a white field at least [kMerchantFieldMinHeight] high with a control edge
/// and a plum focus ring, and the helper or the error under it at 14.
///
/// The label is a standing line above the box, never a placeholder, for the
/// reason 2e gives: these fields arrive pre-filled whenever a product is being
/// edited, and a placeholder vanishes the moment a field holds text, leaving a
/// column of bare values with nothing saying which is which. The label and the
/// field are one node for a screen reader ([MergeSemantics]).
class MerchantTextField extends ConsumerWidget {
  const MerchantTextField({
    super.key,
    required this.controller,
    required this.label,
    this.focusNode,
    this.hint,
    this.helper,
    this.errorText,
    this.keyboardType,
    this.textInputAction,
    this.textDirection,
    this.maxLines = 1,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
    this.suffix,
    this.inputFormatters,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String label;
  final FocusNode? focusNode;
  final String? hint;

  /// A standing note under the field — "Optional", or the shape of an answer.
  final String? helper;

  /// Shown in place of [helper]. Null until the owner has tried to submit.
  final String? errorText;

  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextDirection? textDirection;
  final int maxLines;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// A unit printed inside the field — "EGP" beside a price. It is a label,
  /// not a control, so it is never a tap target.
  final String? suffix;

  /// Passed to the [TextField] as given. Optional, so existing callers (pos's
  /// table editor, feed's post composer, the product forms) are unaffected.
  /// Use a `LengthLimitingTextInputFormatter` for a length cap rather than
  /// `maxLength`, whose built-in counter is not drawn through
  /// [AgoraTokens.numerals]; draw the count beside the field instead.
  final List<TextInputFormatter>? inputFormatters;

  /// Focus this field when the page opens (the add-product form's name).
  /// Off by default, so existing callers are unaffected.
  final bool autofocus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final metrics = MerchantFormMetrics.of(context);
    final radius = BorderRadius.circular(kMerchantControlRadius);

    OutlineInputBorder borderOf(Color color, double width) {
      return OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    final unit = suffix;

    final Widget field = TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: autofocus,
      enabled: enabled,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textDirection: textDirection,
      maxLines: maxLines,
      inputFormatters: inputFormatters,
      cursorColor: colorScheme.primary,
      style: ref
          .localizedStyle(kMerchantBodyStyle)
          .copyWith(color: colorScheme.onSurface),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: ref
            .localizedStyle(kMerchantBodyStyle)
            .copyWith(color: colorScheme.onSurfaceVariant),
        helperText: helper,
        helperMaxLines: 3,
        helperStyle: ref
            .localizedStyle(kMerchantSmallStyle)
            .copyWith(color: colorScheme.onSurfaceVariant),
        errorText: errorText,
        errorMaxLines: 3,
        errorStyle: ref
            .localizedStyle(kMerchantSmallStyle)
            .copyWith(color: colorScheme.error, fontWeight: FontWeight.w500),
        // The unit rides inside the field rather than beside it: a currency in
        // its own box would be a second column competing with the stock field
        // for the room each half has at 320.
        //
        // The constraints are not decoration. Material gives a suffix box a
        // 48×48 minimum when none is supplied, and since only the price field
        // carries a unit, the price and the stock beside it would otherwise be
        // visibly different heights in the row they share.
        suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        suffixIcon: unit == null
            ? null
            : Padding(
                padding: const EdgeInsetsDirectional.only(
                  end: kMerchantFieldPadH,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  widthFactor: 1,
                  child: Text(
                    unit,
                    style: AgoraTokens.numerals(kMerchantSmallStyle).copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
        isDense: true,
        filled: true,
        // Redesign: inputs are white (surfaceContainerLow) on the paper page,
        // edged with the control line (outline, 3:1), plum when focused.
        fillColor: colorScheme.surfaceContainerLow,
        constraints: BoxConstraints(minHeight: metrics.fieldMinHeight),
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: kMerchantFieldPadH,
          vertical: kMerchantFieldPadV,
        ),
        border: borderOf(colorScheme.outlineVariant, AgoraTokens.hairlineWidth),
        enabledBorder:
            borderOf(colorScheme.outline, AgoraTokens.hairlineWidth),
        focusedBorder: borderOf(colorScheme.primary, AgoraTokens.focusRingWidth),
        errorBorder: borderOf(colorScheme.error, AgoraTokens.hairlineWidth),
        focusedErrorBorder:
            borderOf(colorScheme.error, AgoraTokens.focusRingWidth),
      ),
    );

    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: ref.localizedStyle(kMerchantLabelStyle).copyWith(
                  color: enabled
                      ? colorScheme.onSurface
                      : colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 8),
          field,
        ],
      ),
    );
  }
}

/// One option of a [MerchantDropdownField]: the value saved, and the words shown.
class MerchantDropdownOption {
  const MerchantDropdownOption(this.value, this.label);
  final String value;
  final String label;
}

/// A pick-one field drawn exactly like [MerchantTextField]: the label standing
/// above, a white box edged in `outline`, plum when focused, and the error
/// under it. Used for the product group (CTO, 2026-12-01: "make the product
/// group required and make a dropdown").
class MerchantDropdownField extends ConsumerWidget {
  const MerchantDropdownField({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.hint,
    this.errorText,
  });

  final String label;
  final List<MerchantDropdownOption> options;

  /// The chosen value; null (or a value not in [options]) shows [hint].
  final String? value;
  final ValueChanged<String?> onChanged;
  final String? hint;
  final String? errorText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final metrics = MerchantFormMetrics.of(context);
    final radius = BorderRadius.circular(kMerchantControlRadius);

    OutlineInputBorder borderOf(Color color, double width) {
      return OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    final textStyle = ref
        .localizedStyle(kMerchantBodyStyle)
        .copyWith(color: colorScheme.onSurface);
    final current = options.any((o) => o.value == value) ? value : null;
    final hintText = hint;

    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: ref
                .localizedStyle(kMerchantLabelStyle)
                .copyWith(color: colorScheme.onSurface),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            // Keyed on the value so an outside change (a group named on
            // /ProductType, a cleared pick) redraws the field.
            key: ValueKey<String?>(current),
            initialValue: current,
            isExpanded: true,
            style: textStyle,
            dropdownColor: colorScheme.surfaceContainerLow,
            borderRadius: radius,
            icon: Icon(
              Icons.keyboard_arrow_down_rounded,
              color: colorScheme.onSurfaceVariant,
            ),
            hint: hintText == null
                ? null
                : Text(
                    hintText,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(kMerchantBodyStyle)
                        .copyWith(color: colorScheme.onSurfaceVariant),
                  ),
            items: <DropdownMenuItem<String>>[
              for (final MerchantDropdownOption option in options)
                DropdownMenuItem<String>(
                  value: option.value,
                  child: Text(
                    option.label,
                    overflow: TextOverflow.ellipsis,
                    style: textStyle,
                  ),
                ),
            ],
            onChanged: onChanged,
            decoration: InputDecoration(
              errorText: errorText,
              errorMaxLines: 3,
              errorStyle: ref.localizedStyle(kMerchantSmallStyle).copyWith(
                  color: colorScheme.error, fontWeight: FontWeight.w500),
              isDense: true,
              filled: true,
              fillColor: colorScheme.surfaceContainerLow,
              constraints: BoxConstraints(minHeight: metrics.fieldMinHeight),
              contentPadding: const EdgeInsetsDirectional.symmetric(
                horizontal: kMerchantFieldPadH,
                vertical: kMerchantFieldPadV,
              ),
              border: borderOf(
                  colorScheme.outlineVariant, AgoraTokens.hairlineWidth),
              enabledBorder:
                  borderOf(colorScheme.outline, AgoraTokens.hairlineWidth),
              focusedBorder:
                  borderOf(colorScheme.primary, AgoraTokens.focusRingWidth),
              errorBorder:
                  borderOf(colorScheme.error, AgoraTokens.hairlineWidth),
              focusedErrorBorder:
                  borderOf(colorScheme.error, AgoraTokens.focusRingWidth),
            ),
          ),
        ],
      ),
    );
  }
}

/// Two fields that belong together — a price and a stock level — side by side
/// where there is room for both and stacked where there is not.
///
/// The floor is [AgoraTokens.formFieldPairFloor]. Below it each half would be
/// about 100px of text measure, which does not hold a long Arabic label on
/// one line; above it each half is at least 160.
class MerchantFieldPair extends StatelessWidget {
  const MerchantFieldPair({
    super.key,
    required this.first,
    required this.second,
  });

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth < AgoraTokens.formFieldPairFloor) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              first,
              const SizedBox(height: kMerchantControlGap),
              second,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(child: first),
            const SizedBox(width: AgoraTokens.s16),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}

/// The name of a control that is not a text field, and whether it is required.
/// The field treatment carries its own label; a chooser has to be given one.
class MerchantFieldHeading extends ConsumerWidget {
  const MerchantFieldHeading({
    super.key,
    required this.label,
    this.marker,
    this.isMissing = false,
  });

  final String label;
  final String? marker;
  final bool isMissing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final note = marker;

    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: ref
                .localizedStyle(kMerchantLabelStyle)
                .copyWith(color: colorScheme.onSurface),
          ),
        ),
        if (note != null) ...<Widget>[
          const SizedBox(width: kMerchantControlGap),
          Text(
            note,
            style: ref.localizedStyle(kMerchantSmallStyle).copyWith(
                  color: isMissing
                      ? colorScheme.error
                      : colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ],
      ],
    );
  }
}

/// A sentence under a control — what a choice decides, or why a field is not
/// yet satisfied.
class MerchantNote extends ConsumerWidget {
  const MerchantNote({super.key, required this.text, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Text(
      text,
      style: ref.localizedStyle(kMerchantSmallStyle).copyWith(
            color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
          ),
    );
  }
}

/// The box a media picker or a state panel sits in: "pad 18 r18".
class MerchantPanel extends StatelessWidget {
  const MerchantPanel({
    super.key,
    required this.child,
    this.borderColor,
    this.borderWidth,
  });

  final Widget child;
  final Color? borderColor;
  final double? borderWidth;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      padding: const EdgeInsets.all(kMerchantPanelPad),
      decoration: BoxDecoration(
        // A flat card: white (surfaceContainerLow) with a 1px line, no shadow.
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(kMerchantPanelRadius),
        border: Border.all(
          color: borderColor ?? colorScheme.outlineVariant,
          width: borderWidth ?? AgoraTokens.hairlineWidth,
        ),
      ),
      child: child,
    );
  }
}

/// The header row of a panel: a glyph, a title, and an optional marker.
class MerchantPanelHeader extends ConsumerWidget {
  const MerchantPanelHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.tint,
    this.marker,
    this.markerIsMissing = false,
  });

  final IconData icon;
  final String title;
  final Color tint;
  final String? marker;
  final bool markerIsMissing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final note = marker;

    return Row(
      children: <Widget>[
        Icon(icon, size: AgoraTokens.icon20, color: tint),
        const SizedBox(width: kMerchantControlGap),
        Expanded(
          child: Text(
            title,
            style: ref
                .localizedStyle(AgoraTokens.title17)
                .copyWith(color: colorScheme.onSurface),
          ),
        ),
        if (note != null) ...<Widget>[
          const SizedBox(width: kMerchantControlGap),
          Text(
            note,
            style: ref.localizedStyle(kMerchantSmallStyle).copyWith(
                  color: markerIsMissing
                      ? colorScheme.error
                      : colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ],
      ],
    );
  }
}

/// One option in a single-select group.
///
/// Selected it is the plum tint (`primaryContainer`) with a plum edge and
/// `onPrimaryContainer` label, as the redesign's selected chip; unselected
/// it is white with a control edge. The painted height is whatever the label
/// needs and the minimum is [kMerchantTapMin]; the label is allowed to wrap, because `Wrap` hands
/// a child the full column width and a long category at a raised text scale
/// should take a second line inside the chip rather than overflow the row.
class MerchantChoiceChip extends ConsumerWidget {
  const MerchantChoiceChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final glyph = icon;
    // Redesign: a selected chip is the plum tint with plum text and a plum
    // edge (components.css .ma-chip.is-selected), never a filled plum: a form
    // has one filled plum, its Save button.
    final Color foreground =
        isSelected ? colorScheme.onPrimaryContainer : colorScheme.onSurface;

    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.pill),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            constraints: const BoxConstraints(minHeight: kMerchantTapMin),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s16,
              vertical: 6,
            ),
            alignment: AlignmentDirectional.center,
            decoration: BoxDecoration(
              color: isSelected
                  ? colorScheme.primaryContainer
                  : colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AgoraTokens.pill),
              border: Border.all(
                color: isSelected ? colorScheme.primary : colorScheme.outline,
                width: isSelected
                    ? AgoraTokens.focusRingWidth
                    : AgoraTokens.hairlineWidth,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (glyph != null) ...<Widget>[
                  Icon(glyph, size: AgoraTokens.icon17, color: foreground),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    style: ref.localizedStyle(kMerchantLabelStyle).copyWith(
                          color: foreground,
                          fontWeight: isSelected ? FontWeight.w600 : null,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A secondary action inside a panel or a header. Sized to its label, so two
/// of them in a `Wrap` fall onto two lines at the narrow floor rather than
/// being squeezed.
class MerchantPanelAction extends ConsumerWidget {
  const MerchantPanelAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isPrimary = false,
    this.isDanger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// The emphasised variant: the plum tint with plum content. Not a filled
  /// plum, because it shares its page with [MerchantPrimaryButton]. The plain
  /// variant is the redesign's secondary button (.ma-btn--secondary): white,
  /// a control edge, plum content.
  final bool isPrimary;

  final bool isDanger;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final isEnabled = onPressed != null;
    final glyph = icon;

    final Color foreground = isPrimary
        ? (isEnabled
            ? colorScheme.onPrimaryContainer
            : colorScheme.onSurfaceVariant)
        : isDanger
            ? colorScheme.error
            : isEnabled
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant;

    return Semantics(
      button: true,
      enabled: isEnabled,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(kMerchantControlRadius),
          child: Container(
            constraints: const BoxConstraints(minHeight: kMerchantTapMin),
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s16,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: isPrimary
                  ? (isEnabled
                      ? colorScheme.primaryContainer
                      : colorScheme.surfaceContainer)
                  : colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(kMerchantControlRadius),
              border: Border.all(
                color: isPrimary
                    ? (isEnabled
                        ? colorScheme.primary
                        : colorScheme.outlineVariant)
                    : isDanger
                        ? colorScheme.error
                        : isEnabled
                            ? colorScheme.outline
                            : colorScheme.outlineVariant,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (glyph != null) ...<Widget>[
                  Icon(glyph, size: AgoraTokens.icon19, color: foreground),
                  const SizedBox(width: 8),
                ],
                // Flexible against the button's own minimum: a long Arabic
                // label at a raised text scale wraps inside the button instead
                // of pushing the row past the panel.
                Flexible(
                  child: Text(
                    label,
                    maxLines: 2,
                    style: ref
                        .localizedStyle(kMerchantControlStyle)
                        .copyWith(color: foreground),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The page's one primary action, at [AgoraTokens.primaryButtonMax].
class MerchantPrimaryButton extends ConsumerWidget {
  const MerchantPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isBusy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isBusy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: AgoraTokens.primaryButtonMax,
      child: ElevatedButton(
        onPressed: isBusy ? null : onPressed,
        style: ElevatedButton.styleFrom(
          // The page's one filled plum (redesign .ma-btn--primary).
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          disabledBackgroundColor: colorScheme.surfaceContainer,
          disabledForegroundColor: colorScheme.onSurfaceVariant,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(kMerchantControlRadius),
          ),
        ),
        child: isBusy
            ? SizedBox(
                width: AgoraTokens.icon19,
                height: AgoraTokens.icon19,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            : Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ref.localizedStyle(kMerchantControlStyle),
              ),
      ),
    );
  }
}

/// The bar and the step a save has reached. Lives beside the action it
/// belongs to, never at the top of a form the owner has scrolled away from.
class MerchantProgressLine extends ConsumerWidget {
  const MerchantProgressLine({
    super.key,
    required this.progress,
    required this.status,
  });

  /// Null or 0 renders an indeterminate bar.
  final double? progress;

  final String status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final value = progress;
    final hasValue = value != null && value > 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(AgoraTokens.r3),
          child: LinearProgressIndicator(
            value: hasValue ? value : null,
            minHeight: AgoraTokens.bar6,
            backgroundColor: colorScheme.surfaceContainer,
            valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
          ),
        ),
        if (status.isNotEmpty || hasValue) ...<Widget>[
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  status,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(kMerchantSmallStyle)
                      .copyWith(color: colorScheme.onSurface),
                ),
              ),
              if (hasValue) ...<Widget>[
                const SizedBox(width: kMerchantControlGap),
                Text(
                  '${(value * 100).toInt()}%',
                  style: AgoraTokens.numerals(kMerchantSmallStyle).copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                  textDirection: TextDirection.ltr,
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

/// A square glyph control in a header. Painted at [kMerchantTapMin], which is
/// also its hit area: white, with a control edge.
class MerchantIconButton extends StatelessWidget {
  const MerchantIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final Widget button = Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(kMerchantControlRadius),
          child: Ink(
            width: kMerchantTapMin,
            height: kMerchantTapMin,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(kMerchantControlRadius),
              border: Border.all(color: colorScheme.outline),
            ),
            // `Ink`, not a filled `Container`, so the press ripple draws over
            // the white fill rather than under it.
            child: Center(
              child: Icon(
                icon,
                size: AgoraTokens.icon20,
                color: onPressed == null
                    ? colorScheme.onSurfaceVariant
                    : colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );

    final message = tooltip;
    if (message == null) return button;
    return Tooltip(message: message, child: button);
  }
}

/// A form's one photo, as a plain field (2026-12-01, the simple product
/// forms): its label, the photo itself drawn large once there is one, and
/// [uploader] (a `MediaUploader`, whose full-width button is the tap target:
/// "Add photo", or "Change photo" once one is chosen) directly under it. No
/// panel and no explanatory note.
///
/// The preview reads what the uploader cached: [pickedPath] is a key into
/// `MediaUploaderHelper.getWebMedia` on the web and a file path elsewhere;
/// otherwise [storedUrl], the photo already on the row. Both are decoded at
/// the box ([coverDecodeWidth]; remote photos may be camera-sized). With
/// neither, no box is drawn: an empty frame that cannot be tapped would look
/// like the button. The picker is private to `MediaUploader`, so the box
/// itself cannot open it (a platform request).
class MerchantPhotoField extends StatelessWidget {
  const MerchantPhotoField({
    super.key,
    required this.label,
    required this.uploader,
    this.marker,
    this.pickedPath,
    this.storedUrl,
  });

  final String label;

  /// "Optional", beside the label.
  final String? marker;

  final Widget uploader;
  final String? pickedPath;
  final String? storedUrl;

  /// The preview's height: tall enough to see the product, short enough that
  /// the name field stays on a phone's first screen.
  static const double previewHeight = 180;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final picked = pickedPath;
    final stored = (storedUrl ?? '').trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        MerchantFieldHeading(label: label, marker: marker),
        if (picked != null || stored.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double width = constraints.maxWidth;
              final int? decode =
                  coverDecodeWidth(context, width, previewHeight);
              Widget placeholder() => ColoredBox(
                    color: colorScheme.surfaceContainer,
                    child: Center(
                      child: Icon(
                        Icons.image_rounded,
                        size: AgoraTokens.icon20,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );

              Widget image;
              if (picked != null) {
                if (kIsWeb) {
                  final bytes = MediaUploaderHelper.getWebMedia(picked);
                  image = bytes == null
                      ? placeholder()
                      : Image.memory(
                          bytes,
                          fit: BoxFit.cover,
                          cacheWidth: decode,
                          gaplessPlayback: true,
                          errorBuilder: (_, __, ___) => placeholder(),
                        );
                } else {
                  image = Image.file(
                    File(picked),
                    fit: BoxFit.cover,
                    cacheWidth: decode,
                    gaplessPlayback: true,
                    errorBuilder: (_, __, ___) => placeholder(),
                  );
                }
              } else {
                image = CachedNetworkImage(
                  imageUrl: stored,
                  fit: BoxFit.cover,
                  memCacheWidth: decode,
                  imageRenderMethodForWeb: remoteImageWebRender,
                  placeholder: (_, __) => placeholder(),
                  errorWidget: (_, __, ___) => placeholder(),
                );
              }

              return ExcludeSemantics(
                child: Container(
                  height: previewHeight,
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius:
                        BorderRadius.circular(kMerchantControlRadius),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: ClipRRect(
                    borderRadius:
                        BorderRadius.circular(kMerchantControlRadius),
                    child: SizedBox.expand(child: image),
                  ),
                ),
              );
            },
          ),
        ],
        uploader,
      ],
    );
  }
}
