// CAFÉ · GUEST SIDE OF THE QR — the one kit behind #guest-menu,
// #guest-confirm and #guest-status (spec §5G, phase 3 of
// `docs/engineering/CAFE_BUILD_PLAN.md`).
//
// ⚠️ THE THEME HERE IS A STAND-IN, AND IT IS DELIBERATELY THE ONLY ONE.
// Spec §3 says the three guest surfaces "take the merchant's storefront theme"
// — Warm / Espresso / Matcha / Slate. **That mechanism does not exist**:
// `stores` has no theme column and the app has no merchant palette (build
// plan, "Still open" 1). So v1 draws them on the warm café palette, and
// [CafeGuestSurface] is the single place that decides it. When merchant themes
// arrive, one `palette:` argument in this file changes and all three screens
// follow; no guest screen calls `cafeTheme` itself.
//
// WHY THE SCHEME IS PATCHED ON TOP OF `cafeTheme`. The guest screens name
// [cafeGuestPalette] directly and read no `colorScheme` at all any more, so
// the patched slots are not for them: they are for the widgets a screen
// CANNOT recolour by hand — Material's own text fields, dialogs, progress
// indicators, snackbars and app bar, every one of which resolves its ink out
// of the ambient `ColorScheme`. `cafeTheme` builds a nine-argument scheme, and
// the optional slots fall back: `onSurfaceVariant` resolves to `onSurface`,
// which would put a field's helper text at full-strength ink. [CafeGuestSurface]
// therefore fills `onSurfaceVariant`, `outline`, `errorContainer` and
// `onErrorContainer` before handing the theme down.
//
// WHAT A GUEST MAY BE TOLD (spec §2, §11, and the CTO's 2026-09-20 rulings):
//   * The table number is the FIRST thing on every guest surface, because
//     ordering onto the wrong table is the one mistake this flow can make.
//   * Payment is cash at the counter. There is no payment sheet, no tip field
//     and no card state anywhere in this suite.
//   * Times are counts of things that HAPPENED ("placed 13:41"). No countdown,
//     no ETA, no "usually five to seven minutes" — that line is cut.
//   * No rank, score, tier chip, movement arrow or opening-hours judgement.
//
// DATA THAT IS NOT THERE YET. `product_options` and `cafe_rounds` are not
// applied. Both reads below degrade to "nothing to show" rather than to an
// invented option, price or round number: pre-migration the guest sees exactly
// what they see today, which is the proof that this phase invents nothing.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../Widgets/cafe_palette.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../ui/checkout/checkout_data.dart' show latinInt;
import '../../ui/checkout/widgets/money_text.dart';
import '../pos/pos_table_number.dart';
// One symbol only, and deliberately narrow: the guest surfaces do not build
// from the staff parts, but §I's Arabic type rule is one rule for the whole
// suite and a second copy of it here is how the two drift.
import 'cafe_floor_parts.dart' show cafeFigured;
import 'cafe_reads.dart'
    show
        cafeIsMissingColumn,
        cafeIsMissingRelation,
        cafeOptionPricesChargedProvider;

// ── The surface ─────────────────────────────────────────────────────────────

/// The palette the three guest surfaces draw on, and the second half of the
/// stand-in described in the file header.
///
/// A screen's own `build` runs ABOVE [CafeGuestSurface] — it is the thing that
/// returns it — so `CafePalette.of(context)` there would assert. The guest
/// screens therefore name this constant directly and let the surface below
/// them carry the same palette to Material's own widgets (dialogs, fields,
/// snackbars). Both live in this file, so a merchant theme still changes one
/// place.
const CafePalette cafeGuestPalette = CafePalette.warm;

/// The café theme every guest surface is drawn on, and the **one** place the
/// merchant's storefront theme will be read from when it exists.
///
/// See the file header: `palette` is hard-wired to [CafePalette.warm] for v1
/// because no store carries a theme. A caller never passes a palette, so there
/// is no second decision to find later.
class CafeGuestSurface extends StatelessWidget {
  const CafeGuestSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    const palette = CafePalette.warm;
    final base = cafeTheme(Theme.of(context), palette: palette);

    return Theme(
      data: base.copyWith(
        colorScheme: base.colorScheme.copyWith(
          // For Material's own widgets, not for the screens — see the file
          // header. Without them `onSurfaceVariant` resolves to `onSurface`
          // and a field's helper text goes full-strength ink.
          onSurfaceVariant: palette.inkMuted,
          outline: palette.hairline(0.16),
          errorContainer: palette.alarm,
          onErrorContainer: palette.onAlarm,
        ),
      ),
      child: Builder(builder: (context) => child),
    );
  }
}

/// A card on the café page ground: `c-card`, the spec's card radius, one
/// hairline. The guest equivalent of the staff surfaces' panels.
class CafeGuestPanel extends StatelessWidget {
  const CafeGuestPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsetsDirectional.all(AgoraTokens.s14),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = CafePalette.of(context);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
        border: Border.all(color: palette.hairline(0.13)),
      ),
      child: child,
    );
  }
}

/// **The first thing a guest sees**: which table this order is going onto.
///
/// The number comes from [posTableLabel] — a lookup through `public_tables`,
/// never string surgery on the `tables.id` uuid (Known issue 23). While it is
/// unresolved this prints the neutral "Table" rather than inventing a number,
/// and the confirm surface below is where a guest can still stop.
class CafeGuestTableBanner extends ConsumerWidget {
  const CafeGuestTableBanner({
    super.key,
    required this.tableId,
    this.storeName = '',
    this.numberHint,
    this.trailing,
  });

  final String tableId;
  final String storeName;

  /// The `table_number` when the caller already has the row in hand — the
  /// confirm landing does, and re-resolving it through `public_tables` would
  /// print the neutral "Table" for a beat on the one screen whose whole job is
  /// "confirm this is table 4". [posTableLabel] takes it as its `linkHint`.
  final String? numberHint;

  final Widget? trailing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final label = posTableLabel(ref, l10n, tableId, linkHint: numberHint);
    final name = storeName.trim();

    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.all(AgoraTokens.s18),
      decoration: BoxDecoration(
        color: palette.dark,
        borderRadius: BorderRadius.circular(CafeMetrics.radiusCard),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  ref.eyebrow(l10n.cafeGuestOrderingFor),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.eyebrow11)
                      .copyWith(color: palette.card.withValues(alpha: 0.72)),
                ),
                const SizedBox(height: 4),
                if (label.isNotEmpty)
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    // "Table 12" / "طاولة 12" — a phrase, so the numeral face
                    // may not be pinned over the whole line (§I): the digits
                    // are already Western because `posTableLabel` builds them
                    // that way.
                    style: cafeFigured(ref, AgoraTokens.title28)
                        .copyWith(color: palette.card),
                  ),
                if (name.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref
                        .localizedStyle(AgoraTokens.label125)
                        .copyWith(color: palette.card.withValues(alpha: 0.78)),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...<Widget>[
            const SizedBox(width: AgoraTokens.s10),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// "Payment is cash at the counter." — spec §2 and §5G: it is on every guest
/// surface, because there is no payment sheet anywhere in this suite and a
/// guest should never be left looking for one.
class CafeGuestCashLine extends ConsumerWidget {
  const CafeGuestCashLine({super.key, this.tone});

  /// Overrides the ink, for the few places this sits on a dark ground.
  final Color? tone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final ink = tone ?? palette.inkMuted;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(Icons.payments_outlined, size: AgoraTokens.icon20, color: ink),
        const SizedBox(width: AgoraTokens.s10),
        Expanded(
          child: Text(
            l10n.cafeGuestCashAtCounter,
            style: ref.localizedStyle(AgoraTokens.label125).copyWith(color: ink),
          ),
        ),
      ],
    );
  }
}

// ── The four fixed groups (spec §6) ─────────────────────────────────────────

/// Exactly four, never five: "No dynamic group creation" (spec §6).
const int cafeGuestGroupSlots = 4;

/// The store's four group names, in slot order; an entry is null when that
/// slot is unnamed.
///
/// Read straight from `stores."productType0..3"` — the same four columns the
/// menu manager reads, and the same four the item migration backfills
/// `group_index` from. `stores` is SELECT-for-all, so a guest resolves them
/// without a session. A failure costs the group rail, not the menu.
final cafeGuestGroupNamesProvider =
    FutureProvider.autoDispose.family<List<String?>, String>((ref, storeId) async {
  final id = storeId.trim();
  if (id.isEmpty) return const <String?>[null, null, null, null];
  try {
    final row = await Supabase.instance.client
        .from('stores')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (row == null) return const <String?>[null, null, null, null];
    return <String?>[
      for (var slot = 0; slot < cafeGuestGroupSlots; slot++)
        _trimmedOrNull(row['productType$slot']),
    ];
  } catch (_) {
    return const <String?>[null, null, null, null];
  }
});

/// NOTE: there is deliberately no `cafeGuestGroupOf` helper here. The guest
/// rail filters by the slot NAME (see `_CategoryRail` in `menue_screens.dart`),
/// because `getCategoriesStream` builds every `MenuCategory` with `id == name`
/// and the server filters by that name. The counter's `CafeMenuList.groupOf`
/// folds the same way — trimmed and case-insensitive — and the two must stay
/// equal, the way `cafePunchKey` must stay equal to the server's line key.
///
/// The manager also prefers `products.group_index` once the item migration is
/// applied. A guest cannot: the menu's items arrive through storefront's
/// `ProductModel`, which does not parse that column (reported to storefront).
/// Until it does, an item whose `group_index` was set by hand to something its
/// `category` text does not match shows only under "All" on the guest rail.

// ── Priced options (spec §6.1) ──────────────────────────────────────────────

/// One option definition: `size` / `milk` / `addon`, with the money it adds.
@immutable
class CafeGuestOption {
  const CafeGuestOption({
    required this.kind,
    required this.name,
    required this.priceOnTop,
    required this.isDefault,
  });

  /// `size`, `milk` or `addon` — the three kinds the schema allows.
  final String kind;
  final String name;

  /// Added to the item price for this line. The SERVER charges it
  /// (`pos_submit_order` v2 prices options from `product_options`); this is
  /// shown so a guest is not surprised at the counter.
  final double priceOnTop;

  final bool isDefault;
}

/// The three kinds, in the order a guest picks them.
const List<String> cafeGuestOptionKinds = <String>['size', 'milk', 'addon'];

/// An item's options, or an empty list when `product_options` is not applied.
///
/// `20260920_cafe_item_options.sql` is unapplied, so every call here answers
/// PGRST205 / 42P01 and returns nothing — which is exactly today's screen,
/// because `_toMenuItem` never sets `MenuItem.customizations` either. Nothing
/// is invented on the way to the migration.
final cafeGuestOptionsProvider = FutureProvider.autoDispose
    .family<List<CafeGuestOption>, String>((ref, productId) async {
  final id = productId.trim();
  if (id.isEmpty) return const <CafeGuestOption>[];

  List<dynamic> rows;
  try {
    rows = await Supabase.instance.client
        .from('product_options')
        .select('kind, name, price_on_top, is_default, sort_order')
        .eq('product_id', id)
        .order('sort_order') as List<dynamic>;
  } catch (error) {
    // Not applied, or not readable. Either way: no options, no guesses.
    if (!cafeIsMissingRelation(error) && !cafeIsMissingColumn(error)) {
      debugPrint('cafe guest: product options read failed: $error');
    }
    return const <CafeGuestOption>[];
  }

  final out = <CafeGuestOption>[];
  for (final raw in rows) {
    if (raw is! Map) continue;
    final kind = raw['kind']?.toString().trim().toLowerCase() ?? '';
    final name = raw['name']?.toString().trim() ?? '';
    if (!cafeGuestOptionKinds.contains(kind) || name.isEmpty) continue;
    out.add(
      CafeGuestOption(
        kind: kind,
        name: name,
        priceOnTop: _toDouble(raw['price_on_top']),
        isDefault: raw['is_default'] == true,
      ),
    );
  }
  return out;
});

/// What one unit of this line costs: the item price plus every option chosen.
///
/// The same arithmetic `pos_submit_order` v2 does server-side —
/// `unit charged = products.price + SUM(product_options.price_on_top)` — so
/// the figure on the Add button is the figure the till will record. With no
/// options (today) it reduces to the item price, unchanged.
///
/// [charged] is [cafeGuestOptionPricesCharged]: while the live
/// `pos_submit_order` ignores option prices, nothing is added, so the sheet,
/// the cart and the confirm quote the figure the bill will actually carry.
double cafeGuestUnitPrice(
  double basePrice,
  Iterable<CafeGuestOption> chosen, {
  bool charged = true,
}) {
  if (!charged) return basePrice;
  var unit = basePrice;
  for (final option in chosen) {
    unit += option.priceOnTop;
  }
  return unit;
}

/// Whether the server charges `price_on_top` (café pass 2B).
///
/// The live `pos_submit_order` (v1) prices a line from `products.price` alone
/// and ignores the options, so a guest sheet that added "+5" showed a total
/// the bill would not match. `cafeOptionPricesChargedProvider` (in
/// `cafe_reads.dart`) says whether the server that is deployed charges them;
/// loading and error both read as **false** — the figure a guest sees must
/// never be higher than the one they will be asked for. Watch it in `build`.
bool cafeGuestOptionPricesCharged(WidgetRef ref) =>
    ref.watch(cafeOptionPricesChargedProvider).asData?.value ?? false;

/// "Extras are free for now" — the one line a guest sees while options are
/// chosen and sent but not charged. Drawn only where an option is on offer.
class CafeGuestFreeExtrasNote extends ConsumerWidget {
  const CafeGuestFreeExtrasNote({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          Icons.info_outline_rounded,
          size: AgoraTokens.icon19,
          color: cafeGuestPalette.inkMuted,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            l10n.cafeGuestExtrasFreeForNow,
            style: ref
                .localizedStyle(AgoraTokens.label125)
                .copyWith(color: cafeGuestPalette.inkMuted),
          ),
        ),
      ],
    );
  }
}

/// The heading for one option kind.
String cafeGuestOptionKindLabel(AppLocalizations l10n, String kind) {
  switch (kind) {
    case 'size':
      return l10n.cafeOptionSize;
    case 'milk':
      return l10n.cafeOptionMilk;
    default:
      return l10n.cafeOptionExtras;
  }
}

// ── #guest-confirm ──────────────────────────────────────────────────────────

/// Confirm the table, then send (spec §5G, §8).
///
/// Returns the same `{'customerName': …, 'notes': …}` map the details dialog
/// it replaced returned, or **null** on cancel and on a barrier dismiss, so
/// the caller's `if (result == null) return;` still stands between a guest's
/// second thought and a write. It is one surface and not two modals on
/// purpose: a guest who has already tapped "Send" once reads the second sheet
/// as a formality, which is precisely when the wrong table number gets past
/// them.
Future<Map<String, String?>?> showCafeGuestConfirm(
  BuildContext context, {
  required String tableId,
  required String storeName,
  required double total,
  required int itemCount,
  String? existingOrderNumber,
}) {
  return showModalBottomSheet<Map<String, String?>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => CafeGuestSurface(
      child: _CafeGuestConfirmSheet(
        tableId: tableId,
        storeName: storeName,
        total: total,
        itemCount: itemCount,
        existingOrderNumber: existingOrderNumber,
      ),
    ),
  );
}

class _CafeGuestConfirmSheet extends ConsumerStatefulWidget {
  const _CafeGuestConfirmSheet({
    required this.tableId,
    required this.storeName,
    required this.total,
    required this.itemCount,
    required this.existingOrderNumber,
  });

  final String tableId;
  final String storeName;
  final double total;
  final int itemCount;
  final String? existingOrderNumber;

  @override
  ConsumerState<_CafeGuestConfirmSheet> createState() =>
      _CafeGuestConfirmSheetState();
}

class _CafeGuestConfirmSheetState
    extends ConsumerState<_CafeGuestConfirmSheet> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final FocusNode _nameFocusNode = FocusNode();
  final FocusNode _notesFocusNode = FocusNode();

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    _nameFocusNode.dispose();
    _notesFocusNode.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameController.text.trim();
    final notes = _notesController.text.trim();
    Navigator.of(context).pop(<String, String?>{
      'customerName': name.isEmpty ? null : name,
      'notes': notes.isEmpty ? null : notes,
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = CafePalette.of(context);
    final l10n = AppLocalizations.of(context)!;
    final attached = widget.existingOrderNumber?.trim() ?? '';

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(CafeMetrics.radiusControl),
      borderSide: BorderSide(color: palette.hairline(0.16)),
    );

    return AnimatedPadding(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      padding: MediaQuery.viewInsetsOf(context),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        decoration: BoxDecoration(
          color: palette.page,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(CafeMetrics.radiusShellPhone),
          ),
        ),
        // `heightFactor: 1`, not a bare `Center`: an `Align` with a null
        // factor under a BOUNDED height sizes to `constraints.biggest`, so the
        // sheet would be 92 % of the screen whatever it holds and the
        // Send / Cancel footer would float in the middle of it. With the
        // factor the sheet is as tall as its content, up to the 92 % ceiling.
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AgoraTokens.s18,
                    AgoraTokens.s18,
                    AgoraTokens.s10,
                    AgoraTokens.s10,
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          l10n.posCartDetailsTitle,
                          style: ref
                              .localizedStyle(AgoraTokens.title17)
                              .copyWith(color: palette.ink),
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.cancel,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                        iconSize: AgoraTokens.icon22,
                        color: palette.inkMuted,
                        constraints: const BoxConstraints(
                          minWidth: CafeMetrics.minTapTarget,
                          minHeight: CafeMetrics.minTapTarget,
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AgoraTokens.s18,
                      0,
                      AgoraTokens.s18,
                      AgoraTokens.s18,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        // The table, first and largest. Everything below it is
                        // detail; this is the line that has to be right.
                        CafeGuestTableBanner(
                          tableId: widget.tableId,
                          storeName: widget.storeName,
                        ),
                        const SizedBox(height: AgoraTokens.s10),
                        // §8, verbatim.
                        Text(
                          l10n.cafeGuestWrongTable,
                          style: ref
                              .localizedStyle(AgoraTokens.label125)
                              .copyWith(color: palette.accentDeep),
                        ),
                        const SizedBox(height: AgoraTokens.s18),
                        CafeGuestPanel(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      l10n.checkoutItemCount(
                                        widget.itemCount,
                                        latinInt(widget.itemCount),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ref
                                          .localizedStyle(AgoraTokens.title135)
                                          .copyWith(color: palette.ink),
                                    ),
                                  ),
                                  const SizedBox(width: AgoraTokens.s10),
                                  ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 160),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: AlignmentDirectional.centerEnd,
                                      child: MoneyText(
                                        amount: widget.total,
                                        numeralStyle: AgoraTokens.numeral19,
                                        color: palette.priceInk,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (attached.isNotEmpty) ...<Widget>[
                                const SizedBox(height: AgoraTokens.s10),
                                Text(
                                  l10n.posCartAddToOrderNote(attached),
                                  style: ref
                                      .localizedStyle(AgoraTokens.label115)
                                      .copyWith(color: palette.inkMuted),
                                ),
                              ],
                              const SizedBox(height: AgoraTokens.s10),
                              const CafeGuestCashLine(),
                            ],
                          ),
                        ),
                        const SizedBox(height: AgoraTokens.s18),
                        TextField(
                          controller: _nameController,
                          focusNode: _nameFocusNode,
                          decoration: InputDecoration(
                            labelText: l10n.posCartCustomerName,
                            hintText: l10n.posCartCustomerNameHint,
                            prefixIcon: const Icon(Icons.person_outline),
                            border: border,
                            enabledBorder: border,
                            filled: true,
                            fillColor: palette.card,
                          ),
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          onSubmitted: (_) =>
                              FocusScope.of(context).requestFocus(_notesFocusNode),
                        ),
                        const SizedBox(height: AgoraTokens.s14),
                        TextField(
                          controller: _notesController,
                          focusNode: _notesFocusNode,
                          decoration: InputDecoration(
                            labelText: l10n.notes,
                            hintText: l10n.posCartNotesHint,
                            prefixIcon: const Icon(Icons.note_outlined),
                            border: border,
                            enabledBorder: border,
                            alignLabelWithHint: true,
                            filled: true,
                            fillColor: palette.card,
                          ),
                          maxLines: 3,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submit(),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: palette.card,
                    border: BorderDirectional(
                      top: BorderSide(color: palette.hairline(0.13)),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding:
                          const EdgeInsetsDirectional.all(AgoraTokens.s16),
                      child: Row(
                        children: <Widget>[
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: TextButton.styleFrom(
                              foregroundColor: palette.inkSecondary,
                              minimumSize: const Size(
                                CafeMetrics.minTapTarget,
                                CafeMetrics.minTapTarget,
                              ),
                            ),
                            child: Text(l10n.cancel),
                          ),
                          const SizedBox(width: AgoraTokens.s10),
                          Expanded(
                            child: SizedBox(
                              height: AgoraTokens.primaryButtonMax,
                              child: FilledButton(
                                onPressed: _submit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: palette.accent,
                                  foregroundColor: palette.card,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      CafeMetrics.radiusCta,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  l10n.posCartSend,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: ref
                                      .localizedStyle(AgoraTokens.title135)
                                      .copyWith(color: palette.card),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Row parsing ─────────────────────────────────────────────────────────────

String? _trimmedOrNull(dynamic value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

double _toDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
