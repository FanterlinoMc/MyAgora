// CAFÉ FLOOR — the parts both floors are built from.
//
// The tablet floor (`cafe_floor_tablet.dart`) and the owner's phone floor
// (`cafe_floor_phone.dart`) are ONE floor in two postures, so every piece they
// share is here: the tile, the state badge, the zone heading, the late banner,
// the top-bar figure, the 44 px hit area and the words for the five states.
// Spec §I is explicit that the Arabic build is "the same components mirrored,
// never a separate screen", which is only true if there is one set of parts.
//
// COLOUR COMES FROM `CafePalette`, NEVER `AgoraTokens`. The café suite has its
// own warm palette (spec §3) because a barista should learn one set of colour
// meanings. `AgoraTokens` is still used here for SPACING and TYPE SCALE — the
// numbers, not the colours — so the café does not invent a second spacing
// system nobody maintains.
//
// RTL. The 5 px status stripe sits on the LEADING edge, which in Arabic is the
// right (spec §4, §I). That is a `Row` in a `Directionality`, not a mirrored
// copy: every inset here is `EdgeInsetsDirectional` and every alignment is
// `AlignmentDirectional`.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Widgets/cafe_palette.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/search_text.dart' show latinDigits;
import '../../l10n/app_localizations.dart';
import '../../ui/checkout/checkout_data.dart' show latinInt, localeCount;
import '../../ui/checkout/widgets/money_text.dart';
import '../servicescoffee_shop_service.dart'
    show PosOrderStatusBatchFailed, PosOrderStatusRejected;
import 'cafe_floor_core.dart';

// ── The one bridge between the two state enums ──────────────────────────────

/// [CafeState] (pure Dart, `cafe_floor_core.dart`) → [CafeTableState] (the
/// palette's, which imports Flutter). Same five members, same order; this is
/// the ONE place the two meet.
CafeTableState cafeTableStateOf(CafeState state) {
  switch (state) {
    case CafeState.outOfOrder:
      return CafeTableState.outOfOrder;
    case CafeState.late:
      return CafeTableState.late;
    case CafeState.occupied:
      return CafeTableState.occupied;
    case CafeState.reserved:
      return CafeTableState.reserved;
    case CafeState.available:
      return CafeTableState.available;
  }
}

/// What a state is called, in the reader's language (spec §4: one vocabulary
/// on every surface).
String cafeStateWord(AppLocalizations l10n, CafeState state) {
  switch (state) {
    case CafeState.outOfOrder:
      return l10n.outOfOrder;
    case CafeState.late:
      return l10n.cafeStateLate;
    case CafeState.occupied:
      return l10n.occupied;
    case CafeState.reserved:
      return l10n.reserved;
    case CafeState.available:
      return l10n.available;
  }
}

/// "Table 12", or the honest fallback when a row carries no number.
String cafeTableName(AppLocalizations l10n, CafeFloorTable table) =>
    table.tableNumber.trim().isEmpty
        ? l10n.posFloorUnnumbered
        : l10n.posFloorTableNumber(table.tableNumber);

// ── Arabic type, the café's own rule (spec §I, §3.2, §9) ────────────────────
//
// `AgoraTokens.arabic` takes 2 px OFF every localised style and pins 1.45.
// That is the shopper app's rule and §I asks for the opposite on a café
// surface: "Alexandria at a slightly larger optical size and looser line
// height (1.4–1.7 vs 1.2–1.5)". `AgoraTokens` is the lead's file, so the café
// keeps its own rule in these two helpers instead of editing it. The wall
// already did this privately (`_wallProse` clamps back up to 15 px); these are
// the same move, named once, for the surfaces a barista reads at arm's length.

/// The café's text roles, on the MyAgora redesign's readability floor
/// (`docs/design/redesign/BRIEF.md`, Part 1: body at least 16 px, secondary
/// text at least 14 px; `shared/tokens.css` `--fs-body` / `--fs-small` /
/// `--fs-label`). They replace `AgoraTokens.body135` / `label115`–`label13` /
/// `eyebrow11` on every café staff and guest surface, which put a barista's
/// labels at 11.5 px (9.5 in Arabic).
///
/// Always render them through [cafeProse] (or [cafeFigured] for a figure in a
/// phrase), never `ref.localizedStyle`: that takes 2 px off in Arabic and would
/// put every role back under the floor. `const` on purpose — many call sites
/// sit inside `const` widgets.
///
/// Not used on the wall display (its own 15 px floor, `_wallProse`), the
/// slip's monospace columns (`cafeSlipMono`) or the big numerals.
abstract final class CafeType {
  /// Prose: item names, descriptions, dialog bodies, empty states, inputs.
  static const TextStyle body =
      TextStyle(fontSize: 16, fontWeight: FontWeight.w400, height: 1.5);

  /// Secondary text: metadata lines under a heading or row.
  static const TextStyle small =
      TextStyle(fontSize: 14, fontWeight: FontWeight.w400, height: 1.5);

  /// Labels: chips, badges, captions, the currency word beside a figure.
  static const TextStyle label =
      TextStyle(fontSize: 14, fontWeight: FontWeight.w600);

  /// Section eyebrows. The redesign has no 11 px caps tier; an eyebrow is a
  /// 14 px label with a little tracking (cleared in Arabic by [cafeProse]).
  static const TextStyle eyebrow =
      TextStyle(fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 0.5);

  /// A full-size button's label (`.ma-btn`: 16 px, semibold).
  static const TextStyle button =
      TextStyle(fontSize: 16, fontWeight: FontWeight.w600, height: 1.3);
}

/// Café prose in the reader's language: the Arabic face at the LATIN step, not
/// 2 px under it, with the line box opened into §I's 1.4–1.7.
///
/// Where this matters: `ref.localizedStyle` takes 2 px off in Arabic, so a
/// [CafeType] role rendered through it would fall under the 14 px floor. Every
/// café text role goes through here (or [cafeFigured]) for that reason.
TextStyle cafeProse(WidgetRef ref, TextStyle base) {
  final styled = ref.localizedStyle(base);
  if (!ref.isArabic) return styled;
  return styled.copyWith(
    fontSize: base.fontSize,
    letterSpacing: 0,
    height: _cafeArabicLeading(base.height),
  );
}

/// A figure that sits inside a LOCALISED PHRASE — "Table 12", "5 min", "2 PM"
/// — rather than on its own.
///
/// [cafeNumerals] pins the style to the heading face (`AgoraTokens.numerals`,
/// Readex Pro since the redesign). That is right for a bare figure
/// (`latinInt(count)`) and wrong for a phrase in Arabic: the body face
/// (IBM Plex Sans Arabic, `main.dart`) carries the Arabic WORD beside the
/// digits. **Western digits are a property of the string here, not of the
/// family** — every figure on a café surface already goes through
/// `latinInt` / `latinPrice` / `latinDigits` — so the body face keeps them
/// Western on its own and §I's "Western digits" rule survives intact.
///
/// It also clears the tracking. Several of these phrases carry
/// `letterSpacing: -1` to tighten a big Latin table number; on Arabic any
/// tracking breaks the cursive joins (CLAUDE.md), and a negative one closes
/// them into a blur.
TextStyle cafeFigured(WidgetRef ref, TextStyle base) {
  if (!ref.isArabic) return cafeNumerals(base);
  return base.copyWith(
    letterSpacing: 0,
    height: _cafeArabicLeading(base.height),
  );
}

/// [height] clamped into §I's Arabic band. A null or `1` leading — which every
/// big café numeral carries, because Roboto sits happily in its own em — is
/// what clips Alexandria's taller line box on the 112 px tile (§9's check).
double _cafeArabicLeading(double? height) {
  if (height == null || height < 1.4) return 1.4;
  return height > 1.7 ? 1.7 : height;
}

/// A clock time, in Western digits in both languages (spec §I).
///
/// `MaterialLocalizations` cannot drift from the locale the tree is rendering,
/// but its Arabic gives Arabic-Indic digits, so the result goes through
/// `latinDigits` — the same treatment order dates already get.
String cafeClockTime(BuildContext context, DateTime moment) => latinDigits(
      MaterialLocalizations.of(context).formatTimeOfDay(
        TimeOfDay.fromDateTime(moment.toLocal()),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      ),
    );

/// Today's date for the top bar, Western digits.
String cafeFullDate(BuildContext context, DateTime moment) =>
    latinDigits(MaterialLocalizations.of(context).formatFullDate(moment));

// `cafeMenuUri` lived here until café pass 1 (2026-09-21): "Seat guests",
// "New tab" and "Another round" pushed staff into the GUEST menu with it. They
// open the till now (`cafeTillOpener`, `cafe_till_providers.dart`), and it had
// no caller left.

/// The word for a tab's MAKING status, or null when there is nothing to say
/// beyond "occupied" (café pass 1, 2026-09-21).
///
/// Only the two statuses a barista sets are named — `preparing` and `ready`,
/// written by the status step on the table detail and the till — because those
/// are the ones that change what someone does next. A placed or received tab
/// is simply occupied, and a closed one is not on the floor at all. The words
/// are the till's own (`posStatus*`), the same ones the guest's status page
/// prints, so the floor, the till and the guest name one state one way.
String? cafeTabStatusWord(AppLocalizations l10n, String status) {
  switch (status.trim().toLowerCase()) {
    case 'preparing':
      return l10n.posStatusPreparing;
    case 'ready':
      return l10n.posStatusReady;
    default:
      return null;
  }
}

/// Why a round refused to move, in words. Delegates to the till's own mapper
/// for the codes both share, and names the two that only `pos_set_round_state`
/// can answer.
String cafeRoundErrorMessage(
  AppLocalizations l10n,
  Object error, {
  required String fallback,
}) {
  final cause = error is PosOrderStatusBatchFailed ? error.firstError : error;
  if (cause is PosOrderStatusRejected) {
    switch (cause.code) {
      case 'round_finalized':
      case 'order_finalized':
        return l10n.posStatusErrorClosed;
      case 'store_only':
      case 'unauthorized':
        return l10n.posStatusErrorStoreOnly;
      case 'tab_not_round_based':
        return l10n.cafeRoundsNotOnBody;
    }
  }
  return fallback;
}

// ── Surface and chrome ──────────────────────────────────────────────────────

/// Wraps a café surface in the warm palette. Every café screen starts here, so
/// a descendant built from `colorScheme` lands on café colours rather than the
/// shopper app's navy.
class CafeSurface extends StatelessWidget {
  const CafeSurface({super.key, required this.child, this.palette});

  final Widget child;
  final CafePalette? palette;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: cafeTheme(
        Theme.of(context),
        palette: palette ?? CafePalette.warm,
      ),
      child: Builder(builder: (context) => child),
    );
  }
}

/// One message, in the café's own colours.
void cafeSay(
  BuildContext context,
  WidgetRef ref,
  String message, {
  bool bad = false,
}) {
  final palette = CafePalette.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: bad ? palette.alarm : palette.dark,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(CafeMetrics.radiusControl),
        ),
        content: Text(
          message,
          style: cafeProse(ref, CafeType.label).copyWith(
                color: bad ? palette.onAlarm : palette.card,
              ),
        ),
      ),
    );
}

/// The §9 accessibility floor: a control drawn below 44 px keeps its visual
/// box and gets a 44 px hit area around it.
class CafeHitArea extends StatelessWidget {
  const CafeHitArea({
    super.key,
    required this.child,
    this.onTap,
    this.minimum = CafeMetrics.minTapTarget,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double minimum;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusChip),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: minimum,
            minHeight: minimum,
          ),
          child: Center(widthFactor: 1, heightFactor: 1, child: child),
        ),
      ),
    );
  }
}

/// A café button. One shape for the whole suite: dark for the primary job,
/// hairline-outlined for the rest, and DISABLED WITH A REASON where the server
/// has no path yet — never a control that silently does nothing.
class CafeButton extends ConsumerWidget {
  const CafeButton({
    super.key,
    required this.label,
    this.onPressed,
    this.tone = CafeButtonTone.quiet,
    this.icon,
    this.disabledReason,
    this.expand = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final CafeButtonTone tone;
  final IconData? icon;

  /// Shown as the tooltip and the semantic hint when [onPressed] is null.
  /// A disabled café action always says why.
  final String? disabledReason;

  final bool expand;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final enabled = onPressed != null;

    late final Color ground;
    late final Color ink;
    late final Color? border;
    switch (tone) {
      // The redesign's one primary action per view, in the café's accent
      // (`c-accent`: "primary action, Send to the bar"). Card on accent
      // measures 4.6:1.
      case CafeButtonTone.primary:
      case CafeButtonTone.accent:
        ground = palette.accent;
        ink = palette.card;
        border = null;
        break;
      // `c-dark`: the spec's money-ending fill (what was "Close · cash", now
      // Take payment) and the chosen chip in a set (category, option, method).
      case CafeButtonTone.dark:
      case CafeButtonTone.selected:
        ground = palette.dark;
        ink = palette.card;
        border = null;
        break;
      case CafeButtonTone.alarm:
        ground = palette.alarm;
        ink = palette.onAlarm;
        border = null;
        break;
      case CafeButtonTone.quiet:
        ground = Colors.transparent;
        ink = palette.inkSecondary;
        border = palette.hairline(0.18);
        break;
    }

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (icon != null) ...<Widget>[
          Icon(icon, size: AgoraTokens.icon19, color: ink.withValues(alpha: enabled ? 1 : 0.45)),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: cafeProse(ref, compact ? CafeType.label : CafeType.button)
                .copyWith(color: ink.withValues(alpha: enabled ? 1 : 0.45)),
          ),
        ),
      ],
    );

    final button = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: CafeMetrics.minTapTarget),
      child: Material(
        color: enabled ? ground : ground.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(CafeMetrics.radiusCta),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(CafeMetrics.radiusCta),
          child: Container(
            padding: EdgeInsetsDirectional.symmetric(
              horizontal: compact ? AgoraTokens.s14 : AgoraTokens.s18,
              vertical: AgoraTokens.s10,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(CafeMetrics.radiusCta),
              border: border == null
                  ? null
                  : Border.all(color: border, width: AgoraTokens.hairlineWidth),
            ),
            child: content,
          ),
        ),
      ),
    );

    final sized = expand ? SizedBox(width: double.infinity, child: button) : button;
    final reason = disabledReason;
    if (enabled || reason == null || reason.isEmpty) return sized;
    return Tooltip(
      message: reason,
      child: Semantics(hint: reason, child: sized),
    );
  }
}

/// [primary] and [accent] draw the same accent fill: the one primary action in
/// a view. [dark] is the spec's `c-dark` action fill (Take payment, beside the
/// accent Another round). [selected] is the chosen member of a chip set, kept
/// apart from [primary] so a selected chip never reads as the view's action.
/// Every other action in a view is [quiet].
enum CafeButtonTone { primary, accent, dark, selected, alarm, quiet }

// ── The state badge ─────────────────────────────────────────────────────────

/// A table's state, as the badge the spec draws (§4).
///
/// Filled for the two states that must read across a room — occupied and late
/// — outlined for the rest. The LATE badge shows the minute count rather than
/// a word, and the word still appears in the late banner, so no information is
/// carried by colour alone (§9).
class CafeStateBadge extends ConsumerWidget {
  const CafeStateBadge({
    super.key,
    required this.state,
    this.waitedMinutes,
    this.compact = false,
  });

  final CafeState state;

  /// Minutes on the bar, for the late badge.
  final int? waitedMinutes;

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final style = palette.styleFor(cafeTableStateOf(state));

    final minutes = waitedMinutes;
    final isCountBadge = state == CafeState.late && minutes != null;

    final Widget label = isCountBadge
        ? Text(
            l10n.cafeMinutesShort(latinInt(minutes)),
            maxLines: 1,
            // A PHRASE, not a figure: "5 min" / "5 دقيقة". [cafeFigured] keeps
            // Alexandria on the word and the digits Western.
            style: cafeFigured(
              ref,
              TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                height: 1.2,
                color: palette.onAlarm,
              ),
            ),
          )
        : Text(
            cafeStateWord(l10n, state),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: cafeProse(ref, CafeType.label)
                .copyWith(
                  color: style.filled ? palette.card : style.badgeInk,
                ),
          );

    return Container(
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: style.filled ? style.stripe : null,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusBadge),
        border: style.filled
            ? null
            : Border.all(
                color: style.badgeInk.withValues(alpha: 0.55),
                width: AgoraTokens.hairlineWidth,
              ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (state == CafeState.outOfOrder) ...<Widget>[
            Icon(
              Icons.do_not_disturb_on,
              size: compact ? 12 : 14,
              color: style.badgeInk,
            ),
            const SizedBox(width: 4),
          ],
          Flexible(child: label),
        ],
      ),
    );
  }
}

// ── The tile ────────────────────────────────────────────────────────────────

/// One table on the floor (spec §5A).
///
/// 172 × 128 on a tablet and 102 high in a 2-up grid on a phone — as MINIMUMS,
/// never fixed heights (§10). The whole tile opens the table detail; "Seat
/// guests" starts a tab without going through the panel first.
class CafeTableTile extends ConsumerWidget {
  const CafeTableTile({
    super.key,
    required this.table,
    required this.state,
    required this.now,
    required this.onOpen,
    required this.onSeat,
    this.compact = false,
  });

  final CafeFloorTable table;
  final CafeState state;
  final DateTime now;
  final VoidCallback onOpen;
  final VoidCallback onSeat;

  /// The phone's 2-up grid: smaller type, a 4 px stripe, a shorter minimum.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    final sentAt = table.oldestUnservedSentAt;
    final waited = sentAt == null ? null : cafeWaitedMinutes(sentAt, now);
    final outOfOrder = state == CafeState.outOfOrder;
    final isLate = state == CafeState.late;

    final body = Padding(
      padding: EdgeInsetsDirectional.all(compact ? AgoraTokens.s10 : 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text(
                  table.tableNumber.trim().isEmpty
                      ? l10n.posFloorUnnumbered
                      : table.tableNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  // The unnumbered branch is a SENTENCE ("طاولة بلا رقم"), so
                  // this cannot be `cafeNumerals`: it would set Roboto and a
                  // −1 track on Arabic cursive, and `height: 1` is exactly the
                  // line box §9 says must not clip.
                  style: cafeFigured(
                    ref,
                    TextStyle(
                      fontSize: compact ? 24 : 30,
                      fontWeight: FontWeight.w900,
                      height: 1,
                      letterSpacing: compact ? 0 : -1,
                      color: palette.ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              CafeStateBadge(
                state: state,
                waitedMinutes: waited,
                compact: compact,
              ),
            ],
          ),
          const SizedBox(height: 4),
          _TileMeta(table: table, compact: compact),
          SizedBox(height: compact ? 6 : AgoraTokens.s10),
          _TileFoot(
            table: table,
            state: state,
            waitedMinutes: waited,
            compact: compact,
            onSeat: onSeat,
          ),
        ],
      ),
    );

    final stripeWidth =
        compact ? CafeMetrics.stripePhone : CafeMetrics.stripeTablet;
    final style = palette.styleFor(cafeTableStateOf(state));

    Widget tile = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: compact
            ? CafeMetrics.minFloorTilePhoneGrid
            : CafeMetrics.minFloorTileTablet,
      ),
      child: Material(
        color: palette.card,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
              border: outOfOrder
                  ? null
                  : Border.all(
                      color: isLate ? palette.alarm : palette.hairline(0.13),
                      width: isLate ? 2 : AgoraTokens.hairlineWidth,
                    ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // The status stripe, on the LEADING edge — the trailing edge
                  // in Arabic, because this is a `Row` under `Directionality`.
                  SizedBox(
                    width: stripeWidth,
                    child: ColoredBox(color: style.stripe),
                  ),
                  Expanded(child: body),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (outOfOrder) {
      // Dashed border and the card at 50 % (§4). Drawn, not faked with a grey:
      // the reader must see it is a different KIND of tile, not a dim one.
      tile = Opacity(
        opacity: 0.5,
        child: CustomPaint(
          foregroundPainter: _DashedBorderPainter(
            color: palette.inkDim,
            radius: CafeMetrics.radiusCard,
          ),
          child: tile,
        ),
      );
    } else if (isLate) {
      // The 4 px halo (§4).
      tile = Container(
        decoration: BoxDecoration(
          borderRadius:
              BorderRadius.circular(CafeMetrics.radiusCard + 4),
          color: palette.alarm.withValues(alpha: 0.13),
        ),
        padding: const EdgeInsetsDirectional.all(4),
        child: tile,
      );
    }

    return Semantics(
      container: true,
      label: '${cafeTableName(l10n, table)} · ${cafeStateWord(l10n, state)}',
      child: tile,
    );
  }
}

/// Seats and zone — and only the halves that exist.
class _TileMeta extends ConsumerWidget {
  const _TileMeta({required this.table, required this.compact});

  final CafeFloorTable table;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final seats = table.seats;
    final parts = <String>[
      if (seats != null && seats > 0)
        l10n.posFloorSeatsCount(localeCount(context, seats)),
      if (table.zone.trim().isNotEmpty) table.zone.trim(),
    ];
    if (parts.isEmpty) return const SizedBox.shrink();
    return Text(
      parts.join(' · '),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: cafeProse(ref, CafeType.label)
          .copyWith(color: palette.inkMuted),
    );
  }
}

/// The tile foot, one per state (spec §4's last column).
class _TileFoot extends ConsumerWidget {
  const _TileFoot({
    required this.table,
    required this.state,
    required this.waitedMinutes,
    required this.compact,
    required this.onSeat,
  });

  final CafeFloorTable table;
  final CafeState state;
  final int? waitedMinutes;
  final bool compact;
  final VoidCallback onSeat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final tab = table.tab;

    switch (state) {
      case CafeState.available:
        return CafeButton(
          label: l10n.cafeSeatGuests,
          tone: CafeButtonTone.quiet,
          compact: true,
          expand: true,
          onPressed: onSeat,
        );

      case CafeState.outOfOrder:
        final reason = table.outOfOrderReason?.trim() ?? '';
        return Text(
          reason.isEmpty ? l10n.cafeOutOfOrderNoReason : reason,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: cafeProse(ref, CafeType.label)
              .copyWith(color: palette.inkDim),
        );

      case CafeState.reserved:
        // Spec §4 wants "name + time held" here. `tables` records neither —
        // there is no reservation entity — so nothing is drawn rather than a
        // placeholder name. Reported as a gap.
        return const SizedBox.shrink();

      case CafeState.late:
        final minutes = waitedMinutes ?? 0;
        return Text(
          l10n.cafeWaitingMinutes(minutes, latinInt(minutes)),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: cafeProse(ref, CafeType.label)
              .copyWith(color: palette.alarm, fontWeight: FontWeight.w700),
        );

      case CafeState.occupied:
        if (tab == null) return const SizedBox.shrink();
        final rounds = tab.roundsInOrder;
        final latest = rounds.isEmpty ? null : rounds.last;
        final allServed = rounds.where((r) => !r.isCancelled).isNotEmpty &&
            rounds.where((r) => !r.isCancelled).every((r) => r.isServed);
        // Preparing / Ready lead when staff have set one: it is the fact that
        // tells a runner where to go next (café pass 1).
        final making = allServed ? null : cafeTabStatusWord(l10n, tab.status);
        return Row(
          children: <Widget>[
            Expanded(
              child: MoneyText(
                amount: tab.totalDue,
                numeralStyle: AgoraTokens.numeral19,
                currencyStyle: CafeType.label,
                color: palette.priceInk,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                making ??
                    (latest == null
                        ? ''
                        : latest.source == CafeRoundSource.qr
                            ? l10n.cafeOrderedByQr
                            : allServed
                                ? l10n.cafeServed
                                : latest.synthetic
                                    ? ''
                                    : l10n.cafeRoundNumber(latinInt(latest.number))),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: cafeProse(ref, CafeType.label).copyWith(
                  color: making != null ? palette.accentDeep : palette.inkMuted,
                  fontWeight: making != null ? FontWeight.w700 : null,
                ),
              ),
            ),
          ],
        );
    }
  }
}

/// The dashed card border an out-of-order table wears (§4).
class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(radius),
        ),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + 5, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + 4;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

// ── Zones ───────────────────────────────────────────────────────────────────

/// A zone band's heading: the name, a hairline rule, and the right-hand
/// "n of m seated" count (spec §5A).
class CafeZoneHeading extends ConsumerWidget {
  const CafeZoneHeading({
    super.key,
    required this.band,
    required this.showMoney,
  });

  final CafeZoneBand band;

  /// `stores.show_zone_revenue` — off by default on a shared counter tablet.
  final bool showMoney;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AgoraTokens.s10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Text(
            band.isUnzoned ? l10n.cafeZoneUnzoned : band.zone,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.title15)
                .copyWith(color: palette.ink),
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Container(
              height: AgoraTokens.hairlineWidth,
              color: palette.hairline(0.10),
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          if (showMoney) ...<Widget>[
            MoneyText(
              amount: band.openMoney,
              numeralStyle: AgoraTokens.numeral19,
              currencyStyle: CafeType.label,
              color: palette.priceInk,
            ),
            const SizedBox(width: AgoraTokens.s10),
          ],
          Text(
            l10n.cafeZoneSeated(
              latinInt(band.seatedCount),
              latinInt(band.tableCount),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: cafeProse(ref, CafeType.label)
                .copyWith(color: palette.inkMuted),
          ),
        ],
      ),
    );
  }
}

/// The phone's zone chip: the same band, as a filter (spec §5A).
class CafeZoneChip extends ConsumerWidget {
  const CafeZoneChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final count = this.count;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: CafeMetrics.minTapTarget),
      child: Material(
        color: selected ? palette.dark : palette.card,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusChip),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(CafeMetrics.radiusChip),
          child: Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s14,
              vertical: AgoraTokens.s10,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(CafeMetrics.radiusChip),
              border: selected
                  ? null
                  : Border.all(
                      color: palette.hairline(0.16),
                      width: AgoraTokens.hairlineWidth,
                    ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: cafeProse(ref, CafeType.label).copyWith(
                        color: selected ? palette.card : palette.inkSecondary,
                      ),
                ),
                if (count != null) ...<Widget>[
                  const SizedBox(width: 6),
                  Text(
                    latinInt(count),
                    style: cafeNumerals(
                      TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        height: 1.2,
                        color: selected
                            ? palette.card.withValues(alpha: 0.8)
                            : palette.inkMuted,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Top bar figures ─────────────────────────────────────────────────────────

/// One figure in the top bar: a label and a number, or a label and money.
class CafeMetric extends ConsumerWidget {
  const CafeMetric({
    super.key,
    required this.label,
    this.value,
    this.money,
    this.alarming = false,
  });

  final String label;
  final String? value;
  final double? money;
  final bool alarming;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final money = this.money;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: cafeProse(ref, CafeType.label)
              .copyWith(color: palette.inkDim),
        ),
        const SizedBox(height: 2),
        if (money != null)
          MoneyText(
            amount: money,
            numeralStyle: AgoraTokens.numeral19,
            currencyStyle: CafeType.label,
            color: palette.priceInk,
          )
        else
          Text(
            value ?? '',
            maxLines: 1,
            style: cafeNumerals(
              TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                height: 1.2,
                color: alarming ? palette.alarm : palette.ink,
              ),
            ),
          ),
      ],
    );
  }
}

/// One of the state counts in the top bar: a dot in the state's colour, the
/// word, and the number. Never colour alone (§9).
class CafeStateCount extends ConsumerWidget {
  const CafeStateCount({super.key, required this.state, required this.count});

  final CafeState state;
  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final style = palette.styleFor(cafeTableStateOf(state));

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: style.stripe, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          latinInt(count),
          style: cafeNumerals(
            TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              height: 1.2,
              color: state == CafeState.late ? palette.alarm : palette.ink,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          cafeStateWord(l10n, state),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: cafeProse(ref, CafeType.label)
              .copyWith(color: palette.inkMuted),
        ),
      ],
    );
  }
}

// ── The late banner ─────────────────────────────────────────────────────────

/// The late banner (spec §5A): the table, its items, the time it was ordered,
/// and two actions — Open the tab, Mark served.
///
/// A minimum of 52 px, never a fixed 52 (§10). Both actions are drawn small
/// and carry a 44 px hit area (§9). "Mark served" is DISABLED, with its reason,
/// wherever there is no real round to stamp: `cafe_rounds` is not applied, so
/// there is nothing for `pos_set_round_state` to mark.
class CafeLateBanner extends ConsumerWidget {
  const CafeLateBanner({
    super.key,
    required this.table,
    required this.now,
    required this.onOpenTab,
    required this.onMarkServed,
    this.markServedReason,
    this.asCard = false,
  });

  final CafeFloorTable table;
  final DateTime now;
  final VoidCallback onOpenTab;

  /// Null disables the action; [markServedReason] then says why.
  final VoidCallback? onMarkServed;
  final String? markServedReason;

  /// The phone draws the same banner as a 14 px-radius card inside the scroll.
  final bool asCard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    final sentAt = table.oldestUnservedSentAt;
    final minutes = sentAt == null ? 0 : cafeWaitedMinutes(sentAt, now);
    final items = _itemSummary(table);

    final line = <String>[
      cafeTableName(l10n, table),
      if (items.isNotEmpty) items,
      if (sentAt != null) l10n.cafeOrderedAt(cafeClockTime(context, sentAt)),
    ].join(' · ');

    return Container(
      constraints: const BoxConstraints(minHeight: CafeMetrics.minLateBanner),
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.s14,
        AgoraTokens.s10,
        AgoraTokens.s10,
        AgoraTokens.s10,
      ),
      decoration: BoxDecoration(
        color: palette.alarm,
        borderRadius:
            BorderRadius.circular(asCard ? CafeMetrics.radiusCard - 1 : CafeMetrics.radiusControl),
      ),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        runSpacing: AgoraTokens.s10,
        spacing: AgoraTokens.s10,
        children: <Widget>[
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  l10n.cafeWaitingMinutes(minutes, latinInt(minutes)),
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: palette.onAlarm),
                ),
                const SizedBox(height: 2),
                Text(
                  line,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: cafeProse(ref, CafeType.label)
                      .copyWith(color: palette.alarmInkSecondary),
                ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              CafeHitArea(
                onTap: onOpenTab,
                semanticLabel: l10n.cafeOpenTheTab,
                child: _BannerAction(
                  label: l10n.cafeOpenTheTab,
                  ink: palette.onAlarm,
                  enabled: true,
                ),
              ),
              const SizedBox(width: 4),
              Tooltip(
                message: onMarkServed == null ? (markServedReason ?? '') : '',
                child: CafeHitArea(
                  onTap: onMarkServed,
                  semanticLabel: l10n.cafeMarkServed,
                  child: _BannerAction(
                    label: l10n.cafeMarkServed,
                    ink: palette.onAlarm,
                    enabled: onMarkServed != null,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// What the table is waiting for, in its own words: the lines of the rounds
  /// still on the bar. Never invented — an empty tab prints nothing.
  String _itemSummary(CafeFloorTable table) {
    final tab = table.tab;
    if (tab == null) return '';
    final names = <String>[];
    for (final round in tab.roundsInOrder) {
      if (!round.isOnTheBar) continue;
      for (final line in round.lines) {
        final name = line.name.trim();
        if (name.isEmpty) continue;
        names.add(line.quantity > 1 ? '${latinInt(line.quantity)}× $name' : name);
        if (names.length >= 3) return names.join(', ');
      }
    }
    return names.join(', ');
  }
}

class _BannerAction extends ConsumerWidget {
  const _BannerAction({
    required this.label,
    required this.ink,
    required this.enabled,
  });

  final String label;
  final Color ink;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.s10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(CafeMetrics.radiusChip),
        border: Border.all(
          color: ink.withValues(alpha: enabled ? 0.55 : 0.25),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: cafeProse(ref, CafeType.label).copyWith(
              color: ink.withValues(alpha: enabled ? 1 : 0.45),
            ),
      ),
    );
  }
}
