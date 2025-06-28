import 'package:cache_manager/core/write_cache_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/Widgets/button.dart';
import 'package:clowdstores/helpers/change_notifiiers.dart';
import 'package:clowdstores/helpers/streams_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/card.dart';

class ProductRow extends StatefulWidget {
  Function()? onRefresh;
  final bool? actionType;
  final String? productProfile;
  ProductRow({
    this.actionType,
    super.key,
    this.productProfile,
    this.onRefresh,
  });

  @override
  State<ProductRow> createState() => _ProductRowState();
}

class _ProductRowState extends State<ProductRow> {
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Consumer(builder: (context, ref, child) {
      final product = ref.watch(productRow);
      final router = ref.read(cacheState);

      return product.when(
        data: (QuerySnapshot val) {
          if (val.docs.isEmpty) {
            return Center(
              child: CloudButton(
                name: "add Product",
                isPrimary: true,
                onPressed: () => context.push("/ProductType"),
              ),
            );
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
                      height: 40,
                      width: double.infinity,
                      child: InkWell(
                        child: Center(
                          child: Text(
                            val.docs[0]["productType0"] ??
                                "No Product To Show yet",
                          ),
                        ),
                        onTap: () {
                          router.chanageRouterId(val.docs[0]["storeId"]);
                          router
                              .chanagesubRouterId(val.docs[0]["productType0"]);
                          router.routeSates();
                          if (widget.actionType != true) {
                            context.push(
                              '/ProductView',
                            );
                          } else {
                            WriteCache.setString(
                              key: "subRouteId",
                              value: val.docs[0]["productType0"],
                            );
                            WriteCache.setString(
                              key: "routeId",
                              value: val.docs[0]["storeId"],
                            );

                            ref.invalidate(getProducts);

                            //}subRouteId
                          }
                        },
                      ),
                    ),
                  ),
                  Expanded(
                    child: CloudCard(
                      outlined: true,
                      height: 40,
                      width: double.infinity,
                      child: InkWell(
                        child: Center(
                          child: Text(
                            val.docs[0]["productType1"] ??
                                "No Product To Show yet",
                          ),
                        ),
                        onTap: () {
                          router.chanageRouterId(val.docs[0]["storeId"]);
                          router
                              .chanagesubRouterId(val.docs[0]["productType1"]);
                          router.routeSates();

                          if (widget.actionType != true) {
                            context.push(
                              '/ProductView',
                            );
                          } else {
                            WriteCache.setString(
                              key: "subRouteId",
                              value: val.docs[0]["productType1"],
                            );
                            WriteCache.setString(
                              key: "routeId",
                              value: val.docs[0]["storeId"],
                            );

                            ref.invalidate(getProducts);
                          }
                        },
                      ),
                    ),
                  ),
                  Expanded(
                    child: CloudCard(
                      outlined: true,
                      height: 40,
                      width: double.infinity,
                      child: InkWell(
                        child: Center(
                          child: Text(
                            val.docs[0]["productType2"] ??
                                "No Product To Show yet",
                          ),
                        ),
                        onTap: () {
                          router.chanageRouterId(val.docs[0]["storeId"]);
                          router
                              .chanagesubRouterId(val.docs[0]["productType2"]);
                          router.routeSates();
                          if (widget.actionType != true) {
                            context.push(
                              '/ProductView',
                            );
                          } else {
                            WriteCache.setString(
                              key: "subRouteId",
                              value: val.docs[0]["productType2"],
                            );
                            WriteCache.setString(
                              key: "routeId",
                              value: val.docs[0]["storeId"],
                            );
                            ref.invalidate(getProducts);
                          }
                        },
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
