// The shopper's order page — the redesign's order-details view
// (`docs/design/redesign/screens/orders.html`, `detailView`), reached as
// `/UserOrders/:orderId` (route name `ShopperOrder`) from 2f's and 4f's
// Details, from 2f's `?orderId=` focus, or cold from a link.
//
// It replaces the receipt sheet those screens used to open. The body is
// `OrderDetailsContent` in `orders_sections.dart`, the sheet's own rows moved
// there unchanged plus the store row, so 2f, 4f and this page share one
// definition of what an order may say. This file holds only the frame: the
// header with its way back, the phone and desktop compositions, and the
// loading, failure and not-found states.
//
// SOURCE: the shopper's own order stream (`getUserOrders`, filtered by the
// signed-in user's id), with the order picked by id — not
// `OrderRepository.getOrderById`, which filters by id alone, so a store owner
// opening a link to an order placed at their store would be shown the
// shopper's view, cancel button included. The stream is also what keeps this
// page live: a status the store moves, or this shopper's cancel, redraws it.
// From the list the stream is already cached, so the page draws at once; a
// cold link opens it fresh. An id that stream does not hold (another
// account's order, a removed one, or no one signed in) is "not found", said
// plainly, with the way to the order list.
//
// HONESTY: status, not tracking (M-16). The page draws the ladder's own
// steps and no courier, position or estimate.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';
import 'orders_data.dart';
import 'orders_sections.dart';

/// The widest the desktop page's card grows: the receipt is a column of
/// label/value rows, and past this the two ends of a row drift too far apart
/// to read as one line.
const double _desktopMaxWidth = 760;

/// One order, by id. Phone below [AgoraTokens.webBreakpoint], desktop above.
class ShopperOrderPage extends ConsumerWidget {
  /// `orders.id`, as the route carries it.
  final String orderId;

  const ShopperOrderPage({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watched here, in `build`, and only *chosen* between inside the layout
    // callback: a `ref.watch` made during layout runs after this element's
    // subscriptions were settled.
    final ordersState = ref.watch(getUserOrders);
    final String id = orderId.trim();

    final AsyncValue<ShopperOrder?> order = ordersState.whenData((snapshot) {
      if (id.isEmpty) return null;
      for (final doc in snapshot.docs) {
        final row = doc.data();
        if ((row['id']?.toString().trim() ?? '') == id) {
          return ShopperOrder.fromRow(row);
        }
      }
      return null;
    });

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool desktop = constraints.maxWidth >= AgoraTokens.webBreakpoint;
        return desktop
            ? _DesktopComposition(order: order)
            : _PhoneComposition(order: order);
      },
    );
  }
}

/// Back to wherever the shopper came from; on a cold link, with nothing to
/// pop, to the order list rather than out of the account.
void _goBack(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/UserOrders');
  }
}

// ── Phone ───────────────────────────────────────────────────────────────────

class _PhoneComposition extends ConsumerWidget {
  final AsyncValue<ShopperOrder?> order;

  const _PhoneComposition({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        bottom: false,
        child: Center(
          // 2f's frame: min(424, viewport).
          child: SizedBox(
            width: AgoraTokens.mobileFrame.width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    AgoraTokens.mobilePageInset,
                    AgoraTokens.s10,
                    AgoraTokens.mobilePageInset,
                    0,
                  ),
                  child: _Header(desktop: false),
                ),
                Expanded(
                  child: _OrderState(
                    order: order,
                    found: (found) => ListView(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        AgoraTokens.mobilePageInset,
                        AgoraTokens.s16,
                        AgoraTokens.mobilePageInset,
                        AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
                      ),
                      children: <Widget>[
                        _ReceiptCard(
                          padding: AgoraTokens.s16,
                          child: OrderDetailsContent(order: found),
                        ),
                      ],
                    ),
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

// ── Desktop ─────────────────────────────────────────────────────────────────

class _DesktopComposition extends ConsumerWidget {
  final AsyncValue<ShopperOrder?> order;

  const _DesktopComposition({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Align(
          alignment: AlignmentDirectional.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _desktopMaxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // The back control lives inside the composed body, above
                // every state, as the cart's and checkout's desktop headings
                // do.
                const Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    AgoraTokens.webContentInset,
                    AgoraTokens.webContentInset,
                    AgoraTokens.webContentInset,
                    0,
                  ),
                  child: _Header(desktop: true),
                ),
                Expanded(
                  child: _OrderState(
                    order: order,
                    found: (found) => ListView(
                      padding: const EdgeInsetsDirectional.all(
                        AgoraTokens.webContentInset,
                      ),
                      children: <Widget>[
                        _ReceiptCard(
                          padding: AgoraTokens.s22,
                          child: OrderDetailsContent(
                            order: found,
                            stepsDirection: Axis.horizontal,
                          ),
                        ),
                      ],
                    ),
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

// ── Shared frame ────────────────────────────────────────────────────────────

/// The back control and the page title, 2f's header shape.
class _Header extends ConsumerWidget {
  final bool desktop;

  const _Header({required this.desktop});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Row(
      children: <Widget>[
        Semantics(
          button: true,
          label: l10n.back,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _goBack(context),
              borderRadius: BorderRadius.circular(AgoraTokens.r10),
              child: Container(
                width: AgoraTokens.iconButton34,
                height: AgoraTokens.iconButton34,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AgoraTokens.r10),
                  border: Border.all(
                    color: AgoraTokens.hairlineOn(context),
                    width: AgoraTokens.hairlineWidth,
                  ),
                ),
                // Declares `matchTextDirection`, so it mirrors in RTL itself.
                child: Icon(
                  Icons.chevron_left_rounded,
                  size: AgoraTokens.icon19,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AgoraTokens.s14),
        Expanded(
          child: Text(
            l10n.ordersDetailsTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(
                  desktop
                      ? AgoraTokens.displayWeb28
                      : AgoraTokens.displayMobile22,
                )
                .copyWith(color: theme.colorScheme.onSurface),
          ),
        ),
      ],
    );
  }
}

/// A flat white card on the paper page (the redesign's `.ma-card`): the
/// `--surface` role, a 1px `--line` border, r16, no shadow.
class _ReceiptCard extends StatelessWidget {
  final double padding;
  final Widget child;

  const _ReceiptCard({required this.padding, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsetsDirectional.all(padding),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(
          color: AgoraTokens.hairlineOn(context),
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: child,
    );
  }
}

/// Loading, failure, not found — or the order, through [found].
class _OrderState extends ConsumerWidget {
  final AsyncValue<ShopperOrder?> order;
  final Widget Function(ShopperOrder order) found;

  const _OrderState({required this.order, required this.found});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    return order.when(
      loading: () => const Center(
        child: SizedBox(
          width: AgoraTokens.icon24,
          height: AgoraTokens.icon24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      error: (_, __) => _Message(
        title: l10n.unableToLoadOrders,
        actionLabel: l10n.tryAgain,
        onAction: () => ref.invalidate(getUserOrders),
      ),
      data: (value) => value == null
          ? _Message(
              title: l10n.orderPageNotFoundTitle,
              body: l10n.orderPageNotFoundBody,
              actionLabel: l10n.myOrders,
              onAction: () => context.go('/UserOrders'),
            )
          : found(value),
    );
  }
}

/// 2f's empty-state shape: a mint disc, a title, a sentence, one button.
class _Message extends ConsumerWidget {
  final String title;
  final String? body;
  final String actionLabel;
  final VoidCallback onAction;

  const _Message({
    required this.title,
    this.body,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final String? sentence = body;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AgoraTokens.s22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.colorScheme.secondaryContainer,
              ),
              child: Icon(
                Icons.receipt_long_outlined,
                size: 32,
                color: theme.colorScheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(height: AgoraTokens.s18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.title17)
                  .copyWith(color: theme.colorScheme.onSurface),
            ),
            if (sentence != null) ...<Widget>[
              const SizedBox(height: AgoraTokens.s10),
              Text(
                sentence,
                textAlign: TextAlign.center,
                style: ref
                    .localizedStyle(AgoraTokens.body135)
                    .copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: AgoraTokens.s18),
            // The one filled primary on this state of the page.
            SizedBox(
              height: AgoraTokens.primaryButtonMin,
              child: ElevatedButton(
                onPressed: onAction,
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AgoraTokens.r14),
                  ),
                ),
                child: Text(
                  actionLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref.localizedStyle(AgoraTokens.title15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
