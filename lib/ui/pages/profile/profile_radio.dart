import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
import 'package:go_router/go_router.dart';

import '../../../Models/store.dart';
import '../../../Widgets/text_styles.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';

class ProfileRadio extends ConsumerWidget {
  const ProfileRadio({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateStraem).value;
    final store = ref.watch(getStore(user?.uid ?? ''));
    final cachwRoute = ref.read(cacheState.notifier);
    final clowdlink = ref.read(clowdLink.notifier);

    return store.maybeWhen(
      data: (value) => SpeedDial(
        icon: Icons.menu,
        activeIcon: Icons.close,
        backgroundColor: Theme.of(context).colorScheme.primary,
        children: [
          SpeedDialChild(
            child: const Icon(Icons.dashboard),
            label: ref.l((localizations) => localizations.dashboard),
            onTap: () async {
              if (value.isNotEmpty) {
                final doc = value[0];
                cachwRoute.chanagePhotoUrl(doc.photoUrl);
                cachwRoute.chanagecity(doc.city);
                cachwRoute.chanageRandomMap(doc.categories);
                cachwRoute.chanageName(doc.businessName);
                cachwRoute.chanageLat(doc.latitude);
                cachwRoute.chanageLng(doc.longitude);
                await cachwRoute.routeSates(); // Wait for state to be saved
                if (context.mounted) {
                  // Pass the StoreModel map representation since Dashboard might expect it or pass the object 
                  context.push('/Dashboard', extra: doc.toMap());
                }
              }
            },
          ),
          if (!kIsWeb)
            SpeedDialChild(
              child: const Icon(Icons.share_sharp),
              label: ref.l((localizations) => localizations.share),
              onTap: () async {
                if (value.isNotEmpty) {
                  final doc = value[0];

                  clowdlink.changeUserId(doc.ownerId);
                  clowdlink.changeDescription(doc.categories);
                  clowdlink.changeImage(doc.photoUrl);
                  clowdlink.changeTitle(doc.businessName);
                  clowdlink.createStoreLink();
                }
              },
            ),
          SpeedDialChild(
            child: const Icon(Icons.info_outline),
            label: ref.l((localizations) => localizations.about),
            onTap: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
                builder: (context) {
                  final doc = value.isNotEmpty ? value[0] : null;
                  return doc == null
                      ? Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Text(ref.l((localizations) =>
                              localizations.noAboutInfoAvailable ??
                                  'No information available')),
                        )
                      : Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  ref.l((localizations) => localizations.about),
                                  style: headingLarge),
                              const SizedBox(height: 8),
                              Text(doc.categories, style: textStyle),
                              const SizedBox(height: 8),
                              Text(doc.city, style: textStyle),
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
  }
}

