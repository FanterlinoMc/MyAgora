// Structured weekly opening hours: `stores.opening_hours` (feature 11).
//
// The schema, version 1, is backend's `supabase/migrations/
// 20260916_store_opening_hours.sql` ("Client contract B",
// docs/engineering/reports/backend.md, 2026-09-16):
//
//   {"v":1,"tz":"Africa/Cairo","days":{"sat":[["09:00","23:00"]], ... all seven}}
//
// * NULL (or a database without the column): no structured hours. Never claim
//   open or closed; show `working_hours` as today. [OpeningHours.tryParse]
//   returns null, and so does [OpeningHours.statusAt] when Cairo's offset is
//   not known for the instant.
// * `[]`: closed that day.
// * A range whose close is earlier than its open runs past midnight into the
//   next day. `24:00` is the end of the day. All day is `["00:00","24:00"]`.
//
// [OpeningHours.checkJson] mirrors `public.store_opening_hours_is_valid` rule
// for rule, so a value that passes here is not refused with 23514.
//
// Pure Dart with no imports at all, so it can be copied to a temp dir and run
// with `dart run` (flutter test cannot load tests in this checkout).

/// The seven day keys, in the order the schema writes them.
enum OpeningDay { sat, sun, mon, tue, wed, thu, fri }

extension OpeningDayX on OpeningDay {
  /// The JSON key: `sat` ... `fri`.
  String get key => name;

  /// `DateTime.weekday` for this day (Monday 1 ... Sunday 7).
  int get dateTimeWeekday => const <int>[6, 7, 1, 2, 3, 4, 5][index];

  /// The day after this one.
  OpeningDay get next => OpeningDay.values[(index + 1) % 7];

  /// The day [days] after this one (negative goes back).
  OpeningDay plus(int days) => OpeningDay.values[(index + days) % 7];

  /// The day for a `DateTime.weekday` value (Monday 1 ... Sunday 7).
  static OpeningDay fromDateTimeWeekday(int weekday) =>
      OpeningDay.values[(weekday + 1) % 7];
}

/// Why a value is not a valid version-1 `opening_hours`. The first problem
/// found, in the order the SQL validator checks.
enum OpeningHoursIssue {
  notAnObject,
  wrongTopLevelKeys,
  badVersion,
  badTimeZone,
  daysNotAnObject,
  wrongDayKeys,
  dayNotAList,
  tooManyRanges,
  rangeNotAPair,
  badOpenTime,
  badCloseTime,
  openEqualsClose,
  overnightRangeNotLast,
  rangesUnsortedOrOverlapping,
}

/// Thrown by `StoreRepository` before it sends hours the server would refuse.
class InvalidOpeningHoursException implements Exception {
  final OpeningHoursIssue issue;
  const InvalidOpeningHoursException(this.issue);

  @override
  String toString() => 'InvalidOpeningHoursException: ${issue.name}';
}

/// `HH:MM` for a minute of the day. 1440 prints as `24:00`.
String formatOpeningMinute(int minute) {
  final h = (minute ~/ 60).toString().padLeft(2, '0');
  final m = (minute % 60).toString().padLeft(2, '0');
  return '$h:$m';
}

final RegExp _openPattern = RegExp(r'^([01][0-9]|2[0-3]):[0-5][0-9]$');
final RegExp _closePattern =
    RegExp(r'^(([01][0-9]|2[0-3]):[0-5][0-9]|24:00)$');

int _minuteOf(String hhmm) =>
    int.parse(hhmm.substring(0, 2)) * 60 + int.parse(hhmm.substring(3, 5));

/// One `[open, close]` range, in minutes since Cairo midnight.
class OpeningRange {
  /// 0 ... 1439.
  final int open;

  /// 0 ... 1440. Earlier than [open] means the range ends the next day.
  final int close;

  const OpeningRange(this.open, this.close);

  /// `["00:00","24:00"]`.
  static const OpeningRange allDay = OpeningRange(0, 1440);

  /// True when the range runs past midnight into the next day.
  bool get overnight => close < open;

  List<String> toJson() =>
      <String>[formatOpeningMinute(open), formatOpeningMinute(close)];

  @override
  bool operator ==(Object other) =>
      other is OpeningRange && other.open == open && other.close == close;

  @override
  int get hashCode => Object.hash(open, close);

  @override
  String toString() => '[${toJson().join('-')}]';
}

/// Immutable version-1 weekly hours.
class OpeningHours {
  static const int version = 1;
  static const String timeZone = 'Africa/Cairo';
  static const int maxRangesPerDay = 6;

  /// Every day is present; a closed day holds an empty list. Unmodifiable.
  final Map<OpeningDay, List<OpeningRange>> days;

  const OpeningHours._(this.days);

  /// Hours from [days]. A day left out is closed. Not validated: call
  /// [validate] before saving (the repository does).
  factory OpeningHours(Map<OpeningDay, List<OpeningRange>> days) {
    return OpeningHours._(Map<OpeningDay, List<OpeningRange>>.unmodifiable(
      <OpeningDay, List<OpeningRange>>{
        for (final day in OpeningDay.values)
          day: List<OpeningRange>.unmodifiable(
              days[day] ?? const <OpeningRange>[]),
      },
    ));
  }

  /// The value of `stores.opening_hours`, or null when [raw] is null or is not
  /// a valid version-1 value. Never throws: `StoreModel.fromMap` runs in many
  /// lists, and one bad row must not break them.
  static OpeningHours? tryParse(Object? raw) {
    if (raw == null || checkJson(raw) != null) return null;
    final json = raw as Map;
    final daysJson = json['days'] as Map;
    return OpeningHours(<OpeningDay, List<OpeningRange>>{
      for (final day in OpeningDay.values)
        day: <OpeningRange>[
          for (final range in daysJson[day.key] as List)
            OpeningRange(
              _minuteOf((range as List)[0] as String),
              _minuteOf(range[1] as String),
            ),
        ],
    });
  }

  /// Null when [raw] is a valid version-1 value, otherwise the first problem.
  /// The same rules, in the same order, as `store_opening_hours_is_valid`.
  /// (The SQL accepts NULL; a null [raw] is reported here as [notAnObject],
  /// because a null column is not a value to validate.)
  static OpeningHoursIssue? checkJson(Object? raw) {
    if (raw is! Map) return OpeningHoursIssue.notAnObject;
    if (raw.length != 3 ||
        !raw.containsKey('v') ||
        !raw.containsKey('tz') ||
        !raw.containsKey('days')) {
      return OpeningHoursIssue.wrongTopLevelKeys;
    }
    final v = raw['v'];
    if (v is! num || v != version) return OpeningHoursIssue.badVersion;
    if (raw['tz'] != timeZone) return OpeningHoursIssue.badTimeZone;

    final days = raw['days'];
    if (days is! Map) return OpeningHoursIssue.daysNotAnObject;
    if (days.length != 7) return OpeningHoursIssue.wrongDayKeys;

    for (final day in OpeningDay.values) {
      if (!days.containsKey(day.key)) return OpeningHoursIssue.wrongDayKeys;
      final ranges = days[day.key];
      if (ranges is! List) return OpeningHoursIssue.dayNotAList;
      if (ranges.length > maxRangesPerDay) {
        return OpeningHoursIssue.tooManyRanges;
      }

      int? prevOpen;
      int? prevClose;
      var prevOvernight = false;
      for (final range in ranges) {
        if (range is! List ||
            range.length != 2 ||
            range[0] is! String ||
            range[1] is! String) {
          return OpeningHoursIssue.rangeNotAPair;
        }
        final openText = range[0] as String;
        final closeText = range[1] as String;
        if (!_openPattern.hasMatch(openText)) {
          return OpeningHoursIssue.badOpenTime;
        }
        if (!_closePattern.hasMatch(closeText)) {
          return OpeningHoursIssue.badCloseTime;
        }
        final open = _minuteOf(openText);
        final close = _minuteOf(closeText);
        if (open == close) return OpeningHoursIssue.openEqualsClose;
        if (prevOvernight) return OpeningHoursIssue.overnightRangeNotLast;
        if (prevOpen != null && (open <= prevOpen || open < prevClose!)) {
          return OpeningHoursIssue.rangesUnsortedOrOverlapping;
        }
        prevOpen = open;
        prevClose = close;
        prevOvernight = close < open;
      }
    }
    return null;
  }

  /// Null when these hours may be saved, otherwise the first problem.
  OpeningHoursIssue? validate() => checkJson(toJson());

  /// The `stores.opening_hours` value, with every day key in schema order.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'v': version,
        'tz': timeZone,
        'days': <String, dynamic>{
          for (final day in OpeningDay.values)
            day.key: <List<String>>[
              for (final range in days[day]!) range.toJson(),
            ],
        },
      };

  /// True when no day has any range.
  bool get closedAllWeek => days.values.every((ranges) => ranges.isEmpty);

  /// Open or closed at Cairo wall-clock [day] and [minute] (0 ... 1439), and
  /// when that changes. Pure: no clock, no time zone.
  ///
  /// Open at day D, minute M when (contract B) a range of D has
  /// open <= M < close, or an overnight range of D has M >= open, or the
  /// previous day's overnight range has M < its close. The ranges are laid on
  /// one timeline from the day before to a week ahead and merged, so a
  /// `24:00` close followed by a `00:00` open the next day is one stretch,
  /// not a change.
  OpeningState stateAt({required OpeningDay day, required int minute}) {
    if (minute < 0 || minute >= 1440) {
      throw RangeError.range(minute, 0, 1439, 'minute');
    }

    // Offsets from `day`'s midnight, in minutes.
    final spans = <List<int>>[];
    for (var k = -1; k <= 7; k++) {
      for (final range in days[day.plus(k)]!) {
        final start = k * 1440 + range.open;
        final end = range.overnight
            ? (k + 1) * 1440 + range.close
            : k * 1440 + range.close;
        spans.add(<int>[start, end]);
      }
    }
    spans.sort((a, b) => a[0].compareTo(b[0]));

    final merged = <List<int>>[];
    for (final span in spans) {
      if (merged.isNotEmpty && span[0] <= merged.last[1]) {
        if (span[1] > merged.last[1]) merged.last[1] = span[1];
      } else {
        merged.add(<int>[span[0], span[1]]);
      }
    }

    for (final span in merged) {
      if (span[0] <= minute && minute < span[1]) {
        // Open for a whole week from now with no gap: open around the clock.
        if (span[1] - minute >= 7 * 1440) {
          return OpeningState._(isOpen: true, day: day, minute: minute);
        }
        return OpeningState._(
          isOpen: true,
          day: day,
          minute: minute,
          changeOffset: span[1],
        );
      }
    }
    for (final span in merged) {
      if (span[0] > minute) {
        return OpeningState._(
          isOpen: false,
          day: day,
          minute: minute,
          changeOffset: span[0],
        );
      }
    }
    // Closed every day of the week.
    return OpeningState._(isOpen: false, day: day, minute: minute);
  }

  /// Open or closed at [instant] in Cairo time, with the next change as a UTC
  /// instant. Null when Cairo's UTC offset is not known for [instant] (see
  /// [cairoUtcOffset]): then, as for a null column, claim nothing.
  OpeningStatus? statusAt(DateTime instant) {
    final utc = instant.toUtc();
    final offset = cairoUtcOffset(utc);
    if (offset == null) return null;

    // Cairo wall clock, carried in a UTC DateTime so no device zone applies.
    final wall = utc.add(offset);
    final day = OpeningDayX.fromDateTimeWeekday(wall.weekday);
    final minute = wall.hour * 60 + wall.minute;
    final state = stateAt(day: day, minute: minute);

    DateTime? nextChangeUtc;
    if (state.changeOffset != null) {
      final midnight = DateTime.utc(wall.year, wall.month, wall.day);
      final changeWall = midnight.add(Duration(minutes: state.changeOffset!));
      nextChangeUtc = cairoWallToUtc(changeWall);
    }

    return OpeningStatus(
      isOpen: state.isOpen,
      day: day,
      minute: minute,
      cairoOffset: offset,
      nextChangeUtc: nextChangeUtc,
      nextChangeDay: state.nextChangeDay,
      nextChangeMinute: state.nextChangeMinute,
    );
  }

  @override
  bool operator ==(Object other) {
    if (other is! OpeningHours) return false;
    for (final day in OpeningDay.values) {
      final a = days[day]!;
      final b = other.days[day]!;
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (a[i] != b[i]) return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(<Object>[
        for (final day in OpeningDay.values) ...days[day]!,
        for (final day in OpeningDay.values) days[day]!.length,
      ]);
}

/// The pure result of [OpeningHours.stateAt], in Cairo wall-clock terms.
class OpeningState {
  final bool isOpen;

  /// The day and minute asked about.
  final OpeningDay day;
  final int minute;

  /// Minutes from [day]'s midnight to the next change, or null when nothing
  /// ever changes (open around the clock, or closed all week).
  final int? changeOffset;

  const OpeningState._({
    required this.isOpen,
    required this.day,
    required this.minute,
    this.changeOffset,
  });

  /// Wall-clock minutes until the next change (a DST switch in between is not
  /// counted; use [OpeningStatus.nextChangeUtc] for a real duration).
  int? get minutesUntilChange =>
      changeOffset == null ? null : changeOffset! - minute;

  /// The Cairo day of the next change. A `24:00` close reads as the next
  /// day at minute 0.
  OpeningDay? get nextChangeDay =>
      changeOffset == null ? null : day.plus(changeOffset! ~/ 1440);

  /// The Cairo minute of the day of the next change (0 ... 1439).
  int? get nextChangeMinute =>
      changeOffset == null ? null : changeOffset! % 1440;
}

/// [OpeningHours.statusAt]: open or closed now, in Cairo time.
class OpeningStatus {
  final bool isOpen;

  /// Cairo's weekday and minute of the day at the instant asked about.
  final OpeningDay day;
  final int minute;

  /// Cairo's UTC offset at that instant (2 or 3 hours).
  final Duration cairoOffset;

  /// When it next opens (if closed) or closes (if open), or null when it
  /// never changes: open around the clock, or closed every day.
  final DateTime? nextChangeUtc;

  /// The same change in Cairo wall-clock terms, for "closes 02:00" /
  /// "opens Sat 09:00". Print the minute with [formatOpeningMinute].
  final OpeningDay? nextChangeDay;
  final int? nextChangeMinute;

  const OpeningStatus({
    required this.isOpen,
    required this.day,
    required this.minute,
    required this.cairoOffset,
    this.nextChangeUtc,
    this.nextChangeDay,
    this.nextChangeMinute,
  });
}

// ── The status sentence (feature 11) ────────────────────────────────────────
//
// Which of the five sentences a store shows. Pure, so it is checked standalone;
// the words and the weekday name are chosen in
// `ui/pages/StoerViews/components/opening_status_text.dart`.

/// The five status sentences.
enum OpeningStatusVariant {
  /// "Open · closes 23:00"
  openClosesAt,

  /// "Closed · opens 09:00", later the same Cairo day.
  closedOpensAt,

  /// "Closed · opens Sat 09:00", on another day (or the same weekday a week
  /// on).
  closedOpensDayAt,

  /// "Open 24 hours": open, and nothing changes all week.
  open24Hours,

  /// "Closed": closed every day of the week.
  closed,
}

/// A chosen sentence and what fills it.
class OpeningStatusLine {
  final OpeningStatusVariant variant;

  /// `HH:MM` (Western digits) for the three "at" variants, else null.
  final String? time;

  /// The day it opens, for [OpeningStatusVariant.closedOpensDayAt] only.
  final OpeningDay? day;

  const OpeningStatusLine(this.variant, {this.time, this.day});

  bool get isOpen =>
      variant == OpeningStatusVariant.openClosesAt ||
      variant == OpeningStatusVariant.open24Hours;

  @override
  bool operator ==(Object other) =>
      other is OpeningStatusLine &&
      other.variant == variant &&
      other.time == time &&
      other.day == day;

  @override
  int get hashCode => Object.hash(variant, time, day);

  @override
  String toString() =>
      '${variant.name}${time == null ? '' : ' $time'}${day == null ? '' : ' ${day!.key}'}';
}

/// The sentence for [status].
///
/// "Same day" means the opening is later today: the same Cairo weekday AND a
/// later minute. A store open only on Saturdays, asked on Saturday after
/// closing, next opens on *next* Saturday, which reads "opens Sat 09:00", not
/// "opens 09:00". A close is always given without a day (the brief's
/// variants); a `24:00` close prints "00:00".
OpeningStatusLine openingStatusLineFor(OpeningStatus status) {
  final minute = status.nextChangeMinute;
  final day = status.nextChangeDay;
  if (status.isOpen) {
    if (minute == null) {
      return const OpeningStatusLine(OpeningStatusVariant.open24Hours);
    }
    return OpeningStatusLine(
      OpeningStatusVariant.openClosesAt,
      time: formatOpeningMinute(minute),
    );
  }
  if (minute == null || day == null) {
    return const OpeningStatusLine(OpeningStatusVariant.closed);
  }
  if (day == status.day && minute > status.minute) {
    return OpeningStatusLine(
      OpeningStatusVariant.closedOpensAt,
      time: formatOpeningMinute(minute),
    );
  }
  return OpeningStatusLine(
    OpeningStatusVariant.closedOpensDayAt,
    time: formatOpeningMinute(minute),
    day: day,
  );
}

/// The sentence for [hours] at [instant], or null when there are no
/// structured hours or Cairo's offset is unknown (claim nothing).
OpeningStatusLine? openingStatusLineAt(OpeningHours? hours, DateTime instant) {
  if (hours == null) return null;
  final status = hours.statusAt(instant);
  if (status == null) return null;
  return openingStatusLineFor(status);
}

// ── Cairo time ──────────────────────────────────────────────────────────────
//
// The app has no time-zone database (no `package:timezone`, and adding a
// package is not a team's call), and nothing else in `lib/` computes Cairo
// time: `dashboard_data.dart` uses the device zone on purpose. So the offset is
// written out here, for a stated window only.
//
// Source: IANA tzdata, file `africa`, zone Africa/Cairo:
//   Rule Egypt 2023 max - Apr lastFri  0:00 1:00 S
//   Rule Egypt 2023 max - Oct lastThu 24:00 0    -
// Standard time is UTC+2. Summer time (UTC+3) starts at 00:00 local on the
// last Friday of April (clocks go to 01:00) and ends at 24:00 local on the
// last Thursday of October (clocks go back to 23:00). The rule applies to every
// year from 2023 on, as in tzdata (`2023 max`), so there is no end date to
// extend. Egypt kept no summer time from 2015 through 2022, and the older rules
// are not written out, so before [kCairoOffsetKnownFrom] the offset is reported
// as unknown rather than guessed. If Egypt changes the rule again, change it
// here; the server answers from its own tzdata (`20260918_store_open_now.sql`).
//
// Checked standalone (2026-09-17) against ICU tzdata 2025c (Node 22) at every
// switch from 2023 to 2035, one minute either side, and against the summer-time
// rows of the `20260918_store_open_now.sql` assertion set.

/// The first instant [cairoUtcOffset] answers for (inclusive). There is no
/// last one: the 2023 rule has no end year.
final DateTime kCairoOffsetKnownFrom = DateTime.utc(2023, 1, 1);

DateTime _lastWeekdayOfMonth(int year, int month, int weekday) {
  var date = DateTime.utc(year, month + 1, 1).subtract(const Duration(days: 1));
  while (date.weekday != weekday) {
    date = date.subtract(const Duration(days: 1));
  }
  return date;
}

/// The UTC instant summer time starts in [year]: last Friday of April, 00:00
/// Cairo standard time (UTC+2).
DateTime cairoSummerStartUtc(int year) =>
    _lastWeekdayOfMonth(year, 4, DateTime.friday)
        .subtract(const Duration(hours: 2));

/// The UTC instant summer time ends in [year]: last Thursday of October,
/// 24:00 Cairo summer time (UTC+3).
DateTime cairoSummerEndUtc(int year) =>
    _lastWeekdayOfMonth(year, 10, DateTime.thursday)
        .add(const Duration(days: 1))
        .subtract(const Duration(hours: 3));

/// Cairo's UTC offset at [instant], or null before [kCairoOffsetKnownFrom].
Duration? cairoUtcOffset(DateTime instant) {
  final utc = instant.toUtc();
  if (utc.isBefore(kCairoOffsetKnownFrom)) return null;
  // The year boundaries are far from both switches, so the UTC year is the
  // Cairo year for this purpose.
  final start = cairoSummerStartUtc(utc.year);
  final end = cairoSummerEndUtc(utc.year);
  final summer = !utc.isBefore(start) && utc.isBefore(end);
  return Duration(hours: summer ? 3 : 2);
}

/// The UTC instant of a Cairo wall-clock time, carried in [wall]'s UTC fields.
/// Null before [kCairoOffsetKnownFrom].
///
/// * A wall time that happens twice (the October hour from 23:00) resolves to
///   the first, summer-time occurrence.
/// * A wall time that never happens (the April hour from 00:00) resolves to
///   the switch itself: a shop "opening at 00:30" that night opens when the
///   clocks jump.
DateTime? cairoWallToUtc(DateTime wall) {
  final naive = DateTime.utc(
      wall.year, wall.month, wall.day, wall.hour, wall.minute, wall.second);
  final asSummer = naive.subtract(const Duration(hours: 3));
  final asStandard = naive.subtract(const Duration(hours: 2));
  final summerOffset = cairoUtcOffset(asSummer);
  if (summerOffset == const Duration(hours: 3)) return asSummer;
  final standardOffset = cairoUtcOffset(asStandard);
  if (standardOffset == null) return null;
  if (standardOffset == const Duration(hours: 2)) return asStandard;
  // In the April gap: the switch instant is that day's 00:00 standard time.
  return cairoSummerStartUtc(naive.year);
}
