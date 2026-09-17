// What the You tab is allowed to say — spec 2g.
//
// Every number on screen 2g resolves here, and every one of them is derived
// from a provider that already backs a real surface. Nothing on this screen is
// a constant dressed as a statistic.
//
// The `int?` return type is the whole point of this file: `null` means "not
// resolved yet", and it is not the same as `0`. A tile whose count is still in
// flight shows its label and no subtitle; a tile whose count really is zero
// says so in words. Collapsing the two is how a screen ends up claiming an
// empty cart to someone whose cart simply has not loaded.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../helpers/streams_providers.dart';
import '../../../providers/auth_user_state.dart';
import '../../../providers/onboarding_providers.dart';
import '../../../providers/store_review_provider.dart';
import '../../../providers/supabase_auth_providers.dart';
import '../../../providers/unified_favorites_provider.dart';
import 'orders_data.dart';

// ── Who may open a store ────────────────────────────────────────────────────

/// True only for a signed-in, completed shopper with no store row: the one
/// account "Open a store" (2g's settings band, 4f's rail foot, `/Settings`) is
/// offered to.
///
/// `completedCustomer` already means signed in, role `customer` and a
/// `customers` row. The store check is separate because role resolution lets a
/// `customer` role stand beside a `stores` row (role_repository.dart), and
/// such an account owns a store already. Unresolved reads as false, so the row
/// never appears and then vanishes.
///
/// It also covers a shopper who started "Open a store" and left before the
/// store existed (role `store_owner`, still `completedCustomer`; see
/// `storeSetupPendingProvider`), for whom the entry reads "Continue store
/// setup".
final youCanOpenStoreProvider = Provider.autoDispose<bool>((ref) {
  if (ref.watch(onboardingStateProvider) !=
      AppOnboardingStep.completedCustomer) {
    return false;
  }
  final profile = ref.watch(authUserStateProvider).valueOrNull?.profile;
  return profile != null && !profile.hasStoreProfile;
});

// ── Counts ──────────────────────────────────────────────────────────────────

/// Everything the account has saved — products and stores together, which is
/// what `/FavoritePage` puts behind its two tabs.
///
/// This reads the favourite *ids* rather than `getFavorites`, which fetches a
/// full product row per favourite and then drops the ones that are no longer
/// active. Two consequences, both deliberate: the count costs one subscription
/// instead of N reads, and it can exceed the number of rows the favourites
/// page lists. The tile says "saved", and this is exactly what was saved.
final youSavedCountProvider = Provider.autoDispose<int?>((ref) {
  final favorites = ref.watch(unifiedFavoritesProvider);
  if (!favorites.isHydrated) return null;
  return favorites.productIds.length + favorites.storeIds.length;
});

/// Whether an order has finished is screen 2f's question, and it is answered
/// once — `orderIsSettled` in `orders_data.dart`, the pure-Dart half of the
/// orders page. This tile and that page's Active tab count the same rows with
/// the same predicate, so "2 active" here and "Active 2" there cannot drift.
final youActiveOrderCountProvider = Provider.autoDispose<int?>((ref) {
  final snapshot = ref.watch(getUserOrders).valueOrNull;
  if (snapshot == null) return null;

  var active = 0;
  for (final doc in snapshot.docs) {
    if (!orderIsSettled(doc.data())) active++;
  }
  return active;
});

/// Items, not lines. A cart holding one product at quantity 3 is "3 items" —
/// the same arithmetic `delivery_cart.dart` shows on the page this tile opens,
/// so the two cannot disagree.
final youCartItemCountProvider = Provider.autoDispose<int?>((ref) {
  final snapshot = ref.watch(getCart).valueOrNull;
  if (snapshot == null) return null;

  var items = 0;
  for (final doc in snapshot.docs) {
    final data = doc.data();
    items += int.tryParse(data['quantity']?.toString() ?? '1') ?? 1;
  }
  return items;
});

final youUnreadChatCountProvider = Provider.autoDispose<int?>((ref) {
  return ref.watch(unreadMessagesCountProvider).valueOrNull;
});

// ── The reviews callout ─────────────────────────────────────────────────────

/// What this account's reviews did to the board.
class YouReviewImpact {
  /// Reviews this account has written.
  final int reviewCount;

  /// Helpful reactions those reviews collected, summed.
  final int helpfulCount;

  const YouReviewImpact({
    required this.reviewCount,
    required this.helpfulCount,
  });
}

/// Reviews written by the signed-in account, and the helpful votes they drew.
///
/// The helpful figure coalesces `likes_count → helpful_count → helpfulCount`
/// in that order — the same order `realtime_ranking_providers.dart` uses when
/// it builds a store's score. The callout claims this number "counted toward
/// those stores' rank", so it has to be the number the score actually read,
/// not a plausible neighbour of it.
///
/// `currentUserIdProvider` is the Supabase auth id, which is the same value
/// `ReviewManager` stamps on a review as `user_id`; asking with anything else
/// would return an empty list and quietly tell a reviewer they have never
/// written one.
final youReviewImpactProvider =
    FutureProvider.autoDispose<YouReviewImpact>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null || userId.isEmpty) {
    return const YouReviewImpact(reviewCount: 0, helpfulCount: 0);
  }

  final rows = await ref.watch(userReviewsProvider(userId).future);

  var helpful = 0;
  for (final row in rows) {
    final raw =
        row['likes_count'] ?? row['helpful_count'] ?? row['helpfulCount'];
    helpful += (raw as num?)?.toInt() ?? 0;
  }

  return YouReviewImpact(reviewCount: rows.length, helpfulCount: helpful);
});

// ── Formatting ──────────────────────────────────────────────────────────────

final Map<String, NumberFormat> _intFormats = <String, NumberFormat>{};

NumberFormat _intFormatFor(String languageCode) => _intFormats.putIfAbsent(
    languageCode, () => NumberFormat.decimalPattern(languageCode));

/// Western digits, always — the reviews callout's 17/900 plate is a numeral in
/// the spec's sense, and those stay Latin in both languages.
String youLatinInt(int value) => _intFormatFor('en').format(value);

/// Counts that read as prose ("18 saved", "41 shoppers") follow the locale's
/// digits, the way screen 1f renders "٨٦ مراجعة" beside a Western "4.6".
String youLocaleInt(String languageCode, int value) =>
    _intFormatFor(languageCode).format(value);
