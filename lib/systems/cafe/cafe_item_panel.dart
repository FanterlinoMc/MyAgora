// CAFÉ ITEM PANEL — one menu item, opened from a menu manager row.
// Spec §5F (#menu-item), 460 wide, and criteria §12.4 and §12.5.
//
// WHAT THIS SCREEN IS FOR. §5F: "Item panel: price · stock stepper · group;
// guest description; options in three kinds only — size, milk, addon — each a
// name, a '+n' price on top, and exactly one DEFAULT. Stock 0 is how a store
// says sold out — the same switch as the row's Off, never a second one."
// Everything else about an item — its name, its photo, whether it is listed
// at all — is merchant's product form. This panel is the café's own slice.
//
// NO SECOND SWITCH, AND NO FULFILMENT CONTROL (§5F, §12.5). There is no
// On/Off control here: that control is the manager row's, and duplicating it
// would make "off" a thing with two homes. What this panel owns is the OTHER
// half of the same state — the stock. So:
//   * saving a stock of 0 on an item that is on sends `is_available = false`
//     in the SAME write, because §6 says stock 0 and Off are one state;
//   * saving a stock above 0 on an item that is off AND currently at 0 sends
//     `is_available = true` in the same write, because the server's trigger
//     forces a zero-stock in-store row straight back off, so availability
//     alone would be a no-op (backend report 2026-09-20, and the menu
//     manager's On segment is disabled with exactly that reason);
//   * a stock change that does not cross zero never touches availability. An
//     item taken off because the beans ran out stays off while its price is
//     edited.
// Nothing here writes `product_type`.
//
// BOTH SIDES OF `20260920_cafe_item_options.sql`, WHICH IS NOT APPLIED:
//   * `product_options` missing (PGRST205 / 42P01) → the options editor is
//     not drawn at all, replaced by one line saying options are not switched
//     on yet. No invented option, no invented default (house rule: render
//     nothing you cannot source).
//   * `products.group_index` missing (PGRST204 / 42703) → the group is read
//     from `products.category`, case-folded against the store's four
//     `productType` slots — the same rule the migration's own backfill uses
//     and the same one [CafeMenuList.groupOf] applies — and a group change
//     writes `category` alone. Once the column is there the write carries
//     BOTH, which is what backend's note to merchant asks for.
//   * `products.description` and `is_available` have existed since the
//     initial schema, so the description and the availability half of a stock
//     write are real on both sides.
//
// THE OPTION RULES ARE THE SERVER'S; THIS SCREEN MATCHES THEM, NEVER FIGHTS
// THEM. `product_options` carries two triggers: the first option of a kind
// becomes the default, the only default cannot be un-set, setting a new one
// clears its siblings, and deleting the default promotes the next by
// `(sort_order, lower(btrim(name)), id)`. So this screen never sends
// `is_default: false`, never sends `sort_order`, sorts by that same key so
// the promotion is visibly the row the reader expected, and re-reads after
// every write instead of guessing what the trigger did.
//
// EVERY WRITE IS CONFIRMED BY READING THE ROW BACK. `UPDATE ... RETURNING`
// (`.select()` on the write) for the same reason the menu manager does it:
// the pos map's standing trap is that an UPDATE or DELETE with no admitting
// policy succeeds on ZERO rows. No row back means refused, and the row that
// does come back is compared field by field against what was sent — but only
// against the fields that were sent, so a legitimately unchanged
// `is_available` on a patch that never asked about it is not read as a
// refusal.
//
// NO PRICE THIS SCREEN COMPUTES IS A PRICE ANYONE IS CHARGED. The item price
// and each option's "+n" are DEFINITIONS, which is why they are editable
// here. There is deliberately no "item + defaults = 45" figure anywhere on
// this panel: money a guest pays is priced by `pos_submit_order` on the
// server and recorded on the round, and no café surface shows a price the
// server will charge (the suite's standing rule).
//
// COLOUR AND TYPE come from `CafePalette` and the shared parts; spacing and
// the type scale from `AgoraTokens`. Every inset is directional, so Arabic is
// this same panel mirrored (§I), and every numeral goes through
// `AgoraTokens.numerals` / `latinInt` so digits stay Western (§I).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../Widgets/cafe_palette.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/search_text.dart' show latinDigits;
import '../../l10n/app_localizations.dart';
import '../../ui/Notification/commerce_ui.dart';
import '../../ui/checkout/checkout_data.dart' show latinInt;
import '../../ui/checkout/widgets/money_text.dart';
import 'cafe_floor_parts.dart';
import 'cafe_menu_manager.dart';
import 'cafe_reads.dart' show cafeIsMissingColumn, cafeIsMissingRelation;

/// 460, as the design pins both side panels (§5B and §5F). The table detail's
/// constant is the same number and is reused rather than copied, so the two
/// panels can never drift apart by a pixel.
const double _panelWidth = CafeMetrics.tableDetailWidth;

/// The stepper's drawn box (§9: "Round + stepper 32 × 32 → 44 px"). The 44
/// comes from [CafeHitArea] around it, and the box itself stays 32.
const double _stepperBox = 32;

/// `product_options.name` is `length(name) <= 60`, and a blank name is
/// refused by `product_options_name_shape`.
const int _optionNameMax = 60;

/// `product_options_price_range`: `price_on_top >= 0 AND <= 100000`.
const double _optionPriceMax = 100000;

/// `products.description` has no length constraint in the schema; this is the
/// same ceiling the store description uses, so a guest line stays a line.
const int _guestDescriptionMax = 300;

// ── The three option kinds ──────────────────────────────────────────────────

/// Spec §6: "Customisation — kind ∈ size | milk | addon. Name, price-on-top,
/// one default. Nothing else fits an order line."
///
/// Three, and the CHECK constraint `product_options_kind_known` says the same
/// three. A fourth kind is a migration, not a client change.
enum CafeOptionKind {
  size('size'),
  milk('milk'),
  addon('addon');

  const CafeOptionKind(this.wire);

  /// Exactly the string the column holds.
  final String wire;

  static CafeOptionKind? fromWire(Object? value) {
    final text = value?.toString().trim().toLowerCase() ?? '';
    for (final kind in CafeOptionKind.values) {
      if (kind.wire == text) return kind;
    }
    return null;
  }
}

/// The heading a kind gets, in the reader's language.
String cafeOptionKindWord(AppLocalizations l10n, CafeOptionKind kind) {
  switch (kind) {
    case CafeOptionKind.size:
      return l10n.cafeItemKindSize;
    case CafeOptionKind.milk:
      return l10n.cafeItemKindMilk;
    case CafeOptionKind.addon:
      return l10n.cafeItemKindAddon;
  }
}

/// One option definition (spec §6.1 `Option`).
@immutable
class CafeItemOption {
  const CafeItemOption({
    required this.id,
    required this.kind,
    required this.name,
    required this.priceOnTop,
    required this.isDefault,
    required this.sortOrder,
  });

  final String id;
  final CafeOptionKind kind;
  final String name;

  /// Added to the item price for a line that names it — by the SERVER, at
  /// send. A client never sends money (the column's own COMMENT says so).
  final double priceOnTop;

  final bool isDefault;

  /// Never written by this screen; it is the first key the promote-on-delete
  /// trigger orders by, so the list is sorted by it to make that visible.
  final int sortOrder;
}

/// One item, as this panel needs it: the manager's row plus the two things
/// only this screen reads — the guest description and the options.
@immutable
class CafeItemDetail {
  const CafeItemDetail({
    required this.item,
    required this.guestDescription,
    required this.options,
    required this.optionsAvailable,
    required this.cafeColumnsKnown,
  });

  /// Price, stock, availability and group, in the shape the menu manager
  /// already defines. Re-read here rather than carried in from the row, so
  /// what the panel shows is what the database says right now.
  final CafeMenuItem item;

  /// `products.description` — the line the QR menu prints under the name.
  final String guestDescription;

  /// Sorted by `(sort_order, name, id)`, the order the server promotes in.
  final List<CafeItemOption> options;

  /// False while `20260920_cafe_item_options.sql` is unapplied: there is no
  /// `product_options` table, so there are no options to show and none to
  /// invent.
  final bool optionsAvailable;

  /// Whether `products.group_index` is there.
  final bool cafeColumnsKnown;

  List<CafeItemOption> optionsOf(CafeOptionKind kind) =>
      options.where((option) => option.kind == kind).toList(growable: false);
}

// ── The reads and the writes ────────────────────────────────────────────────

/// This panel's own Supabase access.
///
/// Separate from [CafeMenuReads] because the two surfaces write different
/// columns for different reasons, and separate from the money path for the
/// reason `cafe_reads.dart` gives: `createOrder` is not somewhere a menu
/// editor should be reaching into.
class CafeItemReads {
  CafeItemReads();

  final SupabaseClient _client = Supabase.instance.client;

  static const String _productsTable = 'products';
  static const String _optionsTable = 'product_options';

  /// One item and its options.
  ///
  /// The product row is read with a bare `select()` on purpose: it returns
  /// every column the database actually has, so whether the café migration is
  /// applied is answered by the row itself (`containsKey('group_index')`)
  /// rather than by a failed request and a retry.
  Future<CafeItemDetail> load({
    required String storeId,
    required String productId,
  }) async {
    final id = productId.trim();
    if (id.isEmpty) {
      throw StateError('cafe item panel: no product id');
    }

    final row = await _client
        .from(_productsTable)
        .select()
        .eq('id', id)
        .maybeSingle();
    if (row == null) {
      // Not "empty": either the row is gone or this caller cannot read it.
      // Saying "no options" here would be an invention.
      throw StateError('cafe item panel: $id is not readable');
    }

    final product = Map<String, dynamic>.from(row);
    final cafeColumnsKnown = product.containsKey('group_index');

    var optionsAvailable = true;
    var options = const <CafeItemOption>[];
    try {
      final rows = await _client
          .from(_optionsTable)
          .select()
          .eq('product_id', id);
      options = _optionsFrom(rows);
    } catch (error) {
      if (!cafeIsMissingRelation(error)) rethrow;
      optionsAvailable = false;
    }

    return CafeItemDetail(
      item: CafeMenuItem.fromRow(product),
      guestDescription: product['description']?.toString().trim() ?? '',
      options: options,
      optionsAvailable: optionsAvailable,
      cafeColumnsKnown: cafeColumnsKnown,
    );
  }

  /// The panel's one product write: price, stock, group, description — and
  /// availability only where the stock crossed zero.
  ///
  /// [stock] is null unless the owner changed the stock field, and then
  /// neither stock column is sent (2026-11-30). Orders decrement stock on the
  /// server once `20261130_orders_reduce_stock.sql` is applied, so an
  /// absolute figure read when the panel opened would overwrite whatever the
  /// till sold since — a price edit must not restock the item. When it IS
  /// sent, both columns go together (the GREATEST rule).
  ///
  /// [groupIndex] and [groupName] travel together: the index is the column
  /// the migration adds, the name is `products.category`, which is what the
  /// QR menu's chips and the till's grid group by today. Before the migration
  /// only the name is written, which is exactly what the migration's backfill
  /// then reads.
  ///
  /// Throws [CafeMenuWriteRefused] rather than returning quietly: an UPDATE
  /// with no admitting policy succeeds on zero rows (pos map, "RLS fails
  /// silently two ways").
  Future<CafeMenuItem> saveFields({
    required String productId,
    required double price,
    required int? stock,
    required String guestDescription,
    int? groupIndex,
    String? groupName,
    bool? availability,
  }) async {
    final id = productId.trim();
    if (id.isEmpty) throw const CafeMenuWriteRefused('not_written');

    final patch = <String, dynamic>{
      'price': price,
      'description': guestDescription,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    if (stock != null) {
      // BOTH columns, always together. The stock rule is
      // GREATEST(COALESCE(stock_count,0), COALESCE(quantity,0)) on the server
      // and in the client (CLAUDE.md, "Money and stock"), so writing one and
      // leaving the other is how a sold-out item stays in stock.
      patch['stock_count'] = stock;
      patch['quantity'] = stock;
    }
    if (groupIndex != null) patch['group_index'] = groupIndex;
    if ((groupName ?? '').trim().isNotEmpty) {
      patch['category'] = groupName!.trim();
    }
    if (availability != null) patch['is_available'] = availability;

    var written = await _updateProduct(id, patch);
    if (written == null) {
      // The only column here that may not exist yet.
      if (!patch.containsKey('group_index')) {
        throw const CafeMenuWriteRefused('not_written');
      }
      final retry = Map<String, dynamic>.of(patch)..remove('group_index');
      written = await _updateProduct(id, retry, allowMissingColumn: false);
      if (written == null) throw const CafeMenuWriteRefused('not_written');
      patch.remove('group_index');
    }

    final saved = CafeMenuItem.fromRow(written);

    // Confirm only what was sent. A patch that never mentioned availability
    // must not be read as refused because the server left the item off.
    if (!_sameMoney(saved.price, price)) {
      throw const CafeMenuWriteRefused('not_written');
    }
    if (stock != null && saved.stock != stock) {
      throw const CafeMenuWriteRefused('not_written');
    }
    if (patch.containsKey('group_index') && saved.groupIndex != groupIndex) {
      throw const CafeMenuWriteRefused('not_written');
    }
    if (availability != null && saved.isAvailable != availability) {
      // Asked to put it back and it came back off: the trigger refused,
      // which it only does for stock. Same code, same words, as the manager.
      throw CafeMenuWriteRefused(availability ? 'stock_zero' : 'not_written');
    }
    return saved;
  }

  /// Add one option to a kind.
  ///
  /// `is_default` is deliberately never sent: the trigger makes the first
  /// option of a kind the default, and letting the client decide would be two
  /// rules for one invariant.
  Future<void> addOption({
    required String productId,
    required String storeId,
    required CafeOptionKind kind,
    required String name,
    required double priceOnTop,
  }) async {
    final id = productId.trim();
    final store = storeId.trim();
    final text = name.trim();
    if (id.isEmpty || store.isEmpty || text.isEmpty) {
      throw const CafeMenuWriteRefused('not_written');
    }

    try {
      final rows = await _client.from(_optionsTable).insert(<String, dynamic>{
        'product_id': id,
        // NOT NULL, and the RLS WITH CHECK also requires the product to
        // belong to this store.
        'store_id': store,
        'kind': kind.wire,
        'name': text,
        'price_on_top': priceOnTop,
      }).select();
      if (_rows(rows).isEmpty) throw const CafeMenuWriteRefused('not_written');
    } on PostgrestException catch (error) {
      // idx_product_options_name: one name per kind per item, however cased.
      if (error.code == '23505') {
        throw const CafeMenuWriteRefused('duplicate');
      }
      rethrow;
    }
  }

  /// Move the default to [optionId].
  ///
  /// Only ever `true`. Clearing the old default is the trigger's job, and the
  /// only default cannot be un-set, so there is no "false" to send.
  Future<void> setDefaultOption(String optionId) async {
    final id = optionId.trim();
    if (id.isEmpty) throw const CafeMenuWriteRefused('not_written');
    final rows = _rows(
      await _client
          .from(_optionsTable)
          .update(<String, dynamic>{'is_default': true})
          .eq('id', id)
          .select(),
    );
    if (rows.isEmpty) throw const CafeMenuWriteRefused('not_written');
    if (rows.first['is_default'] != true) {
      throw const CafeMenuWriteRefused('not_written');
    }
  }

  /// Delete one option. The server promotes the next of that kind if this was
  /// the default; the panel re-reads rather than predicting which.
  Future<void> deleteOption(String optionId) async {
    final id = optionId.trim();
    if (id.isEmpty) throw const CafeMenuWriteRefused('not_written');
    final rows = _rows(
      await _client.from(_optionsTable).delete().eq('id', id).select(),
    );
    if (rows.isEmpty) throw const CafeMenuWriteRefused('not_written');
  }

  /// `UPDATE ... RETURNING`. Null means "a column in this patch is not there".
  Future<Map<String, dynamic>?> _updateProduct(
    String id,
    Map<String, dynamic> patch, {
    bool allowMissingColumn = true,
  }) async {
    List<Map<String, dynamic>> written;
    try {
      written = _rows(
        await _client
            .from(_productsTable)
            .update(patch)
            .eq('id', id)
            .select(),
      );
    } catch (error) {
      if (allowMissingColumn && cafeIsMissingColumn(error)) return null;
      rethrow;
    }
    if (written.isEmpty) throw const CafeMenuWriteRefused('not_written');
    return written.first;
  }

  List<CafeItemOption> _optionsFrom(dynamic value) {
    final options = <CafeItemOption>[];
    for (final row in _rows(value)) {
      final kind = CafeOptionKind.fromWire(row['kind']);
      final name = row['name']?.toString().trim() ?? '';
      final id = row['id']?.toString() ?? '';
      // A row whose kind the client does not know is not drawn: §6 says three
      // kinds, and a fourth would have nowhere true to go.
      if (kind == null || id.isEmpty || name.isEmpty) continue;
      options.add(
        CafeItemOption(
          id: id,
          kind: kind,
          name: name,
          priceOnTop: _double(row['price_on_top']),
          isDefault: row['is_default'] == true,
          sortOrder: _int(row['sort_order']),
        ),
      );
    }
    // The promote-on-delete trigger orders by exactly this key, so the row
    // that inherits a deleted default is the row a reader would point at.
    options.sort((a, b) {
      final order = a.sortOrder.compareTo(b.sortOrder);
      if (order != 0) return order;
      final name = a.name.toLowerCase().compareTo(b.name.toLowerCase());
      if (name != 0) return name;
      return a.id.compareTo(b.id);
    });
    return List<CafeItemOption>.unmodifiable(options);
  }

  List<Map<String, dynamic>> _rows(dynamic value) {
    if (value is! List) return const <Map<String, dynamic>>[];
    return <Map<String, dynamic>>[
      for (final entry in value)
        if (entry is Map) Map<String, dynamic>.from(entry),
    ];
  }

  /// Two prices are the same price at 2 dp — the tolerance the order merge
  /// key and the RPC already use, and the one `double precision` deserves.
  bool _sameMoney(double a, double b) => (a - b).abs() < 0.005;

  int _int(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  double _double(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}

// ── Providers ───────────────────────────────────────────────────────────────

/// The panel's reads. One instance; it holds no state.
final cafeItemReadsProvider = Provider<CafeItemReads>((ref) => CafeItemReads());

/// One item, by store and product.
///
/// A future, not a stream, for the menu manager's reason: every change on
/// this panel is a write this panel made, so it invalidates itself. The till
/// grid and the QR menu are already streams on `in_store_products` and pick
/// the change up on their own.
final cafeItemProvider = FutureProvider.autoDispose
    .family<CafeItemDetail, ({String storeId, String productId})>(
  (ref, key) => ref.watch(cafeItemReadsProvider).load(
        storeId: key.storeId,
        productId: key.productId,
      ),
);

// ── The panel ───────────────────────────────────────────────────────────────

/// Open the item panel on the trailing edge, over the menu manager.
///
/// The same shape as the table detail (§5B): 460 wide, full height, sliding
/// in from the trailing edge so it mirrors in Arabic, and clamped to the
/// screen below 460 because 460 does not fit a 424 phone frame. `CafeSurface`
/// is re-applied because a route built by `showGeneralDialog` sits outside
/// the manager's `Theme` subtree.
Future<void> showCafeItemPanel(
  BuildContext context, {
  required CafeMenuList list,
  required CafeMenuItem item,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: CafePalette.warm.dark.withValues(alpha: 0.4),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (dialogContext, animation, secondary) {
      final width = MediaQuery.sizeOf(dialogContext).width;
      return CafeSurface(
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: SizedBox(
            width: width < _panelWidth ? width : _panelWidth,
            height: double.infinity,
            child: Material(
              color: CafePalette.warm.page,
              child: CafeItemPanel(list: list, item: item),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondary, child) {
      final rtl = Directionality.of(context) == TextDirection.rtl;
      return SlideTransition(
        position: Tween<Offset>(
          begin: Offset(rtl ? -1 : 1, 0),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
        ),
        child: child,
      );
    },
  );
}

/// The item panel (spec §5F, #menu-item).
class CafeItemPanel extends ConsumerStatefulWidget {
  const CafeItemPanel({super.key, required this.list, required this.item});

  /// The list the row was tapped on: its store, its four group names, and
  /// whether the café columns are there.
  final CafeMenuList list;

  /// The row as the manager had it. The panel re-reads the item, and uses
  /// this only to draw a head before the read lands.
  final CafeMenuItem item;

  @override
  ConsumerState<CafeItemPanel> createState() => _CafeItemPanelState();
}

class _CafeItemPanelState extends ConsumerState<CafeItemPanel> {
  final TextEditingController _price = TextEditingController();
  final TextEditingController _stock = TextEditingController();
  final TextEditingController _description = TextEditingController();

  /// One name and one price field per kind, for the add row.
  final Map<CafeOptionKind, TextEditingController> _optionName =
      <CafeOptionKind, TextEditingController>{
    for (final kind in CafeOptionKind.values) kind: TextEditingController(),
  };
  final Map<CafeOptionKind, TextEditingController> _optionPrice =
      <CafeOptionKind, TextEditingController>{
    for (final kind in CafeOptionKind.values) kind: TextEditingController(),
  };

  /// The slot the form currently names, 0..3, or null for "no group".
  int? _group;

  /// Whether the fields still need seeding from the row. Set again after a
  /// save, so the panel then shows what the database returned rather than
  /// what was typed.
  bool _pendingSeed = true;

  /// True once a row has seeded the fields at least once.
  bool _seeded = false;

  bool _savingFields = false;

  /// Option ids with a write in flight, plus the kinds adding a row.
  final Set<String> _busyOptions = <String>{};
  final Set<CafeOptionKind> _adding = <CafeOptionKind>{};

  @override
  void initState() {
    super.initState();
    // The row the manager already has, so the head and the two figures are
    // right on the first frame; the read that follows replaces them with the
    // database's own answer.
    _price.text = _priceText(widget.item.price);
    _stock.text = latinInt(widget.item.stock);
    _group = widget.list.groupOf(widget.item);
    // Save's reason line reads the three fields, and it is drawn by THIS
    // widget, so a keystroke inside a child has to rebuild this one.
    _price.addListener(_fieldChanged);
    _stock.addListener(_fieldChanged);
    _description.addListener(_fieldChanged);
  }

  void _fieldChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _price.removeListener(_fieldChanged);
    _stock.removeListener(_fieldChanged);
    _description.removeListener(_fieldChanged);
    _price.dispose();
    _stock.dispose();
    _description.dispose();
    for (final controller in _optionName.values) {
      controller.dispose();
    }
    for (final controller in _optionPrice.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _seed(CafeItemDetail detail) {
    _seeded = true;
    _price.text = _priceText(detail.item.price);
    _stock.text = latinInt(detail.item.stock);
    _description.text = detail.guestDescription;
    _group = widget.list.groupOf(detail.item);
  }

  /// Seed after the frame, never during it: writing a controller runs its
  /// listeners, and a `setState` from inside `build` is an error.
  void _seedAfterFrame(({String storeId, String productId}) key) {
    _pendingSeed = false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final fresh = ref.read(cafeItemProvider(key)).valueOrNull;
      // Deliberately NOT re-armed on a null: an option write also invalidates
      // this provider, and re-arming would let the loading frame it causes
      // seed the fields again and throw away a price the owner is still
      // typing. A seed is asked for exactly twice — on open, and after a
      // field save — and both set `_pendingSeed` themselves.
      if (fresh == null) return;
      setState(() => _seed(fresh));
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final key = (storeId: widget.list.storeId, productId: widget.item.id);
    final async = ref.watch(cafeItemProvider(key));

    final detail = async.valueOrNull;
    if (detail != null && _pendingSeed) _seedAfterFrame(key);

    // The three text fields sit in a full-height panel, so the keyboard would
    // cover them on a phone. The scroll view is padded by the inset instead.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _Header(
          item: detail?.item ?? widget.item,
          groupName: _groupNameOf(detail?.item ?? widget.item),
          onClose: () => Navigator.of(context).maybePop(),
        ),
        Expanded(
          child: async.when(
            loading: () => Center(
              child: CircularProgressIndicator(color: palette.accent),
            ),
            error: (error, stack) => _PanelMessage(
              title: l10n.posMenuLoadFailed,
              onRetry: () => ref.invalidate(cafeItemProvider(key)),
            ),
            data: (loaded) => ListView(
              padding: EdgeInsetsDirectional.fromSTEB(
                AgoraTokens.s18,
                AgoraTokens.s18,
                AgoraTokens.s18,
                AgoraTokens.s26 + keyboard,
              ),
              children: <Widget>[
                _StateLine(item: loaded.item, known: loaded.cafeColumnsKnown),
                const SizedBox(height: AgoraTokens.s18),
                _PriceField(controller: _price),
                const SizedBox(height: AgoraTokens.s18),
                _StockRow(
                  controller: _stock,
                  onStep: _step,
                  item: loaded.item,
                ),
                const SizedBox(height: AgoraTokens.s18),
                _GroupRow(
                  list: widget.list,
                  selected: _group,
                  onSelect: (slot) => setState(() => _group = slot),
                ),
                const SizedBox(height: AgoraTokens.s18),
                _DescriptionField(controller: _description),
                const SizedBox(height: AgoraTokens.s26),
                _OptionsSection(
                  detail: loaded,
                  nameControllers: _optionName,
                  priceControllers: _optionPrice,
                  busy: _busyOptions,
                  adding: _adding,
                  onAdd: (kind) => _addOption(loaded, kind),
                  onMakeDefault: (option) => _makeDefault(loaded, option),
                  onDelete: (option) => _deleteOption(loaded, option),
                ),
              ],
            ),
          ),
        ),
        if (detail != null)
          _Footer(
            busy: _savingFields,
            problem: _saveProblem(l10n, detail),
            onSave: () => _saveFields(detail),
          ),
      ],
    );
  }

  String? _groupNameOf(CafeMenuItem item) {
    final slot = _seeded ? _group : widget.list.groupOf(item);
    if (slot == null || slot < 0 || slot >= widget.list.groupNames.length) {
      return null;
    }
    final name = (widget.list.groupNames[slot] ?? '').trim();
    return name.isEmpty ? null : name;
  }

  // ── The field write ───────────────────────────────────────────────────────

  /// Why Save is disabled, or null when it is not.
  String? _saveProblem(AppLocalizations l10n, CafeItemDetail detail) {
    final price = _parseDecimal(_price.text);
    if (price == null || price <= 0) return l10n.productPriceRequired;
    final stock = _parseCount(_stock.text);
    if (stock == null) return l10n.productStockRequired;
    if (!_isDirty(detail)) return l10n.cafeItemNoChanges;
    return null;
  }

  bool _isDirty(CafeItemDetail detail) {
    // Until the row itself has seeded the fields, they still hold the values
    // the manager row carried in. Saving then would write back a figure this
    // panel never read — a stale price, if another till moved it meanwhile.
    if (!_seeded) return false;
    final price = _parseDecimal(_price.text) ?? -1;
    final stock = _parseCount(_stock.text) ?? -1;
    return (price - detail.item.price).abs() >= 0.005 ||
        stock != detail.item.stock ||
        _description.text.trim() != detail.guestDescription ||
        _group != widget.list.groupOf(detail.item);
  }

  Future<void> _saveFields(CafeItemDetail detail) async {
    if (_savingFields) return;
    final l10n = AppLocalizations.of(context)!;
    final price = _parseDecimal(_price.text);
    final stock = _parseCount(_stock.text);
    if (price == null || price <= 0 || stock == null) return;

    final slot = _group;
    final groupName = slot == null ||
            slot < 0 ||
            slot >= widget.list.groupNames.length
        ? null
        : (widget.list.groupNames[slot] ?? '').trim();

    // Stock travels only when the owner changed it (2026-11-30): once orders
    // decrement stock on the server, re-sending the figure the panel opened
    // with would undo what the till sold meanwhile. Availability rides on a
    // stock change only, so an untouched stock never sends it either.
    final stockEdited = stock != detail.item.stock;

    setState(() => _savingFields = true);
    try {
      await ref.read(cafeItemReadsProvider).saveFields(
            productId: detail.item.id,
            price: price,
            stock: stockEdited ? stock : null,
            guestDescription: _description.text.trim(),
            groupIndex: slot,
            groupName: groupName,
            availability:
                stockEdited ? _availabilityFor(detail.item, stock) : null,
          );
      if (!mounted) return;
      // Re-seed from the row the server returned, not from the form.
      setState(() => _pendingSeed = true);
      ref.invalidate(cafeItemProvider(
        (storeId: widget.list.storeId, productId: detail.item.id),
      ));
      // The manager's list shows price, group and the On/Off state.
      ref.invalidate(cafeMenuProvider(widget.list.storeId));
      cafeSay(context, ref, l10n.cafeItemSaved);
    } catch (error) {
      if (!mounted) return;
      cafeSay(context, ref, _writeFailure(l10n, error), bad: true);
    } finally {
      if (mounted) setState(() => _savingFields = false);
    }
  }

  /// Availability travels with the stock only where the stock crosses zero
  /// (§6: "Sold out stock = 0 — the same state as Off, not a second flag").
  ///
  /// Returns null everywhere else, and a null is never sent, so an item that
  /// is off for a reason of its own stays off while its price is edited.
  bool? _availabilityFor(CafeMenuItem item, int stock) {
    if (stock <= 0 && item.isAvailable) return false;
    if (stock > 0 && !item.isAvailable && !item.hasStock) return true;
    return null;
  }

  void _step(int delta) {
    final current = _parseCount(_stock.text) ?? 0;
    final next = current + delta;
    setState(() => _stock.text = latinInt(next < 0 ? 0 : next));
  }

  // ── The option writes ─────────────────────────────────────────────────────

  Future<void> _addOption(CafeItemDetail detail, CafeOptionKind kind) async {
    if (_adding.contains(kind)) return;
    final l10n = AppLocalizations.of(context)!;
    final name = (_optionName[kind]?.text ?? '').trim();
    if (name.isEmpty || name.length > _optionNameMax) return;
    // The same three CHECK constraints the column carries, enforced here so
    // they never fire: an empty field is a price on top of nothing.
    final priceText = (_optionPrice[kind]?.text ?? '').trim();
    final price = priceText.isEmpty ? 0.0 : _parseDecimal(priceText);
    if (price == null || price < 0 || price > _optionPriceMax) return;

    setState(() => _adding.add(kind));
    try {
      await ref.read(cafeItemReadsProvider).addOption(
            productId: detail.item.id,
            storeId: widget.list.storeId,
            kind: kind,
            name: name,
            priceOnTop: price,
          );
      if (!mounted) return;
      _optionName[kind]?.clear();
      _optionPrice[kind]?.clear();
      _reloadOptions(detail);
      cafeSay(context, ref, l10n.cafeItemSaved);
    } catch (error) {
      if (!mounted) return;
      cafeSay(context, ref, _writeFailure(l10n, error), bad: true);
    } finally {
      if (mounted) setState(() => _adding.remove(kind));
    }
  }

  Future<void> _makeDefault(
    CafeItemDetail detail,
    CafeItemOption option,
  ) async {
    if (_busyOptions.contains(option.id)) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _busyOptions.add(option.id));
    try {
      await ref.read(cafeItemReadsProvider).setDefaultOption(option.id);
      if (!mounted) return;
      _reloadOptions(detail);
    } catch (error) {
      if (!mounted) return;
      cafeSay(context, ref, _writeFailure(l10n, error), bad: true);
    } finally {
      if (mounted) setState(() => _busyOptions.remove(option.id));
    }
  }

  Future<void> _deleteOption(
    CafeItemDetail detail,
    CafeItemOption option,
  ) async {
    if (_busyOptions.contains(option.id)) return;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await _confirmDelete(context, ref, option.name);
    if (confirmed != true || !mounted) return;

    setState(() => _busyOptions.add(option.id));
    try {
      await ref.read(cafeItemReadsProvider).deleteOption(option.id);
      if (!mounted) return;
      // Deleting the default promotes the next; the re-read shows which.
      _reloadOptions(detail);
    } catch (error) {
      if (!mounted) return;
      cafeSay(context, ref, _writeFailure(l10n, error), bad: true);
    } finally {
      if (mounted) setState(() => _busyOptions.remove(option.id));
    }
  }

  /// Re-read the item after an option write, keeping the typed fields.
  ///
  /// The fields are deliberately NOT re-seeded: an option write did not
  /// change the price, the stock or the description, and re-seeding would
  /// throw away an edit in progress.
  void _reloadOptions(CafeItemDetail detail) {
    ref.invalidate(cafeItemProvider(
      (storeId: widget.list.storeId, productId: detail.item.id),
    ));
  }
}

/// Why a write did not land, in words.
String _writeFailure(AppLocalizations l10n, Object error) {
  if (error is CafeMenuWriteRefused) {
    switch (error.code) {
      case 'stock_zero':
        return l10n.cafeMenuNeedsStock;
      case 'duplicate':
        return l10n.cafeItemOptionExists;
    }
  }
  return l10n.cafeMenuChangeFailed;
}

/// One confirmation before a row disappears.
Future<bool?> _confirmDelete(
  BuildContext context,
  WidgetRef ref,
  String name,
) {
  final palette = CafePalette.of(context);
  final l10n = AppLocalizations.of(context)!;

  return showDialog<bool>(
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
        l10n.delete,
        style:
            ref.localizedStyle(AgoraTokens.title17).copyWith(color: palette.ink),
      ),
      content: Text(
        name,
        style: cafeProse(ref, CafeType.body)
            .copyWith(color: palette.inkMuted),
      ),
      actions: <Widget>[
        CafeButton(
          label: l10n.cancel,
          compact: true,
          onPressed: () => Navigator.of(dialogContext).pop(false),
        ),
        CafeButton(
          label: l10n.delete,
          tone: CafeButtonTone.alarm,
          compact: true,
          onPressed: () => Navigator.of(dialogContext).pop(true),
        ),
      ],
    ),
  );
}

// ── Parsing ─────────────────────────────────────────────────────────────────

/// A typed figure, in either script's digits.
///
/// Arabic keyboards give Arabic-Indic digits and the Arabic decimal
/// separator; `latinDigits` folds the first and the replace folds the second,
/// so a price typed in Arabic parses.
double? _parseDecimal(String text) {
  final normalised = latinDigits(text.trim())
      .replaceAll(String.fromCharCode(0x066B), '.')
      .replaceAll(',', '.');
  if (normalised.isEmpty) return null;
  return double.tryParse(normalised);
}

int? _parseCount(String text) {
  final value = _parseDecimal(text);
  if (value == null || value < 0 || value != value.roundToDouble()) return null;
  return value.round();
}

/// A price in the field, without a trailing `.0` on a whole pound.
String _priceText(double value) =>
    value == value.roundToDouble() ? latinInt(value.round()) : '$value';

// ── The head ────────────────────────────────────────────────────────────────

class _Header extends ConsumerWidget {
  const _Header({
    required this.item,
    required this.groupName,
    required this.onClose,
  });

  final CafeMenuItem item;
  final String? groupName;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Container(
      color: palette.dark,
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.s18,
        AgoraTokens.s18,
        AgoraTokens.s10,
        AgoraTokens.s18,
      ),
      child: SafeArea(
        bottom: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            SizedBox(
              width: 48,
              height: 48,
              child: AdaptiveRemoteImage(
                imageUrl: item.photoUrl ?? '',
                borderRadius: BorderRadius.circular(AgoraTokens.r12),
                placeholderIcon: Icons.restaurant_menu_outlined,
                errorIcon: Icons.broken_image_outlined,
                backgroundColor: palette.hairline(0.18),
              ),
            ),
            const SizedBox(width: AgoraTokens.s14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    l10n.cafeItemPanelEyebrow,
                    style: cafeProse(ref, CafeType.eyebrow)
                        .copyWith(color: palette.card.withValues(alpha: 0.7)),
                  ),
                  Text(
                    item.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.title20)
                        .copyWith(color: palette.card),
                  ),
                  if ((groupName ?? '').isNotEmpty)
                    Text(
                      groupName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: cafeProse(ref, CafeType.label)
                          .copyWith(
                            color: palette.card.withValues(alpha: 0.75),
                          ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AgoraTokens.s10),
            CafeHitArea(
              semanticLabel: l10n.close,
              onTap: onClose,
              child: Icon(
                Icons.close_rounded,
                size: AgoraTokens.icon20,
                color: palette.card,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What the item's state is right now — a READOUT, never a switch.
///
/// The switch is the manager row's On/Off (§5F: one flag, one control). This
/// line only says where the item stands, and names stock as the reason when
/// stock is the reason.
class _StateLine extends ConsumerWidget {
  const _StateLine({required this.item, required this.known});

  final CafeMenuItem item;

  /// Whether `off_since` / `off_reason` exist to be printed at all.
  final bool known;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final soldOut = !item.hasStock;
    final on = item.isOn;

    final words = <String>[
      on ? l10n.cafeMenuOn : l10n.cafeMenuOff,
      if (soldOut) l10n.productStockSoldOut,
    ];

    final since = item.offSince;
    final reason = (item.offReason ?? '').trim();
    final detail = !on && known && since != null
        ? (reason.isEmpty
            ? l10n.cafeMenuOffSince(cafeClockTime(context, since))
            : l10n.cafeMenuOffSinceReason(
                cafeClockTime(context, since),
                reason,
              ))
        : null;

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
      decoration: BoxDecoration(
        color: on ? palette.card : palette.fill,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
        border: Border.all(
          color: palette.hairline(0.14),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            on
                ? Icons.check_circle_outline
                : Icons.remove_shopping_cart_outlined,
            size: AgoraTokens.icon19,
            color: on ? palette.availableInk : palette.accentDeep,
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  words.join(' · '),
                  style: ref.localizedStyle(AgoraTokens.title15).copyWith(
                        color: on ? palette.ink : palette.accentDeep,
                      ),
                ),
                if (detail != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: cafeProse(ref, CafeType.label)
                        .copyWith(color: palette.inkMuted),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Price, stock, group, description ────────────────────────────────────────

/// A field label, in one place so all four read the same.
class _FieldLabel extends ConsumerWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    return Text(
      text,
      style: cafeProse(ref, CafeType.eyebrow)
          .copyWith(color: palette.inkDim),
    );
  }
}

/// A line under a field that says what the field does.
class _Note extends ConsumerWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    return Text(
      text,
      style: cafeProse(ref, CafeType.label)
          .copyWith(color: palette.inkMuted),
    );
  }
}

/// The café's one text field shape.
class _CafeField extends ConsumerWidget {
  const _CafeField({
    required this.controller,
    this.hint,
    this.maxLength,
    this.maxLines = 1,
    this.numeric = false,
    this.onChanged,
    this.textAlign,
  });

  final TextEditingController controller;
  final String? hint;
  final int? maxLength;
  final int maxLines;
  final bool numeric;
  final ValueChanged<String>? onChanged;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    // A figure is a figure in both languages: Western digits, left to right
    // (the suite's rule, §I).
    final style = numeric
        ? AgoraTokens.numerals(AgoraTokens.numeral17)
            .copyWith(color: palette.ink)
        : cafeProse(ref, CafeType.body).copyWith(color: palette.ink);

    return TextField(
      controller: controller,
      style: style,
      maxLines: maxLines,
      maxLength: maxLength,
      textAlign: textAlign ?? TextAlign.start,
      textDirection: numeric ? TextDirection.ltr : null,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      inputFormatters: numeric
          ? <TextInputFormatter>[
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,٠-٩٫]')),
            ]
          : null,
      onChanged: onChanged,
      decoration: InputDecoration(
        isDense: true,
        counterText: '',
        hintText: hint,
        hintStyle: cafeProse(ref, CafeType.body)
            .copyWith(color: palette.inkDim),
        contentPadding: const EdgeInsetsDirectional.symmetric(
          horizontal: AgoraTokens.s14,
          vertical: AgoraTokens.s10,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CafeMetrics.radiusControl),
          borderSide: BorderSide(color: palette.hairline(0.16)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(CafeMetrics.radiusControl),
          borderSide: BorderSide(color: palette.accent),
        ),
      ),
    );
  }
}

/// The item's own price. A definition, not a charge: what a guest pays is
/// priced on the server at send.
class _PriceField extends ConsumerWidget {
  const _PriceField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _FieldLabel(l10n.price),
        const SizedBox(height: 6),
        SizedBox(
          width: 160,
          child: _CafeField(controller: controller, numeric: true),
        ),
      ],
    );
  }
}

/// The stock stepper (§5F), and the one line that says what a zero means.
///
/// The figure is also typeable: a stepper alone turns "we have 40 left" into
/// forty taps, and §9's requirement is about the two buttons' hit area, which
/// [_StepButton] keeps.
class _StockRow extends ConsumerWidget {
  const _StockRow({
    required this.controller,
    required this.onStep,
    required this.item,
  });

  final TextEditingController controller;
  final void Function(int delta) onStep;
  final CafeMenuItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final current = _parseCount(controller.text);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _FieldLabel(l10n.productStockLabel),
        const SizedBox(height: 6),
        Row(
          children: <Widget>[
            _StepButton(
              icon: Icons.remove_rounded,
              semanticLabel: l10n.cafeItemStockDown,
              onTap: (current ?? 0) > 0 ? () => onStep(-1) : null,
            ),
            const SizedBox(width: AgoraTokens.s10),
            SizedBox(
              width: 88,
              child: _CafeField(
                controller: controller,
                numeric: true,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(width: AgoraTokens.s10),
            _StepButton(
              icon: Icons.add_rounded,
              semanticLabel: l10n.cafeItemStockUp,
              onTap: () => onStep(1),
            ),
          ],
        ),
        const SizedBox(height: 6),
        // Said plainly, because this stepper is the sold-out switch (§6).
        _Note(
          !item.isOn && !item.hasStock
              ? l10n.cafeItemBackOnWithStock
              : l10n.cafeItemStockIsTheSwitch,
        ),
      ],
    );
  }
}

/// 32 × 32 as drawn, 44 to a finger (§9).
class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = CafePalette.of(context);
    final enabled = onTap != null;

    return CafeHitArea(
      semanticLabel: semanticLabel,
      onTap: onTap,
      // The visual box stays 32; CafeHitArea supplies the 44 around it.
      child: Container(
        width: _stepperBox,
        height: _stepperBox,
        decoration: BoxDecoration(
          color: palette.card,
          shape: BoxShape.circle,
          border: Border.all(
            color: palette.hairline(enabled ? 0.18 : 0.10),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        child: Icon(
          icon,
          size: AgoraTokens.icon19,
          color: enabled
              ? palette.inkSecondary
              : palette.inkDim.withValues(alpha: 0.45),
        ),
      ),
    );
  }
}

/// The four group slots — and no way to make a fifth (§6, §12.5).
///
/// Only a NAMED slot gets a chip: a group with no name is not a group an
/// owner can put anything into, and the names themselves live on the store
/// form, which is merchant's.
class _GroupRow extends ConsumerWidget {
  const _GroupRow({
    required this.list,
    required this.selected,
    required this.onSelect,
  });

  final CafeMenuList list;
  final int? selected;
  final void Function(int? slot) onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    final chips = <Widget>[
      for (var slot = 0; slot < list.groupNames.length; slot++)
        if ((list.groupNames[slot] ?? '').trim().isNotEmpty)
          CafeZoneChip(
            label: list.groupNames[slot]!.trim(),
            selected: selected == slot,
            onTap: () => onSelect(slot),
          ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _FieldLabel(l10n.cafeItemGroup),
        if (chips.isEmpty)
          // Nothing to choose from, and no chip this screen could invent: the
          // names are the store form's.
          _Note(l10n.cafeItemGroupsOnStoreForm)
        else ...<Widget>[
          const SizedBox(height: 6),
          Wrap(
            spacing: AgoraTokens.s10,
            runSpacing: AgoraTokens.s10,
            children: chips,
          ),
          const SizedBox(height: 4),
          // Four slots, and no fifth (§6). At four the row says so in the
          // words §8 fixes; below four it says where the names come from.
          _Note(
            list.namedGroups >= cafeMenuGroupSlots
                ? l10n.cafeMenuGroupsFull
                : l10n.cafeItemGroupsOnStoreForm,
          ),
        ],
      ],
    );
  }
}

/// The line the QR menu prints under the item's name.
class _DescriptionField extends ConsumerWidget {
  const _DescriptionField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _FieldLabel(l10n.cafeItemGuestDescription),
        const SizedBox(height: 6),
        _CafeField(
          controller: controller,
          hint: l10n.enterDescription,
          maxLength: _guestDescriptionMax,
          maxLines: 3,
        ),
      ],
    );
  }
}

// ── Options ─────────────────────────────────────────────────────────────────

/// Three kinds, each with exactly one default (§5F, §6, §12.5).
class _OptionsSection extends ConsumerWidget {
  const _OptionsSection({
    required this.detail,
    required this.nameControllers,
    required this.priceControllers,
    required this.busy,
    required this.adding,
    required this.onAdd,
    required this.onMakeDefault,
    required this.onDelete,
  });

  final CafeItemDetail detail;
  final Map<CafeOptionKind, TextEditingController> nameControllers;
  final Map<CafeOptionKind, TextEditingController> priceControllers;
  final Set<String> busy;
  final Set<CafeOptionKind> adding;
  final void Function(CafeOptionKind kind) onAdd;
  final void Function(CafeItemOption option) onMakeDefault;
  final void Function(CafeItemOption option) onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    if (!detail.optionsAvailable) {
      // One short line, and no editor: there is no table to write to, and an
      // option drawn here would be an option nobody could keep.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _FieldLabel(l10n.cafeItemOptionsTitle),
          const SizedBox(height: 6),
          Text(
            l10n.cafeItemOptionsNotOn,
            style: cafeProse(ref, CafeType.body)
                .copyWith(color: palette.inkMuted),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _FieldLabel(l10n.cafeItemOptionsTitle),
        for (final kind in CafeOptionKind.values) ...<Widget>[
          const SizedBox(height: AgoraTokens.s14),
          _KindBlock(
            kind: kind,
            options: detail.optionsOf(kind),
            nameController: nameControllers[kind]!,
            priceController: priceControllers[kind]!,
            busy: busy,
            adding: adding.contains(kind),
            onAdd: () => onAdd(kind),
            onMakeDefault: onMakeDefault,
            onDelete: onDelete,
          ),
        ],
      ],
    );
  }
}

class _KindBlock extends ConsumerStatefulWidget {
  const _KindBlock({
    required this.kind,
    required this.options,
    required this.nameController,
    required this.priceController,
    required this.busy,
    required this.adding,
    required this.onAdd,
    required this.onMakeDefault,
    required this.onDelete,
  });

  final CafeOptionKind kind;
  final List<CafeItemOption> options;
  final TextEditingController nameController;
  final TextEditingController priceController;
  final Set<String> busy;
  final bool adding;
  final VoidCallback onAdd;
  final void Function(CafeItemOption option) onMakeDefault;
  final void Function(CafeItemOption option) onDelete;

  @override
  ConsumerState<_KindBlock> createState() => _KindBlockState();
}

class _KindBlockState extends ConsumerState<_KindBlock> {
  @override
  Widget build(BuildContext context) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final name = widget.nameController.text.trim();
    final nameOk = name.isNotEmpty && name.length <= _optionNameMax;
    // An empty price field means "no price on top", which is the commonest
    // option there is. Anything typed has to parse and sit inside the
    // column's CHECK range.
    final priceText = widget.priceController.text.trim();
    final price = priceText.isEmpty ? 0.0 : _parseDecimal(priceText);
    final priceOk = price != null && price >= 0 && price <= _optionPriceMax;
    final canAdd = !widget.adding && nameOk && priceOk;
    // A disabled café action says why, and says the RIGHT why.
    final String? addProblem = widget.adding || canAdd
        ? null
        : (nameOk ? l10n.productPriceRequired : l10n.cafeItemOptionNeedsName);

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
        border: Border.all(
          color: palette.hairline(0.14),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            cafeOptionKindWord(l10n, widget.kind),
            style: ref
                .localizedStyle(AgoraTokens.title15)
                .copyWith(color: palette.ink),
          ),
          for (final option in widget.options) ...<Widget>[
            const SizedBox(height: 6),
            _OptionRow(
              option: option,
              busy: widget.busy.contains(option.id),
              onMakeDefault: () => widget.onMakeDefault(option),
              onDelete: () => widget.onDelete(option),
            ),
          ],
          const SizedBox(height: AgoraTokens.s10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: _CafeField(
                  controller: widget.nameController,
                  hint: l10n.cafeItemOptionNameHint,
                  maxLength: _optionNameMax,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              SizedBox(
                width: 84,
                child: _CafeField(
                  controller: widget.priceController,
                  numeric: true,
                  textAlign: TextAlign.center,
                  hint: '0',
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.cafeItemPriceOnTop,
            style: cafeProse(ref, CafeType.label)
                .copyWith(color: palette.inkMuted),
          ),
          const SizedBox(height: AgoraTokens.s10),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: CafeButton(
              label: l10n.cafeItemAddOption,
              icon: Icons.add_rounded,
              compact: true,
              tone: CafeButtonTone.quiet,
              onPressed: canAdd ? widget.onAdd : null,
              disabledReason: addProblem,
            ),
          ),
        ],
      ),
    );
  }
}

/// One option: its default marker, its name, its "+n", and delete.
class _OptionRow extends ConsumerWidget {
  const _OptionRow({
    required this.option,
    required this.busy,
    required this.onMakeDefault,
    required this.onDelete,
  });

  final CafeItemOption option;
  final bool busy;
  final VoidCallback onMakeDefault;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    // The current default is drawn selected and does not answer a tap: the
    // server's rule is that the only default cannot be un-set, so a control
    // that looked like it could would be lying. Moving it is a tap on
    // another row.
    final marker = CafeHitArea(
      semanticLabel:
          option.isDefault ? l10n.cafeItemDefault : l10n.cafeItemMakeDefault,
      onTap: option.isDefault || busy ? null : onMakeDefault,
      child: Icon(
        option.isDefault
            ? Icons.radio_button_checked
            : Icons.radio_button_off,
        size: AgoraTokens.icon20,
        color: option.isDefault ? palette.accentDeep : palette.inkDim,
      ),
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        if (option.isDefault)
          Tooltip(message: l10n.cafeItemOnlyDefault, child: marker)
        else
          marker,
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                option.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: cafeProse(ref, CafeType.body)
                    .copyWith(color: palette.ink),
              ),
              if (option.isDefault)
                Text(
                  l10n.cafeItemDefault,
                  style: cafeProse(ref, CafeType.eyebrow)
                      .copyWith(color: palette.inkDim),
                ),
            ],
          ),
        ),
        const SizedBox(width: AgoraTokens.s10),
        if (option.priceOnTop > 0)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                '+',
                style: AgoraTokens.numerals(AgoraTokens.numeral17)
                    .copyWith(color: palette.priceInk),
              ),
              MoneyText(
                amount: option.priceOnTop,
                numeralStyle: AgoraTokens.numeral17,
                currencyStyle: CafeType.label,
                color: palette.priceInk,
              ),
            ],
          ),
        const SizedBox(width: 6),
        CafeHitArea(
          semanticLabel: l10n.delete,
          onTap: busy ? null : onDelete,
          child: Icon(
            Icons.delete_outline_rounded,
            size: AgoraTokens.icon19,
            color: busy ? palette.inkDim : palette.inkSecondary,
          ),
        ),
      ],
    );
  }
}

// ── The foot ────────────────────────────────────────────────────────────────

/// One Save, for the four fields only.
///
/// The options above save themselves a row at a time, because each of them is
/// a row in another table with its own server rules; staging them would mean
/// this screen deciding which default wins, which is the trigger's job.
class _Footer extends ConsumerWidget {
  const _Footer({
    required this.busy,
    required this.problem,
    required this.onSave,
  });

  final bool busy;

  /// Null when Save is live; otherwise the reason it is not.
  final String? problem;

  final VoidCallback onSave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s18),
      decoration: BoxDecoration(
        color: palette.card,
        border: BorderDirectional(
          top: BorderSide(
            color: palette.hairline(0.12),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: CafeButton(
          label: l10n.save,
          tone: CafeButtonTone.primary,
          expand: true,
          onPressed: problem == null && !busy ? onSave : null,
          disabledReason: problem,
        ),
      ),
    );
  }
}

/// The panel could not be read.
class _PanelMessage extends ConsumerWidget {
  const _PanelMessage({required this.title, this.onRetry});

  final String title;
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
