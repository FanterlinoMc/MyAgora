import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../helpers/app_logger.dart';
import '../helpers/localization_helper.dart';
import '../helpers/streams_providers.dart';
import '../providers/language_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/onboarding_providers.dart';
import '../providers/owner_mode_provider.dart';
import '../ui/pages/User/owner_storefront_page.dart';
import '../ui/pages/User/you_data.dart';
import '../ui/pages/explore/discover_page.dart';
import '../ui/pages/explore/home_page.dart';
import '../ui/pages/near_me_page.dart';
import '../ui/pages/product discovery/discovery_page.dart';
import '../ui/pages/shopping_feed.dart';
import '../ui/store/components/owner_chrome.dart';
import 'design_tokens.dart';

/// Web app shell, MyAgora redesign (2026-11-22): the prototype's side
/// navigation (`docs/design/redesign/shared/shell.js`, `.ma-sidenav`) plus a
/// slim top strip.
///
/// ```
/// | MyAgora        | [ Search products and stores ]          EN ع  bag |
/// | Discover       |                                                   |
/// | Ranked         |                 the open page                     |
/// | Feed           |                                                   |
/// | Search  ...    |                                                   |
/// | << Collapse    |                                                   |
/// ```
///
/// It renders from [AgoraTokens.webBreakpoint] (900) up; below it
/// `router.dart` builds the phone shell (`navigation_bar.dart`) instead.
///
/// * **Every customer destination, in the prototype's CUSTOMER_NAV order:**
///   Discover · Ranked · Feed · Search · Near me · Orders · Chat · Account.
///   Six are kept pages of the [IndexedStack]; Orders and Chat push their
///   existing routes (`/UserOrders`, `/ChatList`), so `?tab=` names only the
///   six.
/// * **Account says Business to a store owner** and opens their own
///   storefront ([OwnerStorefrontPage]), with the unread badge on it, as the
///   old bar's trailing control did.
/// * **Collapsible to icons**, remembered per viewer in SharedPreferences
///   ([_collapsedPrefKey]). It is forced to icons while the viewport is too
///   narrow to give the page 900 beside the expanded nav, so expanding never
///   squeezes a desktop page under its own breakpoint.
/// * **The page is told its real width.** The content box gets a
///   [MediaQuery] whose width is the box's, so a page's
///   `AgoraTokens.isWeb(context)` answers for the space it actually has, not
///   for the window. Between a 900 and ~973 viewport that is the phone
///   composition, which fits, rather than a desktop one that would overflow.
/// * **Owner mode** ([ownerModeProvider], store owners only) swaps the list
///   for the owner's: Page · What you offer · Orders · Posts & chat ·
///   Insights, under a "My business" context line, with "Back to browsing" in
///   the foot. Page is the storefront this shell already keeps; the rest are
///   the routes `/EditProduct`, `/OrderPage`, `/OwnerPosts` and `/Dashboard`,
///   which draw this same side nav and strip around themselves through
///   [OwnerSideNavLayout] (`OwnerChrome`, 2026-11-30), with their own item
///   selected and Orders carrying the open-orders count.
/// * **The top strip keeps the old bar's tools:** the search field (a button
///   onto the one search surface — see [_SearchAffordance]), EN / ع, and the
///   cart with its count. The side nav sits on the start side, so in Arabic it
///   is on the right, by construction: the shell is a [Row].
class MyTab extends ConsumerStatefulWidget {
  const MyTab({super.key, this.initialTab});

  /// The destination to open on, from `/?tab=`: `ranked`, `feed`, `near-me`,
  /// `search` or `you`. Anything else, or null, opens on Discover.
  final String? initialTab;

  @override
  ConsumerState<MyTab> createState() => _MyTabState();
}

/// The six in-shell destinations, in side-nav order. Orders and Chat sit
/// between Near me and Account in the nav but are pushed routes.
enum _Destination { discover, ranked, feed, search, nearMe, account }

/// The prototype's `--sidenav-w` (16rem) and `--sidenav-w-collapsed`
/// (4.5rem).
const double _navExpandedWidth = 256;
const double _navCollapsedWidth = 72;

/// The prototype's `--tap`: every row of the side nav is at least this tall.
const double _navItemMinHeight = 44;

/// The narrowest viewport at which the nav may be expanded: the page beside
/// it still gets the 900 its desktop composition is drawn for.
const double _expandMinViewport =
    AgoraTokens.webBreakpoint + _navExpandedWidth;

/// SharedPreferences key for the viewer's collapsed choice.
const String _collapsedPrefKey = 'agora_sidenav_collapsed';

/// The viewer's collapsed choice, shared by this shell and every owner route
/// drawn in [OwnerSideNavLayout], so the nav keeps its width as the owner
/// moves between them. Read from storage once per session.
final ValueNotifier<bool> _sideNavCollapsed = ValueNotifier<bool>(false);
bool _sideNavCollapsedLoaded = false;

Future<void> _loadSideNavCollapsed() async {
  if (_sideNavCollapsedLoaded) return;
  _sideNavCollapsedLoaded = true;
  try {
    final prefs = await SharedPreferences.getInstance();
    _sideNavCollapsed.value = prefs.getBool(_collapsedPrefKey) ?? false;
  } catch (e) {
    // No storage (private mode): the nav opens expanded, which is the
    // default anyway.
    AppLogger.warning('Side nav: could not read the collapsed choice: $e');
  }
}

Future<void> _toggleSideNavCollapsed() async {
  final bool next = !_sideNavCollapsed.value;
  _sideNavCollapsed.value = next;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_collapsedPrefKey, next);
  } catch (e) {
    AppLogger.warning('Side nav: could not store the collapsed choice: $e');
  }
}

class _MyTabState extends ConsumerState<MyTab> {
  /// Opens on Discover, like the mobile shell, unless [MyTab.initialTab] names
  /// another destination.
  late _Destination _selected = _destinationFor(widget.initialTab);

  /// Destinations that have been opened at least once.
  ///
  /// [IndexedStack] retains the state of every page it holds, but it also
  /// *builds* all of them, and most of these pages start work on their first
  /// build: a map and a location request, a video feed, Supabase queries. So
  /// a page is a placeholder until it is first visited and retained for the
  /// rest of the session afterwards.
  late final Set<_Destination> _visited = <_Destination>{_selected};

  /// Order follows [_Destination]. Discover is the front door; its links to
  /// another tab switch tabs here.
  late final List<Widget> _pages = <Widget>[
    HomePage(onOpenTab: (id) => _select(_destinationFor(id))),
    const DiscoverPage(), // Ranked — screens 1a / 3a.
    const ShoppingFeed(), // Feed — 2a / 4d.
    const DiscoveryPage(), // Search — 1c / 3b.
    const NearMePage(), // Near me — 1e / 4e.
    // Account / Business: 2g / 4f for a shopper; for a store owner, their own
    // storefront with an owner's header over it, which is also the owner
    // nav's Page. See `owner_storefront_page.dart`.
    const OwnerStorefrontPage(),
  ];

  @override
  void initState() {
    super.initState();
    _loadSideNavCollapsed();
  }

  void _select(_Destination destination) {
    if (destination == _selected) return;
    setState(() {
      _selected = destination;
      _visited.add(destination);
    });
  }

  static _Destination _destinationFor(String? tab) {
    switch (tab) {
      case 'ranked':
        return _Destination.ranked;
      case 'feed':
        return _Destination.feed;
      case 'near-me':
      case 'nearMe':
        return _Destination.nearMe;
      case 'search':
        return _Destination.search;
      case 'you':
      case 'account':
        return _Destination.account;
      default:
        return _Destination.discover;
    }
  }

  @override
  void didUpdateWidget(MyTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != null && widget.initialTab != oldWidget.initialTab) {
      _select(_destinationFor(widget.initialTab));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Owner mode only for an owner who switched into it; the owner's Page is
    // the Account page this shell already keeps, so it is shown, and leaving
    // owner mode returns to whatever was open before.
    final bool isStoreOwner = ref.watch(onboardingStateProvider) ==
        AppOnboardingStep.completedStoreOwner;
    final bool ownerMode = isStoreOwner && ref.watch(ownerModeProvider);
    final _Destination shown = ownerMode ? _Destination.account : _selected;
    _visited.add(shown);

    return _ShellLayout(
      ownerMode: ownerMode,
      isStoreOwner: isStoreOwner,
      ownerCurrent: OwnerDestination.page,
      selected: _selected,
      onSelect: _select,
      searchSelected: shown == _Destination.search,
      onSearch: () => _select(_Destination.search),
      content: IndexedStack(
        // The pages are Scaffolds; without this they would be sized by the
        // smallest child, a placeholder.
        sizing: StackFit.expand,
        index: shown.index,
        children: <Widget>[
          for (final destination in _Destination.values)
            _visited.contains(destination)
                // Paused while hidden, as in the mobile shell: animations stop
                // and Near me drops its map (it reads TickerMode).
                ? TickerMode(
                    enabled: destination == shown,
                    child: _pages[destination.index],
                  )
                : const SizedBox.shrink(),
        ],
      ),
    );
  }
}

/// The owner's side nav and top strip around an owner route, with [current]
/// selected: what `OwnerChrome` draws from [AgoraTokens.webBreakpoint] up, so
/// What you offer, Orders, Posts & chat and Insights keep the navigation the
/// shell shows on Page. Same frame as [MyTab]: same nav, same collapsed
/// choice, and the page told its real width.
class OwnerSideNavLayout extends StatefulWidget {
  const OwnerSideNavLayout({
    super.key,
    required this.current,
    required this.child,
  });

  final OwnerDestination current;
  final Widget child;

  @override
  State<OwnerSideNavLayout> createState() => _OwnerSideNavLayoutState();
}

class _OwnerSideNavLayoutState extends State<OwnerSideNavLayout> {
  @override
  void initState() {
    super.initState();
    _loadSideNavCollapsed();
  }

  @override
  Widget build(BuildContext context) {
    return _ShellLayout(
      ownerMode: true,
      isStoreOwner: true,
      ownerCurrent: widget.current,
      // Unused in owner mode: the owner list does not show the shopper's
      // destinations, and the strip has no search there.
      selected: _Destination.account,
      onSelect: (_) {},
      searchSelected: false,
      onSearch: () {},
      content: widget.child,
    );
  }
}

/// The desktop frame both [MyTab] and [OwnerSideNavLayout] draw: the side nav
/// on the start side, the top strip over the content, and the content given a
/// [MediaQuery] whose width is its box's, so a page's
/// `AgoraTokens.isWeb(context)` answers for the space it actually has.
class _ShellLayout extends StatelessWidget {
  final bool ownerMode;
  final bool isStoreOwner;
  final OwnerDestination ownerCurrent;
  final _Destination selected;
  final ValueChanged<_Destination> onSelect;
  final bool searchSelected;
  final VoidCallback onSearch;
  final Widget content;

  const _ShellLayout({
    required this.ownerMode,
    required this.isStoreOwner,
    required this.ownerCurrent,
    required this.selected,
    required this.onSelect,
    required this.searchSelected,
    required this.onSearch,
    required this.content,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: ValueListenableBuilder<bool>(
        valueListenable: _sideNavCollapsed,
        builder: (BuildContext context, bool chosenCollapsed, Widget? _) {
          return LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool roomToExpand =
                  constraints.maxWidth >= _expandMinViewport;
              final bool collapsed = chosenCollapsed || !roomToExpand;
              final double navWidth =
                  collapsed ? _navCollapsedWidth : _navExpandedWidth;
              final double contentWidth =
                  math.max(0, constraints.maxWidth - navWidth);
              final MediaQueryData media = MediaQuery.of(context);

              // A Row reverses in Arabic, so the nav lands on the right there.
              return Row(
                children: <Widget>[
                  _SideNav(
                    width: navWidth,
                    collapsed: collapsed,
                    canToggle: roomToExpand,
                    onToggle: _toggleSideNavCollapsed,
                    ownerMode: ownerMode,
                    isStoreOwner: isStoreOwner,
                    ownerCurrent: ownerCurrent,
                    selected: selected,
                    onSelect: onSelect,
                  ),
                  Expanded(
                    child: Column(
                      children: <Widget>[
                        _TopStrip(
                          ownerMode: ownerMode,
                          searchSelected: searchSelected,
                          onSearch: onSearch,
                        ),
                        Expanded(
                          child: MediaQuery(
                            data: media.copyWith(
                              size: Size(contentWidth, media.size.height),
                            ),
                            child: content,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// The side nav (`.ma-sidenav`): surfaceContainerLow, a 1px outlineVariant
/// rule on its end edge, the wordmark, the list, and a foot holding the exit
/// (owner mode), the way into My business (owners outside it) and the
/// collapse control.
///
/// Width changes are instant rather than animated: the page beside it is told
/// its width (see [MyTab]), and animating that would rebuild every kept page
/// on every frame.
class _SideNav extends ConsumerWidget {
  final double width;
  final bool collapsed;
  final bool canToggle;
  final VoidCallback onToggle;
  final bool ownerMode;
  final bool isStoreOwner;

  /// The owner destination selected in owner mode: Page in the shell, the
  /// route's own in [OwnerSideNavLayout].
  final OwnerDestination ownerCurrent;
  final _Destination selected;
  final ValueChanged<_Destination> onSelect;

  const _SideNav({
    required this.width,
    required this.collapsed,
    required this.canToggle,
    required this.onToggle,
    required this.ownerMode,
    required this.isStoreOwner,
    required this.ownerCurrent,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;

    // The unread badge rides Account (or the owner's Page), keyed on the
    // destination rather than its label, as on the old bar. `valueOrNull ??
    // 0` keeps a failed or pending read silent.
    final int unread =
        ref.watch(unreadNotificationsCountProvider).valueOrNull ?? 0;
    final int? badge = unread > 0 ? unread : null;

    // Orders still open at the store, on the owner's Orders; watched only
    // while the owner list is drawn.
    final int? openOrders = ownerMode ? ref.watch(ownerOpenOrdersProvider) : null;

    final List<Widget> items = ownerMode
        ? <Widget>[
            for (final destination in OwnerDestination.values)
              _ownerItem(
                context,
                ref,
                destination,
                badgeCount: switch (destination) {
                  OwnerDestination.page => badge,
                  OwnerDestination.orders =>
                    (openOrders ?? 0) > 0 ? openOrders : null,
                  _ => null,
                },
              ),
          ]
        : <Widget>[
            _destinationItem(ref, _Destination.discover,
                Icons.explore_rounded, ref.l((l) => l.navDiscover)),
            _destinationItem(ref, _Destination.ranked,
                Icons.leaderboard_rounded, ref.l((l) => l.navRanked)),
            _destinationItem(ref, _Destination.feed,
                Icons.dynamic_feed_rounded, ref.l((l) => l.navFeed)),
            _destinationItem(ref, _Destination.search, Icons.search_rounded,
                ref.l((l) => l.searchAction)),
            _destinationItem(ref, _Destination.nearMe,
                Icons.near_me_rounded, ref.l((l) => l.navNearMe)),
            _SideNavItem(
              icon: Icons.receipt_long_outlined,
              label: ref.l((l) => l.myOrders),
              selected: false,
              collapsed: collapsed,
              onTap: () => context.push('/UserOrders'),
            ),
            _SideNavItem(
              icon: Icons.chat_bubble_outline_rounded,
              label: ref.l((l) => l.chats),
              selected: false,
              collapsed: collapsed,
              onTap: () => context.push('/ChatList'),
            ),
            _destinationItem(
              ref,
              _Destination.account,
              isStoreOwner ? Icons.store_rounded : Icons.person_rounded,
              isStoreOwner
                  ? ref.l((l) => l.navBusiness)
                  : ref.l((l) => l.navYou),
              badgeCount: badge,
            ),
          ];

    final List<Widget> foot = <Widget>[
      if (ownerMode)
        _SideNavItem(
          icon: Icons.arrow_back_rounded,
          label: ref.l((l) => l.navBackToShopping),
          selected: false,
          collapsed: collapsed,
          color: scheme.primary,
          // In the shell only the flag changes; on an owner route it also
          // returns to the shell.
          onTap: () => leaveOwnerMode(context, ref),
        )
      else if (isStoreOwner)
        _SideNavItem(
          icon: Icons.storefront_outlined,
          label: ref.l((l) => l.navMyBusiness),
          selected: false,
          collapsed: collapsed,
          onTap: () => ref.read(ownerModeProvider.notifier).state = true,
        ),
      if (canToggle)
        _SideNavItem(
          // The chevrons follow the reading direction (matchTextDirection):
          // "collapse" points at the start edge the panel folds toward.
          icon: collapsed
              ? Icons.chevron_right_rounded
              : Icons.chevron_left_rounded,
          label: collapsed
              ? ref.l((l) => l.navExpand)
              : ref.l((l) => l.navCollapse),
          selected: false,
          collapsed: collapsed,
          onTap: onToggle,
        ),
    ];

    return Container(
      width: width,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: BorderDirectional(
          end: BorderSide(
            color: scheme.outlineVariant,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: collapsed ? AgoraTokens.s10 : AgoraTokens.s14,
        vertical: AgoraTokens.s16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // The head keeps its height when the wordmark is hidden, so the
          // list does not jump when the nav collapses.
          SizedBox(
            height: _navItemMinHeight,
            child: collapsed
                ? const SizedBox.shrink()
                : Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: _Wordmark(
                      onTap: ownerMode
                          // The prototype's owner home is Insights.
                          ? () => openOwnerDestination(
                                context,
                                OwnerDestination.insights,
                              )
                          : () => onSelect(_Destination.discover),
                    ),
                  ),
          ),
          const SizedBox(height: AgoraTokens.s10),
          if (ownerMode) _OwnerContextLine(collapsed: collapsed),
          // Scrolls rather than overflows on a short window.
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: items,
            ),
          ),
          if (foot.isNotEmpty)
            Container(
              padding: const EdgeInsetsDirectional.only(top: AgoraTokens.s10),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: scheme.outlineVariant,
                    width: AgoraTokens.hairlineWidth,
                  ),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: foot,
              ),
            ),
        ],
      ),
    );
  }

  /// One of the owner's five, selected when it is [ownerCurrent]. A tap
  /// opens it without growing the stack ([openOwnerDestination]); on a detail
  /// screen the selected item leads back to its parent list.
  Widget _ownerItem(
    BuildContext context,
    WidgetRef ref,
    OwnerDestination destination, {
    int? badgeCount,
  }) {
    final (IconData icon, String label) = switch (destination) {
      OwnerDestination.page => (
          Icons.storefront_rounded,
          ref.l((l) => l.ownerNavPage),
        ),
      OwnerDestination.offer => (
          Icons.inventory_2_outlined,
          ref.l((l) => l.ownerNavOffer),
        ),
      OwnerDestination.orders => (
          Icons.receipt_long_outlined,
          ref.l((l) => l.orders),
        ),
      OwnerDestination.posts => (
          Icons.forum_outlined,
          ref.l((l) => l.navOwnerPosts),
        ),
      OwnerDestination.insights => (
          Icons.insights_outlined,
          ref.l((l) => l.ownerNavInsights),
        ),
    };
    return _SideNavItem(
      icon: icon,
      label: label,
      selected: destination == ownerCurrent,
      collapsed: collapsed,
      badgeCount: badgeCount,
      onTap: () => openOwnerDestination(context, destination),
    );
  }

  Widget _destinationItem(
    WidgetRef ref,
    _Destination destination,
    IconData icon,
    String label, {
    int? badgeCount,
  }) {
    return _SideNavItem(
      icon: icon,
      label: label,
      selected: destination == selected,
      collapsed: collapsed,
      badgeCount: badgeCount,
      onTap: () => onSelect(destination),
    );
  }
}

/// One row of the side nav (`.ma-sidenav__item`): 44 tall, r12, the selected
/// row on the plum tint (primaryContainer) in plum. Collapsed, the word moves
/// into a tooltip and stays the row's semantic label.
class _SideNavItem extends ConsumerWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool collapsed;
  final VoidCallback onTap;
  final int? badgeCount;

  /// Foreground for an unselected row, when it is not the default ink (the
  /// owner's exit is drawn in plum, `.ma-sidenav__exit`).
  final Color? color;

  const _SideNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.collapsed,
    required this.onTap,
    this.badgeCount,
    this.color,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final Color foreground =
        selected ? scheme.primary : (color ?? scheme.onSurface);

    final Widget glyph = _MaybeBadge(
      count: badgeCount,
      isAccent: false,
      child: Icon(icon, size: AgoraTokens.icon22, color: foreground),
    );

    final Widget content = collapsed
        ? Center(child: glyph)
        : Row(
            children: <Widget>[
              glyph,
              const SizedBox(width: AgoraTokens.s14),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ref.localizedStyle(AgoraTokens.body145).copyWith(
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                        height: 1.3,
                        color: foreground,
                      ),
                ),
              ),
            ],
          );

    final Widget row = Material(
      color: selected ? scheme.primaryContainer : Colors.transparent,
      borderRadius: BorderRadius.circular(AgoraTokens.r12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _navItemMinHeight),
          child: Padding(
            padding: collapsed
                ? const EdgeInsets.symmetric(vertical: AgoraTokens.s10)
                : const EdgeInsetsDirectional.symmetric(
                    horizontal: AgoraTokens.s14,
                    vertical: AgoraTokens.s10,
                  ),
            child: content,
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: collapsed ? Tooltip(message: label, child: row) : row,
      ),
    );
  }
}

/// "My business" on the brand tint (`.ma-sidenav__context`): which space the
/// owner is in.
class _OwnerContextLine extends ConsumerWidget {
  final bool collapsed;

  const _OwnerContextLine({required this.collapsed});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final String label = ref.l((l) => l.navMyBusiness);
    final Widget glyph = Icon(
      Icons.storefront_rounded,
      size: AgoraTokens.icon20,
      color: scheme.onSecondaryContainer,
    );

    final Widget line = Container(
      constraints: const BoxConstraints(minHeight: _navItemMinHeight),
      padding: collapsed
          ? EdgeInsets.zero
          : const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s14,
            ),
      alignment: collapsed
          ? Alignment.center
          : AlignmentDirectional.centerStart,
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(AgoraTokens.r12),
      ),
      child: collapsed
          ? glyph
          : Row(
              children: <Widget>[
                glyph,
                const SizedBox(width: AgoraTokens.s14),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ref.localizedStyle(AgoraTokens.body145).copyWith(
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                          color: scheme.onSecondaryContainer,
                        ),
                  ),
                ),
              ],
            ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AgoraTokens.s10),
      child: Semantics(
        label: label,
        excludeSemantics: true,
        child: collapsed ? Tooltip(message: label, child: line) : line,
      ),
    );
  }
}

/// The slim strip over the page: the search field (customer only), EN / ع,
/// and the cart (customer only). 64 high plus a 1px rule.
class _TopStrip extends StatelessWidget {
  final bool ownerMode;
  final bool searchSelected;
  final VoidCallback onSearch;

  const _TopStrip({
    required this.ownerMode,
    required this.searchSelected,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      height: AgoraTokens.webTopBarHeight + AgoraTokens.hairlineWidth,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AgoraTokens.webContentInset,
      ),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(
            color: scheme.outlineVariant,
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: ownerMode
                ? const SizedBox.shrink()
                : _SearchAffordance(
                    selected: searchSelected,
                    onTap: onSearch,
                  ),
          ),
          const SizedBox(width: AgoraTokens.s16),
          const _LanguageToggle(),
          if (!ownerMode) ...<Widget>[
            const SizedBox(width: AgoraTokens.s14),
            const _CartButton(),
          ],
        ],
      ),
    );
  }
}

/// [AppConfig.appName], which is a name and is not translated.
class _Wordmark extends StatelessWidget {
  final VoidCallback onTap;

  const _Wordmark({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppConfig.appName,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AgoraTokens.r8),
        child: const Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AgoraTokens.s10,
            vertical: 4,
          ),
          // The mark is Latin in both languages: it keeps its Latin size
          // rather than taking the Arabic step down, and it reads
          // left-to-right on a mirrored nav.
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: _WordmarkText(),
          ),
        ),
      ),
    );
  }
}

class _WordmarkText extends StatelessWidget {
  const _WordmarkText();

  @override
  Widget build(BuildContext context) {
    return Text(
      AppConfig.appName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AgoraTokens.title20.copyWith(
        fontWeight: FontWeight.w900,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }
}

/// What marks a selection in this bar.
///
/// On a dark surface the accent carries it; on a light one navy does — the
/// accent measures about 2:1 as text on a light page, which is the same
/// reasoning the mobile shell's nav buttons carry.
Color _selectionColor(ThemeData theme) => theme.colorScheme.primary;

/// The spec's "search 440max × 38 r11", showing the live query when there is
/// one — 3b draws the bar holding "oversized tee" while its results are on
/// screen, and that string comes from the one provider the search surface
/// writes.
class _SearchAffordance extends ConsumerWidget {
  final bool selected;
  final VoidCallback onTap;

  const _SearchAffordance({required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final String query = ref.watch(discoverySearchQueryProvider).trim();
    final String hint = ref.l((l) => l.searchSplitHint);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double available = constraints.maxWidth;

        // Nothing survives here; the destinations beside it still do, and
        // search is also reachable from 1a's masthead and `/SearchScreen`.
        if (available < AgoraTokens.iconButton34) {
          return const SizedBox.shrink();
        }

        // While Search is open, the page below draws the real field (3b's
        // header). A second field-shaped control in the bar read as two search
        // bars, one of which could not be typed into, so the bar shows only the
        // selected icon then.
        if (selected || available < AgoraTokens.searchFieldWebMin) {
          return Align(
            alignment: AlignmentDirectional.centerStart,
            child: _BarIconButton(
              icon: Icons.search_rounded,
              tooltip: hint,
              selected: selected,
              onTap: onTap,
            ),
          );
        }

        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: SizedBox(
            width: math.min(AgoraTokens.searchFieldWebMaxWidth, available),
            child: Semantics(
              button: true,
              label: hint,
              value: query.isEmpty ? null : query,
              excludeSemantics: true,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(AgoraTokens.r11),
                  child: Container(
                    height: AgoraTokens.searchFieldWeb,
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AgoraTokens.s10,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AgoraTokens.r11),
                      border: Border.all(
                        color: selected
                            ? AgoraTokens.accentOn(context)
                            : AgoraTokens.hairlineOn(context),
                        width: selected
                            ? AgoraTokens.focusRingWidth
                            : AgoraTokens.hairlineWidth,
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.search_rounded,
                          size: AgoraTokens.icon17,
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                        const SizedBox(width: AgoraTokens.s10),
                        Expanded(
                          child: Text(
                            query.isEmpty ? hint : query,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style:
                                ref.localizedStyle(AgoraTokens.body13).copyWith(
                                      color: query.isEmpty
                                          ? theme.colorScheme.onSurface
                                              .withOpacity(0.6)
                                          : theme.colorScheme.onSurface,
                                    ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// EN / ع on the real [languageProvider] — the same control screen 4h's role
/// selection carries, so the two cannot disagree about what switching means.
class _LanguageToggle extends StatelessWidget {
  const _LanguageToggle();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AgoraTokens.segmentedTrayPad),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        border: Border.all(color: AgoraTokens.hairlineOn(context)),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _LanguageOption(code: 'en', glyph: 'EN', fontFamily: 'Roboto'),
          _LanguageOption(code: 'ar', glyph: 'ع', fontFamily: 'Alexandria'),
        ],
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
    final theme = Theme.of(context);
    final bool isSelected = ref.watch(currentLanguageProvider) == code;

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
          child: Container(
            height: AgoraTokens.segmentedButtonHeight,
            constraints: const BoxConstraints(minWidth: AgoraTokens.minTarget),
            padding: const EdgeInsets.symmetric(horizontal: AgoraTokens.s10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? theme.colorScheme.primary : Colors.transparent,
              borderRadius: BorderRadius.circular(AgoraTokens.r8),
            ),
            child: Text(
              glyph,
              maxLines: 1,
              style: AgoraTokens.label13.copyWith(
                fontFamily: fontFamily,
                // Navy on the accent, never white: white on #4FB8F0 is 2.22:1.
                color: isSelected
                    ? theme.colorScheme.onPrimary
                    : theme.colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The cart, with a count that is either true or absent.
///
/// [youCartItemCountProvider] is screen 2g's figure — items, not lines, summed
/// the way `delivery_cart.dart` sums them, and `null` while it is still in
/// flight. Null is not zero: an unresolved cart shows the glyph with no badge
/// rather than a confident 0, and a real empty cart shows the same thing
/// because a badge reading "0" is noise. Nothing here invents a number.
class _CartButton extends ConsumerWidget {
  const _CartButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final int? count = ref.watch(youCartItemCountProvider);
    final String label = ref.l((l) => l.cart);

    return _BarIconButton(
      icon: Icons.shopping_bag_outlined,
      tooltip: label,
      selected: false,
      badgeCount: count != null && count > 0 ? count : null,
      badgeIsAccent: true,
      onTap: () => context.push('/CartPage'),
    );
  }
}

/// A 34px glyph control in the bar (spec 2a's "icon buttons 34 r10").
class _BarIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool selected;
  final int? badgeCount;
  final bool badgeIsAccent;
  final VoidCallback onTap;

  const _BarIconButton({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
    this.badgeCount,
    this.badgeIsAccent = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color color = selected
        ? _selectionColor(theme)
        : theme.colorScheme.onSurface.withOpacity(0.6);

    return Semantics(
      button: true,
      selected: selected,
      label: tooltip,
      excludeSemantics: true,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AgoraTokens.r10),
            child: SizedBox(
              width: AgoraTokens.iconButton34,
              height: AgoraTokens.iconButton34,
              child: Center(
                child: _MaybeBadge(
                  count: badgeCount,
                  isAccent: badgeIsAccent,
                  child: Icon(icon, size: AgoraTokens.icon19, color: color),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// [child] with a count on it, or [child]. A badge is drawn only for a number
/// that is both known and greater than zero.
class _MaybeBadge extends StatelessWidget {
  final int? count;
  final bool isAccent;
  final Widget child;

  const _MaybeBadge({
    required this.count,
    required this.isAccent,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final int? value = count;
    if (value == null || value <= 0) return child;

    final theme = Theme.of(context);

    return Badge(
      // Western digits in both languages, like every other count in the
      // system; the colour comes from the badge's own `textColor`.
      label: Text(
        '$value',
        style: AgoraTokens.numerals(AgoraTokens.label115),
      ),
      backgroundColor:
          isAccent ? theme.colorScheme.primary : theme.colorScheme.error,
      // Navy on the accent; the theme's own onError on the error colour.
      textColor:
          isAccent ? theme.colorScheme.onPrimary : theme.colorScheme.onError,
      child: child,
    );
  }
}
