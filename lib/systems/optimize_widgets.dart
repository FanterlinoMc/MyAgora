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
//   * The `CartItem` built here is byte-for-byte the one that was built before:
//     the same `uuid.v4()` cart id, `menuItemId`, `storeId` taken from the ITEM
//     (not the screen), `tableId`, `name`, `basePrice: item.price`,
//     `quantity`, `total: item.price * quantity`, `imageUrl`, and a
//     `customizations` map carrying `size` and `milk`.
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
// Only `size` and `milk` are recorded — that is the map the old code built and
// it is preserved exactly — so only those two groups are drawn. A store that
// configures any other modifier type would have had it silently dropped on
// save; drawing a control that records nothing would be worse than not drawing
// it. Reported rather than widened. In practice this is moot:
// `CoffeeShopService._toMenuItem` never populates `MenuItem.customizations`, so
// no modifier group has ever rendered against real data.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../Widgets/design_tokens.dart';
import '../helpers/localization_helper.dart';
import '../l10n/app_localizations.dart';
import '../ui/Notification/commerce_ui.dart';
import '../ui/checkout/checkout_data.dart' show latinInt;
import '../ui/checkout/widgets/money_text.dart';
import '../Widgets/card.dart';
import 'models.dart';
import 'providers.dart';

/// DEAD — no referrer anywhere in `lib/`.
///
/// Kept, not deleted, pending confirmation (the same treatment CLAUDE.md
/// records for the orphaned onboarding screens). It is left as it was found
/// deliberately: it still prints `'\$'` against an EGP price and still reads
/// `MenuItem.isAvailable`, whose "Sold Out" claim this codebase cannot source
/// — see the note on availability in `menue_screens.dart`. Restyling a widget
/// nothing renders would only make the dead code look live.
class MenuItemCardV2 extends StatelessWidget {
  final MenuItem item;
  final VoidCallback onTap;

  const MenuItemCardV2({
    super.key,
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return CloudCard(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Image (fixed-height to avoid layout flex issues in grids)
              if (item.imageUrl != null)
                SizedBox(
                  height: 120,
                  width: double.infinity,
                  child: CachedNetworkImage(
                    imageUrl: item.imageUrl!,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Center(
                      child: CircularProgressIndicator(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: theme.colorScheme.surfaceVariant,
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.restaurant,
                        size: 40,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              else
                Container(
                  height: 120,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.restaurant,
                    size: 40,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),

              // Content
              Padding(
                padding: const EdgeInsets.all(5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Title
                    Text(
                      item.name,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),

                    // Description
                    Text(
                      item.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.7),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),

                    // Price & Availability
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '\$${item.price.toStringAsFixed(2)}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (!item.isAvailable)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Sold Out',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onErrorContainer,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The sheet a menu tap opens: picture, description, modifiers, quantity, and
/// one button that writes the line.
class ItemDetailsBottomSheet extends ConsumerStatefulWidget {
  final MenuItem item;
  final Function(CartItem) onAddToCart;
  final String storeId;
  final String tableId;
  final VoidCallback? onAddedToCart; // Navigation callback for coffee shops

  const ItemDetailsBottomSheet({
    super.key,
    required this.item,
    required this.onAddToCart,
    required this.storeId,
    required this.tableId,
    this.onAddedToCart,
  });

  @override
  ConsumerState<ItemDetailsBottomSheet> createState() =>
      _ItemDetailsBottomSheetState();
}

class _ItemDetailsBottomSheetState
    extends ConsumerState<ItemDetailsBottomSheet> {
  /// The two modifier types this sheet records. See the file header.
  static const List<String> _recordedTypes = <String>['size', 'milk'];

  int _quantity = 1;
  String? _selectedSize;
  String? _selectedMilk;
  bool _isAdding = false;

  String? get _userId => Supabase.instance.client.auth.currentUser?.id;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final total = widget.item.price * _quantity;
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
                          amount: widget.item.price,
                          numeralStyle: AgoraTokens.numeral22,
                          color: AgoraTokens.accentOn(context),
                        ),
                        if (description.isNotEmpty) ...<Widget>[
                          const SizedBox(height: AgoraTokens.s10),
                          Text(
                            description,
                            style: ref
                                .localizedStyle(AgoraTokens.body135)
                                .copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                        ],
                        ..._modifierGroups(colorScheme),
                        const SizedBox(height: AgoraTokens.s22),
                        _quantityRow(colorScheme, l10n),
                      ],
                    ),
                  ),
                ),
                _addBar(context, l10n, colorScheme, total),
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
                  .copyWith(color: colorScheme.onSurface),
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
            color: colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  /// One group per recorded modifier TYPE, in a fixed order — not one group per
  /// option, which is what drew the size group once for every size.
  List<Widget> _modifierGroups(ColorScheme colorScheme) {
    final options = widget.item.customizations;
    if (options == null || options.isEmpty) return const <Widget>[];

    final groups = <Widget>[];
    for (final type in _recordedTypes) {
      final ofType = options
          .where((option) => option.type.trim().toLowerCase() == type)
          .toList();
      if (ofType.isEmpty) continue;

      final selected = type == 'size' ? _selectedSize : _selectedMilk;

      groups.addAll(<Widget>[
        const SizedBox(height: AgoraTokens.s22),
        Text(
          ref.eyebrow(type),
          style: ref
              .localizedStyle(AgoraTokens.eyebrow11)
              .copyWith(color: colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: AgoraTokens.s10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            for (final option in ofType)
              _ModifierChip(
                // The name alone. `CustomizationOption.price` is never added to
                // what the line is charged, so printing it would be a price the
                // till does not take.
                label: option.name,
                isSelected: selected == option.name,
                onSelected: () => setState(() {
                  if (type == 'size') {
                    _selectedSize = option.name;
                  } else {
                    _selectedMilk = option.name;
                  }
                }),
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
                .copyWith(color: colorScheme.onSurface),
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
                .copyWith(color: colorScheme.onSurface),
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
  ) {
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: BorderDirectional(
          top: BorderSide(color: AgoraTokens.hairlineOn(context)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AgoraTokens.s16),
          child: SizedBox(
            height: AgoraTokens.primaryButtonMax,
            child: FilledButton(
              onPressed: _isAdding ? null : _add,
              style: FilledButton.styleFrom(
                backgroundColor: AgoraTokens.accent,
                foregroundColor: AgoraTokens.onAccent,
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AgoraTokens.s16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AgoraTokens.r14),
                ),
              ),
              child: _isAdding
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AgoraTokens.onAccent,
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
                                .copyWith(color: AgoraTokens.onAccent),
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
                              color: AgoraTokens.onAccent,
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

  /// Unchanged write path — see the file header.
  Future<void> _add() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final userId = _userId;

    if (userId == null) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.posItemSignInRequired)),
      );
      return;
    }

    final cartItem = CartItem(
      cartItemId: const Uuid().v4(),
      menuItemId: widget.item.id,
      storeId: widget.item.storeId,
      tableId: widget.tableId,
      name: widget.item.name,
      basePrice: widget.item.price,
      quantity: _quantity,
      total: widget.item.price * _quantity,
      imageUrl: widget.item.imageUrl,
      customizations: {
        if (_selectedSize != null) 'size': _selectedSize!,
        if (_selectedMilk != null) 'milk': _selectedMilk!,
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
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }
}

/// A modifier choice.
class _ModifierChip extends ConsumerWidget {
  const _ModifierChip({
    required this.label,
    required this.isSelected,
    required this.onSelected,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: isSelected ? AgoraTokens.accent : colorScheme.surface,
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
                  : AgoraTokens.hairlineOn(context),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: ref.localizedStyle(AgoraTokens.title135).copyWith(
                  color: isSelected
                      ? AgoraTokens.onAccent
                      : colorScheme.onSurface,
                ),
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
          ? colorScheme.surfaceVariant.withOpacity(0.45)
          : colorScheme.surfaceVariant.withOpacity(0.18),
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
                ? colorScheme.onSurface
                : colorScheme.onSurface.withOpacity(0.32),
          ),
        ),
      ),
    );
  }
}
