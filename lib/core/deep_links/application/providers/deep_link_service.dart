import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/mobile_deep_link_repository_app_links.dart';
import '../../data/repositories/deep_link_repository.dart';
import '../../data/repositories/mobile_deep_link_repository.dart';
import '../../data/repositories/web_deep_link_repository.dart';
import '../../data/use_app_links.dart';
import '../../domain/models/deep_link.dart';
import '../deep_link_parser.dart';
import 'link_router_provider.dart';
import '../../../../helpers/app_logger.dart';

/// Platform-aware provider that selects repository implementation.
final deepLinkRepositorySelector = Provider<DeepLinkRepository>((ref) {
  // Default: use the minimal mobile repo which ships without the
  // `app_links` package to avoid forcing `flutter pub get` during
  // local analysis. To enable the full mobile inbound handling:
  // 1) Add `app_links` to `pubspec.yaml` and run `flutter pub get`.
  // 2) Set `useAppLinks = true` in
  //    `lib/core/deep_links/data/use_app_links.dart` and restart the app.
  // After that you can swap to `MobileDeepLinkRepositoryAppLinks`.

  // If the toggle is false keep current Web/Mobile conservative behavior.
  if (useAppLinks) {
    // Note: the actual `app_links` implementation file is present at
    // `mobile_deep_link_repository_app_links.dart`. Enabling the toggle
    // and running `flutter pub get` should allow you to replace the
    // returned repository with the AppLinks-backed implementation.
    try {
      // Attempt to instantiate the AppLinks-backed repo. This requires
      // that `app_links` is present in `pubspec.yaml` and packages are
      // fetched. If that isn't the case the import or constructor may
      // throw — we catch and fall back to the conservative implementation.
      return MobileDeepLinkRepositoryAppLinks();
    } catch (_) {
      // fall through to conservative choice
    }
  }

  // Conservative default: prefer Mobile implementation for non-web,
  // otherwise Web implementation.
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
