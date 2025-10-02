import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/coming_soon.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';

class HomeColumnView extends ConsumerWidget {
  const HomeColumnView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Consumer(builder: (context, ref, _) {
      final router = ref.read(cacheState.notifier);
      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hero Banner
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  children: [
                    Container(
                      height: 180,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            theme.colorScheme.primary,
                            theme.colorScheme.secondary
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ref.l((localizations) =>
                                    localizations.welcomeToClowdStores ??
                                    'Welcome to CloudeStores'),
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                ref.l((localizations) =>
                                    localizations.shopWorldsBestBrands ??
                                    'Shop the world\'s best brands'),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Material(
                elevation: 2,
                borderRadius: BorderRadius.circular(16),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: ref.l((localizations) =>
                        localizations.searchForProductsBrandsCategories ??
                        'Search for products, brands, categories...'),
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: theme.colorScheme.surface,
                  ),
                ),
              ),
            ),
            // Categories
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Text(
                ref.l((localizations) =>
                    localizations.categories ?? 'Categories'),
                style: theme.textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  _CategoryCard(
                    icon: Icons.pets_outlined,
                    label:
                        ref.l((localizations) => localizations.pets ?? 'Pets'),
                    color: Theme.of(context).colorScheme.tertiary,
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (context) => const ComingSoon(),
                      );
                    },
                  ),
                  _CategoryCard(
                    icon: Icons.local_offer_outlined,
                    label: ref.l((localizations) =>
                        localizations.hotAndNew ?? 'Hot & New'),
                    color: Theme.of(context).colorScheme.secondary,
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (context) => const ComingSoon(),
                      );
                    },
                  ),
                  _CategoryCard(
                    icon: Icons.checkroom_outlined,
                    label: ref.l(
                        (localizations) => localizations.fashion ?? 'Fashion'),
                    color: Theme.of(context).colorScheme.primary,
                    onTap: () {
                      router.chanageRandomString(ref.l((localizations) =>
                          localizations.fashion ?? 'Fashion'));
                      router.routeSates();
                      if (context.mounted) {
                        context.push('/Categories');
                      }
                    },
                  ),
                  _CategoryCard(
                    icon: Icons.phone_android_outlined,
                    label: ref.l((localizations) =>
                        localizations.techStores ?? 'Tech Stores'),
                    color: Theme.of(context).colorScheme.primary,
                    onTap: () {
                      router.chanageRandomString(ref.l((localizations) =>
                          localizations.techStores ?? 'Tech Stores'));
                      router.routeSates();
                      if (context.mounted) {
                        context.push('/Categories', extra: 'Tech Stores');
                      }
                    },
                  ),
                  _CategoryCard(
                    icon: Icons.local_movies_outlined,
                    label: ref
                        .l((localizations) => localizations.cinema ?? 'Cinema'),
                    color: Theme.of(context).colorScheme.tertiary,
                    onTap: () {
                      router.chanageRandomString(ref.l(
                          (localizations) => localizations.cinema ?? 'Cinema'));
                      router.routeSates();
                      if (context.mounted) {
                        context.push('/Categories', extra: 'Cinema');
                      }
                    },
                  ),
                ],
              ),
            ),
            // Featured Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ref.l((localizations) =>
                        localizations.featured ?? 'Featured'),
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 180,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: 3,
                      separatorBuilder: (_, __) => const SizedBox(width: 16),
                      itemBuilder: (context, index) {
                        return AspectRatio(
                          aspectRatio: 1.2,
                          child: Card(
                            elevation: 4,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    gradient: LinearGradient(
                                      colors: [
                                        theme.colorScheme.primary.withValues(
                                            alpha: 0.1 * (index + 1)),
                                        theme.colorScheme.secondary.withValues(
                                            alpha: 0.15 * (index + 1)),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        ref
                                            .l((localizations) =>
                                                localizations.featuredProduct ??
                                                'Featured Product')
                                            .replaceAll(
                                                '{index}', '${index + 1}'),
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        ref.l((localizations) =>
                                            localizations
                                                .amazingDealOnTopBrands ??
                                            'Amazing deal on top brands'),
                                        style: theme.textTheme.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      );
    });
  }
}

class _CategoryCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _CategoryCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.white,
      elevation: 3,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          width: 120,
          height: 110,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              colors: [
                color.withValues(alpha: 0.15),
                color.withValues(alpha: 0.35)
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 36),
              const SizedBox(height: 12),
              Text(
                label,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
