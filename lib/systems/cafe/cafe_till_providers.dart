// CAFÉ TILL — the state the counter holds while it assembles a round.
//
// WHY NOT `cartProvider`. The guest's café cart is a DATABASE cart: every tap
// writes a `cart_items` row, because a guest may close the tab on their phone
// and come back to it. The till is the opposite case — one person standing at
// the counter, punching four drinks and sending them in twenty seconds — and
// writing a row per tap would put the counter's half-finished round into the
// guest's own cart (`cart_items` is keyed by user, and the owner is a user),
// then hit the UNIQUE `(user_id, product_id)` index the moment the same drink
// is punched for a second table (pos map, known issue 4).
//
// So the assembling round lives in memory only, KEYED BY TABLE, and becomes
// real exactly once: when "Send to the bar" calls `createOrder`, which is the
// one method that writes money for a table. Switching tabs therefore keeps
// each table's half-punched round, which is what a counter expects when it is
// interrupted.
//
// NOTHING HERE READS OR WRITES A PRICE THE SERVER WILL CHARGE. The punch
// carries the menu price for the counter's eyes; `posSubmitItemsPayload` sends
// product id, quantity and customisations, and the server prices the line.

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'cafe_guest.dart' show CafeGuestOption, cafeGuestOptionKinds;
import 'cafe_reads.dart' show cafeIsMissingColumn, cafeIsMissingRelation;
import 'cafe_till_core.dart';

// NOTE (café pass 1, 2026-09-21): the till is now drawn at every width. The
// shell (`table_management_grid.dart`) honours [cafeTillModeProvider] below
// 900 px too, and `CafeTill` switches to a one-column phone composition there.

/// Till mode on `/ManageTables`, the same construction as
/// `wallDisplayModeProvider`: the floor, the till and the wall are one screen
/// in three modes, so the till needs no route of its own.
final cafeTillModeProvider = StateProvider<bool>((ref) => false);

/// The table the till is punching into, or null when no tab is chosen.
final cafeTillTargetProvider = StateProvider<String?>((ref) => null);

/// "Seat guests", "New tab" and "Another round", from anywhere on the floor:
/// the till, in till mode, with [tableId] already chosen (café pass 1,
/// 2026-09-21).
///
/// WHY STAFF NEVER GO THROUGH THE GUEST MENU. Those three used to push the QR
/// menu (`/cloudehub/menu`), which writes one `cart_items` row per tap into the
/// OWNER's own cart and ends on the guest status page — a guest surface, with
/// no way back to the floor. The till assembles the round in memory and sends
/// it through the same `createOrder` the cart uses, so the money path is
/// unchanged and the counter stays on the counter's side.
///
/// Returns a closure rather than acting on [ref] directly, so a caller inside
/// a sheet or a panel can resolve it BEFORE popping: afterwards that element
/// is defunct and its `ref` may not be read. The two controllers it captures
/// belong to global providers and outlive any one screen.
void Function(String tableId) cafeTillOpener(WidgetRef ref) {
  final target = ref.read(cafeTillTargetProvider.notifier);
  final mode = ref.read(cafeTillModeProvider.notifier);
  return (tableId) {
    target.state = tableId;
    mode.state = true;
  };
}

/// The till's own category filter (a category id, or null for all).
///
/// Deliberately NOT `posMenuCategoryProvider`: that one belongs to the guest
/// menu, and sharing it would mean a guest opening the QR menu resets what the
/// counter is looking at.
final cafeTillCategoryProvider = StateProvider<String?>((ref) => null);

/// The round being assembled, per table id.
class CafeTillRound extends Notifier<Map<String, List<CafePunch>>> {
  @override
  Map<String, List<CafePunch>> build() => const <String, List<CafePunch>>{};

  List<CafePunch> of(String tableId) =>
      state[tableId] ?? const <CafePunch>[];

  /// Punch one item onto [tableId]'s round, merging by the server's own line
  /// key ([cafePunchKey]).
  void punch(String tableId, CafePunch punch) {
    final next = Map<String, List<CafePunch>>.of(state);
    next[tableId] = cafeMergePunch(of(tableId), punch);
    state = next;
  }

  /// The stepper. A quantity of 0 removes the line.
  void setQuantity(String tableId, String key, int quantity) {
    final next = Map<String, List<CafePunch>>.of(state);
    final round = cafeSetPunchQuantity(of(tableId), key, quantity);
    if (round.isEmpty) {
      next.remove(tableId);
    } else {
      next[tableId] = round;
    }
    state = next;
  }

  /// Drop the whole round — the counter changed its mind, or it was sent.
  void clear(String tableId) {
    if (!state.containsKey(tableId)) return;
    final next = Map<String, List<CafePunch>>.of(state)..remove(tableId);
    state = next;
  }
}

final cafeTillRoundProvider =
    NotifierProvider<CafeTillRound, Map<String, List<CafePunch>>>(
  CafeTillRound.new,
);

/// Every item's options for one café, product id → its options in
/// `sort_order` (batch 2A, 2026-09-21).
///
/// ONE read per store, watched by the till's grid, so a tap knows at once
/// whether the item has options: a punch stays instant, where a read per tap
/// would put a round trip (~300 ms from Egypt) in front of every drink. It is
/// the guest sheet's read (`cafeGuestOptionsProvider` in `cafe_guest.dart`)
/// widened from one product to the store — same columns, same kinds, same
/// [CafeGuestOption] — because `product_options` carries `store_id`.
///
/// `20260920_cafe_item_options.sql` is not applied, so today this answers
/// PGRST205 / 42P01 and the map is empty: every item punches straight away,
/// exactly as before. Any other failure also answers empty — a till that
/// cannot read options still sells the drink.
final cafeTillOptionsProvider = FutureProvider.autoDispose
    .family<Map<String, List<CafeGuestOption>>, String>((ref, storeId) async {
  final id = storeId.trim();
  if (id.isEmpty) return const <String, List<CafeGuestOption>>{};

  List<dynamic> rows;
  try {
    rows = await Supabase.instance.client
        .from('product_options')
        .select('product_id, kind, name, price_on_top, is_default, sort_order')
        .eq('store_id', id)
        .order('sort_order') as List<dynamic>;
  } catch (error) {
    if (!cafeIsMissingRelation(error) && !cafeIsMissingColumn(error)) {
      debugPrint('cafe till: product options read failed: $error');
    }
    return const <String, List<CafeGuestOption>>{};
  }

  final out = <String, List<CafeGuestOption>>{};
  for (final raw in rows) {
    if (raw is! Map) continue;
    final productId = raw['product_id']?.toString().trim() ?? '';
    final kind = raw['kind']?.toString().trim().toLowerCase() ?? '';
    final name = raw['name']?.toString().trim() ?? '';
    if (productId.isEmpty ||
        !cafeGuestOptionKinds.contains(kind) ||
        name.isEmpty) {
      continue;
    }
    final price = raw['price_on_top'];
    out.putIfAbsent(productId, () => <CafeGuestOption>[]).add(
          CafeGuestOption(
            kind: kind,
            name: name,
            priceOnTop: price is num
                ? price.toDouble()
                : double.tryParse(price?.toString() ?? '') ?? 0,
            isDefault: raw['is_default'] == true,
          ),
        );
  }
  return out;
});

/// The option a kind resolves to: the one chosen, else the kind's default,
/// else its first — the guest sheet's rule (`_optionFor` in
/// `optimize_widgets.dart`), so a till punch and a guest's line with no taps
/// carry the same options.
CafeGuestOption? cafeTillOptionFor(
  List<CafeGuestOption> options,
  String kind,
  String? chosenName,
) {
  final ofKind = options.where((option) => option.kind == kind).toList();
  if (ofKind.isEmpty) return null;
  for (final option in ofKind) {
    if (option.name == chosenName) return option;
  }
  for (final option in ofKind) {
    if (option.isDefault) return option;
  }
  return ofKind.first;
}
