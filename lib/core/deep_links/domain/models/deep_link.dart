/// Core deep link types and base model
enum DeepLinkType { product, profile, store, table, unknown }

abstract class DeepLink {
  final DeepLinkType type;
  DeepLink(this.type);
}

class ProductDeepLink extends DeepLink {
  final String productId;
  final String? storeId;
  final String? title;
  final String? description;
  final String? imageUrl;

  ProductDeepLink({
    required this.productId,
    this.storeId,
    this.title,
    this.description,
    this.imageUrl,
  }) : super(DeepLinkType.product);
}

class ProfileDeepLink extends DeepLink {
  final String userId;
  ProfileDeepLink({required this.userId}) : super(DeepLinkType.profile);
}

class StoreDeepLink extends DeepLink {
  final String storeId;
  StoreDeepLink({required this.storeId}) : super(DeepLinkType.store);
}

class TableDeepLink extends DeepLink {
  final String tableId;
  final String storeId;
  final String? qrToken;
  TableDeepLink({
    required this.tableId,
    required this.storeId,
    this.qrToken,
  }) : super(DeepLinkType.table);
}

class UnsupportedDeepLink extends DeepLink {
  final Uri uri;
  UnsupportedDeepLink(this.uri) : super(DeepLinkType.unknown);
}
