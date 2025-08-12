import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../helpers/streams_providers.dart';
import '../ui/WebUI/web_profile.dart';
import 'Froms/sign_in_page.dart';

class UserState extends ConsumerWidget {
  const UserState({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateStraem);
    return authState.when(data: (value) {
      if (value != null) {
        return const WebProfile();
      } else {
        return const SignInPage();
      }
    }, loading: () {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }, error: (stack, erorr) {
      return const Center(child: Text('Profile Error'));
    });
  }
}


