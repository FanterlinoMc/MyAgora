import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Widgets/card.dart';
import '../../Widgets/text_styles.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/streams_providers.dart';

// ResponsiveCardGrid and ResponsiveCard widgets
class ResponsiveCardGrid extends StatelessWidget {
  final List<Widget> cards;
  final double minCardWidth;
  final double cardSpacing;

  const ResponsiveCardGrid({
    super.key,
    required this.cards,
    this.minCardWidth = 220,
    this.cardSpacing = 16,
  });

  int _calculateColumnCount(double width) {
    if (width >= 1200) return 4;
    if (width >= 800) return 3;
    if (width >= 600) return 2;
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final columns = _calculateColumnCount(size.width);
    return LayoutBuilder(
      builder: (context, constraints) {
        return CustomScrollView(
          slivers: [
            SliverPadding(
              padding: EdgeInsets.all(cardSpacing),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent:
                      MediaQuery.of(context).size.width < 400 ? 220 : 225.0,
                  mainAxisSpacing:
                      MediaQuery.of(context).size.width < 400 ? 4 : 10.0,
                  crossAxisSpacing:
                      MediaQuery.of(context).size.width < 400 ? 4 : 10.0,
                  childAspectRatio:
                      MediaQuery.of(context).size.width < 400 ? 0.58 : 0.74,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) => CloudCard(
                    child: cards[index],
                  ),
                  childCount: cards.length,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class Categories extends StatelessWidget {
  // final String cateName;
  const Categories({
    super.key,
    //  required this.cateName,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      final getCategroy = ref.watch(getCategroise);
      final router = ref.read(cacheState);
      final size = MediaQuery.of(context).size;
      final isSmall = size.width < 400;

      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: getCategroy.when(
            data: (QuerySnapshot value) {
              if (value.docs.isEmpty) {
                return Center(
                  child: Text(
                    "there's no stores in this category yet",
                    style: bodyMedium.copyWith(
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                );
              } else {
                return ResponsiveCardGrid(
                  cards: List.generate(value.docs.length, (index) {
                    final data =
                        value.docs[index].data() as Map<String, dynamic>;
                    return Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (data['photoUrl'] != null)
                              Expanded(
                                flex: 6,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(
                                    data['photoUrl'],
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                    height: 200,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 8),
                            Expanded(
                              child: Text(
                                data['businessName'] ?? 'Business Name',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(fontWeight: FontWeight.bold),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Expanded(
                              child: Text(
                                data['city'] ?? '',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withValues(alpha: 0.6)),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ]),
                    );
                  }),
                );
              }
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (value, stack) {
              return const _ErrorView();
            }),
      );
    });
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 48,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 16),
          Text(
            'Something went wrong',
            style: headingMedium,
          ),
          TextButton(
            onPressed: () {
              // Add refresh logic
            },
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }
}
