import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/deep_link_repository.dart';
import '../../data/repositories/mobile_deep_link_repository.dart';
import '../../data/repositories/web_deep_link_repository.dart';
import '../../domain/models/deep_link.dart';
import '../deep_link_parser.dart';
import 'link_router_provider.dart';
import '../../../../helpers/app_logger.dart';

/// Platform-aware provider that selects repository implementation.
///
/// Inbound links on Android do not come through here: the manifest sets
/// `flutter_deeplinking_enabled`, so Flutter hands an opened
/// `https://myagoraz.com/...` link straight to GoRouter, which has the
/// `/product`, `/p` and `/table` routes. Listening with `app_links` as
/// well would navigate twice.
final deepLinkRepositorySelector = Provider<DeepLinkRepository>((ref) {
  if (kIsWeb) return WebDeepLinkRepository();
  return MobileDeepLinkRepository();
});

class DeepLinkState {
  final DeepLink? current;
  final List<DeepLink> history;
  DeepLinkState({this.current, this.history = const []});

  DeepLinkState copyWith({DeepLink? current, List<DeepLink>? history}) {
    return DeepLinkState(
        current: current ?? this.current, history: history ?? this.history);
  }
}

class DeepLinkService extends Notifier<DeepLinkState> {
  @override
  DeepLinkState build() {
    AppLogger.info('deep_link_service_initialized');
    _init();
    return DeepLinkState();
  }

  StreamSubscription<Uri>? _sub;

  Future<void> _init() async {
    final repo = ref.read(deepLinkRepositorySelector);
    AppLogger.info('deep_link_stream_attached');
    final initial = await repo.getInitialLink();
    if (initial != null) {
      _handle(initial, source: 'initial');
    }
    _sub = repo.getLinkStream().listen((uri) => _handle(uri, source: 'stream'));
    // Ensure subscription is cancelled when provider is disposed.
    ref.onDispose(() {
      _sub?.cancel();
    });
  }

  void _handle(Uri uri, {required String source}) {
    try {
      AppLogger.info(
        'deep_link_received source=$source uri=${uri.toString()}',
      );

      final parsed = DeepLinkParser.parse(uri);
      state =
          state.copyWith(current: parsed, history: [...state.history, parsed]);

      if (parsed is UnsupportedDeepLink) {
        AppLogger.warning(
          'deep_link_unsupported source=$source uri=${uri.toString()}',
        );
        return;
      }

      AppLogger.info(
        'deep_link_resolved source=$source type=${parsed.type}',
      );

      ref.read(linkRouterProvider.notifier).navigateToDeepLink(parsed);
    } catch (e) {
      // Handle any unexpected errors in deep link processing
      AppLogger.warning(
        'deep_link_processing_failed source=$source error=$e',
        e,
      );
      final unsupported = UnsupportedDeepLink(uri);
      state = state.copyWith(
          current: unsupported, history: [...state.history, unsupported]);
    }
  }

  Future<String> generateProductLink(
      {required String productId,
      required String storeId,
      String? title,
      String? description,
      String? imageUrl}) async {
    final uri = Uri.parse('https://myagoraz.com/product/$productId')
        .replace(queryParameters: {
      'storeId': storeId,
      if (title != null) 'title': title,
      if (description != null) 'desc': description,
      if (imageUrl != null) 'image': imageUrl,
    });
    return uri.toString();
  }

  Future<String> generateStoreLink(String userId) async =>
      'https://myagoraz.com/p/$userId';

  Future<String> generateTableLink({
    required String tableId,
    required String storeId,
  }) async {
    final uri = Uri.parse('https://myagoraz.com/table/$tableId')
        .replace(queryParameters: {
      'storeId': storeId,
    });
    return uri.toString();
  }
}

final deepLinkServiceProvider =
    NotifierProvider<DeepLinkService, DeepLinkState>(() => DeepLinkService());
