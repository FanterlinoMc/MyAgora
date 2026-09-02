import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../Widgets/adaptive_appbar.dart';
import '../l10n/app_localizations.dart';
import 'models.dart';
import 'providers.dart';

class InStoreOrderPage extends ConsumerWidget {
  const InStoreOrderPage({
    super.key,
    required this.orderId,
    required this.storeId,
    required this.tableId,
  });

  final String orderId;
  final String storeId;
  final String tableId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context)!;

    if (orderId.trim().isEmpty) {
      return Scaffold(
        backgroundColor: theme.colorScheme.surface,
        appBar: AdaptiveAppBar(title: Text(l.inStoreOrder)),
        body: Center(
          child: Text(
            l.orderInformationIsMissing,
            style: theme.textTheme.titleMedium,
          ),
        ),
      );
    }

    final orderAsync = ref.watch(orderStreamProvider(orderId));
    final storeAsync = ref.watch(storeStreamProvider(storeId));
    final orderLabel =
        orderId.length > 8 ? l.orderLabelWithNumber(orderId.substring(0, 8)) : l.inStoreOrder;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AdaptiveAppBar(
        title: Text(orderLabel),
      ),
      body: orderAsync.when(
        data: (order) {
          if (order == null) {
            return _buildEmptyState(context);
          }
          return _OrderContent(
            order: order,
            storeId: storeId,
            tableId: tableId,
            store: storeAsync.asData?.value,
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
                  size: 56,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 12),
                Text(
                  l.couldNotLoadThisOrder,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 56,
              color: theme.colorScheme.onSurface.withOpacity(0.35),
            ),
            const SizedBox(height: 12),
            Text(
              l.thisOrderIsNoLongerAvailable,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => context.go(
                Uri(
                  path: '/cloudehub/menu',
                  queryParameters: {
                    'storeId': storeId,
                    'tableId': tableId,
                    'orderId': orderId,
                  },
                ).toString(),
              ),
              child: Text(l.backToMenu),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderContent extends StatelessWidget {
  const _OrderContent({
    required this.order,
    required this.storeId,
    required this.tableId,
    required this.store,
  });

  final Order order;
  final String storeId;
  final String tableId;
  final CoffeeShop? store;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context)!;
    final statusLabel = _statusText(l, order.status);
    final tableLabel = _tableLabel(tableId, l);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        _buildHeroCard(context, theme, l, statusLabel, tableLabel),
        if (_isCancelled(order.status)) ...[
          const SizedBox(height: 16),
          _buildCancelledBanner(context, theme),
        ],
        const SizedBox(height: 28),
        _SectionHeading(title: l.orderStatus),
        const SizedBox(height: 12),
        _StatusTimelineCard(order: order),
        const SizedBox(height: 28),
        const _SectionHeading(title: 'Order Details'),
        const SizedBox(height: 12),
        _OrderDetailsCard(
          order: order,
          store: store,
          statusLabel: statusLabel,
          tableLabel: tableLabel,
        ),
        const SizedBox(height: 28),
        const _SectionHeading(title: 'Order Items'),
        const SizedBox(height: 12),
        _OrderItemsCard(order: order),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: () => context.go(
            Uri(
              path: '/cloudehub/menu',
              queryParameters: {
                'storeId': storeId,
                'tableId': tableId,
                'orderId': order.id,
              },
            ).toString(),
          ),
          icon: const Icon(Icons.restaurant_menu),
          label: Text(l.addMoreItems),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroCard(
    BuildContext context,
    ThemeData theme,
    AppLocalizations l,
    String statusLabel,
    String tableLabel,
  ) {
    final cs = theme.colorScheme;
    final orderNumber = order.id.length > 8 ? order.id.substring(0, 8) : order.id;
    final promised = DateFormat('HH:mm').format(_promisedTime(order));
    final createdLabel = DateFormat('EEE, d MMM • h:mm a').format(order.createdAt);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            cs.primary,
            Color.lerp(cs.primary, cs.surface, 0.24) ?? cs.primary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: cs.primary.withOpacity(0.2),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Order #$orderNumber',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: cs.onPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              _HeroPill(label: tableLabel),
              _StatusChip(status: order.status),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            store?.name.trim().isNotEmpty == true ? store!.name : l.inStoreOrder,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: cs.onPrimary.withOpacity(0.9),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            createdLabel,
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onPrimary.withOpacity(0.72),
            ),
          ),
          if (order.customerName != null && order.customerName!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              order.customerName!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: cs.onPrimary.withOpacity(0.88),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: cs.shadow.withOpacity(0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'PROMISED TIME',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: cs.primary.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: cs.primary.withOpacity(0.18)),
                  ),
                  child: Text(
                    promised,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.w800,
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

  Widget _buildCancelledBanner(BuildContext context, ThemeData theme) {
    final cs = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.error.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.error.withOpacity(0.16)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: cs.error),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'This order has been cancelled. Please speak with the team if you need help.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: cs.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusTimelineCard extends StatelessWidget {
  const _StatusTimelineCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stages = _timelineStages();
    final activeIndex = _stageIndex(order.status);
    final doneAll = order.status.trim().toLowerCase() == 'completed';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
      decoration: _sectionDecoration(theme),
      child: Column(
        children: [
          for (int i = 0; i < stages.length; i++)
            _TimelineStageTile(
              label: stages[i],
              timeLabel: _stageTimeLabel(order, i, activeIndex),
              isComplete: i < activeIndex || (doneAll && i == activeIndex),
              isCurrent: !doneAll && i == activeIndex,
              isLast: i == stages.length - 1,
            ),
          const Divider(height: 24),
          Row(
            children: [
              Text(
                'RATE THIS ORDER',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              ...List.generate(
                5,
                (index) => IconButton(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Ratings will be available soon.'),
                    ),
                  ),
                  icon: Icon(
                    Icons.star_border_rounded,
                    color: theme.colorScheme.onSurface.withOpacity(0.42),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OrderDetailsCard extends StatelessWidget {
  const _OrderDetailsCard({
    required this.order,
    required this.store,
    required this.statusLabel,
    required this.tableLabel,
  });

  final Order order;
  final CoffeeShop? store;
  final String statusLabel;
  final String tableLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = <Widget>[
      _DetailRow(label: 'Branch Name', value: store?.name ?? 'Store'),
      if (store?.address?.trim().isNotEmpty == true) ...[
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () => _openStoreInGoogleMaps(context, store),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text('OPEN IN GOOGLE MAPS'),
          ),
        ),
      ],
      const SizedBox(height: 14),
      _DetailRow(label: 'Order Type', value: 'Eat In'),
      const SizedBox(height: 14),
      _DetailRow(label: 'Table Number', value: tableLabel.replaceFirst('Table ', '')),
      const SizedBox(height: 14),
      _DetailRow(label: 'Order Status', value: statusLabel),
    ];

    if (order.waiterName != null && order.waiterName!.trim().isNotEmpty) {
      rows.add(const SizedBox(height: 14));
      rows.add(_DetailRow(label: 'Waiter', value: order.waiterName!));
    }

    if (order.notes != null && order.notes!.trim().isNotEmpty) {
      rows.add(const SizedBox(height: 18));
      rows.add(
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceVariant.withOpacity(0.32),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            order.notes!,
            style: theme.textTheme.bodyMedium,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _sectionDecoration(theme),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: rows,
      ),
    );
  }
}

class _OrderItemsCard extends StatelessWidget {
  const _OrderItemsCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _sectionDecoration(theme),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'ITEMS & QUANTITY',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                'PRICE',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final item in order.items) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${item.name} x${item.quantity}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (item.customizations != null &&
                          item.customizations!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          item.customizations!.entries
                              .map((entry) => entry.value)
                              .join(' • '),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurface.withOpacity(0.58),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _formatCurrency(item.total),
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          const Divider(height: 22),
          Row(
            children: [
              Text(
                'Total:',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                _formatCurrency(order.total),
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimelineStageTile extends StatelessWidget {
  const _TimelineStageTile({
    required this.label,
    required this.timeLabel,
    required this.isComplete,
    required this.isCurrent,
    required this.isLast,
  });

  final String label;
  final String timeLabel;
  final bool isComplete;
  final bool isCurrent;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final activeColor = cs.primary;
    final lineColor = (isComplete || isCurrent)
        ? activeColor.withOpacity(0.26)
        : cs.outline.withOpacity(0.22);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 66,
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              timeLabel,
              textAlign: TextAlign.left,
              style: theme.textTheme.bodySmall?.copyWith(
                color: timeLabel.isEmpty
                    ? Colors.transparent
                    : cs.onSurface.withOpacity(0.72),
                height: 1.4,
              ),
            ),
          ),
        ),
        SizedBox(
          width: 30,
          child: Column(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: isComplete
                      ? activeColor
                      : isCurrent
                          ? activeColor.withOpacity(0.16)
                          : cs.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isCurrent || isComplete
                        ? activeColor
                        : cs.outline.withOpacity(0.32),
                    width: 1.5,
                  ),
                  boxShadow: isCurrent
                      ? [
                          BoxShadow(
                            color: activeColor.withOpacity(0.18),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ]
                      : null,
                ),
                child: isComplete
                    ? const Icon(Icons.check, size: 12, color: Colors.white)
                    : null,
              ),
              if (!isLast)
                Container(
                  width: 2,
                  height: 38,
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  color: lineColor,
                ),
            ],
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Text(
              label,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight:
                    isComplete || isCurrent ? FontWeight.w700 : FontWeight.w500,
                color: isComplete || isCurrent
                    ? cs.onSurface
                    : cs.onSurface.withOpacity(0.36),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label.toUpperCase(),
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.titleMedium?.copyWith(
              color: cs.onSurface.withOpacity(0.88),
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title.toUpperCase(),
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context)!;
    final color = _statusColor(theme, status);
    final label = _statusText(l, status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.18)),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

BoxDecoration _sectionDecoration(ThemeData theme) {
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

Future<void> _openStoreInGoogleMaps(BuildContext context, CoffeeShop? store) async {
  final address = store?.address?.trim();
  if (address == null || address.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Store location is unavailable.')),
    );
    return;
  }

  final uri = Uri.https(
    'www.google.com',
    '/maps/search/',
    {'api': '1', 'query': address},
  );

  final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!launched && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open Google Maps.')),
    );
  }
}

List<String> _timelineStages() => const [
      'Sent to Branch',
      'Order Received',
      'In Kitchen',
      'Ready For Collection',
      'Collected',
    ];

int _stageIndex(String status) {
  switch (status.trim().toLowerCase()) {
    case 'preparing':
      return 2;
    case 'ready':
      return 3;
    case 'completed':
      return 4;
    case 'cancelled':
      return 1;
    case 'pending':
    default:
      return 1;
  }
}

String _stageTimeLabel(Order order, int stageIndex, int activeIndex) {
  final formatter = DateFormat('h:mm\na');
  if (stageIndex == 0) {
    return formatter.format(order.createdAt);
  }

  if (stageIndex == activeIndex) {
    return formatter.format(order.updatedAt ?? order.createdAt);
  }

  return '';
}

DateTime _promisedTime(Order order) => order.createdAt.add(const Duration(minutes: 25));

bool _isCancelled(String status) => status.trim().toLowerCase() == 'cancelled';

Color _statusColor(ThemeData theme, String status) {
  switch (status.trim().toLowerCase()) {
    case 'preparing':
      return Colors.blue;
    case 'ready':
      return Colors.green;
    case 'completed':
      return Colors.grey.shade700;
    case 'cancelled':
      return theme.colorScheme.error;
    case 'pending':
    default:
      return Colors.orange;
  }
}

String _statusText(AppLocalizations l, String status) {
  switch (status.trim().toLowerCase()) {
    case 'preparing':
      return l.processing;
    case 'ready':
      return l.confirmed;
    case 'completed':
      return l.delivered;
    case 'cancelled':
      return l.cancelled;
    case 'pending':
    default:
      return l.processing;
  }
}

String _tableLabel(String tableId, AppLocalizations l) {
  final compact = tableId.split('_').last.replaceAll('-', ' ').trim();
  final value = compact.isEmpty ? tableId : compact;
  if (value.toLowerCase().startsWith('table')) {
    return value[0].toUpperCase() + value.substring(1);
  }
  return l.tableWithNumber(value);
}

String _formatCurrency(double value) {
  final digits = value == value.roundToDouble() ? 0 : 2;
  return 'EGP ${value.toStringAsFixed(digits)}';
}
