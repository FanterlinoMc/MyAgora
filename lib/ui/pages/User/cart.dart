import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/Widgets/coming_soon.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../../Widgets/sizeBox.dart';
import '../../../Widgets/text-styles.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final localizations = AppLocalizations('ar');

    return Consumer(builder: (context, ref, child) {
      final getCartPro = ref.watch(getCart);
      return Scaffold(
        backgroundColor: Colors.white,
        extendBodyBehindAppBar: true,
        body: getCartPro.when(
            data: (QuerySnapshot value) {
              if (value.docs.isEmpty) {
                return Center(
                  child: Text(localizations.error, style: bodyLarge),
                );
              }

              return CustomScrollView(slivers: <Widget>[
                ClowdSliverAppBar(
                  title: Text(localizations.myCart, style: bodyLarge),
                ),
                SliverGrid(
                  gridDelegate: ResponsiveGridDelegate(
                      crossAxisExtent: size.width / 2,
                      childAspectRatio: 0.3,
                      crossAxisSpacing: 0),
                  delegate: SliverChildBuilderDelegate(
                    (BuildContext context, int index) {
                      return Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(6.0),
                            child: Card(
                              shadowColor: Colors.blueGrey,
                              elevation: 10,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ImageSizeBox(
                                    child: ExtendedImage.network(
                                      value.docs[index]["productPhotoUrl"] ??
                                          localizations.noImage,
                                      shape: BoxShape.rectangle,
                                      fit: BoxFit.cover,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  Center(
                                    child: Column(
                                      children: [
                                        Text(localizations.productName,
                                            style: labelStyle),
                                        Text(value.docs[index]["productName"],
                                            style: bodyMedium),
                                        Text(localizations.storeName,
                                            style: labelStyle),
                                        Text(
                                          value.docs[index]["storeName"],
                                          style: bodyMedium,
                                        ),
                                        Text(
                                          '${value.docs[index]["price"]} ${localizations.currency}',
                                          style: bodyLarge.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color:
                                                Theme.of(context).primaryColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                    childCount: value.docs.length,
                  ),
                ),
              ]);
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (value, stack) {
              return Center(
                child: Text(localizations.errorOccurred),
              );
            }),
      );
    });
  }
}
