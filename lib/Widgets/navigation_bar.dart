import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myagoraz/ui/pages/shopping_feed.dart';

import '../helpers/localization_helper.dart';
import '../providers/notification_provider.dart';
import '../providers/onboarding_providers.dart';
import '../ui/pages/User/owner_storefront_page.dart';
import '../ui/pages/explore/discover_page.dart';
import '../ui/pages/explore/home_page.dart';
import '../ui/pages/near_me_page.dart';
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

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: IndexedStack(
        // The pages are Scaffolds; without this they would be sized by the
        // smallest child, which is a placeholder.
        sizing: StackFit.expand,
        index: _selectedPage,
        children: <Widget>[
          for (var i = 0; i < _pages.length; i++)
            _visited.contains(i)
                // A kept tab is paused while hidden: its animations stop, and
                // Near me drops its map (it reads TickerMode). Keeping tabs
                // mounted made switching instant, but on a budget phone a
                // hidden Google Map kept fetching tiles and every tab kept
                // animating off screen.
                ? TickerMode(enabled: i == _selectedPage, child: _pages[i])
                : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: _AgoraBottomNav(
        selectedIndex: _selectedPage,
        onItemSelected: _onItemSelected,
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

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        border: Border(
          top: BorderSide(
            color: AgoraTokens.hairlineOn(context),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: AgoraTokens.bottomNavHeight,
          child: Row(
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
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;

  /// Unread notifications, or null for no badge. Only the fourth tab carries
  /// one; a zero is null, never a badge reading 0.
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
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
    );
  }
}
