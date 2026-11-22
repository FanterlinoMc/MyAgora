// DIRECTION CONTRACT — Messaging, the parts the list and the conversation share
//
// NO SPEC SCREEN COVERS THIS. The specification is 26 screens, 1a–1f, 2a–2i,
// 3a–3c and 4a–4h, and none of them is a chat or a notification. So these
// screens EXTEND the system rather than follow a drawing: every measurement
// comes from `AgoraTokens`, every control is one the spec already defines
// somewhere else (2f's status pill and header button, 3b's filter checkbox,
// 2c's avatar row), and the one new token —
// `AgoraTokens.webConversationRailWidth` — carries its reasoning where it is
// declared.
//
// OWN-WORLD: messaging is the account's correspondence inside the app's
//   chrome, so it is theme-driven throughout — `colorScheme` roles,
//   `hairlineOn(context)`, `accentOn(context)`. Nothing here is signage.
//   Since the 2026-11-22 redesign pass the filled surfaces (the sender's own
//   bubble, the unread badge, the notice's one button) are
//   `colorScheme.primary` with `onPrimary` content: plum #6B2D5C with white on
//   the light paper page, light plum with dark plum in dark. Cards are
//   `surfaceContainerLow` with a 1px `outlineVariant` border; quiet fills
//   (the other side's bubble, the composer, the avatar monogram) are
//   `AgoraTokens.controlSurfaceOn(context)`; a selected row is
//   `primaryContainer`. Never the dark-signage `AgoraTokens.accent`.
//
// HONESTY:
//   · `streams_providers.dart` writes English placeholders into conversation
//     rows it could not resolve — 'Store unavailable', 'Customer', and
//     'Started a conversation' for a room with no message yet. They are
//     absences, not names, so they are mapped back to localised copy at render
//     time ([conversationNameLabel], [conversationPreviewLabel]) and the raw
//     value is kept wherever it is *persisted*.
//   · A CHAT ROOM'S STORED NAME KEEPS ITS STORED VALUE. `MessagesPro.saveRoom`
//     is given `storeName` as the row holds it, by every caller, and nothing
//     here changes that: only the title this reader sees is localised.
//     Stamping one reader's language onto a shared record is the mistake 2f
//     documented, and this file does not repeat it.
//   · There is no typing indicator, no delivery receipt and no presence in
//     this backend, so none is drawn. `messages.is_read` is written by
//     `markConversationAsRead` for the *reader*, which is an unread count, not
//     a "seen by them" tick — so it is spent on the count and nothing else.
//   · An attachment renders only when `messages.media_url` already holds an
//     absolute URL. The column exists and `sendMessageSafe` writes it; no
//     storage bucket is guessed for a value that is not one.
//
// RTL — WHERE THE BUBBLE SITS
//   A bubble's side follows the SENDER, and the whole composition mirrors with
//   the reader's language: the sender's own messages sit on the trailing edge
//   in both directions (right in English, left in Arabic), which is what
//   messaging apps in both scripts do. That is `AlignmentDirectional` plus
//   `BorderRadiusDirectional` — the small "tail" corner is `bottomEnd` on a
//   sent bubble and `bottomStart` on a received one, so the cut corner mirrors
//   with the bubble instead of landing on the wrong side in Arabic, which is
//   what the shipped absolute `bottomLeft`/`bottomRight` did.
//   The TEXT inside is a separate question: a message typed in Arabic must
//   read right-to-left even in an English interface, so each bubble resolves
//   its own direction from the message's first strong character
//   ([messageTextDirection]) and falls back to the page's direction when the
//   message has none — a number, an emoji, a bare link.

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../Models/notification_model.dart';
import '../../Widgets/design_tokens.dart';
import '../../helpers/localization_helper.dart';
import '../../helpers/media_url_resolver.dart';
import '../../helpers/streams_providers.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/unified_favorites_provider.dart';
import 'User/orders_data.dart' show orderLocaleInt, orderPriceNumerals;
import 'User/orders_sections.dart' show orderStatusLabel;

/// Everything the conversation route needs, as the router hands it over.
///
/// Moved here from `chat_screen.dart` so the rail — which both messaging
/// screens draw — can build one without importing the page it opens.
/// `chat_screen.dart` re-exports it, so the seven call sites that already say
/// `import '.../chat_screen.dart'` are untouched and every key in [toMap]
/// keeps its spelling.
class ChatPageArgs {
  final String title;
  final String roomId;
  final String storeId;
  final String photoUrl;
  final String userId;
  final bool showFavoriteAction;
  final String returnRouteName;

  const ChatPageArgs({
    required this.title,
    required this.roomId,
    required this.storeId,
    required this.photoUrl,
    required this.userId,
    required this.showFavoriteAction,
    this.returnRouteName = '',
  });

  factory ChatPageArgs.fromExtra(Object? extra) {
    if (extra is ChatPageArgs) {
      return extra;
    }

    if (extra is Map) {
      return ChatPageArgs(
        title: extra['name']?.toString() ?? 'Chat',
        roomId: extra['roomId']?.toString() ?? '',
        storeId: extra['storeId']?.toString() ?? '',
        photoUrl: extra['photoUrl']?.toString() ?? '',
        userId: extra['userId']?.toString() ?? '',
        showFavoriteAction: extra['showFavoriteAction'] == true,
        returnRouteName: extra['returnRouteName']?.toString() ?? '',
      );
    }

    return ChatPageArgs(
      title: extra?.toString() ?? 'Chat',
      roomId: '',
      storeId: '',
      photoUrl: '',
      userId: '',
      showFavoriteAction: false,
      returnRouteName: '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': title,
      'roomId': roomId,
      'storeId': storeId,
      'photoUrl': photoUrl,
      'userId': userId,
      'showFavoriteAction': showFavoriteAction,
      'returnRouteName': returnRouteName,
    };
  }
}

// ── Copy ────────────────────────────────────────────────────────────────────

/// Counterpart names `streams_providers.dart` could not resolve, which it
/// writes in English whatever the reader's language.
const Set<String> _conversationNamePlaceholders = <String>{
  'Store unavailable',
  'Customer',
};

/// The preview it writes for a room that has no message in it yet.
const String _emptyConversationPreview = 'Started a conversation';

/// The counterpart's name, or the localised admission that there is not one.
///
/// An empty value stays empty — the row drops the line rather than filling it.
String conversationNameLabel(AppLocalizations l10n, String raw) {
  final String name = raw.trim();
  if (name.isEmpty) return '';
  if (!_conversationNamePlaceholders.contains(name)) return name;
  return name == 'Customer' ? l10n.customer : l10n.storeUnavailable;
}

/// The last message, or the localised admission that there is not one.
String conversationPreviewLabel(AppLocalizations l10n, String raw) {
  final String preview = raw.trim();
  if (preview.isEmpty || preview == _emptyConversationPreview) {
    return l10n.chatNoMessagesYet;
  }
  return preview;
}

// ── Time ────────────────────────────────────────────────────────────────────

DateTime? parseMessagingTimestamp(dynamic raw) {
  if (raw is DateTime) return raw;
  if (raw is String) return DateTime.tryParse(raw);
  return null;
}

/// A clock value, in Western digits in both languages.
///
/// The rule prices and rank plates follow: `localizedStyle` is not applied to
/// it and the digits are not localised, so a column of times down a rail stays
/// one column. Empty when the row carries nothing to print.
String messagingClock(dynamic raw) {
  final DateTime? parsed = parseMessagingTimestamp(raw);
  if (parsed == null) return '';
  final DateTime local = parsed.toLocal();
  return '${local.hour}:${local.minute.toString().padLeft(2, '0')}';
}

/// `12/9/2026`, Western digits.
///
/// A date built from three numbers and two slashes reverses under RTL layout
/// if it is allowed to, so every widget that prints it pins `TextDirection.ltr`.
String messagingNumericDate(DateTime local) =>
    '${local.day}/${local.month}/${local.year}';

/// How long ago, in the reader's language.
///
/// Today is a clock value, this week is a count of days, and anything older is
/// a numeric date — never a month name, so it reads the same in both languages
/// and needs no locale data at all.
///
/// (An earlier version of this comment said `DateFormat` could not be trusted
/// because `initializeDateFormatting` is never called. That is wrong —
/// `GlobalMaterialLocalizations.delegate` initialises date symbols for every
/// locale it loads. The numeric choice stands on its own merits.)
String messagingRelativeStamp(AppLocalizations l10n, dynamic raw) {
  final DateTime? parsed = parseMessagingTimestamp(raw);
  if (parsed == null) return '';

  final DateTime local = parsed.toLocal();
  final DateTime now = DateTime.now();
  final DateTime today = DateTime(now.year, now.month, now.day);
  final DateTime day = DateTime(local.year, local.month, local.day);
  final int daysBetween = today.difference(day).inDays;

  if (daysBetween <= 0) return messagingClock(raw);
  if (daysBetween == 1) return l10n.notificationsYesterday;
  if (daysBetween < 7) {
    return l10n.daysAgo.replaceAll('{days}', '$daysBetween');
  }
  return messagingNumericDate(local);
}

/// How long ago, counted rather than clocked.
///
/// The conversation list wants a clock — "when today did they write" — and a
/// notification wants an age: "12:04" tells a reader nothing about an alert
/// that fired four minutes ago. Both end at the same numeric date for the same
/// reason, and both keep Western digits.
///
/// The minute, hour and day keys already shipped (`justNow`, `minutesAgo`,
/// `hoursAgo`, `daysAgo`) and are reused rather than restated.
String messagingAgoStamp(AppLocalizations l10n, dynamic raw) {
  final DateTime? parsed = parseMessagingTimestamp(raw);
  if (parsed == null) return '';

  final DateTime local = parsed.toLocal();
  final Duration elapsed = DateTime.now().difference(local);

  // A clock a few seconds ahead of this device is not "in 3 minutes"; it is
  // now. Server time and device time do not agree to the second.
  if (elapsed.inMinutes < 1) return l10n.justNow;
  if (elapsed.inMinutes < 60) {
    return l10n.minutesAgo.replaceAll('{minutes}', '${elapsed.inMinutes}');
  }
  if (elapsed.inHours < 24) {
    return l10n.hoursAgo.replaceAll('{hours}', '${elapsed.inHours}');
  }

  // Past a day the count is CALENDAR days, not elapsed ones, so this and
  // [messagingRelativeStamp] cannot disagree about the same instant: an event
  // six days and twenty hours old would be "6 days" by elapsed time here and
  // "7 days → a date" by calendar days there, and a notification about a
  // message would then be dated differently from the message itself.
  final DateTime now = DateTime.now();
  final int daysBetween = DateTime(now.year, now.month, now.day)
      .difference(DateTime(local.year, local.month, local.day))
      .inDays;
  if (daysBetween < 7) {
    return l10n.daysAgo.replaceAll('{days}', '$daysBetween');
  }
  return messagingNumericDate(local);
}

/// The label over one day's worth of notifications.
String messagingDayLabel(AppLocalizations l10n, DateTime day) {
  final DateTime now = DateTime.now();
  final DateTime today = DateTime(now.year, now.month, now.day);
  final int daysBetween = today.difference(day).inDays;

  if (daysBetween <= 0) return l10n.notificationsToday;
  if (daysBetween == 1) return l10n.notificationsYesterday;
  return messagingNumericDate(day);
}

/// The direction a message's own text should be laid out in.
///
/// First strong character, the Unicode bidi rule: an Arabic message reads
/// right-to-left inside an English interface and an English one reads
/// left-to-right inside an Arabic interface. `null` means the message has no
/// strong character — a number, a price, an emoji — and the page's own
/// direction is then the honest answer.
TextDirection? messageTextDirection(String text) {
  for (final int rune in text.runes) {
    // Hebrew, Arabic, Arabic Supplement and Extended-A, then the two Arabic
    // presentation-form blocks.
    if ((rune >= 0x0590 && rune <= 0x08FF) ||
        (rune >= 0xFB1D && rune <= 0xFDFF) ||
        (rune >= 0xFE70 && rune <= 0xFEFF)) {
      return TextDirection.rtl;
    }
    if ((rune >= 0x0041 && rune <= 0x005A) ||
        (rune >= 0x0061 && rune <= 0x007A) ||
        (rune >= 0x00C0 && rune <= 0x02AF)) {
      return TextDirection.ltr;
    }
  }
  return null;
}

// ── One conversation ────────────────────────────────────────────────────────

/// A row of `messageList`, read once and named.
///
/// The provider hands out an untyped map, and every screen that read it
/// reached into the same six keys by hand. Doing it here means the rail, the
/// phone list and the desktop pane cannot disagree about which key is which —
/// and, more to the point, the [ChatPageArgs] a row opens is built in exactly
/// one place, with exactly the spellings the router and `MessagesPro` expect.
class ConversationEntry {
  final String roomId;
  final String storeId;
  final String userId;

  /// The counterpart's name **as the row stores it**. Localise it for display
  /// with [conversationNameLabel]; never write this back anywhere.
  final String rawName;
  final String rawPreview;
  final String photoUrl;
  final dynamic timestamp;
  final int unreadCount;

  /// True when this account is the shopper in the conversation, which is the
  /// only side that may favourite the store.
  final bool isCustomerView;

  const ConversationEntry({
    required this.roomId,
    required this.storeId,
    required this.userId,
    required this.rawName,
    required this.rawPreview,
    required this.photoUrl,
    required this.timestamp,
    required this.unreadCount,
    required this.isCustomerView,
  });

  factory ConversationEntry.fromRow(Map<String, dynamic> row) {
    return ConversationEntry(
      roomId: row['roomId']?.toString() ?? '',
      storeId: row['storeId']?.toString() ?? '',
      userId: row['userId']?.toString() ?? '',
      rawName: row['name']?.toString() ?? '',
      rawPreview: row['message']?.toString() ?? '',
      // A store's photograph arrives as the column holds it; a customer's was
      // already resolved upstream, and `resolveMediaUrl` returns an absolute
      // URL unchanged, so one call is right for both.
      photoUrl: resolveMediaUrl(
        row['photoUrl']?.toString() ?? '',
        bucketCandidates: storeImageBuckets,
      ),
      timestamp: row['timestamp'],
      unreadCount: (row['unreadCount'] as int?) ?? 0,
      isCustomerView: row['isCustomerView'] == true,
    );
  }

  /// The arguments the conversation route is opened with — the same six keys,
  /// with the same spellings, the shipped list built by hand.
  ///
  /// [displayTitle] is what this reader sees in the header. It is display-only:
  /// the page shows it and passes it to the favourites snackbar, and nothing
  /// on the way writes it to a row.
  ChatPageArgs toArgs(String displayTitle) => ChatPageArgs(
        title: displayTitle,
        roomId: roomId,
        storeId: storeId,
        photoUrl: photoUrl,
        userId: userId,
        showFavoriteAction: isCustomerView,
      );
}

/// `messageList`, newest first and named.
final conversationEntriesProvider =
    Provider.autoDispose<AsyncValue<List<ConversationEntry>>>((ref) {
  return ref.watch(messageList).whenData((rows) {
    final List<Map<String, dynamic>> sorted = <Map<String, dynamic>>[...rows]
      ..sort((left, right) {
        final DateTime leftAt =
            parseMessagingTimestamp(left['timestamp'])?.toUtc() ??
                DateTime.fromMillisecondsSinceEpoch(0);
        final DateTime rightAt =
            parseMessagingTimestamp(right['timestamp'])?.toUtc() ??
                DateTime.fromMillisecondsSinceEpoch(0);
        return rightAt.compareTo(leftAt);
      });
    return sorted.map(ConversationEntry.fromRow).toList(growable: false);
  });
});

// ── The row ─────────────────────────────────────────────────────────────────

/// One conversation, on the phone list and in the desktop rail alike.
///
/// A `Row` of one fixed 48 avatar and one flexible column, so the text absorbs
/// every width from 320 up and the row cannot overflow. Inside the column the
/// name and the clock share a line on the 3:2 split screen 2f uses for its own
/// header: a clock sized by its content is a non-flexible child, so a long
/// store name beside it would push the row past its width. Split 3:2 neither
/// can — the name takes 178 of a 296 text column at the 424 frame and 116 of
/// 194 at 320, and both ellipsise inside their own share.
///
/// The share is fixed, not leftover: `Align` fills its `Flexible`, so a short
/// `12:45` does not hand its spare 84 back to the name. That is 2f's
/// arrangement and its trade — a column that stays a column down the whole
/// list, bought with some width a short stamp does not need.
class ConversationRow extends ConsumerWidget {
  final ConversationEntry entry;
  final bool isSelected;
  final VoidCallback onTap;

  /// True when the row sits inside the phone list's card, which draws the
  /// corners and the rules between rows; the row itself is then square.
  final bool flush;

  const ConversationRow({
    super.key,
    required this.entry,
    required this.onTap,
    this.isSelected = false,
    this.flush = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final String name = conversationNameLabel(l10n, entry.rawName);
    final String preview = conversationPreviewLabel(l10n, entry.rawPreview);
    final String stamp = messagingRelativeStamp(l10n, entry.timestamp);
    final bool isUnread = entry.unreadCount > 0;
    final bool isFavorited = entry.storeId.isNotEmpty &&
        ref.watch(favoriteStoreIdsProvider).contains(entry.storeId);
    final BorderRadius radius = flush
        ? BorderRadius.zero
        : BorderRadius.circular(AgoraTokens.r14);

    return Semantics(
      button: true,
      selected: isSelected,
      label: name,
      child: Material(
        // The open conversation wears the plum tint, the prototype's
        // `.ma-convrow.is-active`; every other row is the card it sits on.
        color: isSelected
            ? theme.colorScheme.primaryContainer
            : Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          hoverColor: AgoraTokens.controlSurfaceOn(context),
          child: ExcludeSemantics(
            child: Padding(
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: flush ? AgoraTokens.s16 : AgoraTokens.s10,
                vertical: AgoraTokens.listRowPadSheet,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ConversationAvatar(
                    photoUrl: entry.photoUrl,
                    name: name,
                    size: AgoraTokens.avatar48,
                    isFavorited: isFavorited,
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
                                name,
                                maxLines: 1,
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
                                    style: AgoraTokens.numerals(
                                      AgoraTokens.label115,
                                    ).copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                preview,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textDirection: messageTextDirection(preview),
                                style: ref
                                    .localizedStyle(AgoraTokens.body125)
                                    .copyWith(
                                      color: isUnread
                                          ? theme.colorScheme.onSurface
                                          : theme.colorScheme.onSurfaceVariant,
                                    ),
                              ),
                            ),
                            if (isUnread) ...<Widget>[
                              const SizedBox(width: AgoraTokens.s10),
                              UnreadBadge(count: entry.unreadCount),
                            ],
                          ],
                        ),
                      ],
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

/// The counterpart's photograph, or a monogram of their name.
///
/// A monogram rather than a stock silhouette, the rule the redesign has
/// followed since 1a: a letter the reader recognises beats a picture of
/// nobody. A name with no letter at all falls back to the glyph.
class ConversationAvatar extends StatelessWidget {
  final String photoUrl;
  final String name;
  final double size;
  final bool isFavorited;

  const ConversationAvatar({
    super.key,
    required this.photoUrl,
    required this.name,
    required this.size,
    this.isFavorited = false,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String trimmed = name.trim();
    final String initial = trimmed.isEmpty ? '' : trimmed[0];

    Widget fallback() => Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          color: AgoraTokens.controlSurfaceOn(context),
          child: initial.isEmpty
              ? Icon(
                  Icons.storefront_outlined,
                  size: AgoraTokens.icon19,
                  color: theme.colorScheme.onSurfaceVariant,
                )
              : Text(
                  initial.toUpperCase(),
                  maxLines: 1,
                  style: AgoraTokens.title17.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
        );

    final Widget avatar = ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: photoUrl.isEmpty
            ? fallback()
            : CachedNetworkImage(
                imageUrl: photoUrl,
                width: size,
                height: size,
                fit: BoxFit.cover,
                placeholder: (_, __) => fallback(),
                errorWidget: (_, __, ___) => fallback(),
              ),
      ),
    );

    if (!isFavorited) return avatar;

    // The heart the shipped list drew, kept — it is the one thing on a row
    // that says why this conversation matters. The word "Favorite" that sat
    // beside it is gone: it said the same thing twice, in English only.
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          avatar,
          PositionedDirectional(
            end: -2,
            top: -2,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.favorite_rounded,
                size: AgoraTokens.icon13,
                color: theme.colorScheme.error,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// An unread count: the prototype's `.ma-countbadge`, a plum pill.
///
/// `primary` with `onPrimary` content, so it is plum with white on the light
/// page and light plum with dark plum in dark. The figure keeps Western digits
/// and does not grow with the text setting: a badge that grew could push the
/// preview beside it off the row.
class UnreadBadge extends StatelessWidget {
  final int count;

  const UnreadBadge({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return MediaQuery.withNoTextScaling(
      child: Container(
        constraints: const BoxConstraints(minWidth: AgoraTokens.checkBadge22),
        height: AgoraTokens.checkBadge22,
        alignment: Alignment.center,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: scheme.primary,
          borderRadius: BorderRadius.circular(AgoraTokens.pill),
        ),
        child: Text(
          count > 9 ? '9+' : '$count',
          maxLines: 1,
          textDirection: TextDirection.ltr,
          style: AgoraTokens.numerals(AgoraTokens.label115)
              .copyWith(color: scheme.onPrimary),
        ),
      ),
    );
  }
}

// ── The bubble ──────────────────────────────────────────────────────────────

/// A bubble is a content card, so it takes the card corner
/// ([AgoraTokens.r16]) with one corner cut to [AgoraTokens.r5] on the side it
/// was sent from.
class ChatBubble extends ConsumerWidget {
  final String message;
  final String attachmentUrl;
  final bool isMine;
  final dynamic timestamp;

  /// The widest this bubble may grow — 72% of the thread's own width, passed
  /// down from the `LayoutBuilder` that knows it. Never `MediaQuery`: inside
  /// the desktop split the thread is a fraction of the window, and a bubble
  /// sized against the window would run past the pane.
  final double maxWidth;

  const ChatBubble({
    super.key,
    required this.message,
    required this.isMine,
    required this.timestamp,
    required this.maxWidth,
    this.attachmentUrl = '',
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final String clock = messagingClock(timestamp);
    final TextDirection direction =
        messageTextDirection(message) ?? Directionality.of(context);

    // The prototype's `.ma-bubble--me` / `--them`: plum with white for the
    // sender, the quiet fill for the other side.
    final Color background = isMine
        ? theme.colorScheme.primary
        : AgoraTokens.controlSurfaceOn(context);
    final Color foreground =
        isMine ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface;
    // On the plum fill the theme's muted role would be a second invented
    // colour; `onPrimary` at 80% keeps the clock legible and quieter.
    final Color mutedForeground = isMine
        ? theme.colorScheme.onPrimary.withOpacity(0.8)
        : theme.colorScheme.onSurfaceVariant;

    return Align(
      // The sender decides the side; the side mirrors with the locale.
      alignment: isMine
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Container(
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadiusDirectional.only(
              topStart: const Radius.circular(AgoraTokens.r16),
              topEnd: const Radius.circular(AgoraTokens.r16),
              bottomStart: Radius.circular(
                isMine ? AgoraTokens.r16 : AgoraTokens.r5,
              ),
              bottomEnd: Radius.circular(
                isMine ? AgoraTokens.r5 : AgoraTokens.r16,
              ),
            ),
          ),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: AgoraTokens.s14,
            vertical: AgoraTokens.s10,
          ),
          // The message's own direction, so the text and the time under it
          // agree with each other rather than with the page around them.
          child: Directionality(
            textDirection: direction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                if (attachmentUrl.isNotEmpty) ...<Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AgoraTokens.r11),
                    child: CachedNetworkImage(
                      imageUrl: attachmentUrl,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => const SizedBox(
                        height: AgoraTokens.productMediaMobile,
                      ),
                      errorWidget: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                  if (message.isNotEmpty)
                    const SizedBox(height: AgoraTokens.s10),
                ],
                if (message.isNotEmpty)
                  Text(
                    message,
                    style: ref
                        .localizedStyle(AgoraTokens.body135)
                        .copyWith(color: foreground),
                  ),
                if (clock.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 3),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(
                      clock,
                      maxLines: 1,
                      textDirection: TextDirection.ltr,
                      style: AgoraTokens.numerals(AgoraTokens.label115)
                          .copyWith(color: mutedForeground),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Shared furniture ────────────────────────────────────────────────────────

/// A message, a failure or an empty state — one shape for all three, because
/// the difference that matters to a reader is the sentence, not the furniture.
/// The same arrangement screen 2f uses.
class MessagingNotice extends ConsumerWidget {
  final IconData icon;
  final String title;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// The empty state's look (the prototype's `.ma-empty__icon`): the glyph in
  /// a plum-tinted disc. Off for the quieter notices — "pick a conversation",
  /// a failure, an empty thread — whose glyph stays a plain muted icon.
  final bool tinted;

  const MessagingNotice({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.actionLabel,
    this.onAction,
    this.tinted = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final String? bodyText = body;
    final String? label = actionLabel;
    final VoidCallback? action = onAction;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AgoraTokens.s22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (tinted)
              Container(
                width: AgoraTokens.avatar62,
                height: AgoraTokens.avatar62,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: AgoraTokens.icon24,
                  color: theme.colorScheme.primary,
                ),
              )
            else
              Icon(
                icon,
                size: AgoraTokens.icon24,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            const SizedBox(height: AgoraTokens.s18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: ref
                  .localizedStyle(AgoraTokens.title17)
                  .copyWith(color: theme.colorScheme.onSurface),
            ),
            if (bodyText != null && bodyText.isNotEmpty) ...<Widget>[
              const SizedBox(height: AgoraTokens.s10),
              Text(
                bodyText,
                textAlign: TextAlign.center,
                style: ref
                    .localizedStyle(AgoraTokens.body135)
                    .copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
            if (label != null && action != null) ...<Widget>[
              const SizedBox(height: AgoraTokens.s18),
              SizedBox(
                height: AgoraTokens.primaryButtonMin,
                child: ElevatedButton(
                  onPressed: action,
                  // Only the empty state's invitation is the screen's filled
                  // plum button. A failure's "Try again" is outlined: it can
                  // sit beside the always-filled send button, and a page gets
                  // one filled primary at most.
                  style: tinted
                      ? ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: theme.colorScheme.onPrimary,
                          elevation: 0,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AgoraTokens.r14),
                          ),
                        )
                      : ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: theme.colorScheme.primary,
                          elevation: 0,
                          shadowColor: Colors.transparent,
                          side: BorderSide(
                            color: theme.colorScheme.outline,
                            width: AgoraTokens.hairlineWidth,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AgoraTokens.r14),
                          ),
                        ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ref.localizedStyle(AgoraTokens.title15),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A glyph button on a page — the prototype's `.ma-iconbtn`: no border, no
/// fill, a 44 target, and the quiet fill on hover and press.
class MessagingIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  const MessagingIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isEnabled = onTap != null;

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AgoraTokens.r10),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AgoraTokens.r10),
            hoverColor: AgoraTokens.controlSurfaceOn(context),
            highlightColor: AgoraTokens.controlSurfaceOn(context),
            child: Container(
              width: AgoraTokens.iconBox44,
              height: AgoraTokens.iconBox44,
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: AgoraTokens.icon20,
                color: isEnabled
                    ? theme.colorScheme.onSurface
                    : theme.colorScheme.onSurfaceVariant.withOpacity(0.38),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The back chevron, which unlike a vertical rank arrow is one of the glyphs
/// that must mirror. Screen 2f's own header control. The glyph declares
/// `matchTextDirection`, so `Icon` mirrors it in RTL itself.
IconData messagingBackIcon(BuildContext context) => Icons.chevron_left_rounded;

/// The conversations a `ChatPage` is showing right now, so a banner is not
/// raised for a message the reader is already looking at
/// (`NotificationCenterController._showLocalNotification`).
///
/// A plain counted registry rather than a provider: `ChatPage` registers from
/// `didChangeDependencies` and unregisters in `dispose`, where writing a
/// provider is not allowed. It is counted because the desktop rail's
/// `pushReplacementNamed` can mount the next page before the previous one is
/// disposed, and two pages may show the same room for a moment.
class OpenConversationRegistry {
  OpenConversationRegistry._();

  static final Map<String, int> _open = <String, int>{};

  static void open(String conversationId) {
    final String id = conversationId.trim();
    if (id.isEmpty) return;
    _open[id] = (_open[id] ?? 0) + 1;
  }

  static void close(String conversationId) {
    final String id = conversationId.trim();
    final int? count = _open[id];
    if (count == null) return;
    if (count <= 1) {
      _open.remove(id);
    } else {
      _open[id] = count - 1;
    }
  }

  static bool isOpen(String? conversationId) {
    final String id = conversationId?.trim() ?? '';
    return id.isNotEmpty && _open.containsKey(id);
  }
}

// ── The copy a notification should have been sent with ──────────────────────
//
// Shared by the inbox (`notifications_page.dart`) and the OS/browser banner
// (`NotificationCenterController._showLocalNotification`), so the two cannot
// disagree and neither prints the English sentence the repository stored.

/// The title, re-composed in the reader's language where the row's `data`
/// supports it.
///
/// The stored title is the fallback, never the first choice: it was written in
/// English by `notification_repository.dart` regardless of who would read it.
String notificationTitleOf(
  AppLocalizations l10n,
  NotificationModel notification,
) {
  final String stored = notification.title.trim();

  // Before the switch, because a café tab event can arrive as any of three
  // types — the two the trigger is expected to use, `newOrder` if it reuses
  // that one, or `general` if its spelling misses `parseType` entirely — and
  // the words are the same in all three cases.
  if (notificationIsCafeTabEvent(notification)) {
    return notificationIsCafeRound(notification)
        ? l10n.notificationCafeRoundTitle
        : l10n.notificationCafeTabOpenedTitle;
  }

  switch (notification.type) {
    case NotificationType.newOrder:
      final String? order = _notificationTrimmed(notification.orderNumber);
      if (order != null) return l10n.notificationNewOrderTitle(order);
      // No reference in `data`, but the type itself says what happened, so the
      // English the writer stored is not the best there is. It is only used
      // for a row that carries no facts at all — then it is all there is.
      return _notificationHasFacts(notification)
          ? l10n.notificationNewOrderTitlePlain
          : stored;
    case NotificationType.orderStatusUpdate:
      // The sentence the shopper can read at a glance — "Your order is being
      // prepared" — is the title, because the banner and the row both lead
      // with it. Which status it was is the only thing the row must say; the
      // store and the reference go in the body.
      final String? sentence = orderStatusShopperSentence(
        l10n,
        _notificationTrimmed(notification.metadata['status']),
        isCafeTab: notificationIsCafeTab(notification),
      );
      if (sentence != null) return sentence;
      // A distinct name: the cases of one switch share a scope in Dart, so a
      // second `order` here would not compile.
      final String? updated = _notificationTrimmed(notification.orderNumber);
      if (updated != null) return l10n.notificationOrderStatusTitle(updated);
      // Neither a status nor a reference: "something about your order changed"
      // is the whole of what the row can support, and it is still better than
      // the writer's English.
      return _notificationHasFacts(notification)
          ? l10n.notificationOrderUpdateTitlePlain
          : stored;
    case NotificationType.orderCancelled:
      // The shopper's copy of a cancellation is the same sentence their status
      // notification for `cancelled` carries, because it is the same fact. The
      // store's copy keeps naming the order, which is what an owner scanning a
      // queue needs.
      if (notificationIsOrderCustomerCopy(notification)) {
        return l10n.notificationOrderStatusCancelled;
      }
      final String? cancelled = _notificationTrimmed(notification.orderNumber);
      if (cancelled != null) {
        return l10n.notificationOrderCancelledTitle(cancelled);
      }
      return _notificationHasFacts(notification)
          ? l10n.notificationOrderCancelledTitlePlain
          : stored;
    case NotificationType.newMessage:
      final String? sender = _notificationTrimmed(notification.senderName) ??
          _notificationTrimmed(notification.storeName);
      // A thread the reader has not opened is one row carrying every unread
      // message in it. Two or more of them is a count; one is the message
      // itself, which is what this row has always said.
      final int unread =
          notification.isRead ? 0 : notification.unreadInThread;
      if (unread > 1) {
        return l10n.notificationNewMessagesCount(
          unread,
          orderLocaleInt(l10n.deviceLanguage, unread),
        );
      }
      return sender == null
          ? l10n.notificationNewMessageTitle
          : l10n.notificationNewMessageFrom(sender);
    case NotificationType.test:
      return l10n.testNotification;
    case NotificationType.cafeTabOpened:
    case NotificationType.cafeRound:
      // Unreachable: the café branch above takes every row of these two types.
      // Dart still wants the arm, and a silent `general` fallback here would
      // be the bare-bell bug this pass exists to close.
      return notificationIsCafeRound(notification)
          ? l10n.notificationCafeRoundTitle
          : l10n.notificationCafeTabOpenedTitle;
    case NotificationType.dailySummary:
    case NotificationType.general:
      // No structured data exists for these, so the stored sentence is the
      // only true thing to print — in whatever language it was written.
      return stored;
  }
}

/// The body, on the same terms as [notificationTitleOf].
String notificationBodyOf(
  AppLocalizations l10n,
  NotificationModel notification,
) {
  final String stored = notification.body.trim();

  if (notificationIsCafeTabEvent(notification)) {
    return _cafeTabEventBody(l10n, notification) ?? stored;
  }

  switch (notification.type) {
    case NotificationType.newOrder:
      final String? customer = _notificationTrimmed(notification.customerName);
      final double? amount =
          _notificationAmount(notification.metadata['total_amount']);
      // Both halves, then either half, then which order it was. Falling
      // straight to the stored English because one key is missing was the
      // leak: an Arabic-reading owner whose row carried no `customer_name`
      // read "Ahmed placed an order worth 240.00 EGP." in English.
      if (customer != null && amount != null) {
        return l10n.notificationNewOrderBody(
          customer,
          orderPriceNumerals(amount),
        );
      }
      if (customer != null) return l10n.notificationNewOrderBodyFrom(customer);
      if (amount != null) {
        return l10n.notificationNewOrderBodyTotal(orderPriceNumerals(amount));
      }
      final String? newOrderReference =
          _notificationTrimmed(notification.orderNumber);
      return newOrderReference == null
          ? stored
          : l10n.notificationOrderStatusRef(newOrderReference);
    case NotificationType.orderStatusUpdate:
      final String? status =
          _notificationTrimmed(notification.metadata['status']);
      // The stored body is deliberately neutral ("Your order status changed.")
      // since 2026-09-14; older rows still say "Your order is now <token>.".
      // Both are only the fallback for a row with no status in its data — and
      // even then, naming the store and the order is better than English
      // prose, so it is tried first.
      if (status == null) {
        return _storeAndReferenceLine(l10n, notification) ?? stored;
      }
      final String? sentence = orderStatusShopperSentence(
        l10n,
        status,
        isCafeTab: notificationIsCafeTab(notification),
      );
      if (sentence == null) {
        // A status token this app has never heard of: the sentence itself is
        // the only thing there is to say. The same vocabulary 2f and 4f print;
        // an unrecognised status comes back verbatim from `orderStatusLabel`,
        // which is what that function is for.
        return l10n.notificationOrderStatusBody(orderStatusLabel(l10n, status));
      }
      // The title carried the sentence, so the body is which order it was.
      // Both halves are optional: a row written before the store id reached
      // `data` has no store name, and a legacy row may have no reference.
      final String? store = _notificationTrimmed(notification.storeName);
      final String? reference = _notificationTrimmed(notification.orderNumber);
      if (reference == null) {
        return store ??
            l10n.notificationOrderStatusBody(orderStatusLabel(l10n, status));
      }
      final String referenceLine = l10n.notificationOrderStatusRef(reference);
      return store == null ? referenceLine : '$store · $referenceLine';
    case NotificationType.orderCancelled:
      if (!notificationIsOrderCustomerCopy(notification)) {
        // The store's copy: the type alone says everything, and "the shopper
        // cancelled this order" is true of every row a store receives — the
        // only writer of one is the shopper's own cancel action.
        return l10n.notificationOrderCancelledBody;
      }
      // The shopper's copy. Who cancelled is the useful half, and it is only
      // claimed when the row recorded an actor (`data.changed_by`): a cron run
      // or a hand fix records none, and inventing "the store cancelled it"
      // there would be a claim the row cannot support.
      // Distinct names: the cases of one switch share a scope in Dart, so
      // these cannot reuse the names the status case above already took.
      final String? actor = _notificationTrimmed(notification.changedBy);
      final String? cancelStore = _notificationTrimmed(notification.storeName);
      final String? cancelReference =
          _notificationTrimmed(notification.orderNumber);
      final String? cancelReferenceLine = cancelReference == null
          ? null
          : l10n.notificationOrderStatusRef(cancelReference);
      if (actor == null) {
        // Nothing honest to say about who, so the body is which order it was.
        if (cancelReferenceLine == null) return cancelStore ?? stored;
        return cancelStore == null
            ? cancelReferenceLine
            : '$cancelStore · $cancelReferenceLine';
      }
      final String actorLine = actor == notification.recipientUserId.trim()
          ? l10n.notificationOrderCancelledByYou
          : l10n.notificationOrderCancelledByStore;
      return cancelReferenceLine == null
          ? actorLine
          : '$actorLine · $cancelReferenceLine';
    case NotificationType.newMessage:
      // The title carried the count, so the body names who it is from. With
      // one message the title already named them and the body stays the
      // sentence it has always been.
      final String? from = _notificationTrimmed(notification.senderName) ??
          _notificationTrimmed(notification.storeName);
      if (notification.unreadInThread > 1 && from != null) {
        return l10n.notificationNewMessagesFrom(from);
      }
      return l10n.notificationNewMessageBody;
    case NotificationType.test:
      return l10n.notificationTestBody;
    case NotificationType.cafeTabOpened:
    case NotificationType.cafeRound:
      // Unreachable, as in [notificationTitleOf].
      return _cafeTabEventBody(l10n, notification) ?? stored;
    case NotificationType.dailySummary:
    case NotificationType.general:
      return stored;
  }
}

/// The body of a café tab event: which table it is, and which round, as far as
/// the row can say. `null` when it can say neither, so the caller keeps
/// whatever the writer stored.
///
/// The table's **number** is what a barista reads off the floor; [tableId] is
/// a uuid and is never printed (pos known issue 23). With no number the order
/// reference is the next best handle, and with neither there is nothing to
/// name.
String? _cafeTabEventBody(
  AppLocalizations l10n,
  NotificationModel notification,
) {
  final List<String> parts = <String>[];
  final String? table = _notificationTrimmed(notification.tableNumber);
  final String? reference = _notificationTrimmed(notification.orderNumber);
  if (table != null) {
    parts.add(l10n.tableWithNumber(table));
  } else if (reference != null) {
    parts.add(l10n.notificationOrderStatusRef(reference));
  }

  final int? round = notification.roundNumber;
  if (round != null && round > 1) {
    parts.add(l10n.cafeRoundNumber(orderLocaleInt(l10n.deviceLanguage, round)));
  }

  return parts.isEmpty ? null : parts.join(' · ');
}

/// `<store> · Order <reference>`, either half dropped when the row lacks it,
/// and `null` when it has neither.
String? _storeAndReferenceLine(
  AppLocalizations l10n,
  NotificationModel notification,
) {
  final String? store = _notificationTrimmed(notification.storeName);
  final String? reference = _notificationTrimmed(notification.orderNumber);
  final String? referenceLine =
      reference == null ? null : l10n.notificationOrderStatusRef(reference);
  if (referenceLine == null) return store;
  return store == null ? referenceLine : '$store · $referenceLine';
}

/// True when a row is a café **tab event** for the counter — a guest opened a
/// tab, or a table sent another round — rather than a marketplace order or a
/// shopper's own status row.
///
/// The row's `data` decides, not its `type`: backend's
/// `20260924_notify_store_on_new_order.sql` was being written when this
/// landed, so its type strings are an assumption ([NotificationModel.parseType]
/// folds several). `order_type = 'in_store'` — or a table id — is the same
/// evidence every other café reader in the app uses, and it makes the copy
/// right even if the trigger reuses `newOrder` or picks a word `parseType` has
/// never heard of, which would otherwise land as a bare `general` bell.
///
/// A shopper's own `orderStatusUpdate` / `orderCancelled` for a tab is
/// deliberately excluded: that is the guest's copy, and it already reads as a
/// status sentence and opens the guest's page.
bool notificationIsCafeTabEvent(NotificationModel notification) {
  switch (notification.type) {
    case NotificationType.cafeTabOpened:
    case NotificationType.cafeRound:
      return true;
    case NotificationType.newOrder:
    case NotificationType.general:
      return notificationIsCafeTab(notification);
    case NotificationType.newMessage:
    case NotificationType.orderStatusUpdate:
    case NotificationType.orderCancelled:
    case NotificationType.dailySummary:
    case NotificationType.test:
      return false;
  }
}

/// True when a café tab event is a later round rather than the tab opening.
///
/// The type says it when backend's spelling matched; otherwise the round
/// number does — round 1 *is* the opening. A row with neither is read as the
/// opening, which is the safer half: "another round" about a tab nobody opened
/// would be a claim the row cannot support.
bool notificationIsCafeRound(NotificationModel notification) {
  if (notification.type == NotificationType.cafeRound) return true;
  if (notification.type == NotificationType.cafeTabOpened) return false;
  final int? round = notification.roundNumber;
  return round != null && round > 1;
}

/// True when the row carries anything that says what happened.
///
/// Keys that only say how a row should be handled do not count, and neither
/// does an empty value: a row with nothing else has no fact to re-compose from,
/// and the sentence its writer stored — English, whoever reads it — is the
/// only thing left to print.
bool _notificationHasFacts(NotificationModel notification) {
  bool holdsFacts(Map<String, dynamic> map) => map.entries.any(
        (entry) =>
            !_notificationBookkeepingKeys.contains(entry.key) &&
            (entry.value?.toString().trim().isNotEmpty ?? false),
      );
  return holdsFacts(notification.metadata) ||
      holdsFacts(notification.routeParams);
}

const Set<String> _notificationBookkeepingKeys = <String>{
  'type',
  'source',
  'route_name',
  'routeName',
  'route_params',
  'routeParams',
  'duplicate_notification_ids',
  'collapsed_unread_count',
};

/// True when this row is about a café tab rather than a marketplace order.
///
/// `order_type` is the only honest signal: `'in_store'` is what both writers
/// store for a table order (`orders_data.dart`). A table id is accepted as the
/// same evidence, because only a café order has one. `'pickup'` is deliberately
/// **not** café: `orders_data.dart` folds it into `isPickup` for the track it
/// draws, but a pickup marketplace order is not a tab.
bool notificationIsCafeTab(NotificationModel notification) {
  final String type = notification.orderType?.toLowerCase() ?? '';
  if (type == 'in_store') return true;
  return (notification.tableId?.isNotEmpty ?? false);
}

/// True when this order row was addressed to the order's **customer** rather
/// than to the store.
///
/// The reader is always the recipient — `notifications` is own-rows-only — so
/// the question is only which side the recipient is on, and that has to be
/// decided from the row.
///
/// - `orderStatusUpdate` is the shopper's by construction: the RPC enforces
///   `orders.user_id = p_user_id`, and backend's
///   `notify_customer_on_order_status` trigger writes to `NEW.user_id`.
/// - `orderCancelled` has two writers. The shopper's own cancel action writes
///   to the **store owner** (`sendOrderCancelledByShopperNotification`, route
///   `/OrderDetail`, no `changed_by`) — that is the only kind of row on the
///   live database today, and it keeps reading exactly as it did. The trigger
///   writes to the **customer** and records who acted in `data.changed_by`, so
///   an actor on the row is proof of the customer's copy. A cron run or a hand
///   fix records no actor, so the route the row stored is the second signal:
///   `/UserOrders` is the shopper's own history, `/OrderDetail` the store's
///   page. A café tab's handles only ever reach a guest.
/// - Anything else is neither.
bool notificationIsOrderCustomerCopy(NotificationModel notification) {
  if (notification.type == NotificationType.orderStatusUpdate) return true;
  if (notification.type != NotificationType.orderCancelled) return false;
  if ((notification.changedBy?.isNotEmpty ?? false)) return true;
  final String route = notification.routeName?.trim().toLowerCase() ?? '';
  if (route == '/userorders' || route == 'userorders') return true;
  return notificationIsCafeTab(notification);
}

/// What actually happened to the order, addressed to the shopper.
///
/// Returns `null` for a status this app does not write, so the caller can fall
/// back to the neutral "Your order is now <label>" sentence rather than invent
/// a claim. `isCafeTab` changes exactly the words that differ at a table:
/// `completed` closes a tab, it does not deliver anything — the mistake
/// `in_store_order_page.dart` already documents fixing on its own screen,
/// where `orderStatusLabel` maps `completed` to "Delivered".
///
/// Nothing here says where the order is or when it will arrive (founder ruling
/// M-16): the status is the whole sentence.
String? orderStatusShopperSentence(
  AppLocalizations l10n,
  String? status, {
  required bool isCafeTab,
}) {
  switch (status?.trim().toLowerCase() ?? '') {
    case 'pending':
      return l10n.notificationOrderStatusPlaced;
    case 'confirmed':
      return l10n.notificationOrderStatusConfirmed;
    case 'preparing':
      return l10n.notificationOrderStatusPreparing;
    case 'ready':
      return l10n.notificationOrderStatusReady;
    case 'out_for_delivery':
    case 'shipped':
      return l10n.notificationOrderStatusOnTheWay;
    case 'delivered':
      return l10n.notificationOrderStatusDelivered;
    case 'completed':
      return isCafeTab
          ? l10n.notificationOrderStatusTabClosed
          : l10n.notificationOrderStatusCompleted;
    case 'cancelled':
    case 'canceled':
      return l10n.notificationOrderStatusCancelled;
    default:
      return null;
  }
}

String? _notificationTrimmed(dynamic value) {
  final String text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

/// `total_amount` comes back from a JSONB column, so it can be a number or the
/// string a number was serialised to.
double? _notificationAmount(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim());
  return null;
}
