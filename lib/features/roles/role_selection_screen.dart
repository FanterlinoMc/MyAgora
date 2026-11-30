// DIRECTION CONTRACT — onboarding, role selection (spec 2i mobile, 4h desktop)
//
// THESIS: On desktop the half of the window a phone does not have carries the
//   product's one-line case, while the form beside it asks the same question 2i
//   asks. The role cards grow a short list of what each side actually gets
//   once it chooses, so the decision is about outcomes and not labels.
// REDESIGN (2026-11-30, `docs/design/redesign/BRIEF.md` Part 1 and 1d): the
//   dark signage canvas is retired for the light paper page, in MyAgora's own
//   colours whatever palette the shopper picked ([OnboardingBrandTheme], by
//   the app's brightness, so dark works too). Role cards are white
//   (`surfaceContainerLow`) with a 1px `outlineVariant` edge; their icon sits
//   on the mint tile (`secondaryContainer`). Choosing a card is the selected
//   state — a plum edge, the plum-tint icon tile and the filled check — and
//   Continue is the one plum action. The desktop value panel, the EN/ع switch,
//   the step rail and the form column are the shared frame's own widgets
//   (`onboarding_scaffold.dart`), so this screen and the other three cannot
//   drift. The screen still lays out its own frame (Known issue 16): its
//   desktop Continue row and the blocking states do not fit the scaffold.
// HONESTY: The value panel is public copy, and MARKETING_BRIEF.md §8 governs it
//   (see [OnboardingValuePanel]). Each card bullet names a surface that ships:
//   2h's climb panel, 2f's orders, 1a's category board, 1e's Near me.
//
// WIDTHS THIS WAS BUILT AGAINST
//   Below `webBreakpoint` (900) the build goes to `_buildChooser`, which is 2i
//   plus one addition: the EN | ع switch beside the step rail (founder
//   decision 5, 2026-09-13; spec 2i draws none). 899 is the phone composition
//   stretched, as it always was.
//   Phone head row (page inset 22 each side): the rail is Expanded, then 16,
//   then the switch, which is 2 tray pad + 1 border each side plus two options
//   of max(44, 2×10 + glyph) → 94 at 1×, about 112 at 1.5×, about 134 at 3×.
//     424 → 380 content: 380 − 16 − 94 = 270 for the rail; the 100 bar fits.
//     320 → 276 content: 166 at 1×, about 126 at 3×; still over 100.
//     Arabic changes none of it: the glyphs are fixed and the "Step 1 of 2"
//     caption wraps inside the Expanded. The switch sits on the left there.
//   The blocking states (preparing, verify failed, welcome back) carry no
//   switch: they are transient, centred, and last until the profile resolves.
//   Split floor 1008 = [AgoraTokens.onboardingSplitFloor].
//   1440: panel 520 (content 424), form side 920 → column capped at 460 and
//     centred. Role card copy = 460 − 2×24 − 50 − 16 = 346; title 314 beside
//     the 22 badge.
//   1272: form side 752 → column 460, same as 1440.
//   1024: form side 504 → column 376. Card copy 262, title 230.
//   1008: column 360. Card copy 246, title 214. The narrowest split.
//   900–1007: the panel stacks as a band over the form and the page scrolls
//     as one. Panel content is still 424, and the form column is 460.
//   Height: the form scrolls above a pinned CTA, and the panel scrolls on its
//   own, so Arabic at raised text scale runs longer instead of overflowing.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/design_tokens.dart';
import '../../features/onboarding/onboarding_scaffold.dart';
import '../../helpers/app_logger.dart';
import '../../helpers/error_handler.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_user_state.dart';
import '../../providers/supabase_auth_providers.dart';
import '../../services/supabase/auth/auth_redirect_config.dart';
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

/// "Role cards pad 24 · gap 20" (spec 4h). 24 and 20 are off the spacing
/// rhythm and nobody else asks for them.
const double _roleCardPad = 24;
const double _roleCardGap = 20;

/// Below this column width the footnote stops sitting beside the CTA.
const double _ctaInlineMin = 400;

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

    // MyAgora's colours go on first; everything below reads them through the
    // Builder's context, never `context` above (which holds the palette).
    return OnboardingBrandTheme(
      child: Builder(
        builder: (BuildContext themed) {
          final ColorScheme scheme = Theme.of(themed).colorScheme;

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
              if (state.user == null ||
                  state.isLoading ||
                  state.profile == null) {
                return _BlockingState(
                  title: ref.l((l) => l.rolePreparingTitle),
                  subtitle: ref.l((l) => l.rolePreparingBody),
                );
              }

              // A returning user already has a role; the onboarding redirect
              // is about to move them on. Say so rather than offering the
              // choice again for one frame.
              if (state.profile!.role != null) {
                return _BlockingState(
                  title: ref.l((l) => l.roleWelcomeBackTitle),
                  subtitle: ref.l((l) => l.roleWelcomeBackBody),
                );
              }

              // Spec 4h is the same choice at desktop width, composed
              // differently. Everything below 900 is 2i.
              return LayoutBuilder(
                builder: (context, constraints) =>
                    constraints.maxWidth >= AgoraTokens.webBreakpoint
                        ? _buildDesktopChooser(scheme)
                        : _buildChooser(scheme),
              );
            },
          );
        },
      ),
    );
  }

  /// Spec 4h: the mint value panel and the form side by side, or stacked
  /// below [AgoraTokens.onboardingSplitFloor]. See the widths in the header.
  Widget _buildDesktopChooser(ColorScheme scheme) {
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= AgoraTokens.onboardingSplitFloor) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const SizedBox(
                    width: AgoraTokens.onboardingPanelWidth,
                    child: OnboardingValuePanel(fillHeight: true),
                  ),
                  Expanded(
                    child: Column(
                      children: <Widget>[
                        // The choice scrolls; the action does not — the same
                        // arrangement as 2i, for the same reason.
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              AgoraTokens.onboardingFormPadH,
                              AgoraTokens.onboardingFormPadV,
                              AgoraTokens.onboardingFormPadH,
                              AgoraTokens.s22,
                            ),
                            child: OnboardingFormColumn(
                              child: _buildDesktopForm(scheme),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            AgoraTokens.onboardingFormPadH,
                            0,
                            AgoraTokens.onboardingFormPadH,
                            AgoraTokens.onboardingFormPadV,
                          ),
                          child: OnboardingFormColumn(
                            child: _buildDesktopContinue(scheme),
                          ),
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
                  const OnboardingValuePanel(fillHeight: false),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AgoraTokens.onboardingFormPadH,
                      vertical: AgoraTokens.onboardingFormPadV,
                    ),
                    child: OnboardingFormColumn(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          _buildDesktopForm(scheme),
                          const SizedBox(height: AgoraTokens.s26),
                          _buildDesktopContinue(scheme),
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

  Widget _buildDesktopForm(ColorScheme scheme) {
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
        // The switch is fixed-width; the rail's column absorbs the rest, and
        // at the 360 floor that still leaves it about 250.
        const _RailAndLanguageRow(
          railWidth: AgoraTokens.onboardingRailWidthWeb,
        ),
        const SizedBox(height: AgoraTokens.s26),
        Text(
          ref.l((l) => l.roleWhichSideTitle),
          style: headlineStyle.copyWith(color: scheme.onSurface),
        ),
        const SizedBox(height: AgoraTokens.s10),
        Text(
          ref.l((l) => l.roleSwitchLaterBody),
          style: ref
              .localizedStyle(OnboardingType.body)
              .copyWith(color: scheme.onSurfaceVariant),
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

  /// Spec 4h: "CTA 52 h with 26px horizontal pad". The button is sized to its
  /// label and the footnote wraps beside it. The button is capped at 60% of
  /// the column so a long Arabic label at a raised text scale ellipsises
  /// instead of pushing the row wide. Below [_ctaInlineMin] the footnote drops
  /// under the button.
  Widget _buildDesktopContinue(ColorScheme scheme) {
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
              // The one plum action; disabled until a card is chosen.
              style: onboardingPrimaryButtonStyle(scheme).copyWith(
                padding: const WidgetStatePropertyAll<EdgeInsetsGeometry>(
                  EdgeInsets.symmetric(horizontal: AgoraTokens.s26),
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
                      style: ref.localizedStyle(
                        AgoraTokens.title15.copyWith(fontSize: 16),
                      ),
                    ),
                  ),
                  if (isLoading)
                    SizedBox(
                      width: AgoraTokens.icon19,
                      height: AgoraTokens.icon19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          scheme.onSurfaceVariant,
                        ),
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
              .localizedStyle(OnboardingType.secondary)
              .copyWith(color: scheme.onSurfaceVariant),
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

  Widget _buildChooser(ColorScheme scheme) {
    final selected = _selectedRole;

    // Negative tracking is a Latin device — Arabic is a connected script and
    // pulling the letters together damages the joins — so Arabic takes the
    // −2px size step alone, as screen 1a's masthead does.
    final headlineStyle = ref.isArabic
        ? AgoraTokens.arabic(AgoraTokens.displayMobile30)
        : AgoraTokens.displayMobile30.copyWith(letterSpacing: -1.2);

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // The choice scrolls; the action does not. At 424×764 the whole
            // composition fits, but Arabic wraps longer and a short viewport
            // must never put the CTA out of reach.
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AgoraTokens.s22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Spec 2i draws the rail alone; the founder added the
                    // language switch beside it (decision 5, 2026-09-13),
                    // because a phone starts in its system language and many
                    // Arabic readers in Egypt keep theirs in English.
                    const _RailAndLanguageRow(
                      railWidth: AgoraTokens.onboardingRailWidth,
                    ),
                    const SizedBox(height: AgoraTokens.s22),
                    Text(
                      ref.l((l) => l.roleWhichSideTitle),
                      style: headlineStyle.copyWith(color: scheme.onSurface),
                    ),
                    const SizedBox(height: AgoraTokens.s10),
                    Text(
                      ref.l((l) => l.roleSwitchLaterBody),
                      style: ref
                          .localizedStyle(OnboardingType.body)
                          .copyWith(color: scheme.onSurfaceVariant),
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
/// switch at the trailing edge, on phones (2i) and desktop (4h) alike. Both
/// pieces are the shared frame's, so this row and `OnboardingScaffold`'s head
/// row cannot drift.
///
/// The rail sits in an [Expanded], so the switch keeps its intrinsic width
/// and the rail is handed whatever is left, and the row never overflows. The
/// whole row is directional, so the switch is on the right in English and the
/// left in Arabic.
class _RailAndLanguageRow extends ConsumerWidget {
  final double railWidth;

  const _RailAndLanguageRow({required this.railWidth});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: OnboardingStepRail(
              label: ref.l((l) => l.step1of2),
              progress: 0.5,
              railWidth: railWidth,
            ),
          ),
        ),
        const SizedBox(width: AgoraTokens.s16),
        const OnboardingLanguageToggle(),
      ],
    );
  }
}

/// The card's colours for its state: a white card with a hairline, or the
/// chosen one with a plum edge and the plum-tint icon tile.
class _RoleCardColors {
  final Color edge;
  final double edgeWidth;
  final Color iconFill;
  final Color iconInk;

  const _RoleCardColors._(
    this.edge,
    this.edgeWidth,
    this.iconFill,
    this.iconInk,
  );

  factory _RoleCardColors.of(ColorScheme scheme, bool isSelected) {
    return isSelected
        ? _RoleCardColors._(
            scheme.primary,
            AgoraTokens.focusRingWidth,
            scheme.primaryContainer,
            scheme.onPrimaryContainer,
          )
        : _RoleCardColors._(
            scheme.outlineVariant,
            AgoraTokens.hairlineWidth,
            scheme.secondaryContainer,
            scheme.onSecondaryContainer,
          );
  }
}

/// One role, and the sentence that says what picking it means.
///
/// The check badge is drawn in both states — an outlined ring unselected, a
/// filled plum disc selected — so choosing does not shift the row.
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
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final _RoleCardColors colors = _RoleCardColors.of(scheme, isSelected);

    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            padding: const EdgeInsets.all(AgoraTokens.s18),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AgoraTokens.r16),
              border: Border.all(color: colors.edge, width: colors.edgeWidth),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: AgoraTokens.iconBox44,
                  height: AgoraTokens.iconBox44,
                  decoration: BoxDecoration(
                    color: colors.iconFill,
                    borderRadius: BorderRadius.circular(AgoraTokens.r12),
                  ),
                  child: Icon(
                    icon,
                    size: AgoraTokens.icon22,
                    color: colors.iconInk,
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
                                  .localizedStyle(AgoraTokens.title17)
                                  .copyWith(color: scheme.onSurface),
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
                            .localizedStyle(OnboardingType.body)
                            .copyWith(color: scheme.onSurfaceVariant),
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
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return ExcludeSemantics(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        width: AgoraTokens.checkBadge22,
        height: AgoraTokens.checkBadge22,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isSelected ? scheme.primary : Colors.transparent,
          border: Border.all(
            color: isSelected ? scheme.primary : scheme.outline,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
        child: isSelected
            ? Icon(
                Icons.check_rounded,
                size: AgoraTokens.icon15,
                color: scheme.onPrimary,
              )
            : null,
      ),
    );
  }
}

/// The pinned 52h call to action and the footnote under it, on the page's
/// white action bar (the same bar `OnboardingScaffold` pins on phones).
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
    final ColorScheme scheme = Theme.of(context).colorScheme;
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

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border(
          top: BorderSide(
            color: scheme.outlineVariant,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AgoraTokens.s22,
          AgoraTokens.s14,
          AgoraTokens.s22,
          AgoraTokens.s18,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: double.infinity,
              height: AgoraTokens.primaryButtonMax,
              child: ElevatedButton(
                onPressed: role == null || isLoading ? null : onContinue,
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
                    : Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ref.localizedStyle(
                          AgoraTokens.title15.copyWith(fontSize: 16),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: AgoraTokens.s10),
            Text(
              footnote,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(OnboardingType.secondary)
                  .copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

/// What this screen shows while the profile is still resolving, when it could
/// not be read, and for a returning user who already has a role. Same page as
/// the chooser, so the transition between them is not a flash of a different
/// screen.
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
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final label = actionLabel;
    final action = onAction;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AgoraTokens.s22),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AgoraTokens.onboardingFormColumnMax,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (action == null)
                    SizedBox(
                      width: AgoraTokens.icon24,
                      height: AgoraTokens.icon24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(scheme.primary),
                      ),
                    )
                  else
                    Icon(
                      Icons.error_outline_rounded,
                      size: AgoraTokens.icon24,
                      color: scheme.error,
                    ),
                  const SizedBox(height: AgoraTokens.s18),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: ref
                        .localizedStyle(AgoraTokens.title20)
                        .copyWith(color: scheme.onSurface),
                  ),
                  const SizedBox(height: AgoraTokens.s10),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: ref
                        .localizedStyle(OnboardingType.body)
                        .copyWith(color: scheme.onSurfaceVariant),
                  ),
                  if (label != null && action != null) ...<Widget>[
                    const SizedBox(height: AgoraTokens.s22),
                    SizedBox(
                      height: AgoraTokens.primaryButtonMin,
                      child: ElevatedButton(
                        onPressed: action,
                        style: onboardingPrimaryButtonStyle(scheme),
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ref.localizedStyle(
                            AgoraTokens.title15.copyWith(fontSize: 16),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Spec 4h — desktop ───────────────────────────────────────────────────────

/// The 2i role card at desktop measurements ("pad 24 · icon box 50"), plus
/// what the role gets once chosen.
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
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final _RoleCardColors colors = _RoleCardColors.of(scheme, isSelected);
    final itemStyle = ref
        .localizedStyle(OnboardingType.secondary)
        .copyWith(color: scheme.onSurface);

    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOut,
            padding: const EdgeInsets.all(_roleCardPad),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AgoraTokens.r16),
              border: Border.all(color: colors.edge, width: colors.edgeWidth),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: AgoraTokens.iconBox50,
                  height: AgoraTokens.iconBox50,
                  decoration: BoxDecoration(
                    color: colors.iconFill,
                    borderRadius: BorderRadius.circular(AgoraTokens.r12),
                  ),
                  child: Icon(
                    icon,
                    size: AgoraTokens.icon24,
                    color: colors.iconInk,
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
                                  .copyWith(color: scheme.onSurface),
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
                            .localizedStyle(OnboardingType.body)
                            .copyWith(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: AgoraTokens.s14),
                      for (final item in gets)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              // A dot, not a check: the badge above already
                              // uses the check to mean "chosen". Brand green,
                              // so plum stays the selected state alone.
                              ExcludeSemantics(
                                child: Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    top: 8,
                                  ),
                                  child: Container(
                                    width: AgoraTokens.bar5,
                                    height: AgoraTokens.bar5,
                                    decoration: BoxDecoration(
                                      color: scheme.secondary,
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
