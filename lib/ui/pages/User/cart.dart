import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/Widgets/coming_soon.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../Widgets/card.dart';
import '../../../Widgets/grid_delegate.dart';
import '../../../Widgets/text-styles.dart';
import '../../../helpers/responsive.dart';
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
                  gridDelegate: ResponsiveGridConfiguration.forScreen(
                    context: context,
                    type: GridType.compact,
                    crossAxisCount: (size.width < 600 ? 2 : 7),
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (BuildContext context, int index) {
                      return CloudCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ExtendedImage.network(
                              value.docs[index]["productPhotoUrl"] ??
                                  localizations.noImage,
                              shape: BoxShape.rectangle,
                              fit: BoxFit.cover,
                              borderRadius: BorderRadius.circular(10),
                              height: ResponsiveHelper.responsiveValue(
                                  context, 170, 170),
                              width: ResponsiveHelper.responsiveValue(
                                  context, 120, 120),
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
                                    '${value.docs[index]["productPrice"]} ${localizations.currency}',
                                    style: bodyLarge.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: Theme.of(context).primaryColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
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
