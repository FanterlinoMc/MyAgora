import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../helpers/app_logger.dart';
import '../../../../helpers/router.dart';
import '../../../../systems/providers.dart';
import '../../domain/models/deep_link.dart';

final linkRouterProvider =
    NotifierProvider<LinkRouterNotifier, void>(() => LinkRouterNotifier());

class LinkRouterNotifier extends Notifier<void> {
  @override
  void build() {}

  void navigateToDeepLink(DeepLink link) {
    final current = normalizeLocation(Uri.base.toString());

    switch (link.type) {
      case DeepLinkType.product:
        final p = link as ProductDeepLink;
        final loc = normalizeLocation(
          productLocation(
            productId: p.productId,
            storeId: p.storeId,
          ),
        );

        _navigateToLocation(
          source: 'product',
          current: current,
          target: loc,
        );
        break;
      case DeepLinkType.profile:
        final p = link as ProfileDeepLink;
        final profileLoc = normalizeLocation(profileLocation(p.userId));

        _navigateToLocation(
          source: 'profile',
          current: current,
          target: profileLoc,
        );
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
          final menuLoc = Uri(
            path: '/cloudehub/menu',
            queryParameters: {
              'tableId': t.tableId,
              'storeId': t.storeId,
              if (t.qrToken != null && t.qrToken!.isNotEmpty) 'qr': t.qrToken,
            },
          ).toString();
          final normalizedMenuLoc = normalizeLocation(menuLoc);

          _navigateToLocation(
            source: 'table',
            current: current,
            target: normalizedMenuLoc,
          );
        } catch (e, st) {
          AppLogger.warning(
            'deep_link_navigation_failed source=table error=$e',
            e,
            st,
          );
        }
        break;
      default:
        AppLogger.warning('deep_link_ignored type=${link.type}');
        break;
    }
  }

  void _navigateToLocation({
    required String source,
    required String current,
    required String target,
  }) {
    if (current == target) {
      AppLogger.info(
        'deep_link_navigation_skipped source=$source reason=already_current target=$target',
      );
      return;
    }

    AppLogger.info(
      'deep_link_navigation source=$source from=$current to=$target',
    );

    if (kIsWeb && (current.isEmpty || current == '/')) {
      clowdReplace(target, source: 'deep_link_$source');
      return;
    }

    clowdGo(target, source: 'deep_link_$source');
  }
}
