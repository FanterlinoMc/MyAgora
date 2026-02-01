import 'package:Myagoraz/systems/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'components/category_pills.dart';
import 'components/stores_grid.dart';
import 'components/top_ranks_section.dart';

class DiscoverPage extends ConsumerWidget {
  const DiscoverPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scroll = ScrollController();
    final theme = Theme.of(context);
    final category = ref.watch(selectedCategoryProvider);
    final isSmallScreen = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      backgroundColor: theme.colorScheme.background,
      body: CustomScrollView(
        controller: scroll,
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Compact Premium Header
          SliverAppBar(
            automaticallyImplyLeading: false,
            expandedHeight: isSmallScreen ? 80 : 100,
            floating: true,
            pinned: false,
            backgroundColor: theme.colorScheme.background,
            elevation: 0,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isSmallScreen ? 16.0 : 20.0,
                  vertical: isSmallScreen ? 8.0 : 12.0,
                ),
                alignment: Alignment.bottomLeft,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Agora Explore',
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onBackground,
                        letterSpacing: -0.5,
                        fontSize: isSmallScreen ? 24 : 32,
                      ),
                    ),
                    SizedBox(height: isSmallScreen ? 2 : 4),
                    Text(
                      'Handpicked stores & live rankings',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onBackground.withOpacity(0.6),
                        fontWeight: FontWeight.w500,
                        fontSize: isSmallScreen ? 12 : 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              IconButton(
                onPressed: () {},
                icon: Icon(
                  Icons.search_rounded,
                  size: isSmallScreen ? 20 : 24,
                ),
                style: IconButton.styleFrom(
                  backgroundColor:
                      theme.colorScheme.surfaceVariant.withOpacity(0.5),
                  padding: EdgeInsets.all(isSmallScreen ? 8 : 12),
                ),
              ),
              SizedBox(width: isSmallScreen ? 6 : 8),
              IconButton(
                onPressed: () {},
                icon: Icon(
                  Icons.tune_rounded,
                  size: isSmallScreen ? 20 : 24,
                ),
                style: IconButton.styleFrom(
                  backgroundColor:
                      theme.colorScheme.surfaceVariant.withOpacity(0.5),
                  padding: EdgeInsets.all(isSmallScreen ? 8 : 12),
                ),
              ),
              SizedBox(width: isSmallScreen ? 12 : 16),
            ],
          ),

          // Category Selector - More compact
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(
                vertical: isSmallScreen ? 4.0 : 8.0,
              ),
              child: const CategoryPills(),
            ),
          ),

          // Leaderboard / Top Ranks Section - Cleaner container
          SliverToBoxAdapter(
            child: Container(
              margin: EdgeInsets.fromLTRB(
                isSmallScreen ? 12 : 16,
                isSmallScreen ? 8 : 12,
                isSmallScreen ? 12 : 16,
                isSmallScreen ? 8 : 12,
              ),
              padding: EdgeInsets.all(isSmallScreen ? 8 : 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(isSmallScreen ? 16 : 20),
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary.withOpacity(0.08),
                    theme.colorScheme.secondary.withOpacity(0.04),
                  ],
                ),
                border: Border.all(
                  color: theme.colorScheme.outline.withOpacity(0.1),
                  width: 1,
                ),
              ),
              child: const TopRanksSection(limit: 5),
            ),
          ),

          // Recommendation Grid - Better spacing
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(
                top: isSmallScreen ? 12.0 : 20.0,
                bottom: isSmallScreen ? 24.0 : 40.0,
              ),
              child: const DiscoverStoresGrid(),
            ),
          ),
        ],
      ),
    );
  }
}
