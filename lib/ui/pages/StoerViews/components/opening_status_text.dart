// Feature 11: the one sentence that says whether a store is open now, shared
// by the store profile (2b/4b) and Near me (discovery).
//
// WHICH sentence is pure and lives beside the hours (`openingStatusLineFor` in
// `Models/opening_hours.dart`, checked standalone). This file only puts it into
// words:
// - Times are `formatOpeningMinute`: Western digits in both languages, as the
//   numerals rule asks. No `NumberFormat` is involved, so nothing can turn
//   them Arabic-Indic.
// - Weekday names come from intl's date symbols for the app locale (installed
//   by `GlobalMaterialLocalizations.delegate`), which carry no digits.
// - HONESTY: null whenever there are no structured hours or Cairo's offset is
//   unknown. Callers then show `working_hours` verbatim, as before.

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../../../Models/opening_hours.dart';
import '../../../../Models/store.dart';
import '../../../../l10n/app_localizations.dart';

/// "Open · closes 23:00", "Closed · opens 09:00", "Closed · opens Sat 09:00",
/// "Open 24 hours" or "Closed"; null when [store] has no structured hours or
/// the Cairo offset is unknown at [now] (default: the current instant).
String? openingStatusText(
  BuildContext context,
  StoreModel store, {
  DateTime? now,
}) =>
    openingHoursStatusText(context, store.openingHours, now: now);

/// [openingStatusText] for a caller that holds [OpeningHours] but not a
/// [StoreModel].
String? openingHoursStatusText(
  BuildContext context,
  OpeningHours? hours, {
  DateTime? now,
}) {
  final line = openingStatusLineAt(hours, now ?? DateTime.now());
  if (line == null) return null;
  return openingStatusLineText(context, line);
}

/// The words for an already chosen [line].
String openingStatusLineText(BuildContext context, OpeningStatusLine line) {
  final l10n = AppLocalizations.of(context)!;
  final time = line.time ?? '';
  switch (line.variant) {
    case OpeningStatusVariant.openClosesAt:
      return l10n.storeHoursOpenClosesAt(time);
    case OpeningStatusVariant.closedOpensAt:
      return l10n.storeHoursClosedOpensAt(time);
    case OpeningStatusVariant.closedOpensDayAt:
      {
        final day = line.day;
        if (day == null) return l10n.storeHoursClosedOpensAt(time);
        return l10n.storeHoursClosedOpensDayAt(
          openingDayLabel(context, day),
          time,
        );
      }
    case OpeningStatusVariant.open24Hours:
      return l10n.storeHoursOpen24h;
    case OpeningStatusVariant.closed:
      return l10n.storeHoursClosed;
  }
}

/// The localized weekday: short ("Sat") by default, or [full] ("Saturday").
///
/// Formatted from a fixed reference date with that weekday (January 2024
/// starts on a Monday, so day N of it has `weekday` N).
String openingDayLabel(
  BuildContext context,
  OpeningDay day, {
  bool full = false,
}) {
  final locale = Localizations.localeOf(context).languageCode;
  final reference = DateTime.utc(2024, 1, day.dateTimeWeekday);
  final format = full ? DateFormat.EEEE(locale) : DateFormat.E(locale);
  return format.format(reference);
}
