// DIRECTION CONTRACT — Delete my account (the band at the foot of `/Settings`
// and the sheet it opens)
//
// NO SPEC PAGE. Google Play requires an in-app way to delete an account (CTO,
// 2026-09-21). The server half is backend's `delete_my_account`
// (`supabase/migrations/20260921_delete_my_account.sql`); the client contract
// it must be driven by is quoted in `delete_account_data.dart`.
//
// THESIS: the most consequential thing a person can do in this app is told to
//   them in full BEFORE anything happens, in the two lists they actually care
//   about — what goes, and what stays — and then asked for twice: a checkbox
//   they must tick, and a button that is the only red thing on the screen.
//   No euphemism: the word is "deleted", and the sentence that follows it says
//   nobody can bring it back.
//
// WHERE IT LIVES: one entry point, `/Settings`, in its own band under a gap
//   below Sign out. That is the account's settings page on BOTH shells — the
//   phone reaches it from 2g's gear (`you_page.dart`) and the desktop from 4f's
//   rail row (`web/account_desktop_rail.dart`), which is where sign out,
//   language and theme already live for a desktop account. Repeating a
//   destructive action on three surfaces is how one of them drifts.
//
// HONESTY:
//   · The band is drawn only when `delete_my_account` answers. On an
//     unmigrated database (PGRST202 / PGRST203 / 42883) there is no row, no
//     error and no dead button — the feature simply is not offered.
//   · "Past orders stay" is the truth, said in both places it matters: in the
//     caption under the row and in the sheet's own "What stays" block. The
//     person is taken out of them; the sale is the store's record.
//   · An owner is warned about their shop before they tick anything, and the
//     refusal that names the shops is a second sheet, not a snackbar.
//   · `store_has_open_orders` offers no retry, because a retry cannot pass.
//   · The envelope's `warnings` are English server copy and are never
//     displayed. Only the code before the colon is read: a shopper whose own
//     orders were still in flight is told so, in their own language, in the
//     confirmation that follows the deletion.
//
// THE ONE UNCONDITIONAL RULE: on success the caller signs out whatever else
//   happens (backend's contract). An access token already in memory stays
//   valid for up to an hour, and a session left running would keep a working
//   `auth.uid()` against a schema where that account's rows are gone — every
//   own-row read would come back empty, silently. `AuthNotifier.signOut`
//   bottoms out in the same `auth.signOut()` backend names and swallows its
//   own exception, so "unconditionally" holds by construction; the route and
//   the cache clearing happen either way.
//
// WIDTHS: the band is a settings row, so it inherits `/Settings`' column (424
//   below 900, 720 above). The sheet clamps itself the same way from its own
//   constraints and caps at 86% of the window's height, scrolling inside that.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';
// `auth_provider.dart` re-exports the base auth providers, so
// `currentUserIdProvider` comes with it (the import both `you_sections.dart`
// and `settings_page.dart` already use).
import '../../../providers/auth_provider.dart';
import '../../../providers/auth_user_state.dart';
import '../../../providers/onboarding_providers.dart';
import 'delete_account_data.dart';
import 'you_data.dart';
import 'you_sections.dart';

/// The band at the foot of `/Settings`: a gap, a rule, the one red row, and a
/// line saying what it does.
///
/// Renders nothing at all until the availability probe says the function is
/// there, so an unmigrated database shows no trace of the feature.
class DeleteAccountBand extends ConsumerWidget {
  const DeleteAccountBand({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    // `valueOrNull ?? false`: while the probe is in flight there is no row.
    // A destructive control that appears a second after the page settles is
    // worse than one that takes a moment to arrive.
    final available = ref.watch(deleteAccountAvailableProvider).valueOrNull;
    if (available != true) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const SizedBox(height: AgoraTokens.s26),
        const YouSettingsRule(),
        YouSettingsRow(
          icon: Icons.person_remove_outlined,
          label: l10n.deleteAccountAction,
          isDestructive: true,
          onTap: () => showDeleteAccountFlow(context),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: AgoraTokens.s14),
          child: Text(
            l10n.deleteAccountRowCaption,
            style: ref
                .localizedStyle(AgoraTokens.body125)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
        const YouSettingsRule(),
      ],
    );
  }
}

/// Opens the flow, and owns everything that happens after it succeeds.
///
/// The sheet itself only decides; this function is what signs out, drops the
/// account's cached reads and leaves for the signed-out start. It is written
/// here rather than inside the sheet because every one of those steps must
/// survive the sheet being gone.
Future<void> showDeleteAccountFlow(BuildContext context) async {
  final theme = Theme.of(context);
  final l10n = AppLocalizations.of(context)!;

  // All taken before the first await: the sheet closes and the router replaces
  // this page, and a disposed widget's context cannot be used after that. The
  // messenger is the one `MaterialApp` installs above the router, so it
  // outlives the route we are leaving.
  final messenger = ScaffoldMessenger.of(context);
  final router = GoRouter.of(context);
  final container = ProviderScope.containerOf(context, listen: false);
  final userId = container.read(currentUserIdProvider);

  final outcome = await showModalBottomSheet<DeleteAccountOutcome>(
    context: context,
    isScrollControlled: true,
    // Fixed at open time and never changed: the call in the middle of this
    // flow must not be dismissible, so nothing here is. Every stage draws its
    // own way out instead.
    isDismissible: false,
    enableDrag: false,
    backgroundColor: theme.colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AgoraTokens.sheetTopRadius),
      ),
    ),
    builder: (_) => const _DeleteAccountSheet(),
  );

  if (outcome == null ||
      outcome.kind != DeleteAccountOutcomeKind.deleted) {
    return;
  }

  // Unconditional, in this order: end the session, drop what was read for the
  // account that no longer exists, then leave.
  await container.read(authProvider.notifier).signOut();
  _clearAccountCaches(container, userId);
  router.go('/SignInPage');

  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        outcome.openOrdersAnonymised
            ? l10n.deleteAccountDoneOpenOrders
            : l10n.deleteAccountDone,
      ),
      behavior: SnackBarBehavior.floating,
      duration: Duration(seconds: outcome.openOrdersAnonymised ? 8 : 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
      ),
    ),
  );
}

/// Everything this session read for the deleted account.
///
/// Sign-out alone does not clear these: the order, cart, chat and favourites
/// streams read the user id non-reactively (accounts' known issue 9), so a
/// consumer kept alive across the transition can still be holding the previous
/// account's rows. The *stream* providers are invalidated, never the counts
/// derived from them — invalidating a derived `Provider` re-runs the mapping
/// against the cached value and refreshes nothing (CLAUDE.md).
void _clearAccountCaches(ProviderContainer container, String? userId) {
  if (userId != null && userId.isNotEmpty) {
    container.invalidate(authUserProfileProvider(userId));
  }
  container.invalidate(authUserStateProvider);
  container.invalidate(youReviewImpactProvider);
  container.invalidate(getUserOrders);
  container.invalidate(getCart);
  container.invalidate(getFavorites);
  container.invalidate(getFavoriteStores);
  container.invalidate(messageList);
}

enum _Stage { explain, working, closeStores, blocked, failed, sessionGone }

class _DeleteAccountSheet extends ConsumerStatefulWidget {
  const _DeleteAccountSheet();

  @override
  ConsumerState<_DeleteAccountSheet> createState() =>
      _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends ConsumerState<_DeleteAccountSheet> {
  _Stage _stage = _Stage.explain;
  bool _understood = false;
  List<DeleteAccountStore> _stores = const <DeleteAccountStore>[];
  List<String> _openOrderRefs = const <String>[];

  /// The one call. [closeStores] is sent only after the second sheet.
  Future<void> _run({bool closeStores = false}) async {
    setState(() => _stage = _Stage.working);

    final outcome = await ref
        .read(deleteAccountServiceProvider)
        .delete(closeStores: closeStores);

    if (!mounted) return;

    switch (outcome.kind) {
      case DeleteAccountOutcomeKind.deleted:
        // The caller signs out and routes; this sheet's job ends here.
        Navigator.of(context).pop(outcome);
        return;
      case DeleteAccountOutcomeKind.mustCloseStores:
        setState(() {
          _stores = outcome.stores;
          // Refusing again after we already agreed to close them would mean
          // the server and this screen disagree; that is a failure, not a
          // second question.
          _stage = closeStores ? _Stage.failed : _Stage.closeStores;
        });
        return;
      case DeleteAccountOutcomeKind.storeHasOpenOrders:
        setState(() {
          _openOrderRefs = outcome.openOrderRefs;
          _stage = _Stage.blocked;
        });
        return;
      case DeleteAccountOutcomeKind.sessionGone:
        setState(() => _stage = _Stage.sessionGone);
        return;
      case DeleteAccountOutcomeKind.failed:
        setState(() => _stage = _Stage.failed);
        return;
    }
  }

  void _close() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // The delete is in flight: a back gesture here would leave the caller
      // with no outcome while the server carries on.
      canPop: _stage != _Stage.working,
      child: SafeArea(
        top: false,
        // Constraints, not MediaQuery: this sheet opens over either shell.
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double column =
                constraints.maxWidth >= AgoraTokens.webBreakpoint
                    ? AgoraTokens.webReadingColumnMax
                    : AgoraTokens.mobileFrame.width;

            return Center(
              child: SizedBox(
                width: column,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.86,
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AgoraTokens.mobilePageInset,
                      AgoraTokens.s18,
                      AgoraTokens.mobilePageInset,
                      AgoraTokens.s26,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: _stageChildren(context),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _stageChildren(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    switch (_stage) {
      case _Stage.explain:
        return _explain(l10n);
      case _Stage.working:
        return _working(l10n);
      case _Stage.closeStores:
        return _closeStores(l10n);
      case _Stage.blocked:
        return _blocked(l10n);
      case _Stage.failed:
        return _failed(l10n);
      case _Stage.sessionGone:
        return _sessionGone(l10n);
    }
  }

  // ── Stage 1: what goes, what stays, and two deliberate acts ──────────────

  List<Widget> _explain(AppLocalizations l10n) {
    // An owner is told about the shop before they tick anything. The wording
    // holds whether or not the shop is still open: a shop that is already
    // closed never reaches the second sheet, and the sentence does not promise
    // that it will.
    final bool ownsStore = ref.watch(onboardingStateProvider) ==
        AppOnboardingStep.completedStoreOwner;

    return <Widget>[
      _SheetTitle(l10n.deleteAccountTitle),
      const SizedBox(height: AgoraTokens.s10),
      _Lead(l10n.deleteAccountLead),
      const SizedBox(height: AgoraTokens.s18),
      _Block(
        heading: l10n.deleteAccountGoesTitle,
        body: l10n.deleteAccountGoesBody,
      ),
      const SizedBox(height: AgoraTokens.s14),
      _Block(
        heading: l10n.deleteAccountStaysTitle,
        body: l10n.deleteAccountStaysBody,
      ),
      if (ownsStore) ...<Widget>[
        const SizedBox(height: AgoraTokens.s14),
        _Paragraph(l10n.deleteAccountStoreNote),
      ],
      const SizedBox(height: AgoraTokens.s10),
      CheckboxListTile(
        value: _understood,
        onChanged: (value) => setState(() => _understood = value ?? false),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        title: Text(
          l10n.deleteAccountUnderstand,
          style: ref
              .localizedStyle(AgoraTokens.body135)
              .copyWith(color: Theme.of(context).colorScheme.onSurface),
        ),
      ),
      const SizedBox(height: AgoraTokens.s10),
      _DestructiveButton(
        label: l10n.deleteAccountAction,
        // Nothing can be fired by accident: the button does not work until the
        // sentence beside the box has been read and ticked.
        onPressed: _understood ? () => _run() : null,
      ),
      const SizedBox(height: AgoraTokens.s10),
      _QuietButton(label: l10n.cancel, onPressed: _close),
    ];
  }

  // ── Working ──────────────────────────────────────────────────────────────

  List<Widget> _working(AppLocalizations l10n) {
    return <Widget>[
      const SizedBox(height: AgoraTokens.s18),
      const Center(child: CircularProgressIndicator()),
      const SizedBox(height: AgoraTokens.s18),
      Center(child: _Paragraph(l10n.deleteAccountWorking)),
      const SizedBox(height: AgoraTokens.s18),
    ];
  }

  // ── Stage 2: the shops, named, and what closing them means ───────────────

  List<Widget> _closeStores(AppLocalizations l10n) {
    return <Widget>[
      _SheetTitle(l10n.deleteAccountStoresTitle),
      const SizedBox(height: AgoraTokens.s10),
      _Paragraph(l10n.deleteAccountStoresBody),
      const SizedBox(height: AgoraTokens.s14),
      for (final store in _stores)
        _NamedRow(
          icon: Icons.storefront_outlined,
          // `business_name` can arrive empty; a generic noun beats a blank row.
          text: store.name.isEmpty ? l10n.deleteAccountUnnamedStore : store.name,
        ),
      const SizedBox(height: AgoraTokens.s18),
      _DestructiveButton(
        label: l10n.deleteAccountStoresAction,
        onPressed: () => _run(closeStores: true),
      ),
      const SizedBox(height: AgoraTokens.s10),
      _QuietButton(label: l10n.cancel, onPressed: _close),
    ];
  }

  // ── Refused: somebody is waiting for an order ────────────────────────────

  List<Widget> _blocked(AppLocalizations l10n) {
    return <Widget>[
      _SheetTitle(l10n.deleteAccountOpenOrdersTitle),
      const SizedBox(height: AgoraTokens.s10),
      _Paragraph(l10n.deleteAccountOpenOrdersBody),
      const SizedBox(height: AgoraTokens.s14),
      for (final reference in _openOrderRefs)
        _NamedRow(
          icon: Icons.receipt_long_outlined,
          text: reference,
          // An order reference is a code, not prose: it reads left to right in
          // Arabic too.
          isReference: true,
        ),
      const SizedBox(height: AgoraTokens.s18),
      // No retry: no flag overrides this refusal, so offering one would be
      // offering a button that cannot work.
      _QuietButton(label: l10n.close, onPressed: _close),
    ];
  }

  // ── Nothing was changed ──────────────────────────────────────────────────

  List<Widget> _failed(AppLocalizations l10n) {
    return <Widget>[
      _SheetTitle(l10n.deleteAccountFailedTitle),
      const SizedBox(height: AgoraTokens.s10),
      _Paragraph(l10n.deleteAccountFailedBody),
      const SizedBox(height: AgoraTokens.s18),
      _DestructiveButton(label: l10n.retry, onPressed: () => _run()),
      const SizedBox(height: AgoraTokens.s10),
      _QuietButton(label: l10n.close, onPressed: _close),
    ];
  }

  // ── The session went away before anything was deleted ────────────────────

  List<Widget> _sessionGone(AppLocalizations l10n) {
    return <Widget>[
      _SheetTitle(l10n.deleteAccountSessionGoneTitle),
      const SizedBox(height: AgoraTokens.s10),
      _Paragraph(l10n.deleteAccountSessionGoneBody),
      const SizedBox(height: AgoraTokens.s18),
      _QuietButton(
        label: l10n.signIn,
        onPressed: () async {
          // `unauthorized` means `auth.uid()` was null SERVER-side; this client
          // still believes it holds a session, and the router would bounce a
          // believed-authenticated client straight off `/SignInPage` again.
          // So the client is made to agree with the server first — the same
          // sign-out the success path makes, without the snackbar. Sign-in's
          // own behaviour is untouched.
          final router = GoRouter.of(context);
          final notifier = ref.read(authProvider.notifier);
          Navigator.of(context).pop();
          await notifier.signOut();
          router.go('/SignInPage');
        },
      ),
    ];
  }
}

// ── Pieces ──────────────────────────────────────────────────────────────────

class _SheetTitle extends ConsumerWidget {
  final String text;

  const _SheetTitle(this.text);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Text(
      text,
      style: ref
          .localizedStyle(AgoraTokens.title17)
          .copyWith(color: Theme.of(context).colorScheme.onSurface),
    );
  }
}

/// The sentence that says it cannot be undone. It carries the error role,
/// because it is the only thing on the sheet that must not be skimmed.
class _Lead extends ConsumerWidget {
  final String text;

  const _Lead(this.text);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Text(
      text,
      style: ref
          .localizedStyle(AgoraTokens.body135)
          .copyWith(color: Theme.of(context).colorScheme.error),
    );
  }
}

class _Paragraph extends ConsumerWidget {
  final String text;

  const _Paragraph(this.text);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Text(
      text,
      style: ref
          .localizedStyle(AgoraTokens.body135)
          .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    );
  }
}

/// A heading and the list under it, as prose rather than bullets: the list is
/// short, and bullets in Arabic need a mirrored glyph for no gain here.
class _Block extends ConsumerWidget {
  final String heading;
  final String body;

  const _Block({required this.heading, required this.body});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: AgoraTokens.s14,
        horizontal: AgoraTokens.s16,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AgoraTokens.r15),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            heading,
            style: ref
                .localizedStyle(AgoraTokens.title15)
                .copyWith(color: theme.colorScheme.onSurface),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: ref
                .localizedStyle(AgoraTokens.body135)
                .copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// One shop, or one order reference.
class _NamedRow extends ConsumerWidget {
  final IconData icon;
  final String text;
  final bool isReference;

  const _NamedRow({
    required this.icon,
    required this.text,
    this.isReference = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            icon,
            size: AgoraTokens.icon19,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textDirection: isReference ? TextDirection.ltr : null,
              textAlign: isReference ? TextAlign.start : null,
              style: ref
                  .localizedStyle(AgoraTokens.body135)
                  .copyWith(color: theme.colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

/// The only red button in the account. Disabled until it has been earned.
class _DestructiveButton extends ConsumerWidget {
  final String label;
  final VoidCallback? onPressed;

  const _DestructiveButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: theme.colorScheme.error,
        foregroundColor: theme.colorScheme.onError,
        minimumSize: const Size.fromHeight(AgoraTokens.primaryButtonMin),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r12),
        ),
      ),
      child: Text(
        label,
        maxLines: 2,
        textAlign: TextAlign.center,
        style: ref.localizedStyle(AgoraTokens.title15),
      ),
    );
  }
}

/// The way out, on every stage that has one.
class _QuietButton extends ConsumerWidget {
  final String label;
  final VoidCallback onPressed;

  const _QuietButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size.fromHeight(AgoraTokens.primaryButtonMin),
        foregroundColor: theme.colorScheme.onSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r12),
        ),
      ),
      child: Text(
        label,
        maxLines: 2,
        textAlign: TextAlign.center,
        style: ref.localizedStyle(AgoraTokens.title15),
      ),
    );
  }
}
