import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../Widgets/coming_soon.dart';
import '../../Widgets/text-styles.dart';
import '../../helpers/change_notifiiers.dart';
import '../../helpers/responsive.dart';
import '../../l10n/app_localizations.dart';

class HomeColumnView extends StatelessWidget {
  const HomeColumnView({super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations('ar');
    return Consumer(builder: (context, ref, _) {
      final router = ref.read(cacheState.notifier);
      return Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          ResponsiveRowColumn(
            rowMainAxisAlignment: MainAxisAlignment.center,
            layout: ResponsiveRowColumnType.ROW,
            children: [
              ResponsiveRowColumnItem(
                child: Card(
                  // width: 100,
                  // height: 40,
                  // outlined: true,
                  child: InkWell(
                    onTap: () {
                      showDialog(
                          context: context,
                          builder: (context) {
                            return const ComingSoon();
                          });
                    },
                    child: SizedBox(
                      height: ResponsiveHelper.responsiveValue(context, 40, 40),
                      width:
                          ResponsiveHelper.responsiveValue(context, 130, 130),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          const Icon(
                            Icons.pets_outlined,
                            color: Colors.tealAccent,
                            size: 17,
                          ),
                          Text(localizations.pets,
                              style: bodyMedium.copyWith(
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              ResponsiveRowColumnItem(
                child: Card(
                  // width: 100,
                  // height: 40,
                  // outlined: true,
                  child: InkWell(
                    onTap: () {
                      showDialog(
                          context: context,
                          builder: (context) {
                            return const ComingSoon();
                          });
                    },
                    child: SizedBox(
                      height: ResponsiveHelper.responsiveValue(context, 40, 40),
                      width:
                          ResponsiveHelper.responsiveValue(context, 100, 100),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          const Icon(
                            Icons.local_offer_outlined,
                            size: 17,
                            color: Colors.greenAccent,
                          ),
                          Text(localizations.hotAndNew,
                              style: bodyMedium.copyWith(
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              ResponsiveRowColumnItem(
                child: Card(
                  // width: 100,
                  // height: 40,
                  // outlined: true,
                  child: InkWell(
                    onTap: () {
                      router.chanageRandomString("Fashion");
                      router.routeSates();
                      context.push('/Categories');
                    },
                    child: SizedBox(
                      height: ResponsiveHelper.responsiveValue(context, 40, 40),
                      width:
                          ResponsiveHelper.responsiveValue(context, 100, 100),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          const Icon(
                            Icons.checkroom_outlined,
                            size: 17,
                            color: Colors.pink,
                          ),
                          Text(localizations.fashion,
                              style: bodyMedium.copyWith(
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const ResponsiveRowColumnItem(
                  child: SizedBox(
                height: 17,
              )),
            ],
          ),
          ResponsiveRowColumn(
            rowMainAxisAlignment: MainAxisAlignment.center,
            layout: ResponsiveRowColumnType.ROW,
            children: [
              ResponsiveRowColumnItem(
                child: Card(
                  // width: 100,
                  // height: 40,
                  // outlined: true,
                  child: InkWell(
                    onTap: () {
                      router.chanageRandomString("Tech Stores");
                      router.routeSates();
                      context.push(
                        '/Categories',
                        extra: "Tech Stores",
                      );
                    },
                    child: SizedBox(
                      height: ResponsiveHelper.responsiveValue(context, 40, 40),
                      width:
                          ResponsiveHelper.responsiveValue(context, 100, 100),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          const Icon(
                            Icons.phone_android_outlined,
                            size: 17,
                            color: Colors.blue,
                          ),
                          Text(localizations.techStores,
                              style: bodyMedium.copyWith(
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              ResponsiveRowColumnItem(
                child: Card(
                  // width: 100,
                  // height: 40,
                  //  outlined: true,
                  child: InkWell(
                    onTap: () async {
                      router.chanageRandomString("Cinema");
                      router.routeSates();
                      context.push(
                        '/Categories',
                        extra: "Cinema",
                      );
                    },
                    child: SizedBox(
                      height: ResponsiveHelper.responsiveValue(context, 40, 40),
                      width:
                          ResponsiveHelper.responsiveValue(context, 100, 100),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          const Icon(
                            Icons.local_movies_outlined,
                            size: 17,
                            color: Colors.amber,
                          ),
                          Text(localizations.cinema,
                              style: bodyMedium.copyWith(
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    });
  }
}
