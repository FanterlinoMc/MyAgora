import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:clowdstores/helpers/streams_providers.dart';
import 'package:clowdstores/ui/pages/shopping_feed.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../Widgets/text_styles.dart';
import '../../helpers/localization_helper.dart';
import '../pages/StoerViews/stores.dart';
import '../store/products/product_suggestion.dart';

class ShoppingFeedWeb extends ConsumerWidget {
  const ShoppingFeedWeb({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Size size = MediaQuery.of(context).size;
    bool isScreenWide = MediaQuery.of(context).size.width >= 1200;
    return Scaffold(backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        toolbarHeight: 0,
        backgroundColor: isScreenWide ? Colors.white : primaryColor,
      ),
      body: Consumer(
        builder: (context, ref, child) {
          final store = ref.watch(getPosts);
          return store.when(
            data: (QuerySnapshot? value) {
              return const ResponsiveVisibility(
                visible: true,
                replacement: ShoppingFeed(),
                hiddenConditions: [
                  Condition.smallerThan(
                    name: DESKTOP,
                  )
                ],
                child: ResponsiveRowColumn(
                    rowCrossAxisAlignment: CrossAxisAlignment.start,
                    layout: ResponsiveRowColumnType.ROW,
                    children: [
                      ResponsiveRowColumnItem(
                        rowFlex: 1,
                        child: ProductSuggestion(
                          scrollDirection: Axis.vertical,
                        ),
                      ),
                      ResponsiveRowColumnItem(
                        rowFlex: 1,
                        //rowFit: FlexFit,

                        child: ShoppingFeed(),
                      ),
                      ResponsiveRowColumnItem(
                        rowFlex: 1,
                        //rowFit: FlexFit,
                        child: StoresView(),
                      ),
                    ]),
              );
            },
            loading: () {
              return const Center(child: CircularProgressIndicator());
            },
            error: (value, stack) {
              return Center(child: Text(ref.l((localizations) => localizations.error ?? 'Error')));
            },
          );
        },
      ),
    );
  }
}
