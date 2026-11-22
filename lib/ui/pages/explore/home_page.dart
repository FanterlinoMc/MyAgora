// DIRECTION CONTRACT — Discover, the front door (redesign Part 1b/1c.4/1d.5)
//
// THESIS: A short front door that says why the app exists and links to the
//   screens that own everything else. It does not repeat their lists: the
//   board lives on Ranked, every store of a category on the category page,
//   what is near on Near me, orders on Orders, messages on Chat.
// ORDER: the order banner (only while the signed-in shopper has an active
//   order) · the idea in one line, with the way to see how a place is earned
//   · every category as an equal tile on its own tint · "From local
//   businesses", a short strip of the latest posts (hidden when there are
//   none; See all opens the Feed tab) · one short "Near you,
//   open now" list, or a prompt to share a location · "What you can do here"
//   (Compare, Order, Chat), each opening its real screen.
// HONESTY: every value is real. The banner reads the same order stream the
//   Orders screen reads and shows the status the business set, never an ETA.
//   "Open now" comes only from structured opening hours (Cairo time): a store
//   without them is never listed as open, and with nothing open the list says
//   so instead of relabelling the nearest stores. No counts of categories.
// NAVIGATION: Ranked and Near me are shell tabs, so they go through
//   [HomePage.onOpenTab] (a pushed `/NearMe` would build a second map); with
//   no callback they fall back to the routes `/Ranked` and `/NearMe`. "How a
//   place is earned" is ranking's `openEarned` (route `/earned`).

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../Models/shopping_feed_model.dart';
import '../../../Widgets/design_tokens.dart';
import '../../../helpers/change_notifiiers.dart';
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
import 'category_page.dart' show openCategoryPage;
import 'category_theme.dart';
import 'components/category_pills.dart' show CategoryChip;
import 'components/storefront.dart' show StorefrontFrontage, openStorefront;
import 'discover_providers.dart';

/// How many open stores the near list shows before "See all".
const int _nearListMax = 5;

/// The widest the desktop composition grows.
const double _wideMaxWidth = 1120;

/// The narrowest a desktop category tile gets before the grid drops a column.
const double _wideTileMin = 224;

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

    void openRanked() => _openTab(context, 'ranked', '/Ranked');
    void openNearMe() => _openTab(context, 'nearMe', '/NearMe');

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
      _Categories(isWide: isWide),
      SizedBox(height: gap),
      // Draws its own trailing gap, and nothing at all while there are no
      // posts, so a hidden strip leaves no double gap.
      _FeedStrip(
        isWide: isWide,
        gapAfter: gap,
        onSeeAll: onOpenTab == null ? null : () => onOpenTab!('feed'),
      ),
      _NearOpenNow(onSeeAll: openNearMe),
      SizedBox(height: gap),
      _WhatYouCanDo(isWide: isWide, onCompare: openRanked),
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
      body: SafeArea(bottom: false, child: body),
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

/// Every category as an equal tile, in the Ranked strip's order (the same
/// `discoverCategoryThemes` source), without 'All'. Each opens its category
/// page. No counts.
class _Categories extends StatelessWidget {
  final bool isWide;

  const _Categories({required this.isWide});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final categories = discoverCategoryThemes
        .where((theme) => normalizeDiscoverCategory(theme.key) != 'All')
        .toList(growable: false);
    const spacing = 8.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _SectionTitle(text: l10n.categories),
        const SizedBox(height: AgoraTokens.s10),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final int columns = isWide
                ? math.max(2, ((width + spacing) / (_wideTileMin + spacing))
                    .floor())
                : (width >= 300 ? 2 : 1);
            final tileWidth =
                ((width - spacing * (columns - 1)) / columns).floorToDouble();

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: <Widget>[
                for (final category in categories)
                  SizedBox(
                    width: tileWidth,
                    child: CategoryChip(
                      category: category,
                      selected: false,
                      expand: true,
                      onTap: () => openCategoryPage(context, category.key),
                    ),
                  ),
              ],
            );
          },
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

// ── 4. What you can do here ─────────────────────────────────────────────────

class _WhatYouCanDo extends StatelessWidget {
  final bool isWide;
  final VoidCallback onCompare;

  const _WhatYouCanDo({required this.isWide, required this.onCompare});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final items = <_DoItem>[
      // Compare lives on a category page; the board is where a category is
      // picked and its "See every store" link leads there.
      _DoItem(
        icon: Icons.compare_arrows_rounded,
        title: l10n.homeDoCompareTitle,
        line: l10n.homeDoCompareLine,
        onTap: onCompare,
      ),
      // Checkout records delivery or in-store collection; the shopper's
      // Orders screen shows the status the business sets.
      _DoItem(
        icon: Icons.receipt_long_rounded,
        title: l10n.homeDoOrderTitle,
        line: l10n.homeDoOrderLine,
        onTap: () => context.push('/UserOrders'),
      ),
      _DoItem(
        icon: Icons.chat_bubble_outline_rounded,
        title: l10n.homeDoChatTitle,
        line: l10n.homeDoChatLine,
        onTap: () => context.push('/ChatList'),
      ),
    ];

    final Widget cards;
    if (isWide) {
      cards = IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (var i = 0; i < items.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 12),
              Expanded(child: _CardFrame(child: _DoRow(item: items[i]))),
            ],
          ],
        ),
      );
    } else {
      cards = _CardFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (var i = 0; i < items.length; i++) ...<Widget>[
              if (i > 0)
                Divider(
                  height: AgoraTokens.hairlineWidth,
                  thickness: AgoraTokens.hairlineWidth,
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              _DoRow(item: items[i]),
            ],
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _SectionTitle(text: l10n.homeDoTitle),
        const SizedBox(height: AgoraTokens.s10),
        cards,
      ],
    );
  }
}

class _DoItem {
  final IconData icon;
  final String title;
  final String line;
  final VoidCallback onTap;

  const _DoItem({
    required this.icon,
    required this.title,
    required this.line,
    required this.onTap,
  });
}

class _DoRow extends StatelessWidget {
  final _DoItem item;

  const _DoRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: item.onTap,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(14, 14, 10, 14),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(AgoraTokens.r12),
              ),
              child: Icon(
                item.icon,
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
                    item.title,
                    style: AgoraTokens.localized(context, AgoraTokens.title15)
                        .copyWith(color: colorScheme.onSurface),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.line,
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
