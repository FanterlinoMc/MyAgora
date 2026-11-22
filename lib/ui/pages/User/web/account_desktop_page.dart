// DIRECTION CONTRACT — Account, desktop (spec 4f)
//
// THESIS: "An account shell — orders, favourites, cart, reviews, chats — with
//   the order card spreading its timeline beside the items instead of
//   stacking under them." On a phone the account is a page of doors (2g) and
//   orders a page behind one of them (2f); on desktop there is room to keep
//   the doors open in a rail and put the thing people come back for — where
//   is my order — beside it.
// HOW THE RAIL AND THE ORDERS VIEW RELATE: one composition, two entrances.
//   `YouPage` (the web shell's "Agora Hub" tab, and 2g on a wide phone) and
//   `UserOrders` (`/UserOrders`, 2f) both render this page above
//   `AgoraTokens.webBreakpoint`, with Orders selected. Orders is the only
//   view the rail hosts in place; every other row opens the page that already
//   exists for it (`/FavoritePage`, `/CartPage`, `/ChatList`, `/Settings`,
//   `/Dashboard`), exactly as 2g's tiles and rows do, so nothing is rebuilt
//   twice. Reached as `/UserOrders` there is no shell above the page, so the
//   masthead carries 2f's back button; reached as a tab it does not. Below
//   900 both entrances keep their mobile composition, untouched.
// OWN-WORLD: themed throughout — the account is the account's page inside the
//   app's chrome (2g), not signage (3c's navy rail). The spec's top bar is
//   shell chrome and is not built here.
// HONESTY: every figure is 2f's or 2g's, sourced the same way; the
//   substitutions — no "Your reviews" row, no "Track order", goods-only
//   totals, the real status on a track that rarely moves — are written into
//   `account_desktop_rail.dart` and `account_desktop_orders.dart` where they
//   are made.
//
// WIDTHS THIS WAS BUILT AGAINST
//   Content = viewport − 256 rail − 1 rule. Inner = content − 2×32, capped at
//   1120 (the spec canvas's own figure: 1440 − 256 − 64). An expanded card's
//   body = inner − 2 border − 2×20 pad = inner − 42. The timeline goes beside
//   the items when the body holds 300 items + 28 + 380 = 708, i.e. inner ≥
//   750, a viewport of 1071 and up. The compact row keeps one line at an
//   inner row width of 720 (card inner − 42 ≥ 720 → viewport ≥ 1083).
//   1440 (the canvas): inner 1119 → body 1077 → items 669 beside the 380
//        block; compact rows on one line, name ≥ 400.
//   1272: inner 951 → body 909 → items 501 beside 380; compact one line.
//   1024: inner 703 → body 661 < 708, so the timeline STACKS under the items
//        at 661 wide (stages 209 each); compact rows put their two buttons on
//        a second line (661 < 720).
//   900 (where this composition first engages): inner 579 → body 537, stacked;
//        stages 168 each; header facts wrap to a second run where needed —
//        in Arabic at 1.3× the third fact drops under the first.
//   899: the mobile 2g / 2f compositions, untouched, clamped to 424.
//   1920: inner 1599 → capped at 1120, centred.
//   Rail: 256 − 2×16 = 224 inside; profile text 111; rows ellipsise their
//   label before their count; the column scrolls rather than overflowing on a
//   short window or at a raised text scale.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../Widgets/design_tokens.dart';
import '../../../../helpers/localization_helper.dart';
import '../../../../helpers/streams_providers.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../providers/onboarding_providers.dart';
import '../orders_data.dart';
import 'account_desktop_data.dart';
import 'account_desktop_orders.dart';
import 'account_desktop_rail.dart';

/// The widest the orders column grows: the spec canvas's own content width,
/// 1440 − 256 rail − 2 × 32 inset. Past it an order card is mostly air.
const double _contentMax = 1120;

/// The Active · Completed tray. Fixed rather than fluid: two segments of 149
/// hold "Completed 12" in either language at 1.3×, and a tray that grows with
/// the window reads as a progress bar.
const double _tabsWidth = 304;

class AccountDesktopPage extends ConsumerStatefulWidget {
  /// True when this page is its own route (`/UserOrders`) rather than a tab
  /// inside the web shell — the case with nothing above it to go back to.
  final bool showBack;

  const AccountDesktopPage({super.key, this.showBack = false});

  @override
  ConsumerState<AccountDesktopPage> createState() => _AccountDesktopPageState();
}

class _AccountDesktopPageState extends ConsumerState<AccountDesktopPage> {
  OrdersTab _tab = OrdersTab.active;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isStoreOwner = ref.watch(onboardingStateProvider) ==
        AppOnboardingStep.completedStoreOwner;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AccountDesktopRail(isStoreOwner: isStoreOwner),
            VerticalDivider(
              width: AgoraTokens.hairlineWidth,
              thickness: AgoraTokens.hairlineWidth,
              color: theme.colorScheme.outlineVariant,
            ),
            Expanded(
              child: _OrdersPane(
                showBack: widget.showBack,
                tab: _tab,
                onTabChanged: (tab) => setState(() => _tab = tab),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrdersPane extends ConsumerWidget {
  final bool showBack;
  final OrdersTab tab;
  final ValueChanged<OrdersTab> onTabChanged;

  const _OrdersPane({
    required this.showBack,
    required this.tab,
    required this.onTabChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final ordersState = ref.watch(getUserOrders);

    return LayoutBuilder(
      builder: (context, constraints) {
        // Written out rather than `clamp`, which returns `num`.
        final double available =
            constraints.maxWidth - AgoraTokens.webContentInset * 2;
        final double inner = available <= 0
            ? 0
            : (available > _contentMax ? _contentMax : available);
        // The same side padding for the masthead and the list, so the list
        // scrolls under a header whose edges it shares, and the scrollbar sits
        // at the pane's edge rather than the column's.
        final double side = (constraints.maxWidth - inner) / 2;

        final split = ordersState.valueOrNull == null
            ? null
            : AccountOrdersSplit.of(
                ordersState.valueOrNull!.docs.map((doc) => doc.data()),
              );

        final Widget body;
        if (split != null) {
          body = _OrdersList(split: split, tab: tab, side: side);
        } else if (ordersState.hasError) {
          body = _PaneMessage(
            title: l10n.unableToLoadOrders,
            body: ordersState.error.toString(),
            actionLabel: l10n.tryAgain,
            onAction: () => ref.invalidate(getUserOrders),
          );
        } else {
          body = const Center(
            child: SizedBox.square(
              dimension: AgoraTokens.icon24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                side,
                AgoraTokens.s26,
                side,
                AgoraTokens.s18,
              ),
              child: _Masthead(
                showBack: showBack,
                // No tray to divide nothing in two — 2f's rule.
                tabs: split == null || split.isEmpty
                    ? null
                    : _OrdersTabs(
                        selected: tab,
                        activeCount: split.active.length,
                        completedCount: split.completed.length,
                        onChanged: onTabChanged,
                      ),
              ),
            ),
            Expanded(child: body),
          ],
        );
      },
    );
  }
}

/// "My orders", and the Active · Completed tray at the trailing edge — or
/// under the title when the column is too narrow for both.
class _Masthead extends ConsumerWidget {
  final bool showBack;
  final Widget? tabs;

  const _Masthead({required this.showBack, required this.tabs});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    final titleStyle = AgoraTokens.isArabic(context)
        ? AgoraTokens.arabic(AgoraTokens.displayMobile30)
        : AgoraTokens.displayMobile30.copyWith(letterSpacing: -0.5);

    final title = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (showBack) ...<Widget>[
          const _BackButton(),
          const SizedBox(width: AgoraTokens.s14),
        ],
        Flexible(
          child: Text(
            l10n.myOrders,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: titleStyle.copyWith(color: theme.colorScheme.onSurface),
          ),
        ),
      ],
    );

    final tray = tabs;
    if (tray == null)
      return Align(alignment: AlignmentDirectional.centerStart, child: title);

    // A Wrap, as on 3c's masthead: at the narrow end the tray drops under the
    // title instead of crushing it, and neither side can overflow.
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AgoraTokens.s26,
      runSpacing: AgoraTokens.s14,
      children: <Widget>[
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: title,
        ),
        SizedBox(width: _tabsWidth, child: tray),
      ],
    );
  }
}

/// 2f's back button, for the page reached as its own route.
class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    // A back chevron carries reading direction, so it mirrors: the glyph
    // declares `matchTextDirection`, and `Icon` flips it in RTL itself.
    const icon = Icons.chevron_left_rounded;

    return Semantics(
      button: true,
      label: l10n.back,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            // Pop only when there is something beneath: on web this route is
            // reachable by URL, where popping would leave a blank entry.
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          },
          borderRadius: BorderRadius.circular(AgoraTokens.r10),
          child: Container(
            width: AgoraTokens.iconButton34,
            height: AgoraTokens.iconButton34,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AgoraTokens.r10),
              border: Border.all(
                color: theme.colorScheme.outline,
                width: AgoraTokens.hairlineWidth,
              ),
            ),
            child: Icon(
              icon,
              size: AgoraTokens.icon19,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// The list for the selected tab — expanded cards for orders in flight,
/// compact rows for finished ones — or 2f's empty states.
class _OrdersList extends ConsumerWidget {
  final AccountOrdersSplit split;
  final OrdersTab tab;
  final double side;

  const _OrdersList({
    required this.split,
    required this.tab,
    required this.side,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    if (split.isEmpty) {
      return _PaneMessage(
        title: l10n.noOrdersYet,
        body: l10n.customerOrderHistoryHint,
      );
    }

    final orders = split.forTab(tab);
    if (orders.isEmpty) {
      // A shopper with nine finished orders and none in flight must not be
      // told they have never ordered.
      return _PaneMessage(
        title: tab == OrdersTab.active
            ? l10n.ordersActiveEmptyTitle
            : l10n.ordersCompletedEmptyTitle,
        body: tab == OrdersTab.active
            ? l10n.ordersActiveEmptyBody
            : l10n.ordersCompletedEmptyBody,
      );
    }

    return ListView.separated(
      padding: EdgeInsetsDirectional.fromSTEB(side, 0, side, AgoraTokens.s26),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: AgoraTokens.s14),
      itemBuilder: (context, index) => tab == OrdersTab.active
          ? AccountOrderCard(entry: orders[index])
          : AccountCompactOrderRow(entry: orders[index]),
    );
  }
}

/// "Active 2 · Completed 9" — 2f's segmented control, restated because 2f
/// keeps it private: 34-tall segments in a 3px tray, r8 in r11, the selected
/// segment accent with navy content.
class _OrdersTabs extends ConsumerWidget {
  final OrdersTab selected;
  final int activeCount;
  final int completedCount;
  final ValueChanged<OrdersTab> onChanged;

  const _OrdersTabs({
    required this.selected,
    required this.activeCount,
    required this.completedCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final language = ref.currentLanguage;

    // Redesign: the prototype's `.ma-segmented` — a `surface` tray with a
    // control edge (`outline`), the selected segment `primary-tint`.
    return Container(
      padding: const EdgeInsets.all(AgoraTokens.segmentedTrayPad),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        border: Border.all(
          color: theme.colorScheme.outline,
          width: AgoraTokens.hairlineWidth,
        ),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _TabButton(
              label: l10n.ordersTabActive,
              count: orderLocaleInt(language, activeCount),
              isSelected: selected == OrdersTab.active,
              onTap: () => onChanged(OrdersTab.active),
            ),
          ),
          Expanded(
            child: _TabButton(
              label: l10n.ordersTabCompleted,
              count: orderLocaleInt(language, completedCount),
              isSelected: selected == OrdersTab.completed,
              onTap: () => onChanged(OrdersTab.completed),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends ConsumerWidget {
  final String label;
  final String count;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabButton({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final foreground = isSelected
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onSurfaceVariant;
    final style = ref.localizedStyle(AgoraTokens.label13).copyWith(
          color: foreground,
        );

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$label $count',
      excludeSemantics: true,
      child: Material(
        color:
            isSelected ? theme.colorScheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r8),
          child: SizedBox(
            height: AgoraTokens.segmentedButtonHeight,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: style,
                  ),
                ),
                const SizedBox(width: 6),
                Text(count, maxLines: 1, style: style),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// An empty state or a failure — 2f's one shape for both.
class _PaneMessage extends ConsumerWidget {
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _PaneMessage({
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final label = actionLabel;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AgoraTokens.s22),
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(maxWidth: AgoraTokens.webReadingColumnMax),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.receipt_long_outlined,
                size: AgoraTokens.icon24,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: AgoraTokens.s18),
              Text(
                title,
                textAlign: TextAlign.center,
                style: ref
                    .localizedStyle(AgoraTokens.title17)
                    .copyWith(color: theme.colorScheme.onSurface),
              ),
              const SizedBox(height: AgoraTokens.s10),
              Text(
                body,
                textAlign: TextAlign.center,
                style: ref
                    .localizedStyle(AgoraTokens.body135)
                    .copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              if (label != null && onAction != null) ...<Widget>[
                const SizedBox(height: AgoraTokens.s18),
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
    );
  }
}
