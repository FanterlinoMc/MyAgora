import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../Widgets/adaptive_appbar.dart';
import 'providers.dart';
import 'providerstable_providers.dart';
import 'table_card.dart';
import 'table_models.dart';

class TablePageV2 extends ConsumerStatefulWidget {
  final String tableId;
  final String storeId;

  const TablePageV2({
    super.key,
    required this.tableId,
    required this.storeId,
  });

  @override
  ConsumerState<TablePageV2> createState() => _TablePageV2State();
}

class _TablePageV2State extends ConsumerState<TablePageV2> {
  bool _hasRedirected = false;

  @override
  void initState() {
    super.initState();
    _initializeCacheAndRedirect();
  }

  Future<void> _initializeCacheAndRedirect() async {
    if (!_hasRedirected && mounted) {
      _hasRedirected = true;

      // Set current table
      ref.read(currentTableProvider.notifier).state = widget.tableId;

      // Reserve an order for this table so we have an orderId across the flow.
      // This creates a lightweight "open" order and marks the table occupied.
      String? reservedOrderId;
      try {
        final service = ref.read(coffeeShopServiceProvider);
        // No authenticated customer id in public table flow; pass empty userId
        reservedOrderId = await service.reserveOrderForTable(
          storeId: widget.storeId,
          tableId: widget.tableId,
          userId: '',
        );
      } catch (_) {
        // If reservation fails, continue without an orderId.
        reservedOrderId = null;
      }

      // Initialize cache
      // TODO: Implement CloudeHubCacheService if needed
      // await CloudeHubCacheService.initialize(
      //   storeId: widget.storeId,
      //   tableId: widget.tableId,
      // );

      // Short delay for smooth UX
      await Future.delayed(const Duration(milliseconds: 500));

      if (mounted) {
        // Use pushReplacement with full URL to preserve query parameters
        final menuUrl = Uri(
          path: '/cloudehub/menu',
          queryParameters: {
            'tableId': widget.tableId,
            'storeId': widget.storeId,
          },
        ).toString();
        // Pass reserved orderId via extras so MenuScreen can pick it up
        context.pushReplacement(menuUrl, extra: {
          'tableId': widget.tableId,
          'storeId': widget.storeId,
          if (reservedOrderId != null) 'orderId': reservedOrderId,
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (widget.storeId.trim().isEmpty || widget.tableId.trim().isEmpty) {
      return Scaffold(
        backgroundColor: theme.colorScheme.surface,
        appBar: AppBar(
          title: const Text('Invalid Table'),
          automaticallyImplyLeading: false,
        ),
        body: _buildErrorState(
          context,
          'Invalid Link',
          'Missing store or table identifier. Please scan the QR code again.',
        ),
      );
    }
    final tableAsync = ref.watch(
      tableProvider(widget.tableId),
    );

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AdaptiveAppBar(
        title: const Text('Table Loading...'),
        // automaticallyImplyLeading: false,
      ),
      body: tableAsync.when(
        data: (CoffeeShopTable? table) {
          if (table == null) {
            return _buildErrorState(
              context,
              'Table Not Found',
              'This table may have been removed or the link is invalid.',
            );
          }

          return _buildTableInfo(context, table);
        },
        loading: () => _buildLoadingState(context),
        error: (error, stack) => _buildErrorState(
          context,
          'Connection Error',
          'Unable to load table information. Please check your connection.',
        ),
      ),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 20),
          Text(
            'Loading menu...',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String title, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Go Back'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTableInfo(BuildContext context, CoffeeShopTable table) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Welcome Card
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(
                    Icons.table_restaurant,
                    size: 64,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Welcome to Table ${table.tableNumber}',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Scan this table\'s QR code to order',
                    style: Theme.of(context).textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Table Information
          SizedBox(height: 150, child: TableInfoCard(table: table)),

          const SizedBox(height: 32),

          // Loading Indicator for Menu Redirection
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(
                  'Redirecting to menu...',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  'Please wait a moment',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.6),
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
