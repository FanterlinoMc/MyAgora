import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../providerstable_providers.dart';
import '../table_models.dart';

/// The table's number as a guest screen shows it — never guessed from the
/// shape of `tableId` (a `tables.id` uuid). One shared helper for the three
/// POS screens a guest sees a table on (menu, cart, order page): each used to
/// carry its own private `_posTableNumber`, which only stripped a
/// `table_`-style prefix and turned hyphens into spaces. Fed a real uuid (the
/// only kind `generateTableLink` ever puts in a printed QR code) that read
/// out the mangled uuid itself, e.g. "Table 3fa85f64 5717 4562 b3fc
/// 2c963f66afa6" (Known issue 23, found while fixing the notification chips,
/// which had the same defect: `docs/engineering/reports/pos.md`, 2026-09-15).
///
/// `public_tables` (`20260915_pos_submit_order.sql`) is SELECT for anon and
/// authenticated and exposes `table_number`, so an anonymous guest on the
/// menu can resolve it the same as a signed-in one on the cart or order page.

/// Session-wide cache, `tables.id` -> `table_number`, filled the first time a
/// lookup for that id resolves. A guest's later screens (menu -> cart ->
/// order page) then skip the read `tableProvider` already did, the same
/// pattern `posTableQrTokensProvider` uses for the table's QR token.
final posTableNumbersProvider =
    StateProvider<Map<String, String>>((ref) => const <String, String>{});

/// Records [number] for [tableId] (no-op for a blank id, a blank number, or a
/// value already recorded).
void posRememberTableNumber(WidgetRef ref, String tableId, String? number) {
  final key = tableId.trim();
  final value = number?.trim() ?? '';
  if (key.isEmpty || value.isEmpty) return;
  final current = ref.read(posTableNumbersProvider);
  if (current[key] == value) return;
  ref.read(posTableNumbersProvider.notifier).state = {
    ...current,
    key: value,
  };
}

/// The resolved `table_number` for [tableId], or `''` when [tableId] is
/// blank, the lookup has not resolved yet, or it found nothing.
///
/// Order of truth: the session cache first, then `tableProvider`
/// (`public_tables`/`getPublicTable`, guest-readable; one read per table
/// while a screen watches it), then, only while that is still loading or
/// found nothing, [linkHint] — a fast-path number a generated link may
/// someday carry, so a caller need not flash empty first. The lookup is the
/// source of truth: once it resolves, its answer is cached and used from then
/// on, hint or not. This never returns a fragment of the raw id.
String posTableNumber(WidgetRef ref, String tableId, {String? linkHint}) {
  final id = tableId.trim();
  if (id.isEmpty) return '';

  final cached = ref.watch(posTableNumbersProvider)[id]?.trim() ?? '';
  if (cached.isNotEmpty) return cached;

  final tableAsync = ref.watch(tableProvider(id));
  // Registered every build (harmless if the id repeats: Riverpod diffs by
  // provider identity), so the cache fills as soon as the lookup resolves,
  // even on a screen that never re-reads `tableProvider` itself afterwards.
  ref.listen<AsyncValue<CoffeeShopTable?>>(tableProvider(id), (previous, next) {
    final number = next.valueOrNull?.tableNumber.trim() ?? '';
    if (number.isNotEmpty) posRememberTableNumber(ref, id, number);
  });

  final looked = tableAsync.valueOrNull?.tableNumber.trim() ?? '';
  if (looked.isNotEmpty) return looked;

  return linkHint?.trim() ?? '';
}

/// The ready-to-show text for [tableId]: `l10n.tableWithNumber(number)` once
/// [posTableNumber] resolves one, the neutral `l10n.tableLabel` ("Table")
/// while [tableId] is known but the number is not — never a mangled uuid —
/// and `''` only when [tableId] itself is blank, so a caller that hides its
/// whole table row on an empty string keeps doing exactly that for an order
/// with no table.
String posTableLabel(
  WidgetRef ref,
  AppLocalizations l10n,
  String tableId, {
  String? linkHint,
}) {
  final id = tableId.trim();
  if (id.isEmpty) return '';
  final number = posTableNumber(ref, id, linkHint: linkHint);
  return number.isEmpty ? l10n.tableLabel : l10n.tableWithNumber(number);
}
