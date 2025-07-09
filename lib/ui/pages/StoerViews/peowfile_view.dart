import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/Widgets/adaptive_appbar.dart';
import 'package:extended_image/extended_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';

import '../../../Widgets/text-styles.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';
import 'product_Row_View.dart';
import 'product_TextView.dart';
import 'profile_feed_view.dart';

class ProfileView extends StatelessWidget {
  final String? storeIdProfile;

  const ProfileView({super.key, this.storeIdProfile});

  @override
  Widget build(BuildContext context) {
    return Consumer(builder: (context, ref, child) {
      final store = ref.watch(getStoreView);
      final clowdlink = ref.read(clowdLink);

      return store.when(
        data: (value) => _ProfileContent(
          storeData: value,
          clowdlink: clowdlink,
        ),
        loading: () => const _LoadingProfile(),
        error: (_, __) => const _ErrorProfile(),
      );
    });
  }
}

class _ProfileContent extends StatelessWidget {
  final QuerySnapshot storeData;
  final dynamic clowdlink;

  const _ProfileContent({
    required this.storeData,
    required this.clowdlink,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width <= 600;
    final isDesktop = size.width > 1200;
    return Scaffold(
      // appBar: AdaptiveSliverAppBar(

      // ),
      body: Center(
        child: SizedBox(
          height: double.infinity,
          width: isDesktop ? 500 : double.infinity,
          child: CustomScrollView(
            slivers: [
              AdaptiveSliverAppBar(
                title: Text(storeData.docs[0]["businessName"]),
              ),
              SliverList(
                delegate: SliverChildListDelegate([
                  Center(
                    child: Column(
                      children: [
                        _buildHeroImage(size, isSmallScreen),
                        Container(
                          constraints: BoxConstraints(
                            maxWidth: isDesktop ? size.width : 500,
                          ),
                          padding: EdgeInsets.all(isSmallScreen ? 10 : 15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextProRowView(
                                searchInfo: storeData.docs[0].data()
                                    as Map<String, dynamic>,
                              ),
                              SizedBox(height: isSmallScreen ? 5 : 10),
                              const ProductRowView(),
                              SizedBox(height: isSmallScreen ? 5 : 10),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ]),
              ),
              const ProfileFeedSliver(),
            ],
          ),
        ),
      ),
      floatingActionButton:
          !kIsWeb && !isDesktop ? _buildShareButton(context) : null,
    );
  }

  Widget _buildHeroImage(Size size, bool isSmallScreen) {
    return Hero(
      tag: 'store-${storeData.docs[0]["photoUrl"]}',
      child: ExtendedImage.network(
        storeData.docs[0]["photoUrl"],
        fit: BoxFit.fitWidth,
        cache: true,
        shape: BoxShape.rectangle,
        height: isSmallScreen ? size.height / 2.8 : size.height * 0.5,
        width: isSmallScreen ? size.width / 1 : size.width,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(isSmallScreen ? 10 : 32),
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required BuildContext context,
    required IconData icon,
    required String label,
    required bool isSmallScreen,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: isSmallScreen ? 18 : 20,
          color: Theme.of(context).primaryColor,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: bodyLarge,
          ),
        ),
      ],
    );
  }

  Widget _buildShareButton(BuildContext context) {
    return Consumer(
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
              if (!kIsWeb)
                SpeedDialChild(
                  child: const Icon(Icons.share_sharp),
                  label: 'Share',
                  onTap: () async {
//
                    final store = storeData.docs[0];
                    clowdlink
                      ..changeUserId(store["userId"])
                      ..changeDescription(store["categories"])
                      ..changeImage(store["photoUrl"])
                      ..changeTitle(store["businessName"])
                      ..createStoreLink();
//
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
                      final doc = value.docs.isNotEmpty ? value.docs[0] : null;
                      return doc == null
                          ? const Padding(
                              padding: EdgeInsets.all(24.0),
                              child: Text('No about info available'),
                            )
                          : Padding(
                              padding: const EdgeInsets.all(24.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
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
    );
  }
}

class _LoadingProfile extends StatelessWidget {
  const _LoadingProfile();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
  }
}

class _ErrorProfile extends StatelessWidget {
  const _ErrorProfile();

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text("Error loading profile"));
  }
}
