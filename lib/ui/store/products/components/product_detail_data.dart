// Derivations behind screen 1d — the product detail.
//
// Same rule as `explore/components/ranked_formatting.dart` and
// `StoerViews/components/store_profile_data.dart`: nothing here invents a
// number. Where a value cannot be sourced the function returns null or false
// and the caller renders an honest absence — a missing tile, not a placeholder
// inside one.

import '../../../../Models/product.dart';
import '../../../../Models/store.dart';
import '../../../../core/utils/product_category_display.dart';
import '../../../../helpers/media_url_resolver.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/delivery_fee.dart';

/// Below this, the page says "Only N left".
///
/// Mirrors `kLowStockThreshold` in
/// `ui/pages/product discovery/components/product_card.dart`. It is restated
/// rather than imported because that file's directory name contains a space,
/// which is not safely expressible in an import URI. The two must move
/// together: a grid that calls five "low" and a detail page that does not
/// would be describing the same product two ways.
const int kProductDetailLowStock = 5;

/// The stock level to trust.
///
/// Some rows only maintain `quantity` and some only `stock_count`; the larger
/// is taken as the truth rather than declaring a stocked product sold out.
/// This is the rule `DiscoveryProductCard` already applies.
int productEffectiveStock(ProductModel product) {
  return product.stockCount > product.quantity
      ? product.stockCount
      : product.quantity;
}

/// Stock, not visibility. `is_active` governs whether a product is listed at
/// all and is already filtered server-side.
bool productIsSoldOut(ProductModel product) =>
    !product.isAvailable || productEffectiveStock(product) <= 0;

/// In stock, but not by much.
bool productIsLowStock(ProductModel product) =>
    !productIsSoldOut(product) &&
    productEffectiveStock(product) <= kProductDetailLowStock;

/// A discount exists only when the pre-discount price is genuinely higher.
///
/// `original_price` defaults to 0, so this also covers "never set".
bool productHasDiscount(ProductModel product) =>
    product.originalPrice > product.price && product.originalPrice > 0;

/// The saving as a whole percentage, clamped so a malformed row cannot render
/// a negative or a greater-than-total discount.
int productDiscountPercent(ProductModel product) {
  if (!productHasDiscount(product)) return 0;
  final saving = (product.originalPrice - product.price) / product.originalPrice;
  return (saving * 100).round().clamp(1, 99);
}

/// Straight-line distance from the shopper to where this product is sold, or
/// null.
///
/// The product's own coordinates come first — that is the pin the shopper
/// would travel to — with the store's used only when the row never recorded
/// any. Null is the ordinary case: no location signal, or no coordinates on
/// either side. It swaps the distance tile for the store's city rather than
/// filling it with a number nobody measured.
double? productDistanceKm(
  ProductModel product,
  StoreModel? store,
  DeliveryFeeNotifier delivery,
) {
  final customerLat = delivery.customerLat;
  final customerLng = delivery.customerLng;
  if (customerLat == 0 && customerLng == 0) return null;

  double? lat = product.latitude;
  double? lng = product.longitude;
  if (lat == null || lng == null || (lat == 0 && lng == 0)) {
    lat = store?.latitude;
    lng = store?.longitude;
  }
  if (lat == null || lng == null) return null;
  if (lat == 0 && lng == 0) return null;
  if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;

  return calculateDistanceKm(lat, lng, customerLat, customerLng);
}

/// The product's category, only when it is one a shopper is meant to see.
///
/// `normalizeProductCategoryLabel` maps the stored value onto the customer
/// vocabulary; anything outside it is internal and is dropped rather than
/// printed under the title.
String productCategoryLabel(ProductModel product) {
  final label = normalizeProductCategoryLabel(product.category);
  return isCustomerFacingProductCategory(label) ? label : '';
}

/// What happens to this product after it is bought, from `products.type`.
///
/// The spec writes "Delivery 2–4 days". No delivery estimate exists anywhere
/// in this schema, so the chip states the fulfilment method the row actually
/// records and stops there.
String productFulfilmentLabel(AppLocalizations l10n, ProductModel product) {
  return product.productType.trim().toUpperCase() == 'IN_STORE'
      ? l10n.productInStorePickup
      : l10n.delivery;
}

/// The product's image, resolved through the storage buckets the rest of the
/// app resolves product media through.
String productImageUrl(ProductModel product) => resolveMediaUrl(
      product.photoUrl,
      bucketCandidates: productImageBuckets,
    );
