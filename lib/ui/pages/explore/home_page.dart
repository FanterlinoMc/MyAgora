// DIRECTION CONTRACT — Discover, the front door (redesign Part 1b/1c.4/1d.5)
//
// THESIS: what is new and what is happening near the shopper. The race
//   (places, scores, the board) belongs to Ranked; Discover does not repeat
//   it. It shows what changed: new businesses, new reviews, new products,
//   new posts, what is open nearby, and the places this device looked at.
// ORDER: the order banner (only while the signed-in shopper has an active
//   order) · the idea in one line, with the way to see how a place is earned
//   · the categories as one chip row · "From local businesses", the latest
//   posts · "Near you, open now" (or a prompt to share a location) · "New on
//   Agora", the newest stores by `stores.created_at` · "Just reviewed", the
//   latest reviews that have words · "Fresh in stores", the newest products
//   with a photo · "Recently viewed", kept on this device · "Surprise me" and
//   Compare. Under the page, the shared compare tray while anything is picked.
// HONESTY: every value is real, and every list section draws nothing (its
//   gap included) while loading, on failure, or with nothing to show. No
//   rank or score here. The banner shows the status the business set, never
//   an ETA. "Open now" comes only from structured opening hours (Cairo time).
//   A reviewer is shown by first name only, from the review or
//   `public_profiles`, never from `users`. "Surprise me" opens a random active
//   store, one open now by its hours when any is, and claims nothing else.
// LAYOUT: the phone scrolls strips sideways; desktop lays the same cards out
//   in fixed rows (a mouse wheel cannot reach a horizontal scroller).
// NAVIGATION: Ranked and Near me are shell tabs, so they go through
//   [HomePage.onOpenTab] (a pushed `/NearMe` would build a second map); with
//   no callback they fall back to the routes `/Ranked` and `/NearMe`. "How a
//   place is earned" is ranking's `openEarned` (route `/earned`). Compare is
//   `/compare`.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
// Shown, not exposed: `package:intl` also exports a `TextDirection`.
import 'package:intl/intl.dart' show DateFormat;

import '../../../Models/shopping_feed_model.dart';
import '../../../Models/store.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../helpers/change_notifiiers.dart';
import '../../../helpers/search_text.dart' show latinDigits;
import '../../../helpers/streams_providers.dart' show getUserOrders;
import '../../../l10n/app_localizations.dart';
import '../../../providers/feed_providers.dart' show FeedTab, feedPostsProvider;
import '../../../providers/realtime_ranking_providers.dart';
import '../../Notification/commerce_ui.dart' show CommerceFallbacks;
import '../StoerViews/components/opening_status_text.dart';
import '../User/orders_data.dart' show OrdersPartition, ShopperOrder;
import '../../reviews/earned_page.dart' show openEarned;
import '../User/orders_sections.dart'
    show orderStatusLabel, orderStoreNameLabel;
import '../near_me/near_me_data.dart';
import '../near_me/near_me_no_location.dart' show nearMeLocationIssueText;
import '../product discovery/components/search_result_card.dart'
    show SearchResultCard, openSearchProduct;
import 'category_page.dart' show openCategoryPage;
import 'category_theme.dart';
import 'compare_widgets.dart' show CompareTray;
import 'components/category_pills.dart' show CategoryChip;
import 'components/storefront.dart' show StorefrontFrontage, openStorefront;
import 'discover_providers.dart';
import 'recently_viewed.dart';

/// How many open stores the near list shows before "See all".
const int _nearListMax = 5;

/// The widest the desktop composition grows.
const double _wideMaxWidth = 1120;

class HomePage extends ConsumerWidget {
  /// Switches the shell to one of its tabs: 'ranked', 'feed', 'nearMe' or
  /// 'account'. Null (the page pushed on its own) falls back to a route.
  final void Function(String tabId)? onOpenTab;

  const HomePage({super.key, this.onOpenTab});

  void _openTab(BuildContext context, String tabId, String fallbackRoute) {
    final open = onOpenTab;
    if (open != null) {
      open(tabId);
    } else {
      context.push(fallbackRoute);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isWide = AgoraTokens.isWeb(context);
    final gap = isWide ? AgoraTokens.s26 + 6 : AgoraTokens.s22;

    void openNearMe() => _openTab(context, 'nearMe', '/NearMe');

    // The list sections draw their own trailing gap, and nothing at all
    // while they have nothing to show, so a hidden one leaves no double gap.
    final sections = <Widget>[
      const _OrderBanner(),
      _Masthead(
        isWide: isWide,
        // Ranking's explainer screen (`earned_page.dart`), the one home of
        // the explanation.
        onHowEarned: () => openEarned(context),
        onSearch: () => context.push('/SearchScreen'),
      ),
      SizedBox(height: gap),
      _CategoryRow(isWide: isWide),
      SizedBox(height: gap),
      _FeedStrip(
        isWide: isWide,
        gapAfter: gap,
        onSeeAll: onOpenTab == null ? null : () => onOpenTab!('feed'),
      ),
      _NearOpenNow(onSeeAll: openNearMe),
      SizedBox(height: gap),
      _NewStores(isWide: isWide, gapAfter: gap),
      _JustReviewed(isWide: isWide, gapAfter: gap),
      _FreshProducts(isWide: isWide, gapAfter: gap),
      _RecentlyViewedStrip(isWide: isWide, gapAfter: gap),
      _TryRow(isWide: isWide),
    ];

    final Widget body;
    if (isWide) {
      body = SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AgoraTokens.webContentInset,
          vertical: AgoraTokens.s26,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _wideMaxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: sections,
            ),
          ),
        ),
      );
    } else {
      body = Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: AgoraTokens.mobileFrame.width),
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsetsDirectional.fromSTEB(
              AgoraTokens.mobilePageInset,
              AgoraTokens.s10,
              AgoraTokens.mobilePageInset,
              32,
            ),
            children: sections,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            Expanded(child: body),
            // The shared compare picks, while there are any.
            const CompareTray(),
          ],
        ),
      ),
    );
  }
}

// ── 0. Your order ───────────────────────────────────────────────────────────

/// Shown only while the signed-in shopper has an order that is not settled.
/// The same stream the Orders screen reads (`getUserOrders`, empty when
/// signed out), split the same way (`OrdersPartition`).
class _OrderBanner extends ConsumerWidget {
  const _OrderBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(getUserOrders).maybeWhen(
          data: (snapshot) => OrdersPartition.of(
            snapshot.docs.map((doc) => doc.data()),
          ).active,
          orElse: () => const <ShopperOrder>[],
        );
    if (active.isEmpty) return const SizedBox.shrink();

    // The most recently placed active order leads.
    final sorted = List<ShopperOrder>.of(active)
      ..sort((a, b) {
        final left = a.placedAt;
        final right = b.placedAt;
        if (left == null && right == null) return 0;
        if (left == null) return 1;
        if (right == null) return -1;
        return right.compareTo(left);
      });
    final order = sorted.first;
    final many = sorted.length > 1;

    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    void open() {
      // One order opens straight onto its sheet (the route focuses it);
      // several open the list.
      if (!many && order.id.isNotEmpty) {
        context.push(
          '/UserOrders?orderId=${Uri.encodeQueryComponent(order.id)}',
        );
      } else {
        context.push('/UserOrders');
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: AgoraTokens.s18),
      child: Material(
        color: colorScheme.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AgoraTokens.r16),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        child: InkWell(
          onTap: open,
          child: Container(
            // The redesign's banner keeps a primary rule on its start edge.
            decoration: BoxDecoration(
              border: BorderDirectional(
                start: BorderSide(color: colorScheme.primary, width: 4),
              ),
            ),
            padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 12, 14),
            child: Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AgoraTokens.r12),
                  ),
                  child: Icon(
                    Icons.receipt_long_rounded,
                    size: AgoraTokens.icon20,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        l10n.homeOrderBannerTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AgoraTokens.localized(
                          context,
                          AgoraTokens.title15,
                        ).copyWith(color: colorScheme.onSurface),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.homeOrderBannerStatus(
                          orderStoreNameLabel(l10n, order.storeName),
                          orderStatusLabel(l10n, order.status),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AgoraTokens.localized(
                          context,
                          AgoraTokens.body13,
                        ).copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        many
                            ? l10n.homeOrderBannerCtaMany
                            : l10n.homeOrderBannerCta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AgoraTokens.localized(
                          context,
                          AgoraTokens.label125,
                        ).copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.chevron_right_rounded, color: colorScheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── 1. The idea ─────────────────────────────────────────────────────────────

class _Masthead extends StatelessWidget {
  final bool isWide;
  final VoidCallback onHowEarned;
  final VoidCallback onSearch;

  const _Masthead({
    required this.isWide,
    required this.onHowEarned,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final isArabic = AgoraTokens.isArabic(context);
    final base = isWide ? AgoraTokens.displayWeb28 : AgoraTokens.displayMobile24;
    final ideaStyle = isArabic ? AgoraTokens.arabic(base) : base;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  // The live dot of the Ranked masthead: a mint fill (a
                  // surface colour, never text) ringed in the success role.
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: colorScheme.brightness == Brightness.light
                          ? colorScheme.secondaryContainer
                          : colorScheme.secondary,
                      shape: BoxShape.circle,
                      border: Border.all(color: colorScheme.secondary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      l10n.homeTagline,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AgoraTokens.localized(
                        context,
                        AgoraTokens.label125,
                      ).copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AgoraTokens.s10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Text(
                  l10n.homeIdeaLine,
                  style: ideaStyle.copyWith(color: colorScheme.onSurface),
                ),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: onHowEarned,
                style: TextButton.styleFrom(
                  foregroundColor: colorScheme.primary,
                  minimumSize: const Size(44, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  tapTargetSize: MaterialTapTargetSize.padded,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        l10n.homeHowEarnedLink,
                        style: AgoraTokens.localized(
                          context,
                          AgoraTokens.title14,
                        ).copyWith(color: colorScheme.primary),
                      ),
                    ),
                    const SizedBox(width: 2),
                    // `chevron_right` declares matchTextDirection: it mirrors
                    // in Arabic by itself.
                    const Icon(Icons.chevron_right_rounded, size: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
        // From 900 up the web shell's bar already carries the search field.
        if (!isWide) ...<Widget>[
        const SizedBox(width: AgoraTokens.s10),
        Tooltip(
          message: l10n.rankedSearchTooltip,
          child: Material(
            color: colorScheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AgoraTokens.r13),
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onSearch,
              child: SizedBox(
                width: AgoraTokens.iconBox44,
                height: AgoraTokens.iconBox44,
                child: Icon(
                  Icons.search_rounded,
                  size: AgoraTokens.icon20,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
        ],
      ],
    );
  }
}

// ── 2. Categories ───────────────────────────────────────────────────────────

/// Every category but 'All' as one row of chips, in the Ranked strip's order
/// (`discoverCategoryThemes`), each opening its category page. A short way
/// in, not a second board: no counts, no places. The phone row scrolls
/// sideways; desktop wraps (no horizontal scroller under a mouse).
class _CategoryRow extends StatelessWidget {
  final bool isWide;

  const _CategoryRow({required this.isWide});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final categories = discoverCategoryThemes
        .where((theme) => normalizeDiscoverCategory(theme.key) != 'All')
        .toList(growable: false);
    final chips = <Widget>[
      for (final category in categories)
        CategoryChip(
          category: category,
          selected: false,
          onTap: () => openCategoryPage(context, category.key),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _SectionTitle(text: l10n.categories),
        const SizedBox(height: AgoraTokens.s10),
        if (isWide)
          Wrap(spacing: 8, runSpacing: 8, children: chips)
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: <Widget>[
                for (var i = 0; i < chips.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(width: 8),
                  chips[i],
                ],
              ],
            ),
          ),
      ],
    );
  }
}

// ── 2b. From local businesses ───────────────────────────────────────────────

/// How many posts the strip carries (phone scroller).
const int _feedStripMax = 6;

/// How many fit side by side on the desktop composition, which does not
/// scroll sideways (a mouse wheel cannot reach a horizontal scroller).
const int _feedStripWideMax = 4;

/// The photo band of a strip card.
const double _feedCardPhoto = 112;

/// A phone strip card's width.
const double _feedCardWidth = 208;

/// The latest few posts, read from the feed's own For you page
/// (`feedPostsProvider(FeedTab.forYou)`, the same instance the Feed tab
/// shows; the strip never asks for another page). No like counts (BRIEF
/// amendment 2026-11-21) and no rank chip: this is a way into the Feed, not
/// a second feed. Hidden, gap included, while there is nothing loaded:
/// loading, failure and an empty feed all draw nothing.
class _FeedStrip extends ConsumerWidget {
  /// Switches to the Feed tab; null hides "See all" (there is no feed
  /// route to fall back to).
  final VoidCallback? onSeeAll;
  final bool isWide;

  /// The section gap, drawn after the strip only when the strip is drawn.
  final double gapAfter;

  const _FeedStrip({
    required this.onSeeAll,
    required this.isWide,
    required this.gapAfter,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    // `valueOrNull`, not `value`: a failed first page must hide the strip,
    // not rethrow into the front door.
    final posts =
        ref.watch(feedPostsProvider(FeedTab.forYou)).valueOrNull?.posts ??
            const <ShoppingFeedModel>[];
    if (posts.isEmpty) return const SizedBox.shrink();

    final shown =
        posts.take(isWide ? _feedStripWideMax : _feedStripMax).toList();
    final scaler = MediaQuery.textScalerOf(context);
    // Photo, padding, one name line and two caption lines at the reader's
    // text scale. The caption is Flexible, so a shortfall clips it rather
    // than overflowing the card.
    final cardHeight = _feedCardPhoto +
        10 +
        12 +
        scaler.scale(15) * 1.3 +
        4 +
        scaler.scale(13) * 1.6 * 2 +
        6;

    final Widget cards;
    if (isWide) {
      cards = SizedBox(
        height: cardHeight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (var i = 0; i < _feedStripWideMax; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: AgoraTokens.s14),
              Expanded(
                child: i < shown.length
                    ? _FeedCard(post: shown[i])
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      );
    } else {
      cards = SizedBox(
        height: cardHeight,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: shown.length,
          separatorBuilder: (_, __) => const SizedBox(width: AgoraTokens.s10),
          itemBuilder: (context, index) => SizedBox(
            width: _feedCardWidth,
            child: _FeedCard(post: shown[index]),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: _SectionTitle(text: l10n.homeFeedTitle)),
            if (onSeeAll != null) ...<Widget>[
              const SizedBox(width: 8),
              TextButton(
                onPressed: onSeeAll,
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.primary,
                  minimumSize: const Size(44, 44),
                ),
                child: Text(l10n.viewAll),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        cards,
        SizedBox(height: gapAfter),
      ],
    );
  }
}

/// One post: its first photo (decoded at the box) or the category's tint,
/// a play mark on a video post with no photo, the business's name and two
/// lines of the caption. Tapping opens the business, as the feed's "See
/// what it offers" does: there is no per-post route.
class _FeedCard extends StatelessWidget {
  final ShoppingFeedModel post;

  const _FeedCard({required this.post});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final photo = post.photos.isNotEmpty ? post.photos.first : '';
    final isVideo = photo.isEmpty && (post.videoUrl ?? '').trim().isNotEmpty;
    final caption = post.content.trim().replaceAll(RegExp(r'\s+'), ' ');
    final storeId = post.storeId.trim();
    final target = storeId.isNotEmpty ? storeId : post.userId.trim();
    final name = CommerceFallbacks.storeName(
      post.storeName.trim(),
      localizations: l10n,
    );

    return _CardFrame(
      child: InkWell(
        onTap: () => openStorefront(context, target),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              height: _feedCardPhoto,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  StorefrontFrontage(
                    imageUrl: photo,
                    category: post.category,
                  ),
                  if (isVideo)
                    Center(
                      child: Semantics(
                        label: l10n.homeFeedVideo,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerLow,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: colorScheme.outlineVariant,
                            ),
                          ),
                          child: Icon(
                            Icons.play_arrow_rounded,
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AgoraTokens.localized(
                        context,
                        AgoraTokens.title15,
                      ).copyWith(color: colorScheme.onSurface),
                    ),
                    if (caption.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Flexible(
                        child: Text(
                          caption,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AgoraTokens.localized(
                            context,
                            AgoraTokens.body13,
                          ).copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── 3. Near you, open now ───────────────────────────────────────────────────

class _NearOpenNow extends ConsumerWidget {
  final VoidCallback onSeeAll;

  const _NearOpenNow({required this.onSeeAll});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final delivery = ref.watch(deliveryFeeNotifierProvider);
    final hasLocation = delivery.customerLat != 0 && delivery.customerLng != 0;

    final Widget content;
    if (!hasLocation) {
      content = const _NearPrompt();
    } else {
      content = ref.watch(nearMeStoresProvider('All')).when(
            loading: () => const _CardFrame(
              child: SizedBox(
                height: 96,
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
            error: (_, __) => _NearMessage(
              text: l10n.rankedGridErrorTitle,
              actionLabel: l10n.retry,
              onAction: () {
                ref.invalidate(browsingStoresProvider('All'));
                ref.invalidate(rankingStreamProvider('All'));
              },
            ),
            data: (stores) {
              final now = DateTime.now();
              // Open only by structured hours, and only stores with a
              // distance: this list is "near you", already nearest first.
              final open = filterNearMeOpenNow(
                stores,
                openNow: true,
                now: now,
              )
                  .where((store) => store.distanceKm != null)
                  .take(_nearListMax)
                  .toList(growable: false);
              if (open.isEmpty) {
                return _NearMessage(text: l10n.nearMeOpenNowEmpty);
              }
              return _CardFrame(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (var i = 0; i < open.length; i++) ...<Widget>[
                      if (i > 0)
                        Divider(
                          height: AgoraTokens.hairlineWidth,
                          thickness: AgoraTokens.hairlineWidth,
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                      _NearRow(store: open[i], now: now),
                    ],
                  ],
                ),
              );
            },
          );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: _SectionTitle(text: l10n.homeNearTitle)),
            const SizedBox(width: 8),
            TextButton(
              onPressed: onSeeAll,
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.primary,
                minimumSize: const Size(44, 44),
              ),
              child: Text(l10n.viewAll),
            ),
          ],
        ),
        const SizedBox(height: 6),
        content,
      ],
    );
  }
}

class _NearRow extends StatelessWidget {
  final NearMeStore store;
  final DateTime now;

  const _NearRow({required this.store, required this.now});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final meta = nearMeRowMeta(l10n, store);
    final hours =
        openingHoursStatusText(context, store.openingHours, now: now) ?? '';
    final distance = NearMeDistanceParts.of(l10n, store.distanceKm!);

    return InkWell(
      onTap: () => openStorefront(context, store.profileId),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 14, 12),
        child: Row(
          children: <Widget>[
            ClipRRect(
              borderRadius: BorderRadius.circular(AgoraTokens.r11),
              child: SizedBox(
                width: 44,
                height: 44,
                child: StorefrontFrontage(
                  imageUrl: store.photoUrl,
                  category: store.primaryCategory,
                  iconSize: AgoraTokens.icon19,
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
                    store.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AgoraTokens.localized(context, AgoraTokens.title15)
                        .copyWith(color: colorScheme.onSurface),
                  ),
                  if (meta.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AgoraTokens.localized(
                        context,
                        AgoraTokens.label115,
                      ).copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                  if (hours.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      hours,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AgoraTokens.localized(
                        context,
                        AgoraTokens.label115,
                      ).copyWith(
                        color: colorScheme.secondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AgoraTokens.s10),
            Semantics(
              label: distance.spoken,
              excludeSemantics: true,
              child: Text.rich(
                TextSpan(
                  children: <InlineSpan>[
                    TextSpan(
                      text: distance.number,
                      style: AgoraTokens.numerals(AgoraTokens.title15)
                          .copyWith(color: colorScheme.onSurface),
                    ),
                    TextSpan(
                      text: ' ${distance.unit}',
                      style: AgoraTokens.localized(
                        context,
                        AgoraTokens.label115,
                      ).copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
                maxLines: 1,
                // Western digits and their unit read left to right in both
                // languages.
                textDirection: TextDirection.ltr,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// No location yet: one prompt, which asks the app's one location owner
/// (`DeliveryFeeNotifier.getCurrentLocation`, the call Near me makes).
class _NearPrompt extends ConsumerStatefulWidget {
  const _NearPrompt();

  @override
  ConsumerState<_NearPrompt> createState() => _NearPromptState();
}

class _NearPromptState extends ConsumerState<_NearPrompt> {
  bool _asked = false;

  Future<void> _useLocation() async {
    setState(() => _asked = true);
    await ref.read(deliveryFeeNotifierProvider).getCurrentLocation(
          languageCode: Localizations.localeOf(context).languageCode,
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final delivery = ref.watch(deliveryFeeNotifierProvider);
    // Only a failure of a request made here is reported here.
    final issue = _asked ? nearMeLocationIssueText(l10n, delivery.issue) : null;

    return _CardFrame(
      child: Padding(
        padding: const EdgeInsets.all(AgoraTokens.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(AgoraTokens.r12),
                  ),
                  child: Icon(
                    Icons.near_me_outlined,
                    size: AgoraTokens.icon20,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        l10n.homeNearPromptTitle,
                        style: AgoraTokens.localized(
                          context,
                          AgoraTokens.title15,
                        ).copyWith(color: colorScheme.onSurface),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.homeNearPromptBody,
                        style: AgoraTokens.localized(
                          context,
                          AgoraTokens.body13,
                        ).copyWith(color: colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (issue != null) ...<Widget>[
              const SizedBox(height: AgoraTokens.s10),
              Text(
                issue,
                style: AgoraTokens.localized(context, AgoraTokens.body13)
                    .copyWith(color: colorScheme.error),
              ),
            ],
            const SizedBox(height: AgoraTokens.s14),
            OutlinedButton.icon(
              onPressed: delivery.isLoading ? null : _useLocation,
              style: OutlinedButton.styleFrom(
                foregroundColor: colorScheme.primary,
                side: BorderSide(color: colorScheme.outline),
                minimumSize: const Size(44, 44),
              ),
              icon: delivery.isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location_rounded, size: 18),
              label: Text(l10n.nearMeV2UseMyLocation),
            ),
          ],
        ),
      ),
    );
  }
}

class _NearMessage extends StatelessWidget {
  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _NearMessage({required this.text, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return _CardFrame(
      child: Padding(
        padding: const EdgeInsets.all(AgoraTokens.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              text,
              style: AgoraTokens.localized(context, AgoraTokens.body135)
                  .copyWith(color: colorScheme.onSurfaceVariant),
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: AgoraTokens.s10),
              OutlinedButton(
                onPressed: onAction,
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.primary,
                  side: BorderSide(color: colorScheme.outline),
                  minimumSize: const Size(44, 44),
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── 4. What is new ──────────────────────────────────────────────────────────

/// How many cards a desktop strip lays out side by side (it does not scroll).
const int _wideStripMax = 4;

/// "Just now", "5m ago", "3h ago", "2d ago", then a date from 30 days on.
/// Western digits in both languages (`latinDigits`), like order dates.
String _relativeTime(BuildContext context, DateTime when, DateTime now) {
  final l10n = AppLocalizations.of(context)!;
  final elapsed = now.difference(when.toLocal());
  if (elapsed.inMinutes < 1) return l10n.justNow;
  if (elapsed.inHours < 1) {
    return l10n.minutesAgo.replaceAll('{minutes}', '${elapsed.inMinutes}');
  }
  if (elapsed.inDays < 1) {
    return l10n.hoursAgo.replaceAll('{hours}', '${elapsed.inHours}');
  }
  if (elapsed.inDays < 30) {
    return l10n.daysAgo.replaceAll('{days}', '${elapsed.inDays}');
  }
  final locale = Localizations.localeOf(context).languageCode;
  return latinDigits(DateFormat.yMMMd(locale).format(when.toLocal()));
}

/// The route key a store opens on: `owner_id`, else the store id.
String _profileIdOf(StoreModel store) {
  final owner = store.ownerId.trim();
  return owner.isNotEmpty ? owner : store.id.trim();
}

/// A titled strip of cards: a sideways scroller on the phone, a fixed row of
/// [_wideStripMax] on desktop. Draws its trailing gap only when drawn.
class _Strip extends StatelessWidget {
  final String title;
  final int count;
  final Widget Function(BuildContext context, int index) itemBuilder;
  final double cardWidth;
  final double cardHeight;
  final bool isWide;
  final double gapAfter;

  const _Strip({
    required this.title,
    required this.count,
    required this.itemBuilder,
    required this.cardWidth,
    required this.cardHeight,
    required this.isWide,
    required this.gapAfter,
  });

  @override
  Widget build(BuildContext context) {
    final Widget cards;
    if (isWide) {
      cards = SizedBox(
        height: cardHeight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (var i = 0; i < _wideStripMax; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: AgoraTokens.s14),
              Expanded(
                child: i < count
                    ? itemBuilder(context, i)
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      );
    } else {
      cards = SizedBox(
        height: cardHeight,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          itemCount: count,
          separatorBuilder: (_, __) => const SizedBox(width: AgoraTokens.s10),
          itemBuilder: (context, index) => SizedBox(
            width: cardWidth,
            child: itemBuilder(context, index),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _SectionTitle(text: title),
        const SizedBox(height: AgoraTokens.s10),
        cards,
        SizedBox(height: gapAfter),
      ],
    );
  }
}

/// One line of muted meta text.
class _MetaLine extends StatelessWidget {
  final String text;
  final Color? color;

  const _MetaLine(this.text, {this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      // An explicit line height, so the card arithmetic holds for the
      // Arabic face too.
      style: AgoraTokens.localized(context, AgoraTokens.label115).copyWith(
        color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
        height: 1.4,
      ),
    );
  }
}

// ── 4a. New on Agora ────────────────────────────────────────────────────────

const double _newStorePhoto = 96;
const double _newStoreWidth = 188;

/// The newest active stores by `stores.created_at`
/// (`discoverNewStoresProvider`). Hidden while loading, on failure, or with
/// none.
class _NewStores extends ConsumerWidget {
  final bool isWide;
  final double gapAfter;

  const _NewStores({required this.isWide, required this.gapAfter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stores =
        ref.watch(discoverNewStoresProvider).valueOrNull ?? const <StoreModel>[];
    if (stores.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final scaler = MediaQuery.textScalerOf(context);
    final height = _newStorePhoto +
        10 +
        scaler.scale(15) * 1.3 +
        4 +
        scaler.scale(11.5) * 1.4 * 2 +
        2 +
        12;
    final shown =
        stores.take(isWide ? _wideStripMax : stores.length).toList();
    final now = DateTime.now();

    return _Strip(
      title: l10n.discoverNewTitle,
      count: shown.length,
      cardWidth: _newStoreWidth,
      cardHeight: height,
      isWide: isWide,
      gapAfter: gapAfter,
      itemBuilder: (context, i) {
        final store = shown[i];
        final category = firstCategoryOf(store.categories);
        final meta = <String>[
          if (category.isNotEmpty) localizedCategoryTitle(l10n, category),
          if (store.city.trim().isNotEmpty) store.city.trim(),
        ].join(' · ');
        return _CardFrame(
          child: InkWell(
            onTap: () => openStorefront(context, _profileIdOf(store)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                SizedBox(
                  height: _newStorePhoto,
                  child: StorefrontFrontage(
                    imageUrl: store.photoUrl,
                    category: category,
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding:
                        const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          CommerceFallbacks.storeName(
                            store.businessName.trim(),
                            localizations: l10n,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AgoraTokens.localized(
                            context,
                            AgoraTokens.title15,
                          ).copyWith(
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (meta.isNotEmpty) _MetaLine(meta),
                        _MetaLine(
                          l10n.discoverJoined(
                            _relativeTime(context, store.createdAt!, now),
                          ),
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ── 4b. Just reviewed ───────────────────────────────────────────────────────

const double _reviewCardWidth = 252;

/// The latest reviews that have words (`discoverRecentReviewsProvider`):
/// stars, two lines of the review, the reviewer's first name when known,
/// the business, and when. Tapping opens the business.
class _JustReviewed extends ConsumerWidget {
  final bool isWide;
  final double gapAfter;

  const _JustReviewed({required this.isWide, required this.gapAfter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(discoverRecentReviewsProvider).valueOrNull ??
        const <DiscoverReview>[];
    if (reviews.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final scaler = MediaQuery.textScalerOf(context);
    final height = 14 +
        18 +
        8 +
        scaler.scale(13) * 1.6 * 2 +
        8 +
        scaler.scale(14) * 1.3 +
        2 +
        scaler.scale(11.5) * 1.4 +
        14;
    final shown =
        reviews.take(isWide ? _wideStripMax : reviews.length).toList();
    final now = DateTime.now();

    return _Strip(
      title: l10n.discoverReviewsTitle,
      count: shown.length,
      cardWidth: _reviewCardWidth,
      cardHeight: height,
      isWide: isWide,
      gapAfter: gapAfter,
      itemBuilder: (context, i) =>
          _ReviewCard(review: shown[i], now: now),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final DiscoverReview review;
  final DateTime now;

  const _ReviewCard({required this.review, required this.now});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final storeName = CommerceFallbacks.storeName(
      review.store.businessName.trim(),
      localizations: l10n,
    );
    final byline = review.firstName.isEmpty
        ? _relativeTime(context, review.createdAt, now)
        : '${review.firstName} · ${_relativeTime(context, review.createdAt, now)}';

    return _CardFrame(
      child: InkWell(
        onTap: () => openStorefront(context, _profileIdOf(review.store)),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Semantics(
                label: l10n.discoverReviewStars(review.rating),
                excludeSemantics: true,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    for (var s = 1; s <= 5; s++)
                      Icon(
                        s <= review.rating
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 18,
                        color: s <= review.rating
                            ? colorScheme.tertiary
                            : colorScheme.outline,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: Text(
                  review.comment,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AgoraTokens.localized(context, AgoraTokens.body13)
                      .copyWith(color: colorScheme.onSurface),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                storeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AgoraTokens.localized(context, AgoraTokens.title14)
                    .copyWith(color: colorScheme.onSurface),
              ),
              const SizedBox(height: 2),
              _MetaLine(byline),
            ],
          ),
        ),
      ),
    );
  }
}

// ── 4c. Fresh in stores ─────────────────────────────────────────────────────

const double _productPhoto = 132;
const double _productCardWidth = 172;

/// The newest products with a photo, from active stores
/// (`discoverFreshProductsProvider`): photo decoded at its box, name, price
/// in Western digits, the business. Tapping opens the product the way Search
/// does (`openSearchProduct`).
class _FreshProducts extends ConsumerWidget {
  final bool isWide;
  final double gapAfter;

  const _FreshProducts({required this.isWide, required this.gapAfter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(discoverFreshProductsProvider).valueOrNull ??
        const <DiscoverProduct>[];
    if (products.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final scaler = MediaQuery.textScalerOf(context);
    final height = _productPhoto +
        10 +
        scaler.scale(14) * 1.3 * 2 +
        4 +
        scaler.scale(15) * 1.3 +
        2 +
        scaler.scale(11.5) * 1.4 +
        12;
    final shown =
        products.take(isWide ? _wideStripMax : products.length).toList();

    return _Strip(
      title: l10n.discoverFreshTitle,
      count: shown.length,
      cardWidth: _productCardWidth,
      cardHeight: height,
      isWide: isWide,
      gapAfter: gapAfter,
      itemBuilder: (context, i) => _ProductCard(item: shown[i]),
    );
  }
}

class _ProductCard extends ConsumerWidget {
  final DiscoverProduct item;

  const _ProductCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final product = item.product;
    final store = item.store;
    final price = product.price > 0
        ? '${SearchResultCard.formatWholePrice(product.price)} ${l10n.egp}'
        : '';

    return _CardFrame(
      child: InkWell(
        onTap: () => openSearchProduct(context, ref, <String, dynamic>{
          'storeId': product.storeId,
          'productId': product.id,
        }),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(
              height: _productPhoto,
              child: StorefrontFrontage(
                imageUrl: product.photoUrl,
                category: firstCategoryOf(store.categories),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        product.name.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AgoraTokens.localized(
                          context,
                          AgoraTokens.title14,
                        ).copyWith(color: colorScheme.onSurface),
                      ),
                    ),
                    if (price.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        price,
                        maxLines: 1,
                        // Western digits and the currency read left to
                        // right in both languages, as on Search's cards.
                        textDirection: TextDirection.ltr,
                        style: AgoraTokens.numerals(AgoraTokens.title15)
                            .copyWith(color: colorScheme.onSurface),
                      ),
                    ],
                    const SizedBox(height: 2),
                    _MetaLine(
                      CommerceFallbacks.storeName(
                        store.businessName.trim(),
                        localizations: l10n,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── 4d. Recently viewed ─────────────────────────────────────────────────────

const double _recentCardWidth = 196;

/// The stores this device opened last (`recentlyViewedProvider`, kept on the
/// device only). Hidden until there is one.
class _RecentlyViewedStrip extends ConsumerWidget {
  final bool isWide;
  final double gapAfter;

  const _RecentlyViewedStrip({required this.isWide, required this.gapAfter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentlyViewedProvider);
    if (recent.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final scaler = MediaQuery.textScalerOf(context);
    final height = 20 +
        [44.0, scaler.scale(14) * 1.3 + 2 + scaler.scale(11.5) * 1.4]
            .reduce((a, b) => a > b ? a : b);
    final shown =
        recent.take(isWide ? _wideStripMax : recent.length).toList();

    return _Strip(
      title: l10n.discoverRecentTitle,
      count: shown.length,
      cardWidth: _recentCardWidth,
      cardHeight: height,
      isWide: isWide,
      gapAfter: gapAfter,
      itemBuilder: (context, i) {
        final entry = shown[i];
        return _CardFrame(
          child: InkWell(
            onTap: () => openStorefront(context, entry.profileId),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(10, 10, 12, 10),
              child: Row(
                children: <Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AgoraTokens.r11),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: StorefrontFrontage(
                        imageUrl: entry.photoUrl,
                        category: entry.category,
                        iconSize: AgoraTokens.icon19,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Text(
                          CommerceFallbacks.storeName(
                            entry.name,
                            localizations: l10n,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AgoraTokens.localized(
                            context,
                            AgoraTokens.title14,
                          ).copyWith(color: colorScheme.onSurface),
                        ),
                        if (entry.category.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 2),
                          _MetaLine(
                            localizedCategoryTitle(l10n, entry.category),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ── 5. Try something ────────────────────────────────────────────────────────

/// "Surprise me" and Compare, side by side on desktop, stacked on the phone.
class _TryRow extends StatelessWidget {
  final bool isWide;

  const _TryRow({required this.isWide});

  @override
  Widget build(BuildContext context) {
    const surprise = _SurpriseCard();
    const compare = _CompareCard();
    if (isWide) {
      return const IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(child: surprise),
            SizedBox(width: 12),
            Expanded(child: compare),
          ],
        ),
      );
    }
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        surprise,
        SizedBox(height: AgoraTokens.s10),
        compare,
      ],
    );
  }
}

/// Opens a random active store, one open now by its structured hours when
/// any is (`pickSurpriseStore`). Never the one it opened last time.
class _SurpriseCard extends ConsumerStatefulWidget {
  const _SurpriseCard();

  @override
  ConsumerState<_SurpriseCard> createState() => _SurpriseCardState();
}

class _SurpriseCardState extends ConsumerState<_SurpriseCard> {
  bool _busy = false;
  String? _lastId;

  Future<void> _go() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    StoreModel? store;
    var failed = false;
    try {
      store = await pickSurpriseStore(ref, excludeStoreId: _lastId);
    } catch (_) {
      failed = true;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (store == null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              failed ? l10n.discoverSurpriseFailed : l10n.discoverSurpriseNone,
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }
    _lastId = store.id;
    openStorefront(context, _profileIdOf(store));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return _ActionCard(
      icon: Icons.casino_outlined,
      title: l10n.discoverSurpriseTitle,
      line: l10n.discoverSurpriseLine,
      busy: _busy,
      onTap: _go,
    );
  }
}

/// The one way into Compare from here.
class _CompareCard extends StatelessWidget {
  const _CompareCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return _ActionCard(
      icon: Icons.compare_arrows_rounded,
      title: l10n.compareEntryTitle,
      line: l10n.compareEntryLine,
      onTap: () => context.push('/compare'),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String line;
  final bool busy;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.title,
    required this.line,
    required this.onTap,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return _CardFrame(
      child: InkWell(
        onTap: busy ? null : onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 10, 14),
          child: Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AgoraTokens.r12),
                ),
                child: busy
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        icon,
                        size: AgoraTokens.icon20,
                        color: colorScheme.onPrimaryContainer,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      title,
                      style: AgoraTokens.localized(context, AgoraTokens.title15)
                          .copyWith(color: colorScheme.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      line,
                      style: AgoraTokens.localized(context, AgoraTokens.body13)
                          .copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Shared pieces ───────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle({required this.text});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AgoraTokens.localized(context, AgoraTokens.title20)
            .copyWith(color: Theme.of(context).colorScheme.onSurface),
      ),
    );
  }
}

/// A flat white card with the 1px outline-variant edge (redesign `.ma-card`).
class _CardFrame extends StatelessWidget {
  final Widget child;

  const _CardFrame({required this.child});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AgoraTokens.r16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: child,
    );
  }
}
