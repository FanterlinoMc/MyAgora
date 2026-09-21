// DIRECTION CONTRACT — the POS "add an item to this table" sheet, opened from
// screen "POS · Menu" (`/cloudehub/menu`).
//
// THE DESIGN SPEC DOES NOT COVER THIS SURFACE. The 26 screens in
// `docs/design/SCREEN_SPECS.txt` are all marketplace; there is no till in it.
// This file EXTENDS the design system: measurements from `AgoraTokens`, money
// through the marketplace checkout's `MoneyText`, sheet chrome matching the
// radius the rest of the redesign opens sheets at
// (`AgoraTokens.sheetTopRadius`).
//
// WHAT DID NOT CHANGE — this is the write path into the till.
//
//   * The `CartItem` built here is the one that was built before: the same
//     `uuid.v4()` cart id, `menuItemId`, `storeId` taken from the ITEM (not
//     the screen), `tableId`, `name`, `quantity`, `imageUrl`, and a
//     `customizations` map keyed by option kind. `basePrice` / `total` are the
//     item price plus the options chosen, which IS `item.price` until
//     `product_options` is applied (see the note at the foot of this header).
//   * It is still written with `CoffeeShopService.addItemToCart` (a Supabase
//     `cart_items` row, `metadata.table_id` + `metadata.customizations`), still
//     echoed into `cartProvider` via `onAddToCart`, still pops, still fires
//     `onAddedToCart` after 500 ms.
//   * The user id is Supabase's. The Firebase-uid fallback was dropped on
//     2026-09-14: it was always null here, and `cart_items.user_id` is a uuid
//     referencing `users`, so it could never have written a line.
//
// THREE THINGS THIS SHEET IS NOT ALLOWED TO SAY ANY MORE
//
//   1. It printed `'\$${total.toStringAsFixed(2)}'` — a DOLLAR SIGN, on a
//      product priced in Egyptian pounds. Money now goes through `MoneyText`,
//      which is the app's one money renderer.
//   2. It printed modifier prices as `'${opt.name} (\$${opt.price})'`. Nothing
//      ever adds `CustomizationOption.price` to `basePrice`, so a "Large +10"
//      chip was charging zero. The price is NOT shown, because it is not
//      charged. Fixing the arithmetic would be a change to the money path and
//      is reported instead.
//   3. Its chips cross-lit: `selected:` tested `_selectedSize == opt.name ||
//      _selectedMilk == opt.name`, so a milk called "Large" lit the size chip,
//      and it built one full group per OPTION rather than per type, so three
//      sizes drew the size group three times. Both were presentation faults and
//      are fixed; what gets recorded is unchanged.
//
// SINCE 2026-09-20 (café suite phase 3) the three option kinds come from
// `product_options` through `cafeGuestOptionsProvider`, not from
// `MenuItem.customizations`, and their `price_on_top` IS shown and IS added to
// the line: `pos_submit_order` v2 charges it server-side, so the chip is money
// the till really takes. `product_options` is not applied yet, so the provider
// answers an empty list, no group renders, and `unitPrice == item.price` — the
// screen below is byte-identical to the one above until the migration lands.
// The paragraph below is the state before that.
//
// CAFÉ PASS 2B (2026-09-21). The LIVE `pos_submit_order` is v1, which ignores
// option prices, so "+price" and the added money now wait for
// `cafeOptionPricesChargedProvider` (via `cafeGuestOptionPricesCharged`; a
// loading or failed answer counts as "not charged"). Until it says true the
// options are still choosable and still sent in `customizations`, no price is
// printed on a chip, the line is written at the item price, and one line says
// extras are free for now. And a guest with no session who presses Add gets a
// sign-in prompt in place of the add bar, returning to this table's menu with
// its `qr` (`signInReturnTo`), not a snackbar and a dead stop.
//
// Only `size` and `milk` were recorded — that is the map the old code built and
// it is preserved exactly — so only those two groups are drawn. A store that
// configures any other modifier type would have had it silently dropped on
// save; drawing a control that records nothing would be worse than not drawing
// it. Reported rather than widened. In practice this is moot:
// `CoffeeShopService._toMenuItem` never populates `MenuItem.customizations`, so
// no modifier group has ever rendered against real data.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../Widgets/design_tokens.dart';
import '../helpers/localization_helper.dart';
import '../helpers/router.dart' show signInLocation;
import '../l10n/app_localizations.dart';
import '../ui/Notification/commerce_ui.dart';
import '../ui/checkout/checkout_data.dart' show latinInt, latinPrice;
import '../ui/checkout/widgets/money_text.dart';
import 'cafe/cafe_guest.dart';
import 'models.dart';
import 'providers.dart';

/// The sheet a menu tap opens: picture, description, modifiers, quantity, and
/// one button that writes the line.
class ItemDetailsBottomSheet extends ConsumerStatefulWidget {
  final MenuItem item;
  final Function(CartItem) onAddToCart;
  final String storeId;
  final String tableId;
  final VoidCallback? onAddedToCart; // Navigation callback for coffee shops

  /// Where a guest with no session comes back to after signing in: this
  /// table's menu, built by the menu screen WITH the table's `qr` token (the
  /// sheet is a modal route and cannot read the page's URL itself). Null
  /// falls back to the plain sign-in page.
  final String? signInReturnTo;

  const ItemDetailsBottomSheet({
    super.key,
    required this.item,
    required this.onAddToCart,
    required this.storeId,
    required this.tableId,
    this.onAddedToCart,
    this.signInReturnTo,
  });

  @override
  ConsumerState<ItemDetailsBottomSheet> createState() =>
      _ItemDetailsBottomSheetState();
}

class _ItemDetailsBottomSheetState
    extends ConsumerState<ItemDetailsBottomSheet> {
  int _quantity = 1;
  bool _isAdding = false;

  /// A guest with no session pressed Add: the bar becomes the sign-in prompt
  /// (café pass 2B). It used to be a snackbar and a dead stop.
  bool _needsSignIn = false;

  /// What the guest has tapped, by option kind. A kind with no entry falls
  /// back to that kind's `is_default` row — the schema guarantees exactly one
  /// — so there is no state to seed during `build`.
  final Map<String, String> _chosen = <String, String>{};

  String? get _userId => Supabase.instance.client.auth.currentUser?.id;

  /// The option chosen for [kind], or its default.
  CafeGuestOption? _optionFor(List<CafeGuestOption> options, String kind) {
    final ofKind = options.where((option) => option.kind == kind).toList();
    if (ofKind.isEmpty) return null;
    final picked = _chosen[kind];
    for (final option in ofKind) {
      if (option.name == picked) return option;
    }
    for (final option in ofKind) {
      if (option.isDefault) return option;
    }
    return ofKind.first;
  }

  /// Every kind's resolved option, in the spec's order.
  List<CafeGuestOption> _resolved(List<CafeGuestOption> options) => <CafeGuestOption>[
        for (final kind in cafeGuestOptionKinds)
          if (_optionFor(options, kind) != null) _optionFor(options, kind)!,
      ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    // The item's priced options (spec §6.1). `product_options` is not applied,
    // so this resolves to an empty list and everything below reduces to
    // today's behaviour — no group drawn, `unit == item.price`. Nothing is
    // invented on the way to the migration.
    final options =
        ref.watch(cafeGuestOptionsProvider(widget.item.id)).asData?.value ??
            const <CafeGuestOption>[];
    final chosen = _resolved(options);
    // Whether the deployed server charges `price_on_top` (café pass 2B).
    // False — also while loading or failed — means options stay choosable
    // and are sent, but add nothing and print no "+price".
    final charged = cafeGuestOptionPricesCharged(ref);
    // The same arithmetic `pos_submit_order` v2 does on the server:
    // unit = products.price + SUM(product_options.price_on_top).
    final unitPrice =
        cafeGuestUnitPrice(widget.item.price, chosen, charged: charged);
    final showFreeExtras =
        !charged && options.any((option) => option.priceOnTop > 0);
    final total = unitPrice * _quantity;
    final description = widget.item.description.trim();

    return AnimatedPadding(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      curve: Curves.easeOut,
      child: ConstrainedBox(
        // A counter tablet in landscape is 768 tall and the keyboard takes a
        // third of it. The old sheet was an unscrolled `Column`: an item with a
        // picture, a paragraph and two modifier groups overflowed there with no
        // way to reach the button. Content scrolls; the button never does.
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AgoraTokens.webFormColumnMax,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _header(context, l10n, colorScheme),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AgoraTokens.s18,
                      0,
                      AgoraTokens.s18,
                      AgoraTokens.s18,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        SizedBox(
                          height: AgoraTokens.productMedia186,
                          width: double.infinity,
                          child: AdaptiveRemoteImage(
                            imageUrl: widget.item.imageUrl ?? '',
                            borderRadius:
                                BorderRadius.circular(AgoraTokens.r16),
                            placeholderIcon: Icons.restaurant_menu_outlined,
                            errorIcon: Icons.broken_image_outlined,
                          ),
                        ),
                        const SizedBox(height: AgoraTokens.s16),
                        MoneyText(
                          amount: unitPrice,
                          numeralStyle: AgoraTokens.numeral22,
                          color: cafeGuestPalette.priceInk,
                        ),
                        if (description.isNotEmpty) ...<Widget>[
                          const SizedBox(height: AgoraTokens.s10),
                          Text(
                            description,
                            style: ref
                                .localizedStyle(AgoraTokens.body135)
                                .copyWith(color: cafeGuestPalette.inkMuted),
                          ),
                        ],
                        ..._modifierGroups(options, charged: charged),
                        if (showFreeExtras) ...<Widget>[
                          const SizedBox(height: AgoraTokens.s14),
                          const CafeGuestFreeExtrasNote(),
                        ],
                        const SizedBox(height: AgoraTokens.s22),
                        _quantityRow(colorScheme, l10n),
                      ],
                    ),
                  ),
                ),
                _addBar(context, l10n, colorScheme, total, unitPrice,
                    chosen),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme colorScheme,
  ) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.s18,
        AgoraTokens.s14,
        AgoraTokens.s10,
        AgoraTokens.s14,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Text(
              widget.item.name.trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.title20)
                  .copyWith(color: cafeGuestPalette.ink),
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
          IconButton(
            tooltip: l10n.close,
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded),
            iconSize: AgoraTokens.icon22,
            constraints: const BoxConstraints(
              minWidth: AgoraTokens.iconBox44,
              minHeight: AgoraTokens.iconBox44,
            ),
            color: cafeGuestPalette.inkMuted,
          ),
        ],
      ),
    );
  }

  /// One group per option KIND present on this item — size, milk, extras
  /// (spec §6.1, "exactly three customisation kinds").
  ///
  /// The prices ARE shown now, and that is the whole difference. They used to
  /// be hidden because `CustomizationOption.price` was never charged: the old
  /// groups came off `MenuItem.customizations`, which `_toMenuItem` never
  /// populates, so no group has ever rendered against real data. These come
  /// from `product_options`, which `pos_submit_order` v2 prices server-side, so
  /// a "+5.00" chip is money the till really takes.
  ///
  /// Only while [charged]: until the server charges options, a "+5.00" chip
  /// would promise money the bill does not carry, so no price is printed.
  List<Widget> _modifierGroups(
    List<CafeGuestOption> options, {
    required bool charged,
  }) {
    if (options.isEmpty) return const <Widget>[];
    final l10n = AppLocalizations.of(context)!;

    final groups = <Widget>[];
    for (final kind in cafeGuestOptionKinds) {
      final ofKind = options.where((option) => option.kind == kind).toList();
      if (ofKind.isEmpty) continue;
      final selected = _optionFor(options, kind);

      groups.addAll(<Widget>[
        const SizedBox(height: AgoraTokens.s22),
        Text(
          ref.eyebrow(cafeGuestOptionKindLabel(l10n, kind)),
          style: ref
              .localizedStyle(AgoraTokens.eyebrow11)
              .copyWith(color: cafeGuestPalette.inkMuted),
        ),
        const SizedBox(height: AgoraTokens.s10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final option in ofKind)
              _ModifierChip(
                label: option.name,
                priceOnTop: charged ? option.priceOnTop : 0,
                isSelected: selected?.name == option.name,
                onSelected: () =>
                    setState(() => _chosen[kind] = option.name),
              ),
          ],
        ),
      ]);
    }
    return groups;
  }

  Widget _quantityRow(ColorScheme colorScheme, AppLocalizations l10n) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            l10n.quantity,
            style: ref
                .localizedStyle(AgoraTokens.title15)
                .copyWith(color: cafeGuestPalette.ink),
          ),
        ),
        _StepperButton(
          icon: Icons.remove_rounded,
          // Disabled rather than hidden at 1: a control that disappears moves
          // the one beside it under the finger that was aiming at it.
          onPressed:
              _quantity > 1 ? () => setState(() => _quantity--) : null,
        ),
        SizedBox(
          width: 52,
          child: Text(
            latinInt(_quantity),
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
            style: AgoraTokens.numerals(AgoraTokens.numeral22)
                .copyWith(color: cafeGuestPalette.ink),
          ),
        ),
        _StepperButton(
          icon: Icons.add_rounded,
          onPressed: () => setState(() => _quantity++),
        ),
      ],
    );
  }

  Widget _addBar(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme colorScheme,
    double total,
    double unitPrice,
    List<CafeGuestOption> chosen,
  ) {
    if (_needsSignIn && _userId == null) {
      return _signInPrompt(context, l10n);
    }
    return Container(
      decoration: BoxDecoration(
        color: cafeGuestPalette.card,
        border: BorderDirectional(
          top: BorderSide(color: cafeGuestPalette.hairline()),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AgoraTokens.s16),
          child: SizedBox(
            height: AgoraTokens.primaryButtonMax,
            child: FilledButton(
              onPressed:
                  _isAdding ? null : () => _add(unitPrice, chosen),
              style: FilledButton.styleFrom(
                backgroundColor: cafeGuestPalette.accent,
                foregroundColor: cafeGuestPalette.card,
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AgoraTokens.s16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AgoraTokens.r14),
                ),
              ),
              child: _isAdding
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: cafeGuestPalette.card,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            l10n.addToCart,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ref
                                .localizedStyle(AgoraTokens.title135)
                                .copyWith(color: cafeGuestPalette.card),
                          ),
                        ),
                        const SizedBox(width: AgoraTokens.s10),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 170),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerEnd,
                            child: MoneyText(
                              amount: total,
                              numeralStyle: AgoraTokens.numeral19,
                              color: cafeGuestPalette.card,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  /// What the add bar becomes when a guest with no session presses Add: why,
  /// and one button to sign in that comes back to this table's menu with its
  /// `qr` intact ([ItemDetailsBottomSheet.signInReturnTo]), the way the cart's
  /// own sign-in does (`signInLocation(from:)`). The item is not kept: the
  /// guest re-picks it on the menu they land on, which is one tap.
  Widget _signInPrompt(BuildContext context, AppLocalizations l10n) {
    final router = GoRouter.of(context);
    return Container(
      decoration: BoxDecoration(
        color: cafeGuestPalette.card,
        border: BorderDirectional(
          top: BorderSide(color: cafeGuestPalette.hairline()),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AgoraTokens.s16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l10n.posItemSignInRequired,
                style: ref
                    .localizedStyle(AgoraTokens.title15)
                    .copyWith(color: cafeGuestPalette.ink),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.posItemSignInBody,
                style: ref
                    .localizedStyle(AgoraTokens.body125)
                    .copyWith(color: cafeGuestPalette.inkMuted),
              ),
              const SizedBox(height: AgoraTokens.s14),
              SizedBox(
                height: AgoraTokens.primaryButtonMax,
                child: FilledButton(
                  onPressed: () {
                    final back = widget.signInReturnTo;
                    Navigator.of(context).pop();
                    router.go(signInLocation(from: back));
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: cafeGuestPalette.accent,
                    foregroundColor: cafeGuestPalette.card,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AgoraTokens.r14),
                    ),
                  ),
                  child: Text(
                    l10n.signIn,
                    style: ref
                        .localizedStyle(AgoraTokens.title135)
                        .copyWith(color: cafeGuestPalette.card),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Unchanged write path — see the file header.
  Future<void> _add(double unitPrice, List<CafeGuestOption> chosen) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final userId = _userId;

    if (userId == null) {
      // Not a snackbar: the guest needs a way forward, and it must bring them
      // back to this table's menu with its code (see [_signInPrompt]).
      setState(() => _needsSignIn = true);
      return;
    }

    final cartItem = CartItem(
      cartItemId: const Uuid().v4(),
      menuItemId: widget.item.id,
      storeId: widget.item.storeId,
      tableId: widget.tableId,
      name: widget.item.name,
      // `unitPrice` is the item price plus the options chosen — zero options,
      // and it IS `widget.item.price`, which is every line until
      // `20260920_cafe_item_options.sql` is applied. The server still prices
      // the round itself (`pos_submit_order`); this figure only has to make
      // the cart's running total agree with what the counter will ask for.
      basePrice: unitPrice,
      quantity: _quantity,
      total: unitPrice * _quantity,
      imageUrl: widget.item.imageUrl,
      // One entry per kind, value = the option's NAME. That is the shape
      // `pos_submit_order` matches against `product_options.name`,
      // case-insensitively, and the shape `_orderMergeKey` already keys on.
      customizations: <String, String>{
        for (final option in chosen) option.kind: option.name,
      },
      createdAt: DateTime.now(),
    );

    setState(() => _isAdding = true);

    try {
      final service = ref.read(coffeeShopServiceProvider);
      await service.addItemToCart(
        storeId: widget.storeId,
        tableId: widget.tableId,
        userId: userId,
        item: cartItem,
      );

      // Add to local cart
      widget.onAddToCart(cartItem);

      if (!mounted) return;
      navigator.pop();

      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.posItemAdded(widget.item.name)),
          duration: const Duration(milliseconds: 1500),
        ),
      );

      // Navigate to cart if callback provided (for coffee shops)
      if (widget.onAddedToCart != null) {
        Future.delayed(const Duration(milliseconds: 500), () {
          widget.onAddedToCart!();
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isAdding = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.posItemAddFailed),
          backgroundColor: cafeGuestPalette.alarm,
        ),
      );
    }
  }
}

/// A modifier choice.
class _ModifierChip extends ConsumerWidget {
  const _ModifierChip({
    required this.label,
    required this.priceOnTop,
    required this.isSelected,
    required this.onSelected,
  });

  final String label;

  /// What this option adds to the unit price. Zero prints nothing: a "+0"
  /// chip is noise, and free is the common case.
  final double priceOnTop;

  final bool isSelected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final ink = isSelected ? cafeGuestPalette.card : cafeGuestPalette.ink;

    return Material(
      color: isSelected ? cafeGuestPalette.accent : cafeGuestPalette.card,
      borderRadius: BorderRadius.circular(AgoraTokens.pill),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onSelected,
        child: Container(
          constraints: const BoxConstraints(minHeight: AgoraTokens.minTarget),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AgoraTokens.s14,
            vertical: AgoraTokens.selectChipPadV,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AgoraTokens.pill),
            border: Border.all(
              color: isSelected
                  ? Colors.transparent
                  : cafeGuestPalette.hairline(),
            ),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.title135)
                      .copyWith(color: ink),
                ),
              ),
              if (priceOnTop > 0) ...<Widget>[
                const SizedBox(width: 6),
                Text(
                  l10n.cafeOptionExtra(latinPrice(priceOnTop)),
                  maxLines: 1,
                  textDirection: TextDirection.ltr,
                  style: AgoraTokens.numerals(AgoraTokens.label115)
                      .copyWith(color: ink),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A quantity step. [AgoraTokens.iconBox44] rather than the 34 the rest of the
/// app uses for an icon button: this is a till, tapped at speed, often by
/// someone holding something else.
class _StepperButton extends StatelessWidget {
  const _StepperButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final enabled = onPressed != null;

    return Material(
      color: enabled
          ? cafeGuestPalette.fill.withOpacity(0.45)
          : cafeGuestPalette.fill.withOpacity(0.18),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: AgoraTokens.iconBox44,
          height: AgoraTokens.iconBox44,
          child: Icon(
            icon,
            size: AgoraTokens.icon20,
            color: enabled
                ? cafeGuestPalette.ink
                : cafeGuestPalette.ink.withOpacity(0.32),
          ),
        ),
      ),
    );
  }
}
