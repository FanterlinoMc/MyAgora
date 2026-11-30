// DIRECTION CONTRACT — completing sign-in (no spec screen; extends 2i/4h)
//
// THESIS: This is the moment between the sign-in screen and the role chooser,
//   and it used to be the one place in onboarding that looked like a different
//   product: a bare `Scaffold`, a default `CircularProgressIndicator` and
//   `Theme.of(context).textTheme`. It now sits in the same frame as the two
//   screens on either side of it (`features/onboarding/onboarding_scaffold.dart`
//   — 2i mobile, 4h desktop), so signing in reads as one unbroken flow rather
//   than a flash of the Material default between two designed pages.
//
// WHAT CHANGED AND WHAT DID NOT: only the presentation. The 12-second timeout,
//   every one of the four error messages and the order they are chosen in, the
//   `auth_callback_timeout` / `auth_callback_ready` log lines, the retry that
//   invalidates the profile when there *is* a session and routes to
//   `/SignInPage` when there is not, `_targetLocationFor`,
//   `_callbackErrorMessage` reading both the query and the fragment, and
//   `PopScope(canPop: false)` are unchanged. The router owns the redirect off
//   this page and still does.
//
// NO STEP RAIL: 2i calls itself "Step 1 of 2" and is the screen *after* this
//   one, so numbering this moment as a step would mean renumbering 2i. The
//   progress here is a bar with no end, which is the honest shape: nobody
//   knows how long Google and the profile read will take.
//
// REDESIGN (2026-11-30): the frame's light paper page in MyAgora's colours
//   (see `onboarding_scaffold.dart`). The bar is plum on the quiet track, the
//   failure notice a white card with the error-role icon, and Try again the
//   one plum action. Body 16.
//
// WIDTHS: all of them belong to the frame — 4h's split at 1008 and above,
//   4h's stacked band from 900 to 1007, 2i below 899. Nothing on this page has
//   a fixed height, and the two lines of type wrap, so Arabic at a raised text
//   scale runs longer instead of overflowing.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/design_tokens.dart';
import '../../features/onboarding/onboarding_scaffold.dart';
import '../../helpers/app_logger.dart';
import '../../helpers/localization_helper.dart';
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

    // The same four messages in the same order of precedence as before. Read
    // through `ref.l` rather than `AppLocalizations.of(context)` so the page
    // follows the language the onboarding frame's EN/ع toggle writes.
    final String errorMessage;
    if (callbackError != null) {
      final String reason = callbackError;
      errorMessage = ref.l((l) => l.authErrorMessage(reason));
    } else if (profileError != null) {
      errorMessage = ref.l((l) => l.signedInButCouldNotLoadSavedAccountDataYet);
    } else if (onboarding == AppOnboardingStep.error) {
      errorMessage =
          ref.l((l) => l.couldNotFinishLoadingYourAccountAfterGoogleSignIn);
    } else {
      errorMessage =
          ref.l((l) => l.googleSignInDidNotFinishInTimePleaseTryAgain);
    }

    if (!shouldShowError &&
        user != null &&
        onboarding != AppOnboardingStep.loading &&
        !_loggedResolvedState) {
      _loggedResolvedState = true;
      AppLogger.info(
        'auth_callback_ready target=${_targetLocationFor(onboarding)} step=$onboarding',
      );
    }

    // Refusing the pop is the whole point of this page: the router is mid-way
    // through resolving where the session belongs, and a back gesture here
    // lands on a half-resolved state.
    return PopScope(
      canPop: false,
      child: shouldShowError
          ? OnboardingScaffold(
              title: ref.l((l) => l.signInCouldNotBeCompleted),
              footer: _RetryAction(onRetry: () => _retry(user?.id)),
              child: _CallbackNotice(
                icon: Icons.error_outline_rounded,
                message: errorMessage,
              ),
            )
          : OnboardingScaffold(
              title: waitingForSession
                  ? ref.l((l) => l.signingYouIn)
                  : waitingForOnboarding
                      ? ref.l((l) => l.finishingYourAccountSetup)
                      : ref.l((l) => l.preparingYourAccount),
              subtitle:
                  ref.l((l) => l.pleaseWaitWhileWeConfirmYourGoogleSession),
              child: const _CallbackProgress(),
            ),
    );
  }

  /// Preserved verbatim: with a session, re-read the profile in place; without
  /// one, start again at the sign-in screen.
  void _retry(String? userId) {
    if (userId != null) {
      ref.invalidate(authUserProfileProvider(userId));
      ref.invalidate(authUserStateProvider);
      setState(() {
        _timedOut = false;
        _loggedResolvedState = false;
      });
      return;
    }
    context.go('/SignInPage');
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

/// A bar with no end.
///
/// Drawn at the step rail's height and radius (5px, r3) so the two read as one
/// system, and deliberately *not* at its width: the rail is a 100/120 caption
/// above a headline, and this bar is the screen's whole content, so it spans
/// the form column — 380 on a 424 phone, 460 on the desktop split. It is
/// indeterminate because nothing on this page can honestly say how far along
/// Google and the profile read are.
class _CallbackProgress extends StatelessWidget {
  const _CallbackProgress();

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AgoraTokens.r3),
      child: SizedBox(
        height: AgoraTokens.bar5,
        width: double.infinity,
        child: LinearProgressIndicator(
          backgroundColor: scheme.surfaceContainerHighest,
          valueColor: AlwaysStoppedAnimation<Color>(scheme.primary),
        ),
      ),
    );
  }
}

/// What went wrong, in the card idiom the rest of onboarding uses.
///
/// The message is sometimes Google's own `error_description`, so it is prose of
/// unknown length: the icon is fixed and the text is [Expanded], which is what
/// makes the row safe at 320 and at a raised text scale.
class _CallbackNotice extends ConsumerWidget {
  final IconData icon;
  final String message;

  const _CallbackNotice({required this.icon, required this.message});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(AgoraTokens.s18),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(
          color: scheme.outlineVariant,
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          ExcludeSemantics(
            child: Icon(
              icon,
              size: AgoraTokens.icon22,
              // The error role: #A3262F on white is 7.3:1 (tokens.css,
              // `--danger`), and the dark scheme's #FFB3B3 holds on its card.
              color: scheme.error,
            ),
          ),
          const SizedBox(width: AgoraTokens.s14),
          Expanded(
            child: Text(
              message,
              style: ref
                  .localizedStyle(OnboardingType.body)
                  .copyWith(color: scheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

/// The one action this page offers when it cannot finish.
class _RetryAction extends ConsumerWidget {
  final VoidCallback onRetry;

  const _RetryAction({required this.onRetry});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: double.infinity,
      height: AgoraTokens.primaryButtonMax,
      child: ElevatedButton(
        onPressed: onRetry,
        style: onboardingPrimaryButtonStyle(Theme.of(context).colorScheme),
        child: Text(
          ref.l((l) => l.tryAgain),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: ref.localizedStyle(AgoraTokens.title15.copyWith(fontSize: 16)),
        ),
      ),
    );
  }
}
