import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/Widgets/text-styles.dart';
import 'package:clowdstores/helpers/change_notifiiers.dart';
import 'package:clowdstores/helpers/streams_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/card.dart';

class ProductRowView extends StatelessWidget {
  const ProductRowView({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Consumer(builder: (context, ref, child) {
      final product = ref.watch(productRowView);
      final router = ref.read(cacheState);

      return product.when(
        data: (QuerySnapshot val) {
          if (val.docs.isEmpty) {
            return const Center(child: Text("No Product found"));
          }
          return SizedBox(
            height: 50,
            width: size.width,
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Expanded(
                    child: CloudCard(
                      outlined: true,
                      height: 40, width: double.infinity,
                      // color: appBarColor,
                      child: InkWell(
                        onTap: () async {
                          router.chanageRouterId(val.docs[0]["storeId"]);
                          router.chanagesubRouterId(
                              val.docs[0]["productType0"]);
                          router.routeSates();

                          context.push(
                            '/ProductView',
                          );
                        },
                        child: Center(
                          child: Text(
                            val.docs[0]["productType0"] ?? "No products yet",
                            style: bodyMedium,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: CloudCard(
                      height: 40, width: double.infinity,
                      outlined: true, // color: appBarColor,
                      child: InkWell(
                        onTap: () async {
                          router.chanageRouterId(val.docs[0]["storeId"]);
                          router.chanagesubRouterId(
                              val.docs[0]["productType1"]);
                          router.routeSates();

                          context.push(
                            '/ProductView',
                          );
                        },
                        child: Center(
                          child: Text(
                            val.docs[0]["productType1"] ??
                                "No Product To Show yet",
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: CloudCard(
                      outlined: true,
                      height: 40,
                      width: double.infinity, // color: appBarColor,
                      child: InkWell(
                        onTap: () async {
                          router.chanageRouterId(val.docs[0]["storeId"]);
                          router.chanagesubRouterId(
                              val.docs[0]["productType2"]);
                          router.routeSates();

                          context.push(
                            '/ProductView',
                          );
                        },
                        child: Center(
                          child: Text(
                            val.docs[0]["productType2"] ??
                                "No Product To Show yet",
                          ),
                        ),
                      ),
                    ),
                  ),
                ]),
          );
        },
        loading: () => const Center(child: SizedBox()),
        error: (val, stack) => const Center(child: Text("Erorr")),
      );
    });
  }
}
