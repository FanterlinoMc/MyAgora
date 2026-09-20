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

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'cafe_till_core.dart';

/// Till mode on `/ManageTables`, the same construction as
/// `wallDisplayModeProvider`: the floor, the till and the wall are one screen
/// in three modes, so the till needs no route of its own.
final cafeTillModeProvider = StateProvider<bool>((ref) => false);

/// The table the till is punching into, or null when no tab is chosen.
final cafeTillTargetProvider = StateProvider<String?>((ref) => null);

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
