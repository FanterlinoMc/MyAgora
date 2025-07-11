import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../Data/sign_In_google.dart';
import '../../Widgets/adaptive_appbar.dart';
import '../../Widgets/button.dart';

class DashBrod extends StatelessWidget {
  final dynamic storeInfo;
  DashBrod({super.key, this.storeInfo});

  final googleUser = SignInWithGoogle();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(slivers: [
        AdaptiveSliverAppBar(
          leading: kIsWeb ? null : const BackButton(),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout_sharp),
              onPressed: () {
                googleUser.signOut();
                context.go('/');
                //  ref.invalidate(authStateStraem);
              },
            ),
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
                      name: "add Products",
                      onPressed: () async {
                        context.push(
                          '/EditProduct',
                          extra: storeInfo,
                        );
                      },
                    ),
                  ),
                  CloudButton(
                    isPrimary: false,
                    name: "Edite Profile",
                    onPressed: () {
                      context.push('/EditStore', extra: storeInfo);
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
                        name: "Orders",
                        onPressed: () {
                          context.push('/OrderPage');
                        }),
                    CloudButton(
                        isPrimary: false,
                        name: "Post",
                        onPressed: () {
                          context.push('/AddPost');
                        }),
                    // Consumer(builder: (build, ref, context) {
                    // final router = ref.read(cacheState.notifier);
                    // return CloudButton(
                    // name: "change language", onPressed: () {});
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
