// DIRECTION CONTRACT — Search (specs 1c mobile, 3b desktop), reached by an
// icon, not a tab
//
// 3b: the same search at 1440. The accordion becomes a persistent 264 rail,
//   because the one thing desktop width buys is being able to see the state of
//   every filter without opening anything — including two the mobile chip row
//   has no space for: a category list carrying the count each choice would
//   return, and store standing, which is this app's own claim used as a
//   filter. The grid goes 4-up on a 186 photograph and the promoted store
//   spans it. Where a filter has nothing to filter — service, which the
//   repository pins to DELIVERY, and standing against a database where nothing
//   writes ranking scores — the rail states the fact rather than offering a
//   control that would silently empty the grid.
//
// THESIS: A search returns two different kinds of thing and the old screen
//   mixed them. Here they are two halves that never touch, each wearing its
//   own live count, so the question "which am I looking at" is answered before
//   it is asked. Every product carries the rank of the store selling it, and
//   the best-ranked matching store is promoted to its own strip — because
//   "what can I buy" and "who should I buy from" are different questions and
//   this app has an opinion about the second one.
// OWN-WORLD: Accent #4FB8F0 and navy #0D2136 from AgoraTokens; hairlines, no
//   shadows, radius off the 9/11/13/16/18 scale. The promoted strip is navy in
//   both themes, the same signage treatment the Ranked board's #1 gets: it is
//   the one surface here making a claim rather than listing a match.
// STORY: The shopper types two words, sees 128 products and 24 stores, learns
//   which store is winning for those words, and either opens it or buys from
//   the grid knowing who they are buying from.
// FIRST VIEWPORT (424 × 764): field, the counts, the chips, the ordering, the
//   promoted store, then the grid. The strip is above the grid, not below it —
//   under 128 results it would never be seen, and it is the answer to the
//   question the grid cannot answer.
// HONESTY: The counts are lengths of the lists they label, and a result set
//   that hit the query ceiling renders "200+" rather than a number that
//   quietly stopped counting. There is one definition of "store" on this
//   screen and one number for it. An unranked store shows no rank rather than
//   a "#—", and it is never dropped from the results for lacking one.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Widgets/design_tokens.dart';
import '../../../helpers/localization_helper.dart';
import '../../../helpers/streams_providers.dart';
import '../../../l10n/app_localizations.dart';
import 'components/product_grid.dart';
import 'components/search_filter_bar.dart';
import 'components/search_filter_rail.dart';
import 'components/search_header.dart';
import 'components/store_results.dart';
import 'search_providers.dart';

/// How wide a store row is allowed to get on desktop.
///
/// The Stores half is a list of single lines, not a grid: at the full 1022 of
/// the results column the rating would sit a hand's width from the name it
/// scores. The products grid keeps the whole column; this list keeps a
/// measure.
const double _storeListMeasure = 720;

class DiscoveryPage extends ConsumerStatefulWidget {
  const DiscoveryPage({super.key});

  @override
  ConsumerState<DiscoveryPage> createState() => _DiscoveryPageState();
}

class _DiscoveryPageState extends ConsumerState<DiscoveryPage> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    // The query outlives the screen — it is provider state, not field state —
    // so re-entering search shows what was last searched for.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _searchController.text = ref.read(discoverySearchQueryProvider);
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

  void _clearQuery() {
    _debounce?.cancel();
    _searchController.clear();
    ref.read(discoverySearchQueryProvider.notifier).state = '';
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final segment = ref.watch(searchSegmentProvider);
    final productsAsync = ref.watch(searchProductResultsProvider);
    final storesAsync = ref.watch(searchStoreResultsProvider);
    final promoted = ref.watch(promotedSearchStoreProvider);

    final products = productsAsync.valueOrNull;
    final stores = storesAsync.valueOrNull;
    // Reported by the query that did the truncating, not inferred from the
    // length of what survived the filters after it.
    final productsAtLimit = ref.watch(searchProductsTruncatedProvider);

    final bandHeight = searchSegmentsBandHeight(context);

    if (AgoraTokens.isWeb(context)) {
      return _desktop(
        segment: segment,
        products: products,
        stores: stores,
        promoted: promoted,
        productsAtLimit: productsAtLimit,
        loading: products == null || stores == null,
        failed: storesAsync.hasError,
      );
    }

    return Scaffold(
      backgroundColor: colorScheme.surface,
      // The keyboard must not resize the results out from under the counts;
      // the field sits at the top and the list scrolls behind it.
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          // Tapping a result while the keyboard is up should open it, not
          // eat the tap dismissing the keyboard.
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: <Widget>[
            SliverToBoxAdapter(
                child: _QueryRow(
              controller: _searchController,
              onChanged: _onQueryChanged,
              onClear: _clearQuery,
            )),
            SliverPersistentHeader(
              pinned: true,
              delegate: SearchSegmentsHeaderDelegate(
                extent: bandHeight,
                child: SearchSegments(
                  productCount: products?.length,
                  storeCount: stores?.length,
                  productsAtLimit: productsAtLimit,
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SearchFilterBar()),
            SliverToBoxAdapter(
              // The same two numbers the segments carry, formatted by the same
              // function. There is one product count and one store count on
              // this screen, and no third definition of either.
              child: SearchSummaryRow(
                products: searchCountLabel(
                  products?.length,
                  atLimit: productsAtLimit,
                ),
                stores: searchCountLabel(stores?.length),
              ),
            ),
            ..._results(
              segment: segment,
              products: products,
              stores: stores,
              promoted: promoted,
              loading: products == null || stores == null,
              failed: storesAsync.hasError,
            ),
          ],
        ),
      ),
    );
  }

  /// Screen 3b — the same search, composed for 1440×900.
  ///
  /// Two scrollables side by side: a persistent rail of filters and a results
  /// column. That is the whole argument of the screen — at 424 the filters
  /// have to collapse into a chip row and a sheet because the frame cannot
  /// spend 264 on controls, and at 1440 it can, so the state of every filter
  /// is readable without opening anything.
  ///
  /// The top bar the spec draws above this ("myagoraz · Ranked · Feed · Near
  /// me · search · EN · ع") belongs to the web shell, `lib/Widgets/tab.dart`,
  /// which screen work does not edit. The field is drawn here instead, at the
  /// head of the results column, so the page also works as the standalone
  /// `/SearchScreen` route that has no shell above it.
  Widget _desktop({
    required SearchSegment segment,
    required List<Map<String, dynamic>>? products,
    required List<SearchStoreResult>? stores,
    required SearchStoreResult? promoted,
    required bool productsAtLimit,
    required bool loading,
    required bool failed,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            // The spine. Beyond it the rail would drift away from the grid it
            // filters and the four columns would stretch into billboards.
            constraints:
                const BoxConstraints(maxWidth: AgoraTokens.webSpineMax),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AgoraTokens.webContentInset,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // A Row reverses in Arabic, so the rail and its divider move
                  // to the right of the grid without any of this being told
                  // about direction.
                  const SearchFilterRail(),
                  const SizedBox(width: AgoraTokens.webColumnGap),
                  Expanded(
                    child: _DesktopResults(
                      segment: segment,
                      products: products,
                      stores: stores,
                      promoted: promoted,
                      productsAtLimit: productsAtLimit,
                      loading: loading,
                      failed: failed,
                      controller: _searchController,
                      onQueryChanged: _onQueryChanged,
                      onClearQuery: _clearQuery,
                      results: _results,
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
  /// [gridWidth] is the measured width of the results column and is non-null
  /// only on the desktop composition — it is both the switch between the two
  /// and the number the column count is derived from, so a desktop grid can
  /// never be drawn without having measured the space it is drawn into.
  List<Widget> _results({
    required SearchSegment segment,
    required List<Map<String, dynamic>>? products,
    required List<SearchStoreResult>? stores,
    required SearchStoreResult? promoted,
    required bool loading,
    required bool failed,
    double? gridWidth,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final web = gridWidth != null;

    if (failed) {
      return <Widget>[
        _message(title: l10n.searchResultsUnavailable, body: null),
      ];
    }
    if (loading) {
      return const <Widget>[
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }

    final productList = products!;
    final storeList = stores!;

    if (segment == SearchSegment.stores) {
      if (storeList.isEmpty) {
        return <Widget>[
          productList.isEmpty
              ? _message(
                  title: l10n.searchNothingTitle,
                  body: l10n.searchNothingBody,
                )
              : _message(
                  title: l10n.searchNoStoresTitle,
                  body: l10n.searchNoStoresBody,
                  switchTo: SearchSegment.products,
                  switchLabel: l10n.searchSegmentProducts,
                ),
        ];
      }

      return <Widget>[
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              // Two children per store: the rule and the row. The rule is
              // skipped before the first so the list does not open with one.
              final storeIndex = index ~/ 2;
              if (index.isOdd) {
                // A store row is a line of text beside a 42px mark. Left to
                // fill 1086 it would strand the rating a screen away from the
                // name it belongs to, so on desktop it keeps a measure and
                // the column's own edge holds the rest.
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
                  color: AgoraTokens.hairlineOn(context),
                  // Matches the row's own horizontal padding at both widths,
                  // so the rule starts where the logo above it does.
                  indent: AgoraTokens.mobilePageInset,
                  endIndent: AgoraTokens.mobilePageInset,
                ),
              );
            },
            childCount: storeList.length * 2,
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: AgoraTokens.s26)),
      ];
    }

    if (productList.isEmpty) {
      return <Widget>[
        if (promoted != null) _promoted(promoted, web: web),
        storeList.isEmpty
            ? _message(
                title: l10n.searchNothingTitle,
                body: l10n.searchNothingBody,
              )
            : _message(
                title: l10n.searchNoProductsTitle,
                body: l10n.searchNoProductsBody,
                switchTo: SearchSegment.stores,
                switchLabel: l10n.searchSegmentStores,
              ),
      ];
    }

    return <Widget>[
      if (promoted != null) _promoted(promoted, web: web),
      if (web)
        SearchProductGrid(
          products: productList,
          // Spec 3b: "Grid 4-col gap 18 · card r16 · media 186 h". The count
          // is derived from the width actually available rather than fixed at
          // four — see `searchGridColumns`.
          columns: searchGridColumns(gridWidth),
          gap: AgoraTokens.webGridGap,
          mediaHeight: AgoraTokens.productMedia186,
          // The results column already sits inside the spine's inset; a
          // second one here would pull the grid off the banner's edge.
          padding: const EdgeInsetsDirectional.only(bottom: AgoraTokens.s26),
        )
      else
        SearchProductGrid(products: productList),
    ];
  }

  /// The promoted store, in the shape the width allows — spec 3b: "the
  /// promoted store banner spans the grid".
  Widget _promoted(SearchStoreResult promoted, {required bool web}) {
    return SliverToBoxAdapter(
      child: web
          ? Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: AgoraTokens.s18,
              ),
              child: PromotedStoreBanner(result: promoted),
            )
          : PromotedStoreStrip(result: promoted),
    );
  }

  /// Holds a line of text to a readable measure on desktop, and does nothing
  /// at mobile width, where the frame is already the measure.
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

  /// An empty state that points at the other half.
  ///
  /// This is the split earning its keep: "no products" is only half an answer
  /// when five stores matched the same words, and the button below the
  /// sentence is how the shopper gets to them.
  Widget _message({
    required String title,
    required String? body,
    SearchSegment? switchTo,
    String? switchLabel,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        padding: const EdgeInsets.all(AgoraTokens.s26),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: ref
                  .localizedStyle(AgoraTokens.title17)
                  .copyWith(color: colorScheme.onSurface),
            ),
            if (body != null) ...<Widget>[
              const SizedBox(height: 6),
              Text(
                body,
                style: ref
                    .localizedStyle(AgoraTokens.body135)
                    .copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ],
            if (switchTo != null && switchLabel != null) ...<Widget>[
              const SizedBox(height: AgoraTokens.s16),
              _SwitchSegmentButton(
                segment: switchTo,
                label: switchLabel,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// [_DiscoveryPageState._results], passed down so the desktop column can call
/// it with a width it has measured rather than one it has assumed.
typedef _ResultsBuilder = List<Widget> Function({
  required SearchSegment segment,
  required List<Map<String, dynamic>>? products,
  required List<SearchStoreResult>? stores,
  required SearchStoreResult? promoted,
  required bool loading,
  required bool failed,
  double? gridWidth,
});

/// The results column of the desktop composition — everything to the trailing
/// side of the rail.
///
/// It is a `LayoutBuilder` because the column count is a function of the width
/// left over after the rail, and that width is not knowable from
/// `MediaQuery`: the rail is a fixed 264 out of a spine that is itself capped,
/// so at 1440 this column is 1022 and at the 900 breakpoint it is 546.
class _DesktopResults extends ConsumerWidget {
  final SearchSegment segment;
  final List<Map<String, dynamic>>? products;
  final List<SearchStoreResult>? stores;
  final SearchStoreResult? promoted;
  final bool productsAtLimit;
  final bool loading;
  final bool failed;
  final TextEditingController controller;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClearQuery;
  final _ResultsBuilder results;

  const _DesktopResults({
    required this.segment,
    required this.products,
    required this.stores,
    required this.promoted,
    required this.productsAtLimit,
    required this.loading,
    required this.failed,
    required this.controller,
    required this.onQueryChanged,
    required this.onClearQuery,
    required this.results,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return CustomScrollView(
          physics: const BouncingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: <Widget>[
            SliverToBoxAdapter(
              child: _DesktopHeader(
                productCount: products?.length,
                storeCount: stores?.length,
                productsAtLimit: productsAtLimit,
                controller: controller,
                onQueryChanged: onQueryChanged,
                onClearQuery: onClearQuery,
              ),
            ),
            ...results(
              segment: segment,
              products: products,
              stores: stores,
              promoted: promoted,
              loading: loading,
              failed: failed,
              gridWidth: constraints.maxWidth,
            ),
          ],
        );
      },
    );
  }
}

/// The query, what it returned, and how it is ordered — spec 3b's
/// "“oversized tee” · 128 products from 24 stores · Products 128 · Stores 24 ·
/// Best ranked ▾".
class _DesktopHeader extends ConsumerWidget {
  final int? productCount;
  final int? storeCount;
  final bool productsAtLimit;
  final TextEditingController controller;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClearQuery;

  const _DesktopHeader({
    required this.productCount,
    required this.storeCount,
    required this.productsAtLimit,
    required this.controller,
    required this.onQueryChanged,
    required this.onClearQuery,
  });

  /// The tray is one item in a header row here, not a band across the page,
  /// so it is given a width rather than taking what is going.
  static const double _trayWidth = 320;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    // The committed query, not the controller's text: the heading names the
    // search the counts below it were computed for, and the field is
    // debounced. Reading the controller would caption the results with a
    // query they do not yet answer.
    final query = ref.watch(discoverySearchQueryProvider).trim();

    final products = searchCountLabel(productCount, atLimit: productsAtLimit);
    final stores = searchCountLabel(storeCount);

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
              // shell this page is a tab and there is not — a back arrow
              // there would navigate the reader out of the tab they are in.
              if (context.canPop()) ...<Widget>[
                const _BackButton(),
                const SizedBox(width: AgoraTokens.s10),
              ],
              // Spec 3a's top bar: "search 440max × 38 r11". The bar itself
              // belongs to the shell; this is the same control on the page.
              ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AgoraTokens.searchFieldWebMaxWidth,
                ),
                child: SearchQueryField(
                  controller: controller,
                  onChanged: onQueryChanged,
                  onClear: onClearQuery,
                  minHeight: AgoraTokens.searchFieldWeb,
                  radius: AgoraTokens.r11,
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
                .copyWith(color: colorScheme.onSurface),
          ),
          const SizedBox(height: 6),
          Text(
            // Blank rather than a zero until both counts are known — the same
            // rule the mobile summary row follows.
            products == null || stores == null
                ? ''
                : l10n.searchCountsSummary(products, stores),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.body135)
                .copyWith(color: colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: AgoraTokens.s16),
          Row(
            children: <Widget>[
              SizedBox(
                width: _trayWidth,
                child: SearchSegments(
                  productCount: productCount,
                  storeCount: storeCount,
                  productsAtLimit: productsAtLimit,
                  padding: EdgeInsets.zero,
                ),
              ),
              const Spacer(),
              SearchOrderButton(order: ref.watch(searchOrderProvider)),
            ],
          ),
        ],
      ),
    );
  }
}

/// The way out, drawn only where there is one — see [_DesktopHeader].
class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Tooltip(
      message: l10n.back,
      child: Material(
        color: colorScheme.surfaceContainerHighest.withOpacity(0.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r11),
          side: BorderSide(color: AgoraTokens.hairlineOn(context)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.pop(),
          child: SizedBox(
            width: AgoraTokens.minTarget,
            height: AgoraTokens.minTarget,
            child: Icon(
              // Mirrors in Arabic; it declares that itself.
              Icons.arrow_back,
              size: AgoraTokens.icon19,
              color: colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchSegmentButton extends ConsumerWidget {
  final SearchSegment segment;
  final String label;

  const _SwitchSegmentButton({required this.segment, required this.label});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      color: AgoraTokens.accent,
      borderRadius: BorderRadius.circular(AgoraTokens.r13),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => ref.read(searchSegmentProvider.notifier).state = segment,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AgoraTokens.s18,
            vertical: 14,
          ),
          child: Text(
            label,
            style: ref.localizedStyle(AgoraTokens.title14).copyWith(
                  // Navy on accent, never white.
                  color: AgoraTokens.onAccent,
                ),
          ),
        ),
      ),
    );
  }
}

/// The field, and a way back out.
///
/// Search is reached by an icon from the Ranked and Feed headers rather than
/// by a tab, and `/SearchScreen` is a top-level route with no bottom nav under
/// it — so the only way back is the one this row draws. It is drawn
/// unconditionally: `isPublicAppPath` admits `/SearchScreen`, and
/// `router.dart` publishes it as the site's search target, so a visitor can
/// land here with nothing to pop. Screen 2b's cover hit the same case and
/// answers it the same way.
class _QueryRow extends ConsumerWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _QueryRow({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AgoraTokens.mobilePageInset,
        AgoraTokens.s10,
        AgoraTokens.mobilePageInset,
        0,
      ),
      child: Row(
        children: <Widget>[
          Tooltip(
            message: l10n.back,
            child: Material(
              color: colorScheme.surfaceContainerHighest.withOpacity(0.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AgoraTokens.r12),
                side: BorderSide(color: AgoraTokens.hairlineOn(context)),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  // Nothing to pop means the visitor arrived here directly.
                  // Sending them to the app rather than nowhere.
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/');
                  }
                },
                child: SizedBox(
                  width: AgoraTokens.searchFieldMobile,
                  height: AgoraTokens.searchFieldMobile,
                  child: Icon(
                    // A back arrow carries reading direction and mirrors in
                    // Arabic — unlike the vertical rank arrows, which do not.
                    // `Icons.arrow_back` declares that itself
                    // (`matchTextDirection`); the rounded variant does not.
                    Icons.arrow_back,
                    size: AgoraTokens.icon19,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: AgoraTokens.s10),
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
