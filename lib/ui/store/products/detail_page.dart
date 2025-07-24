import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Data/fire_store_streams.dart';
import '../../../Data/firestore_service.dart';
import '../../../Widgets/button.dart';
import '../../../Widgets/card.dart';
import '../../../Widgets/shimmer_loading.dart';
import '../../../Widgets/text-styles.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/cacheProvider.dart';

class DetaliPage extends StatelessWidget {
  const DetaliPage({super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations('ar'); // Default to Arabic
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width < 600;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Consumer(
        builder: (context, ref, _) {
          final cart = ref.read(cartNotifer);
          final productDetail = ref.watch(getProductDetail);
          final router = ref.read(cacheState);

          return productDetail.when(
            data: (QuerySnapshot value) {
              final doc = value.docs.first;
              return Stack(
                children: [
                  Center(
                    child: SizedBox(
                      width: isSmallScreen ? size.width : 600,
                      height: size.height,
                      child: CustomScrollView(
                        slivers: [
                          SliverList(
                            delegate: SliverChildListDelegate(
                              [
                                _buildHeroImageWithOverlay(
                                    context, doc, isSmallScreen),
                                const SizedBox(height: 16),
                                // Product Info Card
                                _buildProductInfoCard(
                                    doc, isSmallScreen, context, localizations),
                                const SizedBox(height: 16),
                                // Store Info Card
                                _buildStoreInfoCard(
                                    router, context, doc, isSmallScreen),
                                const SizedBox(height: 25),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 0),
                                  child: _buildActionButtons(
                                      context, doc, ref, localizations),
                                ),
                                const SizedBox(height: 50),
                              ],
                            ),
                          )
                        ],
                      ),
                    ),
                  ),
                  // Action Buttons at the bottom

                  // Back button (top left)
                  // Positioned(
                  // top: MediaQuery.of(context).padding.top + 12,
                  // left: 12,
                  // child: _buildBackButton(context),
                  // ),
                  // Favorite button (top right)
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 12,
                    right: 12,
                    child: _buildFavoriteButton(),
                  ),
                ],
              );
            },
            loading: () => _buildLoadingState(context, isSmallScreen),
            error: (error, stack) => _buildErrorState(localizations, context),
          );
        },
      ),
    );
  }

  // --- HERO IMAGE WITH OVERLAY BUTTONS ---
  Widget _buildHeroImageWithOverlay(
      BuildContext context, DocumentSnapshot doc, bool isSmallScreen) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 0 : 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Material(
          elevation: 4,
          child: Hero(
            tag: doc["photoUrl"],
            child: ExtendedImage.network(
              doc["photoUrl"],
              width: double.infinity,
              height: MediaQuery.of(context).size.height * 0.55,
              fit: BoxFit.fitHeight,
              cache: true,
            ),
          ),
        ),
      ),
    );
  }

  // --- PRODUCT INFO CARD ---
  Widget _buildProductInfoCard(DocumentSnapshot doc, bool isSmallScreen,
      BuildContext context, AppLocalizations localizations) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
      child: CloudCard(
      //  height: 180, width: double.infinity,
        // elevation: 2,
        // shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                doc["name"],
                style: bodySmall.copyWith(fontSize: isSmallScreen ? 16 : 18),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    "${localizations.price}: ",
                    style:
                        bodyLarge.copyWith(fontSize: isSmallScreen ? 14 : 16),
                  ),
                  Text(
                    "${doc['price']} EGP",
                    style: headingSmall.copyWith(
                      color: Theme.of(context).primaryColor,
                      fontSize: isSmallScreen ? 14 : 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                doc["description"],
                style: bodyLarge.copyWith(
                  color: Colors.grey[700],
                  fontSize: isSmallScreen ? 13 : 15,
                ),
              ),
              if (doc["productType"] != null &&
                  doc["productType"].toString().isNotEmpty) ...[
                const SizedBox(height: 12),
                Chip(
                  label: Text(doc["productType"] ?? ""),
                  backgroundColor:
                      Theme.of(context).primaryColor.withOpacity(0.1),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // --- STORE INFO CARD ---
  Widget _buildStoreInfoCard(CacheProvider router, BuildContext context,
      DocumentSnapshot doc, bool isSmallScreen) {
    final localizations = AppLocalizations('ar');
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
      child: CloudCard(
        // height: 90,
        // width: double.infinity,
        // elevation: 1,
        // shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _handleStoreTap(router, doc, context),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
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
                        style: bodyLarge.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        localizations.visitStore,
                        style: bodyMedium.copyWith(
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right,
                    color: Theme.of(context).primaryColor),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- ACTION BUTTONS ---
  Widget _buildActionButtons(BuildContext context, DocumentSnapshot doc,
      WidgetRef ref, AppLocalizations localizations) {
    return Row(
      children: [
        Expanded(
          child: CloudButton(
            isPrimary: true,
            name: localizations.addToCart,
            onPressed: () => _handleAddToCart(context, doc, ref),
            height: 48,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: CloudButton(
            isPrimary: false,
            name: localizations.checkout,
            onPressed: () => _handleCheckout(context, doc, ref),
            height: 48,
          ),
        ),
      ],
    );
  }

  // --- BACK BUTTON ---
  // Widget _buildBackButton(BuildContext context) {
  // return Material(
  // color: Colors.black.withOpacity(0.3),
  // shape: const CircleBorder(),
  // child: IconButton(
  // icon: const Icon(Icons.arrow_back, color: Colors.white),
  // onPressed: () => Navigator.of(context).maybePop(),
  // ),
  // );
  // }

  // --- FAVORITE BUTTON ---
  Widget _buildFavoriteButton() {
    return Material(
      color: Colors.black.withOpacity(0.3),
      shape: const CircleBorder(),
      child: IconButton(
        icon: const Icon(Icons.favorite_border, color: Colors.white),
        onPressed: () {}, // TODO: Implement favorite logic
      ),
    );
  }

  // --- LOADING STATE ---
  Widget _buildLoadingState(BuildContext context, bool isSmallScreen) {
    return Center(
      child: SizedBox(
        width: isSmallScreen ? 600 : 600,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: ShimmerProductCard(
                width: double.infinity,
                height: MediaQuery.of(context).size.height * 0.38,
              ),
            ),
            Padding(
              padding:
                  EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
              child: const ShimmerProductCard(
                width: double.infinity,
                height: 120,
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding:
                  EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
              child: const ShimmerProductCard(
                width: double.infinity,
                height: 80,
              ),
            ),
            const SizedBox(height: 32),
            Padding(
              padding:
                  EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
              child: const ShimmerProductGrid(
                scrollDirection: Axis.horizontal,
                itemCount: 2,
                width: 140,
                height: 48,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- ERROR STATE ---
  Widget _buildErrorState(
      AppLocalizations localizations, BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 48),
          const SizedBox(height: 16),
          Text(localizations.error, style: headingMedium),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Text('Back'),
          ),
        ],
      ),
    );
  }

  // Widget _buildProductImage(BuildContext context, DocumentSnapshot doc) {
  // return Hero(
  // tag: doc["photoUrl"],
  // child: ExtendedImage.network(
  // doc["photoUrl"],
  // width: double.infinity,
  // height: MediaQuery.of(context).size.height * 0.1,
  // fit: BoxFit.cover,
  // cache: true,
  // ),
  // );
  // }

  // Widget _buildStoreInfo(CacheProvider router, BuildContext context,
  // DocumentSnapshot doc, bool isSmallScreen) {
  // final localizations = AppLocalizations('ar');
  // return CloudCard(
  // outlined: true,
  // height: 80,
  // margin: EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
  // shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  //  // child: InkWell(
  // onTap: () => _handleStoreTap(router, doc, context),
  // child: Padding(
  // padding: const EdgeInsets.all(16.0),
  // child: Row(
  // children: [
  // CircleAvatar(
  // radius: 30,
  // backgroundImage: ExtendedNetworkImageProvider(
  // doc["storephotoUrl"],
  // cache: true,
  // ),
  // ),
  // const SizedBox(width: 16),
  // Expanded(
  // child: Column(
  // crossAxisAlignment: CrossAxisAlignment.start,
  // children: [
  // Text(
  // doc["storeName"],
  // style: bodyLarge,
  // ),
  // const SizedBox(height: 4),
  // Text(
  // localizations.visitStore,
  // style: bodyMedium.copyWith(
  // color: Theme.of(context).primaryColor,
  // ),
  // ),
  // ],
  // ),
  // ),
  // if (!kIsWeb)
  // IconButton(icon: const Icon(Icons.share), onPressed: () {}),
  // ],
  // ),
  // ),
  // ),
  // );
  // }
//
  // Widget _buildProductInfo(DocumentSnapshot doc, bool isSmallScreen,
  // BuildContext context, AppLocalizations localizations) {
  // return CloudCard(
  // height: 240, // Remove fixed height to prevent overflow
  // width: double.infinity,
  // margin: EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
  // padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
  // child: Column(
  // crossAxisAlignment: CrossAxisAlignment.start,
  // children: [
  // Text(
  // doc["name"],
  // style: headingMedium.copyWith(
  // fontSize: isSmallScreen ? 17 : 19,
  // ),
  // ),
  // const SizedBox(height: 16),
  // Text(
  // doc["description"],
  // style: bodyLarge.copyWith(
  // color: Colors.grey[600],
  // fontSize: isSmallScreen ? 16 : 18,
  // ),
  // ),
  // const SizedBox(height: 16),
  // Row(
  // children: [
  // Text(
  // "${localizations.price}: ",
  // style: bodyLarge.copyWith(
  // fontSize: isSmallScreen ? 15 : 18,
  // ),
  // ),
  // Text(
  // "${doc['price']} EGP",
  // style: headingSmall.copyWith(
  // color: Theme.of(context).primaryColor,
  // fontSize: isSmallScreen ? 17 : 19,
  // ),
  // ),
  // ],
  // ),
  // ],
  // ),
  // );
  // }
//
  void _handleStoreTap(
      CacheProvider router, DocumentSnapshot doc, BuildContext context) {
    router.chanageRandomString(
      doc["storeId"],
    );
    router.routeSates();
    context.push('/ProfileView');
  }

  // void _handleShare(DocumentSnapshot doc) {
  // clowdlink.changeDescription(doc["description"]);
  // clowdlink.changeImage(doc["photoUrl"]);
  // }
//
  void _handleAddToCart(
      BuildContext context, DocumentSnapshot doc, WidgetRef ref) {
    final authState = ref.read(authStateStraem);
    final addTOCart = ref.read(cartNotifer);
    authState.when(
      data: (user) async {
        if (user == null) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Login Required'),
              content: const Text(
                  'You need to log in or sign up to continue to checkout.'),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.push('/SgingInPage');
                  },
                  child: const Text('Login / Sign Up'),
                ),
              ],
            ),
          );
        } else {
          final productId = doc['productId'] ?? "";
          final userId = uid ?? "";
          final firestoreService = FirestoreService();
          final alreadyInCart = await firestoreService.cartContainsProduct(
            userId: userId,
            productId: productId,
          );
          if (alreadyInCart) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('This product is already in your cart.'),
                backgroundColor: Colors.orange,
              ),
            );
            return;
          }

          addTOCart.chnageProductName(doc["name"]);
          addTOCart.chnageProductPrice(doc["price"].toString()).toString();

          addTOCart.chnageProductPhotoUrl(doc["photoUrl"]);
          addTOCart
              .chnageStoreName(
                doc["storeName"],
              )
              .toString();
          // addTOCart.chnageStoreNumber(
          //     value.docs[index]["storeNumber"]);
          addTOCart.chnagestoreId(doc["storeId"]);
          addTOCart.chnageProductId(doc["productId"]);
          addTOCart.chnageProductType(doc["productType"]);
          addTOCart.saveCart();

          // final router = ref.read(cacheState);
          // router.chanageCollectionName(doc["storeId"]);
          // router.chanageDocId(doc["productId"]);
          // router.routeSates();
          context.push('/CartPage');
        }
      },
      loading: () {},
      error: (e, s) {},
    );
  }
}

void _handleCheckout(
    BuildContext context, DocumentSnapshot doc, WidgetRef ref) {
  final authState = ref.read(authStateStraem);
  authState.when(
    data: (user) {
      if (user == null) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Login Required'),
            content: const Text(
                'You need to log in or sign up to continue to checkout.'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  context.push('/SgingInPage');
                },
                child: const Text('Login / Sign Up'),
              ),
            ],
          ),
        );
      } else {
        final router = ref.read(cacheState);
        router.chanageCollectionName(doc["storeId"]);
        router.chanageDocId(doc["productId"]);
        router.routeSates();
        context.push('/CheckOut');
      }
    },
    loading: () {},
    error: (e, s) {},
  );
}
