import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Data/sign_In_google.dart';
import '../../Widgets/adaptive_appbar.dart';
import '../../Widgets/button.dart';
import '../../helpers/localization_helper.dart';

class DashBrod extends ConsumerWidget {
  final dynamic storeInfo;
  DashBrod({super.key, this.storeInfo});

  final googleUser = SignInWithGoogle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: CustomScrollView(slivers: [
        AdaptiveSliverAppBar(
          leading: kIsWeb ? null : const BackButton(),
          actions: [
            IconButton(
              onPressed: () {
                context.push('/Settings');
              },
              icon: Icon(Icons.settings),
            ),
            // IconButton(
            // icon: const Icon(Icons.logout_sharp),
            // onPressed: () {
            // googleUser.signOut();
            // if (context.mounted) {
            // context.go('/');
            // }
            // ref.invalidate(authStateStraem);
            // },
            // ),
          ],
        ),
        SliverList(
          delegate: SliverChildListDelegate(
            <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: CloudButton(
                      isPrimary: false,
                      name: ref.l((localizations) =>
                          localizations.addProducts ?? 'Add Products'),
                      onPressed: () async {
                        if (context.mounted) {
                          context.push(
                            '/EditProduct',
                            extra: storeInfo,
                          );
                        }
                      },
                    ),
                  ),
                  CloudButton(
                    isPrimary: false,
                    name: ref.l((localizations) =>
                        localizations.editProfile ?? 'Edit Profile'),
                    onPressed: () {
                      if (context.mounted) {
                        context.push('/EditStore', extra: storeInfo);
                      }
                    },
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CloudButton(
                        isPrimary: false,
                        name: ref.l((localizations) =>
                            localizations.orders ?? 'Orders'),
                        onPressed: () {
                          if (context.mounted) {
                            context.push('/OrderPage');
                          }
                        }),
                    CloudButton(
                        isPrimary: false,
                        name: ref
                            .l((localizations) => localizations.post ?? 'Post'),
                        onPressed: () {
                          if (context.mounted) {
                            context.push('/AddPost');
                          }
                        }),
                    // Consumer(builder: (build, ref, context) {
                    // final router = ref.read(cacheState.notifier);
                    // return CloudButton(
                    // name: 'change language', onPressed: () {});
                    // }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ]),
    );
  }
}
