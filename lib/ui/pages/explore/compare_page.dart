// DIRECTION CONTRACT — Compare (route `/compare`, optional `?ids=a,b,c`)
//
// THESIS: Up to three places side by side, from any category, on facts the
//   app already holds. The picks are the shared selection
//   (`compareSelectionProvider`); a link with `ids` shows those stores
//   instead, without touching the reader's own picks, so a comparison can be
//   shared.
// ROWS: category · place on its category's board and the score · star rating
//   and how many reviews · hours (structured, else the store's own words) ·
//   distance (only with the shopper's location) · delivery or in-store ·
//   how many products and their price range · area. Then Open store, Chat
//   and Remove for each place.
// HONESTY: no verdict. A tick marks a value only where "better" is a plain
//   fact: more stars when every compared place has reviews, nearer when all
//   have a distance, open against closed by structured hours, and a higher
//   place only between places on the same board. Ties mark nothing. Score is
//   shown, never ticked. Nothing is invented for a missing field: it reads
//   "–" or says why.
// LAYOUT: phone, the label column is pinned and the places scroll sideways;
//   desktop, one full table. Rows have fixed heights from the reader's text
//   scale so the pinned labels stay level with the values.

import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Models/store.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../core/utils/store_type_resolver.dart'
    show ProductType, resolveProductType;
import '../../../helpers/change_notifiiers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../providers/compare_provider.dart';
import '../../../providers/delivery_fee.dart' show calculateDistanceKm;
import '../../../providers/realtime_ranking_providers.dart';
import '../../Notification/commerce_ui.dart' show CommerceFallbacks;
import '../StoerViews/components/opening_status_text.dart';
import '../StoerViews/components/store_action_pills.dart' show openStoreChat;
import '../product discovery/components/search_result_card.dart'
    show SearchResultCard;
import 'category_theme.dart';
import 'compare_widgets.dart';
import 'components/ranked_formatting.dart';
import 'components/storefront.dart' show StorefrontFrontage, openStorefront;
import 'discover_providers.dart';
import 'recently_viewed.dart';

/// Opens the Compare page on the shared picks.
void openComparePage(BuildContext context) => context.push('/compare');

class ComparePage extends ConsumerStatefulWidget {
  /// Ids from a shared link (`?ids=`). Null or empty shows the shared picks.
  final List<String>? storeIds;

  const ComparePage({super.key, this.storeIds});

  @override
  ConsumerState<ComparePage> createState() => _ComparePageState();
}

class _ComparePageState extends ConsumerState<ComparePage> {
  /// The linked stores, edited locally; null when the page shows the picks.
  List<String>? _linkIds;

  @override
  void initState() {
    super.initState();
    final linked = (widget.storeIds ?? const <String>[])
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .take(kCompareMax)
        .toList();
    _linkIds = linked.isEmpty ? null : linked;
  }

  List<String> _ids() => _linkIds ?? ref.watch(compareSelectionProvider);

  bool _isPicked(String id) => _linkIds != null
      ? _linkIds!.contains(id)
      : ref.read(compareSelectionProvider).contains(id);

  void _toggle(String id) {
    final linked = _linkIds;
    if (linked == null) {
      toggleCompare(context, ref, storeId: id);
      return;
    }
    setState(() {
      if (linked.contains(id)) {
        linked.remove(id);
      } else if (linked.length >= kCompareMax) {
        final l10n = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(l10n.compareFullNote),
              behavior: SnackBarBehavior.floating,
            ),
          );
      } else {
        linked.add(id);
      }
    });
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  Future<void> _copyLink(List<String> ids) async {
    final l10n = AppLocalizations.of(context)!;
    // The app uses path URLs (`setPathUrlStrategy`), so the page's own
    // origin plus the route is the shareable link.
    final base = Uri.base;
    final link = Uri(
      scheme: base.scheme,
      host: base.host,
      port: base.hasPort ? base.port : null,
      path: '/compare',
      queryParameters: <String, String>{'ids': ids.join(',')},
    );
    await Clipboard.setData(ClipboardData(text: link.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.linkCopied),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final isWide = AgoraTokens.isWeb(context);
    final ids = _ids();
    final storesAsync = ref.watch(compareStoresProvider(ids.join(',')));

    final Widget content = storesAsync.when(
      // Keeps the last table while a new pick loads, instead of a blank.
      skipLoadingOnReload: true,
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => _Message(
        title: l10n.compareLoadFailed,
        actionLabel: l10n.retry,
        onAction: () => ref.invalidate(compareStoresProvider(ids.join(','))),
      ),
      data: (stores) {
        if (stores.isEmpty) {
          return _Message(
            title: l10n.compareEmptyTitle,
            body: l10n.compareEmptyBody,
          );
        }
        return _CompareTable(
          stores: stores,
          isWide: isWide,
          onRemove: (store) => _toggle(store.id),
        );
      },
    );

    final showAdd = ids.length < kCompareMax;
    final children = <Widget>[
      if (_linkIds != null) ...<Widget>[
        Text(
          l10n.compareSharedNote,
          style: AgoraTokens.localized(context, AgoraTokens.body13)
              .copyWith(color: colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: AgoraTokens.s10),
      ],
      content,
      if (storesAsync.valueOrNull?.isNotEmpty == true) ...<Widget>[
        const SizedBox(height: AgoraTokens.s14),
        Text(
          l10n.compareHonestNote,
          style: AgoraTokens.localized(context, AgoraTokens.body13)
              .copyWith(color: colorScheme.onSurfaceVariant),
        ),
      ],
      if (showAdd) ...<Widget>[
        const SizedBox(height: AgoraTokens.s26),
        _AddStores(
          excludeIds: ids,
          isPicked: _isPicked,
          onToggle: _toggle,
        ),
      ],
    ];

    final body = SingleChildScrollView(
      padding: isWide
          ? const EdgeInsets.symmetric(
              horizontal: AgoraTokens.webContentInset,
              vertical: AgoraTokens.s26,
            )
          : const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: isWide ? 1120 : AgoraTokens.mobileFrame.width,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: _back,
        ),
        title: Text(l10n.compareTitle),
        actions: <Widget>[
          if (kIsWeb && ids.isNotEmpty)
            IconButton(
              tooltip: l10n.copyLink,
              icon: const Icon(Icons.link_rounded),
              onPressed: () => _copyLink(ids),
            ),
          if (_linkIds == null && ids.isNotEmpty)
            TextButton(
              onPressed: () =>
                  ref.read(compareSelectionProvider.notifier).clear(),
              child: Text(l10n.compareClear),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(top: false, child: body),
    );
  }
}

// ── The table ──────────────────────────────────────────────────────────────

/// One compared place with every figure the rows read.
class _Column {
  final StoreModel store;
  final String profileId;
  final String name;

  /// First category, as the database spells it ('' when none).
  final String category;

  /// The board key the rank was read from (`normalizeDiscoverCategory`).
  final String board;
  final int? rank;
  final double? score;
  final double rating;
  final int reviewCount;
  final bool? isOpen;
  final String hoursText;
  final double? distanceKm;
  final ProductType service;
  final AsyncValue<CompareProductStats> products;

  const _Column({
    required this.store,
    required this.profileId,
    required this.name,
    required this.category,
    required this.board,
    required this.rank,
    required this.score,
    required this.rating,
    required this.reviewCount,
    required this.isOpen,
    required this.hoursText,
    required this.distanceKm,
    required this.service,
    required this.products,
  });
}

/// One value in a cell, ticked when it is the plain better one.
class _Value {
  final String text;
  final bool best;

  /// Western digits, set left to right in both languages.
  final bool numeric;

  const _Value(this.text, {this.best = false, this.numeric = false});
}

class _Row {
  final String label;

  /// Lines a value may take; sizes the row.
  final int lines;
  final List<_Value> values;

  const _Row({required this.label, required this.lines, required this.values});
}

ProductType _serviceOf(StoreModel store, String category) {
  final stored = store.productType
      .trim()
      .toUpperCase()
      .replaceAll('-', '_')
      .replaceAll(' ', '_');
  if (stored == 'IN_STORE' || stored == 'INSTORE') return ProductType.inStore;
  if (stored == 'DELIVERY') return ProductType.delivery;
  return resolveProductType(category);
}

/// Indexes holding the single best value, or none on a tie.
Set<int> _uniqueBest<T>(
  List<T?> values,
  int Function(T a, T b) better, {
  int minPresent = 2,
}) {
  final present = <int>[
    for (var i = 0; i < values.length; i++)
      if (values[i] != null) i,
  ];
  if (present.length < minPresent || present.length < values.length) {
    return const <int>{};
  }
  var bestIndex = present.first;
  var tie = false;
  for (final i in present.skip(1)) {
    final cmp = better(values[i] as T, values[bestIndex] as T);
    if (cmp > 0) {
      bestIndex = i;
      tie = false;
    } else if (cmp == 0) {
      tie = true;
    }
  }
  return tie ? const <int>{} : <int>{bestIndex};
}

class _CompareTable extends ConsumerWidget {
  final List<StoreModel> stores;
  final bool isWide;
  final ValueChanged<StoreModel> onRemove;

  const _CompareTable({
    required this.stores,
    required this.isWide,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final delivery = ref.watch(deliveryFeeNotifierProvider);
    final hasLocation = delivery.customerLat != 0 && delivery.customerLng != 0;
    final now = DateTime.now();

    final columns = <_Column>[
      for (final store in stores)
        _columnFor(
          ref,
          context,
          store,
          now: now,
          userLat: hasLocation ? delivery.customerLat : null,
          userLng: hasLocation ? delivery.customerLng : null,
        ),
    ];

    // ── Which values are plainly better ──
    final ratingBest = _uniqueBest<double>(
      [for (final c in columns) c.reviewCount > 0 ? c.rating : null],
      (a, b) => (a - b).abs() < 0.05 ? 0 : (a > b ? 1 : -1),
    );
    final distanceBest = _uniqueBest<double>(
      [for (final c in columns) c.distanceKm],
      (a, b) => (a - b).abs() < 0.05 ? 0 : (a < b ? 1 : -1),
    );
    final sameBoard = columns.every(
      (c) => c.board.isNotEmpty && c.board == columns.first.board,
    );
    final rankBest = sameBoard
        ? _uniqueBest<int>(
            [for (final c in columns) c.rank],
            (a, b) => b.compareTo(a),
          )
        : const <int>{};
    final statuses = [for (final c in columns) c.isOpen];
    final openBest = statuses.every((s) => s != null) &&
            statuses.contains(true) &&
            statuses.contains(false)
        ? <int>{
            for (var i = 0; i < statuses.length; i++)
              if (statuses[i] == true) i,
          }
        : const <int>{};

    String products(_Column c) => c.products.when(
          data: (stats) => l10n.searchGridItems(
            stats.count,
            stats.atLeast
                ? '${latinInt(stats.count)}+'
                : latinInt(stats.count),
          ),
          loading: () => '…',
          error: (_, __) => '–',
        );

    String prices(_Column c) {
      final stats = c.products.valueOrNull;
      if (stats == null) return c.products.isLoading ? '…' : '–';
      final low = stats.minPrice;
      final high = stats.maxPrice;
      if (low == null || high == null) return '–';
      final lowText = SearchResultCard.formatWholePrice(low);
      final highText = SearchResultCard.formatWholePrice(high);
      return lowText == highText
          ? '$lowText ${l10n.egp}'
          : '$lowText–$highText ${l10n.egp}';
    }

    final rows = <_Row>[
      _Row(
        label: l10n.categories,
        lines: 1,
        values: [
          for (final c in columns)
            _Value(
              c.category.isEmpty
                  ? '–'
                  : localizedCategoryTitle(l10n, c.category),
            ),
        ],
      ),
      _Row(
        label: l10n.rankedSortPopularity,
        lines: 2,
        values: [
          for (var i = 0; i < columns.length; i++)
            _Value(
              columns[i].rank == null
                  ? l10n.categoryPageNotRanked
                  : l10n.compareRankIn(
                      latinInt(columns[i].rank!),
                      localizedCategoryTitle(l10n, columns[i].board),
                    ),
              best: rankBest.contains(i),
            ),
        ],
      ),
      _Row(
        label: l10n.categoryPageScore,
        lines: 1,
        values: [
          for (final c in columns)
            _Value(
              c.score == null ? '–' : latinScore(c.score!),
              numeric: c.score != null,
            ),
        ],
      ),
      _Row(
        label: l10n.rankedSortRating,
        lines: 1,
        values: [
          for (var i = 0; i < columns.length; i++)
            _Value(
              columns[i].reviewCount > 0 && columns[i].rating > 0
                  ? '${latinScore(columns[i].rating)} ★'
                  : '–',
              best: ratingBest.contains(i),
              numeric: columns[i].reviewCount > 0,
            ),
        ],
      ),
      _Row(
        label: l10n.categoryPageReviews,
        lines: 1,
        values: [
          for (final c in columns)
            _Value(
              c.reviewCount <= 0
                  ? l10n.noReviewsYet
                  : l10n.rankedReviewCount(
                      c.reviewCount,
                      localeInt(context, c.reviewCount),
                    ),
            ),
        ],
      ),
      _Row(
        label: l10n.compareRowHours,
        lines: 3,
        values: [
          for (var i = 0; i < columns.length; i++)
            _Value(
              columns[i].hoursText.isEmpty
                  ? l10n.categoryPageHoursUnknown
                  : columns[i].hoursText,
              best: openBest.contains(i),
            ),
        ],
      ),
      _Row(
        label: l10n.categoryPageDistance,
        lines: 1,
        values: [
          for (var i = 0; i < columns.length; i++)
            _Value(
              !hasLocation
                  ? l10n.categoryPageLocationOff
                  : columns[i].distanceKm == null
                      ? '–'
                      : l10n.rankedKmAway(
                          localeDistance(context, columns[i].distanceKm!),
                        ),
              best: distanceBest.contains(i),
            ),
        ],
      ),
      _Row(
        label: l10n.compareRowService,
        lines: 1,
        values: [
          for (final c in columns)
            _Value(
              c.service == ProductType.inStore
                  ? l10n.rankedServiceInStore
                  : l10n.rankedServiceDelivery,
            ),
        ],
      ),
      _Row(
        label: l10n.compareRowProducts,
        lines: 1,
        values: [for (final c in columns) _Value(products(c))],
      ),
      _Row(
        label: l10n.compareRowPrices,
        lines: 1,
        values: [
          for (final c in columns) _Value(prices(c), numeric: true),
        ],
      ),
      _Row(
        label: l10n.categoryPageArea,
        lines: 1,
        values: [
          for (final c in columns)
            _Value(c.store.city.trim().isEmpty ? '–' : c.store.city.trim()),
        ],
      ),
    ];

    return _TableGrid(
      columns: columns,
      rows: rows,
      isWide: isWide,
      onRemove: onRemove,
    );
  }

  _Column _columnFor(
    WidgetRef ref,
    BuildContext context,
    StoreModel store, {
    required DateTime now,
    required double? userLat,
    required double? userLng,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final category = firstCategoryOf(store.categories);
    final board = category.isEmpty ? '' : normalizeDiscoverCategory(category);
    RankedStoreWithMovement? ranked;
    if (board.isNotEmpty && board != 'All') {
      final list = ref.watch(rankingStreamProvider(board)).valueOrNull;
      if (list != null) {
        for (final item in list) {
          if (item.id == store.id) {
            ranked = item;
            break;
          }
        }
      }
    }
    final hit = (ranked != null && ranked.currentRank > 0) ? ranked : null;
    final hasCoords = !(store.latitude == 0 && store.longitude == 0);
    final distance = userLat != null && userLng != null && hasCoords
        ? calculateDistanceKm(
            store.latitude,
            store.longitude,
            userLat,
            userLng,
          )
        : null;
    final structured =
        openingHoursStatusText(context, store.openingHours, now: now);
    final owner = store.ownerId.trim();

    return _Column(
      store: store,
      profileId: owner.isNotEmpty ? owner : store.id,
      name: CommerceFallbacks.storeName(
        store.businessName.trim(),
        localizations: l10n,
      ),
      category: category,
      board: board == 'All' ? '' : board,
      rank: hit?.currentRank,
      score: hit?.rankingScore,
      rating: ranked?.averageRating ?? store.rating,
      reviewCount: ranked?.reviewCount ?? store.reviewCount,
      isOpen: store.openingHours?.statusAt(now)?.isOpen,
      hoursText: structured ?? store.workingHours.trim(),
      distanceKm: distance,
      service: _serviceOf(store, category),
      products: ref.watch(compareStoreProductsProvider(store.id)),
    );
  }
}

/// Lays the rows out: a pinned label column and scrolling places on the
/// phone, one table on desktop. Every row has a fixed height from the
/// reader's text scale, so the two halves stay level.
class _TableGrid extends ConsumerWidget {
  final List<_Column> columns;
  final List<_Row> rows;
  final bool isWide;
  final ValueChanged<StoreModel> onRemove;

  const _TableGrid({
    required this.columns,
    required this.rows,
    required this.isWide,
    required this.onRemove,
  });

  static const double _valueSize = 14;
  static const double _lineHeight = 1.35;
  static const double _cellPadV = 10;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final scaler = MediaQuery.textScalerOf(context);
    double rowHeight(int lines) =>
        scaler.scale(_valueSize) * _lineHeight * lines + _cellPadV * 2 + 4;

    final headHeight = 64 +
        8 +
        scaler.scale(15) * 1.3 * 2 +
        2 +
        scaler.scale(12) * 1.35 +
        _cellPadV * 2 +
        4;

    final labelStyle = AgoraTokens.localized(context, AgoraTokens.label125)
        .copyWith(color: colorScheme.onSurfaceVariant);
    final valueStyle = AgoraTokens.localized(
      context,
      const TextStyle(
        fontSize: _valueSize,
        fontWeight: FontWeight.w500,
        height: _lineHeight,
      ),
    ).copyWith(color: colorScheme.onSurface);

    final divider = BorderSide(color: colorScheme.outlineVariant);

    Widget labelCell(String text, double height) => Container(
          height: height,
          alignment: AlignmentDirectional.centerStart,
          padding: const EdgeInsetsDirectional.only(end: 8),
          decoration: BoxDecoration(border: Border(bottom: divider)),
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: labelStyle,
          ),
        );

    Widget valueCell(_Value value, int lines, double height) {
      final text = Text(
        value.text,
        maxLines: lines,
        overflow: TextOverflow.ellipsis,
        textDirection: value.numeric ? TextDirection.ltr : null,
        style: value.best
            ? valueStyle.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w700,
              )
            : valueStyle,
      );
      return Container(
        height: height,
        alignment: AlignmentDirectional.centerStart,
        padding: const EdgeInsetsDirectional.fromSTEB(10, 0, 8, 0),
        decoration: BoxDecoration(border: Border(bottom: divider)),
        child: value.best
            ? Semantics(
                label: l10n.compareBetterHere,
                child: Row(
                  children: <Widget>[
                    Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: 4),
                    Flexible(child: text),
                  ],
                ),
              )
            : text,
      );
    }

    Widget headCell(_Column c) => Container(
          height: headHeight,
          padding: const EdgeInsetsDirectional.fromSTEB(10, _cellPadV, 8, 0),
          decoration: BoxDecoration(border: Border(bottom: divider)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(AgoraTokens.r12),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: StorefrontFrontage(
                    imageUrl: c.store.photoUrl,
                    category: c.category,
                    iconSize: 22,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                c.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AgoraTokens.localized(context, AgoraTokens.title15)
                    .copyWith(color: colorScheme.onSurface),
              ),
              const SizedBox(height: 2),
              Text(
                c.store.city.trim().isNotEmpty
                    ? c.store.city.trim()
                    : (c.category.isEmpty
                        ? ''
                        : localizedCategoryTitle(l10n, c.category)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AgoraTokens.localized(
                  context,
                  const TextStyle(fontSize: 12, height: 1.35),
                ).copyWith(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        );

    // The last row takes its own height (tap targets may pad the buttons to
    // 48), so the label column needs nothing beside it.
    Widget actionsCell(_Column c) => Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            10,
            _cellPadV,
            8,
            _cellPadV,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              FilledButton(
                onPressed: () => openStorefront(context, c.profileId),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(44, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                child: Text(
                  l10n.compareOpenStore,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: () => openStoreChat(context, ref, c.store),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(44, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  side: BorderSide(color: colorScheme.outline),
                ),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                label: Text(
                  l10n.compareChat,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: () => onRemove(c.store),
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                icon: const Icon(Icons.close_rounded, size: 16),
                label: Text(
                  l10n.remove,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        );

    Widget storeColumn(int index) {
      final c = columns[index];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          headCell(c),
          for (final row in rows)
            valueCell(row.values[index], row.lines, rowHeight(row.lines)),
          actionsCell(c),
        ],
      );
    }

    final labelColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        labelCell('', headHeight),
        for (final row in rows) labelCell(row.label, rowHeight(row.lines)),
      ],
    );

    final Widget grid;
    if (isWide) {
      grid = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(width: 168, child: labelColumn),
          for (var i = 0; i < columns.length; i++)
            Expanded(child: storeColumn(i)),
          // Keeps a column from stretching across the whole table when only
          // one or two places are compared.
          for (var i = columns.length; i < kCompareMax; i++)
            const Expanded(child: SizedBox.shrink()),
        ],
      );
    } else {
      grid = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(width: 92, child: labelColumn),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (var i = 0; i < columns.length; i++)
                    SizedBox(width: 160, child: storeColumn(i)),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 4, 8),
      child: grid,
    );
  }
}

// ── Adding places ──────────────────────────────────────────────────────────

/// A search by name (folded for Arabic on the server) and the stores this
/// device opened recently, each with its compare toggle.
class _AddStores extends ConsumerStatefulWidget {
  final List<String> excludeIds;
  final bool Function(String id) isPicked;
  final ValueChanged<String> onToggle;

  const _AddStores({
    required this.excludeIds,
    required this.isPicked,
    required this.onToggle,
  });

  @override
  ConsumerState<_AddStores> createState() => _AddStoresState();
}

class _AddStoresState extends ConsumerState<_AddStores> {
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() => _query = value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    // Watched so a toggle redraws the rows' ticks.
    ref.watch(compareSelectionProvider);
    final recent = ref
        .watch(recentlyViewedProvider)
        .where((e) => e.storeId.isNotEmpty)
        .where((e) => !widget.excludeIds.contains(e.storeId))
        .toList(growable: false);

    final Widget results;
    if (_query.isEmpty) {
      results = const SizedBox.shrink();
    } else {
      results = ref.watch(compareStoreSearchProvider(_query)).when(
            skipLoadingOnReload: true,
            loading: () => const Padding(
              padding: EdgeInsets.all(AgoraTokens.s16),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, __) => Padding(
              padding: const EdgeInsets.symmetric(vertical: AgoraTokens.s10),
              child: Text(
                l10n.compareLoadFailed,
                style: AgoraTokens.localized(context, AgoraTokens.body13)
                    .copyWith(color: colorScheme.error),
              ),
            ),
            data: (stores) {
              if (stores.isEmpty) {
                return Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: AgoraTokens.s10),
                  child: Text(
                    l10n.compareSearchNoMatch,
                    style: AgoraTokens.localized(context, AgoraTokens.body13)
                        .copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                );
              }
              return _PickList(
                entries: <_PickEntry>[
                  for (final s in stores)
                    _PickEntry(
                      storeId: s.id,
                      name: CommerceFallbacks.storeName(
                        s.businessName.trim(),
                        localizations: l10n,
                      ),
                      photoUrl: s.photoUrl,
                      category: firstCategoryOf(s.categories),
                      city: s.city.trim(),
                    ),
                ],
                isPicked: widget.isPicked,
                onToggle: widget.onToggle,
              );
            },
          );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(
            l10n.compareAddTitle,
            style: AgoraTokens.localized(context, AgoraTokens.title17)
                .copyWith(color: colorScheme.onSurface),
          ),
        ),
        const SizedBox(height: AgoraTokens.s10),
        TextField(
          controller: _controller,
          onChanged: _onChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: l10n.compareSearchHint,
            prefixIcon: const Icon(Icons.search_rounded),
            filled: true,
            fillColor: colorScheme.surfaceContainerLow,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AgoraTokens.r13),
              borderSide: BorderSide(color: colorScheme.outline),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AgoraTokens.r13),
              borderSide: BorderSide(color: colorScheme.outline),
            ),
          ),
        ),
        const SizedBox(height: AgoraTokens.s10),
        results,
        if (recent.isNotEmpty) ...<Widget>[
          const SizedBox(height: AgoraTokens.s18),
          Text(
            l10n.discoverRecentTitle,
            style: AgoraTokens.localized(context, AgoraTokens.title15)
                .copyWith(color: colorScheme.onSurface),
          ),
          const SizedBox(height: 6),
          _PickList(
            entries: <_PickEntry>[
              for (final e in recent)
                _PickEntry(
                  storeId: e.storeId,
                  name: CommerceFallbacks.storeName(
                    e.name,
                    localizations: l10n,
                  ),
                  photoUrl: e.photoUrl,
                  category: e.category,
                  city: '',
                ),
            ],
            isPicked: widget.isPicked,
            onToggle: widget.onToggle,
          ),
        ],
      ],
    );
  }
}

class _PickEntry {
  final String storeId;
  final String name;
  final String photoUrl;
  final String category;
  final String city;

  const _PickEntry({
    required this.storeId,
    required this.name,
    required this.photoUrl,
    required this.category,
    required this.city,
  });
}

class _PickList extends StatelessWidget {
  final List<_PickEntry> entries;
  final bool Function(String id) isPicked;
  final ValueChanged<String> onToggle;

  const _PickList({
    required this.entries,
    required this.isPicked,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (var i = 0; i < entries.length; i++) ...<Widget>[
            if (i > 0)
              Divider(
                height: AgoraTokens.hairlineWidth,
                thickness: AgoraTokens.hairlineWidth,
                color: colorScheme.outlineVariant,
              ),
            Builder(
              builder: (context) {
                final e = entries[i];
                final picked = isPicked(e.storeId);
                final meta = <String>[
                  if (e.category.isNotEmpty)
                    localizedCategoryTitle(l10n, e.category),
                  if (e.city.isNotEmpty) e.city,
                ].join(' · ');
                return InkWell(
                  onTap: () => onToggle(e.storeId),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      12,
                      8,
                      4,
                      8,
                    ),
                    child: Row(
                      children: <Widget>[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AgoraTokens.r11),
                          child: SizedBox(
                            width: 40,
                            height: 40,
                            child: StorefrontFrontage(
                              imageUrl: e.photoUrl,
                              category: e.category,
                              iconSize: 18,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                e.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AgoraTokens.localized(
                                  context,
                                  AgoraTokens.title14,
                                ).copyWith(color: colorScheme.onSurface),
                              ),
                              if (meta.isNotEmpty)
                                Text(
                                  meta,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AgoraTokens.localized(
                                    context,
                                    AgoraTokens.label115,
                                  ).copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => onToggle(e.storeId),
                          tooltip: picked
                              ? l10n.compareRemoveStore(e.name)
                              : l10n.compareAddStore(e.name),
                          isSelected: picked,
                          icon: Icon(
                            Icons.add_circle_outline_rounded,
                            color: colorScheme.primary,
                          ),
                          selectedIcon: Icon(
                            Icons.check_circle_rounded,
                            color: colorScheme.primary,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final String title;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _Message({
    required this.title,
    this.body,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(AgoraTokens.s18),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.compare_arrows_rounded, color: colorScheme.primary),
          const SizedBox(height: AgoraTokens.s10),
          Text(
            title,
            style: AgoraTokens.localized(context, AgoraTokens.title17)
                .copyWith(color: colorScheme.onSurface),
          ),
          if (body != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              body!,
              style: AgoraTokens.localized(context, AgoraTokens.body13)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
          ],
          if (actionLabel != null && onAction != null) ...<Widget>[
            const SizedBox(height: AgoraTokens.s10),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(44, 44),
                side: BorderSide(color: colorScheme.outline),
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
