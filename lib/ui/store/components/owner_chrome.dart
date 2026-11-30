// OWNER CHROME — one owner navigation on every owner screen (CTO, 2026-11-30:
// "the app should be usable from any screen"; merchant audit item 1).
//
// While a store owner is in "My business" (`ownerModeProvider` true and
// onboarding `completedStoreOwner`), both shells draw the owner's five:
// Page · What you offer · Orders · Posts & chat · Insights. Only Page is a
// shell tab; the other four are routes of their own. Before this file those
// routes were pushed full-screen, so the owner bar vanished on a phone and
// desktop mixed three navigation models (the shell's side nav, merchant's
// `DashboardDesktopNav`, a bare back arrow).
//
// [OwnerChrome] is applied by `router.dart` to every owner route. In owner
// mode it draws the SAME owner navigation the shell draws, with the route's
// destination selected:
//   · below `AgoraTokens.webBreakpoint`: the shell's strip + owner bar
//     (`OwnerBottomBar`, navigation_bar.dart) under the page, as `NaviBar`
//     lays it out;
//   · from it up: the shell's side nav and top strip (`OwnerSideNavLayout`,
//     tab.dart), the page told its real width, as `MyTab` lays it out.
// Outside owner mode, for a shopper, or on a cold deep link (owner mode is
// session-only and starts false) it returns the page untouched.
//
// Moving between destinations keeps the shell underneath, so its kept tabs
// (IndexedStack + visited set) survive and the stack never grows past
// shell + one destination + its details: [openOwnerDestination].

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../Widgets/navigation_bar.dart' show OwnerBottomBar;
import '../../../Widgets/tab.dart' show OwnerSideNavLayout;
import '../../../providers/onboarding_providers.dart';
import '../../../providers/owner_mode_provider.dart';
import 'dashboard_data.dart';

/// The owner's five, in the prototype's OWNER_NAV order. The shells draw
/// their items in this order, so `index` is the item's position.
enum OwnerDestination { page, offer, orders, posts, insights }

/// Where each destination lives. Page is the shell's own storefront tab.
String ownerDestinationRoute(OwnerDestination destination) {
  switch (destination) {
    case OwnerDestination.page:
      return '/';
    case OwnerDestination.offer:
      return '/EditProduct';
    case OwnerDestination.orders:
      return '/OrderPage';
    case OwnerDestination.posts:
      return '/OwnerPosts';
    case OwnerDestination.insights:
      return '/Dashboard';
  }
}

/// True while the owner navigation is drawn: a completed store owner who
/// switched into "My business". The same test both shells make.
final ownerNavActiveProvider = Provider<bool>((ref) {
  final bool isStoreOwner = ref.watch(onboardingStateProvider) ==
      AppOnboardingStep.completedStoreOwner;
  return isStoreOwner && ref.watch(ownerModeProvider);
});

/// Orders still open at the owner's store, for the owner nav's Orders item
/// (audit item 8). Null until the store and its order stream have answered,
/// so no badge is drawn from a count nobody made. The same derivation the
/// dashboard's grid and rail use.
final ownerOpenOrdersProvider = Provider.autoDispose<int?>((ref) {
  final store = ref.watch(dashboardStoreProvider).valueOrNull;
  final String id = store?.id ?? '';
  if (id.isEmpty) return null;
  final rows = ref.watch(dashboardOrdersProvider(id)).valueOrNull;
  return rows == null ? null : dashboardOpenOrders(rows);
});

/// Opens an owner destination without growing the stack.
///
/// * Already there: nothing.
/// * The destination is beneath (Orders tapped on `/OrderDetail`): pop to it.
/// * The shell is beneath: pop to the shell, then push the destination (Page
///   is the shell itself, so it stops there). The shell stays mounted, with
///   its kept tabs.
/// * No shell beneath (a cold link): `go`, which replaces the stack.
///
/// The router is captured first: the context belongs to a route the pops may
/// dispose. go_router updates `currentConfiguration` synchronously on a pop
/// (no route here has `onExit`), and `push` takes it as its base.
void openOwnerDestination(BuildContext context, OwnerDestination destination) {
  final GoRouter router = GoRouter.of(context);
  final String target = ownerDestinationRoute(destination);
  final matches = router.routerDelegate.currentConfiguration.matches;
  if (matches.isEmpty) {
    router.go(target);
    return;
  }
  if (matches.last.matchedLocation == target) return;

  final int beneath =
      matches.lastIndexWhere((match) => match.matchedLocation == target);
  if (beneath >= 0) {
    _popTo(router, beneath);
    return;
  }
  if (matches.first.matchedLocation != '/') {
    router.go(target);
    return;
  }
  _popTo(router, 0);
  if (destination != OwnerDestination.page) router.push(target);
}

/// Leaves "My business" from anywhere: clears [ownerModeProvider], then lands
/// on the shell (popping to it when it is beneath, `go('/')` on a cold link).
/// In the shell itself only the flag changes, so the tab that was open before
/// comes back, as it always did.
void leaveOwnerMode(BuildContext context, WidgetRef ref) {
  final GoRouter router = GoRouter.of(context);
  ref.read(ownerModeProvider.notifier).state = false;
  final matches = router.routerDelegate.currentConfiguration.matches;
  if (matches.isNotEmpty && matches.first.matchedLocation == '/') {
    _popTo(router, 0);
  } else {
    router.go('/');
  }
}

/// Pops until the match at [index] is on top. Bounded by the stack's length,
/// so a route that refuses to pop cannot loop.
void _popTo(GoRouter router, int index) {
  var guard = router.routerDelegate.currentConfiguration.matches.length;
  while (guard-- > 0 &&
      router.routerDelegate.currentConfiguration.matches.length > index + 1 &&
      router.canPop()) {
    router.pop();
  }
}

/// Marks a page as drawn inside [OwnerChrome], so the page can drop what the
/// chrome now carries (merchant's own desktop rail, a destination's back
/// arrow, the 2h header's exit and the grid tiles the bar repeats).
class OwnerChromeScope extends InheritedWidget {
  const OwnerChromeScope({
    super.key,
    required this.current,
    required super.child,
  });

  /// The destination selected in the chrome around this page.
  final OwnerDestination current;

  /// True when this page is inside the owner navigation.
  static bool isActive(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OwnerChromeScope>() != null;

  @override
  bool updateShouldNotify(OwnerChromeScope oldWidget) =>
      current != oldWidget.current;
}

/// The owner navigation around an owner route; see the file header.
class OwnerChrome extends ConsumerWidget {
  const OwnerChrome({super.key, required this.current, required this.child});

  /// The destination this route belongs to (a detail screen names its
  /// parent: `/OrderDetail` is Orders).
  final OwnerDestination current;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(ownerNavActiveProvider)) return child;

    final Widget page = OwnerChromeScope(current: current, child: child);

    // The width the router's `/` builder uses to pick a shell, so the chrome
    // and the shell it stands in for always agree.
    if (AgoraTokens.isWeb(context)) {
      return OwnerSideNavLayout(current: current, child: page);
    }
    // NaviBar's arrangement: the page is a Scaffold inside the body, the strip
    // and bar below it. The outer Scaffold removes the bottom padding from
    // the body, so the page does not pad twice for the home indicator.
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: page,
      bottomNavigationBar: OwnerBottomBar(current: current),
    );
  }
}
