// screens/menu_screen_v2.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../Widgets/adaptive_appbar.dart';
import 'models.dart';
import 'optimize_widgets.dart';
import 'providers.dart';

class MenuScreenV2 extends ConsumerStatefulWidget {
  final String storeId;
  final String tableId;

  const MenuScreenV2({
    super.key,
    required this.storeId,
    required this.tableId,
  });

  @override
  ConsumerState<MenuScreenV2> createState() => _MenuScreenV2State();
}

class _MenuScreenV2State extends ConsumerState<MenuScreenV2> {
  @override
  void initState() {
    super.initState();
    // Initialize store context
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.storeId.trim().isNotEmpty) {
        final storeAsync = ref.read(storeStreamProvider(widget.storeId));
        storeAsync.whenData((storeValue) {
          if (storeValue != null) {
            ref.read(currentStoreProvider.notifier).state = storeValue;
          }
        });
      }
      if (widget.tableId.trim().isNotEmpty) {
        ref.read(currentTableProvider.notifier).state = widget.tableId;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Validate storeId and tableId
    if (widget.storeId.trim().isEmpty || widget.tableId.trim().isEmpty) {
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
              error: (error, stackTrace) => Center(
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
              ),
            ),
          ),

          // Menu Items Grid
          Expanded(
            child: menuItems.when(
              data: (items) => items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.restaurant_menu,
                                size: 64,
                                color: theme.colorScheme.onSurface
                                    .withOpacity(0.3)),
                            const SizedBox(height: 16),
                            Text(
                              'No items available',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Menu items will appear here once they are added to your store.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurface
                                    .withOpacity(0.6),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: screenSize.width > 900
                            ? 4
                            : screenSize.width > 600
                                ? 2
                                : 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: screenSize.width > 600 ? 0.5 : 0.7,
                      ),
                      itemCount: items.length,
                      itemBuilder: (context, index) => MenuItemCardV2(
                        item: items[index],
                        onTap: () => _showItemDetails(context, items[index]),
                      ),
                    ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => Center(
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
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(String label, bool isSelected) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) async {
          // Find category ID by name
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
