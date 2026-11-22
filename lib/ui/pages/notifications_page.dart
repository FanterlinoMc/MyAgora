// DIRECTION CONTRACT — Notifications (`/NotificationsPage`)
//
// NO SPEC SCREEN COVERS THIS. The specification is 26 screens, 1a–1f, 2a–2i,
// 3a–3c and 4a–4h, and none of them is a notification centre. This screen
// therefore EXTENDS the system rather than following a drawing: the row is 2f's
// order card reduced to one band, the filters are 3b's filter rail and its
// "checkbox 17 r5", the header is 2f's, and every measurement comes from
// `AgoraTokens`. It shares its furniture and its time formatting with the two
// messaging screens through `chat_sections.dart`.
//
// THESIS: a notification is a thing that happened, and the only questions are
//   what, when, and is it still waiting. So the row is the sentence and the
//   age, grouped under the day it happened, and the unread ones are tinted
//   rather than badged — an inbox where every row carries a marker has no
//   markers.
//
// OWN-WORLD: themed throughout — this is the account's own inbox inside the
//   app's chrome, not signage. The one plum surface, the tint on an unread
//   row and the dot on its glyph, follows `colorScheme.primary` /
//   `primaryContainer`, so it is a real colour in both themes.
//
// HONESTY — WHAT THIS APP ACTUALLY SENDS
//   Five types reach a real sender, and those are the five this screen draws
//   as first-class things:
//     · newOrder           — `sendNewOrderNotification`, from checkout, to the
//                            store owner.
//     · orderStatusUpdate  — `sendOrderStatusUpdateNotification`, from the
//                            store's fulfilment ladder, to the shopper.
//     · orderCancelled     — `sendOrderCancelledByShopperNotification`
//                            (2026-09-15), from the shopper's cancel action,
//                            to the store owner. Unlike `dailySummary` below,
//                            this one DOES have a sender in `lib/`; it only
//                            lands once backend's
//                            `20260916_notify_store_on_shopper_cancel.sql` is
//                            applied (CTO, STATUS §1.7), so its filter is its
//                            own row rather than merged into
//                            `orderStatusUpdate`, unconditionally like every
//                            other row here — nothing in this screen is
//                            gated by role or by whether one has arrived yet.
//     · newMessage         — `MessagesPro.sendMessage`, to the other side of a
//                            conversation.
//     · test               — `testNotification`, a developer affordance that
//                            does write a real row.
//     · cafeTabOpened /    — the counter's pair, written by backend's
//       cafeRound            `20260924_notify_store_on_new_order.sql` trigger
//                            (NOT applied, and no client writes them), when a
//                            QR guest opens a tab or sends another round.
//                            Drawn with the café glyph and governed by the
//                            "New orders" filter row: they are new orders
//                            arriving at a counter. A row whose `type` the
//                            parser does not recognise is still drawn as one
//                            when its `data` says `order_type = 'in_store'` —
//                            `notificationIsCafeTabEvent` — so a spelling the
//                            trigger picks that this app has not heard of
//                            cannot degrade to a bare `general` bell.
//   `general` is the parser's fallback for a type it does not recognise, so it
//   is drawn but never claimed as a category. `dailySummary` has NO sender
//   anywhere in `lib/` and `20260321_add_notification_rpc.sql` would refuse a
//   cross-user one, so the filter row for it is gone: a control that filters a
//   category nothing produces is furniture. Nothing is hidden by its removal —
//   the provider's default for it is `true`.
//   THE NOTIFICATION SETTINGS PAGE IS BACK (2026-09-26), and for the same
//   reason it was deleted. What was deleted was six switches that gated
//   nothing: an in-memory `NotificationSettingsNotifier` that persisted
//   nothing, reset every launch, and was read only by an adapter with no
//   readers. What is here now gates something — `NotificationAlertPreferences`
//   is stored on the device and is read by
//   `NotificationCenterController._showLocalNotification`, which is the one
//   place in the app that decides whether a banner appears. Sound and vibration
//   did NOT come back: on Android they belong to the channel, which the OS owns
//   once it is registered.
//   TWO CONTROLS, TWO QUESTIONS, and the header carries both: the funnel is the
//   FILTERS — what this list is showing right now, in memory, reset every launch
//   (`filteredNotificationsProvider` really does apply them) — and the slider is
//   the PREFERENCES, `/NotificationSettings`, what the reader is told about at
//   all. A kind switched off there still arrives here and still counts on the
//   bell; nothing in this app deletes a notification the reader has not swiped.
//
// HONESTY — THE ENGLISH THIS SCREEN CANNOT BE SENT
//   `notification_repository.dart` composes every title and body in English —
//   'New order #1043', 'Your order is now preparing.' — and stores them on the
//   row, so an Arabic reader was shown English. That cannot be fixed where it
//   is written without a migration (the rows already in the table are English
//   too), but it CAN be fixed where it is read: the same repository also stores
//   the structured `data` those sentences were built from — `order_number`,
//   `customer_name`, `total_amount`, `sender_name`, `status`. So
//   `notificationTitleOf` and `notificationBodyOf` (`chat_sections.dart`,
//   shared with the OS/browser banner) re-compose the sentence in the reader's
//   language from that data and fall back to the stored string only when the
//   payload cannot support it.
//   The status word comes from `orderStatusLabel`, the same vocabulary screens
//   2f and 4f print, so a notification and the order card cannot disagree.
//   WHAT REMAINS ENGLISH: a `general` notification carries no structured data
//   at all, so its stored title and body are printed verbatim — there is
//   nothing else true to print. Reported rather than papered over.
//
// HONESTY — WHERE A TAP GOES
//   Tapping still calls `NotificationActions.openNotification`. An
//   `orderStatusUpdate` is addressed to the SHOPPER (the RPC enforces
//   `orders.user_id = p_user_id`), so since 2026-09-14 it lands on the
//   shopper's own order history, `/UserOrders`, whatever `routeName` the row
//   carries: rows written before then still say `/OrderDetail`, the STORE's
//   order page, and `_resolveTarget` checks the type before the stored route.
//   A `newOrder` goes to the store owner and still opens `/OrderDetail`.
//   SINCE 2026-09-24 one status row goes somewhere else: a café tab
//   (`data.order_type` = `'in_store'`, or a `table_id`) carrying its order,
//   store and table opens `cloudehub_order`, the guest's own in-store order
//   page, because a tab is read with its rounds and its table rather than as a
//   line in the marketplace history. Its glyph is the cup, not the delivery
//   van. A tab missing any of those three handles still falls back to
//   `/UserOrders`, which does list in-store orders.
//
// WIDTHS THIS WAS BUILT AGAINST
//   ≥900: filter rail 264 + a 1px rule + the pane, with the list centred at
//        min(pane − 64, 720) — a notification body is prose and takes 4g's
//        reading measure. 900 → pane 635, list 571; 1024 → 759 / 695;
//        1272 → 1007 / 720; 1440 → 1175 / 720. The rail's inside is 232, and a
//        filter row spends 17 on its box and 12 on the gap, leaving 203 for a
//        label that is allowed two lines.
//   ≤899: min(424, viewport). A row's inside is 388 − 32 = 356 at the frame and
//        252 at 320; less a 44 glyph box and its 14 gap, the text column is 298
//        and 194. The title takes three fifths of that against the age's two —
//        178 / 116 at the frame, 116 / 76 at 320 — which is the 3:2 split
//        screen 2f uses on its own header, and for the same reason: an age
//        sized by its content is a non-flexible child, so a long store name
//        beside it would push the row past its width. Both ellipsise instead.
//
// REDESIGN PASS, 2026-11-22 (the palette of `docs/design/redesign/`; there is
//   no prototype screen for notifications, so the chat screen's furniture is
//   used). Same elements, same order. Every row is a flat white card
//   (`surfaceContainerLow`, 1px `outlineVariant`, r14); an unread row is the
//   plum tint (`primaryContainer`) with a plum glyph and dot, and its title
//   stays bold, so unread is never colour alone. The filter rail is a white
//   panel beside the paper pane; a checked filter is `primary` with an
//   `onPrimary` tick, an unchecked one a control edge (`outline`). The sheet
//   is a white card. Nothing here is the dark-signage `AgoraTokens.accent`.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../Models/notification_model.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/notification_provider.dart';
import 'User/orders_data.dart' show orderLocaleInt;
import 'chat_sections.dart';

/// The filter categories this app can actually produce.
///
/// `dailySummary` is deliberately absent — see the contract above.
enum _NotificationFilter {
  newOrders,
  newMessages,
  orderStatus,
  cancelled,
  general,
  read,
}

/// Screen: Notifications — reached from the feed's bell, `/NotificationsPage`.
class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);

    // Both compositions are described here and only chosen inside the layout
    // callback: every `ref.watch` they make must run while this element is
    // building, not later during layout. Screen 2f's rule.
    const Widget header = _PageHeader(showFilterButton: true);
    const Widget headerWithoutFilters = _PageHeader(showFilterButton: false);
    const Widget list = _NotificationList();

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= AgoraTokens.webBreakpoint) {
          return Scaffold(
            backgroundColor: theme.colorScheme.surface,
            body: SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  ColoredBox(
                    color: theme.colorScheme.surfaceContainerLow,
                    child: const _FilterRail(),
                  ),
                  VerticalDivider(
                    width: AgoraTokens.hairlineWidth,
                    thickness: AgoraTokens.hairlineWidth,
                    color: AgoraTokens.hairlineOn(context),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, paneConstraints) {
                        final double raw = paneConstraints.maxWidth -
                            AgoraTokens.webContentInset * 2;
                        final double available =
                            raw <= 0 ? paneConstraints.maxWidth : raw;
                        // Written out rather than `clamp`, which returns `num`.
                        final double content =
                            available > AgoraTokens.webReadingColumnMax
                                ? AgoraTokens.webReadingColumnMax
                                : available;

                        return Center(
                          child: SizedBox(
                            width: content,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                headerWithoutFilters,
                                const Expanded(child: list),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: theme.colorScheme.surface,
          body: SafeArea(
            bottom: false,
            child: Center(
              // min(424, viewport) — the frame the spec was drawn at.
              child: SizedBox(
                width: AgoraTokens.mobileFrame.width,
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AgoraTokens.mobilePageInset,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      header,
                      const Expanded(child: list),
                    ],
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

/// The title, what is waiting, and the two things that can be done to the
/// whole inbox.
class _PageHeader extends ConsumerWidget {
  final bool showFilterButton;

  const _PageHeader({required this.showFilterButton});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final int unread = ref.watch(notificationUnreadCountProvider);
    final String language = ref.currentLanguage;

    return Padding(
      padding: const EdgeInsetsDirectional.only(
        top: AgoraTokens.s10,
        bottom: AgoraTokens.s14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              MessagingIconButton(
                icon: messagingBackIcon(context),
                tooltip: l10n.back,
                onTap: () => _goBack(context),
              ),
              const SizedBox(width: AgoraTokens.s14),
              Expanded(
                child: Text(
                  l10n.notifications,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.displayMobile22)
                      .copyWith(color: theme.colorScheme.onSurface),
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              // The glyph buttons carry their own 44 target, so they sit
              // side by side with no gap of their own.
              MessagingIconButton(
                icon: Icons.done_all_rounded,
                tooltip: l10n.markAllAsRead,
                // Disabled rather than hidden: the control's absence would read
                // as a missing feature, and its greyed state as "nothing to
                // do", which is the truth.
                onTap: unread > 0
                    ? () =>
                        ref.read(notificationActionsProvider).markAllAsRead()
                    : null,
              ),
              // What the reader is TOLD ABOUT, as opposed to the filters beside
              // it, which are what the list is SHOWING. Two different questions,
              // two different controls, and the screen behind this one says
              // which is which.
              MessagingIconButton(
                icon: Icons.tune_rounded,
                tooltip: l10n.notificationSettings,
                onTap: () => context.pushNamed('NotificationSettings'),
              ),
              if (showFilterButton) ...<Widget>[
                MessagingIconButton(
                  icon: Icons.filter_list_rounded,
                  tooltip: l10n.filters,
                  onTap: () => _showFilters(context),
                ),
              ],
            ],
          ),
          const SizedBox(height: 4),
          Text(
            unread > 0
                ? l10n.notificationsUnreadCount(
                    unread,
                    orderLocaleInt(language, unread),
                  )
                : l10n.notificationsAllReadNote,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref.localizedStyle(AgoraTokens.body125).copyWith(
                  color: unread > 0
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }

  /// `pop` only when there is something to pop back to: this route is
  /// reachable by URL on web, and by a notification tap from a cold start,
  /// where popping would leave a blank history entry. Screen 2f's rule.
  void _goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  void _showFilters(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      // A sheet is a card: white on the paper page.
      backgroundColor: theme.colorScheme.surfaceContainerLow,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AgoraTokens.sheetTopRadius),
        ),
      ),
      builder: (_) => const NotificationFiltersSheet(),
    );
  }
}

/// The list, grouped by the day each notification arrived.
class _NotificationList extends ConsumerWidget {
  const _NotificationList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AsyncValue<List<NotificationModel>> notificationsAsync =
        ref.watch(filteredNotificationsProvider);
    // Whether anything exists at all, as opposed to anything surviving the
    // filters: a reader who has hidden every category must not be told they
    // have never been notified.
    final bool hasAnyAtAll =
        ref.watch(notificationCenterProvider).notifications.isNotEmpty;

    return notificationsAsync.when(
      loading: () => const Center(
        child: SizedBox(
          width: AgoraTokens.icon24,
          height: AgoraTokens.icon24,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      // `userNotificationsProvider` puts an English sentence in the error, so
      // the sentence shown is this app's rather than its.
      error: (error, stack) => MessagingNotice(
        icon: Icons.wifi_off_rounded,
        title: l10n.notificationsLoadFailed,
        actionLabel: l10n.tryAgain,
        onAction: () => ref.read(notificationActionsProvider).refresh(),
      ),
      data: (notifications) {
        if (notifications.isEmpty) {
          return RefreshIndicator(
            onRefresh: () => ref.read(notificationActionsProvider).refresh(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: <Widget>[
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.5,
                  child: MessagingNotice(
                    icon: Icons.notifications_none_rounded,
                    title: hasAnyAtAll
                        ? l10n.notificationsFilteredEmptyTitle
                        : l10n.allCaughtUp,
                    body: hasAnyAtAll
                        ? l10n.notificationsFilteredEmptyBody
                        : l10n.notificationsEmptyBody,
                    tinted: true,
                  ),
                ),
              ],
            ),
          );
        }

        final List<_NotificationGroup> groups = _groupByDay(notifications);

        return RefreshIndicator(
          onRefresh: () => ref.read(notificationActionsProvider).refresh(),
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsetsDirectional.only(
              bottom: AgoraTokens.s26 + MediaQuery.paddingOf(context).bottom,
            ),
            itemCount: groups.length,
            itemBuilder: (context, index) {
              final _NotificationGroup group = groups[index];
              return Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: AgoraTokens.s18,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _DayLabel(day: group.day),
                    for (final NotificationModel notification
                        in group.notifications)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(bottom: 6),
                        child: _NotificationRow(notification: notification),
                      ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  /// Newest day first, and newest notification inside each day.
  static List<_NotificationGroup> _groupByDay(
    List<NotificationModel> notifications,
  ) {
    final Map<DateTime, List<NotificationModel>> byDay =
        <DateTime, List<NotificationModel>>{};
    for (final NotificationModel notification in notifications) {
      final DateTime local = notification.createdAt.toLocal();
      final DateTime key = DateTime(local.year, local.month, local.day);
      byDay.putIfAbsent(key, () => <NotificationModel>[]).add(notification);
    }

    final List<DateTime> days = byDay.keys.toList()
      ..sort((left, right) => right.compareTo(left));
    return days
        .map(
          (day) => _NotificationGroup(
            day: day,
            notifications: byDay[day]!
              ..sort(
                (left, right) => right.createdAt.compareTo(left.createdAt),
              ),
          ),
        )
        .toList(growable: false);
  }
}

class _NotificationGroup {
  final DateTime day;
  final List<NotificationModel> notifications;

  const _NotificationGroup({
    required this.day,
    required this.notifications,
  });
}

/// "TODAY" — the system's eyebrow, with its caps tracking cleared in Arabic.
class _DayLabel extends ConsumerWidget {
  final DateTime day;

  const _DayLabel({required this.day});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool isArabic = AgoraTokens.isArabic(context);
    final String label = messagingDayLabel(l10n, day);
    // Positive tracking pulls Arabic's cursive joins apart, so the eyebrow's
    // 1.2 is cleared with the script — the fix 2f documents.
    final TextStyle base = ref.localizedStyle(AgoraTokens.eyebrow10);

    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AgoraTokens.s10,
        bottom: AgoraTokens.s10,
      ),
      child: Text(
        // A numeric date is not a word and is not shouted.
        isArabic ? label : label.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textDirection: _isNumericDate(label) ? TextDirection.ltr : null,
        style: (isArabic ? base.copyWith(letterSpacing: 0) : base)
            .copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
    );
  }

  static bool _isNumericDate(String label) =>
      RegExp(r'^\d{1,2}/\d{1,2}/\d{4}$').hasMatch(label);
}

/// One notification.
///
/// A `Row` of one fixed 44 glyph box and one `Expanded` column, so the text
/// absorbs every width from 320 up and the row cannot overflow. Swiping it
/// away still deletes it, which is the only destructive action on the screen
/// and the one the shipped tile already had.
class _NotificationRow extends ConsumerWidget {
  final NotificationModel notification;

  const _NotificationRow({required this.notification});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final bool isUnread = !notification.isRead;
    final String title = notificationTitleOf(l10n, notification);
    final String body = notificationBodyOf(l10n, notification);
    final String stamp = messagingAgoStamp(l10n, notification.createdAt);

    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => ref
          .read(notificationActionsProvider)
          .deleteNotification(notification.id),
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: AgoraTokens.s22),
        decoration: BoxDecoration(
          color: theme.colorScheme.error,
          borderRadius: BorderRadius.circular(AgoraTokens.r14),
        ),
        child: Icon(
          Icons.delete_outline_rounded,
          color: theme.colorScheme.onError,
          size: AgoraTokens.icon19,
        ),
      ),
      child: Semantics(
        button: true,
        label: title,
        child: Material(
          // A flat card. The plum tint is the unread marker on the surface,
          // the dot on the glyph box and the bold title the rest of it. The
          // border is uniform on all four sides, so it may carry a radius.
          color: isUnread
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AgoraTokens.r14),
            side: BorderSide(
              color: AgoraTokens.hairlineOn(context),
              width: AgoraTokens.hairlineWidth,
            ),
          ),
          child: InkWell(
            onTap: () => ref
                .read(notificationActionsProvider)
                .openNotification(context, notification),
            borderRadius: BorderRadius.circular(AgoraTokens.r14),
            hoverColor: AgoraTokens.controlSurfaceOn(context),
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AgoraTokens.s16,
                  vertical: AgoraTokens.s14,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _TypeGlyph(
                      type: notification.type,
                      isUnread: isUnread,
                      icon: notification.type ==
                                  NotificationType.orderStatusUpdate &&
                              notificationIsCafeTab(notification)
                          ? Icons.local_cafe_outlined
                          : null,
                    ),
                    const SizedBox(width: AgoraTokens.s14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Expanded(
                                flex: 3,
                                child: Text(
                                  title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: ref
                                      .localizedStyle(
                                        isUnread
                                            ? AgoraTokens.title15
                                            : AgoraTokens.label13,
                                      )
                                      .copyWith(
                                        color: theme.colorScheme.onSurface,
                                      ),
                                ),
                              ),
                              if (stamp.isNotEmpty) ...<Widget>[
                                const SizedBox(width: AgoraTokens.s10),
                                Flexible(
                                  flex: 2,
                                  child: Align(
                                    alignment: AlignmentDirectional.centerEnd,
                                    child: Text(
                                      stamp,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: ref
                                          .localizedStyle(AgoraTokens.label115)
                                          .copyWith(
                                            color: theme
                                                .colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (body.isNotEmpty) ...<Widget>[
                            const SizedBox(height: 4),
                            Text(
                              body,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: ref
                                  .localizedStyle(AgoraTokens.body125)
                                  .copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ],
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
  }
}

/// What kind of thing happened, and whether it is still waiting.
///
/// One plum, not five invented hues: the difference between an order and a
/// message is carried by the glyph. An unread glyph is plum on the card colour
/// (the row around it is plum-tinted); a read one is the muted role on the
/// quiet fill, so a full inbox does not read as a wall of plum.
class _TypeGlyph extends StatelessWidget {
  final NotificationType type;
  final bool isUnread;

  /// Overrides the glyph the type would pick. Used for a café tab, whose
  /// status row must not carry the delivery van: nothing is being driven
  /// anywhere, the order is at a table.
  final IconData? icon;

  const _TypeGlyph({required this.type, required this.isUnread, this.icon});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Color foreground = isUnread
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;

    final Widget box = Container(
      width: AgoraTokens.iconBox44,
      height: AgoraTokens.iconBox44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isUnread
            ? theme.colorScheme.surfaceContainerLow
            : AgoraTokens.controlSurfaceOn(context),
        borderRadius: BorderRadius.circular(AgoraTokens.r13),
      ),
      child: Icon(
        icon ?? _iconFor(type),
        size: AgoraTokens.icon19,
        color: foreground,
      ),
    );

    if (!isUnread) return box;

    return SizedBox(
      width: AgoraTokens.iconBox44,
      height: AgoraTokens.iconBox44,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          box,
          PositionedDirectional(
            end: -2,
            top: -2,
            child: Container(
              width: AgoraTokens.s10,
              height: AgoraTokens.s10,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                shape: BoxShape.circle,
                // The ring is the unread row's own tint, so the dot reads as
                // cut out of the row rather than stuck on it.
                border: Border.all(
                  color: theme.colorScheme.primaryContainer,
                  width: 2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static IconData _iconFor(NotificationType type) {
    switch (type) {
      case NotificationType.newOrder:
        return Icons.shopping_bag_outlined;
      case NotificationType.newMessage:
        return Icons.chat_bubble_outline_rounded;
      case NotificationType.orderStatusUpdate:
        return Icons.local_shipping_outlined;
      case NotificationType.orderCancelled:
        return Icons.cancel_outlined;
      // The café glyph the status rows already use for a tab (`_TypeGlyph`'s
      // `icon` override), now the type's own.
      case NotificationType.cafeTabOpened:
      case NotificationType.cafeRound:
        return Icons.local_cafe_outlined;
      case NotificationType.dailySummary:
        return Icons.insights_outlined;
      case NotificationType.general:
      case NotificationType.test:
        return Icons.notifications_none_rounded;
    }
  }
}

// The title and body are composed by `notificationTitleOf` /
// `notificationBodyOf` in `chat_sections.dart`, shared with the OS/browser
// banner so the two cannot disagree.

// ── Filters ─────────────────────────────────────────────────────────────────

/// The filter rail, above 900 — 3b's "Filter rail 264 w with 1px divider",
/// which is the system's own answer to a column of controls.
class _FilterRail extends ConsumerWidget {
  const _FilterRail();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    return SizedBox(
      width: AgoraTokens.filterRailWidth,
      child: ListView(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AgoraTokens.s16,
          vertical: AgoraTokens.s18,
        ),
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  l10n.filters,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ref
                      .localizedStyle(AgoraTokens.title15)
                      .copyWith(color: theme.colorScheme.onSurface),
                ),
              ),
              const SizedBox(width: AgoraTokens.s10),
              const _ResetButton(),
            ],
          ),
          const SizedBox(height: AgoraTokens.s10),
          ..._filterRows(),
        ],
      ),
    );
  }
}

/// The same controls on a phone, where there is no room for a rail.
class NotificationFiltersSheet extends ConsumerWidget {
  const NotificationFiltersSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        // Bounded before it is filled.
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AgoraTokens.mobilePageInset,
            vertical: AgoraTokens.s18,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.filterNotifications,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.title17)
                          .copyWith(color: theme.colorScheme.onSurface),
                    ),
                  ),
                  const SizedBox(width: AgoraTokens.s10),
                  const _ResetButton(),
                ],
              ),
              const SizedBox(height: AgoraTokens.s10),
              ..._filterRows(),
            ],
          ),
        ),
      ),
    );
  }
}

List<Widget> _filterRows() => const <Widget>[
      _FilterRow(filter: _NotificationFilter.newOrders),
      _FilterRow(filter: _NotificationFilter.newMessages),
      _FilterRow(filter: _NotificationFilter.orderStatus),
      _FilterRow(filter: _NotificationFilter.cancelled),
      _FilterRow(filter: _NotificationFilter.general),
      _FilterRow(filter: _NotificationFilter.read),
    ];

class _ResetButton extends ConsumerWidget {
  const _ResetButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;

    return Semantics(
      button: true,
      label: l10n.reset,
      child: TextButton(
        onPressed: () =>
            ref.read(notificationFiltersProvider.notifier).resetFilters(),
        child: ExcludeSemantics(
          child: Text(
            l10n.reset,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ref
                .localizedStyle(AgoraTokens.label13)
                .copyWith(color: Theme.of(context).colorScheme.primary),
          ),
        ),
      ),
    );
  }
}

/// One filter — 3b's "checkbox 17 r5".
///
/// The painted box is 17, which is under [AgoraTokens.minTarget]; the row
/// around it supplies the target, the arrangement `iconButton30` documents.
class _FilterRow extends ConsumerWidget {
  final _NotificationFilter filter;

  const _FilterRow({required this.filter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final NotificationFilters filters = ref.watch(notificationFiltersProvider);
    final NotificationFiltersNotifier notifier =
        ref.read(notificationFiltersProvider.notifier);
    final Color accent = theme.colorScheme.primary;

    final bool value;
    final String label;
    final void Function(bool) onChanged;
    switch (filter) {
      case _NotificationFilter.newOrders:
        value = filters.showNewOrders;
        label = l10n.newOrders;
        onChanged = notifier.toggleNewOrders;
        break;
      case _NotificationFilter.newMessages:
        value = filters.showNewMessages;
        label = l10n.newMessages;
        onChanged = notifier.toggleNewMessages;
        break;
      case _NotificationFilter.orderStatus:
        value = filters.showOrderStatusUpdates;
        label = l10n.orderStatusUpdates;
        onChanged = notifier.toggleOrderStatusUpdates;
        break;
      case _NotificationFilter.cancelled:
        value = filters.showOrderCancelled;
        // Reuses the existing status-word getter (also used for the order
        // status label in orders_sections.dart, wall_display.dart and
        // table_management_grid.dart): no new string needed.
        label = l10n.cancelled;
        onChanged = notifier.toggleOrderCancelled;
        break;
      case _NotificationFilter.general:
        value = filters.showGeneralNotifications;
        label = l10n.notifications;
        onChanged = notifier.toggleGeneralNotifications;
        break;
      case _NotificationFilter.read:
        value = filters.showReadNotifications;
        label = l10n.readNotifications;
        onChanged = notifier.toggleReadNotifications;
        break;
    }

    return Semantics(
      checked: value,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AgoraTokens.r11),
        child: InkWell(
          onTap: () => onChanged(!value),
          borderRadius: BorderRadius.circular(AgoraTokens.r11),
          child: ExcludeSemantics(
            child: Container(
              constraints: const BoxConstraints(
                minHeight: AgoraTokens.minTarget,
              ),
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AgoraTokens.s10,
                vertical: AgoraTokens.s10,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: AgoraTokens.checkbox17,
                    height: AgoraTokens.checkbox17,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: value ? accent : Colors.transparent,
                      borderRadius: BorderRadius.circular(AgoraTokens.r5),
                      // A control edge, not a decorative rule: `outline`
                      // holds 3:1 on the white rail where the rule would not.
                      border: value
                          ? null
                          : Border.all(
                              color: theme.colorScheme.outline,
                              width: AgoraTokens.hairlineWidth,
                            ),
                    ),
                    child: value
                        ? Icon(
                            Icons.check_rounded,
                            size: AgoraTokens.icon13,
                            color: theme.colorScheme.onPrimary,
                          )
                        : null,
                  ),
                  const SizedBox(width: AgoraTokens.s14),
                  // The only flexible child against one 17px box: the label
                  // absorbs the rail's 203 and wraps rather than overflowing.
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: ref
                          .localizedStyle(AgoraTokens.body135)
                          .copyWith(color: theme.colorScheme.onSurface),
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
}
