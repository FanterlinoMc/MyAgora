// import 'package:cloud_firestore/cloud_firestore.dart'; // DEPRECATED
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:myagoraz/Widgets/Froms/post_from.dart';
import 'package:myagoraz/ui/store/dash_bord.dart';

import '../Widgets/design_tokens.dart';
import '../Widgets/Froms/add_business_from.dart';
import '../Widgets/Froms/edit_product_fileds.dart';
import '../Widgets/Froms/product.dart';
import '../Widgets/Froms/product_type.dart';
import '../Widgets/Froms/sign_in_page.dart';
import '../Widgets/navigation_bar.dart';
import '../Widgets/tab.dart';
import '../helpers/change_notifiiers.dart';
import '../helpers/app_logger.dart';
import '../providers/onboarding_providers.dart';
import '../providers/supabase_auth_providers.dart';
import '../services/supabase/auth/auth_redirect_config.dart';
import '../systems/In_store_cart.dart';
import '../systems/analytics_dashboard.dart';
import '../systems/edit_table_v2.dart';
import '../systems/in_store_order_page.dart';
import '../systems/menue_screens.dart';
import '../systems/table_management_grid.dart';
import '../systems/table_models.dart';
import '../systems/table_page_v2.dart';
import '../l10n/app_localizations.dart';
import '../ui/auth/auth_callback_page.dart';
import '../ui/checkout/checkout.dart';
import '../ui/pages/StoerViews/profile_view.dart';
import '../ui/pages/User/delivery_cart.dart';
import '../ui/pages/User/edit_profile_screen.dart';
import '../ui/pages/User/favorite.dart';
import '../ui/pages/User/orders.dart';
import '../ui/pages/User/settings_page.dart';
import '../ui/pages/User/user_profile.dart';
import '../ui/pages/User/you_page.dart';
import '../ui/pages/chat_list.dart';
import '../ui/pages/chat_screen.dart';
import '../ui/pages/more.dart';
import '../ui/pages/near_me_page.dart';
import '../ui/pages/explore/category_page.dart';
import '../ui/pages/explore/compare_page.dart';
import '../ui/reviews/earned_page.dart';
import '../ui/pages/User/order_page.dart';
import '../ui/store/owner_posts_page.dart';
import '../ui/store/components/owner_chrome.dart';
import '../ui/pages/explore/discover_page.dart';
import '../ui/Notification/notification_preferences_page.dart';
import '../ui/pages/notification_test_page.dart';
import '../ui/pages/notifications_page.dart';
import '../features/roles/role_selection_screen.dart';
import '../features/customers/customer_setup/customer_setup_screen.dart';
import '../features/stores/store_setup/store_setup_screen.dart';
import '../ui/pages/search_page.dart';
import '../ui/reviews/store_reviews_page.dart';
import '../ui/store/order_detail.dart';
import '../ui/store/orders.dart';
import '../ui/store/products/detail_page.dart';
import '../ui/store/products/product_view.dart';
import 'privacy_policy.dart';
import 'seo_meta.dart';
import 'streams_providers.dart';

// Optimized transition builder to reduce performance overhead
Widget _buildOptimizedTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  // Use simpler transitions for mobile to improve performance
  if (!kIsWeb) {
    return FadeTransition(
      opacity: animation,
      child: child,
    );
  }

  // Use more complex transitions for web
  return ScaleTransition(
    alignment: Alignment.bottomCenter,
    scale: animation,
    child: FadeTransition(
      opacity: animation,
      child: child,
    ),
  );
}

class SeoNavigatorObserver extends NavigatorObserver {
  void _updateForUri(Uri uri) {
    // Only run SEO updates on web platform
    if (!kIsWeb) return;

    final path = uri.path;
    final isHome = path == '/' || path.isEmpty;
    final title = isHome
        ? 'MyAgora – براندات مصرية محلية في مكان واحد'
        : 'MyAgora';

    // Batch SEO updates to reduce DOM manipulation
    SeoMetaHelper.setTitle(title);
    SeoMetaHelper.setMeta(
      name: 'description',
      content:
          'اكتشف براندات ومتاجر مصرية محلية، شوف منتجاتها وأسعارها ومنشوراتها، واطلب منها من التطبيق.',
    );
    SeoMetaHelper.setProperty(property: 'og:title', content: title);
    SeoMetaHelper.setProperty(property: 'og:url', content: uri.toString());
    SeoMetaHelper.setCanonical(uri.toString());

    if (isHome) {
      SeoMetaHelper.setJsonLd('website', {
        '@context': 'https://schema.org',
        '@type': 'WebSite',
        'name': 'MyAgora',
        'url': uri.origin,
        'potentialAction': {
          '@type': 'SearchAction',
          'target': '${uri.origin}/SearchScreen?q={search_term_string}',
          'query-input': 'required name=search_term_string'
        }
      });
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _updateForUri(Uri.base);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _updateForUri(Uri.base);
  }
}

class RoutingNavigatorObserver extends NavigatorObserver {
  String _routeLabel(Route<dynamic>? route) {
    if (route == null) {
      return '<none>';
    }

    final settings = route.settings;
    if (settings.name != null && settings.name!.trim().isNotEmpty) {
      return settings.name!;
    }

    final routeString = route.toString();
    return routeString.isEmpty ? route.runtimeType.toString() : routeString;
  }

  void _logTransition(
    String action, {
    Route<dynamic>? from,
    Route<dynamic>? to,
  }) {
    AppLogger.info(
      'route_transition action=$action from=${_routeLabel(from)} to=${_routeLabel(to)}',
    );
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _logTransition('push', from: previousRoute, to: route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _logTransition('pop', from: route, to: previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _logTransition('replace', from: oldRoute, to: newRoute);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    _logTransition('remove', from: route, to: previousRoute);
  }
}

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

String? _trimmedOrNull(String? value) {
  final normalized = value?.trim();
  if (normalized == null || normalized.isEmpty) {
    return null;
  }
  return normalized;
}

String productLocation({
  required String productId,
  String? storeId,
}) {
  final normalizedProductId = _trimmedOrNull(productId);
  if (normalizedProductId == null) {
    return '/DetailPage';
  }
  final normalizedStoreId = _trimmedOrNull(storeId);
  return Uri(
    path: '/product/$normalizedProductId',
    queryParameters: {
      if (normalizedStoreId != null) 'storeId': normalizedStoreId,
    },
  ).toString();
}

String profileLocation(String targetId) {
  final normalizedTargetId = _trimmedOrNull(targetId);
  if (normalizedTargetId == null) {
    return '/ProfileView';
  }
  return '/p/$normalizedTargetId';
}

bool isPublicAppPath(String path) {
  return path == '/' ||
      path == '/NaviBar' ||
      path == '/SearchScreen' ||
      // The ranking board. Public for the same reason `/` and `/SearchScreen`
      // are: it is the product's front page, browsable without an account, and
      // 4d's "Open the board" link would otherwise bounce a signed-out reader
      // to sign-in from a feed they were already reading.
      path == '/Ranked' ||
      // A category's list, reached from the board. Public for the same
      // reason: browsing stores needs no account.
      path.startsWith('/Category/') ||
      // How a place is earned, in general and for one business, and a
      // store's reviews: read-only, linked from public pages.
      path == '/earned' ||
      // Compare: read-only, and a shared ?ids= link must open signed out.
      path == '/compare' ||
      (path.startsWith('/store/') &&
          (path.endsWith('/reviews') || path.endsWith('/earned'))) ||
      path == '/Privacy' ||
      path == '/DetaliPage' ||
      // `/NotificationTest` was public. That page writes REAL notification
      // rows, so anyone who typed the URL could post to their own inbox, and
      // a signed-out visitor reached a diagnostics screen. It now needs an
      // account like any other internal page, and the route itself is debug
      // only (see its GoRoute).
      path == '/DetailPage' ||
      path == '/ProfileView' ||
      path == '/cloudehub/menu' ||
      path == '/cloudehub/cart' ||
      path == '/cloudehub/order' ||
      path.startsWith('/table/') ||
      path.startsWith('/product/') ||
      path.startsWith('/p/');
}

bool isAuthBypassLinkPath(String path) {
  return path == '/DetailPage' ||
      path == '/cloudehub/menu' ||
      path == '/cloudehub/cart' ||
      path == '/cloudehub/order' ||
      path.startsWith('/table/') ||
      path.startsWith('/product/') ||
      path.startsWith('/p/');
}

String signInLocation({String? from}) {
  final normalizedFrom = _trimmedOrNull(from);
  if (normalizedFrom == null ||
      normalizedFrom == '/SignInPage' ||
      normalizedFrom == '/auth/callback') {
    return '/SignInPage';
  }

  return Uri(
    path: '/SignInPage',
    queryParameters: {'from': normalizedFrom},
  ).toString();
}

String _resolvedAuthenticatedLocation(
  AppOnboardingStep onboarding, {
  String? from,
}) {
  // Only a relative in-app path is honoured. `/SignInPage?from=//evil.com`
  // used to be accepted here and handed to `go`; both callers now get the
  // same check the OAuth callback applies (2026-09-14).
  final normalizedFrom =
      AuthRedirectConfig.safeInAppPath(_trimmedOrNull(from));
  final isSafeDestination = normalizedFrom != null &&
      normalizedFrom != '/SignInPage' &&
      normalizedFrom != '/auth/callback';

  switch (onboarding) {
    // Onboarding hands `from` on to its next step, so a new account ends
    // on the page it signed in from (fix pass C).
    case AppOnboardingStep.needsRoleSelection:
      return AuthRedirectConfig.withReturnPath(
          '/onboarding/role-selection', normalizedFrom);
    case AppOnboardingStep.needsCustomerProfileSetup:
      return AuthRedirectConfig.withReturnPath(
          '/onboarding/customer-setup', normalizedFrom);
    case AppOnboardingStep.needsStoreProfileSetup:
      return AuthRedirectConfig.withReturnPath(
          '/onboarding/business-setup', normalizedFrom);
    case AppOnboardingStep.completedStoreOwner:
    case AppOnboardingStep.completedCustomer:
      return isSafeDestination ? normalizedFrom : '/';
    case AppOnboardingStep.loading:
      return AuthRedirectConfig.withReturnPath(
          '/auth/callback', normalizedFrom);
    case AppOnboardingStep.error:
      return '/SignInPage';
    case AppOnboardingStep.notAuthenticated:
      return '/SignInPage';
  }
}

class _LegacyProductDetailWrapper extends ConsumerWidget {
  const _LegacyProductDetailWrapper();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cache = ref.watch(cacheState);
    final cachedProductId = _trimmedOrNull(cache.dcoId?.toString());
    final cachedStoreId = _trimmedOrNull(cache.collectionName?.toString());

    if (cachedProductId == null) {
      return const DetailPage();
    }

    return DetailPage(
      productId: cachedProductId,
      storeId: cachedStoreId,
    );
  }
}

class _LegacyProfileWrapper extends ConsumerWidget {
  const _LegacyProfileWrapper();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cache = ref.watch(cacheState);
    final selectedStoreId = ref.watch(selectedStoreIdProvider);
    final targetId = _trimmedOrNull(cache.randomString?.toString()) ??
        _trimmedOrNull(cache.userId?.toString()) ??
        _trimmedOrNull(selectedStoreId);

    if (targetId == null) {
      return const ProfileView();
    }

    return _ProfileDirectWrapper(userId: targetId);
  }
}

class _AddProductRouteGate extends ConsumerWidget {
  const _AddProductRouteGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authStateStraem);

    return authAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => _OwnerStoreLoadFailed(
        onRetry: () => ref.invalidate(authStateStraem),
      ),
      data: (user) {
        if (user == null) {
          return const SignInPage();
        }

        final storeAsync = ref.watch(getStore(user.uid));
        return storeAsync.when(
          loading: () => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
          error: (_, __) => _OwnerStoreLoadFailed(
            onRetry: () => ref.invalidate(getStore(user.uid)),
          ),
          data: (stores) {
            if (stores.isEmpty) {
              return const AddBusiness();
            }

            final store = stores.first;
            final hasConfiguredCategories = [
              store.productType0,
              store.productType1,
              store.productType2,
              store.productType3,
            ].any((value) => value.trim().isNotEmpty);

            if (!hasConfiguredCategories) {
              return const ProductType();
            }

            return const AddProduct();
          },
        );
      },
    );
  }
}

class _EditStoreProfileRoute extends ConsumerWidget {
  const _EditStoreProfileRoute();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authAsync = ref.watch(authStateStraem);

    return authAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => _OwnerStoreLoadFailed(
        onRetry: () => ref.invalidate(authStateStraem),
      ),
      data: (user) {
        if (user == null) {
          return const SignInPage();
        }

        final storeAsync = ref.watch(getStore(user.uid));
        return storeAsync.when(
          loading: () => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
          error: (_, __) => _OwnerStoreLoadFailed(
            onRetry: () => ref.invalidate(getStore(user.uid)),
          ),
          data: (stores) {
            final existingStore = stores.isNotEmpty ? stores.first : null;
            return AddBusiness(
              storeModel: existingStore,
              isOnboarding: false,
              onComplete: () {
                if (!context.mounted) {
                  return;
                }
                if (Navigator.of(context).canPop()) {
                  context.pop();
                } else {
                  context.go('/');
                }
              },
            );
          },
        );
      },
    );
  }
}

/// Shown when the signed-in owner's account or store can't be read.
///
/// Both owner routes used to fall back to a form here: the add-product gate
/// opened AddProduct with no store, and edit store opened AddBusiness, which
/// on an existing owner reads as "create a store" and could make a second
/// one. A failed read is not "no store"; it says so and offers Retry.
class _OwnerStoreLoadFailed extends StatelessWidget {
  const _OwnerStoreLoadFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AgoraTokens.s22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l10n.somethingWentWrong,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AgoraTokens.s14),
              FilledButton(
                onPressed: onRetry,
                child: Text(l10n.retry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileDirectWrapper extends ConsumerStatefulWidget {
  final String userId;
  const _ProfileDirectWrapper({required this.userId});

  @override
  ConsumerState<_ProfileDirectWrapper> createState() =>
      _ProfileDirectWrapperState();
}

class _ProfileDirectWrapperState extends ConsumerState<_ProfileDirectWrapper> {
  /// Whether the cache carries THIS route's target yet.
  ///
  /// The cache write has to stay in a post-frame callback (notifying
  /// `cacheState`'s listeners mid-build throws), but building [ProfileView]
  /// before the write lands meant `_resolveProfileTargetId` fell through its
  /// candidate list — stale previous-profile id, then the signed-in user's own
  /// id — so a store owner opening someone else's shared /p/ link could see
  /// their OWN store for the first frame(s). Found by the design/2b child.
  ///
  /// Gating the child on this flag makes the first frame a spinner instead of
  /// the wrong store; resolution providers are autoDispose and unwatched until
  /// ProfileView builds, so nothing resolves early either.
  bool _cacheReady = false;

  @override
  void initState() {
    super.initState();
    _updateCache();
  }

  @override
  void didUpdateWidget(_ProfileDirectWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      setState(() => _cacheReady = false);
      _updateCache();
    }
  }

  void _updateCache() {
    if (widget.userId.isEmpty) {
      // Nothing to point at; let ProfileView fall back to its own resolution
      // (the signed-in user's profile), which is correct for an empty target.
      _cacheReady = true;
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cache = ref.read(cacheState);
      cache.chanageRandomString(widget.userId);
      cache.chanageUserId(widget.userId);
      cache.chanageRouterId(widget.userId);
      setState(() => _cacheReady = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_cacheReady) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return const ProfileView();
  }
}

final routerRefreshListenableProvider = Provider<Listenable>((ref) {
  // This helps GoRouter know when to re-run the redirect logic
  final notifier = ValueNotifier<AppOnboardingStep>(AppOnboardingStep.loading);
  ref.listen(onboardingStateProvider, (previous, next) {
    if (previous != next) {
      AppLogger.info('onboarding_state_changed from=$previous to=$next');
    }
    notifier.value = next;
  });
  ref.onDispose(notifier.dispose);
  return notifier;
});

// Canonical router provider that handles redirects reactively
final routerProvider = Provider<GoRouter>((ref) {
  // An owner route: the page inside `OwnerChrome`, which draws the shell's
  // owner navigation around it in owner mode (merchant, 2026-11-30) and is a
  // pass-through otherwise. In owner mode the page appears without the web
  // scale-in, which would otherwise animate the navigation in with it on
  // every tap; outside it the transition is unchanged. One page type either
  // way, so a change of mode updates the route instead of replacing it.
  Page<void> ownerRoutePage(
    GoRouterState state,
    OwnerDestination current,
    Widget child,
  ) {
    // Both durations: the builder below draws no animation in owner mode, so
    // a 300 ms reverse would leave a popped page frozen on screen.
    final Duration duration = ref.read(ownerNavActiveProvider)
        ? Duration.zero
        : const Duration(milliseconds: 300);
    return CustomTransitionPage<void>(
      key: state.pageKey,
      child: OwnerChrome(current: current, child: child),
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      transitionsBuilder: (context, animation, secondaryAnimation, child) =>
          ref.read(ownerNavActiveProvider)
              ? child
              : _buildOptimizedTransition(
                  context,
                  animation,
                  secondaryAnimation,
                  child,
                ),
    );
  }

  final router = GoRouter(
    navigatorKey: appNavigatorKey,
    observers: [SeoNavigatorObserver(), RoutingNavigatorObserver()],
    refreshListenable: ref.watch(routerRefreshListenableProvider),
    redirect: (context, state) {
      final onboarding = ref.read(onboardingStateProvider);
      final currentPath = state.uri.path.isEmpty ? '/' : state.uri.path;
      final currentLocation = state.uri.toString();
      final hasSession = ref.read(currentUserIdProvider) != null;
      final isLoggingIn = currentPath == '/SignInPage';
      final isAuthCallback = currentPath == '/auth/callback';
      final isAuthBypassLink = isAuthBypassLinkPath(currentPath);
      String? redirectTarget;
      String? redirectReason;

      AppLogger.debug(
        'redirect_check path=$currentPath location=$currentLocation step=$onboarding hasSession=$hasSession',
      );

      void scheduleRedirect(String target, String reason) {
        redirectTarget = target;
        redirectReason = reason;
      }

      if (currentPath == '/DetaliPage') {
        scheduleRedirect(
          Uri(
            path: '/DetailPage',
            queryParameters: state.uri.queryParameters.isEmpty
                ? null
                : state.uri.queryParameters,
          ).toString(),
          'legacy_detail_typo',
        );
      } else if (currentPath == '/NaviBar') {
        scheduleRedirect('/', 'legacy_home_alias');
      } else if (currentPath == '/Profile') {
        // Feature 18: the legacy owner page is retired. Before the auth
        // branch, so a signed-out visitor is not sent to sign-in first.
        // An owner lands on their Business tab, everyone else on home
        // (CTO, 2026-09-17).
        scheduleRedirect(
          onboarding == AppOnboardingStep.completedStoreOwner ? '/?tab=you' : '/',
          'legacy_profile_retired',
        );
      } else if (isAuthBypassLink) {
        redirectTarget = null;
      } else if (onboarding == AppOnboardingStep.notAuthenticated) {
        if (isLoggingIn || isAuthCallback || isPublicAppPath(currentPath)) {
          redirectTarget = null;
        } else {
          scheduleRedirect(
            signInLocation(from: currentLocation),
            'protected_route_requires_auth',
          );
        }
      } else if (onboarding == AppOnboardingStep.loading) {
        if (hasSession && !isAuthCallback) {
          scheduleRedirect(
            AuthRedirectConfig.withReturnPath(
              '/auth/callback',
              AuthRedirectConfig.returnPathOf(state.uri),
            ),
            'awaiting_onboarding_resolution',
          );
        }
      } else if (onboarding == AppOnboardingStep.error) {
        if (hasSession && !isAuthCallback && !isLoggingIn) {
          scheduleRedirect(
            AuthRedirectConfig.withReturnPath(
              '/auth/callback',
              AuthRedirectConfig.returnPathOf(state.uri),
            ),
            'onboarding_resolution_error',
          );
        }
      } else if (isLoggingIn) {
        final redirectTarget = _resolvedAuthenticatedLocation(
          onboarding,
          from: state.uri.queryParameters['from'],
        );
        if (redirectTarget != currentLocation &&
            redirectTarget != currentPath) {
          scheduleRedirect(redirectTarget, 'authenticated_user_hit_sign_in');
        }
      } else if (isAuthCallback) {
        // Web OAuth returns here with the pre-sign-in destination as `?from=`
        // (AuthRedirectConfig.webCallbackUri). Only an in-app relative path is
        // honoured; anything else lands on `/` as before.
        scheduleRedirect(
          _resolvedAuthenticatedLocation(
            onboarding,
            from: AuthRedirectConfig.safeInAppPath(
              state.uri.queryParameters[AuthRedirectConfig.fromQueryParameter],
            ),
          ),
          'auth_callback_completed',
        );
      } else {
        switch (onboarding) {
          case AppOnboardingStep.needsRoleSelection:
            if (currentPath != '/onboarding/role-selection') {
              scheduleRedirect(
                AuthRedirectConfig.withReturnPath(
                  '/onboarding/role-selection',
                  AuthRedirectConfig.returnPathOf(state.uri),
                ),
                'role_selection_required',
              );
            }
            break;
          case AppOnboardingStep.needsCustomerProfileSetup:
            if (currentPath != '/onboarding/customer-setup') {
              scheduleRedirect(
                AuthRedirectConfig.withReturnPath(
                  '/onboarding/customer-setup',
                  AuthRedirectConfig.returnPathOf(state.uri),
                ),
                'customer_setup_required',
              );
            }
            break;
          case AppOnboardingStep.needsStoreProfileSetup:
            if (currentPath != '/onboarding/business-setup') {
              scheduleRedirect(
                AuthRedirectConfig.withReturnPath(
                  '/onboarding/business-setup',
                  AuthRedirectConfig.returnPathOf(state.uri),
                ),
                'store_setup_required',
              );
            }
            break;
          case AppOnboardingStep.completedStoreOwner:
            if (currentPath.startsWith('/onboarding/')) {
              scheduleRedirect('/', 'completed_store_owner_left_onboarding');
            }
            break;
          case AppOnboardingStep.completedCustomer:
            // A shopper part-way through "Open a store" may be on store
            // setup; they are no longer held there (fix pass C).
            if (currentPath == '/onboarding/business-setup' &&
                ref.read(storeSetupPendingProvider)) {
              break;
            }
            if (currentPath.startsWith('/onboarding/')) {
              // Shopper setup just finished: the page they signed in from.
              scheduleRedirect(
                AuthRedirectConfig.returnPathOf(state.uri) ?? '/',
                'completed_customer_blocked_from_setup',
              );
            } else if (currentPath == '/Dashboard' ||
                currentPath == '/OwnerPosts') {
              scheduleRedirect('/', 'completed_customer_blocked_from_setup');
            }
            break;
          case AppOnboardingStep.loading:
          case AppOnboardingStep.notAuthenticated:
          case AppOnboardingStep.error:
            break;
        }
      }

      if (redirectTarget != null &&
          (redirectTarget == currentLocation ||
              redirectTarget == currentPath)) {
        redirectTarget = null;
        redirectReason = null;
      }

      if (redirectTarget != null) {
        AppLogger.info(
          'redirect_decision from=$currentLocation to=$redirectTarget reason=$redirectReason step=$onboarding hasSession=$hasSession',
        );
      }

      return redirectTarget;
    },
    routes: <GoRoute>[
      GoRoute(
        path: '/auth/callback',
        name: 'auth-callback',
        pageBuilder: (BuildContext context, GoRouterState state) {
          return NoTransitionPage(
            key: state.pageKey,
            child: const AuthCallbackPage(),
          );
        },
      ),
      GoRoute(
        path: '/',
        builder: (BuildContext context, GoRouterState state) {
          // The shell follows the WIDTH, not the platform.
          //
          // This was `kIsWeb ? MyTab() : NaviBar()`, and `kIsWeb` is true in a
          // phone browser — so every visitor to myagoraz.web.app on a phone got
          // the five-tab desktop shell, and `NaviBar` (the redesign's mobile
          // shell: Ranked · Feed · Near me · You) only ever appeared in a
          // native build, which is not shipped. The whole mobile navigation of
          // the redesign was therefore unreachable on the live product, while
          // every screen inside it correctly switched composition at
          // `AgoraTokens.webBreakpoint`. Same breakpoint here, so the shell and
          // the screen it frames always agree.
          final tab = state.uri.queryParameters['tab'];
          return AgoraTokens.isWeb(context)
              ? MyTab(initialTab: tab)
              : NaviBar(initialTab: tab);
        },
      ),
      GoRoute(
        path: '/onboarding/role-selection',
        name: 'onboarding-role-selection',
        pageBuilder: (context, state) {
          return NoTransitionPage(
            key: ValueKey('onboarding-role-selection_${state.uri}'),
            child: const RoleSelectionScreen(),
          );
        },
      ),
      GoRoute(
        path: '/onboarding/business-setup',
        name: 'onboarding-business-setup',
        pageBuilder: (context, state) {
          return NoTransitionPage(
            key: ValueKey('onboarding-business-setup_${state.uri}'),
            child: const StoreSetupScreen(),
          );
        },
      ),
      GoRoute(
        path: '/onboarding/customer-setup',
        name: 'onboarding-customer-setup',
        pageBuilder: (context, state) {
          return NoTransitionPage(
            key: ValueKey('onboarding-customer-setup_${state.uri}'),
            child: const CustomerSetupScreen(),
          );
        },
      ),
      GoRoute(
        path: '/chatPage',
        name: 'chatPage',
        pageBuilder: (context, state) {
          final args = ChatPageArgs.fromExtra(state.extra);
          return CustomTransitionPage(
            key: ValueKey(
              'chatPage_${args.roomId}_${args.userId}_${args.returnRouteName}',
            ),
            child: ChatPage(
              args: args,
            ),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/Profile',
        name: 'Profile',
        // Retired (feature 18). Kept as a route so an old link matches.
        redirect: (context, state) => '/',
      ),
      GoRoute(
        path: '/store/:storeId/reviews',
        name: 'storeReviews',
        pageBuilder: (context, state) {
          final storeId = state.pathParameters['storeId'] ?? '';
          return CustomTransitionPage(
            key: ValueKey('storeReviews_${state.uri}'),
            child: StoreReviewsPage(storeId: storeId),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/store/:storeId/earned',
        name: 'StoreEarned',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: ValueKey('storeEarned_${state.uri}'),
          child: EarnedPage(storeId: state.pathParameters['storeId']),
          transitionsBuilder: _buildOptimizedTransition,
        ),
      ),
      GoRoute(
        path: '/compare',
        name: 'Compare',
        pageBuilder: (context, state) {
          final ids = state.uri.queryParameters['ids']
              ?.split(',')
              .map((id) => id.trim())
              .where((id) => id.isNotEmpty)
              .toList();
          return CustomTransitionPage(
            key: state.pageKey,
            child: ComparePage(
              storeIds: ids == null || ids.isEmpty ? null : ids,
            ),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/earned',
        name: 'Earned',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: const EarnedPage(),
          transitionsBuilder: _buildOptimizedTransition,
        ),
      ),
      GoRoute(
        path: '/CartPage',
        name: 'CartPage',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const CartPage(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/FreeUser',
        name: 'FreeUser',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const UserProfile(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/ChatList',
        name: 'ChatList',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: ChatList(senderInfo: state.extra),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/More',
        name: 'More',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const More(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/NearMe',
        name: 'NearMe',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const NearMePage(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      // The live ranking board, screen 1a. Added for 4d, whose right rail links
      // to it: the board was reachable only as a tab inside either shell, and a
      // screen cannot switch a tab it does not own. `DiscoverPage` carries its
      // own Scaffold and reads nothing from the shell, so it stands alone here.
      GoRoute(
        path: '/Ranked',
        name: 'Ranked',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const DiscoverPage(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      // Every store in one category (redesign 1e): filters, sort, compare
      // two. The board links here instead of repeating the list under
      // itself. The parameter is the database spelling, URL-encoded.
      GoRoute(
        path: '/Category/:category',
        name: 'Category',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: CategoryPage(
              category: state.pathParameters['category'] ?? 'All',
            ),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/ReviewPage',
        name: 'ReviewPage',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child:
              const ProfileView(), // Fallback to profile if someone hits this
          transitionsBuilder: _buildOptimizedTransition,
        ),
      ),
      GoRoute(
        path: '/SearchScreen',
        name: 'SearchScreen',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const SearchScreen(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/DetailPage',
        name: 'DetailPage',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const _LegacyProductDetailWrapper(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/DetaliPage',
        redirect: (context, state) {
          return Uri(
            path: '/DetailPage',
            queryParameters: state.uri.queryParameters.isEmpty
                ? null
                : state.uri.queryParameters,
          ).toString();
        },
      ),
      GoRoute(
        path: '/product/:productId',
        name: 'product_direct',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: Consumer(builder: (context, ref, _) {
              final productId = state.pathParameters['productId'] ?? '';
              final storeId = state.uri.queryParameters['storeId'];
              return DetailPage(
                productId: productId,
                storeId: storeId,
              );
            }),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/SignInPage',
        name: 'SignInPage',
        pageBuilder: (context, state) {
          return NoTransitionPage(
            key: state.pageKey,
            child: const SignInPage(),
          );
        },
      ),
      GoRoute(
        path: '/AddBusiness',
        name: 'AddBusiness',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const AddBusiness(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/NaviBar',
        name: 'NaviBar',
        redirect: (context, state) {
          return '/';
        },
      ),
      GoRoute(
        path: '/OrderPage',
        name: 'OrderPage',
        pageBuilder: (context, state) {
          return ownerRoutePage(
            state,
            OwnerDestination.orders,
            const OrderPage(),
          );
        },
      ),
      GoRoute(
        path: '/OrderDetail',
        name: 'OrderDetail',
        pageBuilder: (context, state) {
          return ownerRoutePage(
            state,
            OwnerDestination.orders,
            OrderDetailPage(orderId: state.extra as String?),
          );
        },
      ),
      GoRoute(
        path: '/AddProduct',
        name: 'AddProduct',
        pageBuilder: (context, state) {
          return ownerRoutePage(
            state,
            OwnerDestination.offer,
            const _AddProductRouteGate(),
          );
        },
      ),
      GoRoute(
        path: '/ProductView',
        name: 'ProductView',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const ProductView(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      // My business → Posts & chat (redesign owner-posts.html).
      GoRoute(
        path: '/OwnerPosts',
        name: 'OwnerPosts',
        pageBuilder: (context, state) => ownerRoutePage(
          state,
          OwnerDestination.posts,
          const OwnerPostsPage(),
        ),
      ),
      GoRoute(
        path: '/Dashboard',
        name: 'Dashboard',
        pageBuilder: (context, state) {
          return ownerRoutePage(
            state,
            OwnerDestination.insights,
            Dashboard(
              storeInfo: state.extra,
            ),
          );
        },
      ),
      GoRoute(
        path: '/ProfileView',
        name: 'ProfileView',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const _LegacyProfileWrapper(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/p/:userId',
        name: 'profile_direct',
        pageBuilder: (context, state) {
          final userId = state.pathParameters['userId'] ?? '';
          return CustomTransitionPage(
            key: state.pageKey,
            child: _ProfileDirectWrapper(userId: userId),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/ProductType',
        name: 'ProductType',
        pageBuilder: (context, state) {
          return ownerRoutePage(
            state,
            OwnerDestination.offer,
            const ProductType(),
          );
        },
      ),
      GoRoute(
        path: '/Privacy',
        name: 'Privacy',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const Privacy(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/AddPost',
        name: 'AddPost',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const AddPost(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/CheckOut',
        name: 'CheckOut',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const CheckOut(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      // One order's details as its own page (redesign orders.html). Signed-in
      // only: not in isPublicAppPath, so a cold link goes through sign-in.
      GoRoute(
        path: '/UserOrders/:orderId',
        name: 'ShopperOrder',
        pageBuilder: (context, state) => CustomTransitionPage(
          key: state.pageKey,
          child: ShopperOrderPage(
            orderId: state.pathParameters['orderId'] ?? '',
          ),
          transitionsBuilder: _buildOptimizedTransition,
        ),
      ),
      GoRoute(
        path: '/UserOrders',
        name: 'UserOrders',
        pageBuilder: (context, state) {
          // `?orderId=` comes from a status notification: the shopper tapped a
          // change to one order, so the list opens that order's sheet rather
          // than making them find it. An unknown id is ignored by the page.
          final orderId = state.uri.queryParameters['orderId']?.trim();
          return CustomTransitionPage(
            key: state.pageKey,
            child: UserOrders(
              focusOrderId:
                  orderId == null || orderId.isEmpty ? null : orderId,
            ),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/EditProfilePage',
        name: 'EditProfilePage',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const EditProfilePage(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/EditStoreProfilePage',
        name: 'EditStoreProfilePage',
        pageBuilder: (context, state) {
          return ownerRoutePage(
            state,
            OwnerDestination.page,
            const _EditStoreProfileRoute(),
          );
        },
      ),
      GoRoute(
        path: '/EditProduct',
        name: 'EditProduct',
        pageBuilder: (context, state) {
          return ownerRoutePage(
            state,
            OwnerDestination.offer,
            const EditProductFields(),
          );
        },
      ),
      GoRoute(
        path: '/NotificationsPage',
        name: 'NotificationsPage',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: NotificationsPage(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        // What the reader is told about: per-kind switches and quiet hours.
        // Signed-in only, so it is deliberately absent from isPublicAppPath.
        path: '/NotificationSettings',
        name: 'NotificationSettings',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const NotificationPreferencesPage(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/NotificationTest',
        name: 'NotificationTest',
        // Debug builds only: the page writes real rows to the signed-in
        // account's inbox. In a release build the URL goes home instead.
        redirect: (context, state) => kDebugMode ? null : '/',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const NotificationTestPage(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/FavoritePage',
        name: 'FavoritePage',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const FavoritePage(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      // The account page as a destination of its own.
      //
      // The fourth tab used to *be* this page. Since the storefront became an
      // owner's main profile that tab opens their shop instead, so the page
      // needs a door of its own — this is the one the owner's header knocks
      // on, and it is why nothing on screen 2g/4f became unreachable: orders,
      // favourites, cart, reviews, chats, settings, edit profile, sign out and
      // the Business row are all still one tap away.
      //
      // [YouPage] directly rather than `OwnerStorefrontPage`, which would send
      // an owner straight back to the storefront they came from. For a shopper
      // the two are the same page; `/More` is the same door under its old
      // name.
      GoRoute(
        path: '/Account',
        name: 'Account',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            // `AccountRoutePage`, not `YouPage` bare: this is a PUSH, and the
            // page itself is built to be a tab, so it carries no back
            // affordance. The wrapper adds one; the tab keeps its own
            // composition.
            child: const AccountRoutePage(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/Settings',
        name: 'Settings',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const SettingsPage(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/CreateTables',
        name: 'CreateTables',
        pageBuilder: (context, state) {
          final table = state.extra is CoffeeShopTable
              ? state.extra as CoffeeShopTable
              : null;
          return CustomTransitionPage(
            key: state.pageKey,
            child: EditTableV2(existingTable: table),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/ManageTables',
        name: 'ManageTables',
        pageBuilder: (context, state) {
          return CustomTransitionPage(
            key: state.pageKey,
            child: const ManageTablesV2(),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/table/:tableId',
        name: 'table',
        pageBuilder: (context, state) {
          final tableId = state.pathParameters['tableId'] ?? '';
          final storeId = state.uri.queryParameters['storeId'] ?? '';
          // The table's QR token from the scanned link (CTO, 2026-09-15: a
          // guest's café order needs it).
          final qrToken = state.uri.queryParameters['qr'];
          return CustomTransitionPage(
            key: state.pageKey,
            child: TablePageV2(
              tableId: tableId,
              storeId: storeId,
              qrToken: qrToken,
            ),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/cloudehub/menu',
        name: 'cloudehub_menu',
        pageBuilder: (context, state) {
          final tableId = state.uri.queryParameters['tableId'] ??
              (state.extra as Map<String, dynamic>?)?['tableId'] as String? ??
              '';
          final storeId = state.uri.queryParameters['storeId'] ??
              (state.extra as Map<String, dynamic>?)?['storeId'] as String? ??
              '';
          final orderId = state.uri.queryParameters['orderId'] ??
              (state.extra as Map<String, dynamic>?)?['orderId'] as String?;
          final qrToken = state.uri.queryParameters['qr'] ??
              (state.extra as Map<String, dynamic>?)?['qr'] as String?;
          return CustomTransitionPage(
            key: state.pageKey,
            child: MenuScreenV2(
              tableId: tableId,
              storeId: storeId,
              orderId: orderId,
              qrToken: qrToken,
            ),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/AnalyticsDashboard',
        name: 'AnalyticsDashboard',
        pageBuilder: (context, state) {
          final storeId = state.extra is String
              ? state.extra as String
              : state.uri.queryParameters['storeId'] ?? '';
          // Analytics sits under Insights in the owner navigation.
          if (storeId.isEmpty) {
            return ownerRoutePage(
              state,
              OwnerDestination.insights,
              Scaffold(
                appBar: AppBar(
                  title: Builder(
                    builder: (context) => Text(
                      AppLocalizations.of(context)!.analyticsDashboard,
                    ),
                  ),
                ),
                body: Builder(
                  builder: (context) => Center(
                    child: Text(
                      AppLocalizations.of(context)!
                          .storeIdNotFoundPleaseLogInAgain,
                    ),
                  ),
                ),
              ),
            );
          }
          return ownerRoutePage(
            state,
            OwnerDestination.insights,
            AnalyticsDashboard(storeId: storeId),
          );
        },
      ),
      GoRoute(
        path: '/cloudehub/cart',
        name: 'cloudehub_cart',
        pageBuilder: (context, state) {
          final tableId = state.uri.queryParameters['tableId'] ??
              (state.extra as Map<String, dynamic>?)?['tableId'] as String? ??
              '';
          final storeId = state.uri.queryParameters['storeId'] ??
              (state.extra as Map<String, dynamic>?)?['storeId'] as String? ??
              '';
          final orderId = state.uri.queryParameters['orderId'] ??
              (state.extra as Map<String, dynamic>?)?['orderId'] as String?;
          final qrToken = state.uri.queryParameters['qr'] ??
              (state.extra as Map<String, dynamic>?)?['qr'] as String?;
          return CustomTransitionPage(
            key: state.pageKey,
            child: CartScreenV2(
              tableId: tableId,
              storeId: storeId,
              orderId: orderId,
              qrToken: qrToken,
            ),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
      GoRoute(
        path: '/cloudehub/order',
        name: 'cloudehub_order',
        pageBuilder: (context, state) {
          final tableId = state.uri.queryParameters['tableId'] ??
              (state.extra as Map<String, dynamic>?)?['tableId'] as String? ??
              '';
          final storeId = state.uri.queryParameters['storeId'] ??
              (state.extra as Map<String, dynamic>?)?['storeId'] as String? ??
              '';
          final orderId = state.uri.queryParameters['orderId'] ??
              (state.extra as Map<String, dynamic>?)?['orderId'] as String? ??
              '';
          final qrToken = state.uri.queryParameters['qr'] ??
              (state.extra as Map<String, dynamic>?)?['qr'] as String?;
          return CustomTransitionPage(
            key: state.pageKey,
            child: InStoreOrderPage(
              tableId: tableId,
              storeId: storeId,
              orderId: orderId,
              qrToken: qrToken,
            ),
            transitionsBuilder: _buildOptimizedTransition,
          );
        },
      ),
    ],
  );

  // Update global clowdRouter for static access
  clowdRouter = router;

  return router;
});

// IMPORTANT: Keep clowdRouter non-final so it can be updated by the provider
late GoRouter clowdRouter;

// Normalize a location string and navigate using the app's main router.
// Accepts either a path (e.g. `/product/123`) or a full absolute URL
// (`https://myagoraz.com/product/123?storeId=...`). If an absolute
// URL is provided it is converted to a path+query form before calling
// `clowdRouter.go(...)` so GoRouter will match the existing app routes.
String normalizeLocation(String location) {
  try {
    final uri = Uri.parse(location);
    // If the parsed URI has a scheme (http/https) treat it as absolute.
    if (uri.scheme.isNotEmpty) {
      final normalized = Uri(
          path: uri.path,
          queryParameters:
              uri.queryParameters.isEmpty ? null : uri.queryParameters);
      return normalized.toString();
    }
  } catch (_) {
    // ignore parse errors and fall back to original string
  }
  return location;
}

void clowdGo(String location, {String source = 'imperative'}) {
  final normalized = normalizeLocation(location);
  AppLogger.info(
    'navigation_request action=go source=$source target=$normalized',
  );
  clowdRouter.go(normalized);
}

void clowdReplace(String location, {String source = 'imperative'}) {
  final normalized = normalizeLocation(location);
  AppLogger.info(
    'navigation_request action=replace source=$source target=$normalized',
  );
  clowdRouter.replace(normalized);
}

void clowdGoNamed(
  String name, {
  Map<String, String> pathParameters = const <String, String>{},
  Map<String, String> queryParameters = const <String, String>{},
  Object? extra,
  String source = 'imperative',
}) {
  AppLogger.info(
    'navigation_request action=goNamed source=$source route=$name pathKeys=${pathParameters.keys.join(',')} queryKeys=${queryParameters.keys.join(',')}',
  );
  clowdRouter.goNamed(
    name,
    pathParameters: pathParameters,
    queryParameters: queryParameters,
    extra: extra,
  );
}
