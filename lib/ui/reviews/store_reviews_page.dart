// DIRECTION CONTRACT — the reviews page shell (spec 2c)
//
// THESIS: One job, so one action. "Write a review" is docked at 50 h r13 over
//   the spec's bottom fade — a scrim rather than an opaque bar, so the list
//   reads as continuing underneath it instead of ending at it. The list is
//   padded by exactly the dock's height, so the last review can always be
//   scrolled clear.
// OWN-WORLD: the 424 frame the spec was drawn at is a clamp, not a fixed
//   width: `SizedBox` still honours incoming constraints, so this is
//   min(424, viewport) — a no-op on a 320 phone. The desktop composition is
//   4g and is a different design: from 900 up this page hands its body to
//   `StoreReviewsDesktop` (web/store_reviews_desktop.dart), and everything
//   below 900 is the 2c composition, unchanged.
// HONESTY: the CTA is hidden for the one person who genuinely cannot use it —
//   the owner of *this* store. It used to be hidden from every `store_owner`,
//   which is broader than the rule: an owner is still a shopper everywhere
//   else, and the `reviews_reject_self` trigger enforces only the narrow one.
//   Signed-out shoppers keep the button; the sheet asks them to sign in, which
//   is a better answer than a button that is not there.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Models/store.dart';
import '../../Widgets/adaptive_appbar.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/streams_providers.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/supabase_auth_providers.dart';
import '../../providers/unified_favorites_provider.dart';
import '../Notification/favorite_heart_button.dart';
import 'reviews_list.dart';
import 'web/store_reviews_desktop.dart';
import 'write_review_sheet.dart';

/// Spec 2c: "CTA 50 h r13 over a 40% bottom fade."
const double _fadeOpacity = 0.4;

class StoreReviewsPage extends ConsumerWidget {
  final String storeId;

  const StoreReviewsPage({super.key, required this.storeId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final store = ref.watch(selectedStoreStream(storeId)).valueOrNull;

    final isFavorited = ref.watch(isStoreFavoritedProvider(storeId));
    final isPending = ref.watch(isStoreFavoritePendingProvider(storeId));

    // `viewPadding`, not `padding`: the dock clears the home indicator whether
    // or not a keyboard is up.
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    final canWrite = _canWriteReview(ref, store);
    final dockHeight = canWrite
        ? AgoraTokens.dockedActionHeight + AgoraTokens.s14 * 2 + bottomInset
        : bottomInset;

    // Composition is chosen from the width this page was actually given, not
    // from the window: the route is a full-width page today, but a
    // `LayoutBuilder` stays right if it is ever hosted in a narrower pane.
    // 900 moves tablet landscape to the desktop composition too; that is the
    // project's breakpoint and it is followed rather than second-guessed here.
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= AgoraTokens.webBreakpoint;
        return _scaffold(
          context,
          ref,
          theme: theme,
          l10n: l10n,
          store: store,
          isFavorited: isFavorited,
          isPending: isPending,
          // 4g: the body's "Store name › Reviews" header titles the page, so
          // the bar keeps only its back and favourite controls.
          title: isDesktop ? null : Text(l10n.reviews),
          body: isDesktop
              ? StoreReviewsDesktop(
                  storeId: storeId,
                  storeName: store?.businessName,
                  canWrite: canWrite,
                  onWrite: () => _openWriteSheet(context, ref),
                )
              : _mobileBody(context, ref, store, canWrite, dockHeight,
                  bottomInset),
        );
      },
    );
  }

  Widget _scaffold(
    BuildContext context,
    WidgetRef ref, {
    required ThemeData theme,
    required AppLocalizations l10n,
    required StoreModel? store,
    required bool isFavorited,
    required bool isPending,
    required Widget? title,
    required Widget body,
  }) {
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AdaptiveAppBar(
        title: title,
        centerTitle: true,
        automaticallyImplyLeading: true,
        actions: <Widget>[
          FavoriteHeartButton(
            isFavorited: isFavorited,
            isBusy: isPending,
            tooltip: l10n.favoriteStore,
            onPressed: () async {
              final result =
                  await ref.read(unifiedFavoritesProvider.notifier).toggleStore(
                        storeId: storeId,
                        // The store's real name where we have it, so the
                        // confirmation says which store was favourited.
                        storeName: store?.businessName ?? '',
                      );
              if (context.mounted) {
                showFavoriteFeedback(
                  context,
                  message: result.message,
                  isError: !result.success,
                );
              }
            },
          ),
        ],
      ),
      body: body,
    );
  }

  /// Spec 2c, unchanged: the 424 frame with the CTA docked over its list.
  Widget _mobileBody(
    BuildContext context,
    WidgetRef ref,
    StoreModel? store,
    bool canWrite,
    double dockHeight,
    double bottomInset,
  ) {
    return Center(
        child: SizedBox(
          width: AgoraTokens.mobileFrame.width,
          child: Stack(
            children: <Widget>[
              ReviewsListPage(
                storeId: storeId,
                storeName: store?.businessName,
                bottomPadding: dockHeight,
              ),
              if (canWrite)
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  bottom: 0,
                  child: _WriteReviewDock(
                    bottomInset: bottomInset,
                    onTap: () => _openWriteSheet(context, ref),
                  ),
                ),
            ],
          ),
        ),
    );
  }

  /// False only for the owner of this store — the one person the
  /// `reviews_reject_self` trigger will refuse.
  ///
  /// `stores.owner_id` is TEXT and may hold a legacy Firebase UID while the
  /// signed-in id is a Supabase UUID, so this comparison can legitimately miss
  /// on older stores. That is the safe direction to fail: the shopper sees the
  /// button, the sheet surfaces the trigger's refusal, and nobody is silently
  /// locked out of reviewing a store they do not own.
  bool _canWriteReview(WidgetRef ref, StoreModel? store) {
    final userId = ref.watch(currentUserIdProvider)?.trim();
    if (userId == null || userId.isEmpty || store == null) return true;
    final ownerId = store.ownerId.trim();
    return ownerId.isEmpty || ownerId != userId;
  }

  void _openWriteSheet(BuildContext context, WidgetRef ref) {
    // Presentation belongs to the sheet, not to its call sites. Screen 2d
    // added `WriteReviewSheet.show` for exactly this: it carries the spec's
    // 120 top inset, r24 corner and 44×4 handle, and a call site that rolls
    // its own `showModalBottomSheet` silently loses all three. This branch
    // was cut before 2d merged, so it had the older shape.
    WriteReviewSheet.show(context, storeId: storeId);
  }
}

/// The docked CTA and the fade it sits on.
///
/// The scrim is a gradient to the page surface rather than a solid bar: the
/// spec asks for a fade so the list reads as continuing under the action, and
/// an opaque bar would say the page ends here.
class _WriteReviewDock extends ConsumerWidget {
  final double bottomInset;
  final VoidCallback onTap;

  const _WriteReviewDock({required this.bottomInset, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final surface = theme.colorScheme.surface;

    // No `IgnorePointer` and no `GestureDetector` around the scrim: a
    // `DecoratedBox` does not absorb hits, so taps that miss the button fall
    // through to the review underneath, which is what a fade should do.
    return Container(
      padding: EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s14,
        AgoraTokens.mobilePageInset,
        AgoraTokens.s14 + bottomInset,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            surface.withOpacity(0),
            surface.withOpacity(_fadeOpacity),
            surface,
          ],
          stops: const <double>[0, 0.4, 1],
        ),
      ),
      child: Semantics(
        button: true,
        label: l10n.writeReview,
        child: Material(
          color: AgoraTokens.accent,
          borderRadius: BorderRadius.circular(AgoraTokens.r13),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Container(
              height: AgoraTokens.dockedActionHeight,
              alignment: Alignment.center,
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AgoraTokens.s14,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.rate_review_outlined,
                    size: AgoraTokens.icon17,
                    // Navy on accent, never white: white on #4FB8F0
                    // measures 2.22:1.
                    color: AgoraTokens.onAccent,
                  ),
                  const SizedBox(width: AgoraTokens.s10),
                  Flexible(
                    // The box height is fixed and the label is what gives
                    // way, so Arabic at a raised text scale cannot burst a
                    // bar the page is laid out around.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        l10n.writeReview,
                        maxLines: 1,
                        style: ref
                            .localizedStyle(AgoraTokens.title15)
                            .copyWith(color: AgoraTokens.onAccent),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
