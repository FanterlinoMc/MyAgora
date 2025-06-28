import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
      body: Consumer(
        builder: (context, ref, _) {
          final cart = ref.read(cartNotifer);
          final productDetail = ref.watch(getProductDetail);
          final router = ref.read(cacheState);

          return productDetail.when(
            data: (QuerySnapshot value) {
              final doc = value.docs.first;
              return Center(
                child: SizedBox(
                  width: isSmallScreen ? 600 : 600,
                  child: CustomScrollView(
                    slivers: [
                      // AdaptiveSliverAppBar(
                      // title: Text(doc["name"]),
                      // ),
                      SliverList(
                        delegate: SliverChildListDelegate(
                          [
                            _buildProductImage(context, doc),
                            const SizedBox(height: 16),
                            _buildStoreInfo(
                                router, context, doc, isSmallScreen),
                            const SizedBox(height: 16),
                            _buildProductInfo(
                                doc, isSmallScreen, context, localizations),
                            const SizedBox(height: 16),
                            Padding(
                              padding: EdgeInsets.symmetric(
                                  horizontal: isSmallScreen ? 16 : 24),
                              child: _buildActionButtons(
                                  context, doc, ref, localizations),
                            ),
                            const SizedBox(height: 32),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
            loading: () => Center(
              child: SizedBox(
                width: isSmallScreen ? 600 : 600,
                child: Column(
                  children: [
                    // Product image shimmer (simulate with a card)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: ShimmerProductCard(
                        width: double.infinity,
                        height: MediaQuery.of(context).size.height * 0.55,
                      ),
                    ),
                    // Store info shimmer
                    Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: isSmallScreen ? 16 : 24),
                      child: const ShimmerProductCard(
                        width: double.infinity,
                        height: 80,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Product info shimmer

                    // Action buttons shimmer
                    Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: isSmallScreen ? 16 : 24),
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
            ),
            error: (error, stack) => Center(
              child: Text(localizations.error, style: headingMedium),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProductImage(BuildContext context, DocumentSnapshot doc) {
    return Hero(
      tag: doc["photoUrl"],
      child: ExtendedImage.network(
        doc["photoUrl"],
        width: double.infinity,
        height: MediaQuery.of(context).size.height * 0.55,
        fit: BoxFit.cover,
        cache: true,
      ),
    );
  }

  Widget _buildStoreInfo(CacheProvider router, BuildContext context,
      DocumentSnapshot doc, bool isSmallScreen) {
    final localizations = AppLocalizations('ar');
    return CloudCard(
      outlined: true,
      height: 80,
      margin: EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
      //  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => _handleStoreTap(router, doc, context),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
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
                      style: bodyLarge,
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
              if (!kIsWeb)
                IconButton(icon: const Icon(Icons.share), onPressed: () {}),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductInfo(DocumentSnapshot doc, bool isSmallScreen,
      BuildContext context, AppLocalizations localizations) {
    return CloudCard(
      height: 170,
      width: double.infinity,
      margin: EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
      padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            doc["name"],
            style: headingMedium.copyWith(
              fontSize: isSmallScreen ? 17 : 19,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            doc["description"],
            style: bodyLarge.copyWith(
              color: Colors.grey[600],
              fontSize: isSmallScreen ? 16 : 18,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                "${localizations.price}: ",
                style: bodyLarge.copyWith(
                  fontSize: isSmallScreen ? 15 : 18,
                ),
              ),
              Text(
                "${doc['price']} EGP",
                style: headingSmall.copyWith(
                  color: Theme.of(context).primaryColor,
                  fontSize: isSmallScreen ? 17 : 19,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, DocumentSnapshot doc,
      WidgetRef ref, AppLocalizations localizations) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Expanded(
          child: CloudButton(
            isPrimary: true,
            name: localizations.addToCart,
            onPressed: () => _handleAddToCart(context, doc, ref),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: CloudButton(
            isPrimary: true,
            name: localizations.checkout,
            onPressed: () => _handleCheckout(context, doc, ref),
          ),
        ),
      ],
    );
  }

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
