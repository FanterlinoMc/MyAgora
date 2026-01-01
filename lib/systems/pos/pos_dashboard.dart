import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models.dart';
import '../providerstable_providers.dart';

/// POS Analytics Dashboard - Real-time KPIs and performance metrics
class POSAnalyticsDashboard extends ConsumerWidget {
  const POSAnalyticsDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final statsAsync = ref.watch(tableStatsProvider);
    final prioritiesAsync = ref.watch(tablePrioritiesProvider);

    return Material(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Overview Stats
            Text(
              'POS Performance',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            statsAsync.when(
              data: (stats) => GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                children: [
                  _buildStatCard(
                    context,
                    'Active Tables',
                    '${stats['occupied'] ?? 0}',
                    Icons.table_restaurant,
                    Colors.blue,
                  ),
                  _buildStatCard(
                    context,
                    'Available',
                    '${stats['available'] ?? 0}',
                    Icons.check_circle,
                    Colors.green,
                  ),
                  _buildStatCard(
                    context,
                    'Reserved',
                    '${stats['reserved'] ?? 0}',
                    Icons.event_available,
                    Colors.orange,
                  ),
                  _buildStatCard(
                    context,
                    'Out of Order',
                    '${stats['out_of_order'] ?? 0}',
                    Icons.error,
                    Colors.red,
                  ),
                ],
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(
                child: Text('Error loading stats: $error'),
              ),
            ),
            const SizedBox(height: 24),

            // Priority Alert Summary
            Text(
              'Priority Tables',
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            prioritiesAsync.when(
              data: (priorities) {
                final urgent =
                    priorities.where((p) => p.priority == PriorityLevel.urgent);
                final high =
                    priorities.where((p) => p.priority == PriorityLevel.high);
                final medium =
                    priorities.where((p) => p.priority == PriorityLevel.medium);

                return Column(
                  children: [
                    if (urgent.isNotEmpty)
                      _buildPrioritySection(
                        context,
                        'Urgent',
                        urgent.toList(),
                        Colors.red,
                      ),
                    if (high.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _buildPrioritySection(
                        context,
                        'High Priority',
                        high.toList(),
                        Colors.orange,
                      ),
                    ],
                    if (medium.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _buildPrioritySection(
                        context,
                        'Medium',
                        medium.toList(),
                        Colors.amber,
                      ),
                    ],
                    if (urgent.isEmpty && high.isEmpty && medium.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.green.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.check_circle, color: Colors.green),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'All tables running smoothly',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(
                child: Text('Error loading priorities: $error'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    final theme = Theme.of(context);
    return Card(
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, size: 32, color: color),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrioritySection(
    BuildContext context,
    String title,
    List<TablePriority> tables,
    Color color,
  ) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${tables.length}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...tables.map((p) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Table ${p.table.tableNumber}',
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    '${p.waitingTime?.inMinutes ?? 0}m waiting • ${p.activeOrdersCount} order${p.activeOrdersCount != 1 ? 's' : ''}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
