import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Widgets/design_tokens.dart';
import '../../helpers/app_logger.dart';
import '../../helpers/error_handler.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_user_state.dart';
import '../../providers/supabase_auth_providers.dart';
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

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  bool _isLoading = false;
  String? _selectedRole;

  void _onCardTap(String role) {
    if (_isLoading) return;
    setState(() => _selectedRole = role);
  }

  Future<void> _handleContinue() async {
    final role = _selectedRole;
    if (role == null || _isLoading) return;

    setState(() => _isLoading = true);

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
        context.go(isStoreOwner
            ? '/onboarding/business-setup'
            : '/onboarding/customer-setup');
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

        return _buildChooser();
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
                    const _StepRail(progress: 0.5),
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

/// "Step 1 of 2" over a 100×5 rail (spec 2i). The rail fills from the leading
/// edge, so it runs right-to-left in Arabic without a mirrored asset.
class _StepRail extends ConsumerWidget {
  /// How far along onboarding this screen sits, 0–1.
  final double progress;

  const _StepRail({required this.progress});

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
          width: AgoraTokens.onboardingRailWidth,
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
