import 'package:clowdstores/ui/store/products/detail_page.dart' as ui_detail;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../helpers/router.dart';
import '../../../../systems/providers.dart';
// import '../../../..//ui/pages/profile_view.dart' as ui_profile; // placeholder import path
// import '../../../..//ui/store/products/detail_page.dart' as ui_detail; // placeholder import
import '../../../../ui/pages/StoerViews/peowfile_view.dart' as ui_profile;
import '../../domain/models/deep_link.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      GoRoute(path: '/', name: 'home', builder: (c, s) => const SizedBox()),
      GoRoute(
        path: '/profile/:userId',
        name: 'profile',
        pageBuilder: (context, state) {
          // ProfileView reads store/user info from providers; we keep the
          // route parameter for analytics/history but don't pass it into
          // the widget constructor (the ProfileView has no such parameter).
          return MaterialPage(
              key: state.pageKey, child: const ui_profile.ProfileView());
        },
      ),
      GoRoute(
        path: '/product/:productId',
        name: 'product',
        pageBuilder: (context, state) {
          // Pass parameters directly from route state instead of using cache
          final productId = state.pathParameters['productId'] ?? '';
          final storeId = state.uri.queryParameters['storeId'];
          return MaterialPage(
              key: state.pageKey,
              child: ui_detail.DetailPage(
                productId: productId,
                storeId: storeId,
              ));
        },
      ),
    ],
    errorBuilder: (context, state) =>
        Scaffold(body: Center(child: Text(state.error.toString()))),
  );
});

final linkRouterProvider =
    NotifierProvider<LinkRouterNotifier, void>(() => LinkRouterNotifier());

class LinkRouterNotifier extends Notifier<void> {
  @override
  void build() {}

  void navigateToDeepLink(DeepLink link) {
    // Use the app's main router so deep links hit the real app routes.
    // Pass parameters directly through route state instead of using cache.
    // Note: `clowdRouter` is imported from `helpers/router.dart`.
    switch (link.type) {
      case DeepLinkType.product:
        final p = link as ProductDeepLink;
        // Navigate to the canonical product route so GoRouter can match
        // browser/shared URLs. Build a properly encoded location string
        // including query parameters.
        final productLocation = Uri(
          path: '/product/${p.productId}',
          queryParameters: {
            if (p.storeId != null) 'storeId': p.storeId,
            if (p.title != null) 'title': p.title,
            if (p.description != null) 'desc': p.description,
            if (p.imageUrl != null) 'image': p.imageUrl,
          },
        ).toString();
        // Normalize into path+query and navigate using shared helper.
        final loc = normalizeLocation(productLocation);

        // Avoid duplicate navigation when we're already at the target.
        // Use `Uri.base` to detect the current URL instead of querying the
        // GoRouter instance (some GoRouter versions don't expose a
        // `location` getter on the router object).
        final current = normalizeLocation(Uri.base.toString());
        if (current == loc) break;

        // Navigate immediately without delay - parameters are passed through route state
        if (kIsWeb && (current == '/' || current.isEmpty)) {
          clowdRouter.replace(loc);
        } else {
          clowdGo(loc);
        }
        break;
      case DeepLinkType.profile:
        final p = link as ProfileDeepLink;
        // Navigate to the canonical profile route which accepts a path
        // parameter for the user id.
        final profileLoc = normalizeLocation('/profile/${p.userId}');

        final current = normalizeLocation(Uri.base.toString());
        if (current == profileLoc) break;

        // Navigate immediately without delay
        if (kIsWeb && (current == '/' || current.isEmpty)) {
          clowdRouter.replace(profileLoc);
        } else {
          clowdGo(profileLoc);
        }
        break;
      case DeepLinkType.table:
        try {
          final t = link as TableDeepLink;
          // Ensure current table/store context is set for downstream widgets.
          try {
            if (t.tableId.isNotEmpty) {
              ref.read(currentTableProvider.notifier).state = t.tableId;
            }
            if (t.storeId.isNotEmpty) {
              final storeAsync = ref.read(storeStreamProvider(t.storeId));
              storeAsync.whenData((storeValue) {
                if (storeValue != null) {
                  ref.read(currentStoreProvider.notifier).state = storeValue;
                }
              });
            }
          } catch (_) {
            // non-fatal: best-effort context priming
          }
          // Navigate directly to menu screen with table and store IDs in URL
          // This preserves the original link structure
          final menuLoc = Uri(
            path: '/cloudehub/menu',
            queryParameters: {
              'tableId': t.tableId,
              'storeId': t.storeId,
              if (t.qrToken != null && t.qrToken!.isNotEmpty) 'qr': t.qrToken,
            },
          ).toString();
          final normalizedMenuLoc = normalizeLocation(menuLoc);

          final current = normalizeLocation(Uri.base.toString());
          if (current == normalizedMenuLoc) break;

          // Navigate immediately without delay - goes directly to menu
          if (kIsWeb && (current == '/' || current.isEmpty)) {
            clowdRouter.replace(normalizedMenuLoc);
          } else {
            clowdGo(normalizedMenuLoc);
          }
        } catch (e) {
          // Handle any casting or navigation errors
          break;
        }
        break;
      default:
        break;
    }
  }
}
