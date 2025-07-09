import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/Widgets/card.dart';
import 'package:clowdstores/Widgets/coming_soon.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/grid_delegate.dart';
import '../../Widgets/text-styles.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/streams_providers.dart';

class Categories extends StatelessWidget {
  // final String cateName;
  const Categories({
    super.key,
    //  required this.cateName,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      final getCategroy = ref.watch(getCategroise);
      final router = ref.read(cacheState);
      final size = MediaQuery.of(context).size;

      return Scaffold(
        body: getCategroy.when(
            data: (QuerySnapshot value) {
              if (value.docs.isEmpty) {
                Center(
                  child: Text(
                    "there's no stores in this category yet",
                    style: headingLargeAr,
                  ),
                );
              } else {
                return Center(
                  child: CustomScrollView(slivers: <Widget>[
                    ClowdSliverAppBar(
                      title: Text(
                        value.docs[0]["categories"],
                        style: appBarTitle,
                      ),
                    ),
                    SliverGrid(
                      gridDelegate: ResponsiveGridConfiguration.forScreen(
                        context: context,
                        type: GridType.regular,
                        crossAxisCount: (size.width < 600
                            ? 2
                            : size.width < 1000
                                ? 2
                                : 3),
                        //  childAspectRatio: 0.55,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (BuildContext context, int index) {
                          return InkWell(
                            onTap: () {
                              router.chanageRandomString(
                                  value.docs[index]["userId"]);
                              router.routeSates();
                              context.push(
                                '/ProfileView',
                              );
                            },
                            child: CloudCard(
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  ExtendedImage.network(
                                    value.docs[index]["photoUrl"] ?? "No Info",
                                    shape: BoxShape.rectangle,
                                    fit: BoxFit.cover,
                                    height: 150,
                                    width: 210,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  Text("Business Name", style: labelStyle),
                                  Text(value.docs[index]["businessName"],
                                      style: bodyMedium),
                                  Text("City", style: labelStyle),
                                  Text(value.docs[index]["city"],
                                      style: bodyMedium),
                                ],
                              ),
                            ),
                          );
                        },
                        childCount: value.docs.length,
                      ),
                    ),
                  ]),
                );
              }
              return Center(
                child: Text(
                  "there's no stores in this category yet",
                  style: bodyMedium,
                ),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (value, stack) {
              return const _ErrorView();
            }),
      );
    });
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
            color: Colors.red[300],
          ),
          const SizedBox(height: 16),
          Text(
            'Something went wrong',
            style: headingMedium,
          ),
          TextButton(
            onPressed: () {
              // Add refresh logic
            },
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }
}
