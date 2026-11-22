// The store's own words and its opening hours (features 14 and 11), under the
// identity on 2b and on the card and About tab of 4b.
//
// HONESTY:
// - The description is `stores.description`, trimmed, and absent when blank.
// - No structured hours means no block here: `working_hours` stays verbatim in
//   the meta line (`storeMetaLine`). With structured hours, the free text is
//   dropped from that line so the hours are not said twice.
// - A status ("Open · closes 23:00") is claimed only when Cairo's offset is
//   known (`OpeningHours.statusAt`). Otherwise the block is headed "Working
//   Hours" and still shows the owner's weekly table, which is true whatever
//   the clock says.
//
// REFRESH: the status is re-read at each minute boundary while the block is
// visible. The owner's storefront is a kept tab in an `IndexedStack`, which is
// never disposed and is only paused through `TickerMode`, and `TickerMode`
// does not stop a `Timer`. So the timer runs only while `TickerMode` is on,
// and is cancelled when it goes off and on dispose.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../Models/opening_hours.dart';
import '../../../../Models/store.dart';
import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../l10n/app_localizations.dart';
import 'opening_status_text.dart';

/// 2b: the description, then the hours, between the identity row and the stat
/// tiles. Draws nothing when the store has neither.
class StoreProfileAboutBlock extends StatelessWidget {
  final StoreModel store;

  const StoreProfileAboutBlock({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final description = store.description.trim();
    final hours = store.openingHours;
    if (description.isEmpty && hours == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
        AgoraTokens.mobilePageInset,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (description.isNotEmpty)
            StoreDescriptionText(
              description: description,
              maxLines: 3,
              expandable: true,
            ),
          if (hours != null) StoreOpeningHoursBlock(hours: hours),
        ],
      ),
    );
  }
}

/// The store's description, clamped to [maxLines].
///
/// With [expandable], a "More" control appears only when the text really is
/// cut off, and opens it in place. Without it (4b's card) the full text is the
/// About tab's.
class StoreDescriptionText extends ConsumerStatefulWidget {
  final String description;
  final int maxLines;
  final bool expandable;

  const StoreDescriptionText({
    super.key,
    required this.description,
    required this.maxLines,
    this.expandable = false,
  });

  @override
  ConsumerState<StoreDescriptionText> createState() =>
      _StoreDescriptionTextState();
}

class _StoreDescriptionTextState extends ConsumerState<StoreDescriptionText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = ref
        .localizedStyle(AgoraTokens.body135)
        .copyWith(color: theme.colorScheme.onSurface);

    if (widget.expandable && _expanded) {
      return Text(widget.description, style: style);
    }

    final clamped = Text(
      widget.description,
      maxLines: widget.maxLines,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
    if (!widget.expandable) return clamped;

    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(
            text: widget.description,
            style: DefaultTextStyle.of(context).style.merge(style),
          ),
          maxLines: widget.maxLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          locale: Localizations.maybeLocaleOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final cutOff = painter.didExceedMaxLines;
        painter.dispose();
        if (!cutOff) return clamped;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            clamped,
            TextButton(
              onPressed: () => setState(() => _expanded = true),
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(44, 36),
                tapTargetSize: MaterialTapTargetSize.padded,
                foregroundColor: theme.colorScheme.primary,
              ),
              child: Text(
                ref.l((l) => l.more),
                style: ref.localizedStyle(AgoraTokens.label125),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The status line, and under it the weekly table.
///
/// [collapsible] (2b and 4b's card): the line is a 44-high control that shows
/// or hides the table. Otherwise (4b's About tab) the table is always shown.
class StoreOpeningHoursBlock extends ConsumerStatefulWidget {
  final OpeningHours hours;
  final bool collapsible;

  const StoreOpeningHoursBlock({
    super.key,
    required this.hours,
    this.collapsible = true,
  });

  @override
  ConsumerState<StoreOpeningHoursBlock> createState() =>
      _StoreOpeningHoursBlockState();
}

class _StoreOpeningHoursBlockState
    extends ConsumerState<StoreOpeningHoursBlock> {
  late bool _expanded = !widget.collapsible;
  Timer? _tick;
  bool _visible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.of(context);
    if (visible == _visible) return;
    _visible = visible;
    _tick?.cancel();
    _tick = null;
    // Becoming visible rebuilds anyway (a dependency changed), and the build
    // reads the clock, so the line is current the moment the tab returns.
    if (visible) _scheduleTick();
  }

  /// One timer at a time, due just after the next minute boundary.
  void _scheduleTick() {
    final now = DateTime.now();
    final untilNextMinute = Duration(
      seconds: 60 - now.second,
      milliseconds: 50 - now.millisecond,
    );
    _tick = Timer(untilNextMinute, () {
      _tick = null;
      if (!mounted || !_visible) return;
      setState(() {});
      _scheduleTick();
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _tick = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final status = widget.hours.statusAt(DateTime.now());
    final line = status == null ? null : openingStatusLineFor(status);
    final heading =
        line == null ? l10n.workingHours : openingStatusLineText(context, line);

    Widget header = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        children: <Widget>[
          if (line != null)
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                // The redesign's success role (`secondary`): deep green on
                // paper, mint on dark. `movementUp` is the dark-page mint
                // and nearly vanishes on a light page.
                color: line.isOpen
                    ? theme.colorScheme.secondary
                    : theme.colorScheme.onSurfaceVariant.withOpacity(0.6),
              ),
            )
          else
            Icon(
              Icons.schedule_rounded,
              size: AgoraTokens.icon17,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              heading,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.title14)
                  .copyWith(color: theme.colorScheme.onSurface),
            ),
          ),
          if (widget.collapsible)
            Icon(
              _expanded
                  ? Icons.expand_less_rounded
                  : Icons.expand_more_rounded,
              size: AgoraTokens.icon20,
              color: theme.colorScheme.onSurfaceVariant,
            ),
        ],
      ),
    );

    if (widget.collapsible) {
      header = Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(AgoraTokens.r8),
          onTap: () => setState(() => _expanded = !_expanded),
          child: header,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        header,
        if (_expanded)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 16, bottom: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                // Saturday first: the order the schema writes, and the Egyptian
                // week.
                for (final day in OpeningDay.values)
                  _OpeningDayRow(
                    day: day,
                    ranges: widget.hours.days[day] ?? const <OpeningRange>[],
                    isToday: status?.day == day,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// "Saturday   09:00–23:00", or the day's "Closed" / "Open 24 hours".
class _OpeningDayRow extends ConsumerWidget {
  final OpeningDay day;
  final List<OpeningRange> ranges;

  /// Today in Cairo, drawn bold. False when Cairo's offset is unknown.
  final bool isToday;

  const _OpeningDayRow({
    required this.day,
    required this.ranges,
    required this.isToday,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final weight = isToday ? FontWeight.w700 : FontWeight.w400;
    final color = isToday
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurfaceVariant;
    final textStyle = ref
        .localizedStyle(AgoraTokens.body13)
        .copyWith(color: color, fontWeight: weight);
    // Times keep Western digits and Roboto in both languages.
    final timeStyle = AgoraTokens.numerals(AgoraTokens.body13)
        .copyWith(color: color, fontWeight: weight);

    final Widget value;
    if (ranges.isEmpty) {
      value = Text(l10n.storeHoursClosed, style: textStyle);
    } else {
      value = Wrap(
        spacing: AgoraTokens.s10,
        runSpacing: 2,
        children: <Widget>[
          for (final range in ranges)
            range == OpeningRange.allDay
                ? Text(l10n.storeHoursOpen24h, style: textStyle)
                // Its own left-to-right run: inside an Arabic line the bidi
                // algorithm would otherwise print "23:00–09:00".
                : Text(
                    '${formatOpeningMinute(range.open)}–'
                    '${formatOpeningMinute(range.close)}',
                    textDirection: TextDirection.ltr,
                    style: timeStyle,
                  ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 96,
            child: Text(
              openingDayLabel(context, day, full: true),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: value),
        ],
      ),
    );
  }
}
