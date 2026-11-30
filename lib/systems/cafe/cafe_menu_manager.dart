// CAFÉ MENU MANAGER — the one list that feeds the till and the QR menu.
// Spec §5F (#menu-manager), 1194 × 834, and criteria §12.4.
//
// WHAT THIS SCREEN IS FOR. Not editing a menu: marking something off. §5F is
// explicit — "one isAvailable flag, one tap on the row's On/Off control, no
// editor, no save button" — so there is no form here, nothing is staged, and
// every tap is a write that either lands or says why it did not. The item
// panel (#menu-item: price, stock stepper, group, description, options) is a
// SEPARATE surface — `cafe_item_panel.dart`, opened by tapping a row here —
// so that this screen keeps exactly one control and that control is the flag.
//
// THE OFF-STRIP IS THE ARGUMENT. §5F: "the off-strip at the top is the
// screen's whole argument: what is off right now, in the owner's own words".
// It names every item currently off, verbatim, and carries "Put them all
// back" — the copy §8 requires word for word.
//
// ONE FLAG, TWO SIDES OF A MIGRATION. `20260920_cafe_item_options.sql` makes
// `products.is_available` the real café flag: a BEFORE trigger forces it FALSE
// on an IN_STORE row with GREATEST(stock_count, quantity) = 0, stamps
// `off_since` once, and keeps `off_reason` (spec §6: "Sold out stock = 0 — the
// same state as Off, not a second flag"). It is NOT applied, so:
//   * `off_since` / `off_reason` / `group_index` missing (42703 / PGRST204) →
//     [CafeMenuList.cafeColumnsKnown] is false, the off row shows its name and
//     nothing else (no invented "Off since"), groups fall back to
//     `products.category` matched against the store's four `productType`
//     slots — exactly what the migration's own backfill does — and the strip
//     says reasons are not recorded yet.
//   * `is_available` itself has existed since the initial schema and is
//     mirrored by `sync_product_mirror_from_products` (20260321), so the tap
//     is real on both sides: `CoffeeShopService._visibleProducts` now honours
//     the flag, which is what makes §12.4 ("removes it from the till and the
//     QR menu in one tap") true today rather than after the migration.
//
// PUTTING A SOLD-OUT ITEM BACK. Once the trigger is live, `is_available = true`
// alone on a zero-stock item is a no-op BY DESIGN: stock must come with it.
// This screen has no stepper (that is the item panel), so the On segment is
// DISABLED WITH ITS REASON on a zero-stock row — the suite's standing pattern
// — rather than inventing a stock figure nobody counted (house rule: render
// nothing you cannot source). "Put them all back" skips those rows and reports
// "n of m", the way a batch status write already does.
//
// EVERY WRITE IS CONFIRMED. `UPDATE ... RETURNING` (`.select()` on the update)
// is not decoration: the pos map's own trap is that RLS fails silently two
// ways, and an UPDATE with no admitting policy succeeds on zero rows. No rows
// back means refused, and the row that comes back is also how a trigger's
// refusal to put a zero-stock item on is detected — `is_available` simply
// comes back false.
//
// NO FULFILMENT CONTROL (§5F). The screen this replaces drew a
// DELIVERY / IN_STORE badge on the item; it was a readout of something else
// entirely, and fulfilment is a store-level setting. Nothing here writes
// `product_type`.
//
// COLOUR AND TYPE come from `CafePalette` and the shared parts, never from
// `AgoraTokens` colours; spacing and the type scale still come from
// `AgoraTokens`. Every inset is directional, so Arabic is the same screen
// mirrored (§I).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../Widgets/cafe_palette.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/Notification/commerce_ui.dart';
import '../../ui/checkout/checkout_data.dart' show latinInt;
import '../../ui/checkout/widgets/money_text.dart';
import '../providerstable_providers.dart' show posActiveStoreIdProvider;
import 'cafe_floor_parts.dart';
import 'cafe_floor_providers.dart';
// The item panel imports this file back for `CafeMenuItem` / `CafeMenuList`:
// one parser for `products`, one vocabulary for a refused write. Two Dart
// libraries may import each other; neither reads the other at load time.
import 'cafe_item_panel.dart';
import 'cafe_reads.dart';

/// The On/Off control, as the design draws it: 150 wide, 34 tall (§5F). The
/// height is a MINIMUM in code (§10) and the hit area around it is 44 (§9).
const double _controlWidth = 150;

/// Phone width (café pass 2B). Below this the manager is on a phone — the
/// phone tab bar's Menu pushes it since café pass 1 — and the 1194-wide
/// composition is fitted, not redesigned: the On/Off pill narrows to
/// [_controlWidthNarrow] (still two 44-tall halves), and the off-strip's
/// "Put them all back" drops under the names instead of beside them.
///
/// At 360: the row is 360 − 2×18 = 324; the control and its gap take
/// 112 + 10, the thumb and its gap 48 + 14, leaving ~140 for the name and
/// price (the 150 pill left ~98, with the price row unbounded inside it).
const double _narrowWidth = 480;
const double _controlWidthNarrow = 112;

bool _isNarrow(BuildContext context) =>
    MediaQuery.sizeOf(context).width < _narrowWidth;

/// The four group slots a store has (`stores."productType0".."productType3"`).
/// Spec §6: "Exactly four names, first required. No dynamic group creation."
const int cafeMenuGroupSlots = 4;

// ── One row of the menu ─────────────────────────────────────────────────────

/// One café item, as this screen needs it (spec §6.1 `Item`).
///
/// Read from `products`, never from a mirror: the mirror is a copy written by
/// a trigger, and a write aimed at a row that only exists in the copy would
/// match zero rows and look like a success.
@immutable
class CafeMenuItem {
  const CafeMenuItem({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
    required this.isActive,
    required this.isAvailable,
    this.category = '',
    this.photoUrl,
    this.groupIndex,
    this.offSince,
    this.offReason,
  });

  /// One row of `products`, parsed.
  ///
  /// Public because the item panel re-reads the same row and must read it the
  /// same way — two parsers for one table is how a stock rule drifts.
  factory CafeMenuItem.fromRow(Map<String, dynamic> row) {
    final stockCount = _rowInt(row['stock_count']);
    final quantity = _rowInt(row['quantity']);
    return CafeMenuItem(
      id: row['id']?.toString() ?? '',
      name: row['name']?.toString().trim() ?? '',
      price: _rowDouble(row['price']),
      stock: stockCount > quantity ? stockCount : quantity,
      isActive: row['is_active'] != false,
      isAvailable: row['is_available'] != false,
      category: row['category']?.toString() ?? '',
      photoUrl: _rowText(row['photo_url']),
      groupIndex: _rowGroupIndex(row['group_index']),
      offSince: _rowDate(row['off_since']),
      offReason: _rowText(row['off_reason']),
    );
  }

  final String id;
  final String name;
  final double price;

  /// The stock rule, exactly as both server functions state it:
  /// `GREATEST(COALESCE(stock_count,0), COALESCE(quantity,0))` (CLAUDE.md,
  /// "Money and stock").
  final int stock;

  /// Listing visibility for the whole catalogue. Not this screen's switch: an
  /// inactive item is not on the café menu at all and is not listed here.
  final bool isActive;

  /// The café flag (spec §6). Null in the database reads as true.
  final bool isAvailable;

  /// Free text, and the pre-migration source of the item's group.
  final String category;

  final String? photoUrl;

  /// 0..3 once `group_index` exists; null when unassigned or not applied yet.
  final int? groupIndex;

  /// Stamped by the trigger, never by a client.
  final DateTime? offSince;

  /// The owner's own words, at most 120 characters.
  final String? offReason;

  /// What the till and the QR menu will do with it.
  bool get isOn => isActive && isAvailable;

  bool get isOff => !isOn;

  /// Whether it can be put back at all. Stock 0 IS off (spec §6), and this
  /// screen carries no stepper to change that.
  bool get hasStock => stock > 0;
}

/// The whole list, plus what the database was able to tell us about it.
@immutable
class CafeMenuList {
  const CafeMenuList({
    required this.storeId,
    required this.items,
    required this.groupNames,
    required this.cafeColumnsKnown,
  });

  final String storeId;

  /// In-store items only, active ones only, sorted by name.
  final List<CafeMenuItem> items;

  /// The four slots, in order; an entry is null when that slot is unnamed.
  final List<String?> groupNames;

  /// False while `20260920_cafe_item_options.sql` is unapplied: no
  /// `off_since`, no `off_reason`, no `group_index`.
  final bool cafeColumnsKnown;

  static const CafeMenuList empty = CafeMenuList(
    storeId: '',
    items: <CafeMenuItem>[],
    groupNames: <String?>[null, null, null, null],
    cafeColumnsKnown: false,
  );

  List<CafeMenuItem> get offItems =>
      items.where((item) => item.isOff).toList(growable: false);

  /// The off items that a tap could actually put back.
  ///
  /// The stock rule is the TRIGGER's, and the trigger ships with the café
  /// migration. While that is unapplied, `is_available = true` puts a
  /// zero-stock item back exactly like any other, so refusing to try would
  /// leave an owner unable to undo their own tap, and would say "sold out" as
  /// the reason when nothing is enforcing it.
  List<CafeMenuItem> get restorableItems => offItems
      .where((item) => !cafeColumnsKnown || item.hasStock)
      .toList(growable: false);

  /// How many of the four slots carry a name. At four, the filter row says
  /// "Rename one to free a slot" (§8) instead of offering a fifth.
  int get namedGroups =>
      groupNames.where((name) => (name ?? '').trim().isNotEmpty).length;

  /// Which group an item belongs to, or null.
  ///
  /// `group_index` wins. Without it, the item's free-text `category` is
  /// matched against the four slot names, trimmed and case-folded — the same
  /// rule the migration's own backfill uses, so the screen groups items the
  /// same way before and after it is applied.
  int? groupOf(CafeMenuItem item) {
    final index = item.groupIndex;
    if (index != null && index >= 0 && index < cafeMenuGroupSlots) {
      return index;
    }
    final category = item.category.trim().toLowerCase();
    if (category.isEmpty) return null;
    for (var slot = 0; slot < groupNames.length; slot++) {
      final name = (groupNames[slot] ?? '').trim().toLowerCase();
      if (name.isNotEmpty && name == category) return slot;
    }
    return null;
  }

  int countIn(int? group) =>
      items.where((item) => groupOf(item) == group).length;

  bool get hasUngrouped => items.any((item) => groupOf(item) == null);
}

/// A write that did not land, and why.
class CafeMenuWriteRefused implements Exception {
  const CafeMenuWriteRefused(this.code);

  /// `not_written` — no row came back (RLS, or the row is not in `products`).
  /// `stock_zero` — the server put it straight back off: stock is 0.
  final String code;

  @override
  String toString() => 'CafeMenuWriteRefused($code)';
}

// ── The reads and the one write ─────────────────────────────────────────────

/// The menu manager's own Supabase access.
///
/// Separate from [CafeReads] for the reason that file gives for existing at
/// all: the money path is not where a menu screen should be editing, and this
/// one does write — to `products.is_available`, and to nothing else that
/// carries a price.
class CafeMenuReads {
  CafeMenuReads();

  final SupabaseClient _client = Supabase.instance.client;

  static const String _productsTable = 'products';
  static const String _storesTable = 'stores';

  /// Columns that have existed since the initial schema.
  static const String _baseColumns =
      'id, store_id, name, price, category, product_type, quantity, '
      'stock_count, is_active, is_available, photo_url';

  /// The three the café migration adds.
  static const String _cafeColumns = 'off_since, off_reason, group_index';

  /// The store's café menu, degrading to the base columns when the migration
  /// is not applied.
  Future<CafeMenuList> load(String storeId) async {
    final id = storeId.trim();
    if (id.isEmpty) return CafeMenuList.empty;

    var columnsKnown = true;
    List<Map<String, dynamic>> rows;
    try {
      rows = _rows(
        await _client
            .from(_productsTable)
            .select('$_baseColumns, $_cafeColumns')
            .eq('store_id', id),
      );
    } catch (error) {
      if (!cafeIsMissingColumn(error)) rethrow;
      columnsKnown = false;
      rows = _rows(
        await _client
            .from(_productsTable)
            .select(_baseColumns)
            .eq('store_id', id),
      );
    }

    final items = <CafeMenuItem>[];
    for (final row in rows) {
      if (!_isInStore(row)) continue;
      final item = _itemFrom(row);
      // An inactive item is not on the café menu at all, so listing it here
      // would offer a switch that changes nothing a guest can see.
      if (!item.isActive) continue;
      items.add(item);
    }
    items.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );

    return CafeMenuList(
      storeId: id,
      items: items,
      groupNames: await _groupNames(id),
      cafeColumnsKnown: columnsKnown,
    );
  }

  /// One tap: take the item off the menu, or put it back.
  ///
  /// [reason] is only sent when taking it off, and only when the column is
  /// there. `off_since` is never sent: the trigger stamps it, and the column
  /// comment says so in as many words.
  ///
  /// Throws [CafeMenuWriteRefused] rather than returning quietly, because an
  /// UPDATE that matches no row succeeds with no error (pos map, "RLS fails
  /// silently two ways").
  Future<void> setAvailability({
    required String productId,
    required bool on,
    required bool cafeColumnsKnown,
    String? reason,
  }) async {
    final id = productId.trim();
    if (id.isEmpty) throw const CafeMenuWriteRefused('not_written');

    final patch = <String, dynamic>{
      'is_available': on,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (!on && cafeColumnsKnown) {
      final text = (reason ?? '').trim();
      patch['off_reason'] = text.isEmpty ? null : text;
    }

    final row = await _update(id, patch);
    // The trigger forces a zero-stock in-store item straight back off. The
    // returned row is how that refusal is seen at all.
    if ((row['is_available'] != false) != on) {
      throw const CafeMenuWriteRefused('stock_zero');
    }
  }

  /// The owner's words for why an item is off, written on their own.
  Future<void> setOffReason({
    required String productId,
    required String reason,
  }) async {
    final id = productId.trim();
    if (id.isEmpty) throw const CafeMenuWriteRefused('not_written');
    final text = reason.trim();
    await _update(id, <String, dynamic>{
      'off_reason': text.isEmpty ? null : text,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  /// `UPDATE ... RETURNING`, with the café column dropped and retried once if
  /// the migration is not applied after all.
  Future<Map<String, dynamic>> _update(
    String id,
    Map<String, dynamic> patch,
  ) async {
    List<Map<String, dynamic>> written;
    try {
      written = _rows(
        await _client
            .from(_productsTable)
            .update(patch)
            .eq('id', id)
            .select('id, is_available'),
      );
    } catch (error) {
      if (!cafeIsMissingColumn(error) || !patch.containsKey('off_reason')) {
        rethrow;
      }
      final retry = Map<String, dynamic>.of(patch)..remove('off_reason');
      written = _rows(
        await _client
            .from(_productsTable)
            .update(retry)
            .eq('id', id)
            .select('id, is_available'),
      );
    }

    if (written.isEmpty) throw const CafeMenuWriteRefused('not_written');
    return written.first;
  }

  /// The store's four group names. A failure here costs the filter row, not
  /// the list, so it is caught rather than rethrown.
  Future<List<String?>> _groupNames(String storeId) async {
    try {
      final row = await _client
          .from(_storesTable)
          .select()
          .eq('id', storeId)
          .maybeSingle();
      if (row == null) return const <String?>[null, null, null, null];
      return <String?>[
        for (var slot = 0; slot < cafeMenuGroupSlots; slot++)
          _rowText(row['productType$slot']),
      ];
    } catch (error) {
      debugPrint('cafe: group names read failed: $error');
      return const <String?>[null, null, null, null];
    }
  }

  // ── Row parsing ───────────────────────────────────────────────────────────

  List<Map<String, dynamic>> _rows(dynamic value) {
    if (value is! List) return const <Map<String, dynamic>>[];
    return <Map<String, dynamic>>[
      for (final entry in value)
        if (entry is Map) Map<String, dynamic>.from(entry),
    ];
  }

  /// The same normalisation the mirror trigger and the service use.
  bool _isInStore(Map<String, dynamic> row) {
    final type = (row['product_type']?.toString() ?? 'DELIVERY')
        .toUpperCase()
        .replaceAll('-', '_')
        .trim();
    return type == 'IN_STORE';
  }

  CafeMenuItem _itemFrom(Map<String, dynamic> row) => CafeMenuItem.fromRow(row);
}

// ── Row parsing, shared with the item panel ─────────────────────────────────

int? _rowGroupIndex(dynamic value) {
  if (value is! num) return null;
  final index = value.toInt();
  return index >= 0 && index < cafeMenuGroupSlots ? index : null;
}

String? _rowText(dynamic value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

int _rowInt(dynamic value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double _rowDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

DateTime? _rowDate(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value.toLocal();
  return DateTime.tryParse(value.toString())?.toLocal();
}

// ── Providers ───────────────────────────────────────────────────────────────

/// The menu manager's reads. One instance; it holds no state.
final cafeMenuReadsProvider = Provider<CafeMenuReads>((ref) => CafeMenuReads());

/// The store's café menu. A future, not a stream: every change on this screen
/// is a tap this screen made, so it invalidates itself and re-reads. The till
/// grid and the QR menu are already streams on `in_store_products` and pick
/// the change up on their own.
final cafeMenuProvider =
    FutureProvider.autoDispose.family<CafeMenuList, String>(
  (ref, storeId) => ref.watch(cafeMenuReadsProvider).load(storeId),
);

/// The group filter: a slot 0..3, [cafeMenuUngrouped] for the items in no
/// group, or null for all.
final cafeMenuGroupFilterProvider =
    StateProvider.autoDispose<int?>((ref) => null);

/// The sentinel the filter uses for "in no group at all".
const int cafeMenuUngrouped = -1;

// ── The screen ──────────────────────────────────────────────────────────────

/// Opens the menu manager over the current surface.
///
/// A push, not a fourth mode on `/ManageTables`: the till, the floor and the
/// wall are one screen in three modes because they replace each other, while
/// the menu is somewhere you go and come back from — and a push gets "back"
/// right in both languages for free. `CafeSurface` is re-applied because a
/// pushed route is built outside the till's `Theme` subtree.
Future<void> showCafeMenuManager(
  BuildContext context, {
  required String storeId,
}) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => CafeSurface(child: CafeMenuManager(storeId: storeId)),
    ),
  );
}

/// The menu manager (spec §5F).
class CafeMenuManager extends ConsumerStatefulWidget {
  const CafeMenuManager({super.key, this.storeId = ''});

  /// The café whose menu this is. Empty resolves the signed-in owner's own
  /// store, the way every other POS surface does.
  final String storeId;

  @override
  ConsumerState<CafeMenuManager> createState() => _CafeMenuManagerState();
}

class _CafeMenuManagerState extends ConsumerState<CafeMenuManager> {
  /// Item ids with a write in flight. A second tap on the same row while the
  /// first is unanswered would race the two.
  final Set<String> _busy = <String>{};

  /// True while "Put them all back" is running.
  bool _restoring = false;

  @override
  Widget build(BuildContext context) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    final storeId = widget.storeId.trim().isNotEmpty
        ? widget.storeId.trim()
        : (ref.watch(posActiveStoreIdProvider).valueOrNull ?? '').trim();

    final shopName = storeId.isEmpty
        ? ''
        : ref.watch(cafeShopSettingsProvider(storeId)).value?.name ?? '';

    return Scaffold(
      backgroundColor: palette.page,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _Header(title: l10n.cafeTillNavMenu, shopName: shopName),
            Expanded(
              child: storeId.isEmpty
                  ? _MenuMessage(
                      title: l10n.posWallNoStore,
                      body: l10n.posWallNoStoreBody,
                    )
                  : ref.watch(cafeMenuProvider(storeId)).when(
                        loading: () => Center(
                          child:
                              CircularProgressIndicator(color: palette.accent),
                        ),
                        // The title and Retry, and no body: the only body
                        // strings to hand describe a WRITE that failed, which
                        // is a different thing from a menu that did not load.
                        error: (error, stack) => _MenuMessage(
                          title: l10n.posMenuLoadFailed,
                          onRetry: () =>
                              ref.invalidate(cafeMenuProvider(storeId)),
                        ),
                        data: (list) => _MenuBody(
                          list: list,
                          busy: _busy,
                          restoring: _restoring,
                          onToggle: (item, on) => _setOn(list, item, on),
                          onSayWhy: (item) => _askReason(list, item),
                          onRestoreAll: () => _putThemAllBack(list),
                        ),
                      ),
            ),
          ],
        ),
      ),
    );
  }

  // ── The writes ────────────────────────────────────────────────────────────

  /// One tap on a row's control.
  Future<void> _setOn(CafeMenuList list, CafeMenuItem item, bool on) async {
    if (_busy.contains(item.id) || _restoring) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busy.add(item.id));
    try {
      await ref.read(cafeMenuReadsProvider).setAvailability(
            productId: item.id,
            on: on,
            cafeColumnsKnown: list.cafeColumnsKnown,
          );
      if (!mounted) return;
      ref.invalidate(cafeMenuProvider(list.storeId));
      cafeSay(
        context,
        ref,
        on ? l10n.cafeMenuTurnedOn : l10n.cafeMenuTurnedOff,
      );
    } catch (error) {
      if (!mounted) return;
      cafeSay(context, ref, _writeFailureMessage(l10n, error), bad: true);
    } finally {
      if (mounted) setState(() => _busy.remove(item.id));
    }
  }

  /// "Put them all back" (§8, verbatim). Skips what it cannot put back and
  /// says how many moved, rather than claiming all of them did.
  Future<void> _putThemAllBack(CafeMenuList list) async {
    if (_restoring) return;
    final l10n = AppLocalizations.of(context)!;
    final wanted = list.restorableItems;
    if (wanted.isEmpty) return;

    setState(() => _restoring = true);
    var done = 0;
    Object? firstError;
    for (final item in wanted) {
      try {
        await ref.read(cafeMenuReadsProvider).setAvailability(
              productId: item.id,
              on: true,
              cafeColumnsKnown: list.cafeColumnsKnown,
            );
        done++;
      } catch (error) {
        firstError ??= error;
      }
    }
    if (!mounted) {
      return;
    }
    setState(() => _restoring = false);
    ref.invalidate(cafeMenuProvider(list.storeId));

    final total = list.offItems.length;
    if (done == 0) {
      cafeSay(
        context,
        ref,
        firstError == null
            ? l10n.cafeMenuChangeFailed
            : _writeFailureMessage(l10n, firstError),
        bad: true,
      );
      return;
    }
    cafeSay(
      context,
      ref,
      done == total
          ? l10n.cafeMenuTurnedOn
          : l10n.cafeMenuBackPartial(latinInt(done), latinInt(total)),
      bad: done != total,
    );
  }

  /// "Say why": the owner's own words, which the off row then prints verbatim.
  Future<void> _askReason(CafeMenuList list, CafeMenuItem item) async {
    final l10n = AppLocalizations.of(context)!;
    final reason = await _showReasonDialog(context, ref, item.offReason);
    if (reason == null || !mounted) return;
    setState(() => _busy.add(item.id));
    try {
      await ref
          .read(cafeMenuReadsProvider)
          .setOffReason(productId: item.id, reason: reason);
      if (!mounted) return;
      ref.invalidate(cafeMenuProvider(list.storeId));
    } catch (error) {
      if (!mounted) return;
      cafeSay(context, ref, _writeFailureMessage(l10n, error), bad: true);
    } finally {
      if (mounted) setState(() => _busy.remove(item.id));
    }
  }
}

/// Why a tap did not land, in words.
String _writeFailureMessage(AppLocalizations l10n, Object error) {
  if (error is CafeMenuWriteRefused && error.code == 'stock_zero') {
    return l10n.cafeMenuNeedsStock;
  }
  return l10n.cafeMenuChangeFailed;
}

/// One field, 120 characters, the length the column allows.
Future<String?> _showReasonDialog(
  BuildContext context,
  WidgetRef ref,
  String? current,
) {
  final palette = CafePalette.of(context);
  final l10n = AppLocalizations.of(context)!;
  final controller = TextEditingController(text: current ?? '');

  return showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: palette.card,
      // Flat, per the redesign: no M3 surface tint and no lift.
      surfaceTintColor: palette.card,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
      ),
      title: Text(
        l10n.cafeMenuReasonTitle,
        style: ref
            .localizedStyle(AgoraTokens.title17)
            .copyWith(color: palette.ink),
      ),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLength: 120,
        textInputAction: TextInputAction.done,
        style: cafeProse(ref, CafeType.body)
            .copyWith(color: palette.ink),
        decoration: InputDecoration(
          hintText: l10n.cafeMenuReasonHint,
          hintStyle: cafeProse(ref, CafeType.body)
              .copyWith(color: palette.inkMuted),
          enabledBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: palette.hairline(0.16)),
          ),
          focusedBorder: UnderlineInputBorder(
            borderSide: BorderSide(color: palette.accent),
          ),
        ),
        onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
      ),
      actions: <Widget>[
        CafeButton(
          label: l10n.cancel,
          compact: true,
          onPressed: () => Navigator.of(dialogContext).pop(),
        ),
        CafeButton(
          label: l10n.save,
          tone: CafeButtonTone.primary,
          compact: true,
          onPressed: () => Navigator.of(dialogContext).pop(controller.text),
        ),
      ],
    ),
  ).whenComplete(controller.dispose);
}

// ── The head ────────────────────────────────────────────────────────────────

class _Header extends ConsumerWidget {
  const _Header({required this.title, required this.shopName});

  final String title;
  final String shopName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Container(
      color: palette.card,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.s10,
        AgoraTokens.s10,
        AgoraTokens.s18,
        AgoraTokens.s10,
      ),
      child: Row(
        children: <Widget>[
          CafeHitArea(
            semanticLabel: l10n.back,
            onTap: () => Navigator.of(context).maybePop(),
            // `arrow_back` declares matchTextDirection, so it mirrors itself.
            child: Icon(
              Icons.arrow_back,
              size: AgoraTokens.icon20,
              color: palette.ink,
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.title20)
                      .copyWith(color: palette.ink),
                ),
                if (shopName.trim().isNotEmpty)
                  Text(
                    shopName.trim(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: cafeProse(ref, CafeType.label)
                        .copyWith(color: palette.inkMuted),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The whole body once the list is in: the strip, the filter row, the items.
class _MenuBody extends ConsumerWidget {
  const _MenuBody({
    required this.list,
    required this.busy,
    required this.restoring,
    required this.onToggle,
    required this.onSayWhy,
    required this.onRestoreAll,
  });

  final CafeMenuList list;
  final Set<String> busy;
  final bool restoring;
  final void Function(CafeMenuItem item, bool on) onToggle;
  final void Function(CafeMenuItem item) onSayWhy;
  final VoidCallback onRestoreAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final filter = ref.watch(cafeMenuGroupFilterProvider);

    final shown = filter == null
        ? list.items
        : list.items
            .where(
              (item) => filter == cafeMenuUngrouped
                  ? list.groupOf(item) == null
                  : list.groupOf(item) == filter,
            )
            .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _OffStrip(
          list: list,
          restoring: restoring,
          onRestoreAll: onRestoreAll,
        ),
        _GroupFilterRow(list: list),
        Expanded(
          // `shown`, not `list.items`: a filter that matches nothing must say
          // so rather than draw an empty scroll view.
          child: shown.isEmpty
              ? _MenuMessage(
                  title: l10n.posMenuEmptyTitle,
                  body: l10n.posMenuEmptyBody,
                )
              : ListView.separated(
                  padding: const EdgeInsetsDirectional.only(
                    bottom: AgoraTokens.s22,
                  ),
                  itemCount: shown.length,
                  separatorBuilder: (context, index) => Divider(
                    height: AgoraTokens.hairlineWidth,
                    thickness: AgoraTokens.hairlineWidth,
                    color: CafePalette.of(context).hairline(0.10),
                  ),
                  itemBuilder: (context, index) {
                    final item = shown[index];
                    return _ItemRow(
                      list: list,
                      item: item,
                      busy: busy.contains(item.id) || restoring,
                      onToggle: (on) => onToggle(item, on),
                      onSayWhy: () => onSayWhy(item),
                      // Price, stock, group, description and options are the
                      // item panel's (§5F, #menu-item); this screen stays the
                      // one place the On/Off flag is tapped.
                      onOpen: () => showCafeItemPanel(
                        context,
                        list: list,
                        item: item,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// ── The off-strip ───────────────────────────────────────────────────────────

/// What is off right now, in the owner's own words (spec §5F).
///
/// A minimum of 50 px, never a fixed 50 (§10): the names are printed verbatim
/// and a café with six items off needs six names, not an ellipsis.
class _OffStrip extends ConsumerWidget {
  const _OffStrip({
    required this.list,
    required this.restoring,
    required this.onRestoreAll,
  });

  final CafeMenuList list;
  final bool restoring;
  final VoidCallback onRestoreAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final off = list.offItems;
    final restorable = list.restorableItems;
    final narrow = _isNarrow(context);

    final putBack = CafeButton(
      label: l10n.cafeMenuPutThemAllBack,
      compact: true,
      tone: CafeButtonTone.primary,
      onPressed: restoring || restorable.isEmpty ? null : onRestoreAll,
      disabledReason: restorable.isEmpty ? l10n.cafeMenuNeedsStock : null,
    );

    return Container(
      constraints: const BoxConstraints(minHeight: CafeMetrics.minMenuOffStrip),
      color: palette.fill,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.s18,
        AgoraTokens.s10,
        AgoraTokens.s18,
        AgoraTokens.s10,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Icon(
            off.isEmpty
                ? Icons.check_circle_outline
                : Icons.remove_shopping_cart_outlined,
            size: AgoraTokens.icon19,
            color: off.isEmpty ? palette.availableInk : palette.accentDeep,
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: off.isEmpty
                ? Text(
                    l10n.cafeMenuNothingOff,
                    style: cafeProse(ref, CafeType.body)
                        .copyWith(color: palette.inkSecondary),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        l10n.cafeMenuOffNow,
                        style: cafeProse(ref, CafeType.eyebrow)
                            .copyWith(color: palette.inkDim),
                      ),
                      const SizedBox(height: 2),
                      // Verbatim, every one of them (§5F).
                      Text(
                        off.map((item) => item.name).join(' · '),
                        style: cafeProse(ref, CafeType.body)
                            .copyWith(color: palette.ink),
                      ),
                      if (!list.cafeColumnsKnown) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          l10n.cafeMenuReasonsNotRecorded,
                          style: cafeProse(ref, CafeType.eyebrow)
                              .copyWith(color: palette.inkDim),
                        ),
                      ],
                      // On a phone the button sits under the names: beside
                      // them it left the names about 130 px at 360.
                      if (narrow) ...<Widget>[
                        const SizedBox(height: AgoraTokens.s10),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: putBack,
                        ),
                      ],
                    ],
                  ),
          ),
          if (off.isNotEmpty && !narrow) ...<Widget>[
            const SizedBox(width: AgoraTokens.s14),
            putBack,
          ],
        ],
      ),
    );
  }
}

// ── The filter row ──────────────────────────────────────────────────────────

/// Four groups, and no way to make a fifth (spec §5F, §6).
///
/// When all four slots carry a name the row says "Rename one to free a slot"
/// (§8, verbatim) — as a statement, not a control: the names themselves live
/// on the store form, which is merchant's.
class _GroupFilterRow extends ConsumerWidget {
  const _GroupFilterRow({required this.list});

  final CafeMenuList list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final filter = ref.watch(cafeMenuGroupFilterProvider);

    void select(int? group) =>
        ref.read(cafeMenuGroupFilterProvider.notifier).state = group;

    final chips = <Widget>[
      CafeZoneChip(
        label: l10n.posMenuCategoryAll,
        selected: filter == null,
        onTap: () => select(null),
        count: list.items.length,
      ),
      // A named slot with nothing in it gets no chip: a filter that can only
      // produce an empty list is not a filter.
      for (var slot = 0; slot < list.groupNames.length; slot++)
        if ((list.groupNames[slot] ?? '').trim().isNotEmpty &&
            list.countIn(slot) > 0)
          CafeZoneChip(
            label: list.groupNames[slot]!.trim(),
            selected: filter == slot,
            onTap: () => select(slot),
            count: list.countIn(slot),
          ),
      if (list.hasUngrouped)
        CafeZoneChip(
          label: l10n.cafeMenuNoGroup,
          selected: filter == cafeMenuUngrouped,
          onTap: () => select(cafeMenuUngrouped),
          count: list.countIn(null),
        ),
    ];

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.s18,
        AgoraTokens.s10,
        AgoraTokens.s18,
        AgoraTokens.s10,
      ),
      decoration: BoxDecoration(
        color: palette.page,
        border: Border(
          bottom: BorderSide(
            color: palette.hairline(0.10),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (final chip in chips) ...<Widget>[
                  chip,
                  const SizedBox(width: AgoraTokens.s10),
                ],
              ],
            ),
          ),
          if (list.namedGroups >= cafeMenuGroupSlots) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              l10n.cafeMenuGroupsFull,
              style: cafeProse(ref, CafeType.eyebrow)
                  .copyWith(color: palette.inkDim),
            ),
          ],
        ],
      ),
    );
  }
}

// ── One row ─────────────────────────────────────────────────────────────────

/// One item: what it is, what it costs, and the one control that matters.
///
/// An off row takes the fill colour and a `remove_shopping_cart` thumb, and
/// reads "Off since 11:04 · beans ran out" — §5F, and §8 for the wording.
class _ItemRow extends ConsumerWidget {
  const _ItemRow({
    required this.list,
    required this.item,
    required this.busy,
    required this.onToggle,
    required this.onSayWhy,
    required this.onOpen,
  });

  final CafeMenuList list;
  final CafeMenuItem item;
  final bool busy;
  final void Function(bool on) onToggle;
  final VoidCallback onSayWhy;

  /// Opens the item panel. The row itself is the affordance, so the control
  /// on the trailing edge keeps the whole of its own hit area.
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final off = item.isOff;
    final group = list.groupOf(item);
    final groupName =
        group == null ? null : (list.groupNames[group] ?? '').trim();
    final narrow = _isNarrow(context);

    return Container(
      color: off ? palette.fill : palette.card,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.s18,
        AgoraTokens.s10,
        AgoraTokens.s18,
        AgoraTokens.s10,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Semantics(
              button: true,
              label: item.name,
              hint: l10n.edit,
              child: InkWell(
                onTap: onOpen,
                borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    _Thumb(item: item),
                    const SizedBox(width: AgoraTokens.s14),
                    Expanded(
                      child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref.localizedStyle(AgoraTokens.title15).copyWith(
                        color: off ? palette.inkSecondary : palette.ink,
                      ),
                ),
                const SizedBox(height: 2),
                // A `Wrap`, not a `Row` (café pass 2B): the price is not
                // flexible, and on a phone the name column is ~140 wide, so
                // the group name drops under the price instead of pushing it.
                Wrap(
                  spacing: AgoraTokens.s10,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    MoneyText(
                      amount: item.price,
                      numeralStyle: AgoraTokens.numeral17,
                      currencyStyle: CafeType.label,
                      color: palette.priceInk,
                    ),
                    if (groupName != null && groupName.isNotEmpty)
                      Text(
                        groupName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: cafeProse(ref, CafeType.label)
                            .copyWith(color: palette.inkMuted),
                      ),
                    // The stock, read with the GREATEST rule (2026-11-30), so
                    // this one list answers on/off, price, group AND stock.
                    // At 0 it says "Sold out": once orders decrement stock and
                    // the café trigger turns a 0-stock item Off, that is the
                    // reason the row is off, and it is a true one.
                    Text(
                      item.hasStock
                          ? l10n.productStockUnits
                              .replaceAll('{count}', latinInt(item.stock))
                          : l10n.productStockSoldOut,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: cafeProse(ref, CafeType.label).copyWith(
                        color: item.hasStock
                            ? palette.inkMuted
                            : palette.accentDeep,
                      ),
                    ),
                  ],
                ),
                if (off) _OffLine(item: item, list: list, onSayWhy: onSayWhy),
              ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(width: narrow ? AgoraTokens.s10 : AgoraTokens.s14),
          _OnOffControl(
            on: !off,
            busy: busy,
            width: narrow ? _controlWidthNarrow : _controlWidth,
            // Stock 0 is the same state as Off (§6), and the stepper that
            // would fix it is the item panel's, not this screen's. Only once
            // the trigger is live, though: before then nothing enforces the
            // rule and the item goes back on like any other.
            onDisabledReason: list.cafeColumnsKnown && !item.hasStock
                ? l10n.cafeMenuNeedsStock
                : null,
            onSelect: onToggle,
          ),
        ],
      ),
    );
  }
}

/// 48 px: the item's photo, or the off thumb the spec names.
class _Thumb extends StatelessWidget {
  const _Thumb({required this.item});

  final CafeMenuItem item;

  @override
  Widget build(BuildContext context) {
    final palette = CafePalette.of(context);
    const double size = 48;
    final radius = BorderRadius.circular(AgoraTokens.r12);

    if (item.isOff) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: radius,
          border: Border.all(
            color: palette.hairline(0.14),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        child: Icon(
          Icons.remove_shopping_cart_outlined,
          size: AgoraTokens.icon19,
          color: palette.accentDeep,
        ),
      );
    }

    return SizedBox(
      width: size,
      height: size,
      child: AdaptiveRemoteImage(
        imageUrl: item.photoUrl ?? '',
        borderRadius: radius,
        placeholderIcon: Icons.restaurant_menu_outlined,
        errorIcon: Icons.broken_image_outlined,
        backgroundColor: palette.fill,
      ),
    );
  }
}

/// "Off since 11:04 · beans ran out" — and, while no reason has been given,
/// the one affordance that captures it.
class _OffLine extends ConsumerWidget {
  const _OffLine({
    required this.item,
    required this.list,
    required this.onSayWhy,
  });

  final CafeMenuItem item;
  final CafeMenuList list;
  final VoidCallback onSayWhy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    // Without the migration there is no `off_since` and no `off_reason`, so
    // there is nothing to print: the control already says the item is off.
    final since = item.offSince;
    if (!list.cafeColumnsKnown || since == null) {
      return const SizedBox.shrink();
    }

    final time = cafeClockTime(context, since);
    final reason = (item.offReason ?? '').trim();

    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 2),
      child: Row(
        children: <Widget>[
          Flexible(
            child: Text(
              reason.isEmpty
                  ? l10n.cafeMenuOffSince(time)
                  : l10n.cafeMenuOffSinceReason(time, reason),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: cafeProse(ref, CafeType.label)
                  .copyWith(color: palette.accentDeep),
            ),
          ),
          // Only while the reason is missing: the row prints the owner's own
          // words, and an affordance beside them that would replace them is
          // an editor, which §5F says this screen is not.
          if (reason.isEmpty) ...<Widget>[
            const SizedBox(width: AgoraTokens.s10),
            CafeHitArea(
              semanticLabel: l10n.cafeMenuSayWhy,
              onTap: onSayWhy,
              child: Text(
                l10n.cafeMenuSayWhy,
                style: cafeProse(ref, CafeType.label).copyWith(
                      color: palette.inkSecondary,
                      decoration: TextDecoration.underline,
                      decorationColor: palette.hairline(0.4),
                    ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ── The On/Off control ──────────────────────────────────────────────────────

/// 150 × 34 as drawn (§5F), inside a 44 px hit area (§9).
///
/// The visual box is NOT grown to 44: §9 asks for "an expanded tap area
/// without changing the visual box", so the pill is centred inside a 44 px
/// row and two full-height transparent halves take the taps. Each half is its
/// own `Semantics` with `selected`, because the selection is drawn in colour
/// and weight, which a screen reader cannot see.
class _OnOffControl extends ConsumerWidget {
  const _OnOffControl({
    required this.on,
    required this.onSelect,
    this.onDisabledReason,
    this.busy = false,
    this.width = _controlWidth,
  });

  /// [_controlWidth] as drawn; [_controlWidthNarrow] on a phone.
  final double width;

  final bool on;
  final void Function(bool on) onSelect;

  /// Present means the ON half is disabled, and says why.
  final String? onDisabledReason;

  final bool busy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final canTurnOn = onDisabledReason == null && !busy;

    final pill = Container(
      width: width,
      constraints: const BoxConstraints(
        minHeight: CafeMetrics.minAvailabilityControl,
      ),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusControl),
        border: Border.all(
          color: palette.hairline(0.18),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _Segment(
              label: l10n.cafeMenuOn,
              selected: on,
              ground: palette.available,
              ink: palette.card,
              dimmed: !canTurnOn && !on,
            ),
          ),
          Expanded(
            child: _Segment(
              label: l10n.cafeMenuOff,
              selected: !on,
              ground: palette.accent,
              ink: palette.card,
              dimmed: false,
            ),
          ),
        ],
      ),
    );

    return SizedBox(
      width: width,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: CafeMetrics.minTapTarget),
        child: Stack(
          alignment: AlignmentDirectional.center,
          children: <Widget>[
            IgnorePointer(child: pill),
            Positioned.fill(
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _SegmentTap(
                      label: l10n.cafeMenuOn,
                      selected: on,
                      hint: onDisabledReason,
                      onTap: on || !canTurnOn ? null : () => onSelect(true),
                    ),
                  ),
                  Expanded(
                    child: _SegmentTap(
                      label: l10n.cafeMenuOff,
                      selected: !on,
                      onTap: !on || busy ? null : () => onSelect(false),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Half of the pill, drawn.
class _Segment extends ConsumerWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.ground,
    required this.ink,
    required this.dimmed,
  });

  final String label;
  final bool selected;
  final Color ground;
  final Color ink;

  /// True where this half cannot be chosen: it fades, and the row says why.
  final bool dimmed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final labelInk = selected
        ? ink
        : palette.inkSecondary.withValues(alpha: dimmed ? 0.4 : 1);

    return Container(
      alignment: Alignment.center,
      constraints: const BoxConstraints(
        minHeight: CafeMetrics.minAvailabilityControl,
      ),
      decoration: BoxDecoration(
        color: selected ? ground : Colors.transparent,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusControl - 1),
      ),
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 4),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: cafeProse(ref, CafeType.label).copyWith(
              color: labelInk,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
      ),
    );
  }
}

/// Half of the pill, tapped: 44 px tall, invisible, and the only thing that
/// answers a finger.
class _SegmentTap extends StatelessWidget {
  const _SegmentTap({
    required this.label,
    required this.selected,
    required this.onTap,
    this.hint,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final control = Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null || selected,
      label: label,
      hint: hint,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusControl),
        child: const SizedBox(
          height: CafeMetrics.minTapTarget,
          width: double.infinity,
        ),
      ),
    );

    final reason = hint;
    if (onTap != null || reason == null || reason.isEmpty) return control;
    return Tooltip(message: reason, child: control);
  }
}

// ── Empty and failed ────────────────────────────────────────────────────────

class _MenuMessage extends ConsumerWidget {
  const _MenuMessage({required this.title, this.body, this.onRetry});

  final String title;

  /// Omitted where there is nothing true to say beyond the title.
  final String? body;

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(AgoraTokens.s26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              title,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.title17)
                  .copyWith(color: palette.ink),
            ),
            if ((body ?? '').trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                body!,
                textAlign: TextAlign.center,
                style: cafeProse(ref, CafeType.body)
                    .copyWith(color: palette.inkMuted),
              ),
            ],
            if (onRetry != null) ...<Widget>[
              const SizedBox(height: AgoraTokens.s14),
              CafeButton(
                label: l10n.retry,
                tone: CafeButtonTone.primary,
                onPressed: onRetry,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
