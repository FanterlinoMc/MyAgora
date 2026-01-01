// screens/menu_screen_v2.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../Widgets/adaptive_appbar.dart';
import 'components/menu_grid.dart';
import 'models.dart';
import 'optimize_widgets.dart';
import 'providers.dart';

class MenuScreenV2 extends ConsumerStatefulWidget {
  final String storeId;
  final String tableId;
  final String? orderId;
  final String? qrToken;

  const MenuScreenV2({
    super.key,
    required this.storeId,
    required this.tableId,
    this.orderId,
    this.qrToken,
  });

  @override
  ConsumerState<MenuScreenV2> createState() => _MenuScreenV2State();
}

class _MenuScreenV2State extends ConsumerState<MenuScreenV2> {
  @override
  void initState() {
    super.initState();
    debugPrint(
        'MenuScreenV2 initState - storeId: ${widget.storeId}, tableId: ${widget.tableId}');

    // Initialize store context
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        if (widget.storeId.trim().isNotEmpty) {
          debugPrint(
              'MenuScreenV2 - Setting currentStore for: ${widget.storeId}');
          final storeAsync = ref.read(storeStreamProvider(widget.storeId));
          storeAsync.whenData((storeValue) {
            if (storeValue != null && mounted) {
              ref.read(currentStoreProvider.notifier).state = storeValue;
            }
          });
        }
        if (widget.tableId.trim().isNotEmpty) {
          debugPrint('MenuScreenV2 - Setting currentTable: ${widget.tableId}');
          ref.read(currentTableProvider.notifier).state = widget.tableId;
          // If we have a reserved orderId passed via deep link, set it in provider
          if (widget.orderId != null && widget.orderId!.isNotEmpty) {
            debugPrint(
                'MenuScreenV2 - Setting currentOrder: ${widget.orderId}');
            ref.read(currentOrderProvider.notifier).state = widget.orderId;
          }
        }
      } catch (e, stack) {
        debugPrint('MenuScreenV2 initState error: $e\n$stack');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    debugPrint(
        'MenuScreenV2 build - storeId: ${widget.storeId}, tableId: ${widget.tableId}');

    // Validate storeId and tableId
    if (widget.storeId.trim().isEmpty || widget.tableId.trim().isEmpty) {
      debugPrint(
          'MenuScreenV2 - Invalid parameters! storeId empty: ${widget.storeId.isEmpty}, tableId empty: ${widget.tableId.isEmpty}');
      return Scaffold(
        appBar: AppBar(title: const Text('Menu')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline,
                  size: 64, color: theme.colorScheme.error),
              const SizedBox(height: 16),
              Text(
                'Invalid menu link',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                'Store or table information is missing',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.go('/'),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    final categories = ref.watch(menuCategoriesProvider(widget.storeId));
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final menuItems = ref.watch(
      selectedCategory == null
          ? menuItemsProvider(widget.storeId)
          : menuItemsByCategoryProvider(
              (storeId: widget.storeId, categoryId: selectedCategory)),
    );
    final cart = ref.watch(cartProvider);
    final screenSize = MediaQuery.of(context).size;
    final columns = _calculateCrossAxisCount(screenSize.width);
    final aspect = _calculateChildAspectRatio(screenSize.width);

    return Scaffold(
      appBar: AdaptiveAppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Table ${widget.tableId.split('_').last}'),
            Text(
              ref.watch(currentStoreProvider)?.name ?? '',
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Badge(
              isLabelVisible: cart.isNotEmpty,
              label: Text(cart.length.toString()),
              child: const Icon(Icons.shopping_cart),
            ),
            onPressed: () => _navigateToCart(context),
          ),
        ],
      ),
      body: Column(
        children: [
          // Category Chips
          SizedBox(
            height: 60,
            child: categories.when(
              data: (categories) => categories.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          'No categories available',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                        ),
                      ),
                    )
                  : ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        _buildCategoryChip('All', selectedCategory == null),
                        ...categories.map((category) => _buildCategoryChip(
                            category.name, selectedCategory == category.id)),
                      ],
                    ),
              loading: () => SizedBox.fromSize(),
              error: (error, stackTrace) {
                debugPrint(
                    'MenuScreenV2 - Categories error: $error\n$stackTrace');
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.error,
                            color: theme.colorScheme.error, size: 24),
                        const SizedBox(height: 8),
                        Text(
                          'Failed to load categories',
                          style: theme.textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // Menu Items Grid
          Expanded(
            child: menuItems.when(
              data: (items) => MenuGrid(
                items: items,
                onItemTap: (item) => _showItemDetails(context, item),
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) {
                debugPrint(
                    'MenuScreenV2 - Menu items error: $error\n$stackTrace');
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error_outline,
                            size: 64, color: theme.colorScheme.error),
                        const SizedBox(height: 16),
                        Text(
                          'Failed to load menu',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          error.toString(),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.6),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton.icon(
                          onPressed: () {
                            // Refresh the providers
                            ref.invalidate(menuItemsProvider(widget.storeId));
                            ref.invalidate(
                                menuCategoriesProvider(widget.storeId));
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(String label, bool isSelected) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
              color: isSelected
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.onSurface),
        ),
        selected: isSelected,
        selectedColor: theme.colorScheme.primary,
        backgroundColor: theme.colorScheme.surfaceVariant.withOpacity(0.6),
        side: BorderSide.none,
        elevation: isSelected ? 4 : 0,
        onSelected: (_) async {
          final categoriesAsync =
              ref.read(menuCategoriesProvider(widget.storeId));
          final categories = categoriesAsync.value;
          if (categories != null && label != 'All') {
            final category = categories.firstWhere(
              (cat) => cat.name.toLowerCase() == label.toLowerCase(),
              orElse: () => categories.first,
            );
            ref.read(selectedCategoryProvider.notifier).state = category.id;
          } else {
            ref.read(selectedCategoryProvider.notifier).state = null;
          }
        },
      ),
    );
  }

  int _calculateCrossAxisCount(double width) {
    if (width >= 1400) return 6;
    if (width >= 1100) return 5;
    if (width >= 900) return 4;
    if (width >= 720) return 3;
    if (width >= 600) return 2;
    if (width >= 400) return 2;
    // Mobile phones: show two columns for better density on modern phones
    return 2;
  }

  double _calculateChildAspectRatio(double width) {
    if (width >= 1100) return 0.85;
    if (width >= 900) return 0.9;
    if (width >= 720) return 0.85;
    if (width >= 600) return 0.95;
    // Narrow/mobile: taller cards
    return 2;
  }

  void _navigateToCart(BuildContext context) {
    context.push(
        '/cloudehub/cart?storeId=${widget.storeId}&tableId=${widget.tableId}');
  }

  void _showItemDetails(BuildContext context, MenuItem item) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => ItemDetailsBottomSheet(
        item: item,
        storeId: widget.storeId,
        tableId: widget.tableId,
        onAddToCart: (cartItem) {
          ref.read(cartProvider.notifier).addItem(cartItem);
        },
      ),
    );
  }
}
