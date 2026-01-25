import 'package:Myagoraz/systems/components/menu_grid.dart';
import 'package:Myagoraz/systems/models.dart';
import 'package:Myagoraz/systems/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
    final rankingsAsync = ref.watch(topRanksWithStoreProvider(category));

    return rankingsAsync.when(
      data: (rankingState) {
        // Handle loading state
        if (rankingState.isLoading) {
          return Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Loading stores...',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.5))),
                const SizedBox(height: 12),
                SizedBox(
                  height: 180,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator.adaptive(
                            valueColor: AlwaysStoppedAnimation(
                                Theme.of(context).colorScheme.primary)),
                        const SizedBox(height: 12),
                        Text('Fetching stores in $category...',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withOpacity(0.6))),
                      ],
                    ),
                  ),
                )
              ],
            ),
          );
        }

        // Handle error state
        if (rankingState.isError) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.error_outline,
                        color: Theme.of(context).colorScheme.error, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('Unable to load stores',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context).colorScheme.error)),
                    )
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'There was an issue loading stores for "$category". Please try again.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.6)),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () =>
                      ref.refresh(topRanksWithStoreProvider(category)),
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        // Handle empty state
        if (rankingState.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.store_outlined,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.5),
                        size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text('No stores yet',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withOpacity(0.7)))),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Be the first store in "$category"! Join now and get ranked.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.6)),
                ),
              ],
            ),
          );
        }

        // Data state: render grid using MenuGrid
        final rawItems = rankingState.items;
        if (rawItems.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.store_outlined,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.5),
                        size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text('No stores in this category',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurface
                                        .withOpacity(0.7)))),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Stores in "$category" will appear here once they receive their first reviews.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.6)),
                ),
              ],
            ),
          );
        }

        // Convert raw maps into MenuItem instances for MenuGrid
        final menuItems = rawItems
            .map<MenuItem>(
                (m) => MenuItem.fromMap(Map<String, dynamic>.from(m)))
            .toList();

        return MenuGrid(
          items: menuItems,
          onItemTap: (mi) => _openStorePreview(context, mi.toMap()),
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
        );
      },
      loading: () => const SizedBox(
          height: 180,
          child: Center(child: CircularProgressIndicator.adaptive())),
      error: (err, stack) => Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Failed to load stores',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.error)),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () => ref.refresh(topRanksWithStoreProvider(category)),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
