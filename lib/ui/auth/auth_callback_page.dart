import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/app_logger.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_user_state.dart';
import '../../providers/onboarding_providers.dart';
import '../../providers/supabase_auth_providers.dart';

class AuthCallbackPage extends ConsumerStatefulWidget {
  const AuthCallbackPage({super.key});

  @override
  ConsumerState<AuthCallbackPage> createState() => _AuthCallbackPageState();
}

class _AuthCallbackPageState extends ConsumerState<AuthCallbackPage> {
  Timer? _timeoutTimer;
  bool _timedOut = false;
  bool _loggedResolvedState = false;

  @override
  void initState() {
    super.initState();
    _timeoutTimer = Timer(const Duration(seconds: 12), () {
      if (!mounted) return;
      AppLogger.warning('auth_callback_timeout waiting_for_session_or_profile');
      setState(() {
        _timedOut = true;
      });
    });
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final onboarding = ref.watch(onboardingStateProvider);
    final authUserState = ref.watch(authUserStateProvider);
    final user = ref.watch(supabaseUserStreamProvider).value;
    final callbackError = _callbackErrorMessage(Uri.base);
    final profileError = authUserState.hasError ? authUserState.error : null;

    final waitingForSession =
        callbackError == null && user == null && !_timedOut;
    final waitingForOnboarding = user != null &&
        callbackError == null &&
        onboarding == AppOnboardingStep.loading;
    final shouldShowError = callbackError != null ||
        profileError != null ||
        onboarding == AppOnboardingStep.error ||
        (_timedOut && user == null);

    final errorMessage = callbackError != null
        ? l.authErrorMessage(callbackError)
        : (profileError != null
            ? l.signedInButCouldNotLoadSavedAccountDataYet
            : (onboarding == AppOnboardingStep.error
                ? l.couldNotFinishLoadingYourAccountAfterGoogleSignIn
                : l.googleSignInDidNotFinishInTimePleaseTryAgain));

    if (!shouldShowError &&
        user != null &&
        onboarding != AppOnboardingStep.loading &&
        !_loggedResolvedState) {
      _loggedResolvedState = true;
      AppLogger.info(
        'auth_callback_ready target=${_targetLocationFor(onboarding)} step=$onboarding',
      );
    }

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: shouldShowError
                  ? _AuthCallbackError(
                      message: errorMessage,
                      onRetry: () {
                        if (user != null) {
                          ref.invalidate(authUserProfileProvider(user.id));
                          ref.invalidate(authUserStateProvider);
                          setState(() {
                            _timedOut = false;
                            _loggedResolvedState = false;
                          });
                          return;
                        }
                        context.go('/SignInPage');
                      },
                    )
                  : _AuthCallbackLoading(
                      message: waitingForSession
                          ? l.signingYouIn
                          : waitingForOnboarding
                              ? l.finishingYourAccountSetup
                              : l.preparingYourAccount,
                    ),
            ),
          ),
        ),
      ),
    );
  }

  String _targetLocationFor(AppOnboardingStep onboarding) {
    switch (onboarding) {
      case AppOnboardingStep.needsRoleSelection:
        return '/onboarding/role-selection';
      case AppOnboardingStep.needsCustomerProfileSetup:
        return '/onboarding/customer-setup';
      case AppOnboardingStep.needsStoreProfileSetup:
        return '/onboarding/business-setup';
      case AppOnboardingStep.completedStoreOwner:
      case AppOnboardingStep.completedCustomer:
        return '/';
      case AppOnboardingStep.error:
      case AppOnboardingStep.notAuthenticated:
        return '/SignInPage';
      case AppOnboardingStep.loading:
        return '/auth/callback';
    }
  }

  String? _callbackErrorMessage(Uri uri) {
    final query = uri.queryParameters;
    final fragment = uri.fragment.isEmpty
        ? const <String, String>{}
        : Uri.splitQueryString(uri.fragment);

    final message = query['error_description'] ??
        query['error'] ??
        fragment['error_description'] ??
        fragment['error'];

    if (message == null || message.isEmpty) {
      return null;
    }

    return message.replaceAll('+', ' ');
  }
}

class _AuthCallbackLoading extends StatelessWidget {
  final String message;

  const _AuthCallbackLoading({required this.message});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(),
        const SizedBox(height: 20),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(
          AppLocalizations.of(context)!
              .pleaseWaitWhileWeConfirmYourGoogleSession,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _AuthCallbackError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _AuthCallbackError({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.error_outline,
          size: 52,
          color: Theme.of(context).colorScheme.error,
        ),
        const SizedBox(height: 16),
        Text(
          AppLocalizations.of(context)!.signInCouldNotBeCompleted,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: onRetry,
          child: Text(AppLocalizations.of(context)!.tryAgain),
        ),
      ],
    );
  }
}
