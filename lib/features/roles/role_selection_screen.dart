// DIRECTION CONTRACT — onboarding, role selection (spec 2i mobile, 4h desktop)
//
// THESIS: On desktop the half of the window a phone does not have carries the
//   product's one-line case, while the form beside it asks the same question 2i
//   asks. The role cards grow a short list of what each side actually gets
//   once it chooses, so the decision is about outcomes and not labels.
// OWN-WORLD: Onboarding is fixed signage in both themes. First run happens
//   before anyone has picked a theme, so the value panel is
//   `AgoraTokens.onboardingPanel` on `onboardingCanvas` in light mode too, and
//   everything on it uses the `ink` roles.
// HONESTY: The value panel is public copy, and MARKETING_BRIEF.md §8 governs it.
//   The spec's "42 stores ranked in Cairo" is not drawn: §8 bans any merchant
//   count or city claim. In its place is a number the product can stand
//   behind. It is computed from the shipped confidence term rather than
//   typed, and it is the review count at which a rating stops being
//   discounted. The headline drops "live", because nothing writes ranking
//   scores in production. The body drops "which reviews other shoppers found
//   helpful", because that term is 0 until 20260910_wire_review_helpful.sql is
//   applied. Each card bullet names a surface that ships: 2h's climb panel,
//   2f's orders, 1a's category board, 1e's Near me.
//
// WIDTHS THIS WAS BUILT AGAINST
//   Below `webBreakpoint` (900) the build goes to `_buildChooser`, which is 2i
//   plus one addition: the EN | ع toggle beside the step rail (founder
//   decision, 2026-09-13; spec 2i draws none). 899 is the phone composition
//   stretched, as it always was.
//   Phone head row (page inset 22 each side): the rail is Expanded, then 16,
//   then the toggle, which is 3 tray pad + 1 border each side plus two options
//   of max(40, 2×10 + glyph) → 88 at 1×, about 108 at 1.5×, about 130 at 3×.
//     424 → 380 content: 380 − 16 − 88 = 276 for the rail; the 100 bar fits.
//     320 → 276 content: 172 at 1×, 152 at 1.5×, 130 at 3×; still over 100.
//     Arabic changes none of it: the glyphs are fixed and the "Step 1 of 2"
//     caption wraps inside the Expanded. The toggle sits on the left there.
//   The blocking states (preparing, verify failed, welcome back) carry no
//   toggle: they are transient, centred, and last until the profile resolves.
//   Split floor 1008 = 520 panel + 2×64 form pad + 360 narrowest form column.
//     This is a layout threshold inside this screen only, not a breakpoint.
//   1440: panel 520 (content 424), form side 920 → column capped at 460 and
//     centred. Role card copy = 460 − 2×24 − 50 − 16 = 346; title 314 beside
//     the 22 badge.
//   1272: form side 752 → column 460, same as 1440.
//   1024: form side 504 → column 376. Card copy 262, title 230.
//   1008: column 360. Card copy 246, title 214. The narrowest split.
//   900–1007: the panel stacks as a band over the form and the page scrolls
//     as one. Panel content is still 424, and the form column is 460.
//   Height: at 900 tall and 1× the form measures about 650 above a pinned CTA,
//   and the panel about 600. Both scroll on their own, so Arabic at raised
//   text scale runs longer instead of overflowing.

import '../../config/app_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/design_tokens.dart';
import '../../helpers/app_logger.dart';
import '../../helpers/error_handler.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_user_state.dart';
import '../../providers/language_provider.dart';
import '../../providers/supabase_auth_providers.dart';
import '../../services/supabase/auth/auth_redirect_config.dart';
import '../../ui/reviews/realtime_ranking_service.dart';
import 'role_provider.dart';

/// Screen 2i — onboarding, role selection.
///
/// The first screen a signed-in account ever sees, and in Arabic the first
/// screen an Arabic-speaking user ever sees. Two choices, each stating its
/// consequence in a sentence, so the decision is about what you will see
/// rather than what you are called.
///
/// The role literals are `'store_owner'` and `'customer'`: those exact strings
/// are what `onboarding_providers.dart` branches on to pick the next step, so
/// they are not an implementation detail of this screen.
class RoleSelectionScreen extends ConsumerStatefulWidget {
  /// Called instead of routing when the host wants to handle the outcome
  /// itself. The router does not pass one; the onboarding redirect takes over
  /// from the role write.
  final void Function(bool isStoreOwner)? onRoleSelected;

  const RoleSelectionScreen({super.key, this.onRoleSelected});

  @override
  ConsumerState<RoleSelectionScreen> createState() =>
      _RoleSelectionScreenState();
}

/// The two role literals the onboarding state machine understands.
const String _kStoreOwner = 'store_owner';
const String _kCustomer = 'customer';

// Spec 4h measurements that belong to this screen alone. Pads read
// vertical/horizontal, the way 2h reads "pad 15/16".

/// "Value panel 520 w · pad 44/48".
const double _valuePanelWidth = 520;
const double _panelPadV = 44;
const double _panelPadH = 48;

/// The panel's content width: 520 − 2×48.
const double _panelContent = _valuePanelWidth - _panelPadH * 2;

/// "body 14.5/1.7 max 380".
const double _panelBodyMeasure = 380;

/// Each of the two facts at the panel's foot. Two of them plus the 26 gap fit
/// the 424 content side by side; the [Wrap] stacks them if they ever cannot.
const double _panelFactWidth = 190;

/// "Form side pad 44/64".
const double _formPadV = 44;
const double _formPadH = 64;

/// The form column's cap. At 1440 the form side would otherwise hand a role
/// card 792px, which reads as a banner rather than a choice.
const double _formColumnMax = 460;

/// The narrowest form column the split will accept. Below it a role card's
/// copy drops under ~240 beside the 50 icon box and the check badge.
const double _formColumnMin = 360;

/// Where the panel and the form stop fitting side by side: 520 + 2×64 + 360.
const double _splitFloor =
    _valuePanelWidth + _formPadH * 2 + _formColumnMin;

/// "Role cards pad 24 r20 gap 20". 24 and 20 are off the spacing rhythm and
/// nobody else asks for them.
const double _roleCardPad = 24;
const double _roleCardGap = 20;

/// Below this column width the footnote stops sitting beside the CTA.
const double _ctaInlineMin = 400;

/// Each EN / ع option is at least this wide, so the two-letter and
/// one-letter labels sit in buttons of the same size.
const double _languageOptionMinWidth = 40;

/// The fewest reviews at which the shipped formula counts a rating at full
/// strength, i.e. its confidence term reaches 1. It is 9 today, because
/// log₁₀(9 + 1) = 1. It is derived from [RealtimeRankingService] rather than
/// typed, so the value panel's claim follows the formula if the formula
/// changes. Null means the term never saturates, and the fact is not shown.
final int? _reviewsToFullStrength = () {
  for (var n = 1; n <= 1000; n++) {
    final terms = RealtimeRankingService.calculateExplainability(
      averageRating: 5,
      reviewCount: n,
      helpfulCount: 0,
      reviewsLast30Days: 0,
    );
    if ((terms['confidence'] as double) >= 1.0) return n;
  }
  return null;
}();

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  bool _isLoading = false;

  /// The page a guest was on before sign-in (`?from=`), handed on to the
  /// setup step Continue opens so shopper setup can end there (fix pass C).
  String? _returnPath;
  String? _selectedRole;

  void _onCardTap(String role) {
    if (_isLoading) return;
    setState(() => _selectedRole = role);
  }

  Future<void> _handleContinue() async {
    final role = _selectedRole;
    if (role == null || _isLoading) return;

    setState(() => _isLoading = true);

    final returnPath = _returnPath;

    try {
      final isStoreOwner = role == _kStoreOwner;
      AppLogger.debug('Role selection: $role');

      await ref.read(userRoleNotifierProvider.notifier).selectRole(role);
      final currentUser = ref.read(supabaseUserStreamProvider).value;
      if (currentUser != null) {
        ref.invalidate(authUserProfileProvider(currentUser.id));
        ref.invalidate(authUserStateProvider);
      }

      final onRoleSelected = widget.onRoleSelected;
      if (onRoleSelected != null) {
        onRoleSelected(isStoreOwner);
      } else if (mounted) {
        context.go(AuthRedirectConfig.withReturnPath(
          isStoreOwner
              ? '/onboarding/business-setup'
              : '/onboarding/customer-setup',
          returnPath,
        ));
      }
    } catch (error, stackTrace) {
      AppLogger.error('Role selection failed: $error', error, stackTrace);
      if (mounted) {
        // Read through Localizations rather than `ref.l` here: this is a
        // callback, not a build, and `ref.watch` outside build is not allowed.
        await ErrorHandler.showErrorDialog(
          context,
          error,
          title: AppLocalizations.of(context)?.roleSaveFailedTitle,
          onRetry: _handleContinue,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _retryRoleCheck() {
    final user = ref.read(supabaseUserStreamProvider).value;
    if (user != null) {
      ref.invalidate(authUserProfileProvider(user.id));
    }
    ref.invalidate(authUserStateProvider);
  }

  @override
  Widget build(BuildContext context) {
    // Read here, not in `_handleContinue`: an inherited lookup belongs in
    // build. The page is keyed by its URI, so this is always the current one.
    _returnPath =
        AuthRedirectConfig.returnPathOf(GoRouterState.of(context).uri);
    final authUserState = ref.watch(authUserStateProvider);

    return authUserState.when(
      loading: () => _BlockingState(
        title: ref.l((l) => l.rolePreparingTitle),
        subtitle: ref.l((l) => l.rolePreparingBody),
      ),
      error: (_, __) => _BlockingState(
        title: ref.l((l) => l.roleVerifyFailedTitle),
        subtitle: ref.l((l) => l.roleVerifyFailedBody),
        actionLabel: ref.l((l) => l.retry),
        onAction: _retryRoleCheck,
      ),
      data: (state) {
        if (state.user == null || state.isLoading || state.profile == null) {
          return _BlockingState(
            title: ref.l((l) => l.rolePreparingTitle),
            subtitle: ref.l((l) => l.rolePreparingBody),
          );
        }

        // A returning user already has a role; the onboarding redirect is
        // about to move them on. Say so rather than offering the choice again
        // for one frame.
        if (state.profile!.role != null) {
          return _BlockingState(
            title: ref.l((l) => l.roleWelcomeBackTitle),
            subtitle: ref.l((l) => l.roleWelcomeBackBody),
          );
        }

        // Spec 4h is the same choice at desktop width, composed differently.
        // Everything below 900 is 2i and is reached unchanged.
        return LayoutBuilder(
          builder: (context, constraints) =>
              constraints.maxWidth >= AgoraTokens.webBreakpoint
                  ? _buildDesktopChooser()
                  : _buildChooser(),
        );
      },
    );
  }

  /// Spec 4h: value panel and form side by side, or stacked below
  /// [_splitFloor]. See the widths in the header.
  Widget _buildDesktopChooser() {
    return Scaffold(
      backgroundColor: AgoraTokens.onboardingCanvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= _splitFloor) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const SizedBox(
                    width: _valuePanelWidth,
                    child: ColoredBox(
                      color: AgoraTokens.onboardingPanel,
                      child: _ValuePanel(fillHeight: true),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: <Widget>[
                        // The choice scrolls; the action does not — the same
                        // arrangement as 2i, for the same reason.
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              _formPadH,
                              _formPadV,
                              _formPadH,
                              AgoraTokens.s22,
                            ),
                            child: _FormColumn(child: _buildDesktopForm()),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            _formPadH,
                            0,
                            _formPadH,
                            _formPadV,
                          ),
                          child: _FormColumn(child: _buildDesktopContinue()),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            // 900–1007: too narrow to give the form a readable column beside
            // a 520 panel, so the panel becomes a band and the page scrolls.
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const ColoredBox(
                    color: AgoraTokens.onboardingPanel,
                    child: _ValuePanel(fillHeight: false),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: _formPadH,
                      vertical: _formPadV,
                    ),
                    child: _FormColumn(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          _buildDesktopForm(),
                          const SizedBox(height: AgoraTokens.s26),
                          _buildDesktopContinue(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDesktopForm() {
    final selected = _selectedRole;

    // Same size and tracking as the 2i headline, one step up the display
    // scale. Arabic takes the −2px step alone; negative tracking damages its
    // joins.
    final headlineStyle = ref.isArabic
        ? AgoraTokens.arabic(AgoraTokens.displayWeb34)
        : AgoraTokens.displayWeb34.copyWith(letterSpacing: -1.2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // The toggle is fixed-width; the rail's column absorbs the rest, and
        // at the 360 floor that still leaves it about 250.
        const _RailAndLanguageRow(
          railWidth: AgoraTokens.onboardingRailWidthWeb,
        ),
        const SizedBox(height: AgoraTokens.s26),
        Text(
          ref.l((l) => l.roleWhichSideTitle),
          style: headlineStyle.copyWith(color: AgoraTokens.ink),
        ),
        const SizedBox(height: AgoraTokens.s10),
        Text(
          ref.l((l) => l.roleSwitchLaterBody),
          style: ref
              .localizedStyle(AgoraTokens.body145)
              .copyWith(color: AgoraTokens.inkMuted),
        ),
        const SizedBox(height: AgoraTokens.s26),
        _RoleCardDesktop(
          icon: Icons.storefront_outlined,
          title: ref.l((l) => l.roleRunStoreTitle),
          body: ref.l((l) => l.roleRunStoreBody),
          gets: <String>[
            ref.l((l) => l.roleStoreGetsRank),
            ref.l((l) => l.roleStoreGetsOrders),
          ],
          isSelected: selected == _kStoreOwner,
          onTap: () => _onCardTap(_kStoreOwner),
        ),
        const SizedBox(height: _roleCardGap),
        _RoleCardDesktop(
          icon: Icons.shopping_bag_outlined,
          title: ref.l((l) => l.roleShopTitle),
          body: ref.l((l) => l.roleShopBody),
          gets: <String>[
            ref.l((l) => l.roleShopGetsBoard),
            ref.l((l) => l.roleShopGetsNearby),
          ],
          isSelected: selected == _kCustomer,
          onTap: () => _onCardTap(_kCustomer),
        ),
      ],
    );
  }

  /// Spec 4h: "CTA 52 h r14 with 26px horizontal pad". The button is sized to
  /// its label and the footnote wraps beside it. The button is capped at 60%
  /// of the column so a long Arabic label at a raised text scale ellipsises
  /// instead of pushing the row wide. Below [_ctaInlineMin] the footnote drops
  /// under the button.
  Widget _buildDesktopContinue() {
    final role = _selectedRole;
    final isLoading = _isLoading;

    final String label;
    final String footnote;
    if (role == null) {
      label = ref.l((l) => l.roleContinueLabel);
      footnote = ref.l((l) => l.roleChooseOneHint);
    } else if (role == _kStoreOwner) {
      label = ref.l((l) => l.roleContinueAsStore);
      footnote = ref.l((l) => l.roleNextForStore);
    } else {
      label = ref.l((l) => l.roleContinueAsShopper);
      footnote = ref.l((l) => l.roleNextForShopper);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final button = ConstrainedBox(
          constraints: BoxConstraints(maxWidth: constraints.maxWidth * 0.6),
          child: SizedBox(
            height: AgoraTokens.primaryButtonMax,
            child: ElevatedButton(
              onPressed: role == null || isLoading ? null : _handleContinue,
              style: ElevatedButton.styleFrom(
                // Navy on accent, never white: white on #4FB8F0 is 2.22:1.
                backgroundColor: AgoraTokens.accent,
                foregroundColor: AgoraTokens.onAccent,
                disabledBackgroundColor: AgoraTokens.hairlineStrong,
                disabledForegroundColor: AgoraTokens.inkMuted,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: AgoraTokens.s26,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AgoraTokens.r14),
                ),
              ),
              // The label keeps its width while saving, so the button does
              // not shrink to the spinner and jump the footnote beside it.
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Visibility(
                    visible: !isLoading,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref.localizedStyle(AgoraTokens.title15),
                    ),
                  ),
                  if (isLoading)
                    const SizedBox(
                      width: AgoraTokens.icon19,
                      height: AgoraTokens.icon19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(AgoraTokens.onAccent),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );

        final note = Text(
          footnote,
          style: ref
              .localizedStyle(AgoraTokens.footnote115)
              .copyWith(color: AgoraTokens.inkMuted),
        );

        if (constraints.maxWidth < _ctaInlineMin) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              button,
              const SizedBox(height: AgoraTokens.s10),
              note,
            ],
          );
        }

        return Row(
          children: <Widget>[
            button,
            const SizedBox(width: AgoraTokens.s18),
            Expanded(child: note),
          ],
        );
      },
    );
  }

  Widget _buildChooser() {
    final selected = _selectedRole;

    // The spec sets the headline at 30/900 with −1.2px tracking. Negative
    // tracking is a Latin device — Arabic is a connected script and pulling
    // the letters together damages the joins — so Arabic takes the −2px size
    // step alone, as screen 1a's masthead does.
    final headlineStyle = ref.isArabic
        ? AgoraTokens.arabic(AgoraTokens.displayMobile30)
        : AgoraTokens.displayMobile30.copyWith(letterSpacing: -1.2);

    return Scaffold(
      backgroundColor: AgoraTokens.onboardingCanvas,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // The choice scrolls; the action does not. At 424×764 the whole
            // composition fits, but Arabic wraps longer and a short viewport
            // must never put the CTA out of reach.
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AgoraTokens.s22,
                  AgoraTokens.s22,
                  AgoraTokens.s22,
                  AgoraTokens.s22,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Spec 2i draws the rail alone; the founder added the
                    // language toggle beside it (2026-09-13), because a phone
                    // starts in its system language and many Arabic readers
                    // in Egypt keep theirs in English. See the widths in the
                    // header.
                    const _RailAndLanguageRow(
                      railWidth: AgoraTokens.onboardingRailWidth,
                    ),
                    const SizedBox(height: AgoraTokens.s22),
                    Text(
                      ref.l((l) => l.roleWhichSideTitle),
                      style: headlineStyle.copyWith(color: AgoraTokens.ink),
                    ),
                    const SizedBox(height: AgoraTokens.s10),
                    Text(
                      ref.l((l) => l.roleSwitchLaterBody),
                      style: ref
                          .localizedStyle(AgoraTokens.body135)
                          .copyWith(color: AgoraTokens.inkMuted),
                    ),
                    const SizedBox(height: AgoraTokens.s22),
                    _RoleCard(
                      icon: Icons.storefront_outlined,
                      title: ref.l((l) => l.roleRunStoreTitle),
                      body: ref.l((l) => l.roleRunStoreBody),
                      isSelected: selected == _kStoreOwner,
                      onTap: () => _onCardTap(_kStoreOwner),
                    ),
                    const SizedBox(height: AgoraTokens.s14),
                    _RoleCard(
                      icon: Icons.shopping_bag_outlined,
                      title: ref.l((l) => l.roleShopTitle),
                      body: ref.l((l) => l.roleShopBody),
                      isSelected: selected == _kCustomer,
                      onTap: () => _onCardTap(_kCustomer),
                    ),
                  ],
                ),
              ),
            ),
            _ContinueBar(
              selectedRole: selected,
              isLoading: _isLoading,
              onContinue: _handleContinue,
            ),
          ],
        ),
      ),
    );
  }
}

/// The head of the form: the step rail at the leading edge and the EN | ع
/// toggle at the trailing edge, on phones (2i) and desktop (4h) alike. One
/// widget for both so the two cannot drift.
///
/// The rail sits in an [Expanded], so the toggle keeps its intrinsic width
/// and the rail is handed whatever is left: a `Container` with a width is
/// still bound by its parent's maximum, so a 100 bar offered 80 draws 80 and
/// the caption wraps, and the row never overflows. The whole row is
/// directional, so the toggle is on the right in English and the left in
/// Arabic.
class _RailAndLanguageRow extends StatelessWidget {
  final double railWidth;

  const _RailAndLanguageRow({required this.railWidth});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: _StepRail(progress: 0.5, railWidth: railWidth),
          ),
        ),
        const SizedBox(width: AgoraTokens.s16),
        const _LanguageToggle(),
      ],
    );
  }
}

/// "Step 1 of 2" over a 100×5 rail (spec 2i). The rail fills from the leading
/// edge, so it runs right-to-left in Arabic without a mirrored asset.
class _StepRail extends ConsumerWidget {
  /// How far along onboarding this screen sits, 0–1.
  final double progress;

  /// 100 on mobile (2i); desktop passes [AgoraTokens.onboardingRailWidthWeb].
  final double railWidth;

  const _StepRail({
    required this.progress,
    this.railWidth = AgoraTokens.onboardingRailWidth,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          ref.l((l) => l.step1of2),
          style: ref
              .localizedStyle(AgoraTokens.label115)
              .copyWith(color: AgoraTokens.inkMuted),
        ),
        const SizedBox(height: 6),
        Container(
          width: railWidth,
          height: AgoraTokens.bar5,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AgoraTokens.hairlineStrong,
            borderRadius: BorderRadius.circular(AgoraTokens.r3),
          ),
          child: FractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: progress,
            heightFactor: 1,
            child: const ColoredBox(color: AgoraTokens.accent),
          ),
        ),
      ],
    );
  }
}

/// One role, and the sentence that says what picking it means.
///
/// The check badge is drawn in both states — a hairline ring unselected, a
/// filled accent disc selected — so choosing does not shift the row.
class _RoleCard extends ConsumerWidget {
  final IconData icon;
  final String title;
  final String body;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r18),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            padding: const EdgeInsets.all(AgoraTokens.s18),
            decoration: BoxDecoration(
              color: AgoraTokens.surfaceDark,
              borderRadius: BorderRadius.circular(AgoraTokens.r18),
              border: Border.all(
                color:
                    isSelected ? AgoraTokens.accent : AgoraTokens.hairlineStrong,
                width: isSelected
                    ? AgoraTokens.focusRingWidth
                    : AgoraTokens.hairlineWidth,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: AgoraTokens.iconBox44,
                  height: AgoraTokens.iconBox44,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AgoraTokens.accent
                        : AgoraTokens.hairlineStrong,
                    borderRadius: BorderRadius.circular(AgoraTokens.r13),
                  ),
                  child: Icon(
                    icon,
                    size: AgoraTokens.icon21,
                    color: isSelected ? AgoraTokens.onAccent : AgoraTokens.ink,
                  ),
                ),
                const SizedBox(width: AgoraTokens.s14),
                // Expanded against fixed-width siblings: the copy absorbs
                // every width from 320 up, so the row cannot overflow.
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: ref
                                  .localizedStyle(AgoraTokens.title15)
                                  .copyWith(color: AgoraTokens.ink),
                            ),
                          ),
                          const SizedBox(width: AgoraTokens.s10),
                          _CheckBadge(isSelected: isSelected),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        body,
                        style: ref
                            .localizedStyle(AgoraTokens.body135)
                            .copyWith(color: AgoraTokens.inkMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The 22px selection badge (spec 2i). Excluded from semantics: the card
/// already reports its selected state, and a second announcement is noise.
class _CheckBadge extends StatelessWidget {
  final bool isSelected;

  const _CheckBadge({required this.isSelected});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        width: AgoraTokens.checkBadge22,
        height: AgoraTokens.checkBadge22,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelected ? AgoraTokens.accent : Colors.transparent,
          border: Border.all(
            color: isSelected ? AgoraTokens.accent : AgoraTokens.hairlineStrong,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        child: isSelected
            ? const Icon(
                Icons.check_rounded,
                size: AgoraTokens.icon13,
                color: AgoraTokens.onAccent,
              )
            : null,
      ),
    );
  }
}

/// The 52h call to action and the footnote under it.
///
/// The footnote names what the *next* screen actually asks for, per role. It
/// is not the spec's wording, because the spec promises a city and favourite
/// categories that the customer profile form does not collect — a promise the
/// very next screen would break.
class _ContinueBar extends ConsumerWidget {
  final String? selectedRole;
  final bool isLoading;
  final VoidCallback onContinue;

  const _ContinueBar({
    required this.selectedRole,
    required this.isLoading,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = selectedRole;
    final isStoreOwner = role == _kStoreOwner;

    final String label;
    final String footnote;
    if (role == null) {
      label = ref.l((l) => l.roleContinueLabel);
      footnote = ref.l((l) => l.roleChooseOneHint);
    } else if (isStoreOwner) {
      label = ref.l((l) => l.roleContinueAsStore);
      footnote = ref.l((l) => l.roleNextForStore);
    } else {
      label = ref.l((l) => l.roleContinueAsShopper);
      footnote = ref.l((l) => l.roleNextForShopper);
    }

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.s22,
        0,
        AgoraTokens.s22,
        AgoraTokens.s22,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox(
            width: double.infinity,
            height: AgoraTokens.primaryButtonMax,
            child: ElevatedButton(
              onPressed: role == null || isLoading ? null : onContinue,
              style: ElevatedButton.styleFrom(
                // Navy on accent, never white: white on #4FB8F0 is 2.22:1.
                backgroundColor: AgoraTokens.accent,
                foregroundColor: AgoraTokens.onAccent,
                disabledBackgroundColor: AgoraTokens.hairlineStrong,
                disabledForegroundColor: AgoraTokens.inkMuted,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AgoraTokens.r14),
                ),
              ),
              child: isLoading
                  ? const SizedBox(
                      width: AgoraTokens.icon19,
                      height: AgoraTokens.icon19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(AgoraTokens.onAccent),
                      ),
                    )
                  : Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref.localizedStyle(AgoraTokens.title15),
                    ),
            ),
          ),
          const SizedBox(height: AgoraTokens.s10),
          Text(
            footnote,
            textAlign: TextAlign.center,
            style: ref
                .localizedStyle(AgoraTokens.footnote115)
                .copyWith(color: AgoraTokens.inkMuted),
          ),
        ],
      ),
    );
  }
}

/// What this screen shows while the profile is still resolving, when it could
/// not be read, and for a returning user who already has a role. Same canvas
/// as the chooser, so the transition between them is not a flash of a
/// different screen.
class _BlockingState extends ConsumerWidget {
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _BlockingState({
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = actionLabel;
    final action = onAction;

    return Scaffold(
      backgroundColor: AgoraTokens.onboardingCanvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AgoraTokens.s22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (action == null)
                  const SizedBox(
                    width: AgoraTokens.icon24,
                    height: AgoraTokens.icon24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AgoraTokens.accent),
                    ),
                  )
                else
                  const Icon(
                    Icons.error_outline_rounded,
                    size: AgoraTokens.icon24,
                    color: AgoraTokens.inkMuted,
                  ),
                const SizedBox(height: AgoraTokens.s18),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: ref
                      .localizedStyle(AgoraTokens.title17)
                      .copyWith(color: AgoraTokens.ink),
                ),
                const SizedBox(height: AgoraTokens.s10),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: ref
                      .localizedStyle(AgoraTokens.body135)
                      .copyWith(color: AgoraTokens.inkMuted),
                ),
                if (label != null && action != null) ...<Widget>[
                  const SizedBox(height: AgoraTokens.s18),
                  SizedBox(
                    height: AgoraTokens.primaryButtonMin,
                    child: ElevatedButton(
                      onPressed: action,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AgoraTokens.accent,
                        foregroundColor: AgoraTokens.onAccent,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AgoraTokens.r14),
                        ),
                      ),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ref.localizedStyle(AgoraTokens.title15),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Spec 4h — desktop ───────────────────────────────────────────────────────

/// Centres the form at [_formColumnMax] and lets it shrink to the space it
/// is given. The explicit infinite width is what makes the column fill up to
/// the cap instead of shrink-wrapping to its widest line.
class _FormColumn extends StatelessWidget {
  final Widget child;

  const _FormColumn({required this.child});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _formColumnMax),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}

/// The half of the window a phone does not have: the product's case in one
/// line, the two sentences that make it specific, and two facts.
///
/// [fillHeight] is the split layout, where the panel is full height, its
/// facts sit at the foot and it scrolls on its own. Otherwise it is the band
/// stacked over the form, and it takes only the height its content needs.
class _ValuePanel extends ConsumerWidget {
  final bool fillHeight;

  const _ValuePanel({required this.fillHeight});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // "Headline 40/900 (−1.8px)". The tracking is Latin only: Arabic takes
    // the −2px step and no tracking, the same as every other headline here.
    final headlineStyle = ref.isArabic
        ? AgoraTokens.arabic(AgoraTokens.displayWeb40)
        : AgoraTokens.displayWeb40.copyWith(letterSpacing: -1.8);

    // "body 14.5/1.7". Arabic keeps the 1.45 leading `arabic()` sets; 1.7 is
    // Latin leading.
    final bodyStyle = ref.isArabic
        ? AgoraTokens.arabic(AgoraTokens.body145)
        : AgoraTokens.body145.copyWith(height: 1.7);

    final pitch = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // The in-app brand (CTO, 2026-09-17). Not translated: it is a name.
        Text(
          AppConfig.appName,
          style: AgoraTokens.title17.copyWith(
            fontWeight: FontWeight.w900,
            color: AgoraTokens.accent,
          ),
        ),
        const SizedBox(height: AgoraTokens.s26),
        Text(
          ref.l((l) => l.roleValueHeadline),
          style: headlineStyle.copyWith(color: AgoraTokens.ink),
        ),
        const SizedBox(height: AgoraTokens.s18),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _panelBodyMeasure),
          child: Text(
            ref.l((l) => l.roleValueBody),
            style: bodyStyle.copyWith(color: AgoraTokens.inkMuted),
          ),
        ),
      ],
    );

    final reviews = _reviewsToFullStrength;
    final facts = Wrap(
      spacing: AgoraTokens.s26,
      runSpacing: AgoraTokens.s18,
      children: <Widget>[
        if (reviews != null)
          _ValueFact(
            value: Text(
              '$reviews',
              style: AgoraTokens.numerals(AgoraTokens.numeral44)
                  .copyWith(color: AgoraTokens.accent),
            ),
            label: ref.l((l) => l.roleValueReviewsLabel),
          ),
        _ValueFact(
          // Always "EN / ع", in both languages, so the fact reads the same in
          // either. Each half is set in the face that owns its script, because
          // the Roboto that `numerals` selects has no Arabic glyphs.
          value: Text.rich(
            TextSpan(
              style: AgoraTokens.numerals(AgoraTokens.numeral44)
                  .copyWith(color: AgoraTokens.ink),
              children: const <InlineSpan>[
                TextSpan(text: 'EN / '),
                TextSpan(
                  text: 'ع',
                  style: TextStyle(fontFamily: 'Alexandria'),
                ),
              ],
            ),
            textDirection: TextDirection.ltr,
          ),
          label: ref.l((l) => l.roleValueRtlLabel),
        ),
      ],
    );

    // In the split, [minHeight] is the panel's inner height and the facts are
    // pushed to its foot. The column is unbounded inside the scroll view, so
    // `spaceBetween` spends only what `minHeight` adds and never asserts. The
    // fixed 26 keeps the facts off the body when there is nothing to spend.
    Widget content(double minHeight) {
      return ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: _panelContent,
          minHeight: minHeight,
        ),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              pitch,
              const SizedBox(height: AgoraTokens.s26),
              facts,
            ],
          ),
        ),
      );
    }

    if (!fillHeight) {
      // The stacked band spans the window, so its content is centred at the
      // same 424 it has in the split rather than running 800 wide.
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: _panelPadH,
          vertical: _panelPadV,
        ),
        child: Center(child: content(0)),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final double inner = constraints.maxHeight - _panelPadV * 2;
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: _panelPadH,
            vertical: _panelPadV,
          ),
          child: content(inner > 0 ? inner : 0),
        );
      },
    );
  }
}

/// One of the panel's two facts: a figure over the sentence that says what
/// it counts.
class _ValueFact extends ConsumerWidget {
  final Widget value;
  final String label;

  const _ValueFact({required this.value, required this.label});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _panelFactWidth),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // A figure is one line. FittedBox shrinks it rather than letting a
          // raised text scale break "EN / ع" across two.
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: value,
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: ref
                .localizedStyle(AgoraTokens.label125)
                .copyWith(color: AgoraTokens.inkMuted),
          ),
        ],
      ),
    );
  }
}

/// The 2i role card at desktop measurements ("pad 24 r20 · icon box 50 r15"),
/// plus what the role gets once chosen.
///
/// Every entry in [gets] names a surface that ships behind the choice: see
/// the HONESTY note in the header. The check badge is the same one 2i draws,
/// so choosing does not shift the row here either.
class _RoleCardDesktop extends ConsumerWidget {
  final IconData icon;
  final String title;
  final String body;
  final List<String> gets;
  final bool isSelected;
  final VoidCallback onTap;

  const _RoleCardDesktop({
    required this.icon,
    required this.title,
    required this.body,
    required this.gets,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final itemStyle =
        ref.localizedStyle(AgoraTokens.label125).copyWith(color: AgoraTokens.ink);

    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r20),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            padding: const EdgeInsets.all(_roleCardPad),
            decoration: BoxDecoration(
              color: AgoraTokens.surfaceDark,
              borderRadius: BorderRadius.circular(AgoraTokens.r20),
              border: Border.all(
                color:
                    isSelected ? AgoraTokens.accent : AgoraTokens.hairlineStrong,
                width: isSelected
                    ? AgoraTokens.focusRingWidth
                    : AgoraTokens.hairlineWidth,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: AgoraTokens.iconBox50,
                  height: AgoraTokens.iconBox50,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AgoraTokens.accent
                        : AgoraTokens.hairlineStrong,
                    borderRadius: BorderRadius.circular(AgoraTokens.r15),
                  ),
                  child: Icon(
                    icon,
                    size: AgoraTokens.icon24,
                    color: isSelected ? AgoraTokens.onAccent : AgoraTokens.ink,
                  ),
                ),
                const SizedBox(width: AgoraTokens.s16),
                // Expanded against the 50 box and the 22 badge: at the 360
                // column floor the copy still has 246, and everything in it
                // wraps.
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: ref
                                  .localizedStyle(AgoraTokens.title17)
                                  .copyWith(color: AgoraTokens.ink),
                            ),
                          ),
                          const SizedBox(width: AgoraTokens.s10),
                          _CheckBadge(isSelected: isSelected),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        body,
                        style: ref
                            .localizedStyle(AgoraTokens.body135)
                            .copyWith(color: AgoraTokens.inkMuted),
                      ),
                      const SizedBox(height: AgoraTokens.s14),
                      for (final item in gets)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              // A dot, not a check: the badge above already
                              // uses the check to mean "chosen".
                              ExcludeSemantics(
                                child: Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    top: 6,
                                  ),
                                  child: Container(
                                    width: AgoraTokens.bar5,
                                    height: AgoraTokens.bar5,
                                    decoration: const BoxDecoration(
                                      color: AgoraTokens.accent,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: AgoraTokens.s10),
                              Expanded(child: Text(item, style: itemStyle)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "EN | ع" on the form side (spec 4h). This is a real control: it writes
/// the same preference as the You tab's language row, and the app's locale,
/// direction and type follow it. Spec page 3's segmented control: 34 h
/// buttons in a 3px tray, r8 in r11.
class _LanguageToggle extends ConsumerWidget {
  const _LanguageToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Semantics(
      container: true,
      label: ref.l((l) => l.language),
      child: Container(
        padding: const EdgeInsets.all(AgoraTokens.segmentedTrayPad),
        decoration: BoxDecoration(
          color: AgoraTokens.surfaceDark,
          borderRadius: BorderRadius.circular(AgoraTokens.r11),
          border: Border.all(color: AgoraTokens.hairlineStrong),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _LanguageOption(code: 'en', glyph: 'EN', fontFamily: 'Roboto'),
            _LanguageOption(code: 'ar', glyph: 'ع', fontFamily: 'Alexandria'),
          ],
        ),
      ),
    );
  }
}

class _LanguageOption extends ConsumerWidget {
  final String code;

  /// Each option names itself in its own script, so neither depends on the
  /// reader already being able to read the other.
  final String glyph;
  final String fontFamily;

  const _LanguageOption({
    required this.code,
    required this.glyph,
    required this.fontFamily,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSelected = ref.watch(currentLanguageProvider) == code;

    return Semantics(
      button: true,
      selected: isSelected,
      label: LanguageProvider.languageNames[code],
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AgoraTokens.r8),
          onTap: isSelected
              ? null
              : () => ref.read(languageProviderInstance).changeLanguage(code),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            height: AgoraTokens.segmentedButtonHeight,
            constraints:
                const BoxConstraints(minWidth: _languageOptionMinWidth),
            padding: const EdgeInsets.symmetric(horizontal: AgoraTokens.s10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? AgoraTokens.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(AgoraTokens.r8),
            ),
            child: Text(
              glyph,
              maxLines: 1,
              style: AgoraTokens.label13.copyWith(
                fontFamily: fontFamily,
                color: isSelected ? AgoraTokens.onAccent : AgoraTokens.inkMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
