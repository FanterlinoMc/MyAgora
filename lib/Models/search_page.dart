// Paged search results for `ProductRepository.searchProductsPage` and
// `StoreRepository.searchStoresPage` (feature 8), and the per-store product
// match counts of `ProductRepository.countMatchingProductsByStore`
// (feature 12).
//
// Paging is by range with a stable order (the sort column, then `id`). Each
// request asks for one row more than the page: when that extra row arrives,
// there is a next page ([SearchPage.hasMore]), and it is not returned. No
// count query is made for a page.
//
// Also the anchored folded patterns both repositories filter with. Pure Dart
// (imports only the pure `search_pattern.dart` / `search_text.dart`).

import '../helpers/search_pattern.dart';
import '../helpers/search_text.dart';

/// The page size a search screen should ask for.
const int kSearchPageSize = 30;

/// The largest page the repositories will fetch. Supabase caps a response at
/// its `max-rows` (1000 by default); staying far below it keeps the one extra
/// row that signals [SearchPage.hasMore] from being cut off by that cap.
const int kSearchPageSizeMax = 100;

/// One page of search results.
class SearchPage<T> {
  /// The rows of this page, in the query's order. At most the page size.
  final List<T> items;

  /// The offset this page was fetched from.
  final int offset;

  /// True when the row after this page exists. Ask for [nextOffset] next.
  final bool hasMore;

  /// True when the query was narrowed to stay within a URL limit, so rows the
  /// caller asked for may be missing (see `searchStoresPage`'s
  /// `alsoIncludeStoreIds`). Say so rather than print a complete-looking list.
  final bool partial;

  const SearchPage({
    required this.items,
    required this.offset,
    required this.hasMore,
    this.partial = false,
  });

  /// The offset of the next page.
  int get nextOffset => offset + items.length;

  static SearchPage<T> empty<T>({int offset = 0}) =>
      SearchPage<T>(items: <T>[], offset: offset, hasMore: false);
}

/// How many matching products each store has, over a query that ignores price.
class StoreProductMatchCounts {
  /// Store id to the number of matching products. Stores with none are absent.
  final Map<String, int> counts;

  /// Every matching product, across all stores.
  final int totalProducts;

  /// True when the scan stopped at its row cap before reading every match, so
  /// each count is a floor ("12+"), and a store may be missing.
  final bool truncated;

  const StoreProductMatchCounts({
    required this.counts,
    required this.totalProducts,
    required this.truncated,
  });

  static const StoreProductMatchCounts empty = StoreProductMatchCounts(
    counts: <String, int>{},
    totalProducts: 0,
    truncated: false,
  );

  /// The store ids, most matches first (then by id, so the order is stable).
  List<String> get storeIdsByCount {
    final ids = counts.keys.toList()
      ..sort((a, b) {
        final byCount = counts[b]!.compareTo(counts[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });
    return ids;
  }
}

/// Clamps a requested page size to 1 ... [kSearchPageSizeMax].
int clampSearchPageSize(int pageSize) =>
    pageSize < 1 ? 1 : (pageSize > kSearchPageSizeMax ? kSearchPageSizeMax : pageSize);

// `foldedMatchPattern` stops after this many folded characters; an anchored
// pattern over a longer value would never reach its `$`.
const int _patternRunes = 32;

/// An `imatch` pattern for a whole value equal to [value], Arabic spelling
/// folded, surrounding space ignored. Null when [value] folds to nothing.
/// For a value longer than the pattern cap it matches by prefix.
String? foldedEqualsPattern(String value) {
  final pattern = foldedMatchPattern(value);
  if (pattern == null) return null;
  final long = foldForSearch(value).runes.length > _patternRunes;
  return '^[[:space:]]*$pattern${long ? '' : r'[[:space:]]*$'}';
}

/// An `imatch` pattern for [value] as one entry of a comma-separated list
/// (`stores.category`), Arabic spelling folded. Null when [value] folds to
/// nothing. Contains commas and parentheses: double-quote it inside `or=`.
String? foldedListEntryPattern(String value) {
  final pattern = foldedMatchPattern(value);
  if (pattern == null) return null;
  final long = foldForSearch(value).runes.length > _patternRunes;
  return '(^|,)[[:space:]]*$pattern${long ? '' : r'[[:space:]]*(,|$)'}';
}
