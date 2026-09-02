import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/adaptive_appbar.dart';

import '../../Widgets/button.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/localization_helper.dart';
import '../../systems/providers.dart';
import '../../Widgets/guidance_bar.dart';

/// Dashboard for store owners with state management fixes
/// - Uses ConsumerStatefulWidget to properly manage state across navigation
/// - Watches cacheState to determine which features to show
/// - Maintains scroll position with ScrollController
class Dashboard extends ConsumerStatefulWidget {
  final dynamic storeInfo;

  const Dashboard({super.key, this.storeInfo});

  @override
  ConsumerState<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends ConsumerState<Dashboard> {
  late ScrollController _scrollController;

  String? _storeIdFromExtra() {
    final extra = widget.storeInfo;
    if (extra is Map) {
      final id = extra['id'] ?? extra['store_id'] ?? extra['storeId'];
      return id?.toString();
    }

    if (extra != null) {
      try {
        return extra.id?.toString();
      } catch (_) {
        return null;
      }
    }

    return null;
  }

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    // Cache loading should happen at the app level or when needed, 
    // not on every dashboard mount to avoid rebuild loops.
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Watch the cache state to determine if Coffee Shops feature should show
    // This ensures buttons remain visible when returning from other routes
    // Watch the cache state
    // Watch only the randomMap property to avoid unnecessary rebuilds
    final String randomMap = ref.watch(cacheState.select((c) => c.randomMap ?? ''));
    final bool show = randomMap == 'Coffee Shops';

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: CustomScrollView(
        controller: _scrollController,
        slivers: [
          // App bar with settings button
          AdaptiveSliverAppBar(
            automaticallyImplyLeading: false,
            actions: [
              IconButton(
                onPressed: () {
                  context.push('/Settings');
                },
                icon: const Icon(Icons.settings),
              ),
            ],
          ),
          // Main content
          SliverList(
            delegate: SliverChildListDelegate(
              [
                // Store Setup Guidance
                GuidanceBar(
                  message: ref.l(
                    (localizations) =>
                        localizations.storeDashboardSetupGuidance,
                  ),
                  icon: Icons.rocket_launch_outlined,
                  actionLabel:
                      ref.l((localizations) => localizations.addProduct),
                  onAction: () => context.push('/EditProduct'),
                ),

                // Analytics Button (only for Coffee Shops)
                if (show)
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: CloudButton(
                      isPrimary: true,
                      name: ref.l(
                        (localizations) => localizations.analyticsDashboard,
                      ),
                      onPressed: () async {
                        final storeId = _storeIdFromExtra() ??
                            ref.read(currentStoreProvider)?.id ??
                            await ref
                                .read(coffeeShopServiceProvider)
                                .getCurrentUsersPrimaryStoreId();
                        if (storeId != null &&
                            storeId.isNotEmpty &&
                            context.mounted) {
                          context.push('/AnalyticsDashboard', extra: storeId);
                        } else if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                ref.l(
                                  (localizations) =>
                                      localizations.pleaseLogInToViewAnalytics,
                                ),
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ),
                if (show) const SizedBox(height: 16),

                // First row: Add Products, Edit Profile
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    runAlignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      CloudButton(
                        isPrimary: false,
                        name: ref.l((localizations) =>
                            localizations.addProducts ?? 'Add Products'),
                        onPressed: () {
                          if (context.mounted) {
                            context.push('/EditProduct');
                          }
                        },
                      ),
                      CloudButton(
                        isPrimary: false,
                        name: ref.l((localizations) =>
                            localizations.editProfile ?? 'Edit Profile'),
                        onPressed: () {
                          if (context.mounted) {
                            context.push('/EditStoreProfilePage');
                          }
                        },
                      ),
                    ],
                  ),
                ),

                // Second row: Orders, Post, Manage Tables (conditionally)
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    runAlignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      CloudButton(
                        isPrimary: false,
                        name: ref.l((localizations) =>
                            localizations.orders ?? 'Orders'),
                        onPressed: () {
                          if (context.mounted) {
                            context.push('/OrderPage');
                          }
                        },
                      ),
                      CloudButton(
                        isPrimary: false,
                        name: ref
                            .l((localizations) => localizations.post ?? 'Post'),
                        onPressed: () {
                          if (context.mounted) {
                            context.push('/AddPost');
                          }
                        },
                      ),
                      // Manage Tables button (only for Coffee Shops)
                      if (show)
                        CloudButton(
                          isPrimary: false,
                          name: ref.l(
                            (localizations) => localizations.manageTables,
                          ),
                          onPressed: () {
                            if (context.mounted) {
                              context.push('/ManageTables');
                            }
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
