import 'package:flutter_riverpod/flutter_riverpod.dart';

enum DatePreset { today, week, month, custom }

class DateFilter {
  final DatePreset preset;
  final DateTime? start;
  final DateTime? end;
  const DateFilter({required this.preset, this.start, this.end});
  bool get isCustom => preset == DatePreset.custom;
}

final dateFilterProvider = StateProvider<DateFilter>((ref) {
  final now = DateTime.now();
  final start =
      DateTime(now.year, now.month, now.day).subtract(const Duration(days: 7));
  return DateFilter(preset: DatePreset.week, start: start, end: now);
});
