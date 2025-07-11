import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:responsive_framework/responsive_framework.dart';

import '../../helpers/change_notifiiers.dart';
import '../../l10n/app_localizations.dart';
import '../text-styles.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key, Future<Null> Function()? onLoginSuccess});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  @override
  Widget build(BuildContext context) {
    //final user = SignInWithGoogle();

//TODO fix the  sign in functionality signn in in the first instance
    return Scaffold(
      backgroundColor: appBarColor,
      body: Consumer(builder: (context, ref, child) {
        final localizations = AppLocalizations('en');
        final userSignIn = ref.read(signIn);
        // final store = ref(storeNotifer);
        //FirebaseAuth auth;s
        return Center(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              // SizedBox(height: MediaQuery.of(context).size.height / 10.),
              Wrap(children: [
                Container(
                  width: ResponsiveValue(context,
                      defaultValue: 600.0,
                      conditionalValues: [
                        const Condition.smallerThan(
                          name: TABLET,
                          value: 600.0,
                        ),
                      ]).value,
                  decoration: BoxDecoration(
                      border: Border.all(
                        color: Colors.white,
                        width: 2,
                      ),
                      borderRadius: (BorderRadius.circular(30))),
                  padding: const EdgeInsets.symmetric(vertical: 30),
                  child: Column(
                    children: [
                      Text(
                        textAlign: TextAlign.center,
                        localizations.welcomeTitle,
                        style: headingLarge.copyWith(color: Colors.white),
                      ),
                      const SizedBox(height: 10.0),
                      Text(
                        textAlign: TextAlign.center,
                        localizations.welcomeSubtitle1,
                        style: headingMedium.copyWith(color: Colors.white),
                      ),
                      Text(
                        textAlign: TextAlign.center,
                        localizations.welcomeSubtitle2,
                        style: bodyLarge.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ]),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 30),
                child: ElevatedButton(
                  child: const Text(
                    "Sign in with Google",
                  ),
                  // text: "Sign up with Google",
                  // shape: Border.all(color: appBarColor),
                  onPressed: () async {
                    try {
                      {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Row(
                              children: [
                                const CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                                const SizedBox(width: 16),
                                Text(localizations.welcomeSignUp),
                              ],
                            ),
                            duration: const Duration(milliseconds: 500),
                            backgroundColor: Colors.blue,
                          ),
                        );
                      }

                      // Attempt to sign in with Google
                      final userCredential =
                          await userSignIn.signInWithGoogle();

                      // Check if sign-in was successful and user has UID
                      if (userCredential == null) {
                        // User cancelled the sign-in
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Row(
                                children: [
                                  Icon(Icons.info_outline, color: Colors.white),
                                  SizedBox(width: 16),
                                  Text('Sign-in was cancelled'),
                                ],
                              ),
                              backgroundColor: Colors.orange,
                            ),
                          );
                        }
                        return;
                      }

                      // Check if user has a valid UID
                      final user = userCredential.user;
                      if (user == null || user.uid.isEmpty) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Row(
                                children: [
                                  Icon(Icons.error_outline,
                                      color: Colors.white),
                                  SizedBox(width: 16),
                                  Text('Sign-in failed: No user ID received'),
                                ],
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                        return;
                      }

                      // Success - user has valid UID, continue to next screen
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Row(
                              children: [
                                const Icon(Icons.check_circle,
                                    color: Colors.white),
                                const SizedBox(width: 16),
                                Text('Welcome, ${user.displayName ?? 'User'}!'),
                              ],
                            ),
                            backgroundColor: Colors.green,
                            duration: const Duration(seconds: 2),
                          ),
                        );

                        // Navigate to next screen after successful sign-in
                        await context.push('/OpeningView');
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Row(
                              children: [
                                const Icon(Icons.error_outline,
                                    color: Colors.white),
                                const SizedBox(width: 16),
                                Text('Sign-in error: ${e.toString()}'),
                              ],
                            ),
                            duration: const Duration(seconds: 3),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }

                    //  user.changeStoreToken();
                  },
                ),
              ),
              TextButton(
                child: const Text("Privacy Policy"),
                onPressed: () {
                  context.go("/Privacy");
                },
              )
            ],
          ),
        );
      }),
    );
  }
}
