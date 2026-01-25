import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Store layout builder methods
/// Provides different layout options for displaying stores
mixin StoreLayoutsMixin {
  /// Build standard grid layout
  Widget buildStandardGridLayout(
    BuildContext context,
    WidgetRef ref,
    dynamic stores,
    Map<String, dynamic> categoryTheme,
    Function(BuildContext, WidgetRef, dynamic, Map<String, dynamic>, int)
        buildCard,
  ) {
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.75,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) => buildCard(
          context,
          ref,
          stores[index],
          categoryTheme,
          index,
        ),
        childCount: stores.length,
      ),
    );
  }

  /// Build hero layout (featured stores)
  Widget buildHeroLayout(
    BuildContext context,
    WidgetRef ref,
    dynamic stores,
    Map<String, dynamic> categoryTheme,
    Function(BuildContext, WidgetRef, dynamic, Map<String, dynamic>, int)
        buildCard,
  ) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: buildCard(
            context,
            ref,
            stores[index],
            categoryTheme,
            index,
          ),
        ),
        childCount: stores.length,
      ),
    );
  }

  /// Build carousel layout
  Widget buildCarouselLayout(
    BuildContext context,
    WidgetRef ref,
    dynamic stores,
    Map<String, dynamic> categoryTheme,
    Function(BuildContext, WidgetRef, dynamic, Map<String, dynamic>, int)
        buildCard,
  ) {
    return SliverToBoxAdapter(
      child: SizedBox(
        height: 300,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: stores.length,
          itemBuilder: (context, index) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: SizedBox(
              width: 200,
              child: buildCard(
                context,
                ref,
                stores[index],
                categoryTheme,
                index,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Build poster layout
  Widget buildPosterLayout(
    BuildContext context,
    WidgetRef ref,
    dynamic stores,
    Map<String, dynamic> categoryTheme,
    Function(BuildContext, WidgetRef, dynamic, Map<String, dynamic>, int)
        buildCard,
  ) {
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 0.6,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) => buildCard(
          context,
          ref,
          stores[index],
          categoryTheme,
          index,
        ),
        childCount: stores.length,
      ),
    );
  }

  /// Build masonry layout
  Widget buildMasonryLayout(
    BuildContext context,
    WidgetRef ref,
    dynamic stores,
    Map<String, dynamic> categoryTheme,
    Function(BuildContext, WidgetRef, dynamic, Map<String, dynamic>, int)
        buildCard,
  ) {
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.8,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) => buildCard(
          context,
          ref,
          stores[index],
          categoryTheme,
          index,
        ),
        childCount: stores.length,
      ),
    );
  }

  /// Build minimal layout
  Widget buildMinimalLayout(
    BuildContext context,
    WidgetRef ref,
    dynamic stores,
    Map<String, dynamic> categoryTheme,
    Function(BuildContext, WidgetRef, dynamic, Map<String, dynamic>, int)
        buildCard,
  ) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: buildCard(
            context,
            ref,
            stores[index],
            categoryTheme,
            index,
          ),
        ),
        childCount: stores.length,
      ),
    );
  }

  /// Build clean layout
  Widget buildCleanLayout(
    BuildContext context,
    WidgetRef ref,
    dynamic stores,
    Map<String, dynamic> categoryTheme,
    Function(BuildContext, WidgetRef, dynamic, Map<String, dynamic>, int)
        buildCard,
  ) {
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.7,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) => buildCard(
          context,
          ref,
          stores[index],
          categoryTheme,
          index,
        ),
        childCount: stores.length,
      ),
    );
  }

  /// Build utility layout
  Widget buildUtilityLayout(
    BuildContext context,
    WidgetRef ref,
    dynamic stores,
    Map<String, dynamic> categoryTheme,
    Function(BuildContext, WidgetRef, dynamic, Map<String, dynamic>, int)
        buildCard,
  ) {
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.65,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) => buildCard(
          context,
          ref,
          stores[index],
          categoryTheme,
          index,
        ),
        childCount: stores.length,
      ),
    );
  }

  /// Build playful layout
  Widget buildPlayfulLayout(
    BuildContext context,
    WidgetRef ref,
    dynamic stores,
    Map<String, dynamic> categoryTheme,
    Function(BuildContext, WidgetRef, dynamic, Map<String, dynamic>, int)
        buildCard,
  ) {
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.8,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) => buildCard(
          context,
          ref,
          stores[index],
          categoryTheme,
          index,
        ),
        childCount: stores.length,
      ),
    );
  }

  /// Build modern layout
  Widget buildModernLayout(
    BuildContext context,
    WidgetRef ref,
    dynamic stores,
    Map<String, dynamic> categoryTheme,
    Function(BuildContext, WidgetRef, dynamic, Map<String, dynamic>, int)
        buildCard,
  ) {
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.75,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) => buildCard(
          context,
          ref,
          stores[index],
          categoryTheme,
          index,
        ),
        childCount: stores.length,
      ),
    );
  }
}
