import 'package:myagoraz/Widgets/adaptive_appbar.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';
import 'providers.dart';
import 'providerstable_providers.dart' as table_providers;

class CartScreenV2 extends ConsumerStatefulWidget {
  final String storeId;
  final String tableId;
  final String? orderId;

  const CartScreenV2({
    super.key,
    required this.storeId,
    required this.tableId,
    this.orderId,
  });

  @override
  ConsumerState<CartScreenV2> createState() => _CartScreenV2State();
}

class _CartScreenV2State extends ConsumerState<CartScreenV2> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _isPlacingOrder = false;

  String? get _userId =>
      Supabase.instance.client.auth.currentUser?.id ?? _auth.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    // Ensure current table is set
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.tableId.trim().isNotEmpty) {
        ref.read(currentTableProvider.notifier).state = widget.tableId;
      }
      if (widget.orderId != null && widget.orderId!.trim().isNotEmpty) {
        ref.read(currentOrderProvider.notifier).state = widget.orderId;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_userId == null) {
      return Scaffold(
        appBar: AdaptiveAppBar(
            leading: SizedBox.shrink(), title: const Text('Cart')),
        body: const Center(
          child: Text('Please log in to view your cart'),
        ),
      );
    }

    final cart = ref.watch(cartProvider);
    final cartStream = ref.watch(
      cartStreamProvider(
        (storeId: widget.storeId, tableId: widget.tableId, userId: _userId!),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cart'),
        actions: [
          if (cart.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _clearCart(context),
              tooltip: 'Clear Cart',
            ),
        ],
      ),
      body: cartStream.when(
        data: (items) {
          if (items.isEmpty && cart.isEmpty) {
            return _buildEmptyCart(context, theme);
          }

          // Sync local cart with Firestore
          if (items.isNotEmpty && cart.isEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ref.read(cartProvider.notifier).clear();
              for (final item in items) {
                ref.read(cartProvider.notifier).addItem(item);
              }
            });
          }

          final displayItems = items.isNotEmpty ? items : cart;
          return _buildCartContent(context, theme, displayItems);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline,
                  size: 64, color: theme.colorScheme.error),
              const SizedBox(height: 16),
              Text('Error loading cart: ${error.toString()}'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.invalidate(
                  cartStreamProvider(
                    (
                      storeId: widget.storeId,
                      tableId: widget.tableId,
                      userId: _userId!
                    ),
                  ),
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyCart(BuildContext context, ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.shopping_cart_outlined,
            size: 64,
            color: theme.colorScheme.onSurface.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'Your cart is empty',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Add items from the menu to get started',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.restaurant_menu),
            label: const Text('Browse Menu'),
          ),
        ],
      ),
    );
  }

  Widget _buildCartContent(
      BuildContext context, ThemeData theme, List<CartItem> items) {
    final total = items.fold(0.0, (sum, item) => sum + item.total);

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return _buildCartItem(context, theme, item);
            },
          ),
        ),
        _buildCartSummary(context, theme, items, total),
      ],
    );
  }

  Widget _buildCartItem(BuildContext context, ThemeData theme, CartItem item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            if (item.imageUrl != null && item.imageUrl!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  item.imageUrl!,
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    width: 60,
                    height: 60,
                    color: theme.colorScheme.surfaceVariant,
                    child: Icon(
                      Icons.image_not_supported,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.restaurant_menu,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: theme.textTheme.titleMedium,
                  ),
                  if (item.customizations != null &&
                      item.customizations!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        item.customizations!.entries
                            .map((e) => '${e.key}: ${e.value}')
                            .join(', '),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Text(
                    '\$${item.total.toStringAsFixed(2)}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                  ),
                ],
              ),
            ),
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: () => _updateQuantity(item, item.quantity - 1),
                ),
                Text(
                  '${item.quantity}',
                  style: theme.textTheme.titleMedium,
                ),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () => _updateQuantity(item, item.quantity + 1),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  color: theme.colorScheme.error,
                  onPressed: () => _removeItem(context, item),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartSummary(BuildContext context, ThemeData theme,
      List<CartItem> items, double total) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Items:',
                style: theme.textTheme.bodyLarge,
              ),
              Text(
                '${items.length}',
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total:',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Flexible(
                child: Text(
                  '\$${total.toStringAsFixed(2)}',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isPlacingOrder
                  ? null
                  : () => _placeOrder(context, items, total),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isPlacingOrder
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Place Order'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _updateQuantity(CartItem item, int newQuantity) async {
    if (newQuantity <= 0) {
      await _removeItem(context, item);
      return;
    }

    if (_userId == null) return;

    final service = ref.read(coffeeShopServiceProvider);
    try {
      await service.updateCartItemQuantity(
        storeId: widget.storeId,
        tableId: widget.tableId,
        userId: _userId!,
        cartItemId: item.cartItemId,
        quantity: newQuantity,
      );

      ref
          .read(cartProvider.notifier)
          .updateQuantity(item.cartItemId, newQuantity);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not update quantity: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _removeItem(BuildContext context, CartItem item) async {
    if (_userId == null) return;

    final service = ref.read(coffeeShopServiceProvider);
    try {
      await service.removeItemFromCart(
        storeId: widget.storeId,
        tableId: widget.tableId,
        userId: _userId!,
        cartItemId: item.cartItemId,
      );

      ref.read(cartProvider.notifier).removeItem(item.cartItemId);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not remove item: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _clearCart(BuildContext context) {
    showDialog(
        context: context,
        builder: (context) => AnimatedPadding(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              padding: MediaQuery.of(context).viewInsets,
              child: AlertDialog(
                title: const Text('Clear Cart'),
                content: const Text(
                    'Are you sure you want to clear all items from your cart?'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      Navigator.of(context).pop();
                      if (_userId != null) {
                        final service = ref.read(coffeeShopServiceProvider);
                        await service.saveCart(
                          storeId: widget.storeId,
                          tableId: widget.tableId,
                          userId: _userId!,
                          items: [],
                        );
                      }
                      ref.read(cartProvider.notifier).clear();
                    },
                    style:
                        ElevatedButton.styleFrom(backgroundColor: Colors.red),
                    child: const Text('Clear'),
                  ),
                ],
              ),
            ));
  }

  void _showSignInDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign In Required'),
        content: const Text(
          'You need to sign in to place an order. Please sign in to continue.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              // Navigate to sign in page
              context.go('/SignInPage');
            },
            child: const Text('Sign In'),
          ),
        ],
      ),
    );
  }

  Future<void> _placeOrder(
      BuildContext context, List<CartItem> items, double total) async {
    if (items.isEmpty) return;

    // Check if user is signed in, show sign-in dialog if not
    if (_userId == null) {
      _showSignInDialog(context);
      return;
    }

    // Show customization dialog before placing order
    final result = await showDialog<Map<String, String?>>(
      context: context,
      builder: (context) => _OrderCustomizationDialog(
        total: total,
        itemCount: items.length,
      ),
    );

    if (result == null) return; // User cancelled

    setState(() {
      _isPlacingOrder = true;
    });

    try {
      final service = ref.read(coffeeShopServiceProvider);
      final existingOrderId = ref.read(currentOrderProvider);
      final orderId = await service.createOrder(
        storeId: widget.storeId,
        tableId: widget.tableId,
        userId: _userId!,
        items: items,
        customerName: result['customerName'],
        notes: result['notes'],
        existingOrderId: existingOrderId,
      );

      // Clear cart after successful order
      await service.saveCart(
        storeId: widget.storeId,
        tableId: widget.tableId,
        userId: _userId!,
        items: [],
      );
      ref.read(cartProvider.notifier).clear();
      // Update currentOrderProvider with the placed order id
      ref.read(currentOrderProvider.notifier).state = orderId;

      // Invalidate tables provider to update table status in real-time
      ref.invalidate(table_providers.tablesProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Order placed successfully! Order ID: ${orderId.substring(0, 8)}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );

        final orderUri = Uri(
          path: '/cloudehub/order',
          queryParameters: {
            'storeId': widget.storeId,
            'tableId': widget.tableId,
            'orderId': orderId,
          },
        );
        context.go(orderUri.toString());
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_orderPlacementErrorMessage(e)),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isPlacingOrder = false;
        });
      }
    }
  }

  String _orderPlacementErrorMessage(Object error) {
    final message = error.toString().toLowerCase();
    if (message.contains('row-level security') ||
        message.contains('order_items') ||
        message.contains('42501')) {
      return 'We could not finish syncing this order right now. Please try again.';
    }
    return 'Error placing order. Please try again.';
  }
}

// Order Customization Dialog
class _OrderCustomizationDialog extends StatefulWidget {
  final double total;
  final int itemCount;

  const _OrderCustomizationDialog({
    required this.total,
    required this.itemCount,
  });

  @override
  State<_OrderCustomizationDialog> createState() =>
      _OrderCustomizationDialogState();
}

class _OrderCustomizationDialogState extends State<_OrderCustomizationDialog> {
  final _nameController = TextEditingController();
  final _notesController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  late FocusNode _nameFocusNode;
  late FocusNode _notesFocusNode;

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    _nameFocusNode.dispose();
    _notesFocusNode.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _nameFocusNode = FocusNode();
    _notesFocusNode = FocusNode();
  }

  void _submit() {
    Navigator.of(context).pop({
      'customerName': _nameController.text.trim().isEmpty
          ? null
          : _nameController.text.trim(),
      'notes': _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Wrap AlertDialog with AnimatedPadding to respect keyboard (viewInsets)
    return AnimatedPadding(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      padding: MediaQuery.of(context).viewInsets,
      child: SingleChildScrollView(
        child: AlertDialog(
          title: const Text('Order Details'),
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          content: SizedBox(
            width: double.maxFinite,
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.itemCount} item${widget.itemCount != 1 ? 's' : ''} • Total: \$${widget.total.toStringAsFixed(2)}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: _nameController,
                    focusNode: _nameFocusNode,
                    decoration: const InputDecoration(
                      labelText: 'Customer Name',
                      hintText: 'Enter your name',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    autofocus: true,
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_notesFocusNode),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _notesController,
                    focusNode: _notesFocusNode,
                    decoration: const InputDecoration(
                      labelText: 'Special Notes',
                      hintText: 'Any special instructions or requests...',
                      prefixIcon: Icon(Icons.note_outlined),
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                    maxLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _submit(),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: _submit,
              child: const Text('Place Order'),
            ),
          ],
        ),
      ),
    );
  }
}

// Provider for cart stream
final cartStreamProvider = StreamProvider.autoDispose
    .family<List<CartItem>, ({String storeId, String tableId, String userId})>(
        (ref, params) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getCartStream(params.storeId, params.tableId, params.userId);
});
