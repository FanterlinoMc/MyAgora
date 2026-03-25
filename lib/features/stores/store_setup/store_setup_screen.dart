import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../Widgets/Froms/sign_in_page.dart';
import '../../../Widgets/Froms/add_business_from.dart';
import '../../../providers/auth_provider.dart';

class StoreSetupScreen extends ConsumerWidget {
  const StoreSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(currentUserIdProvider);

    if (userId == null) {
      return const SignInPage();
    }

    return AddBusiness(
      isOnboarding: true,
      onComplete: () {
        context.go('/');
      },
    );
  }
}
