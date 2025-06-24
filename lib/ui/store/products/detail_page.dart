import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/adaptive_appbar.dart';
import '../../../Widgets/button.dart';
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
                      AdaptiveSliverAppBar(
                        title: Text(doc["name"]),
                      ),
                      SliverList(
                        delegate: SliverChildListDelegate(
                          [
                            _buildProductImage(context, doc),
                            const SizedBox(height: 16),
                            _buildStoreInfo(router, context, doc, isSmallScreen),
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
            loading: () => const Center(child: CircularProgressIndicator()),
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
        height: MediaQuery.of(context).size.height * 0.4,
        fit: BoxFit.cover,
        cache: true,
      ),
    );
  }

  Widget _buildStoreInfo(CacheProvider router, BuildContext context,
      DocumentSnapshot doc, bool isSmallScreen) {
    final localizations = AppLocalizations('ar');
    return Card(
      margin: EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
                    if (!isSmallScreen) ...[
                      const SizedBox(height: 4),
                      Text(
                        localizations.visitStore,
                        style: bodyMedium.copyWith(
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                    ],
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
    return Card(
      margin: EdgeInsets.symmetric(horizontal: isSmallScreen ? 16 : 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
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
            name: localizations.addToCart,
            onPressed: () => _handleAddToCart(doc),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: CloudButton(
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
  void _handleAddToCart(DocumentSnapshot doc) {
    // Implementation for adding to cart
  }

  void _handleCheckout(
      BuildContext context, DocumentSnapshot doc, WidgetRef ref) {
    final router = ref.read(cacheState);
    router.chanageCollectionName(doc["storeId"]);
    router.chanageDocId(doc["productId"]);
    router.routeSates();
    context.push('/CheckOut');
  }
}
