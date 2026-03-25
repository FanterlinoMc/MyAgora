class RealtimeMerge {
  const RealtimeMerge._();

  static List<Map<String, dynamic>> dedupeByLatest(
    Iterable<Map<String, dynamic>> rows, {
    String idKey = 'id',
    List<String> timestampKeys = const ['updated_at', 'created_at'],
  }) {
    final latestById = <String, Map<String, dynamic>>{};

    for (final row in rows) {
      final id = row[idKey]?.toString();
      if (id == null || id.isEmpty) {
        continue;
      }

      final current = latestById[id];
      if (current == null ||
          _timestampOf(row, timestampKeys)
              .isAfter(_timestampOf(current, timestampKeys))) {
        latestById[id] = row;
      }
    }

    final merged = latestById.values.toList();
    merged.sort(
      (left, right) => _timestampOf(right, timestampKeys).compareTo(
        _timestampOf(left, timestampKeys),
      ),
    );
    return merged;
  }

  static DateTime _timestampOf(
    Map<String, dynamic> row,
    List<String> timestampKeys,
  ) {
    for (final key in timestampKeys) {
      final rawValue = row[key];
      if (rawValue is String) {
        final parsed = DateTime.tryParse(rawValue);
        if (parsed != null) {
          return parsed.toUtc();
        }
      }
    }

    return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }
}
