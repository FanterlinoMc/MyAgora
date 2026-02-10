import 'package:Myagoraz/ui/app_gate.dart';
import 'package:Myagoraz/ui/pages/chat_list.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';
import '../pages/User/cart.dart';
import '../pages/User/user_profile.dart';
import '../pages/profile/profile_page.dart';
import '../pages/role_selection_screen.dart';
import '../store/orders.dart';

class WebProfile extends ConsumerWidget {
  const WebProfile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // final size = MediaQuery.of(context).size;
    return Consumer(builder: (context, ref, child) {
      final getStore = ref.watch(getchangeUser);
      return getStore.when(
        data: (DocumentSnapshot<Map<String, dynamic>>? value) {
          if (value == null || !value.exists) {
            return const RoleSelectionScreen();
          }
          final isOwner = (value.data())?['isStoreOwner'] == true;

          if (value.exists) {
            return ResponsiveVisibility(
              visible: true,
              replacement: AppGate(),
              hiddenConditions: const [
                Condition.smallerThan(
                  name: DESKTOP,
                )
              ],
              child: ResponsiveRowColumn(
                layout: ResponsiveRowColumnType.ROW,
                children: [
                  ResponsiveRowColumnItem(
                    rowFlex: 1,
                    // rowFlex: 1,
                    //  rowFit: FlexFit.tight,
                    child: isOwner ? const OrderPage() : const CartPage(),
                  ),
                  ResponsiveRowColumnItem(
                    rowFlex: 1,
                    //rowFit: FlexFit,
                    child: AppGate(),
                  ),
                  const ResponsiveRowColumnItem(
                    rowFlex: 1,
                    child: ChatList(),
                  ),
                ],
              ),
            );
          } else {
            // Avoid recursion to UserState → WebProfile → UserState loop
            return const RoleSelectionScreen();
          }
        },
        loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        error: (stack, erorr) => Center(
          child:
              Text(ref.l((localizations) => localizations.somethingWentWrong)),
        ),
      );
    });
  }
}
