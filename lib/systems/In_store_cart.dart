import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../Widgets/adaptive_appbar.dart';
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
    final storeAsync = ref.watch(storeStreamProvider(widget.storeId));

    if (_userId == null) {
      return Scaffold(
        backgroundColor: theme.colorScheme.surface,
        appBar: AdaptiveAppBar(
          leading: const SizedBox.shrink(),
          title: const Text('Checkout'),
        ),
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
      backgroundColor: theme.colorScheme.surface,
      appBar: AdaptiveAppBar(
        title: const Text('Checkout'),
        actions: [
          if (cart.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _clearCart(context),
              tooltip: 'Clear cart',
            ),
        ],
      ),
      body: cartStream.when(
        data: (items) {
          if (items.isEmpty && cart.isEmpty) {
            return _buildEmptyCart(context, theme);
          }

          if (items.isNotEmpty && cart.isEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ref.read(cartProvider.notifier).clear();
              for (final item in items) {
                ref.read(cartProvider.notifier).addItem(item);
              }
            });
          }

          final displayItems = items.isNotEmpty ? items : cart;
          final store = storeAsync.asData?.value;

          return _buildCartContent(
            context,
            theme,
            store,
            displayItems,
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  size: 64,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(
                  'Error loading cart: ${error.toString()}',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.invalidate(
                    cartStreamProvider(
                      (
                        storeId: widget.storeId,
                        tableId: widget.tableId,
                        userId: _userId!,
                      ),
                    ),
                  ),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyCart(BuildContext context, ThemeData theme) {
    final cs = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: cs.outline.withOpacity(0.12)),
            boxShadow: [
              BoxShadow(
                color: cs.shadow.withOpacity(0.08),
                blurRadius: 24,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: cs.primary.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.shopping_bag_outlined,
                  size: 42,
                  color: cs.primary,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Your dine-in cart is empty',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                'Add items from the menu to start your table order.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: cs.onSurface.withOpacity(0.66),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  icon: const Icon(Icons.restaurant_menu),
                  label: const Text('Browse Menu'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCartContent(
    BuildContext context,
    ThemeData theme,
    CoffeeShop? store,
    List<CartItem> items,
  ) {
    final total = items.fold(0.0, (sum, item) => sum + item.total);
    final itemCount = items.fold(0, (sum, item) => sum + item.quantity);
    final tableLabel = _tableLabel(widget.tableId);

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            children: [
              _buildHeroCard(context, theme, store, tableLabel, itemCount),
              const SizedBox(height: 16),
              _buildLocationCard(context, theme, store, tableLabel),
              const SizedBox(height: 18),
              ...items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _buildCartItem(context, theme, item),
                ),
              ),
              const SizedBox(height: 6),
              _buildPromoCard(context, theme),
              const SizedBox(height: 16),
              _buildTableCard(context, theme, tableLabel),
            ],
          ),
        ),
        _buildCheckoutBar(context, theme, items, itemCount, total),
      ],
    );
  }

  Widget _buildHeroCard(
    BuildContext context,
    ThemeData theme,
    CoffeeShop? store,
    String tableLabel,
    int itemCount,
  ) {
    final cs = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            cs.primary,
            Color.lerp(cs.primary, cs.surface, 0.35) ?? cs.primary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: cs.primary.withOpacity(0.22),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.table_restaurant_rounded,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              if (widget.orderId != null && widget.orderId!.trim().isNotEmpty)
                _HeroBadge(label: '#${widget.orderId!.substring(0, 8)}'),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Dine-in checkout',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            store?.name.trim().isNotEmpty == true
                ? '${store!.name} • $tableLabel'
                : tableLabel,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: Colors.white.withOpacity(0.88),
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _HeroBadge(label: '$itemCount item${itemCount == 1 ? '' : 's'}'),
              const _HeroBadge(label: 'Eat in'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard(
    BuildContext context,
    ThemeData theme,
    CoffeeShop? store,
    String tableLabel,
  ) {
    final cs = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _panelDecoration(theme),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: cs.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(Icons.place_outlined, color: cs.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dine in at',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: cs.onSurface.withOpacity(0.6),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  store?.name.trim().isNotEmpty == true
                      ? '${store!.name}, $tableLabel'
                      : tableLabel,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (store?.address?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 4),
                  Text(
                    store!.address!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: cs.onSurface.withOpacity(0.66),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Icon(
            Icons.keyboard_arrow_down_rounded,
            color: cs.onSurface.withOpacity(0.7),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItem(BuildContext context, ThemeData theme, CartItem item) {
    final cs = theme.colorScheme;
    final customizationText = item.customizations == null ||
            item.customizations!.isEmpty
        ? null
        : item.customizations!.entries
            .map((entry) => entry.value)
            .where((value) => value.trim().isNotEmpty)
            .join(' • ');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _panelDecoration(theme),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 42,
            child: Column(
              children: [
                _QuantityButton(
                  icon: Icons.add,
                  onPressed: () => _updateQuantity(item, item.quantity + 1),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    '${item.quantity}',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _QuantityButton(
                  icon: Icons.remove,
                  onPressed: () => _updateQuantity(item, item.quantity - 1),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          _buildItemArtwork(theme, item),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (customizationText != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              customizationText,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: cs.onSurface.withOpacity(0.6),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _removeItem(context, item),
                      icon: const Icon(Icons.close_rounded),
                      splashRadius: 20,
                      color: cs.onSurface.withOpacity(0.45),
                      tooltip: 'Remove item',
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  _formatCurrency(item.total),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (item.quantity > 1) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${_formatCurrency(item.basePrice)} each',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.onSurface.withOpacity(0.58),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemArtwork(ThemeData theme, CartItem item) {
    final cs = theme.colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: 92,
        height: 92,
        color: cs.surfaceVariant.withOpacity(0.5),
        child: item.imageUrl != null && item.imageUrl!.trim().isNotEmpty
            ? Image.network(
                item.imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.room_service_outlined,
                  size: 42,
                  color: cs.onSurfaceVariant,
                ),
              )
            : Icon(
                Icons.room_service_outlined,
                size: 42,
                color: cs.onSurfaceVariant,
              ),
      ),
    );
  }

  Widget _buildPromoCard(BuildContext context, ThemeData theme) {
    final cs = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _panelDecoration(theme),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 58,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(
                    color: cs.surfaceVariant.withOpacity(0.28),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    'PROMO CODE',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: cs.onSurface.withOpacity(0.34),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 58,
                child: FilledButton(
                  onPressed: () => _showSoonSnackBar(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: cs.surfaceVariant.withOpacity(0.7),
                    foregroundColor: cs.onSurface.withOpacity(0.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text('APPLY'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          OutlinedButton(
            onPressed: () => _showSoonSnackBar(context),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
              side: BorderSide(color: cs.onSurface.withOpacity(0.28)),
            ),
            child: const Text('SEE PROMOS'),
          ),
        ],
      ),
    );
  }

  Widget _buildTableCard(
    BuildContext context,
    ThemeData theme,
    String tableLabel,
  ) {
    final cs = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: _panelDecoration(theme),
      child: Row(
        children: [
          Icon(Icons.table_restaurant_outlined, color: cs.onSurface),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              tableLabel,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckoutBar(
    BuildContext context,
    ThemeData theme,
    List<CartItem> items,
    int itemCount,
    double total,
  ) {
    final cs = theme.colorScheme;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: cs.surface,
          boxShadow: [
            BoxShadow(
              color: cs.shadow.withOpacity(0.08),
              blurRadius: 18,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Subtotal',
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Total (Prices are VAT inclusive)',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurface.withOpacity(0.58),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    _formatCurrency(total),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isPlacingOrder
                    ? null
                    : () => _placeOrder(context, items, total),
                style: FilledButton.styleFrom(
                  backgroundColor: cs.primary,
                  foregroundColor: cs.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: _isPlacingOrder
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Checkout${itemCount > 0 ? ' • $itemCount items' : ''}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: cs.onPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ),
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
            'Are you sure you want to clear all items from your cart?',
          ),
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
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Clear'),
            ),
          ],
        ),
      ),
    );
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
              context.go('/SignInPage');
            },
            child: const Text('Sign In'),
          ),
        ],
      ),
    );
  }

  Future<void> _placeOrder(
    BuildContext context,
    List<CartItem> items,
    double total,
  ) async {
    if (items.isEmpty) return;

    if (_userId == null) {
      _showSignInDialog(context);
      return;
    }

    final result = await showDialog<Map<String, String?>>(
      context: context,
      builder: (context) => _OrderCustomizationDialog(
        total: total,
        itemCount: items.fold(0, (sum, item) => sum + item.quantity),
      ),
    );

    if (result == null) return;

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

      await service.saveCart(
        storeId: widget.storeId,
        tableId: widget.tableId,
        userId: _userId!,
        items: [],
      );
      ref.read(cartProvider.notifier).clear();
      ref.read(currentOrderProvider.notifier).state = orderId;
      ref.invalidate(table_providers.tablesProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Order placed successfully! Order ID: ${orderId.substring(0, 8)}',
            ),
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

  void _showSoonSnackBar(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Promo support will be added soon.'),
      ),
    );
  }

  String _tableLabel(String rawTableId) {
    final normalized = rawTableId.trim();
    if (normalized.isEmpty) {
      return 'Table';
    }

    final compact = normalized.split('_').last.replaceAll('-', ' ').trim();
    if (compact.toLowerCase().startsWith('table')) {
      return compact[0].toUpperCase() + compact.substring(1);
    }

    return 'Table $compact';
  }
}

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
  void initState() {
    super.initState();
    _nameFocusNode = FocusNode();
    _notesFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    _nameFocusNode.dispose();
    _notesFocusNode.dispose();
    super.dispose();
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
    final cs = theme.colorScheme;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      padding: MediaQuery.of(context).viewInsets,
      child: SingleChildScrollView(
        child: AlertDialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
          contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          title: const Text('Order Details'),
          content: SizedBox(
            width: double.maxFinite,
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cs.primary.withOpacity(0.07),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${widget.itemCount} item${widget.itemCount == 1 ? '' : 's'} • ${_formatCurrency(widget.total)}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _nameController,
                    focusNode: _nameFocusNode,
                    decoration: InputDecoration(
                      labelText: 'Customer Name',
                      hintText: 'Enter your name',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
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
                    decoration: InputDecoration(
                      labelText: 'Special Notes',
                      hintText: 'Any special instructions or requests...',
                      prefixIcon: const Icon(Icons.note_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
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
            FilledButton(
              onPressed: _submit,
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text('Place Order'),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _QuantityButton extends StatelessWidget {
  const _QuantityButton({
    required this.icon,
    required this.onPressed,
  });

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(999),
      child: Ink(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: cs.primary,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 18, color: cs.onPrimary),
      ),
    );
  }
}

BoxDecoration _panelDecoration(ThemeData theme) {
  final cs = theme.colorScheme;
  return BoxDecoration(
    color: cs.surface,
    borderRadius: BorderRadius.circular(24),
    border: Border.all(color: cs.outline.withOpacity(0.1)),
    boxShadow: [
      BoxShadow(
        color: cs.shadow.withOpacity(0.08),
        blurRadius: 18,
        offset: const Offset(0, 10),
      ),
    ],
  );
}

String _formatCurrency(double value) {
  final decimalDigits = value == value.roundToDouble() ? 0 : 2;
  return 'EGP ${value.toStringAsFixed(decimalDigits)}';
}

final cartStreamProvider = StreamProvider.autoDispose
    .family<List<CartItem>, ({String storeId, String tableId, String userId})>(
        (ref, params) {
  final service = ref.watch(coffeeShopServiceProvider);
  return service.getCartStream(params.storeId, params.tableId, params.userId);
});
