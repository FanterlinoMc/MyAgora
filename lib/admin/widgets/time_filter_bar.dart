import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/date_filter_provider.dart';

class TimeFilterBar extends ConsumerWidget {
  const TimeFilterBar({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(dateFilterProvider);
    void set(DateFilter f) => ref.read(dateFilterProvider.notifier).state = f;
    final now = DateTime.now();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ChoiceChip(
          label: const Text('Today'),
          selected: filter.preset == DatePreset.today,
          onSelected: (_) => set(DateFilter(preset: DatePreset.today, start: DateTime(now.year, now.month, now.day), end: now)),
        ),
        ChoiceChip(
          label: const Text('Week'),
          selected: filter.preset == DatePreset.week,
          onSelected: (_) => set(DateFilter(preset: DatePreset.week, start: now.subtract(const Duration(days: 7)), end: now)),
        ),
        ChoiceChip(
          label: const Text('Month'),
          selected: filter.preset == DatePreset.month,
          onSelected: (_) => set(DateFilter(preset: DatePreset.month, start: DateTime(now.year, now.month, 1), end: now)),
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.date_range),
          label: Text(filter.isCustom ? 'Custom' : 'Pick dates'),
          onPressed: () async {
            final range = await showDateRangePicker(context: context, firstDate: DateTime(now.year - 2), lastDate: now);
            if (range != null) {
              set(DateFilter(preset: DatePreset.custom, start: range.start, end: range.end));
            }
          },
        ),
      ],
    );
  }
}


