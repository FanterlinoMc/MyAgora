import 'package:Myagoraz/systems/components/menu_grid.dart';
import 'package:Myagoraz/systems/models.dart';
import 'package:Myagoraz/systems/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../discover_providers.dart';
import '../discover_top_ranks_provider.dart';

String _readableNameFromMap(Map<String, dynamic> data) {
  final raw = (data['businessName'] ??
          data['storeName'] ??
          data['name'] ??
          data['id'] ??
          data['storeId'] ??
          '')
      .toString();
  if (raw.isEmpty) return 'Store';
  if (raw.contains('_')) {
    final parts = raw.split('_');
    final last = parts.last;
    if (last.length <= 18) return last;
    return '${last.substring(0, 16)}..';
  }
  if (raw.length > 20 && RegExp(r'^[a-zA-Z0-9]+$').hasMatch(raw)) {
    return '${raw.substring(0, 16)}..';
  }
  return raw;
}

String _initials(String name) {
  if (name.isEmpty) return '';
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  final a = parts[0].substring(0, 1).toUpperCase();
  final b = parts[1].substring(0, 1).toUpperCase();
  return '$a$b';
}

void _openStorePreview(BuildContext context, Map<String, dynamic> data) {
  final photo = (data['photoUrl'] ?? data['profilePhoto'] ?? data['logo'] ?? '')
      .toString();
  final name = _readableNameFromMap(data);
  final rating = (data['averageRating'] as num?)?.toDouble() ?? 0.0;
  final excerpt =
      (data['shortDescription'] ?? data['description'] ?? data['tagline'] ?? '')
          .toString();

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  height: 6,
                  width: 60,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              if (photo.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(photo,
                      height: 160, width: double.infinity, fit: BoxFit.cover),
                ),
              const SizedBox(height: 12),
              Text(name,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Row(children: [
                const Icon(Icons.star, color: Colors.amber, size: 16),
                const SizedBox(width: 6),
                Text(rating > 0 ? rating.toStringAsFixed(1) : '—'),
              ]),
              if (excerpt.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(excerpt, style: Theme.of(context).textTheme.bodySmall),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Visit pressed for $name')));
                      },
                      child: const Text('Visit'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    },
  );
}

class DiscoverStoresGrid extends ConsumerWidget {
  final int columns;
  const DiscoverStoresGrid({this.columns = 2, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final category = ref.watch(selectedCategoryProvider);
    final storesAsync = ref.watch(browsingStoresProvider(category));
    final theme = Theme.of(context);
    final isSmallScreen = MediaQuery.of(context).size.width < 600;

    return storesAsync.when(
      data: (stores) {
        if (stores.isEmpty) {
          return _buildEmptyState(context, category ?? 'All');
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recommendation for you',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: isSmallScreen ? 2 : 7,
                childAspectRatio: 0.75,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: stores.length,
              itemBuilder: (context, index) {
                final store = stores[index];
                return _StoreGridItem(
                  store: store,
                  onTap: () => _openStorePreview(context, store),
                );
              },
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator.adaptive()),
      error: (err, stack) => _buildErrorState(context, ref, category),
    );
  }

  // ... (keeping helper builder methods for now or simplifying them if needed)
  Widget _buildEmptyState(BuildContext context, String category) {
    return const SizedBox.shrink();
  }

  Widget _buildErrorState(
      BuildContext context, WidgetRef ref, String? category) {
    return const SizedBox.shrink();
  }
}

class _StoreGridItem extends StatelessWidget {
  final Map<String, dynamic> store;
  final VoidCallback onTap;

  const _StoreGridItem({required this.store, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final photo =
        (store['photoUrl'] ?? store['profilePhoto'] ?? store['logo'] ?? '')
            .toString();
    final name = _readableNameFromMap(store);
    final rating = (store['averageRating'] as num?)?.toDouble() ?? 0.0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Prominent Image
            Expanded(
              flex: 4,
              child: photo.isNotEmpty
                  ? Image.network(
                      photo,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      color: theme.colorScheme.surfaceVariant,
                      child:
                          const Center(child: Icon(Icons.storefront_outlined)),
                    ),
            ),
            // Minimalist Info
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'STORE',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary.withOpacity(0.8),
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                        fontSize: 9,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.star_rounded,
                            color: Colors.amber[700], size: 14),
                        const SizedBox(width: 4),
                        Text(
                          rating > 0 ? rating.toStringAsFixed(1) : 'New',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
