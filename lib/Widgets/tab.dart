import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../config/app_config.dart';
import '../helpers/localization_helper.dart';
import '../helpers/streams_providers.dart';
import '../providers/language_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/onboarding_providers.dart';
import '../ui/pages/User/owner_storefront_page.dart';
import '../ui/pages/User/you_data.dart';
import '../ui/pages/explore/discover_page.dart';
import '../ui/pages/explore/home_page.dart';
import '../ui/pages/near_me_page.dart';
import '../ui/pages/product discovery/discovery_page.dart';
import '../ui/pages/shopping_feed.dart';
import 'design_tokens.dart';

/// Web app shell for the 2026-09 redesign — the top bar every desktop screen
/// (3a, 3b, 3c, 4a–4h) is drawn under and none of them built, because the
/// shell is not theirs.
///
/// The spec draws one bar and repeats it on every desktop page:
///
/// ```
/// Agora · Ranked · Feed · Near me · [ Search stores and products ] · EN · ع · 🛒2 · You
/// ```
///
/// Measurements: "Top bar (web) 64 h · nav 13.5/700 · underline 3" (page 3)
/// and "search 440max × 38 r11" (3a). It renders from
/// [AgoraTokens.webBreakpoint] (900) up; below it `router.dart` builds the
/// mobile shell (`navigation_bar.dart`) instead.
///
/// ## What changed, and why — these are product changes, not restyling
///
/// * **Every label was a hard-coded English string.** 'Agora Hub', 'Agora
///   Explore', 'Agora Feed', 'Agora Nearby', 'Agora Discover' — an Arabic
///   reader got an English navigation bar over an Arabic page. The bar now
///   speaks the product's own vocabulary through the *same* l10n keys the
///   mobile shell uses: `navRanked`, `navFeed`, `navNearMe`, `navYou`. One set
///   of names for one set of places.
/// * **Ranked leads and the shell opens on it.** The old bar opened on index 2
///   (the feed) and reached the ranking board from a tab called "Agora
///   Discover" — the product's signature surface, named after nothing and
///   found last. CLAUDE.md records the consequence: "No route opens the web
///   shell's Ranked tab; the shell starts on Feed." It opens on Ranked now, the
///   way the mobile shell and every desktop frame in the spec do.
/// * **Search stops being a tab and becomes the bar's field**, per the spec.
///   The destination is not deleted — [DiscoveryPage] *is* screen 3b, the
///   desktop search surface, and `/SearchScreen` is a thin wrapper around the
///   same widget. The field selects it.
/// * **You moves to the end of the bar**, where the spec puts it ("Your name"
///   on 4f, "Business" on 3a), keeping the store-owner label swap the old bar
///   had and the unread badge that sat on it.
///
/// ## Why the field in the bar is a button and not a `TextField`
///
/// There is one search surface and one query provider. [DiscoveryPage] owns the
/// controller and seeds it from [discoverySearchQueryProvider] in `initState`,
/// which runs once. A second editable field in the bar would either fight that
/// controller or silently drift from it the moment either side was typed into.
/// So the bar carries a field-*shaped* button that shows the live query and
/// hands the reader to the page that owns it — which is what "the search field
/// goes to the existing search surface" means when the surface already has a
/// field of its own.
class MyTab extends ConsumerStatefulWidget {
  const MyTab({super.key, this.initialTab});

  /// The destination to open on, from `/?tab=`: `feed`, `near-me`, `search` or
  /// `you`. Anything else, or null, opens on Ranked (CTO, 2026-09-17).
  final String? initialTab;

  @override
  ConsumerState<MyTab> createState() => _MyTabState();
}

/// The five destinations, in bar order. Nothing is orphaned: three are named
/// in the nav, one is the search field, one is the trailing account control.
enum _Destination { discover, ranked, feed, nearMe, search, account }

class _MyTabState extends ConsumerState<MyTab> {
  /// Opens on Discover, like the mobile shell, unless [MyTab.initialTab] names
  /// another destination.
  late _Destination _selected = _destinationFor(widget.initialTab);

  /// Destinations that have been opened at least once.
  ///
  /// [IndexedStack] retains the state of every page it holds — which is the
  /// point, and strictly better than the `TabBarView` this replaced, whose
  /// offscreen children are disposed. But it also *builds* all of them, and
  /// four of these five pages start work on their first build: a map and a
  /// location request, a video feed, two Supabase queries. Building them all
  /// because the shell opened is a cold-start cost nobody asked for, so a page
  /// is a placeholder until it is first visited and retained for the rest of
  /// the session afterwards.
  late final Set<_Destination> _visited = <_Destination>{_selected};

  /// Order follows [_Destination]. Discover (MyAgora redesign, 2026-11-22)
  /// is the front door; its links to another tab switch tabs here.
  late final List<Widget> _pages = <Widget>[
    HomePage(onOpenTab: (id) => _select(_destinationFor(id))),
    const DiscoverPage(), // Ranked — screens 1a / 3a.
    const ShoppingFeed(), // Feed — 2a / 4d.
    const NearMePage(), // Near me — 1e / 4e.
    const DiscoveryPage(), // Search — 1c / 3b, reached from the bar's field.
    // You / Business — reached from the trailing control. 2g / 4f for a
    // shopper; for a store owner, their own storefront (4b here, 2b under the
    // breakpoint) with an owner's header over it. See
    // `owner_storefront_page.dart`.
    const OwnerStorefrontPage(),
  ];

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
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Column(
        children: <Widget>[
          _WebTopBar(selected: _selected, onSelect: _select),
          Expanded(
            child: IndexedStack(
              // The pages are Scaffolds; without this they would be sized by
              // the smallest child, which is a placeholder.
              sizing: StackFit.expand,
              index: _selected.index,
              children: <Widget>[
                for (final destination in _Destination.values)
                  _visited.contains(destination)
                      // Paused while hidden, as in the mobile shell: animations
                      // stop and Near me drops its map (it reads TickerMode).
                      ? TickerMode(
                          enabled: destination == _selected,
                          child: _pages[destination.index],
                        )
                      : const SizedBox.shrink(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The bar itself: 64 high plus a 1px rule, content on the spine.
///
/// Layout, and why it cannot overflow. The outer row has exactly one flexible
/// child — the middle band, which holds the destinations and the search field
/// — so the only way to overflow the bar is for the wordmark, the trailing
/// controls and their two gaps to exceed the content width on their own. At
/// 900, the narrowest viewport this shell renders at, the content width is 836
/// and those fixed parts measure about 115 + 42 + 182 = 339 at 1×. Text scaling
/// moves only the type: at 3× the wordmark is ~305 and the trailing cluster
/// ~220, which is 567 — still 269 clear, and the band gets that. Everything
/// else gives way first, in this order:
///
/// 1. the search field shrinks from its 440 maximum toward
///    [AgoraTokens.searchFieldWebMin];
/// 2. below that floor it collapses to a glyph button — the same destination,
///    no longer drawn as a field;
/// 3. the account control drops its word and keeps its glyph, below a content
///    width of [AgoraTokens.webSpineMin];
/// 4. the three destinations are last. They are never dropped and never
///    abbreviated: if Arabic at a raised text scale makes their words wider
///    than the nav's half of the band, the row scrolls. Be honest about what
///    that costs — a horizontally scrolling row inside a 64px bar has no
///    visible affordance on desktop, so a destination pushed past the edge is
///    reachable by trackpad or shift+wheel and by nothing else. It is the last
///    resort of the four and does not arise in English at any width this shell
///    renders at (three labels measure about 210 against a 248 allotment at
///    900, the tightest case).
///
/// Worked widths, content = min(viewport, 1376) − 64, band split evenly
/// between the nav (which takes ~210 for three English words and leaves the
/// rest as slack) and the field:
///
/// | viewport | content | trailing | band | field |
/// |---|---|---|---|---|
/// | 1440 | 1312 | 227 | 928 | 440, its maximum |
/// | 1272 | 1208 | 227 | 824 | 412 |
/// | 1024 | 960 | 182 | 621 | 310 |
/// | 900 | 836 | 182 | 497 | 248 |
///
/// The slack at 1440 falls between the field and the trailing controls, which
/// is exactly how the spec draws it. The account keeps its word from a 1264
/// viewport up (content 1200) and is a glyph below that, which is why the
/// trailing column has two figures.
class _WebTopBar extends ConsumerWidget {
  final _Destination selected;
  final ValueChanged<_Destination> onSelect;

  const _WebTopBar({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        // The system is hairlines, not elevation — the mobile shell's rule,
        // the same way round. `hairlineOn` rather than `hairline`: the spec's
        // rgba(143,203,238,.14) is drawn for a dark page and computes to about
        // 1.05:1 on a light one, where it would simply not be there.
        border: Border(
          bottom: BorderSide(
            color: AgoraTokens.hairlineOn(context),
            width: AgoraTokens.hairlineWidth,
          ),
        ),
      ),
      child: SizedBox(
        height: AgoraTokens.webTopBarHeight,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double barWidth =
                math.min(constraints.maxWidth, AgoraTokens.webSpineMax);
            final double contentWidth =
                barWidth - AgoraTokens.webContentInset * 2;

            return Center(
              child: SizedBox(
                width: barWidth,
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AgoraTokens.webContentInset,
                  ),
                  // A Row reverses in Arabic, so the whole bar mirrors without
                  // any of this being told about direction.
                  child: Row(
                    children: <Widget>[
                      _Wordmark(onTap: () => onSelect(_Destination.discover)),
                      const SizedBox(width: AgoraTokens.s26),
                      Expanded(
                        child: Row(
                          children: <Widget>[
                            Flexible(
                              child: _NavRow(
                                selected: selected,
                                onSelect: onSelect,
                              ),
                            ),
                            const SizedBox(width: AgoraTokens.s22),
                            Expanded(
                              child: _SearchAffordance(
                                selected: selected == _Destination.search,
                                onTap: () => onSelect(_Destination.search),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AgoraTokens.s16),
                      _TrailingControls(
                        selected: selected,
                        onSelect: onSelect,
                        showAccountLabel:
                            contentWidth >= AgoraTokens.webSpineMin,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// "Agora" ([AppConfig.appName]), which is a name and is not translated.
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
          padding: EdgeInsets.all(AgoraTokens.s10),
          // The mark is Latin in both languages: it keeps its Latin size
          // rather than taking the Arabic step down, and it reads
          // left-to-right on a mirrored bar.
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

/// Ranked · Feed · Near me — the spec's three named destinations, 13.5/700
/// with a 3px underline under the selected one.
///
/// Scrollable as a last resort. A destination's name is the one thing in this
/// bar that must never be abbreviated, so when Arabic at a raised text scale
/// asks for more width than the band has, the row scrolls instead of
/// ellipsing "بالقرب مني" or dropping Near me.
class _NavRow extends ConsumerWidget {
  final _Destination selected;
  final ValueChanged<_Destination> onSelect;

  const _NavRow({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Map<_Destination, String> labels = <_Destination, String>{
      _Destination.discover: ref.l((l) => l.navDiscover),
      _Destination.ranked: ref.l((l) => l.navRanked),
      _Destination.feed: ref.l((l) => l.navFeed),
      _Destination.nearMe: ref.l((l) => l.navNearMe),
    };

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const ClampingScrollPhysics(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final MapEntry<_Destination, String> entry in labels.entries)
            _NavLabel(
              label: entry.value,
              selected: selected == entry.key,
              onTap: () => onSelect(entry.key),
            ),
        ],
      ),
    );
  }
}

class _NavLabel extends ConsumerWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavLabel({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final Color color = selected
        ? _selectionColor(theme)
        : theme.colorScheme.onSurface.withOpacity(0.6);

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        // The item sizes to its word: inside the scrollable row its width is
        // unbounded, so the underline is a border on this box rather than a
        // child of a Column — a bare Container in an unbounded row lays out
        // 0 wide, which is an underline nobody would ever see.
        child: Container(
          height: AgoraTokens.webTopBarHeight,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: AgoraTokens.s14),
          decoration: BoxDecoration(
            // The spec's 3px underline, at the foot of the bar so the selected
            // destination is marked by the bar's own edge.
            border: Border(
              bottom: BorderSide(
                color: selected ? _selectionColor(theme) : Colors.transparent,
                width: AgoraTokens.tabUnderline,
              ),
            ),
          ),
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            style:
                ref.localizedStyle(AgoraTokens.title135).copyWith(color: color),
          ),
        ),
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

/// EN · ع · cart · account. Fixed width: this is the cluster the flexible
/// parts of the bar give way to.
class _TrailingControls extends StatelessWidget {
  final _Destination selected;
  final ValueChanged<_Destination> onSelect;
  final bool showAccountLabel;

  const _TrailingControls({
    required this.selected,
    required this.onSelect,
    required this.showAccountLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        const _LanguageToggle(),
        const SizedBox(width: AgoraTokens.s14),
        const _CartButton(),
        const SizedBox(width: AgoraTokens.s14),
        _AccountControl(
          selected: selected == _Destination.account,
          showLabel: showAccountLabel,
          onTap: () => onSelect(_Destination.account),
        ),
      ],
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

/// You — or Business, when the reader owns a store.
///
/// The old bar swapped this label for a store owner and left the destination
/// alone. The destination now follows the word: the user asked for the
/// storefront to be an owner's main profile, so behind "Business" is that
/// owner's own storefront, and behind "You" is the account page, unchanged.
/// [OwnerStorefrontPage] is the single place that branch is made — this
/// control does not know which it opened, and neither shell does.
///
/// Ownership is still [onboardingStateProvider], the app's single source of
/// truth for where a user should be — `dashboardStoreProvider` was considered
/// and rejected for the *label*: it fetches a store row, so it answers "which
/// store" and not "is this reader an owner", and it would make the bar wait on
/// a network read to decide a word. (The page behind the word does read it,
/// because "which store" is precisely the question it has to answer.)
///
/// The unread badge that sat on the old first tab sits here, still keyed on
/// position rather than on the label — the bug that fix was for (a store
/// owner's tab was called "Business Hub", so a label comparison never matched
/// and owners never saw an unread count) is exactly the bug a renamed label
/// would reintroduce.
class _AccountControl extends ConsumerWidget {
  final bool selected;
  final bool showLabel;
  final VoidCallback onTap;

  const _AccountControl({
    required this.selected,
    required this.showLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final bool isStoreOwner = ref.watch(onboardingStateProvider) ==
        AppOnboardingStep.completedStoreOwner;
    final String label =
        isStoreOwner ? ref.l((l) => l.navBusiness) : ref.l((l) => l.navYou);
    final int unread =
        ref.watch(unreadNotificationsCountProvider).valueOrNull ?? 0;

    if (!showLabel) {
      return _BarIconButton(
        icon: isStoreOwner ? Icons.store_rounded : Icons.person_rounded,
        tooltip: label,
        selected: selected,
        badgeCount: unread > 0 ? unread : null,
        onTap: onTap,
      );
    }

    final Color color = selected
        ? _selectionColor(theme)
        : theme.colorScheme.onSurface.withOpacity(0.6);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AgoraTokens.r10),
          child: Container(
            height: AgoraTokens.iconButton34,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AgoraTokens.s10,
            ),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _MaybeBadge(
                  count: unread > 0 ? unread : null,
                  isAccent: false,
                  child: Icon(
                    isStoreOwner ? Icons.store_rounded : Icons.person_rounded,
                    size: AgoraTokens.icon19,
                    color: color,
                  ),
                ),
                const SizedBox(width: AgoraTokens.s10),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.title135)
                      .copyWith(color: color),
                ),
              ],
            ),
          ),
        ),
      ),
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
