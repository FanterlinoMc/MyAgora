import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myagoraz/ui/pages/shopping_feed.dart';

import '../helpers/localization_helper.dart';
import '../providers/notification_provider.dart';
import '../providers/onboarding_providers.dart';
import '../providers/owner_mode_provider.dart';
import '../ui/pages/User/owner_storefront_page.dart';
import '../ui/pages/explore/discover_page.dart';
import '../ui/pages/explore/home_page.dart';
import '../ui/pages/near_me_page.dart';
import '../ui/store/components/owner_chrome.dart';
import 'design_tokens.dart';

/// App shell for the 2026-09 redesign.
///
/// The spec (`docs/design/SCREEN_SPECS.txt`, screen 2a) shows a four-tab bar:
/// **Ranked · Feed · Near me · You**, replacing the previous five
/// (Me/Hub · Search · Shopping · Near Me · More).
///
/// Two consequences worth stating, because they are product changes rather
/// than restyling:
///
/// * **Ranked is now a primary destination.** The live ranking previously sat
///   behind the "More" tab, which meant the product's signature surface took
///   two taps to reach. It opens the app now.
/// * **Search is no longer a tab.** It remains reachable as a route
///   (`/SearchScreen`) from the surfaces that need it, per screen 1c, which
///   presents search as a destination you arrive at with a query rather than
///   a place you browse.
///
/// **Owner mode** (MyAgora redesign, 2026-11-22): while a store owner has
/// [ownerModeProvider] on, the bar is the owner's five (Page · What you offer
/// · Orders · Posts & chat · Insights) under a "My business / Back to
/// browsing" strip. Page is the fifth tab's storefront; the rest are the
/// routes `/EditProduct`, `/OrderPage`, `/OwnerPosts` and `/Dashboard`, which
/// draw this same bar around themselves through `OwnerChrome`
/// (`lib/ui/store/components/owner_chrome.dart`, 2026-11-30), so the owner
/// navigation never disappears.
class NaviBar extends ConsumerStatefulWidget {
  const NaviBar({super.key, this.initialTab});

  /// The tab to open on, from `/?tab=`: `ranked`, `feed`, `near-me` or
  /// `you`. Anything else, or null, opens on Discover. Used by the retired `/Profile` link to
  /// land an owner on their Business tab (CTO, 2026-09-17).
  final String? initialTab;

  @override
  ConsumerState<NaviBar> createState() => _NaviBarState();
}

class _NaviBarState extends ConsumerState<NaviBar> {
  /// Opens on Discover unless [NaviBar.initialTab] names another tab.
  late int _selectedPage = _indexFor(widget.initialTab);

  /// Tabs that have been opened at least once — the web shell's pattern
  /// (`tab.dart`), for the same reasons, which here were measured as a slow
  /// phone.
  ///
  /// This used to be a `PageView` driven by `animateToPage`. That cost twice:
  ///
  /// * **A tab tap swept through every tab in between.** Ranked → You scrolled
  ///   past Feed and Near me, building the video feed and the map with its
  ///   location request for 300ms, only to throw them away.
  /// * **Leaving a tab disposed it.** None of these pages keeps itself alive
  ///   (only Near me did), so its `autoDispose` providers went with it, and
  ///   coming back to Ranked re-opened the ranking stream and re-fetched up to
  ///   24 stores' details and reviews — seconds on a phone connection, on every
  ///   return.
  ///
  /// [IndexedStack] keeps every visited tab mounted and switches instantly;
  /// a tab is a placeholder until first opened, so the shell still starts no
  /// work for tabs nobody visits. Offstage feed videos pause through their
  /// visibility detectors, exactly as in the web shell. What is given up is
  /// swiping sideways between tabs, which the spec's bar never drew.
  late final Set<int> _visited = <int>{_selectedPage};

  /// MyAgora redesign (2026-11-22): five tabs, Discover · Ranked · Feed ·
  /// Near me · You. Discover is the front door (BRIEF Part 1b/1c.4); its
  /// links that lead to another tab switch tabs here instead of pushing a
  /// second copy of that page.
  late final List<Widget> _pages = <Widget>[
    HomePage(onOpenTab: _openTab),
    const DiscoverPage(), // Ranked
    const ShoppingFeed(), // Feed
    const NearMePage(), // Near me
    // You — screen 2g. Was `More()`, which returned `DiscoverPage()` and so
    // made this tab a duplicate of Ranked under the four-tab shell; then
    // WebProfile as a stopgap. more.dart is now an alias to YouPage, so the
    // legacy /More route stops being a second Ranked too.
    //
    // Since the storefront became the owner's main profile it is
    // `OwnerStorefrontPage`, which is 2g for a shopper — unchanged, it renders
    // `YouPage` itself — and the owner's own storefront (2b/4b) for a store
    // owner, under a header carrying the dashboard, editing, and the account
    // page this tab used to be. See that file's contract.
    const OwnerStorefrontPage(), // You / Business
  ];

  /// The You / Business tab, which is also the owner's Page in owner mode.
  static const int _accountIndex = 4;

  void _openTab(String tabId) => _onItemSelected(_indexFor(tabId));

  void _onItemSelected(int index) {
    if (index == _selectedPage) return;
    setState(() {
      _selectedPage = index;
      _visited.add(index);
    });
  }

  static int _indexFor(String? tab) {
    switch (tab) {
      case 'ranked':
        return 1;
      case 'feed':
        return 2;
      case 'near-me':
      case 'nearMe':
        return 3;
      case 'you':
      case 'account':
        return 4;
      default:
        return 0;
    }
  }

  @override
  void didUpdateWidget(NaviBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The shell is kept alive across `/` and `/?tab=you`; follow a new link.
    if (widget.initialTab != null && widget.initialTab != oldWidget.initialTab) {
      _onItemSelected(_indexFor(widget.initialTab));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Owner mode ("My business"): only for a store owner who switched into
    // it. The owner's Page is the storefront this shell already holds as its
    // fifth tab, so owner mode shows that tab and swaps the bar; the other
    // four owner destinations are pushed routes. Leaving owner mode returns
    // to whichever tab was open before.
    final bool isStoreOwner = ref.watch(onboardingStateProvider) ==
        AppOnboardingStep.completedStoreOwner;
    final bool ownerMode = isStoreOwner && ref.watch(ownerModeProvider);
    final int shownPage = ownerMode ? _accountIndex : _selectedPage;
    _visited.add(shownPage);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: IndexedStack(
        // The pages are Scaffolds; without this they would be sized by the
        // smallest child, which is a placeholder.
        sizing: StackFit.expand,
        index: shownPage,
        children: <Widget>[
          for (var i = 0; i < _pages.length; i++)
            _visited.contains(i)
                // A kept tab is paused while hidden: its animations stop, and
                // Near me drops its map (it reads TickerMode). Keeping tabs
                // mounted made switching instant, but on a budget phone a
                // hidden Google Map kept fetching tiles and every tab kept
                // animating off screen.
                ? TickerMode(enabled: i == shownPage, child: _pages[i])
                : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: ownerMode
          ? const OwnerBottomBar(current: OwnerDestination.page)
          : _AgoraBottomNav(
              selectedIndex: _selectedPage,
              onItemSelected: _onItemSelected,
            ),
    );
  }
}

/// The owner's bar: the "My business" strip over the five destinations, with
/// [current] selected. Drawn by this shell on Page and by `OwnerChrome` under
/// every other owner route, so there is one owner bar, not two.
class OwnerBottomBar extends StatelessWidget {
  const OwnerBottomBar({super.key, required this.current});

  final OwnerDestination current;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const _OwnerContextStrip(),
        _OwnerBottomNav(current: current),
      ],
    );
  }
}

/// Which space the reader is in, and the way out of it (the prototype's
/// `.ma-topbar__context`): "My business" on the brand tint, then "Back to
/// browsing". It sits on the bar rather than over the page, because every
/// page here draws its own header and a strip above it would double the top
/// inset.
class _OwnerContextStrip extends ConsumerWidget {
  const _OwnerContextStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        border: Border(
          top: BorderSide(
            color: scheme.outlineVariant,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      padding: const EdgeInsetsDirectional.only(
        start: AgoraTokens.s16,
        end: AgoraTokens.s10,
      ),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.storefront_rounded,
            size: AgoraTokens.icon20,
            color: scheme.onSecondaryContainer,
          ),
          const SizedBox(width: AgoraTokens.s10),
          Expanded(
            child: Text(
              ref.l((l) => l.navMyBusiness),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref
                  .localizedStyle(AgoraTokens.label13)
                  .copyWith(color: scheme.onSecondaryContainer),
            ),
          ),
          TextButton(
            // In the shell only the flag changes; on an owner route it also
            // returns to the shell, which a pass-through page would strand.
            onPressed: () => leaveOwnerMode(context, ref),
            style: TextButton.styleFrom(
              foregroundColor: scheme.primary,
              minimumSize: const Size(0, AgoraTokens.minTarget),
            ),
            child: Text(
              ref.l((l) => l.navBackToShopping),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ref.localizedStyle(AgoraTokens.label13),
            ),
          ),
        ],
      ),
    );
  }
}

/// The owner's five, in the prototype's OWNER_NAV order ([OwnerDestination]).
/// [current] is selected; a tap opens the destination without growing the
/// stack ([openOwnerDestination]).
class _OwnerBottomNav extends ConsumerWidget {
  const _OwnerBottomNav({required this.current});

  final OwnerDestination current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final int unread =
        ref.watch(unreadNotificationsCountProvider).valueOrNull ?? 0;
    // Orders still open at the store, as the dashboard's grid shows them;
    // null (no badge) until the order stream has answered.
    final int? openOrders = ref.watch(ownerOpenOrdersProvider);

    final items = <_NavItem>[
      // The unread count rides the Page tab, as it rides Business outside
      // owner mode: same destination, same signal.
      _NavItem(
        Icons.storefront_rounded,
        ref.l((l) => l.ownerNavPage),
        badgeCount: unread > 0 ? unread : null,
      ),
      _NavItem(Icons.inventory_2_outlined, ref.l((l) => l.ownerNavOffer)),
      _NavItem(
        Icons.receipt_long_outlined,
        ref.l((l) => l.orders),
        badgeCount: (openOrders ?? 0) > 0 ? openOrders : null,
      ),
      _NavItem(Icons.forum_outlined, ref.l((l) => l.navOwnerPosts)),
      _NavItem(Icons.insights_outlined, ref.l((l) => l.ownerNavInsights)),
    ];

    return _BarFrame(
      theme: theme,
      children: <Widget>[
        for (var i = 0; i < items.length; i++)
          Expanded(
            child: _NavButton(
              item: items[i],
              selected: i == current.index,
              onTap: () =>
                  openOwnerDestination(context, OwnerDestination.values[i]),
              theme: theme,
            ),
          ),
      ],
    );
  }
}

/// The bar's box: surfaceContainerLow, a 1px outlineVariant rule on top, no
/// shadow, the bottom safe area kept clear.
class _BarFrame extends StatelessWidget {
  final ThemeData theme;
  final List<Widget> children;

  const _BarFrame({required this.theme, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outlineVariant,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: AgoraTokens.bottomNavHeight,
          child: Row(children: children),
        ),
      ),
    );
  }
}

/// Bottom nav to spec: 64 h + a 1px rule, 21px icons, 10.5/700 labels, and no
/// shadow — the system is hairlines, not elevation.
class _AgoraBottomNav extends ConsumerWidget {
  final int selectedIndex;
  final ValueChanged<int> onItemSelected;

  const _AgoraBottomNav({
    required this.selectedIndex,
    required this.onItemSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    // The fourth tab says Business to an owner, as the web shell's account
    // control already did — and now it leads where it says: the owner's own
    // storefront. A tab labelled "You" that opened a shop would be exactly the
    // disorientation this change exists to avoid. Ownership is
    // `onboardingStateProvider`, the app's single source of truth for it; no
    // network read decides a word.
    final bool isStoreOwner = ref.watch(onboardingStateProvider) ==
        AppOnboardingStep.completedStoreOwner;

    // The unread count rides the fourth tab, as it already does on the web
    // shell (`tab.dart`). Without it a phone's only unread signal was a dot in
    // the Feed header, which an owner watching their orders never looks at.
    // `valueOrNull ?? 0` keeps a failed or pending read silent rather than
    // drawing a number nobody can trust.
    final int unread =
        ref.watch(unreadNotificationsCountProvider).valueOrNull ?? 0;

    final items = <_NavItem>[
      _NavItem(Icons.explore_rounded, ref.l((l) => l.navDiscover)),
      _NavItem(Icons.leaderboard_rounded, ref.l((l) => l.navRanked)),
      _NavItem(Icons.dynamic_feed_rounded, ref.l((l) => l.navFeed)),
      _NavItem(Icons.near_me_rounded, ref.l((l) => l.navNearMe)),
      _NavItem(
        isStoreOwner ? Icons.store_rounded : Icons.person_rounded,
        isStoreOwner ? ref.l((l) => l.navBusiness) : ref.l((l) => l.navYou),
        badgeCount: unread > 0 ? unread : null,
      ),
    ];

    return _BarFrame(
      theme: theme,
      children: <Widget>[
        for (var i = 0; i < items.length; i++)
          Expanded(
            child: _NavButton(
              item: items[i],
              selected: i == selectedIndex,
              onTap: () => onItemSelected(i),
              theme: theme,
            ),
          ),
      ],
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;

  /// A count, or null for no badge: unread notifications on the fourth tab
  /// (and the owner's Page), open orders on the owner's Orders. A zero is
  /// null, never a badge reading 0.
  final int? badgeCount;

  const _NavItem(this.icon, this.label, {this.badgeCount});
}

class _NavButton extends StatelessWidget {
  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;
  final ThemeData theme;

  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    // The redesign's selected state is plum: the theme's primary in both
    // themes (#6B2D5C light, #E8B6DB dark).
    final selectedColor = theme.colorScheme.primary;
    final color = selected
        ? selectedColor
        : theme.colorScheme.onSurface.withOpacity(0.55);

    final int? badge = item.badgeCount;
    final Widget icon =
        Icon(item.icon, size: AgoraTokens.bottomNavIcon, color: color);

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          children: <Widget>[
            // The prototype's active mark: a 3px plum bar on the item's top
            // edge, inset 22% each side (`.ma-bottombar__item.is-active`).
            if (selected)
              Align(
                alignment: Alignment.topCenter,
                child: FractionallySizedBox(
                  widthFactor: 0.56,
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(
                      color: selectedColor,
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (badge == null || badge <= 0)
                    icon
                  else
                    Badge(
                      // Western digits in both languages, like the web shell's
                      // badge; navy on the accent is the pair that passes contrast.
                      label: Text(
                        '$badge',
                        style: AgoraTokens.numerals(AgoraTokens.label115),
                      ),
                      backgroundColor: theme.colorScheme.primary,
                      textColor: theme.colorScheme.onPrimary,
                      child: icon,
                    ),
                  const SizedBox(height: 3),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
