import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/button.dart';
import '../../../Widgets/coming_soon.dart';
import '../../../Widgets/text-styles.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';

class DetaliPage extends StatelessWidget {
  const DetaliPage({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      body: Consumer(
        builder: (context, ref, _) {
          final cart = ref.read(cartNotifer);
          final productDetail = ref.watch(getProductDetail);
          final router = ref.read(cacheState);
          final clowdlink = ref.read(clowdLink);

          return productDetail.when(
            data: (value) => Center(
              child: SizedBox(
                width: kIsWeb ? size.width / 2.5 : size.width,
                child: _ProductDetail(
                  product: value,
                  cart: cart,
                  router: router,
                  clowdlink: clowdlink,
                  ref: ref,
                ),
              ),
            ),
            loading: () => const _LoadingView(),
            error: (_, __) => const _ErrorView(),
          );
        },
      ),
    );
  }
}

class _ProductDetail extends StatelessWidget {
  final QuerySnapshot product;
  final dynamic cart;
  final dynamic router;
  final dynamic clowdlink;
  final WidgetRef ref;

  const _ProductDetail({
    required this.product,
    required this.cart,
    required this.router,
    required this.clowdlink,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width < 600;
    final isMediumScreen = size.width < 1200;
    final doc = product.docs[0];

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            _buildAppBar(),
            SliverPadding(
              padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProductImage(doc, size),
                    const SizedBox(height: 24),
                    _buildStoreCard(doc, size, isMediumScreen, context),
                    const SizedBox(height: 24),
                    _buildProductInfo(doc, isSmallScreen, context),
                    const SizedBox(height: 24),
                    _buildActionButtons(context, doc, ref),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return ClowdSliverAppBar(
      title: const Text("Product Details", style: appBarTitle),
      // floating: true,
      // elevation: 2,
    );
  }

  Widget _buildProductImage(DocumentSnapshot doc, Size size) {
    return Hero(
      tag: doc["productId"],
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ExtendedImage.network(
          doc["photoUrl"],
          width: double.infinity,
          height: size.height * 0.4,
          fit: BoxFit.cover,
          cache: true,
          loadStateChanged: (state) {
            if (state.extendedImageLoadState == LoadState.loading) {
              return const Center(child: CircularProgressIndicator());
            }
            return null;
          },
        ),
      ),
    );
  }

  Widget _buildStoreCard(DocumentSnapshot doc, Size size, bool isMediumScreen,
      BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => _handleStoreTap(doc, context),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundImage: ExtendedNetworkImageProvider(
                  doc["storephotoUrl"],
                  cache: true,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc["storeName"],
                      style: textStyle.copyWith(fontWeight: FontWeight.normal),
                    ),
                    if (!isMediumScreen) ...[
                      const SizedBox(height: 4),
                      Text(
                        "Visit Store",
                        style: TextStyle(
                          color: Theme.of(context).primaryColor,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (!kIsWeb)
                IconButton(
                  icon: const Icon(Icons.share),
                  onPressed: () => _handleShare(doc),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductInfo(
      DocumentSnapshot doc, bool isSmallScreen, BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              doc["name"],
              style: textStyle.copyWith(
                fontSize: isSmallScreen ? 17 : 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              doc["description"],
              style: textStyle.copyWith(
                color: Colors.grey[600],
                fontSize: isSmallScreen ? 16 : 18,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  "Price: ",
                  style: textStyle.copyWith(
                    fontWeight: FontWeight.normal,
                    fontSize: isSmallScreen ? 15 : 18,
                  ),
                ),
                Text(
                  "${doc['price']} EGP",
                  style: textStyle.copyWith(
                    color: Theme.of(context).primaryColor,
                    fontWeight: FontWeight.normal,
                    fontSize: isSmallScreen ? 17 : 19,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(
      BuildContext context, DocumentSnapshot doc, WidgetRef ref) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Expanded(
          child: CloudButton(
            name: "Add to Cart",
            onPressed: () => _handleAddToCart(doc),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: CloudButton(
            name: "Checkout",
            onPressed: () => _handleCheckout(context, doc, ref),
          ),
        ),
      ],
    );
  }

  void _handleStoreTap(DocumentSnapshot doc, BuildContext context) {
    router.chanageRandomString(
      doc["storeId"],
    );
    router.routeSates();
    context.push('/ProfileView');
  }

  void _handleShare(DocumentSnapshot doc) {
    clowdlink.changeDescription(doc["description"]);
    clowdlink.changeImage(doc["photoUrl"]);
    clowdlink.changeTitle(doc["name"]);
    clowdlink.changeProductId(doc["productId"]);
    clowdlink.changeUserId(doc["storeId"]);
    clowdlink.changePrice(doc["price"].toString());
    clowdlink.createProductLink();
  }

  void _handleAddToCart(DocumentSnapshot doc) {
    cart.chnageProductName(doc["name"]);
    cart.chnageProductPrice(doc["price"].toString());
    cart.chnageProductproductPhotoUrl(doc["photoUrl"]);
    cart.chnageUserName(
      doc["storeName"],
    );
    cart.chnagestoreId(doc["storeId"]);
    cart.chnageProductId(doc["productId"]);
    cart.chnageProductType(doc["productType"]);
    cart.saveCart();
  }

  void _handleCheckout(
      BuildContext context, DocumentSnapshot doc, WidgetRef ref) {
    router.chanageCollectionName(doc["storeId"]);
    router.chanageDocId(doc["productId"]);
    router.routeSates();
    context.push("/checkOut");
    ref.refresh(getCheckOut);
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 48,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 16),
          const Text("Failed to load product details"),
        ],
      ),
    );
  }
}
