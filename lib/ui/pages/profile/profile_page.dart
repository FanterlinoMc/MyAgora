import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/Widgets/Froms/add_business_from.dart';
import 'package:clowdstores/Widgets/adaptive_appbar.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:go_router/go_router.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../../Widgets/text-styles.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';
import '../../../providers/deep_link.dart';
import '../../../ui/pages/StoerViews/profile_feed_view.dart';
import 'product_row.dart';
import 'profile_textrow.dart';

class Profile extends StatefulWidget {
  const Profile({
    super.key,
    Future<void> Function()? onRefresh,
  });

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  @override
  void initState() {
    ClowdLink().initalDynamic(context);
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final size = MediaQuery.of(context).size;
      final isDesktop = size.width > 1200;

      return Scaffold(
        backgroundColor: Colors.white,
        body: Consumer(
          builder: (context, ref, child) {
            final store = ref.watch(getStore);
            final cachwRoute = ref.read(cacheState);

            return store.when(
              data: (QuerySnapshot value) {
                if (value.docs.isNotEmpty) {
                  return RefreshIndicator(
                    onRefresh: () async {
                      // Refresh all relevant data
                      ref.invalidate(getStore);
                      ref.invalidate(getUserInfo);
                      ref.invalidate(getchangeUser);
                    },
                    child: AnimationLimiter(
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          AdaptiveSliverAppBar(
                            title: Text(value.docs[0]["businessName"]),
                          ),
                          SliverList(
                            delegate: SliverChildBuilderDelegate(
                                (BuildContext context, int index) {
                              return AnimationConfiguration.staggeredList(
                                position: index,
                                //columnCount: value.docs.length,
                                child: Center(
                                  child: Container(
                                    constraints: BoxConstraints(
                                      maxWidth: isDesktop ? size.width : 500,
                                    ),
                                    child: ScaleAnimation(
                                      // delay: Duration(milliseconds: 200),
                                      // verticalOffset: 50.0,
                                      child: FadeInAnimation(
                                        //  delay: Duration(milliseconds: 100),
                                        //  delay: Duration(seconds: 1),
                                        child: Column(
                                          children: [
                                            ExtendedImage.network(
                                              value.docs[index]["photoUrl"],
                                              shape: BoxShape.rectangle,
                                              fit: BoxFit.fitWidth,
                                              borderRadius: kIsWeb
                                                  ? BorderRadius.circular(0)
                                                  : BorderRadius.circular(0),
                                              height: ResponsiveValue(context,
                                                  defaultValue: 220.0,
                                                  conditionalValues: [
                                                    Condition.smallerThan(
                                                        name: TABLET,
                                                        value: size.height / 3),
                                                  ]).value,
                                              width: ResponsiveValue(
                                                context,
                                                defaultValue: 400.0,
                                                conditionalValues: [
                                                  Condition.smallerThan(
                                                      name: TABLET,
                                                      value: size.width),
                                                ],
                                              ).value,
                                            ),
                                            const SizedBox(height: 13),
                                            TextProRow(
                                                searchInfo: value.docs[index]),
                                            const SizedBox(height: 10),
                                            ProductRow(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }, childCount: 1),
                          ),
                          // Add the profile feed as a sliver for smooth scrolling
                          const ProfileFeedSliver(),
                        ],
                      ),
                    ),
                  );
                } else {
                  return const AddBusiness();
                }
              },
              loading: () {
                return const Center(child: CircularProgressIndicator());
              },
              error: (_, __) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 48, color: Colors.red[300]),
                    const SizedBox(height: 16),
                    Text(
                      "Error loading profile",
                      style: headingMedium,
                    ),
                    TextButton(
                      onPressed: () => ref.refresh(getStore),
                      child: const Text("Try Again"),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        floatingActionButton: Consumer(
          builder: (context, ref, _) {
            final store = ref.watch(getStore);
            final cachwRoute = ref.read(cacheState);
            final clowdlink = ref.read(clowdLink);
            return store.maybeWhen(
              data: (value) => SpeedDial(
                icon: Icons.menu,
                activeIcon: Icons.close,
                backgroundColor: Theme.of(context).primaryColor,
                children: [
                  SpeedDialChild(
                    child: const Icon(Icons.dashboard),
                    label: 'Dashboard',
                    onTap: () async {
                      if (value.docs.isNotEmpty) {
                        final doc = value.docs[0];
                        cachwRoute.chanagePhotoUrl(doc["photoUrl"]);
                        cachwRoute.chanagecity(doc["city"]);
                        cachwRoute.chanageRouterId(doc["categories"]);
                        cachwRoute.chanageName(doc["businessName"]);
                        cachwRoute.chanageLat(doc["latitude"]);
                        cachwRoute.chanageLng(doc["longitude"]);
                        cachwRoute.routeSates();
                        context.push('/DashBrod', extra: doc);
                      }
                    },
                  ),
                  if (!kIsWeb)
                    SpeedDialChild(
                      child: const Icon(Icons.share_sharp),
                      label: 'Share',
                      onTap: () async {
                        final doc = value.docs[0];

                        clowdlink.changeUserId(
                          doc["userId"],
                        );
                        clowdlink.changeDescription(
                          doc["categories"],
                        );
                        clowdlink.changeImage(
                          doc["photoUrl"],
                        );
                        clowdlink.changeTitle(
                          doc["businessName"],
                        );
                        clowdlink.createStoreLink();
                      },
                    ),
                  SpeedDialChild(
                    child: const Icon(Icons.info_outline),
                    label: 'About',
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        shape: const RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.vertical(top: Radius.circular(16)),
                        ),
                        builder: (context) {
                          final doc =
                              value.docs.isNotEmpty ? value.docs[0] : null;
                          return doc == null
                              ? const Padding(
                                  padding: EdgeInsets.all(24.0),
                                  child: Text('No about info available'),
                                )
                              : Padding(
                                  padding: const EdgeInsets.all(24.0),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('About', style: headingLarge),
                                      const SizedBox(height: 8),
                                      Text(doc["categories"], style: textStyle),
                                      const SizedBox(height: 8),
                                      Text(doc["city"], style: textStyle),
                                    ],
                                  ),
                                );
                        },
                      );
                    },
                  ),
                ],
              ),
              orElse: () => const SizedBox.shrink(),
            );
          },
        ),
      );
    });
  }
}
