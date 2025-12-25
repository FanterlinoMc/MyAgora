import '../domain/models/deep_link.dart';

/// Parse incoming `Uri` into DeepLink models used by the app.
class DeepLinkParser {
  static DeepLink parse(Uri uri) {
    final path = uri.path; // normalized path
    final q = uri.queryParameters;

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

    if (path.startsWith('/profile/')) {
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

    return UnsupportedDeepLink(uri);
  }
}
