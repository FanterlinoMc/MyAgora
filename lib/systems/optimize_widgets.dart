// widgets/menu_item_card_v2.dart
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../Widgets/card.dart';
import 'models.dart';
import 'providers.dart';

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

// widgets/item_details_bottom_sheet.dart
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
  int _quantity = 1;
  String? _selectedSize;
  String? _selectedMilk;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = widget.item.price * _quantity;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      curve: Curves.easeOut,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.item.name,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),

          // Image
          if (widget.item.imageUrl != null)
            SizedBox(
              height: 200,
              width: double.infinity,
              child: CachedNetworkImage(
                imageUrl: widget.item.imageUrl!,
                fit: BoxFit.cover,
              ),
            ),

          // Content
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Description
                Text(
                  widget.item.description,
                  style: theme.textTheme.bodyMedium,
                ),

                const SizedBox(height: 24),

                // Customization Options
                if (widget.item.customizations != null)
                  ..._buildCustomizationOptions(),

                // Quantity Selector
                _buildQuantitySelector(),

                const SizedBox(height: 24),

                // Add to Cart Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      final uuid = const Uuid();
                      final userId =
                          Supabase.instance.client.auth.currentUser?.id ??
                              FirebaseAuth.instance.currentUser?.uid;

                      if (userId == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please log in to add items to cart'),
                            backgroundColor: Colors.red,
                          ),
                        );
                        return;
                      }

                      final cartItem = CartItem(
                        cartItemId: uuid.v4(),
                        menuItemId: widget.item.id,
                        storeId: widget.item.storeId,
                        tableId: widget.tableId,
                        name: widget.item.name,
                        basePrice: widget.item.price,
                        quantity: _quantity,
                        total: total,
                        imageUrl: widget.item.imageUrl,
                        customizations: {
                          if (_selectedSize != null) 'size': _selectedSize!,
                          if (_selectedMilk != null) 'milk': _selectedMilk!,
                        },
                        createdAt: DateTime.now(),
                      );

                      // Save to Firestore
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

                        if (mounted) {
                          Navigator.of(context).pop();

                          // Show success notification
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                                  Text('${widget.item.name} added to cart'),
                              backgroundColor: Colors.green,
                              duration: const Duration(milliseconds: 1500),
                            ),
                          );

                          // Navigate to cart if callback provided (for coffee shops)
                          if (widget.onAddedToCart != null) {
                            Future.delayed(const Duration(milliseconds: 500),
                                () {
                              widget.onAddedToCart!();
                            });
                          }
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content:
                                  Text('Error adding to cart: ${e.toString()}'),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.add_shopping_cart),
                        const SizedBox(width: 8),
                        const Text('Add to Cart'),
                        const Spacer(),
                        Text(
                          '\$${total.toStringAsFixed(2)}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildCustomizationOptions() {
    final options = widget.item.customizations;
    if (options == null) return [];

    return options.map((option) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            option.type.toUpperCase(),
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: options
                .where((o) => o.type == option.type)
                .map((opt) => ChoiceChip(
                      label: Text('${opt.name} (\$${opt.price})'),
                      selected: _selectedSize == opt.name ||
                          _selectedMilk == opt.name,
                      onSelected: (_) {
                        setState(() {
                          if (option.type == 'size') {
                            _selectedSize = opt.name;
                          } else if (option.type == 'milk') {
                            _selectedMilk = opt.name;
                          }
                        });
                      },
                    ))
                .toList(),
          ),
          const SizedBox(height: 16),
        ],
      );
    }).toList();
  }

  Widget _buildQuantitySelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text('Quantity'),
        Row(
          children: [
            IconButton(
              icon: const Icon(Icons.remove_circle_outline),
              onPressed:
                  _quantity > 1 ? () => setState(() => _quantity--) : null,
            ),
            Text(
              _quantity.toString(),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () => setState(() => _quantity++),
            ),
          ],
        ),
      ],
    );
  }
}
