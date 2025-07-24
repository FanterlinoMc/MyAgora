import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/text-styles.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/streams_providers.dart';

class ProfileRadio extends StatelessWidget {
  const ProfileRadio({super.key});

  @override
  Widget build(BuildContext context) {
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
