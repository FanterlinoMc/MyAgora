import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sign_in_button/sign_in_button.dart';

import '../../helpers/localization_helper.dart';
import '../../providers/auth_provider.dart';

class UserLogIn extends StatefulWidget {
  const UserLogIn({
    super.key,
  });
  @override
  State<UserLogIn> createState() => _UserLogInState();
}

class _UserLogInState extends State<UserLogIn> {
  final TextEditingController numberController = TextEditingController();
  @override
  void dispose() {
    numberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Size size = MediaQuery.of(context).size;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: KeyboardVisibilityBuilder(
        builder: (context, isKeyboardVisible) {
          return AnimatedPadding(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom),
            child: Consumer(builder: (context, ref, child) {
              // refresh() {
              //   return ref.refresh(authStateStraem);
              // }

              final authNotifier = ref.read(authProvider.notifier);
              return Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: <Widget>[
                      // const Text(
                      //   'Welcome to myagoraz',
                      //   style: TextStyle(fontSize: 25, color: Colors.white),
                      // ),
                      Image.asset(
                        'assets/logInUser.png',
                        height: 280,
                        width: 400,
                      ),
                      SizedBox(
                        width: size.width / 1.2,
                        child: Divider(
                          //    height: size.height * 0.01,
                          color: Theme.of(context).colorScheme.onPrimary,
                        ),
                      ),
                      Text(
                        ref.l((l) => l.shopSmart) ?? 'Shop Smart, Shop Local',
                        style: TextStyle(
                            fontSize: 30,
                            color: Theme.of(context).colorScheme.onPrimary),
                      ),
                      // const Text(
                      //   'Sign In as customer',
                      //   style: TextStyle(fontSize: 25, color: Colors.white),
                      // ),
                      const SizedBox(
                        height: 20,
                      ),
                      SignInButton(
                        Buttons.google,
                        text: ref.l((l) => l.signUpWithGoogle) ??
                            'Sign up with Google',
                        onPressed: () async {
                          final authNotifier = ref.read(authProvider.notifier);
                          await authNotifier.signInWithGoogle();
                        },
                      ),
                      TextButton(
                        child: Text(
                          ref.l((l) => l.privacyPolicy) ?? 'Privacy Policy',
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.onPrimary),
                        ),
                        onPressed: () {
                          if (context.mounted) {
                            context.go('/Privacy');
                          }
                        },
                      )
                    ],
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
