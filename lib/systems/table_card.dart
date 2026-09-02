// table_card.dart
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import 'table_models.dart';

// TableCard widget
class TableCard extends StatelessWidget {
  final CoffeeShopTable table;
  final VoidCallback onTap;
  final VoidCallback onOrdersTap;

  const TableCard({
    super.key,
    required this.table,
    required this.onTap,
    required this.onOrdersTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context)!;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onOrdersTap,
        leading: _buildStatusIndicator(context),
        title: Text(
          l.tableWithNumber(table.tableNumber),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (table.capacity != null)
              Text(l.seatsLabel(table.capacity!)),
            if (table.location != null)
              Text(table.location!),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.more_vert),
          onPressed: onTap,
          tooltip: l.moreOptions,
        ),
      ),
    );
  }

  Widget _buildStatusIndicator(BuildContext context) {
    final color = _getStatusColor(context, table.status);
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }

  Color _getStatusColor(BuildContext context, String status) {
    switch (status) {
      case 'available':
        return Colors.green;
      case 'occupied':
        return Colors.orange;
      case 'reserved':
        return Colors.blue;
      case 'out_of_order':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}

// TableStatsCard widget
class TableStatsCard extends StatelessWidget {
  final Map<String, int> stats;

  const TableStatsCard({
    super.key,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final total = stats.values.fold(0, (sum, count) => sum + count);

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildStatItem(
              context,
              AppLocalizations.of(context)!.totalTables,
              total.toString(),
              Icons.table_restaurant,
            ),
            _buildStatItem(
              context,
              AppLocalizations.of(context)!.available,
              stats['available']?.toString() ?? '0',
              Icons.check_circle,
              color: Colors.green,
            ),
            _buildStatItem(
              context,
              AppLocalizations.of(context)!.occupied,
              stats['occupied']?.toString() ?? '0',
              Icons.person,
              color: Colors.orange,
            ),
            _buildStatItem(
              context,
              AppLocalizations.of(context)!.reserved,
              stats['reserved']?.toString() ?? '0',
              Icons.event,
              color: Colors.blue,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    String label,
    String value,
    IconData icon, {
    Color? color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color ?? Theme.of(context).colorScheme.primary),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

// TableInfoCard widget
class TableInfoCard extends StatelessWidget {
  final CoffeeShopTable table;

  const TableInfoCard({
    super.key,
    required this.table,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l = AppLocalizations.of(context)!;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _buildInfoRow(
              context,
              l.tableNumberLabel,
              table.tableNumber,
              Icons.numbers,
            ),
            const Divider(),
            if (table.capacity != null)
              _buildInfoRow(
                context,
                l.capacity,
                l.seatsLabel(table.capacity!),
                Icons.people,
              ),
            const Divider(),
            _buildInfoRow(
              context,
              l.orderStatus,
              _getStatusLabel(context, table.status),
              _getStatusIcon(table.status),
              _getStatusColor(context, table.status),
            ),
            if (table.location != null) ...[
              const Divider(),
              _buildInfoRow(
                context,
                l.location,
                table.location!,
                Icons.location_on,
              ),
            ],
            if (table.notes != null && table.notes!.isNotEmpty) ...[
              const Divider(),
              _buildInfoRow(
                context,
                l.notes,
                table.notes!,
                Icons.notes,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    String label,
    String value,
    IconData icon, [
    Color? iconColor,
  ]) {
    return Row(
      children: [
        Icon(
          icon,
          color: iconColor ?? Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                ),
              ),
              Text(
                value,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _getStatusLabel(BuildContext context, String status) {
    final l = AppLocalizations.of(context)!;
    switch (status) {
      case 'available':
        return l.available;
      case 'occupied':
        return l.occupied;
      case 'reserved':
        return l.reserved;
      case 'out_of_order':
        return l.outOfOrder;
      default:
        return status;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'available':
        return Icons.check_circle;
      case 'occupied':
        return Icons.person;
      case 'reserved':
        return Icons.event;
      case 'out_of_order':
        return Icons.error;
      default:
        return Icons.info;
    }
  }

  Color _getStatusColor(BuildContext context, String status) {
    switch (status) {
      case 'available':
        return Colors.green;
      case 'occupied':
        return Colors.orange;
      case 'reserved':
        return Colors.blue;
      case 'out_of_order':
        return Colors.red;
      default:
        return Theme.of(context).colorScheme.primary;
    }
  }
}
