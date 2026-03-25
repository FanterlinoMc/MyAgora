import '../../../services/supabase/auth/auth_redirect_config.dart';
import '../domain/models/deep_link.dart';

class DeepLinkParser {
  static DeepLink parse(Uri uri) {
    try {
      // ── Auth callback URIs ───────────────────────────────────────────────
      // OAuth callback links are handled by the auth stack / router and must
      // not be treated like content deep links.
      if (uri.scheme == 'io.supabase.flutter' ||
          AuthRedirectConfig.isAuthCallbackUri(uri)) {
        return UnsupportedDeepLink(uri); // Supabase SDK handles this
      }

      final path = uri.path; // normalized path
      final q = uri.queryParameters;

      if (path.isEmpty || path == '/') {
        final legacyProductId =
            q['ProductId'] ?? q['productId'] ?? q['product_id'];
        final legacyStoreId = q['docsId'] ?? q['storeId'] ?? q['collectionId'];

        if (legacyProductId != null && legacyProductId.isNotEmpty) {
          return ProductDeepLink(
            productId: legacyProductId,
            storeId: legacyStoreId,
            title: q['title'],
            description: q['desc'] ?? q['description'],
            imageUrl: q['image'],
          );
        }

        if (legacyStoreId != null && legacyStoreId.isNotEmpty) {
          return ProfileDeepLink(userId: legacyStoreId);
        }
      }

      if (path.startsWith('/product/')) {
        final productId = path.split('/').where((s) => s.isNotEmpty).last;
        return ProductDeepLink(
          productId: productId,
          storeId: q['storeId'] ?? q['collectionId'],
          title: q['title'],
          description: q['desc'] ?? q['description'],
          imageUrl: q['image'],
        );
      }

      if (path.startsWith('/profile/') || path.startsWith('/p/')) {
        final userId = path.split('/').where((s) => s.isNotEmpty).last;
        return ProfileDeepLink(userId: userId);
      }

      if (path.startsWith('/store/')) {
        final storeId = path.split('/').where((s) => s.isNotEmpty).last;
        return StoreDeepLink(storeId: storeId);
      }

      if (path.startsWith('/table/')) {
        final tableId = path.split('/').where((s) => s.isNotEmpty).last;
        final storeId = q['storeId'];
        if (storeId != null && storeId.isNotEmpty) {
          return TableDeepLink(tableId: tableId, storeId: storeId);
        }
      }

      // Handle QR code deep links: https://myagoraz.com/cloudehub/menu?storeId=X&tableId=Y&qr=Z
      if (path.startsWith('/cloudehub/menu')) {
        final storeId = q['storeId'];
        final tableId = q['tableId'];
        final qrToken = q['qr'];

        if (storeId != null &&
            storeId.isNotEmpty &&
            tableId != null &&
            tableId.isNotEmpty) {
          return TableDeepLink(
            tableId: tableId,
            storeId: storeId,
            qrToken: qrToken,
          );
        }
      }

      return UnsupportedDeepLink(uri);
    } catch (e) {
      // Fallback for any parsing errors
      return UnsupportedDeepLink(uri);
    }
  }
}
