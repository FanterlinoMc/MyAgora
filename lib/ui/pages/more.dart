import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/card.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';

class More extends ConsumerStatefulWidget {
  const More({super.key});

  @override
  ConsumerState<More> createState() => _MoreState();
}

class _MoreState extends ConsumerState<More> with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // Enhanced responsive grid configuration for different designs
  double _getMaxCrossAxisExtent(double screenWidth, {String? layoutType}) {
    // Base configuration
    double baseExtent = 200;

    // Adjust based on screen size
    if (screenWidth < 400) {
      baseExtent = 200; // Very small screens - compact cards
    } else if (screenWidth < 600) {
      baseExtent = 200; // Medium phones
    } else if (screenWidth < 900) {
      baseExtent = 220; // Large phones/small tablets
    } else if (screenWidth < 1200) {
      baseExtent = 250; // Tablets
    } else {
      baseExtent = 280; // Desktop - larger cards
    }

    // Adjust based on layout type
    switch (layoutType) {
      case 'hero':
        return baseExtent * 1.2; // Hero cards are wider
      case 'poster':
        return baseExtent * 0.7; // Poster cards are narrower
      case 'masonry':
        return baseExtent * 0.9; // Masonry cards are slightly narrower
      case 'minimal':
        return baseExtent * 2.0; // Minimal cards are much wider
      case 'clean':
        return baseExtent * 1.1; // Clean cards are slightly wider
      case 'utility':
        return baseExtent * 0.95; // Utility cards are slightly narrower
      case 'playful':
        return baseExtent * 0.85; // Playful cards are narrower
      case 'modern':
        return baseExtent * 0.9; // Modern cards are slightly narrower
      default:
        return baseExtent; // Standard cards
    }
  }

  double _getMainAxisSpacing(double screenWidth, {String? layoutType}) {
    double baseSpacing = 8.0;

    // Adjust based on screen size
    if (screenWidth < 400) {
      baseSpacing = 4.0; // Tighter spacing on small screens
    } else if (screenWidth < 600) {
      baseSpacing = 6.0;
    } else if (screenWidth < 900) {
      baseSpacing = 8.0;
    } else if (screenWidth < 1200) {
      baseSpacing = 12.0;
    } else {
      baseSpacing = 16.0; // More spacing on desktop
    }

    // Adjust based on layout type
    switch (layoutType) {
      case 'hero':
        return baseSpacing * 1.5; // Hero layouts need more spacing
      case 'poster':
        return baseSpacing * 0.7; // Poster layouts need less spacing
      case 'masonry':
        return baseSpacing * 0.8; // Masonry layouts need less spacing
      case 'minimal':
        return baseSpacing * 1.0; // Minimal layouts need more spacing
      case 'clean':
        return baseSpacing * 1.1; // Clean layouts need slightly more spacing
      case 'utility':
        return baseSpacing * 0.9; // Utility layouts need less spacing
      case 'playful':
        return baseSpacing * 0.8; // Playful layouts need less spacing
      case 'modern':
        return baseSpacing * 0.9; // Modern layouts need less spacing
      default:
        return baseSpacing; // Standard spacing
    }
  }

  double _getCrossAxisSpacing(double screenWidth, {String? layoutType}) {
    double baseSpacing = 8.0;

    // Adjust based on screen size
    if (screenWidth < 400) {
      baseSpacing = 4.0; // Tighter spacing on small screens
    } else if (screenWidth < 600) {
      baseSpacing = 6.0;
    } else if (screenWidth < 900) {
      baseSpacing = 8.0;
    } else if (screenWidth < 1200) {
      baseSpacing = 12.0;
    } else {
      baseSpacing = 16.0; // More spacing on desktop
    }

    // Adjust based on layout type
    switch (layoutType) {
      case 'hero':
        return baseSpacing * 1.5; // Hero layouts need more spacing
      case 'poster':
        return baseSpacing * 0.6; // Poster layouts need less spacing
      case 'masonry':
        return baseSpacing * 0.8; // Masonry layouts need less spacing
      case 'minimal':
        return baseSpacing * 1.2; // Minimal layouts need more spacing
      case 'clean':
        return baseSpacing * 1.1; // Clean layouts need slightly more spacing
      case 'utility':
        return baseSpacing * 0.9; // Utility layouts need less spacing
      case 'playful':
        return baseSpacing * 0.8; // Playful layouts need less spacing
      case 'modern':
        return baseSpacing * 0.9; // Modern layouts need less spacing
      default:
        return baseSpacing; // Standard spacing
    }
  }

  double _getChildAspectRatio(double screenWidth, {String? layoutType}) {
    double baseRatio = 0.5;

    // Adjust based on screen size
    if (screenWidth < 400) {
      baseRatio = 0.70; // Taller cards on small screens
    } else if (screenWidth < 600) {
      baseRatio = 0.7; // Medium phones
    } else if (screenWidth < 900) {
      baseRatio = 0.75; // Large phones/small tablets
    } else if (screenWidth < 1200) {
      baseRatio = 0.8; // Tablets
    } else {
      baseRatio = 0.85; // Desktop - wider cards
    }

    // Adjust based on layout type
    switch (layoutType) {
      case 'hero':
        return baseRatio * 1.3; // Hero cards are much taller
      case 'poster':
        return baseRatio * 0.7; // Poster cards are much taller
      case 'masonry':
        return baseRatio * 0.8; // Masonry cards are taller
      case 'minimal':
        return baseRatio * 5.0; // Minimal cards are very wide
      case 'clean':
        return baseRatio * 1.1; // Clean cards are slightly taller
      case 'utility':
        return baseRatio * 1.2; // Utility cards are taller
      case 'playful':
        return baseRatio * 0.9; // Playful cards are slightly taller
      case 'modern':
        return baseRatio * 0.95; // Modern cards are slightly taller
      default:
        return baseRatio; // Standard ratio
    }
  }

  // Additional responsive helper methods for design adaptation
  double _getCardPadding(double screenWidth, {String? layoutType}) {
    double basePadding = 8.0;

    // Adjust based on screen size
    if (screenWidth < 400) {
      basePadding = 0.0; // Minimal padding on small screens
    } else if (screenWidth < 600) {
      basePadding = 6.0;
    } else if (screenWidth < 900) {
      basePadding = 8.0;
    } else if (screenWidth < 1200) {
      basePadding = 12.0;
    } else {
      basePadding = 16.0; // More padding on desktop
    }

    // Adjust based on layout type
    switch (layoutType) {
      case 'hero':
        return basePadding * 1.5; // Hero cards need more padding
      case 'poster':
        return basePadding * 0.5; // Poster cards need less padding
      case 'masonry':
        return basePadding * 0.8; // Masonry cards need less padding
      case 'minimal':
        return basePadding * 1.2; // Minimal cards need more padding
      case 'clean':
        return basePadding * 1.1; // Clean cards need slightly more padding
      case 'utility':
        return basePadding * 0.9; // Utility cards need less padding
      case 'playful':
        return basePadding * 0.8; // Playful cards need less padding
      case 'modern':
        return basePadding * 0.9; // Modern cards need less padding
      default:
        return basePadding; // Standard padding
    }
  }

  double _getCardBorderRadius(double screenWidth, {String? layoutType}) {
    double baseRadius = 16.0;

    // Adjust based on screen size
    if (screenWidth < 400) {
      baseRadius = 12.0; // Smaller radius on small screens
    } else if (screenWidth < 600) {
      baseRadius = 14.0;
    } else if (screenWidth < 900) {
      baseRadius = 16.0;
    } else if (screenWidth < 1200) {
      baseRadius = 18.0;
    } else {
      baseRadius = 20.0; // Larger radius on desktop
    }

    // Adjust based on layout type
    switch (layoutType) {
      case 'hero':
        return baseRadius * 1.2; // Hero cards have more rounded corners
      case 'poster':
        return baseRadius * 0.8; // Poster cards have less rounded corners
      case 'masonry':
        return baseRadius *
            0.9; // Masonry cards have slightly less rounded corners
      case 'minimal':
        return baseRadius * 1.1; // Minimal cards have more rounded corners
      case 'clean':
        return baseRadius * 1.0; // Clean cards have standard rounded corners
      case 'utility':
        return baseRadius * 0.9; // Utility cards have less rounded corners
      case 'playful':
        return baseRadius * 1.3; // Playful cards have very rounded corners
      case 'modern':
        return baseRadius * 0.8; // Modern cards have less rounded corners
      default:
        return baseRadius; // Standard radius
    }
  }

  int _getCrossAxisCount(double screenWidth, {String? layoutType}) {
    int baseCount = 2;

    // Adjust based on screen size
    if (screenWidth < 400) {
      baseCount = 1; // Single column on very small screens
    } else if (screenWidth < 600) {
      baseCount = 2; // Two columns on medium phones
    } else if (screenWidth < 900) {
      baseCount = 3; // Three columns on large phones/small tablets
    } else if (screenWidth < 1200) {
      baseCount = 4; // Four columns on tablets
    } else {
      baseCount = 5; // Five columns on desktop
    }

    // Adjust based on layout type
    switch (layoutType) {
      case 'hero':
        return (baseCount * 0.5)
            .round()
            .clamp(1, 2); // Hero layouts use fewer columns
      case 'poster':
        return (baseCount * 1.5)
            .round()
            .clamp(2, 8); // Poster layouts use more columns
      case 'masonry':
        return (baseCount * 1.2)
            .round()
            .clamp(2, 6); // Masonry layouts use more columns
      case 'minimal':
        return (baseCount * 0.5)
            .round()
            .clamp(1, 3); // Minimal layouts use fewer columns
      case 'clean':
        return (baseCount * 0.8)
            .round()
            .clamp(1, 4); // Clean layouts use fewer columns
      case 'utility':
        return (baseCount * 1.1)
            .round()
            .clamp(2, 5); // Utility layouts use slightly more columns
      case 'playful':
        return (baseCount * 1.3)
            .round()
            .clamp(2, 6); // Playful layouts use more columns
      case 'modern':
        return (baseCount * 1.1)
            .round()
            .clamp(2, 5); // Modern layouts use slightly more columns
      default:
        return baseCount; // Standard column count
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final storesAsync = ref.watch(storeMapFiltered);
    final categoryTheme = _getCategoryTheme(selectedCategory);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        flexibleSpace:
            Padding(
              padding: const EdgeInsets.only(top: kIsWeb ? 0 : 30),
              child: _buildModernCategorySwitcher(context, ref, categoryTheme),
            ),
        toolbarHeight: 80,
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
      ),
      body: CustomScrollView(
        slivers: [
          // Modern Store Count Header
          SliverToBoxAdapter(
            child: _buildModernStoreCountHeader(context, ref, storesAsync),
          ),
          // Category-based Stores Layout
          storesAsync.when(
            data: (stores) => stores.docs.isEmpty
                ? SliverToBoxAdapter(
                    child: _buildEmptyState(context, ref, categoryTheme),
                  )
                : _buildCategoryBasedStoreLayout(
                    context, ref, stores, categoryTheme),
            loading: () => SliverToBoxAdapter(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: CircularProgressIndicator.adaptive(),
                ),
              ),
            ),
            error: (error, stack) => SliverToBoxAdapter(
              child: _buildErrorState(context, error.toString(), categoryTheme),
            ),
          ),
        ],
      ),
    );
  }

  // Modern Store Count Header
  Widget _buildModernStoreCountHeader(
      BuildContext context, WidgetRef ref, AsyncValue storesAsync) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.store_outlined,
              color: Theme.of(context).colorScheme.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ref.l((l) => l.discoverStores),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                ),
                const SizedBox(height: 4),
                storesAsync.when(
                  data: (stores) => Text(
                    ref
                        .l((l) => l.storesAvailableCount)
                        .replaceAll('{count}', stores.docs.length.toString()),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.7),
                        ),
                  ),
                  loading: () => Text(
                    ref.l((l) => l.loadingStores),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.7),
                        ),
                  ),
                  error: (_, __) => Text(
                    ref.l((l) => l.errorLoadingStores),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.error,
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

  // Get category-specific theme
  Map<String, dynamic> _getCategoryTheme(String? category) {
    final themes = {
      'All': {
        'primaryColor': const Color(0xFF2E3A59),
        'accentColor': const Color(0xFF4A5B7A),
        'textColor': const Color(0xFF1A1A1A),
        'backgroundColor': const Color(0xFFF8F9FA),
        'layoutType': 'grid',
        'cardStyle': 'standard',
      },
      'Coffee Shops': {
        'primaryColor': const Color(0xFFE67E22),
        'accentColor': const Color(0xFFD35400),
        'textColor': const Color(0xFFFFFFFF),
        'backgroundColor': const Color(0xFF2C3E50),
        'layoutType': 'hero',
        'cardStyle': 'action',
      },
      'Art & Entertainment': {
        'primaryColor': const Color(0xFF8E44AD),
        'accentColor': const Color(0xFF9B59B6),
        'textColor': const Color(0xFF2C3E50),
        'backgroundColor': const Color(0xFFF8F9FA),
        'layoutType': 'carousel',
        'cardStyle': 'poster',
      },
      'Beauty & Spas': {
        'primaryColor': const Color(0xFFE91E63),
        'accentColor': const Color(0xFFF06292),
        'textColor': const Color(0xFF2C3E50),
        'backgroundColor': const Color(0xFFFCE4EC),
        'layoutType': 'minimal',
        'cardStyle': 'elegant',
      },
      'Cinema': {
        'primaryColor': const Color(0xFF1A1A1A),
        'accentColor': const Color(0xFF2C2C2C),
        'textColor': const Color(0xFFFFFFFF),
        'backgroundColor': const Color(0xFF000000),
        'layoutType': 'poster',
        'cardStyle': 'cinematic',
      },
      'Restaurant': {
        'primaryColor': const Color(0xFFD35400),
        'accentColor': const Color(0xFFE67E22),
        'textColor': const Color(0xFF2C3E50),
        'backgroundColor': const Color(0xFFFDF2E9),
        'layoutType': 'yelp',
        'cardStyle': 'restaurant',
      },
      'Fashion': {
        'primaryColor': const Color(0xFF9B59B6),
        'accentColor': const Color(0xFF8E44AD),
        'textColor': const Color(0xFF2C3E50),
        'backgroundColor': const Color(0xFFF3E5F5),
        'layoutType': 'masonry',
        'cardStyle': 'magazine',
      },
      'Health & Medical': {
        'primaryColor': const Color(0xFF27AE60),
        'accentColor': const Color(0xFF2ECC71),
        'textColor': const Color(0xFF2C3E50),
        'backgroundColor': const Color(0xFFE8F5E8),
        'layoutType': 'clean',
        'cardStyle': 'professional',
      },
      'Home Repair & Services': {
        'primaryColor': const Color(0xFF16A085),
        'accentColor': const Color(0xFF1ABC9C),
        'textColor': const Color(0xFF2C3E50),
        'backgroundColor': const Color(0xFFE0F2F1),
        'layoutType': 'utility',
        'cardStyle': 'service',
      },
      'Hotel & Travel': {
        'primaryColor': const Color(0xFF2980B9),
        'accentColor': const Color(0xFF3498DB),
        'textColor': const Color(0xFFFFFFFF),
        'backgroundColor': const Color(0xFF1A252F),
        'layoutType': 'carousel',
        'cardStyle': 'luxury',
      },
      'Pets': {
        'primaryColor': const Color(0xFFF39C12),
        'accentColor': const Color(0xFFF1C40F),
        'textColor': const Color(0xFF2C3E50),
        'backgroundColor': const Color(0xFFFEF9E7),
        'layoutType': 'playful',
        'cardStyle': 'friendly',
      },
      'Tech Stores': {
        'primaryColor': const Color(0xFF34495E),
        'accentColor': const Color(0xFF5D6D7E),
        'textColor': const Color(0xFF2C3E50),
        'backgroundColor': const Color(0xFFEBEDEF),
        'layoutType': 'modern',
        'cardStyle': 'futuristic',
      },
    };

    return themes[category] ?? themes['All']!;
  }

  // Modern Category Switcher
  Widget _buildModernCategorySwitcher(
      BuildContext context, WidgetRef ref, Map<String, dynamic> categoryTheme) {
    final categories = [
      {
        'name': 'All',
        'icon': Icons.apps,
        'color': const Color.fromARGB(255, 255, 255, 255)
      },
      {
        'name': 'Coffee Shops',
        'icon': Icons.local_activity_outlined,
        'color': const Color(0xFFE67E22)
      },
      {
        'name': 'Art & Entertainment',
        'icon': Icons.music_note,
        'color': const Color(0xFF8E44AD)
      },
      {
        'name': 'Beauty & Spas',
        'icon': Icons.brush_outlined,
        'color': const Color(0xFFE91E63)
      },
      {
        'name': 'Cinema',
        'icon': Icons.local_movies_outlined,
        'color': const Color.fromARGB(255, 6, 188, 212)
      },
      {
        'name': 'Restaurant',
        'icon': Icons.restaurant_menu_outlined,
        'color': const Color(0xFFD35400)
      },
      {
        'name': 'Fashion',
        'icon': Icons.checkroom_outlined,
        'color': const Color(0xFF9B59B6)
      },
      {
        'name': 'Health & Medical',
        'icon': Icons.local_hospital_outlined,
        'color': const Color(0xFF27AE60)
      },
      {
        'name': 'Home Repair & Services',
        'icon': Icons.home_repair_service_outlined,
        'color': const Color(0xFF16A085)
      },
      {
        'name': 'Hotel & Travel',
        'icon': Icons.hotel_outlined,
        'color': const Color(0xFF2980B9)
      },
      {
        'name': 'Pets',
        'icon': Icons.pets_outlined,
        'color': const Color(0xFFF39C12)
      },
      {
        'name': 'Tech Stores',
        'icon': Icons.phone_android_sharp,
        'color': const Color(0xFF34495E)
      },
    ];

    return Container(
      height: 80,
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected =
              ref.watch(selectedCategoryProvider) == category['name'];

          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () {
                ref.read(selectedCategoryProvider.notifier).state =
                    category['name'] as String;
                _animationController.reset();
                _animationController.forward();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (category['color'] as Color).withOpacity(0.1)
                      : Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(
                    color: isSelected
                        ? category['color'] as Color
                        : Theme.of(context)
                            .colorScheme
                            .outline
                            .withOpacity(0.2),
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      category['icon'] as IconData,
                      color: isSelected
                          ? category['color'] as Color
                          : Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withOpacity(0.6),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      category['name'] as String,
                      style: TextStyle(
                        color: isSelected
                            ? category['color'] as Color
                            : Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withOpacity(0.7),
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w500,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // Category-based Store Layout
  Widget _buildCategoryBasedStoreLayout(BuildContext context, WidgetRef ref,
      stores, Map<String, dynamic> categoryTheme) {
    final layoutType = categoryTheme['layoutType'] as String;

    switch (layoutType) {
      case 'hero':
        return _buildHeroLayout(context, ref, stores, categoryTheme);
      case 'carousel':
        return _buildCarouselLayout(context, ref, stores, categoryTheme);
      case 'poster':
        return _buildPosterLayout(context, ref, stores, categoryTheme);
      case 'masonry':
        return _buildMasonryLayout(context, ref, stores, categoryTheme);
      case 'minimal':
        return _buildMinimalLayout(context, ref, stores, categoryTheme);
      case 'clean':
        return _buildCleanLayout(context, ref, stores, categoryTheme);
      case 'utility':
        return _buildUtilityLayout(context, ref, stores, categoryTheme);
      case 'playful':
        return _buildPlayfulLayout(context, ref, stores, categoryTheme);
      case 'modern':
        return _buildModernLayout(context, ref, stores, categoryTheme);
      default:
        return _buildStandardGridLayout(context, ref, stores, categoryTheme);
    }
  }

  // Standard Grid Layout
  Widget _buildStandardGridLayout(BuildContext context, WidgetRef ref, stores,
      Map<String, dynamic> categoryTheme) {
    final screenWidth = MediaQuery.of(context).size.width;
    final layoutType = categoryTheme['layoutType'] as String;

    return SliverPadding(
      padding: const EdgeInsets.all(10),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent:
              _getMaxCrossAxisExtent(screenWidth, layoutType: layoutType),
          childAspectRatio:
              _getChildAspectRatio(screenWidth, layoutType: layoutType),
          crossAxisSpacing:
              _getCrossAxisSpacing(screenWidth, layoutType: layoutType),
          mainAxisSpacing:
              _getMainAxisSpacing(screenWidth, layoutType: layoutType),
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final store = stores.docs[index];
            return FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildAdaptiveStoreCard(
                    context, ref, store, index, categoryTheme),
              ),
            );
          },
          childCount: stores.docs.length,
        ),
      ),
    );
  }

  // Hero Layout for Coffee Shops
  Widget _buildHeroLayout(BuildContext context, WidgetRef ref, stores,
      Map<String, dynamic> categoryTheme) {
    final screenWidth = MediaQuery.of(context).size.width;
    final layoutType = 'hero';

    return SliverPadding(
      padding: const EdgeInsets.all(20),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final store = stores.docs[index];
            return Padding(
              padding: EdgeInsets.only(
                bottom:
                    _getMainAxisSpacing(screenWidth, layoutType: layoutType),
              ),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: _buildActionStoreCard(
                      context, ref, store, index, categoryTheme),
                ),
              ),
            );
          },
          childCount: stores.docs.length,
        ),
      ),
    );
  }

  // Carousel Layout for Art & Entertainment, Hotel & Travel
  Widget _buildCarouselLayout(BuildContext context, WidgetRef ref, stores,
      Map<String, dynamic> categoryTheme) {
    return SliverToBoxAdapter(
      child: SizedBox(
        height: 220,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(20),
          itemCount: stores.docs.length,
          itemBuilder: (context, index) {
            final store = stores.docs[index];
            return Container(
              width: 200,
              margin: const EdgeInsets.only(right: 16),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: _buildLuxuryStoreCard(
                      context, ref, store, index, categoryTheme),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // Poster Layout for Cinema
  Widget _buildPosterLayout(BuildContext context, WidgetRef ref, stores,
      Map<String, dynamic> categoryTheme) {
    final screenWidth = MediaQuery.of(context).size.width;
    final layoutType = 'poster';

    return SliverPadding(
      padding: const EdgeInsets.all(20),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent:
              _getMaxCrossAxisExtent(screenWidth, layoutType: layoutType),
          childAspectRatio:
              _getChildAspectRatio(screenWidth, layoutType: layoutType),
          crossAxisSpacing:
              _getCrossAxisSpacing(screenWidth, layoutType: layoutType),
          mainAxisSpacing:
              _getMainAxisSpacing(screenWidth, layoutType: layoutType),
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final store = stores.docs[index];
            return FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildCinematicStoreCard(
                    context, ref, store, index, categoryTheme),
              ),
            );
          },
          childCount: stores.docs.length,
        ),
      ),
    );
  }

  // Masonry Layout for Fashion
  Widget _buildMasonryLayout(BuildContext context, WidgetRef ref, stores,
      Map<String, dynamic> categoryTheme) {
    final screenWidth = MediaQuery.of(context).size.width;
    final layoutType = 'masonry';

    return SliverPadding(
      padding: const EdgeInsets.all(20),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent:
              _getMaxCrossAxisExtent(screenWidth, layoutType: layoutType),
          childAspectRatio:
              _getChildAspectRatio(screenWidth, layoutType: layoutType),
          crossAxisSpacing:
              _getCrossAxisSpacing(screenWidth, layoutType: layoutType),
          mainAxisSpacing:
              _getMainAxisSpacing(screenWidth, layoutType: layoutType),
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final store = stores.docs[index];
            return FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildMagazineStoreCard(
                    context, ref, store, index, categoryTheme),
              ),
            );
          },
          childCount: stores.docs.length,
        ),
      ),
    );
  }

  // Minimal Layout for Beauty & Spas
  Widget _buildMinimalLayout(BuildContext context, WidgetRef ref, stores,
      Map<String, dynamic> categoryTheme) {
    final screenWidth = MediaQuery.of(context).size.width;
    final layoutType = 'minimal';

    return SliverPadding(
      padding: const EdgeInsets.all(20),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent:
              _getMaxCrossAxisExtent(screenWidth, layoutType: layoutType),
          childAspectRatio:
              _getChildAspectRatio(screenWidth, layoutType: layoutType),
          crossAxisSpacing:
              _getCrossAxisSpacing(screenWidth, layoutType: layoutType),
          mainAxisSpacing:
              _getMainAxisSpacing(screenWidth, layoutType: layoutType),
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final store = stores.docs[index];
            return FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildElegantStoreCard(
                    context, ref, store, index, categoryTheme),
              ),
            );
          },
          childCount: stores.docs.length,
        ),
      ),
    );
  }

  // Clean Layout for Health & Medical
  Widget _buildCleanLayout(BuildContext context, WidgetRef ref, stores,
      Map<String, dynamic> categoryTheme) {
    final screenWidth = MediaQuery.of(context).size.width;
    final layoutType = 'clean';

    return SliverPadding(
      padding: const EdgeInsets.all(20),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final store = stores.docs[index];
            return Padding(
              padding: EdgeInsets.only(
                bottom:
                    _getMainAxisSpacing(screenWidth, layoutType: layoutType),
              ),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: _buildProfessionalStoreCard(
                      context, ref, store, index, categoryTheme),
                ),
              ),
            );
          },
          childCount: stores.docs.length,
        ),
      ),
    );
  }

  // Utility Layout for Home Repair & Services
  Widget _buildUtilityLayout(BuildContext context, WidgetRef ref, stores,
      Map<String, dynamic> categoryTheme) {
    final screenWidth = MediaQuery.of(context).size.width;
    final layoutType = 'utility';

    return SliverPadding(
      padding: const EdgeInsets.all(20),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent:
              _getMaxCrossAxisExtent(screenWidth, layoutType: layoutType),
          childAspectRatio:
              _getChildAspectRatio(screenWidth, layoutType: layoutType),
          crossAxisSpacing:
              _getCrossAxisSpacing(screenWidth, layoutType: layoutType),
          mainAxisSpacing:
              _getMainAxisSpacing(screenWidth, layoutType: layoutType),
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final store = stores.docs[index];
            return FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildServiceStoreCard(
                    context, ref, store, index, categoryTheme),
              ),
            );
          },
          childCount: stores.docs.length,
        ),
      ),
    );
  }

  // Playful Layout for Pets
  Widget _buildPlayfulLayout(BuildContext context, WidgetRef ref, stores,
      Map<String, dynamic> categoryTheme) {
    final screenWidth = MediaQuery.of(context).size.width;
    final layoutType = 'playful';

    return SliverPadding(
      padding: const EdgeInsets.all(20),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent:
              _getMaxCrossAxisExtent(screenWidth, layoutType: layoutType),
          childAspectRatio:
              _getChildAspectRatio(screenWidth, layoutType: layoutType),
          crossAxisSpacing:
              _getCrossAxisSpacing(screenWidth, layoutType: layoutType),
          mainAxisSpacing:
              _getMainAxisSpacing(screenWidth, layoutType: layoutType),
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final store = stores.docs[index];
            return FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildFriendlyStoreCard(
                    context, ref, store, index, categoryTheme),
              ),
            );
          },
          childCount: stores.docs.length,
        ),
      ),
    );
  }

  // Modern Layout for Tech Stores
  Widget _buildModernLayout(BuildContext context, WidgetRef ref, stores,
      Map<String, dynamic> categoryTheme) {
    final screenWidth = MediaQuery.of(context).size.width;
    final layoutType = 'modern';

    return SliverPadding(
      padding: const EdgeInsets.all(20),
      sliver: SliverGrid(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent:
              _getMaxCrossAxisExtent(screenWidth, layoutType: layoutType),
          childAspectRatio:
              _getChildAspectRatio(screenWidth, layoutType: layoutType),
          crossAxisSpacing:
              _getCrossAxisSpacing(screenWidth, layoutType: layoutType),
          mainAxisSpacing:
              _getMainAxisSpacing(screenWidth, layoutType: layoutType),
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final store = stores.docs[index];
            return FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: _buildFuturisticStoreCard(
                    context, ref, store, index, categoryTheme),
              ),
            );
          },
          childCount: stores.docs.length,
        ),
      ),
    );
  }

  // Adaptive Store Card - switches based on card style
  Widget _buildAdaptiveStoreCard(BuildContext context, WidgetRef ref, store,
      int index, Map<String, dynamic> categoryTheme) {
    final cardStyle = categoryTheme['cardStyle'] as String;

    switch (cardStyle) {
      case 'action':
        return _buildActionStoreCard(context, ref, store, index, categoryTheme);
      case 'poster':
        return _buildPosterStoreCard(context, ref, store, index, categoryTheme);
      case 'elegant':
        return _buildElegantStoreCard(
            context, ref, store, index, categoryTheme);
      case 'cinematic':
        return _buildCinematicStoreCard(
            context, ref, store, index, categoryTheme);
      case 'restaurant':
        return _buildRestaurantStoreCard(
            context, ref, store, index, categoryTheme);
      case 'magazine':
        return _buildMagazineStoreCard(
            context, ref, store, index, categoryTheme);
      case 'professional':
        return _buildProfessionalStoreCard(
            context, ref, store, index, categoryTheme);
      case 'service':
        return _buildServiceStoreCard(
            context, ref, store, index, categoryTheme);
      case 'luxury':
        return _buildLuxuryStoreCard(context, ref, store, index, categoryTheme);
      case 'friendly':
        return _buildFriendlyStoreCard(
            context, ref, store, index, categoryTheme);
      case 'futuristic':
        return _buildFuturisticStoreCard(
            context, ref, store, index, categoryTheme);
      default:
        return _buildStandardStoreCard(
            context, ref, store, index, categoryTheme);
    }
  }

  // Standard Store Card
  Widget _buildStandardStoreCard(BuildContext context, WidgetRef ref, store,
      int index, Map<String, dynamic> categoryTheme) {
    final storeData = store.data() as Map<String, dynamic>;
    final storeName =
        storeData['businessName'] ?? storeData['storeName'] ?? 'Unknown Store';
    final storeImage = storeData['photoUrl'] ?? storeData['imageUrl'] ?? '';
    final storeCategory =
        storeData['categories'] ?? storeData['storeCategory'] ?? 'General';
    final storeRating =
        (storeData['rating'] ?? storeData['storeRating'] ?? 0.0).toDouble();
    final storeAddress =
        storeData['address'] ?? storeData['storeAddress'] ?? '';
    final isOpen = storeData['isOpen'] ?? true;
    final primaryColor = categoryTheme['primaryColor'] as Color;
    final textColor = categoryTheme['textColor'] as Color;
    final backgroundColor = categoryTheme['backgroundColor'] as Color;
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.secondary;

    return GestureDetector(
      onTap: () => context.push('/StoreProfile', extra: store.id),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: CloudCard(
          // height: 100,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Store Image
              Expanded(
                flex: 1,
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(20)),
                      child: storeImage.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: storeImage,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: 300,
                              placeholder: (context, url) => Container(
                                color: onSurface,
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: onSurface,
                                    strokeWidth: 2,
                                  ),
                                ),
                              ),
                              errorWidget: (context, url, error) => Container(
                                color: onSurface,
                                child: Icon(
                                  Icons.store,
                                  size: 40,
                                  color: onSurface,
                                ),
                              ),
                            )
                          : Container(
                              color: onSurface,
                              child: Icon(
                                Icons.store,
                                size: 40,
                                color: onSurface,
                              ),
                            ),
                    ),
                    // Status Badge
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isOpen ? Colors.green : Colors.red,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          LocalizationHelper.getStringForLanguage(
                              ui.PlatformDispatcher.instance.locale
                                  .languageCode,
                              (l) => isOpen ? l.open : l.closed),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Store Info
              Expanded(
                flex: 1,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Store Name
                      Text(
                        storeName,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: onSurface,
                          shadows: [
                            Shadow(
                              offset: const Offset(0, 1),
                              blurRadius: 2,
                              color: Colors.black.withOpacity(0.1),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      // Category
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: primaryColor.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: onSurface,
                            width: 0.5,
                          ),
                        ),
                        child: Text(
                          storeCategory,
                          style: TextStyle(
                            color: onSurface,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            shadows: [
                              Shadow(
                                offset: const Offset(0, 0.5),
                                blurRadius: 1,
                                color: Colors.black.withOpacity(0.1),
                              ),
                            ],
                          ),
                        ),
                      ),
                      //const Spacer(),
                      // Address and Rating
                      Row(
                        children: [
                          if (storeAddress.isNotEmpty) ...[
                            Icon(
                              Icons.location_on_outlined,
                              color: textColor.withOpacity(0.7),
                              size: 12,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                storeAddress,
                                style: TextStyle(
                                  color: onSurface,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  shadows: [
                                    Shadow(
                                      offset: const Offset(0, 0.5),
                                      blurRadius: 1,
                                      color: Colors.black.withOpacity(0.1),
                                    ),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          const Spacer(),
                          // Rating
                          Row(
                            children: [
                              Icon(
                                Icons.star,
                                color: Colors.amber[700],
                                size: 12,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                storeRating.toStringAsFixed(1),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: onSurface,
                                  shadows: [
                                    Shadow(
                                      offset: const Offset(0, 0.5),
                                      blurRadius: 1,
                                      color: Colors.black.withOpacity(0.1),
                                    ),
                                  ],
                                ),
                              ),
                            ],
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
      ),
    );
  }

  // Action Store Card for Coffee Shops
  Widget _buildActionStoreCard(BuildContext context, WidgetRef ref, store,
      int index, Map<String, dynamic> categoryTheme) {
    final storeData = store.data() as Map<String, dynamic>;
    final storeName =
        storeData['businessName'] ?? storeData['storeName'] ?? 'Unknown Store';
    final storeImage = storeData['photoUrl'] ?? storeData['imageUrl'] ?? '';
    final primaryColor = categoryTheme['primaryColor'] as Color;
    final accentColor = categoryTheme['accentColor'] as Color;
    final textColor = categoryTheme['textColor'] as Color;

    return GestureDetector(
      onTap: () => context.push('/StoreProfile', extra: store.id),
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [primaryColor, accentColor],
          ),
        ),
        child: Stack(
          children: [
            // Background Image
            if (storeImage.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: CachedNetworkImage(
                  imageUrl: storeImage,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  placeholder: (context, url) => Container(
                    color: primaryColor.withOpacity(0.3),
                    child: Center(
                        child: CircularProgressIndicator(color: Colors.white)),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: primaryColor.withOpacity(0.3),
                    child: Icon(Icons.fitness_center,
                        size: 40, color: Colors.white),
                  ),
                ),
              ),
            // Gradient Overlay
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withOpacity(0.7),
                  ],
                ),
              ),
            ),
            // Content
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      storeName,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        shadows: [
                          Shadow(
                            offset: const Offset(0, 2),
                            blurRadius: 4,
                            color: Colors.black.withOpacity(0.8),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: primaryColor,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: Text(
                        'Join Now',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          shadows: [
                            Shadow(
                              offset: const Offset(0, 1),
                              blurRadius: 2,
                              color: Colors.black.withOpacity(0.2),
                            ),
                          ],
                        ),
                      ),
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

  // Restaurant Store Card for Restaurant
  Widget _buildRestaurantStoreCard(BuildContext context, WidgetRef ref, store,
      int index, Map<String, dynamic> categoryTheme) {
    final storeData = store.data() as Map<String, dynamic>;
    final storeName =
        storeData['businessName'] ?? storeData['storeName'] ?? 'Unknown Store';
    final storeImage = storeData['photoUrl'] ?? storeData['imageUrl'] ?? '';
    final storeRating = (storeData['rating'] ?? 0.0).toDouble();
    final storeAddress = storeData['address'] ?? '';
    final primaryColor = categoryTheme['primaryColor'] as Color;
    final textColor = categoryTheme['textColor'] as Color;
    final backgroundColor = categoryTheme['backgroundColor'] as Color;

    return GestureDetector(
      onTap: () => context.push('/StoreProfile', extra: store.id),
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white,
          border: Border.all(color: primaryColor.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            // Restaurant Image
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                child: storeImage.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: storeImage,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        placeholder: (context, url) => Container(
                          color: Colors.grey[200],
                          child: Center(
                              child: CircularProgressIndicator(
                                  color: primaryColor)),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: Colors.grey[200],
                          child: Icon(Icons.restaurant,
                              size: 30, color: primaryColor),
                        ),
                      )
                    : Container(
                        color: Colors.grey[200],
                        child: Icon(Icons.restaurant,
                            size: 30, color: primaryColor),
                      ),
              ),
            ),
            // Restaurant Info
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      storeName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (storeAddress.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.location_on,
                              color: Colors.grey[600], size: 12),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              storeAddress,
                              style: TextStyle(
                                  color: Colors.grey[600], fontSize: 11),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const Spacer(),
                    Row(
                      children: [
                        ...List.generate(5, (index) {
                          return Icon(
                            index < storeRating.floor()
                                ? Icons.star
                                : index < storeRating
                                    ? Icons.star_half
                                    : Icons.star_border,
                            color: Colors.amber,
                            size: 14,
                          );
                        }),
                        const SizedBox(width: 4),
                        Text(
                          storeRating.toStringAsFixed(1),
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: primaryColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            LocalizationHelper.getStringForLanguage(
                                ui.PlatformDispatcher.instance.locale
                                    .languageCode,
                                (l) => l.order),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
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

  // Additional Card Implementations
  Widget _buildPosterStoreCard(BuildContext context, WidgetRef ref, store,
      int index, Map<String, dynamic> categoryTheme) {
    final storeData = store.data() as Map<String, dynamic>;
    final storeName =
        storeData['businessName'] ?? storeData['storeName'] ?? 'Unknown Store';
    final storeImage = storeData['photoUrl'] ?? storeData['imageUrl'] ?? '';
    final primaryColor = categoryTheme['primaryColor'] as Color;

    return GestureDetector(
      onTap: () => context.push('/StoreProfile', extra: store.id),
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.white,
          border: Border.all(color: primaryColor.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12)),
                child: storeImage.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: storeImage,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        placeholder: (context, url) => Container(
                          color: primaryColor.withOpacity(0.1),
                          child: Center(
                              child: CircularProgressIndicator(
                                  color: primaryColor)),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: primaryColor.withOpacity(0.1),
                          child:
                              Icon(Icons.movie, size: 30, color: primaryColor),
                        ),
                      )
                    : Container(
                        color: primaryColor.withOpacity(0.1),
                        child: Icon(Icons.movie, size: 30, color: primaryColor),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                storeName,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: primaryColor,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildElegantStoreCard(BuildContext context, WidgetRef ref, store,
      int index, Map<String, dynamic> categoryTheme) {
    final storeData = store.data() as Map<String, dynamic>;
    final storeName =
        storeData['businessName'] ?? storeData['storeName'] ?? 'Unknown Store';
    final storeImage = storeData['photoUrl'] ?? storeData['imageUrl'] ?? '';
    final primaryColor = categoryTheme['primaryColor'] as Color;

    return GestureDetector(
      onTap: () => context.push('/StoreProfile', extra: store.id),
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white,
          border: Border.all(color: primaryColor.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            // Image
            ClipRRect(
              borderRadius:
                  const BorderRadius.horizontal(left: Radius.circular(16)),
              child: SizedBox(
                width: 100,
                height: double.infinity,
                child: storeImage.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: storeImage,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          color: primaryColor.withOpacity(0.1),
                          child: Center(
                              child: CircularProgressIndicator(
                                  color: primaryColor)),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: primaryColor.withOpacity(0.1),
                          child: Icon(Icons.spa, size: 30, color: primaryColor),
                        ),
                      )
                    : Container(
                        color: primaryColor.withOpacity(0.1),
                        child: Icon(Icons.spa, size: 30, color: primaryColor),
                      ),
              ),
            ),
            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      storeName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: primaryColor,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Book Now',
                        style: TextStyle(
                          color: primaryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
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

  Widget _buildCinematicStoreCard(BuildContext context, WidgetRef ref, store,
      int index, Map<String, dynamic> categoryTheme) {
    final storeData = store.data() as Map<String, dynamic>;
    final storeName =
        storeData['businessName'] ?? storeData['storeName'] ?? 'Unknown Store';
    final storeImage = storeData['photoUrl'] ?? storeData['imageUrl'] ?? '';
    final primaryColor = categoryTheme['primaryColor'] as Color;

    return GestureDetector(
      onTap: () => context.push('/StoreProfile', extra: store.id),
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.black,
          border: Border.all(color: primaryColor),
        ),
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: storeImage.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: storeImage,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      placeholder: (context, url) => Container(
                        color: Colors.black,
                        child: Center(
                            child:
                                CircularProgressIndicator(color: primaryColor)),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: Colors.black,
                        child: Icon(Icons.movie, size: 30, color: primaryColor),
                      ),
                    )
                  : Container(
                      color: Colors.black,
                      child: Icon(Icons.movie, size: 30, color: primaryColor),
                    ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withOpacity(0.8)],
                  ),
                  borderRadius:
                      const BorderRadius.vertical(bottom: Radius.circular(12)),
                ),
                child: Text(
                  storeName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMagazineStoreCard(BuildContext context, WidgetRef ref, store,
      int index, Map<String, dynamic> categoryTheme) {
    final storeData = store.data() as Map<String, dynamic>;
    final storeName =
        storeData['businessName'] ?? storeData['storeName'] ?? 'Unknown Store';
    final storeImage = storeData['photoUrl'] ?? storeData['imageUrl'] ?? '';
    final primaryColor = categoryTheme['primaryColor'] as Color;

    return GestureDetector(
      onTap: () => context.push('/StoreProfile', extra: store.id),
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white,
          border: Border.all(color: primaryColor.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                child: storeImage.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: storeImage,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        placeholder: (context, url) => Container(
                          color: primaryColor.withOpacity(0.1),
                          child: Center(
                              child: CircularProgressIndicator(
                                  color: primaryColor)),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: primaryColor.withOpacity(0.1),
                          child: Icon(Icons.checkroom,
                              size: 30, color: primaryColor),
                        ),
                      )
                    : Container(
                        color: primaryColor.withOpacity(0.1),
                        child: Icon(Icons.checkroom,
                            size: 30, color: primaryColor),
                      ),
              ),
            ),
            Expanded(
              flex: 1,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      storeName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: primaryColor,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(Icons.shopping_bag, color: primaryColor, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Shop Now',
                          style: TextStyle(
                            color: primaryColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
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

  Widget _buildProfessionalStoreCard(BuildContext context, WidgetRef ref, store,
      int index, Map<String, dynamic> categoryTheme) {
    final storeData = store.data() as Map<String, dynamic>;
    final storeName =
        storeData['businessName'] ?? storeData['storeName'] ?? 'Unknown Store';
    final storeImage = storeData['photoUrl'] ?? storeData['imageUrl'] ?? '';
    final primaryColor = categoryTheme['primaryColor'] as Color;

    return GestureDetector(
      onTap: () => context.push('/StoreProfile', extra: store.id),
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.white,
          border: Border.all(color: primaryColor.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Expanded(
              flex: 2,
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(12)),
                child: storeImage.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: storeImage,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        placeholder: (context, url) => Container(
                          color: primaryColor.withOpacity(0.1),
                          child: Center(
                              child: CircularProgressIndicator(
                                  color: primaryColor)),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: primaryColor.withOpacity(0.1),
                          child: Icon(Icons.local_hospital,
                              size: 30, color: primaryColor),
                        ),
                      )
                    : Container(
                        color: primaryColor.withOpacity(0.1),
                        child: Icon(Icons.local_hospital,
                            size: 30, color: primaryColor),
                      ),
              ),
            ),
            Expanded(
              flex: 1,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      storeName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: primaryColor,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(Icons.schedule, color: primaryColor, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          'Book Appointment',
                          style: TextStyle(
                            color: primaryColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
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

  Widget _buildServiceStoreCard(BuildContext context, WidgetRef ref, store,
      int index, Map<String, dynamic> categoryTheme) {
    final storeData = store.data() as Map<String, dynamic>;
    final storeName =
        storeData['businessName'] ?? storeData['storeName'] ?? 'Unknown Store';
    final storeImage = storeData['photoUrl'] ?? storeData['imageUrl'] ?? '';
    final primaryColor = categoryTheme['primaryColor'] as Color;

    return GestureDetector(
      onTap: () => context.push('/StoreProfile', extra: store.id),
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white,
          border: Border.all(color: primaryColor.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Expanded(
              flex: 2,
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                child: storeImage.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: storeImage,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        placeholder: (context, url) => Container(
                          color: primaryColor.withOpacity(0.1),
                          child: Center(
                              child: CircularProgressIndicator(
                                  color: primaryColor)),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: primaryColor.withOpacity(0.1),
                          child: Icon(Icons.home_repair_service,
                              size: 30, color: primaryColor),
                        ),
                      )
                    : Container(
                        color: primaryColor.withOpacity(0.1),
                        child: Icon(Icons.home_repair_service,
                            size: 30, color: primaryColor),
                      ),
              ),
            ),
            Expanded(
              flex: 1,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      storeName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: primaryColor,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(Icons.call, color: primaryColor, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          'Call Now',
                          style: TextStyle(
                            color: primaryColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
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

  Widget _buildLuxuryStoreCard(BuildContext context, WidgetRef ref, store,
      int index, Map<String, dynamic> categoryTheme) {
    final storeData = store.data() as Map<String, dynamic>;
    final storeName =
        storeData['businessName'] ?? storeData['storeName'] ?? 'Unknown Store';
    final storeImage = storeData['photoUrl'] ?? storeData['imageUrl'] ?? '';
    final primaryColor = categoryTheme['primaryColor'] as Color;

    return GestureDetector(
      onTap: () => context.push('/StoreProfile', extra: store.id),
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              primaryColor.withOpacity(0.1),
              primaryColor.withOpacity(0.05)
            ],
          ),
          border: Border.all(color: primaryColor.withOpacity(0.3)),
        ),
        child: Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: storeImage.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: storeImage,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      placeholder: (context, url) => Container(
                        color: primaryColor.withOpacity(0.1),
                        child: Center(
                            child:
                                CircularProgressIndicator(color: primaryColor)),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: primaryColor.withOpacity(0.1),
                        child: Icon(Icons.hotel, size: 30, color: primaryColor),
                      ),
                    )
                  : Container(
                      color: primaryColor.withOpacity(0.1),
                      child: Icon(Icons.hotel, size: 30, color: primaryColor),
                    ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withOpacity(0.8)],
                  ),
                  borderRadius:
                      const BorderRadius.vertical(bottom: Radius.circular(20)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      storeName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: primaryColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Text(
                        'Reserve',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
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

  Widget _buildFriendlyStoreCard(BuildContext context, WidgetRef ref, store,
      int index, Map<String, dynamic> categoryTheme) {
    final storeData = store.data() as Map<String, dynamic>;
    final storeName =
        storeData['businessName'] ?? storeData['storeName'] ?? 'Unknown Store';
    final storeImage = storeData['photoUrl'] ?? storeData['imageUrl'] ?? '';
    final primaryColor = categoryTheme['primaryColor'] as Color;

    return GestureDetector(
      onTap: () => context.push('/StoreProfile', extra: store.id),
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Colors.white,
          border: Border.all(color: primaryColor.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
                child: storeImage.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: storeImage,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        placeholder: (context, url) => Container(
                          color: primaryColor.withOpacity(0.1),
                          child: Center(
                              child: CircularProgressIndicator(
                                  color: primaryColor)),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: primaryColor.withOpacity(0.1),
                          child:
                              Icon(Icons.pets, size: 30, color: primaryColor),
                        ),
                      )
                    : Container(
                        color: primaryColor.withOpacity(0.1),
                        child: Icon(Icons.pets, size: 30, color: primaryColor),
                      ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      storeName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: primaryColor,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(Icons.favorite, color: primaryColor, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Visit Us',
                          style: TextStyle(
                            color: primaryColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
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

  Widget _buildFuturisticStoreCard(BuildContext context, WidgetRef ref, store,
      int index, Map<String, dynamic> categoryTheme) {
    final storeData = store.data() as Map<String, dynamic>;
    final storeName =
        storeData['businessName'] ?? storeData['storeName'] ?? 'Unknown Store';
    final storeImage = storeData['photoUrl'] ?? storeData['imageUrl'] ?? '';
    final primaryColor = categoryTheme['primaryColor'] as Color;

    return GestureDetector(
      onTap: () => context.push('/StoreProfile', extra: store.id),
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white,
          border: Border.all(color: primaryColor.withOpacity(0.4)),
          boxShadow: [
            BoxShadow(
              color: primaryColor.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(16)),
                child: storeImage.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: storeImage,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        placeholder: (context, url) => Container(
                          color: primaryColor.withOpacity(0.1),
                          child: Center(
                              child: CircularProgressIndicator(
                                  color: primaryColor)),
                        ),
                        errorWidget: (context, url, error) => Container(
                          color: primaryColor.withOpacity(0.1),
                          child: Icon(Icons.phone_android,
                              size: 30, color: primaryColor),
                        ),
                      )
                    : Container(
                        color: primaryColor.withOpacity(0.1),
                        child: Icon(Icons.phone_android,
                            size: 30, color: primaryColor),
                      ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      storeName,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: primaryColor,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(Icons.shopping_cart,
                            color: primaryColor, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Shop Tech',
                          style: TextStyle(
                            color: primaryColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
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

  // Error State
  Widget _buildErrorState(
      BuildContext context, String error, Map<String, dynamic> categoryTheme) {
    final primaryColor = categoryTheme['primaryColor'] as Color;

    return Container(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(50),
              ),
              child: Icon(
                Icons.error_outline,
                size: 48,
                color: primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Error loading stores',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.7),
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                ref.invalidate(storeMapFiltered);
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Empty State
  Widget _buildEmptyState(
      BuildContext context, WidgetRef ref, Map<String, dynamic> categoryTheme) {
    final primaryColor = categoryTheme['primaryColor'] as Color;

    return Container(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(50),
              ),
              child: Icon(
                Icons.store_outlined,
                size: 64,
                color: primaryColor.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No stores found',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'No stores available at the moment',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withOpacity(0.7),
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                ref.invalidate(storeMapFiltered);
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
