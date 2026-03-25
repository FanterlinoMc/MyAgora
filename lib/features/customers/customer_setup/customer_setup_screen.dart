import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../Widgets/Froms/sign_in_page.dart';
import '../../../Widgets/Froms/user_profile_form.dart';
import '../../../providers/auth_provider.dart';

class CustomerSetupScreen extends ConsumerWidget {
  const CustomerSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserIdProvider);

    if (userId == null) {
      return const SignInPage();
    }

    return UserProfileForm(
      isOnboarding: true,
      onComplete: () {
        context.go('/');
      },
    );
  }
}
