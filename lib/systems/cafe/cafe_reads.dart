// CAFÉ READS — the café suite's own Supabase reads, and their fallbacks.
//
// WHY A SECOND FILE AND NOT `servicescoffee_shop_service.dart`. That service
// is the money path: `createOrder` is the one method that writes money for a
// table, and its guard, its merge and its envelope handling are not something
// a floor-plan task should be editing around. Everything here is READ-ONLY
// except one RPC ("Mark served"), so it lives on its own.
//
// EVERY READ HERE WORKS ON BOTH SIDES OF PHASE 0'S MIGRATIONS. None of
// `20260920_cafe_rounds.sql`, `..._pos_submit_order_rounds.sql` or
// `..._cafe_shop_and_table_settings.sql` is applied, so:
//   * `cafe_rounds` / `cafe_round_lines` missing (PGRST205 / 42P01) →
//     [CafeRoundsRead.unavailable], and the screens draw the tab as ONE round
//     stamped with the tab's own opening time, which is what the app shows
//     today.
//   * `stores.late_minutes` missing (PGRST204 / 42703) → `lateMinutes` is
//     null, and NO late state is shown anywhere. The migration's own header
//     forbids a hard-coded 10: "Late is a floor rule, not a constant."
//   * `stores.table_zones` missing → one unzoned band, the flat grid of today.
//   * `pos_set_round_state` missing (PGRST202 / 42883) → "Mark served" is
//     disabled with a reason, never a no-op.
//
// The detection follows the house rule (CLAUDE.md, "Pending"): detect the
// missing column, parameter or function and fall back — never assume.

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/supabase/database/db_service.dart';
import '../servicescoffee_shop_service.dart' show PosOrderStatusRejected;
import 'cafe_floor_core.dart';

/// PostgREST / Postgres codes for "that table is not there".
bool cafeIsMissingRelation(Object error) {
  if (error is! PostgrestException) return false;
  final code = error.code ?? '';
  return code == 'PGRST205' || code == '42P01';
}

/// "That column is not there" — PostgREST's schema-cache code and Postgres's.
bool cafeIsMissingColumn(Object error) {
  if (error is! PostgrestException) return false;
  final code = error.code ?? '';
  return code == 'PGRST204' || code == '42703';
}

/// "That function is not there", the same three codes the money path treats as
/// "the migration is not applied yet".
bool cafeIsMissingFunction(Object error) {
  if (error is! PostgrestException) return false;
  final code = error.code ?? '';
  return code == 'PGRST202' || code == 'PGRST203' || code == '42883';
}

// ── What the server is running (batch 2A, 2026-09-21) ───────────────────────
//
// Two session-long probes. Each calls a function with NULL arguments, which
// both function bodies answer with a refusal envelope BEFORE any lock, read
// or write — so a probe can never change anything:
//
//   pos_set_round_state(NULL, NULL)   (20260920_pos_submit_order_rounds.sql)
//     no user → `unauthorized`; a user → `invalid_request` ("The round is
//     missing."). Both return before the `SELECT ... FOR UPDATE`.
//   pos_close_tab(NULL, NULL, NULL, NULL, NULL)   (20260922_pos_close_tab.sql)
//     no user → `unauthorized`; a user → `order_missing`. Both return before
//     the idempotency lookup.
//
// Every parameter NAME is sent (with a null value): PostgREST resolves a
// function by its argument names, so calling with no arguments at all would
// answer PGRST202 even on a migrated database and the probe would lie.
//
// Both are plain `FutureProvider`s — not `autoDispose` — so the answer is
// cached for the session: the database does not change schema under a
// running till, and a release that applies a migration is followed by a
// reload anyway.

/// Calls [function] with [params] and reports whether it exists.
///
/// PGRST202 / 42883 (and PGRST203, an overload PostgREST cannot resolve) mean
/// "not there". Any envelope, and any other PostgREST error, means the
/// function is there. A transport failure is rethrown, so the provider holds
/// an error and every reader treats that as "not there" — the safe reading
/// for both callers.
Future<bool> _cafeFunctionIsLive(
  String function,
  Map<String, dynamic> params,
) async {
  try {
    await Supabase.instance.client.rpc(function, params: params);
    return true;
  } catch (error) {
    if (cafeIsMissingFunction(error)) return false;
    if (error is PostgrestException) return true;
    rethrow;
  }
}

/// True only when `pos_submit_order` v2 — the version that charges
/// `product_options.price_on_top` — is live. v1, which is what the live
/// database runs, ignores option prices, so showing "+10" and adding it to a
/// figure would be a wrong figure (house rule: render nothing you cannot
/// source). v2 ships in ONE file with `pos_set_round_state`, so that
/// function's presence is the signal. While this is false (or still loading,
/// or failed), options are chosen and sent — they are recorded on the line —
/// but no price-on-top is drawn or added anywhere.
final cafeOptionPricesChargedProvider = FutureProvider<bool>((ref) async {
  return _cafeFunctionIsLive(
    'pos_set_round_state',
    const <String, dynamic>{'p_round_id': null, 'p_state': null},
  );
});

/// True when `pos_close_tab` is live, so the pay sheet may offer a discount,
/// card and wallet, a split, and the cash-handed-over line: all of them are
/// RECORDED by that function and by nothing else. While false the sheet shows
/// the amount due and one Confirm, and the close runs today's path, which
/// records no settlement (see `CoffeeShopService.closeTab`).
final cafeCloseTabLiveProvider = FutureProvider<bool>((ref) async {
  return _cafeFunctionIsLive(
    'pos_close_tab',
    const <String, dynamic>{
      'p_order_id': null,
      'p_payments': null,
      'p_discount': null,
      'p_tendered': null,
      'p_idempotency_key': null,
    },
  );
});

/// The café's own settings (spec §6.1 `Shop`).
@immutable
class CafeShopSettings {
  const CafeShopSettings({
    required this.storeId,
    this.name = '',
    this.lateMinutes,
    this.showZoneRevenue = false,
    this.zones = const <String>[],
  });

  final String storeId;

  /// `stores.business_name`, for the top bar's "day + shop".
  final String name;

  /// `stores.late_minutes`, 3..25. **Null means the rule is unknown**, and a
  /// null rule means no late state at all — never a default of 10.
  final int? lateMinutes;

  /// `stores.show_zone_revenue`. False by default, because the counter tablet
  /// is shared (spec §5A, §13.2).
  final bool showZoneRevenue;

  /// `stores.table_zones` — the café's own ordered zone names.
  final List<String> zones;

  /// Whether a late state may be drawn at all.
  bool get lateRuleKnown => lateMinutes != null;
}

/// What `cafe_rounds` answered, and whether it is there at all.
@immutable
class CafeRoundsRead {
  const CafeRoundsRead({required this.available, required this.byOrder});

  /// False when the rounds tables are not applied. The screens then synthesise
  /// one round per tab and hide everything that needs a real round.
  final bool available;

  /// Order id → its rounds, oldest first. An order with no rounds is absent.
  final Map<String, List<CafeRound>> byOrder;

  static const CafeRoundsRead unavailable = CafeRoundsRead(
    available: false,
    byOrder: <String, List<CafeRound>>{},
  );

  static const CafeRoundsRead none = CafeRoundsRead(
    available: true,
    byOrder: <String, List<CafeRound>>{},
  );
}

/// The café suite's reads. One instance per provider; it holds no state.
class CafeReads {
  CafeReads();

  final SupabaseClient _client = Supabase.instance.client;
  final SupabaseDBService _db = SupabaseDBService();

  static const String _storesTable = 'stores';
  static const String _roundsTable = 'cafe_rounds';
  static const String _roundLinesTable = 'cafe_round_lines';

  /// The café's settings, degrading one column at a time.
  ///
  /// Asked for in one select; if the café columns are not there yet, the
  /// second select asks only for what has existed since the initial schema, so
  /// the shop's NAME still reaches the top bar while the late rule stays
  /// unknown.
  Future<CafeShopSettings> shopSettings(String storeId) async {
    final id = storeId.trim();
    if (id.isEmpty) return const CafeShopSettings(storeId: '');

    try {
      final row = await _client
          .from(_storesTable)
          .select('id, business_name, late_minutes, show_zone_revenue, table_zones')
          .eq('id', id)
          .maybeSingle();
      if (row == null) return CafeShopSettings(storeId: id);
      return CafeShopSettings(
        storeId: id,
        name: row['business_name']?.toString() ?? '',
        lateMinutes: _lateMinutes(row['late_minutes']),
        showZoneRevenue: row['show_zone_revenue'] == true,
        zones: _zoneList(row['table_zones']),
      );
    } catch (error) {
      if (!cafeIsMissingColumn(error)) {
        debugPrint('cafe: shop settings failed: $error');
      }
      // Either the café columns are missing, or the read failed outright. Try
      // for the name alone; a floor with no shop name is still a floor.
      try {
        final row = await _client
            .from(_storesTable)
            .select('id, business_name')
            .eq('id', id)
            .maybeSingle();
        return CafeShopSettings(
          storeId: id,
          name: row?['business_name']?.toString() ?? '',
        );
      } catch (_) {
        return CafeShopSettings(storeId: id);
      }
    }
  }

  /// The rounds on each of [orderIds] (spec §6.1 `Round`).
  ///
  /// [withLines] also fetches `cafe_round_lines`, which the table detail needs
  /// and the floor does not — the floor only wants each round's `sent_at` to
  /// run the late clock.
  Future<CafeRoundsRead> roundsForOrders(
    List<String> orderIds, {
    bool withLines = false,
  }) async {
    final ids = orderIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (ids.isEmpty) return CafeRoundsRead.none;

    List<Map<String, dynamic>> roundRows;
    try {
      final rows = await _client
          .from(_roundsTable)
          .select(
            'id, order_id, round_number, source, sent_at, served_at, '
            'cancelled_at, note, total_price',
          )
          .inFilter('order_id', ids)
          .order('round_number');
      roundRows = List<Map<String, dynamic>>.from(rows as List<dynamic>);
    } catch (error) {
      if (cafeIsMissingRelation(error) || cafeIsMissingColumn(error)) {
        return CafeRoundsRead.unavailable;
      }
      debugPrint('cafe: rounds read failed: $error');
      return CafeRoundsRead.unavailable;
    }

    final linesByRound = <String, List<CafeRoundLine>>{};
    if (withLines && roundRows.isNotEmpty) {
      try {
        final rows = await _client
            .from(_roundLinesTable)
            .select(
              'round_id, order_id, product_id, product_name, line_no, '
              'quantity, unit_price, options_total, options',
            )
            .inFilter('order_id', ids)
            .order('line_no');
        for (final raw in List<Map<String, dynamic>>.from(rows as List<dynamic>)) {
          final roundId = raw['round_id']?.toString() ?? '';
          if (roundId.isEmpty) continue;
          linesByRound
              .putIfAbsent(roundId, () => <CafeRoundLine>[])
              .add(_lineFromRow(raw));
        }
      } catch (error) {
        // The rounds are there but their lines are not readable. Better a
        // round with a recorded total and no line list than no round at all.
        debugPrint('cafe: round lines read failed: $error');
      }
    }

    final byOrder = <String, List<CafeRound>>{};
    for (final raw in roundRows) {
      final orderId = raw['order_id']?.toString() ?? '';
      if (orderId.isEmpty) continue;
      final roundId = raw['id']?.toString() ?? '';
      byOrder.putIfAbsent(orderId, () => <CafeRound>[]).add(
            CafeRound(
              id: roundId.isEmpty ? null : roundId,
              number: _int(raw['round_number'], 1),
              sentAt: _date(raw['sent_at']),
              source: cafeRoundSourceFrom(raw['source']?.toString()),
              servedAt: _dateOrNull(raw['served_at']),
              cancelledAt: _dateOrNull(raw['cancelled_at']),
              note: _text(raw['note']),
              recordedTotal: _doubleOrNull(raw['total_price']),
              lines: linesByRound[roundId] ?? const <CafeRoundLine>[],
            ),
          );
    }

    return CafeRoundsRead(available: true, byOrder: byOrder);
  }

  /// "Mark served" (spec §7): stamps `cafe_rounds.served_at`, which clears the
  /// late state and moves the wall ticket on. A human tap only — nothing here
  /// runs on a timer.
  ///
  /// Throws [PosOrderStatusRejected] on a `success: false` envelope, exactly
  /// as the till's status write does, so one message mapper serves both. There
  /// is NO fallback: without the function there is no `served_at` to stamp,
  /// and the caller disables the action instead.
  Future<void> markRoundServed(String roundId) async {
    final id = roundId.trim();
    if (id.isEmpty) {
      throw const PosOrderStatusRejected(code: 'invalid_request');
    }

    final response = await _db.rpc(
      functionName: 'pos_set_round_state',
      params: <String, dynamic>{'p_round_id': id, 'p_state': 'served'},
    );

    if (response is! Map) {
      throw StateError('pos_set_round_state returned ${response.runtimeType}');
    }
    final envelope = Map<String, dynamic>.from(response);
    final warnings = envelope['warnings'];
    if (warnings is List && warnings.isNotEmpty) {
      debugPrint('pos_set_round_state warnings: $warnings');
    }
    if (envelope['success'] == true) return;

    final error = envelope['error'];
    final code = error is Map ? error['code']?.toString() ?? '' : '';
    final message = error is Map ? error['message']?.toString() ?? '' : '';
    throw PosOrderStatusRejected(
      code: code.isEmpty ? 'pos_round_state_internal_failure' : code,
      message: message,
    );
  }

  // ── Row parsing ───────────────────────────────────────────────────────────

  CafeRoundLine _lineFromRow(Map<String, dynamic> row) {
    final optionsTotal = _doubleOrNull(row['options_total']) ?? 0;
    final options = _options(row['options']);
    // `options_total` is the frozen sum the server wrote. When the options
    // list itself did not come back, keep the total as one unnamed option so
    // the line's money still adds up to `subtotal`.
    final parsed = options.isEmpty && optionsTotal > 0
        ? <CafeLineOption>[
            CafeLineOption(kind: 'addon', name: '', priceOnTop: optionsTotal),
          ]
        : options;
    return CafeRoundLine(
      productId: _text(row['product_id']),
      name: row['product_name']?.toString() ?? '',
      quantity: _int(row['quantity'], 1),
      unitPrice: _doubleOrNull(row['unit_price']) ?? 0,
      options: parsed,
    );
  }

  List<CafeLineOption> _options(dynamic value) {
    if (value is! List) return const <CafeLineOption>[];
    final out = <CafeLineOption>[];
    for (final entry in value) {
      if (entry is! Map) continue;
      out.add(
        CafeLineOption(
          kind: entry['kind']?.toString() ?? '',
          name: entry['name']?.toString() ?? '',
          priceOnTop: _doubleOrNull(entry['price_on_top']) ?? 0,
        ),
      );
    }
    return out;
  }

  List<String> _zoneList(dynamic value) {
    if (value is! List) return const <String>[];
    return value
        .map((entry) => entry?.toString().trim() ?? '')
        .where((entry) => entry.isNotEmpty)
        .toList();
  }

  /// 3..25 per the column's CHECK. Anything outside it is treated as unknown
  /// rather than clamped: a rule this client does not recognise must not turn
  /// tables red.
  int? _lateMinutes(dynamic value) {
    if (value is! num) return null;
    final minutes = value.toInt();
    return minutes >= 3 && minutes <= 25 ? minutes : null;
  }

  String? _text(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  int _int(dynamic value, int fallback) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  double? _doubleOrNull(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  DateTime _date(dynamic value) => _dateOrNull(value) ?? DateTime.now();

  DateTime? _dateOrNull(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString())?.toLocal();
  }
}
