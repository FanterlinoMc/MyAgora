// DIRECTION CONTRACT — Search (spec 9a on the phone; the 3b composition on
// desktop, above `AgoraTokens.webBreakpoint`), reached by an icon, not a tab.
//
// THE JOB (9a): show the goods. A shopper who has typed a query wants to
//   compare things they might buy. Search is not where the ranking lives, so
//   nothing on this screen names a rank, a tier, a score, a movement or a
//   promoted store — the 1c/3b "Best ranked" order, promoted strip, store
//   standing filter and rank lines are gone, and must not come back as a
//   different ornament.
// PHONE (424 × 764): search bar row · Products | Stores · "{n} items" with the
//   sort chip and the filter button · a two-column grid of product cards.
// DESKTOP: 3b's header, persistent filter rail and 4-up grid, under the same
//   rules — same sort set and default, same card content at 186.
// HONESTY: the count is the length of the list on screen ("30+" while the
//   server has another page; pages load as the shopper nears the end, with a
//   loading row, a retry on a failed page, and an end line). The Stores half
//   says when its list may be incomplete. A discount badge appears only when the product
//   record carries a higher original price. "Closest" is offered only with a
//   location signal. The Products | Stores split is kept from 1c (9a is
//   silent on it), without ornament.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/supabase/database/repositories/store_repository.dart'
    show OpenNowUnsupportedException;
import 'components/product_grid.dart' show searchGridColumns;
import 'components/search_filter_bar.dart';
import 'components/search_filter_rail.dart';
import 'components/search_header.dart';
import 'components/search_result_card.dart';
import 'components/store_results.dart';
import 'search_providers.dart';

/// How wide a store row is allowed to get on desktop: a list of single lines
/// keeps a measure rather than the full results column.
const double _storeListMeasure = 720;

/// Spec 9a: "gap: 16px 14px".
const double _phoneRowGap = 16;
const double _phoneColumnGap = 14;

/// Spec 9a draws the photograph at 186 on the phone; 3b drew it at 186 on
/// desktop.
const double _mediaHeight = AgoraTokens.productMedia186;

/// The meta row's controls are painted about 31 high inside a 44 tap area.
/// The extra (44 − 31) / 2 above and below is taken back out of the spacing
/// around the row, so the painted boxes sit where 9a puts them.
const double _metaHitSlack = (kSearchHitTarget - 31) / 2;

class DiscoveryPage extends ConsumerStatefulWidget {
  const DiscoveryPage({super.key});

  @override
  ConsumerState<DiscoveryPage> createState() => _DiscoveryPageState();
}

/// Everything the two compositions need to know about the current results,
/// read once in `build`.
class _SearchView {
  final SearchSegment segment;

  /// The Products half in the chip's order, or null until page 1 loaded.
  final List<Map<String, dynamic>>? products;

  /// The Stores half, or null until page 1 loaded.
  final List<SearchStoreResult>? stores;

  final SearchResultsState<Map<String, dynamic>> productPages;
  final SearchResultsState<SearchStoreResult> storePages;
  final bool filtersSet;
  final String query;

  /// The Stores half is filtered to stores open now (Wave B).
  final bool openNowActive;

  const _SearchView({
    required this.segment,
    required this.products,
    required this.stores,
    required this.productPages,
    required this.storePages,
    required this.filtersSet,
    required this.query,
    required this.openNowActive,
  });

  /// The paging state of the half on screen.
  SearchResultsState<Object?> get pages =>
      segment == SearchSegment.products ? productPages : storePages;

  /// Page 1 of the half on screen failed. The halves load independently, so
  /// a failure in the hidden half does not blank the one being read.
  ///
  /// A refusal for a missing `is_open_now` column is not a failure: the page
  /// turns the filter off and the half reloads without it, so it reads as
  /// loading for the frame in between.
  bool get failed =>
      pages.firstError != null &&
      pages.firstError is! OpenNowUnsupportedException;

  bool get loading =>
      !failed &&
      (segment == SearchSegment.products ? products == null : stores == null);

  int? get _visibleCount => segment == SearchSegment.products
      ? products?.length
      : stores?.length;

  /// 9a: "the meta row shows no count until it is known", and no results
  /// "hide the sort chip and the count".
  int? get metaCount {
    if (failed || loading) return null;
    final count = _visibleCount;
    return (count ?? 0) > 0 ? count : null;
  }

  /// "{n}+" while the server has another page of the half on screen.
  bool get metaCountAtLimit => pages.hasMore;

  /// The sort orders products; it has nothing to say about the Stores half.
  bool get showSort =>
      segment == SearchSegment.products &&
      !failed &&
      (loading || (products?.isNotEmpty ?? false));
}

class _DiscoveryPageState extends ConsumerState<DiscoveryPage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // The query outlives the screen — it is provider state, not field
      // state — so re-entering search shows what was last searched for.
      _searchController.text = ref.read(discoverySearchQueryProvider);
      // 9a's default order is Cheapest first. The chip's own state already
      // defaults to it, and the pages take their sort from the chip
      // (`searchProductPagesProvider`); the global sort token defaults to
      // `newest`, so it is brought into line for any other reader of it.
      setSearchOrder(ref, ref.read(searchOrderProvider));
      setState(() {});
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        ref.read(discoverySearchQueryProvider.notifier).state = value;
      }
    });
    // Rebuilds for the clear button alone; the query itself is debounced.
    setState(() {});
  }

  /// 9a: `close` clears the query and returns to the pre-typing state. It
  /// does not dismiss the screen.
  void _clearQuery() {
    _debounce?.cancel();
    _searchController.clear();
    ref.read(discoverySearchQueryProvider.notifier).state = '';
    setState(() {});
  }

  /// Page 1 again, for whichever half failed. A half that loaded is left as
  /// it is.
  void _retry() {
    if (ref.read(searchProductPagesProvider).firstError != null) {
      ref.read(searchProductPagesProvider.notifier).retry();
    }
    if (ref.read(searchStorePagesProvider).firstError != null) {
      ref.read(searchStorePagesProvider.notifier).retry();
    }
  }

  @override
  Widget build(BuildContext context) {
    // A Closest pick cannot outlive the location signal behind it. The chip
    // already falls back to Cheapest (`effectiveSearchOrderProvider`); this
    // makes the fallback the stored choice too, so a location granted later
    // does not silently re-sort the grid.
    ref.listen<bool>(searchHasLocationProvider, (previous, next) {
      if (!next && ref.read(searchOrderProvider) == SearchOrder.closest) {
        setSearchOrder(ref, SearchOrder.cheapest);
      }
    });

    // Open now was sent but the database has no `is_open_now` column (the
    // probe said yes, or a deploy rolled back): turn the filter off, hide it,
    // and let the Stores half reload without it. Either page can report it.
    ref.listen<SearchResultsState<SearchStoreResult>>(
      searchStorePagesProvider,
      (previous, next) {
        if (next.firstError is OpenNowUnsupportedException ||
            next.moreError is OpenNowUnsupportedException) {
          refuseSearchOpenNow(ref);
        }
      },
    );

    final productPages = ref.watch(searchProductPagesProvider);
    final storePages = ref.watch(searchStorePagesProvider);

    final view = _SearchView(
      segment: ref.watch(searchSegmentProvider),
      products: ref.watch(searchProductResultsProvider),
      stores: storePages.loaded,
      productPages: productPages,
      storePages: storePages,
      filtersSet: ref.watch(searchFiltersSetProvider),
      query: ref.watch(discoverySearchQueryProvider).trim(),
      openNowActive: ref.watch(searchOpenNowActiveProvider),
    );

    if (AgoraTokens.isWeb(context)) return _desktop(view);

    final colorScheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      // The keyboard must not resize the results out from under the header.
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _QueryRow(
              controller: _searchController,
              onChanged: _onQueryChanged,
              onClear: _clearQuery,
            ),
            const Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                AgoraTokens.mobilePageInset,
                14,
                AgoraTokens.mobilePageInset,
                0,
              ),
              child: SearchSegments(),
            ),
            Padding(
              // 9a: "padding 14 18 0". The filter button's 44 target is 4
              // wider than its 36 box on each side, so the trailing inset
              // gives those 4 back and the box still ends at 18.
              padding: const EdgeInsetsDirectional.fromSTEB(
                AgoraTokens.mobilePageInset,
                14 - _metaHitSlack,
                AgoraTokens.mobilePageInset - (kSearchHitTarget - 36) / 2,
                0,
              ),
              child: _MetaRow(view: view),
            ),
            Expanded(
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                // Tapping a result while the keyboard is up should open it,
                // not eat the tap dismissing the keyboard.
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: _results(
                  context,
                  view,
                  web: false,
                  bottomInset: bottomInset,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Screen 3b's composition: a persistent rail of filters beside a results
  /// column, under 9a's rules.
  ///
  /// The field is drawn here, at the head of the results column, so the page
  /// also works as the standalone `/SearchScreen` route with no shell above it.
  Widget _desktop(_SearchView view) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AgoraTokens.webSpineMax),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AgoraTokens.webContentInset,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // A Row reverses in Arabic, so the rail moves to the right
                  // of the grid without being told about direction.
                  const SearchFilterRail(),
                  const SizedBox(width: AgoraTokens.webColumnGap),
                  Expanded(
                    // The column count is a function of the width left after
                    // the rail, which `MediaQuery` cannot report.
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        return CustomScrollView(
                          physics: const BouncingScrollPhysics(),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          slivers: <Widget>[
                            SliverToBoxAdapter(
                              child: _DesktopHeader(
                                view: view,
                                controller: _searchController,
                                onQueryChanged: _onQueryChanged,
                                onClearQuery: _clearQuery,
                              ),
                            ),
                            ..._results(
                              context,
                              view,
                              web: true,
                              gridWidth: constraints.maxWidth,
                            ),
                          ],
                        );
                      },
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

  /// The result slivers, in whichever composition is on screen.
  ///
  /// Reads no providers itself — everything it needs arrives in [view] — so
  /// it is safe to call from the desktop `LayoutBuilder`.
  List<Widget> _results(
    BuildContext context,
    _SearchView view, {
    required bool web,
    double gridWidth = 0,
    double bottomInset = 0,
  }) {
    final l10n = AppLocalizations.of(context)!;

    final columns =
        web ? searchGridColumns(gridWidth) : AgoraTokens.mobileGridColumns;
    final rowGap = web ? AgoraTokens.webGridGap : _phoneRowGap;
    final columnGap = web ? AgoraTokens.webGridGap : _phoneColumnGap;
    final EdgeInsetsGeometry gridPadding = web
        ? const EdgeInsetsDirectional.only(bottom: AgoraTokens.s26)
        // 9a: "padding 18 18 0", less the meta row's hit-area slack.
        : EdgeInsetsDirectional.fromSTEB(
            AgoraTokens.mobilePageInset,
            AgoraTokens.s18 - _metaHitSlack,
            AgoraTokens.mobilePageInset,
            AgoraTokens.s26 + bottomInset,
          );

    if (view.failed) {
      return <Widget>[
        _message(
          context,
          title: l10n.searchGridOfflineTitle,
          actions: <Widget>[
            _TextAction(label: l10n.searchGridTryAgain, onTap: _retry),
          ],
        ),
      ];
    }

    if (view.loading) {
      if (view.segment == SearchSegment.products) {
        // 9a: "the grid renders 4 skeleton cards at the same geometry".
        return <Widget>[
          SearchResultsGrid(
            itemCount: 4,
            columns: columns,
            rowGap: rowGap,
            columnGap: columnGap,
            padding: gridPadding,
            itemBuilder: (context, index) =>
                const SearchResultCardSkeleton(mediaHeight: _mediaHeight),
          ),
        ];
      }
      return <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: CircularProgressIndicator(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      ];
    }

    // The two halves page independently, so the other half may still be
    // loading or may have failed: null. Only a loaded half is ever offered as
    // the way on, or quoted as having matched nothing.
    final otherProducts = view.products;
    final otherStores = view.stores;
    final nothingTitle = view.query.isEmpty
        ? l10n.searchNothingTitle
        : l10n.searchGridNothingMatched(view.query);
    final clearFilters = view.filtersSet
        ? _TextAction(
            label: l10n.searchGridClearFilters,
            onTap: () => clearSearchFilters(ref),
          )
        : null;
    final footerInset = web ? 0.0 : AgoraTokens.mobilePageInset;
    final footerBottom = AgoraTokens.s26 + bottomInset;

    if (view.segment == SearchSegment.stores) {
      final storeList = view.stores!;
      if (storeList.isEmpty && view.openNowActive) {
        // Wave B: Open now emptied the list. Only stores that list their
        // hours can be "open now", and the rest were left out rather than
        // judged closed, so the copy names the filter and never says the
        // other stores are closed. Turning the filter off is the way on.
        return <Widget>[
          _message(
            context,
            title: l10n.searchOpenNowEmptyTitle,
            // The filter's own note: stores without listed hours were left
            // out. (`nearMeOpenNowEmpty` is not reused: it claims no shop at
            // all is open, which is false once a query or city narrows this.)
            body: l10n.searchOpenNowNote,
            actions: <Widget>[
              _TextAction(
                label: l10n.searchOpenNowTurnOff,
                onTap: () =>
                    ref.read(searchOpenNowOnlyProvider.notifier).state = false,
              ),
            ],
          ),
        ];
      }
      if (storeList.isEmpty) {
        final productsMatch =
            otherProducts != null && otherProducts.isNotEmpty;
        final nothingAtAll = otherProducts != null && otherProducts.isEmpty;
        return <Widget>[
          _message(
            context,
            title: nothingAtAll ? nothingTitle : l10n.searchNoStoresTitle,
            body: nothingAtAll
                ? l10n.searchGridNothingBody
                : (productsMatch ? l10n.searchNoStoresBody : null),
            actions: <Widget>[
              if (clearFilters != null) clearFilters,
              if (productsMatch)
                _TextAction(
                  label: l10n.searchSegmentProducts,
                  onTap: () => ref.read(searchSegmentProvider.notifier).state =
                      SearchSegment.products,
                ),
            ],
          ),
        ];
      }

      return <Widget>[
        // Too many selling stores to name in one request, or a product scan
        // that stopped at its cap: say the list may be missing some.
        if (view.storePages.partial)
          SliverToBoxAdapter(
            child: _measure(
              web: web,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AgoraTokens.mobilePageInset,
                  AgoraTokens.s10,
                  AgoraTokens.mobilePageInset,
                  AgoraTokens.s10,
                ),
                child: Text(
                  l10n.searchStoresMayBeIncomplete,
                  style: AgoraTokens.localized(context, _messageBodyStyle)
                      .copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              // Two children per store: the rule and the row. The rule is
              // skipped before the first so the list does not open with one.
              final storeIndex = index ~/ 2;
              if (index.isOdd) {
                return _measure(
                  web: web,
                  child: StoreResultRow(result: storeList[storeIndex]),
                );
              }
              if (index == 0) return const SizedBox.shrink();
              return _measure(
                web: web,
                child: Divider(
                  height: AgoraTokens.hairlineWidth,
                  thickness: AgoraTokens.hairlineWidth,
                  color: Theme.of(context).colorScheme.outlineVariant,
                  indent: AgoraTokens.mobilePageInset,
                  endIndent: AgoraTokens.mobilePageInset,
                ),
              );
            },
            childCount: storeList.length * 2,
          ),
        ),
        _PagingFooter(
          pages: view.storePages,
          onLoadMore: () =>
              ref.read(searchStorePagesProvider.notifier).loadMore(),
          horizontal: footerInset,
          bottom: footerBottom,
        ),
      ];
    }

    final productList = view.products!;
    if (productList.isEmpty) {
      // 9a: "Nothing matched “{query}”" — plus "Clear filters" when a filter
      // is what emptied it. The Stores half is offered when it has something.
      return <Widget>[
        _message(
          context,
          title: nothingTitle,
          body: l10n.searchGridNothingBody,
          actions: <Widget>[
            if (clearFilters != null) clearFilters,
            if (otherStores != null && otherStores.isNotEmpty)
              _TextAction(
                label: l10n.searchSegmentStores,
                onTap: () => ref.read(searchSegmentProvider.notifier).state =
                    SearchSegment.stores,
              ),
          ],
        ),
      ];
    }

    return <Widget>[
      SearchResultsGrid(
        itemCount: productList.length,
        columns: columns,
        rowGap: rowGap,
        columnGap: columnGap,
        // The footer below carries the bottom space.
        padding: web
            ? EdgeInsets.zero
            : const EdgeInsetsDirectional.fromSTEB(
                AgoraTokens.mobilePageInset,
                AgoraTokens.s18 - _metaHitSlack,
                AgoraTokens.mobilePageInset,
                0,
              ),
        itemBuilder: (context, index) {
          final data = productList[index];
          return SearchResultCard(
            data: data,
            mediaHeight: _mediaHeight,
            onTap: () => openSearchProduct(context, ref, data),
          );
        },
      ),
      _PagingFooter(
        pages: view.productPages,
        onLoadMore: () =>
            ref.read(searchProductPagesProvider.notifier).loadMore(),
        horizontal: footerInset,
        bottom: footerBottom,
      ),
    ];
  }

  /// Holds a line of text to a readable measure on desktop, and does nothing
  /// at phone width, where the frame is already the measure.
  Widget _measure({required bool web, required Widget child}) {
    if (!web) return child;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _storeListMeasure),
        child: child,
      ),
    );
  }

  // Redesign `.sr-msg__title`: the heading face at semibold.
  static const TextStyle _messageTitleStyle = TextStyle(
    fontFamily: AgoraTokens.headingFamily,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 1.35,
  );
  static const TextStyle _messageBodyStyle =
      TextStyle(fontSize: 12.5, fontWeight: FontWeight.w400, height: 1.5);

  /// 9a's centred state block: title `600 15/1.35 ink`, body `400 12.5/1.5
  /// ink-dim`, then accent text buttons.
  Widget _message(
    BuildContext context, {
    required String title,
    String? body,
    List<Widget> actions = const <Widget>[],
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AgoraTokens.s26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                title,
                textAlign: TextAlign.center,
                style: AgoraTokens.localized(context, _messageTitleStyle)
                    .copyWith(color: colorScheme.onSurface),
              ),
              if (body != null) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  body,
                  textAlign: TextAlign.center,
                  style: AgoraTokens.localized(context, _messageBodyStyle)
                      .copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
              if (actions.isNotEmpty) ...<Widget>[
                const SizedBox(height: AgoraTokens.s10),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: actions,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 9a's "Result meta + controls row": "{n} items" · spacer · sort chip ·
/// filter button.
class _MetaRow extends StatelessWidget {
  final _SearchView view;

  const _MetaRow({required this.view});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // The chip may take what is left after the filter button and a
        // minimum for the count; past that its label ellipsises, so a long
        // Arabic label at a large text scale cannot overflow the row.
        final chipMax = math.max(
          kSearchHitTarget,
          constraints.maxWidth - kSearchHitTarget - 12 - 64,
        );

        return Row(
          children: <Widget>[
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: SearchResultCount(
                  count: view.metaCount,
                  segment: view.segment,
                  atLimit: view.metaCountAtLimit,
                ),
              ),
            ),
            if (view.showSort) ...<Widget>[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: chipMax),
                child: const SearchSortChip(),
              ),
              // 9a's gap is 8; the button's 44 target already adds 4 of it.
              const SizedBox(width: 4),
            ],
            const SearchFilterButton(),
          ],
        );
      },
    );
  }
}

/// The query, what it returned, and how it is ordered — 3b's header under 9a's
/// rules: a count of what is on screen, and no rank.
class _DesktopHeader extends ConsumerWidget {
  final _SearchView view;
  final TextEditingController controller;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClearQuery;

  const _DesktopHeader({
    required this.view,
    required this.controller,
    required this.onQueryChanged,
    required this.onClearQuery,
  });

  /// The tray is one item in a header row here, not a band across the page.
  static const double _trayWidth = 320;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    // The committed query, not the controller's text: the heading names the
    // search the results below it were computed for.
    final query = view.query;

    return Padding(
      padding: const EdgeInsetsDirectional.only(
        top: AgoraTokens.s18,
        bottom: AgoraTokens.s18,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              // Only when there is somewhere to go back to. Inside the web
              // shell this page is a tab and there is not.
              if (context.canPop()) ...<Widget>[
                _BackArrow(onTap: () => context.pop()),
                const SizedBox(width: AgoraTokens.s10),
              ],
              ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AgoraTokens.searchFieldWebMaxWidth,
                ),
                child: SearchQueryField(
                  controller: controller,
                  onChanged: onQueryChanged,
                  onClear: onClearQuery,
                  minHeight: AgoraTokens.searchFieldWeb,
                  radius: AgoraTokens.searchFieldWeb / 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: AgoraTokens.s22),
          Text(
            query.isEmpty
                ? l10n.searchAllResultsHeading
                : l10n.searchQueryHeading(query),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.title28)
                .copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          ConstrainedBox(
            // Holds the line while the count is unknown, so the header does
            // not jump when it lands.
            constraints: BoxConstraints(
              minHeight: MediaQuery.textScalerOf(context).scale(12.5),
            ),
            child: SearchResultCount(
              count: view.metaCount,
              segment: view.segment,
              atLimit: view.metaCountAtLimit,
            ),
          ),
          const SizedBox(height: AgoraTokens.s16),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: kSearchHitTarget),
            child: Row(
              children: <Widget>[
                const SizedBox(width: _trayWidth, child: SearchSegments()),
                const Spacer(),
                if (view.showSort) const SearchSortChip(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Spec 9a: "Back: arrow_back, Filled, 22px, ink" — the glyph alone, in a
/// 44 × 44 target.
class _BackArrow extends StatelessWidget {
  final VoidCallback onTap;

  const _BackArrow({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Tooltip(
      message: l10n.back,
      child: Semantics(
        button: true,
        label: l10n.back,
        excludeSemantics: true,
        child: InkResponse(
          onTap: onTap,
          radius: kSearchHitTarget / 2,
          child: SizedBox(
            width: kSearchHitTarget,
            height: kSearchHitTarget,
            child: Icon(
              // `Icons.arrow_back` declares `matchTextDirection`, so it
              // mirrors in Arabic.
              Icons.arrow_back,
              size: AgoraTokens.icon22,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _TextAction extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _TextAction({required this.label, required this.onTap});

  static const TextStyle _style =
      TextStyle(fontSize: 13, fontWeight: FontWeight.w600, height: 1.3);

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.primary,
        minimumSize: const Size(kSearchHitTarget, kSearchHitTarget),
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r12),
        ),
      ),
      child: Text(label, style: AgoraTokens.localized(context, _style)),
    );
  }
}

/// The row under the last result (feature 8): a spinner while the next page
/// loads, a sentence and "Try again" when that page failed, or a quiet end
/// line once more than one page was shown and the server has no more. It also
/// carries the list's bottom space.
///
/// A one-child `SliverList`, never a `SliverToBoxAdapter`: a list builds its
/// child only when it comes within the scroll view's cache extent of the
/// viewport, so the next page is requested as the shopper nears the end of
/// the list, not the moment the page opens. The end line waits for a second
/// page on purpose: under a short single page it would say nothing the
/// shopper cannot see.
class _PagingFooter extends StatelessWidget {
  final SearchResultsState<Object?> pages;
  final VoidCallback onLoadMore;
  final double horizontal;
  final double bottom;

  const _PagingFooter({
    required this.pages,
    required this.onLoadMore,
    required this.horizontal,
    required this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, _) => _PagingFooterRow(
          pages: pages,
          onLoadMore: onLoadMore,
          horizontal: horizontal,
          bottom: bottom,
        ),
        childCount: 1,
      ),
    );
  }
}

class _PagingFooterRow extends StatefulWidget {
  final SearchResultsState<Object?> pages;
  final VoidCallback onLoadMore;
  final double horizontal;
  final double bottom;

  const _PagingFooterRow({
    required this.pages,
    required this.onLoadMore,
    required this.horizontal,
    required this.bottom,
  });

  @override
  State<_PagingFooterRow> createState() => _PagingFooterRowState();
}

class _PagingFooterRowState extends State<_PagingFooterRow> {
  static const TextStyle _style =
      TextStyle(fontSize: 12.5, fontWeight: FontWeight.w400, height: 1.5);

  @override
  void initState() {
    super.initState();
    _maybeLoadMore();
  }

  @override
  void didUpdateWidget(covariant _PagingFooterRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    _maybeLoadMore();
  }

  /// Asks for the next page while this row is built and nothing is in
  /// flight. Never after a failed page: that waits for "Try again", so a
  /// failing request is not repeated on every rebuild. The pager ignores a
  /// request while one is already running.
  void _maybeLoadMore() {
    final pages = widget.pages;
    if (!pages.hasMore ||
        pages.loadingFirst ||
        pages.loadingMore ||
        pages.moreError != null) {
      return;
    }
    // After this frame: the request changes provider state, which may not
    // happen while the tree is building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onLoadMore();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final pages = widget.pages;
    final style = AgoraTokens.localized(context, _style)
        .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

    final Widget? child;
    if (pages.moreError != null) {
      child = Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            l10n.searchLoadMoreFailed,
            textAlign: TextAlign.center,
            style: style,
          ),
          const SizedBox(height: 4),
          _TextAction(label: l10n.searchGridTryAgain, onTap: widget.onLoadMore),
        ],
      );
    } else if (pages.hasMore) {
      child = SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: Theme.of(context).colorScheme.primary,
          semanticsLabel: l10n.loading,
        ),
      );
    } else if (pages.pagedPastFirst) {
      child = Text(
        l10n.searchEndOfResults,
        textAlign: TextAlign.center,
        style: style,
      );
    } else {
      child = null;
    }

    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        widget.horizontal,
        child == null ? 0 : AgoraTokens.s18,
        widget.horizontal,
        widget.bottom,
      ),
      child: child == null ? const SizedBox.shrink() : Center(child: child),
    );
  }
}

/// 9a's search bar row — "padding 18 18 0, gap 11": the back arrow and the
/// field.
///
/// The arrow's 44 target is 22 wider than its glyph, 11 on each side. The
/// leading inset gives the first 11 back so the glyph starts at 18, and the
/// trailing 11 *is* the spec's gap to the field.
///
/// Drawn unconditionally, like 1c's: `/SearchScreen` is a public route, so a
/// visitor can land here with nothing to pop, and the arrow then goes home.
class _QueryRow extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _QueryRow({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset - (kSearchHitTarget - AgoraTokens.icon22) / 2,
        AgoraTokens.s18,
        AgoraTokens.mobilePageInset,
        0,
      ),
      child: Row(
        children: <Widget>[
          _BackArrow(
            onTap: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/');
              }
            },
          ),
          Expanded(
            child: SearchQueryField(
              controller: controller,
              onChanged: onChanged,
              onClear: onClear,
            ),
          ),
        ],
      ),
    );
  }
}
