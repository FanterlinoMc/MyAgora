// DIRECTION CONTRACT — Search (spec 1c), reached by an icon, not a tab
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
import 'components/search_header.dart';
import 'components/store_results.dart';
import 'search_providers.dart';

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

  List<Widget> _results({
    required SearchSegment segment,
    required List<Map<String, dynamic>>? products,
    required List<SearchStoreResult>? stores,
    required SearchStoreResult? promoted,
    required bool loading,
    required bool failed,
  }) {
    final l10n = AppLocalizations.of(context)!;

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
                return StoreResultRow(result: storeList[storeIndex]);
              }
              if (index == 0) return const SizedBox.shrink();
              return Divider(
                height: AgoraTokens.hairlineWidth,
                thickness: AgoraTokens.hairlineWidth,
                color: AgoraTokens.hairlineOn(context),
                indent: AgoraTokens.mobilePageInset,
                endIndent: AgoraTokens.mobilePageInset,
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
        if (promoted != null)
          SliverToBoxAdapter(child: PromotedStoreStrip(result: promoted)),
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
      if (promoted != null)
        SliverToBoxAdapter(child: PromotedStoreStrip(result: promoted)),
      SearchProductGrid(products: productList),
    ];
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
