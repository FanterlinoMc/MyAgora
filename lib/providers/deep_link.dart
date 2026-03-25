import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../helpers/app_logger.dart';
// New deep link service provider
import '../core/deep_links/application/providers/deep_link_service.dart';

/// Compatibility adapter for the legacy Firebase-based `ClowdLink` provider.
///
/// This keeps the old API (getters/setters and `createStoreLink`/`createProductLink`)
/// but delegates generation/navigation to the new `deepLinkServiceProvider` when a
/// `BuildContext` (and therefore a `ProviderScope`) is available. When no
/// `BuildContext` is provided we fall back to a legacy URL format so callers
/// still receive a usable link string.
class ClowdLink with ChangeNotifier {
  String? _userId = '';
  String? _productId = '';
  dynamic _image;
  String? _description = '';
  String? _title = '';
  String? _price = '';

  // getters
  String? get userId => _userId;
  String? get productId => _productId;
  String? get image => _image;
  String? get description => _description;
  String? get title => _title;
  String? get price => _price;

  // setters
  void changeUserId(String? value) {
    _userId = value;
    notifyListeners();
  }

  void changeProductId(String? value) {
    _productId = value;
    notifyListeners();
  }

  void changeImage(dynamic value) {
    _image = value;
    notifyListeners();
  }

  void changeDescription(String? value) {
    _description = value;
    notifyListeners();
  }

  void changeTitle(String? value) {
    _title = value;
    notifyListeners();
  }

  void changePrice(String? value) {
    _price = value;
    notifyListeners();
  }

  /// Create a store/share link.
  /// If a [context] is provided we will use the Riverpod-backed
  /// `deepLinkServiceProvider` to generate the canonical app link. If no
  /// context is available we return a legacy URL string for compatibility.
  Future<String> createStoreLink([BuildContext? context]) async {
    if (context != null) {
      try {
        final container = ProviderScope.containerOf(context);
        final svc = container.read(deepLinkServiceProvider.notifier);
        final userId = _userId ?? '';
        return svc.generateStoreLink(userId);
      } catch (e, st) {
        AppLogger.warning(
            'deepLink adapter: failed to use provider: $e', e, st);
      }
    }

    // Fallback: return the canonical public profile link.
    final uid = Uri.encodeComponent(_userId ?? '');
    final uri = Uri.parse('https://myagoraz.com/p/$uid');
    return uri.toString();
  }

  /// Create a product link. Behaves like [createStoreLink] regarding [context].
  Future<String> createProductLink([BuildContext? context]) async {
    if (context != null) {
      try {
        final container = ProviderScope.containerOf(context);
        final svc = container.read(deepLinkServiceProvider.notifier);
        final pid = _productId ?? '';
        final sid = _userId ?? '';
        return svc.generateProductLink(
            productId: pid,
            storeId: sid,
            title: _title,
            description: _description,
            imageUrl: _image);
      } catch (e, st) {
        AppLogger.warning(
            'deepLink adapter: failed to use provider: $e', e, st);
      }
    }

    // Fallback: keep the canonical product route when no context is available.
    final uri = Uri.parse(
      'https://myagoraz.com/product/${Uri.encodeComponent(_productId ?? '')}',
    ).replace(
      queryParameters: {
        if ((_userId ?? '').isNotEmpty) 'storeId': _userId,
        if ((_title ?? '').isNotEmpty) 'title': _title,
        if ((_description ?? '').isNotEmpty) 'desc': _description,
      },
    );
    return uri.toString();
  }

  /// Initialize link handling for the legacy callers.
  ///
  /// Previously this wired `FirebaseDynamicLinks.onLink` and navigated using
  /// `Navigator`. The new deep link service already listens and routes links
  /// via `linkRouterProvider`, so here we simply ensure the Riverpod deep
  /// link service is created and warm (by reading it from the container).
  void initalDynamic(BuildContext context) {
    try {
      final container = ProviderScope.containerOf(context);
      // force initialization
      container.read(deepLinkServiceProvider);
      AppLogger.info('deep_link_bridge_warmup');
    } catch (e, st) {
      AppLogger.warning('deepLink adapter: initalDynamic failed: $e', e, st);
    }
  }
}
