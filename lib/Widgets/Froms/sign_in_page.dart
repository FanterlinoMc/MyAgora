// DIRECTION CONTRACT — sign in (no spec screen; extends 2i/4h)
//
// WHY THERE IS NO SPEC FOR THIS: `docs/design/SCREEN_SPECS.txt` has no sign-in
//   page — no "sign in", "login", "password" or "auth" anywhere in its 29
//   pages. So this screen does not copy a frame; it takes the language of the
//   one onboarding screen the spec *does* draw (2i mobile / 4h desktop) and
//   asks its own question in it. That is what
//   `features/onboarding/onboarding_scaffold.dart` is: 2i/4h's composition,
//   lifted out so the four screens of onboarding read as one flow instead of
//   four visits to four products.
//
// THESIS: There is exactly one way into this product, and the screen should
//   look like it. One primary action, three sentences saying what an account
//   is actually for, and nothing else competing for the tap. The old page
//   offered a 64px globe tile, three benefit chips, a footer paragraph and a
//   privacy button all at roughly equal weight, on `Colors.white` with zero
//   design tokens.
//
// ONE METHOD, DELIBERATELY: authentication is Google OAuth and nothing else
//   (`AuthService.signInWithGoogle`, `OAuthProvider.google`). There is no
//   e-mail field, no password field, no "forgot password", no magic link and
//   no phone OTP — not hidden behind a disclosure, not present at all. The
//   `signInGoogleOnlyNote` line says so in both languages, because a sign-in
//   screen with one button and no explanation reads as broken.
//
// HONESTY: The three lines in the body each name a surface that ships — 2f's
//   order ladder, 2c/2d's reviews, 2a's Following tab. None of them says a
//   review moves the ranking: nothing writes ranking scores in production,
//   which is the same reason 4h's `roleValueHeadline` does not say "live".
//   Dropped from the old page: "Save what matters" (favourites are real but
//   have no surface in the redesign's four tabs) and "personalized discovery"
//   (`signInFooter`), which is a claim no shipped code makes. Caveat for the
//   report, not for the reader: `signInCanFollow` is true of the code — the
//   follow button and the Following tab both ship — but
//   `supabase/migrations/20260908_add_store_follows.sql` is still unapplied,
//   so until it is applied the Following tab sits in its honest empty state.
//
// NO STEP RAIL: 2i already calls itself "Step 1 of 2", and it is the screen
//   *after* this one. Numbering sign-in as a step would mean renumbering 2i,
//   which belongs to another file. So `stepLabel`/`stepProgress` are null here
//   and the frame draws no rail — the same reason the callback page has none.
//
// WIDTHS
//   Every width below [AgoraTokens.webBreakpoint] is the frame's 2i
//   composition; 900 and above is 4h's split, 1008 being where the 520 panel
//   and a 360 form column stop fitting side by side. The frame's own header
//   carries the arithmetic for 1440 / 1272 / 1024 / 1008 / 899 / 424 / 320.
//   EMBEDDED (see [SignInPage.redirectAfterSignIn]): the You tab and the web
//   profile tab render this screen *inside* the app shell. There the frame is
//   handed min(host, 424) so it draws 2i even in a 1440 window — a panel
//   arguing for the product has no business inside the reader's own profile
//   tab, and that call site renders a quiet centred column today.
//   Nothing here is a fixed-height row except the 52h action, whose label is
//   `Flexible` + ellipsis, so Arabic at a raised text scale wraps the prose
//   and shortens the label instead of overflowing.
//
// REDESIGN (2026-11-30, `docs/design/redesign/BRIEF.md`): the light paper page
//   of the rest of the app, in MyAgora's own colours whatever palette the
//   shopper picked (`OnboardingBrandTheme`, in the frame and around the
//   embedded column). The reasons sit in one white card with hairline rules,
//   each behind a mint icon tile; "Continue with Google" is the one plum
//   action; the privacy link is plum text at a 44 target. Body 16, footnote
//   14. Behaviour is unchanged: `_handleSignIn`, `PopScope`, the routes.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/onboarding/onboarding_scaffold.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/snackbar_helper.dart';
import '../../providers/auth_provider.dart';
import '../design_tokens.dart';

/// The Google brand tile inside the primary action. 26 inside a 52h button
/// leaves 13 above and below, so it reads as a mark set in the button rather
/// than a second button inside it.
const double _googleMarkSize = 26;

class SignInPage extends ConsumerStatefulWidget {
  /// Kept from the previous page, and unchanged for callers.
  ///
  /// Nothing here calls it: post-sign-in navigation belongs to the router's
  /// redirect (`helpers/router.dart`), which resolves the onboarding step and
  /// sends the session on. It is preserved because two call sites pass it and
  /// because a host that wants to react itself should not have to fork this
  /// screen.
  final Future<void> Function()? onLoginSuccess;

  /// False at the two call sites that render this screen *embedded* in a tab
  /// of the app shell (`ui/pages/User/you_page.dart`,
  /// `ui/WebUI/web_Profile.dart`) rather than as the `/SignInPage` route.
  ///
  /// It was dead. It now also selects the composition, because it already
  /// marks exactly the right set: an embedded sign-in is a panel inside
  /// somebody's profile tab and must stay the phone-width column it is today,
  /// while the standalone route gets 4h's desktop split.
  final bool redirectAfterSignIn;

  const SignInPage({
    super.key,
    this.onLoginSuccess,
    this.redirectAfterSignIn = true,
  });

  @override
  ConsumerState<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends ConsumerState<SignInPage> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(supabaseUserStreamProvider).value;

    // Preserved from the previous page: the system back gesture is refused
    // while OAuth is in flight, and once there is a session, because the
    // router's redirect is about to move this screen on.
    final bool disableBack = _isLoading || user != null;

    final Widget frame = OnboardingScaffold(
      title: ref.l((l) => l.welcomeTitle),
      subtitle: ref.l((l) => l.signInWhyBody),
      // No rail: see the NO STEP RAIL note in the header.
      footer: _SignInActions(
        isLoading: _isLoading,
        onSignIn: () => _handleSignIn(context, ref),
      ),
      child: const _WhatAnAccountIsFor(),
    );

    return PopScope(
      canPop: !disableBack,
      child: widget.redirectAfterSignIn ? frame : _embed(frame),
    );
  }

  /// Clamp the frame to a phone-width column when it is a tab's content. See
  /// the EMBEDDED note in the header. The margins either side are the brand
  /// page colour, so the column does not sit on the shopper's palette.
  Widget _embed(Widget frame) {
    return OnboardingBrandTheme(
      child: Builder(builder: _embedded(frame)),
    );
  }

  WidgetBuilder _embedded(Widget frame) => (BuildContext themed) {
    final Color page = Theme.of(themed).colorScheme.surface;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // Unbounded width: there is nothing to centre the column *in*, and a
        // `Spacer` is an `Expanded`, which cannot resolve a flex on an
        // unbounded main axis. So that case gets the column alone, with no
        // Row around it.
        if (!constraints.maxWidth.isFinite) {
          return ColoredBox(
            color: page,
            child: SizedBox(
              width: AgoraTokens.mobileFrame.width,
              child: frame,
            ),
          );
        }

        final double width = constraints.maxWidth
            .clamp(0.0, AgoraTokens.mobileFrame.width)
            .toDouble();

        return ColoredBox(
          color: page,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              const Spacer(),
              SizedBox(width: width, child: frame),
              const Spacer(),
            ],
          ),
        );
      },
    );
  };

  /// Preserved verbatim from the previous page: the loading guard, the
  /// "opening Google" notice, the launch, the not-launched message, the
  /// error message with its `errorPrefix`, and the reset in `finally`.
  Future<void> _handleSignIn(BuildContext context, WidgetRef ref) async {
    if (_isLoading) return;

    // Where the user was headed before the router sent them here
    // (`/SignInPage?from=…`). It is carried through the OAuth round trip so
    // web sign-in lands there instead of on `/`. Embedded in a tab there is
    // no such destination. Read before the first `await`.
    final String? from = widget.redirectAfterSignIn ? _routeFrom(context) : null;

    setState(() {
      _isLoading = true;
    });

    try {
      final authNotifier = ref.read(authProvider.notifier);

      if (mounted) {
        SnackBarHelper.info(
          context,
          ref.l((localizations) => localizations.openingGoogleSignIn),
          duration: const Duration(seconds: 2),
        );
      }

      final launched = await authNotifier.signInWithGoogle(from: from);

      if (!launched && context.mounted) {
        SnackBarHelper.error(
          context,
          ref.l((localizations) => localizations.googleSignInOpenFailed),
        );
      }
    } catch (e) {
      if (context.mounted) {
        SnackBarHelper.error(
          context,
          '${ref.l((localizations) => localizations.errorPrefix)}${e.toString()}',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// The `from` query of the current route, or null when there is none or
  /// this page is not under a GoRouter route. Validation happens in
  /// `AuthRedirectConfig.safeInAppPath`, on the way out and on the way back.
  String? _routeFrom(BuildContext context) {
    try {
      return GoRouterState.of(context).uri.queryParameters['from'];
    } catch (_) {
      return null;
    }
  }
}

/// The three things an account is for, as a list you scan rather than three
/// chips that read as controls.
///
/// One card with hairline rules between the rows, so the three sentences are
/// one statement and not three competing panels. Each row is an icon against
/// an [Expanded] sentence, so it absorbs every width from 320 up and wraps
/// instead of overflowing.
class _WhatAnAccountIsFor extends ConsumerWidget {
  const _WhatAnAccountIsFor();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(
          color: scheme.outlineVariant,
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _AccountReason(
            icon: Icons.receipt_long_outlined,
            label: ref.l((l) => l.signInCanOrder),
          ),
          Divider(
            height: AgoraTokens.hairlineWidth,
            thickness: AgoraTokens.hairlineWidth,
            color: scheme.outlineVariant,
          ),
          _AccountReason(
            icon: Icons.rate_review_outlined,
            label: ref.l((l) => l.signInCanReview),
          ),
          // `signInCanFollow` is hidden until following passes its signed-in
          // test (CTO, 2026-09-17). The string stays for when it returns.
        ],
      ),
    );
  }
}

class _AccountReason extends ConsumerWidget {
  final IconData icon;
  final String label;

  const _AccountReason({required this.icon, required this.label});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(AgoraTokens.s16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          // Decoration beside its own sentence; the sentence is the label, so
          // a screen reader should not hear the glyph named as well. The mint
          // tile is the redesign's feature-card icon (`.ma-featcard__icon`).
          ExcludeSemantics(
            child: Container(
              width: kOnboardingTapTarget,
              height: kOnboardingTapTarget,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: scheme.secondaryContainer,
                borderRadius: BorderRadius.circular(AgoraTokens.r12),
              ),
              child: Icon(
                icon,
                size: AgoraTokens.icon22,
                color: scheme.onSecondaryContainer,
              ),
            ),
          ),
          const SizedBox(width: AgoraTokens.s14),
          Expanded(
            child: Text(
              label,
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

/// The pinned action area: one primary action, the sentence that explains why
/// it is the only one, and the privacy link.
class _SignInActions extends ConsumerWidget {
  final bool isLoading;
  final VoidCallback onSignIn;

  const _SignInActions({required this.isLoading, required this.onSignIn});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          width: double.infinity,
          height: AgoraTokens.primaryButtonMax,
          child: ElevatedButton(
            onPressed: isLoading ? null : onSignIn,
            // The one plum action on the screen. While it runs it is the
            // disabled fill, with the spinner in the muted ink.
            style: onboardingPrimaryButtonStyle(scheme),
            child: isLoading
                ? SizedBox(
                    width: AgoraTokens.icon19,
                    height: AgoraTokens.icon19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        scheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      const _GoogleMark(),
                      const SizedBox(width: AgoraTokens.s10),
                      // Flexible, not Expanded: the label sits beside the mark
                      // at its own width and only gives ground — ellipsising —
                      // when Arabic at a raised text scale runs past the
                      // button.
                      Flexible(
                        child: Text(
                          ref.l((l) => l.continueWithGoogle),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ref.localizedStyle(
                            AgoraTokens.title15.copyWith(fontSize: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: AgoraTokens.s10),
        Text(
          ref.l((l) => l.signInGoogleOnlyNote),
          textAlign: TextAlign.center,
          style: ref
              .localizedStyle(OnboardingType.secondary)
              .copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        TextButton(
          // Preserved verbatim: `go`, not `push`, and the same route.
          onPressed: () => context.go('/Privacy'),
          style: TextButton.styleFrom(
            foregroundColor: scheme.primary,
            minimumSize: const Size(0, kOnboardingTapTarget),
            padding: const EdgeInsets.symmetric(horizontal: AgoraTokens.s10),
          ),
          child: Text(
            ref.l((l) => l.privacyPolicy),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref.localizedStyle(OnboardingType.label),
          ),
        ),
      ],
    );
  }
}

/// Google's mark, on the white tile its brand guidance asks for.
///
/// The white tile is a brand asset rather than content, and it sits on the
/// plum button in both themes. The four-colour G is drawn as a
/// gradient-masked glyph because the project ships no Google asset and
/// inventing a flat blue one would misrepresent the mark.
class _GoogleMark extends StatelessWidget {
  const _GoogleMark();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: _googleMarkSize,
        height: _googleMarkSize,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AgoraTokens.r8),
        ),
        child: ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (Rect bounds) => const LinearGradient(
            colors: <Color>[
              Color(0xFF4285F4),
              Color(0xFF34A853),
              Color(0xFFFBBC05),
              Color(0xFFEA4335),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(bounds),
          // Not localised and not scaled by the text scale: it is a logotype.
          child: const Text(
            'G',
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontFamily: 'Roboto',
              fontSize: 17,
              fontWeight: FontWeight.w900,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}
