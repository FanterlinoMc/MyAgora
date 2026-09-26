import 'dart:convert';
import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart'
    show FirebaseMessaging, RemoteMessage;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../Data/local_notification_service.dart';
import '../Models/notification_model.dart';
import '../helpers/app_logger.dart';
import '../helpers/router.dart';
import '../helpers/streams_providers.dart';
import '../l10n/app_localizations.dart';
import '../providers/onboarding_providers.dart';
import '../services/event_bus/app_event_bus.dart'
    show NotificationReceivedEvent, eventBusProvider;
import '../services/supabase/database/repositories/notification_repository.dart';
import '../ui/pages/chat_sections.dart'
    show
        notificationBodyOf,
        notificationIsCafeTab,
        notificationIsCafeTabEvent,
        notificationIsOrderCustomerCopy,
        notificationTitleOf,
        OpenConversationRegistry;
import 'auth_provider.dart';
import 'language_provider.dart' show currentLanguageProvider;
import 'repository_providers.dart';

/// **What I am shown now**: a view filter over the inbox list, held in memory
/// and reset every launch. It hides rows from the list on `/NotificationsPage`
/// and nothing else — it has never decided whether a banner may appear.
///
/// The other question, **what I am told about**, is
/// [NotificationAlertPreferences] (`notification_model.dart`), read here by
/// [notificationAlertPreferencesProvider] and applied in
/// `NotificationCenterController._showLocalNotification`. That one is stored on
/// the device and survives a restart. Keep the two apart: a reader who hides
/// read notifications for a minute has not asked to stop being told about
/// anything.
class NotificationFilters {
  final bool showNewOrders;
  final bool showNewMessages;
  final bool showOrderStatusUpdates;
  final bool showOrderCancelled;
  final bool showDailySummaries;
  final bool showGeneralNotifications;
  final bool showReadNotifications;

  const NotificationFilters({
    this.showNewOrders = true,
    this.showNewMessages = true,
    this.showOrderStatusUpdates = true,
    this.showOrderCancelled = true,
    this.showDailySummaries = true,
    this.showGeneralNotifications = true,
    this.showReadNotifications = true,
  });

  NotificationFilters copyWith({
    bool? showNewOrders,
    bool? showNewMessages,
    bool? showOrderStatusUpdates,
    bool? showOrderCancelled,
    bool? showDailySummaries,
    bool? showGeneralNotifications,
    bool? showReadNotifications,
  }) {
    return NotificationFilters(
      showNewOrders: showNewOrders ?? this.showNewOrders,
      showNewMessages: showNewMessages ?? this.showNewMessages,
      showOrderStatusUpdates:
          showOrderStatusUpdates ?? this.showOrderStatusUpdates,
      showOrderCancelled: showOrderCancelled ?? this.showOrderCancelled,
      showDailySummaries: showDailySummaries ?? this.showDailySummaries,
      showGeneralNotifications:
          showGeneralNotifications ?? this.showGeneralNotifications,
      showReadNotifications:
          showReadNotifications ?? this.showReadNotifications,
    );
  }
}

class NotificationFiltersNotifier extends StateNotifier<NotificationFilters> {
  NotificationFiltersNotifier() : super(const NotificationFilters());

  void toggleNewOrders(bool value) =>
      state = state.copyWith(showNewOrders: value);
  void toggleNewMessages(bool value) =>
      state = state.copyWith(showNewMessages: value);
  void toggleOrderStatusUpdates(bool value) =>
      state = state.copyWith(showOrderStatusUpdates: value);
  void toggleOrderCancelled(bool value) =>
      state = state.copyWith(showOrderCancelled: value);
  void toggleDailySummaries(bool value) =>
      state = state.copyWith(showDailySummaries: value);
  void toggleGeneralNotifications(bool value) =>
      state = state.copyWith(showGeneralNotifications: value);
  void toggleReadNotifications(bool value) =>
      state = state.copyWith(showReadNotifications: value);
  void resetFilters() => state = const NotificationFilters();
}

final notificationFiltersProvider =
    StateNotifierProvider<NotificationFiltersNotifier, NotificationFilters>(
  (ref) => NotificationFiltersNotifier(),
);

// ── What the reader is TOLD ABOUT ───────────────────────────────────────────

/// Where the choice lives: one key on this device, not a row per account.
///
/// A local store works on the live database exactly as it is — no migration, no
/// table, no RLS, nothing to fail when the network is down, and the answer is
/// available before the first realtime insert arrives. The cost is stated in the
/// team report and is real: the choice does not follow the reader to another
/// device, and every account that signs in on this device shares it. A
/// per-account row is the upgrade, and it needs backend.
const String kNotificationAlertPreferencesKey =
    'notification_alert_preferences_v1';

/// Which switch on the preferences screen governs this row's banner.
///
/// The café pair is asked first, and by the row's `data` rather than by its
/// type: backend's trigger may write a type string this build has never heard
/// of, and every other café reader (`notificationTitleOf`, the cup glyph, the
/// tap target) already takes the row from `notificationIsCafeTabEvent`. The
/// switch a reader flips therefore governs the row they can see, not a type
/// string they cannot. `notificationIsCafeTabEvent` excludes a guest's own
/// status row by construction, so a shopper's order updates can never be
/// silenced by the counter's switch.
NotificationAlertKind notificationAlertKindOf(NotificationModel notification) {
  if (notificationIsCafeTabEvent(notification)) {
    return NotificationAlertKind.cafeEvents;
  }

  switch (notification.type) {
    case NotificationType.newOrder:
      return NotificationAlertKind.storeOrders;
    // Two writers, two recipients: the shopper's cancel action writes to the
    // store owner, backend's trigger writes to the customer. Each half belongs
    // with the orders that reader thinks of as theirs.
    case NotificationType.orderCancelled:
      return notificationIsOrderCustomerCopy(notification)
          ? NotificationAlertKind.orderUpdates
          : NotificationAlertKind.storeOrders;
    case NotificationType.orderStatusUpdate:
      return NotificationAlertKind.orderUpdates;
    case NotificationType.newMessage:
      return NotificationAlertKind.messages;
    // Reached only when the recogniser above did not fire, which it always does
    // for these two. Written out because this switch has no `default`: a type
    // added later must be placed by hand rather than land somewhere silently.
    case NotificationType.cafeTabOpened:
    case NotificationType.cafeRound:
      return NotificationAlertKind.cafeEvents;
    case NotificationType.dailySummary:
    case NotificationType.general:
    case NotificationType.test:
      return NotificationAlertKind.other;
  }
}

/// Reads the stored preferences once, then writes every change straight back.
class NotificationAlertPreferencesNotifier
    extends StateNotifier<NotificationAlertPreferences> {
  NotificationAlertPreferencesNotifier()
      : super(const NotificationAlertPreferences()) {
    _ready = _load();
  }

  late final Future<void> _ready;
  bool _changedBeforeLoad = false;

  /// Completes when the stored choice has been read from the device.
  ///
  /// `_showLocalNotification` awaits this before it decides. The first banner
  /// of a cold session is usually what creates this provider, so reading the
  /// state without waiting would answer with the defaults — every kind on —
  /// and the reader's first switched-off notification of the day would ring.
  Future<void> get ready => _ready;

  Future<void> _load() async {
    try {
      final SharedPreferences store = await SharedPreferences.getInstance();
      final String? stored = store.getString(kNotificationAlertPreferencesKey);
      if (stored == null || stored.trim().isEmpty) {
        return;
      }
      // A change made while the disk read was in flight is the newer truth.
      if (!mounted || _changedBeforeLoad) {
        return;
      }
      state = NotificationAlertPreferences.fromJson(stored);
    } catch (error, stackTrace) {
      // Nothing to recover: the defaults are already in state, and the defaults
      // are "tell me everything", which is the safe half.
      AppLogger.warning(
        'Failed to read notification alert preferences: $error',
        error,
        stackTrace,
      );
    }
  }

  Future<void> setKind(NotificationAlertKind kind, bool value) =>
      _write(state.withKind(kind, value));

  Future<void> setQuietHoursEnabled(bool value) =>
      _write(state.copyWith(quietHoursEnabled: value));

  Future<void> setQuietFromMinute(int minute) =>
      _write(state.copyWith(quietFromMinute: minute));

  Future<void> setQuietToMinute(int minute) =>
      _write(state.copyWith(quietToMinute: minute));

  Future<void> _write(NotificationAlertPreferences next) async {
    if (!mounted) {
      return;
    }
    _changedBeforeLoad = true;
    // On screen first: a switch that waits for a disk write to animate reads as
    // a broken switch. A failed write is reported below, and the worst it costs
    // is that this one choice does not survive the next restart.
    state = next;
    try {
      final SharedPreferences store = await SharedPreferences.getInstance();
      await store.setString(kNotificationAlertPreferencesKey, next.toJson());
    } catch (error, stackTrace) {
      AppLogger.warning(
        'Failed to store notification alert preferences: $error',
        error,
        stackTrace,
      );
    }
  }
}

/// **What I am told about** — see [NotificationFilters] for the other half.
///
/// Not `autoDispose`: the choice is read from the banner path, which runs while
/// no screen is watching it.
final notificationAlertPreferencesProvider = StateNotifierProvider<
    NotificationAlertPreferencesNotifier, NotificationAlertPreferences>(
  (ref) => NotificationAlertPreferencesNotifier(),
);

enum NotificationCenterStatus {
  idle,
  loading,
  success,
  empty,
  error,
}

class NotificationCenterState {
  final NotificationCenterStatus status;
  final List<NotificationModel> notifications;
  final String? errorMessage;
  final DateTime? lastUpdatedAt;

  const NotificationCenterState({
    required this.status,
    required this.notifications,
    this.errorMessage,
    this.lastUpdatedAt,
  });

  const NotificationCenterState.initial()
      : status = NotificationCenterStatus.idle,
        notifications = const <NotificationModel>[],
        errorMessage = null,
        lastUpdatedAt = null;

  int get unreadCount {
    final count =
        notifications.where((notification) => !notification.isRead).length;
    return count < 0 ? 0 : count;
  }

  bool get hasData => notifications.isNotEmpty;

  NotificationCenterState copyWith({
    NotificationCenterStatus? status,
    List<NotificationModel>? notifications,
    String? errorMessage,
    bool clearError = false,
    DateTime? lastUpdatedAt,
  }) {
    return NotificationCenterState(
      status: status ?? this.status,
      notifications: notifications ?? this.notifications,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
    );
  }
}

class NotificationCenterController
    extends StateNotifier<NotificationCenterState> with WidgetsBindingObserver {
  final Ref _ref;
  final NotificationRepository _repository;
  final String? _userId;
  StreamSubscription<List<NotificationModel>>? _notificationSubscription;
  bool _started = false;
  bool _hasCompletedInitialSync = false;

  /// Rows [markConversationRead] flipped locally whose UPDATE has not
  /// finished. A realtime emission taken before the write lands still says
  /// unread; [_applyNotifications] keeps these read so the badge does not
  /// bounce back.
  final Set<String> _pendingReadIds = <String>{};

  /// Conversations with a [markConversationRead] write running.
  final Set<String> _conversationMarksInFlight = <String>{};

  /// Order-status changes this device has already announced, keyed by
  /// [_statusChangeKey] rather than by notification id.
  ///
  /// One status change can arrive as two rows with two ids — the store's own
  /// client write and backend's `notify_customer_on_order_status` trigger — and
  /// [_collapseStatusDuplicates] keeps whichever is newer, so the surviving
  /// row's id can change between emissions. An id-keyed guard (the one inside
  /// `LocalNotificationService`) cannot see that; this one can.
  final Set<String> _announcedStatusChanges = <String>{};

  /// Conversations this device has already raised a banner for, keyed by
  /// [_threadAnnounceKey].
  ///
  /// A thread is one banner, not one per message: the collapsed row's id
  /// changes with every message that lands in it, so an id guard would ring
  /// twenty times for one conversation. The key is dropped again as soon as
  /// the thread has no unread row left ([_applyNotifications]), so the next
  /// message after the reader catches up rings once more.
  final Set<String> _announcedThreads = <String>{};

  NotificationCenterController(
    this._ref,
    this._repository,
    this._userId,
  ) : super(const NotificationCenterState.initial()) {
    WidgetsBinding.instance.addObserver(this);

    if (_userId == null || _userId!.trim().isEmpty) {
      state = state.copyWith(
        status: NotificationCenterStatus.empty,
        notifications: const <NotificationModel>[],
        clearError: true,
      );
      return;
    }

    unawaited(_start());
  }

  Future<void> _start() async {
    if (_started || _userId == null || _userId!.trim().isEmpty) {
      return;
    }
    _started = true;

    await refresh(showLoading: true);
    _notificationSubscription =
        _repository.watchUserNotifications(_userId!).listen(
      _applyNotifications,
      onError: (Object error, StackTrace stackTrace) {
        AppLogger.error(
          'Notification realtime subscription failed: $error',
          error,
          stackTrace,
        );
        if (!mounted) {
          return;
        }

        if (state.notifications.isEmpty) {
          state = state.copyWith(
            status: NotificationCenterStatus.error,
            errorMessage: 'Unable to sync notifications right now.',
            lastUpdatedAt: DateTime.now().toUtc(),
          );
          return;
        }

        state = state.copyWith(
          errorMessage: 'Notifications may be temporarily out of date.',
          lastUpdatedAt: DateTime.now().toUtc(),
        );
      },
    );
  }

  Future<void> refresh({bool showLoading = false}) async {
    if (_userId == null || _userId!.trim().isEmpty) {
      state = state.copyWith(
        status: NotificationCenterStatus.empty,
        notifications: const <NotificationModel>[],
        clearError: true,
      );
      return;
    }

    if (showLoading || state.notifications.isEmpty) {
      state = state.copyWith(
        status: NotificationCenterStatus.loading,
        clearError: true,
      );
    }

    try {
      final notifications =
          await _repository.getUserNotificationModels(userId: _userId!);
      _applyNotifications(notifications);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to refresh notifications: $error',
        error,
        stackTrace,
      );

      if (state.notifications.isNotEmpty) {
        state = state.copyWith(
          errorMessage: 'Could not refresh notifications.',
          lastUpdatedAt: DateTime.now().toUtc(),
        );
        return;
      }

      state = state.copyWith(
        status: NotificationCenterStatus.error,
        errorMessage: 'Could not load notifications.',
        lastUpdatedAt: DateTime.now().toUtc(),
      );
    }
  }

  void insertNotification(NotificationModel notification) {
    if (!mounted) {
      return;
    }

    if (notification.id.trim().isEmpty) {
      AppLogger.warning('Skipped notification insert because the id is empty.');
      return;
    }

    if (_userId != null &&
        _userId!.trim().isNotEmpty &&
        notification.recipientUserId.trim().isNotEmpty &&
        notification.recipientUserId != _userId) {
      return;
    }

    final alreadyPresent = state.notifications.any(
      (existing) => existing.id == notification.id,
    );

    final merged = _mergeNotifications(
      <NotificationModel>[notification, ...state.notifications],
    );

    state = state.copyWith(
      status: merged.isEmpty
          ? NotificationCenterStatus.empty
          : NotificationCenterStatus.success,
      notifications: merged,
      clearError: true,
      lastUpdatedAt: DateTime.now().toUtc(),
    );

    _ref
        .read(eventBusProvider)
        .emit(NotificationReceivedEvent(notification.id));

    if (!alreadyPresent) {
      unawaited(_showLocalNotification(notification));
    }
  }

  void insertPayload(
    Map<String, dynamic> payload, {
    String? fallbackTitle,
    String? fallbackBody,
  }) {
    if (_userId == null || _userId!.trim().isEmpty) {
      return;
    }

    final notification = NotificationModel.fromPayload(
      payload,
      fallbackTitle: fallbackTitle,
      fallbackBody: fallbackBody,
      fallbackRecipientUserId: _userId,
    );
    insertNotification(notification);
  }

  Future<void> markAsRead(String notificationId) async {
    final index = state.notifications.indexWhere(
      (notification) => notification.id == notificationId,
    );
    if (index == -1 || state.notifications[index].isRead) {
      return;
    }

    final previous = state.notifications;
    final updated = <NotificationModel>[
      for (final notification in previous)
        notification.id == notificationId
            ? notification.copyWith(isRead: true)
            : notification,
    ];

    state = state.copyWith(
      status: updated.isEmpty
          ? NotificationCenterStatus.empty
          : NotificationCenterStatus.success,
      notifications: updated,
      clearError: true,
      lastUpdatedAt: DateTime.now().toUtc(),
    );

    // Rows collapsed into this one are not in `state`, so nothing shows them,
    // but they are still unread in the table and still counted by anything
    // that asks the server. Best effort: the row the shopper saw is already
    // read locally and the collapse keeps it read whatever the twin says.
    //
    // A collapsed conversation is marked in one UPDATE instead of one per
    // message — a twenty-message thread would otherwise be twenty requests for
    // one tap — through the same filtered write `markConversationRead` uses.
    final NotificationModel tapped = previous[index];
    final String thread = tapped.type == NotificationType.newMessage
        ? (tapped.conversationId?.trim() ?? '')
        : '';
    if (thread.isNotEmpty && tapped.duplicateIds.isNotEmpty) {
      unawaited(_markCollapsedThreadRead(thread));
    } else {
      for (final duplicate in tapped.duplicateIds) {
        unawaited(_markCollapsedRowRead(duplicate));
      }
    }

    try {
      await _repository.markAsRead(notificationId);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to persist notification read state: $error',
        error,
        stackTrace,
      );

      state = state.copyWith(
        status: previous.isEmpty
            ? NotificationCenterStatus.empty
            : NotificationCenterStatus.success,
        notifications: previous,
        errorMessage: 'Could not update the notification.',
        lastUpdatedAt: DateTime.now().toUtc(),
      );
    }
  }

  /// Marks a row that [_collapseStatusDuplicates] hid, swallowing any failure:
  /// it is bookkeeping on a row nothing renders, and it must not turn into an
  /// error on the row the shopper did tap.
  Future<void> _markCollapsedRowRead(String notificationId) async {
    try {
      await _repository.markAsRead(notificationId);
    } catch (error) {
      AppLogger.warning(
        'Collapsed notification $notificationId stayed unread: $error',
      );
    }
  }

  /// The rest of a collapsed conversation, in one UPDATE. Swallows its own
  /// failure for [_markCollapsedRowRead]'s reason; the next open of the chat
  /// tries again.
  Future<void> _markCollapsedThreadRead(String conversationId) async {
    final String userId = _userId?.trim() ?? '';
    if (userId.isEmpty) return;
    try {
      await _repository.markConversationNotificationsAsRead(
        userId: userId,
        conversationId: conversationId,
      );
    } catch (error) {
      AppLogger.warning(
        'Collapsed conversation $conversationId stayed unread: $error',
      );
    }
  }

  /// The same, for the swipe that deleted the row it was collapsed into.
  /// Without it the twin returns on the next refresh and the row reappears.
  Future<void> _deleteCollapsedRow(String notificationId) async {
    try {
      await _repository.deleteNotification(notificationId);
    } catch (error) {
      AppLogger.warning(
        'Collapsed notification $notificationId was not deleted: $error',
      );
    }
  }

  /// The rest of a collapsed conversation, in one DELETE. The row the reader
  /// swiped is deleted by [deleteNotification] itself; this clears the
  /// messages folded into it, which would otherwise come back as their own
  /// rows on the next refresh.
  Future<void> _deleteCollapsedThread(String conversationId) async {
    final String userId = _userId?.trim() ?? '';
    if (userId.isEmpty) return;
    try {
      await _repository.deleteConversationNotifications(
        userId: userId,
        conversationId: conversationId,
      );
    } catch (error) {
      AppLogger.warning(
        'Collapsed conversation $conversationId was not deleted: $error',
      );
    }
  }

  Future<void> markAllAsRead() async {
    if (_userId == null || _userId!.trim().isEmpty) {
      return;
    }

    final unreadExists =
        state.notifications.any((notification) => !notification.isRead);
    if (!unreadExists) {
      return;
    }

    final previous = state.notifications;
    final updated = <NotificationModel>[
      for (final notification in previous) notification.copyWith(isRead: true),
    ];

    state = state.copyWith(
      status: updated.isEmpty
          ? NotificationCenterStatus.empty
          : NotificationCenterStatus.success,
      notifications: updated,
      clearError: true,
      lastUpdatedAt: DateTime.now().toUtc(),
    );

    try {
      await _repository.markAllAsRead(_userId!);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to mark all notifications as read: $error',
        error,
        stackTrace,
      );

      state = state.copyWith(
        status: previous.isEmpty
            ? NotificationCenterStatus.empty
            : NotificationCenterStatus.success,
        notifications: previous,
        errorMessage: 'Could not mark all notifications as read.',
        lastUpdatedAt: DateTime.now().toUtc(),
      );
    }
  }

  /// Marks the new-message notifications of one conversation read, when its
  /// chat is on screen: called by `ChatPage` as it opens and after it marks
  /// its messages read, and by [_applyNotifications] for rows that arrive
  /// while that chat is open.
  ///
  /// The badges and the inbox read this controller's state, so the rows are
  /// flipped here first (every count and list provider follows at once; no
  /// provider is invalidated), then one UPDATE persists them
  /// (`NotificationRepository.markConversationNotificationsAsRead`).
  ///
  /// No double work: nothing is sent unless this state holds an unread row
  /// for the conversation. A chat opened from its notification finds that row
  /// already flipped by the coordinator's `markAsRead`, so only other unread
  /// rows of the same chat (if any) are written. One call per conversation
  /// runs at a time.
  Future<void> markConversationRead(String conversationId) async {
    final String conversation = conversationId.trim();
    final String? userId = _userId?.trim();
    if (!mounted ||
        conversation.isEmpty ||
        userId == null ||
        userId.isEmpty ||
        _conversationMarksInFlight.contains(conversation)) {
      return;
    }

    final Set<String> ids = <String>{
      for (final notification in state.notifications)
        if (_isUnreadMessageOf(notification, conversation)) notification.id,
    };
    if (ids.isEmpty) {
      return;
    }

    _conversationMarksInFlight.add(conversation);
    _pendingReadIds.addAll(ids);
    _setReadState(ids, isRead: true);

    try {
      await _repository.markConversationNotificationsAsRead(
        userId: userId,
        conversationId: conversation,
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to mark conversation notifications as read: $error',
        error,
        stackTrace,
      );
      // Left unread; the next open of the chat, or the next row for it, tries
      // again.
      _setReadState(ids, isRead: false);
    } finally {
      _pendingReadIds.removeAll(ids);
      _conversationMarksInFlight.remove(conversation);
    }
  }

  /// Matches exactly what the server-side filter matches (`type` and
  /// `data->>conversation_id`), so the local flip and the UPDATE agree.
  bool _isUnreadMessageOf(NotificationModel notification, String conversation) {
    return !notification.isRead &&
        notification.type == NotificationType.newMessage &&
        (notification.metadata['conversation_id']?.toString().trim() ?? '') ==
            conversation;
  }

  void _setReadState(Set<String> ids, {required bool isRead}) {
    if (!mounted) {
      return;
    }
    bool needsChange(NotificationModel notification) =>
        ids.contains(notification.id) && notification.isRead != isRead;
    if (!state.notifications.any(needsChange)) {
      return;
    }
    final updated = <NotificationModel>[
      for (final notification in state.notifications)
        needsChange(notification)
            ? notification.copyWith(isRead: isRead)
            : notification,
    ];
    state = state.copyWith(
      notifications: updated,
      lastUpdatedAt: DateTime.now().toUtc(),
    );
  }

  /// Unread new-message rows whose chat is on screen, with the app in the
  /// foreground, are marked read as they arrive: the reader is looking at
  /// them. (`_showLocalNotification` holds their banner back on the same
  /// terms.)
  void _markOpenConversationsRead(List<NotificationModel> notifications) {
    final AppLifecycleState? lifecycle =
        WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) {
      return;
    }
    final Set<String> open = <String>{
      for (final notification in notifications)
        if (!notification.isRead &&
            notification.type == NotificationType.newMessage &&
            OpenConversationRegistry.isOpen(
              notification.metadata['conversation_id']?.toString(),
            ))
          notification.metadata['conversation_id'].toString().trim(),
    };
    for (final conversation in open) {
      unawaited(markConversationRead(conversation));
    }
  }

  Future<void> deleteNotification(String notificationId) async {
    final previous = state.notifications;
    final updated = previous
        .where((notification) => notification.id != notificationId)
        .toList(growable: false);

    if (previous.length == updated.length) {
      return;
    }

    // Whatever this row swallowed goes with it: a swipe that left the twin in
    // the table would be undone by the next refresh. A swiped conversation row
    // takes that thread's whole notification history with it, in one DELETE —
    // which is what "one row per thread" means for a swipe.
    final NotificationModel swiped = previous
        .firstWhere((notification) => notification.id == notificationId);
    final List<String> collapsed = swiped.duplicateIds;
    final String swipedThread = swiped.type == NotificationType.newMessage
        ? (swiped.conversationId?.trim() ?? '')
        : '';

    state = state.copyWith(
      status: updated.isEmpty
          ? NotificationCenterStatus.empty
          : NotificationCenterStatus.success,
      notifications: updated,
      clearError: true,
      lastUpdatedAt: DateTime.now().toUtc(),
    );

    if (swipedThread.isNotEmpty && collapsed.isNotEmpty) {
      unawaited(_deleteCollapsedThread(swipedThread));
    } else {
      for (final duplicate in collapsed) {
        unawaited(_deleteCollapsedRow(duplicate));
      }
    }

    try {
      await _repository.deleteNotification(notificationId);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to delete notification: $error',
        error,
        stackTrace,
      );

      state = state.copyWith(
        status: previous.isEmpty
            ? NotificationCenterStatus.empty
            : NotificationCenterStatus.success,
        notifications: previous,
        errorMessage: 'Could not delete the notification.',
        lastUpdatedAt: DateTime.now().toUtc(),
      );
    }
  }

  void _applyNotifications(List<NotificationModel> notifications) {
    if (!mounted) {
      return;
    }

    final previousIds = state.notifications
        .map((notification) => notification.id)
        .where((id) => id.trim().isNotEmpty)
        .toSet();
    final merged = <NotificationModel>[
      for (final notification in _mergeNotifications(notifications))
        !notification.isRead && _pendingReadIds.contains(notification.id)
            ? notification.copyWith(isRead: true)
            : notification,
    ];
    state = state.copyWith(
      status: merged.isEmpty
          ? NotificationCenterStatus.empty
          : NotificationCenterStatus.success,
      notifications: merged,
      clearError: true,
      lastUpdatedAt: DateTime.now().toUtc(),
    );

    // Before the first-sync return, so a chat opened cold (by a shared link or
    // before the inbox loaded) still clears its notifications.
    _markOpenConversationsRead(merged);

    // A thread whose rows are all read — here, or on another device — re-arms:
    // its next message is worth one banner again. Keys for a conversation that
    // has left the list entirely go the same way.
    final Set<String> unreadThreads = <String>{};
    for (final notification in merged) {
      if (notification.isRead) continue;
      final String? thread = _threadAnnounceKey(notification);
      if (thread != null) unreadThreads.add(thread);
    }
    _announcedThreads.retainWhere(unreadThreads.contains);

    if (!_hasCompletedInitialSync) {
      _hasCompletedInitialSync = true;
      // Everything already in the table has had whatever announcement it was
      // going to get, so the twin of any of these rows must not raise one.
      for (final notification in merged) {
        final String? key = _statusChangeKey(notification);
        if (key != null) {
          _announcedStatusChanges.add(key);
        }
      }
      _announcedThreads.addAll(unreadThreads);
      return;
    }

    for (final notification in merged) {
      final String? key = _statusChangeKey(notification);
      // Recorded for every status row, read or not: a change the shopper has
      // already seen must not be announced again by the other writer's row.
      final bool firstOfItsChange =
          key == null || _announcedStatusChanges.add(key);
      // Only an unread row records its thread: recording a read one would
      // suppress the banner for the next message to arrive in it.
      final String? thread =
          notification.isRead ? null : _threadAnnounceKey(notification);
      final bool firstOfItsThread =
          thread == null || _announcedThreads.add(thread);
      if (notification.isRead ||
          previousIds.contains(notification.id) ||
          !firstOfItsChange ||
          !firstOfItsThread) {
        continue;
      }
      unawaited(_showLocalNotification(notification));
    }
  }

  Future<void> _showLocalNotification(NotificationModel notification) async {
    // A message in the conversation the reader has on screen needs no banner:
    // they are reading it. The row is still written and still counts in the
    // inbox. Only while the app is in the foreground; a backgrounded app with
    // that chat open still gets one.
    if (notification.type == NotificationType.newMessage &&
        OpenConversationRegistry.isOpen(notification.conversationId) &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      return;
    }

    try {
      // What the reader agreed to be TOLD ABOUT. Neither arm below is an error
      // and neither touches the row: it is already in `state`, so it is in the
      // inbox and in the badge either way. Only the banner is withheld.
      //
      // `ready` is awaited rather than the state read, because the first banner
      // of a cold session is usually what creates this provider — see
      // `NotificationAlertPreferencesNotifier.ready`.
      final NotificationAlertPreferencesNotifier alerts =
          _ref.read(notificationAlertPreferencesProvider.notifier);
      await alerts.ready;
      final NotificationAlertPreferences preferences = alerts.state;
      final NotificationAlertKind kind = notificationAlertKindOf(notification);
      if (!preferences.allows(kind)) {
        AppLogger.debug(
          'Banner withheld: ${kind.name} is switched off in notification '
          'preferences (the row is still in the inbox).',
        );
        return;
      }
      // Held, not queued: the row's announcement keys are recorded by
      // `_applyNotifications` before this runs, so nothing fires later when the
      // window ends. The inbox is where a reader catches up, which is what the
      // screen says.
      if (preferences.holdsBannerAt(DateTime.now())) {
        AppLogger.debug(
          'Banner withheld: quiet hours (the row is still in the inbox).',
        );
        return;
      }

      // The stored title and body are English whatever the reader's language,
      // so the banner is composed from the row's data exactly as the inbox is.
      final AppLocalizations l10n =
          AppLocalizations(_ref.read(currentLanguageProvider));
      await LocalNotificationService().showModelNotification(
        notification,
        title: notificationTitleOf(l10n, notification),
        body: notificationBodyOf(l10n, notification),
      );
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to dispatch local notification: $error',
        error,
        stackTrace,
      );
    }
  }

  List<NotificationModel> _mergeNotifications(
    List<NotificationModel> notifications,
  ) {
    final byId = <String, NotificationModel>{};
    for (final notification in notifications) {
      final id = notification.id.trim();
      if (id.isEmpty) {
        continue;
      }

      final existing = byId[id];
      if (existing == null) {
        byId[id] = notification;
        continue;
      }

      final preferred = notification.createdAt.isAfter(existing.createdAt)
          ? notification
          : existing;
      byId[id] = preferred.copyWith(
        isRead: existing.isRead || notification.isRead,
        metadata: <String, dynamic>{
          ...existing.metadata,
          ...notification.metadata,
        },
        routeName: preferred.routeName ?? existing.routeName,
        routeParams: preferred.routeParams.isNotEmpty
            ? preferred.routeParams
            : existing.routeParams,
        relatedEntityId: preferred.relatedEntityId ?? existing.relatedEntityId,
      );
    }

    final values = byId.values.toList();
    values.sort((left, right) => right.createdAt.compareTo(left.createdAt));
    return _collapseMessageThreads(_collapseStatusDuplicates(values));
  }

  /// One conversation, one row.
  ///
  /// `sendNewMessageNotification` writes a row per message (its id *is* the
  /// message id), so a twenty-message thread was twenty rows in the inbox,
  /// twenty on the badge and twenty banners. They are folded here, on read,
  /// rather than at the writer: the sender's device cannot count the
  /// recipient's unread rows (RLS — `notifications_own` is own-rows-only), and
  /// an app already installed in the field keeps writing a row per message
  /// whatever a new writer would do. A reader-side fold covers both, and needs
  /// no migration.
  ///
  /// The newest row survives (the list arrives sorted newest first) and carries
  /// the whole thread: `collapsed_unread_count` is how many of the folded rows
  /// are unread — what the copy turns into "N new messages" — and the ids it
  /// swallowed go into `duplicate_notification_ids`, so marking or deleting it
  /// covers the rest. It is read only when **every** row is, which is what
  /// keeps the badge honest.
  ///
  /// A row whose `data` carries no `conversation_id` is left alone: it cannot
  /// be attributed to a thread, and folding it by sender would merge two
  /// conversations with one store.
  List<NotificationModel> _collapseMessageThreads(
    List<NotificationModel> notifications,
  ) {
    final result = <NotificationModel>[];
    final indexByConversation = <String, int>{};
    final unreadByConversation = <String, int>{};
    final swallowedByConversation = <String, Set<String>>{};

    for (final notification in notifications) {
      final String conversation =
          notification.type == NotificationType.newMessage
              ? (notification.conversationId?.trim() ?? '')
              : '';
      if (conversation.isEmpty) {
        result.add(notification);
        continue;
      }

      // A row that is itself the result of an earlier fold — which is what
      // `insertNotification` hands back in, since it merges against the
      // collapsed state rather than the table — already stands for several
      // messages. Counting it as one would lose them.
      final int carried = notification.isRead
          ? 0
          : (notification.unreadInThread > 1 ? notification.unreadInThread : 1);

      final int? keptIndex = indexByConversation[conversation];
      if (keptIndex == null) {
        indexByConversation[conversation] = result.length;
        unreadByConversation[conversation] = carried;
        swallowedByConversation[conversation] = <String>{
          ...notification.duplicateIds,
        };
        result.add(notification);
        continue;
      }

      if (carried > 0) {
        unreadByConversation[conversation] =
            (unreadByConversation[conversation] ?? 0) + carried;
      }
      swallowedByConversation[conversation]!
        ..addAll(notification.duplicateIds)
        ..add(notification.id.trim());

      final NotificationModel kept = result[keptIndex];
      result[keptIndex] = kept.copyWith(
        // A thread with one unread message in it is an unread thread.
        isRead: kept.isRead && notification.isRead,
        // The kept row wins every key it has; an older row can still fill a
        // gap, the way the status collapse lets one writer supply what the
        // other left out.
        metadata: <String, dynamic>{
          ...notification.metadata,
          ...kept.metadata,
        },
      );
    }

    for (final entry in indexByConversation.entries) {
      final NotificationModel kept = result[entry.value];
      final String keptId = kept.id.trim();
      final List<String> swallowed = swallowedByConversation[entry.key]!
          .where((id) => id.isNotEmpty && id != keptId)
          .toList();
      result[entry.value] = kept.copyWith(
        metadata: <String, dynamic>{
          ...kept.metadata,
          'collapsed_unread_count': unreadByConversation[entry.key] ?? 0,
          if (swallowed.isNotEmpty) 'duplicate_notification_ids': swallowed,
        },
      );
    }

    return result;
  }

  /// The thread a banner would be about, or `null` for anything that is not a
  /// new-message row with a conversation to name.
  static String? _threadAnnounceKey(NotificationModel notification) {
    if (notification.type != NotificationType.newMessage) return null;
    final String conversation = notification.conversationId?.trim() ?? '';
    return conversation.isEmpty ? null : 'chat:$conversation';
  }

  /// One change, one row.
  ///
  /// The store's screen writes an `orderstatusupdate` row itself
  /// (`order_fulfilment.dart`), and backend's
  /// `notify_customer_on_order_status` trigger writes one for every status
  /// change including the café till's. The trigger dedupes its own writes
  /// within two minutes, but it cannot see the client's row: the two ids
  /// differ (`<orderId>_<status>` as a UUID v5, against the trigger's own), so
  /// [_mergeNotifications]'s id map keeps both and the shopper would read the
  /// same change twice.
  ///
  /// The newest row survives (the list arrives sorted newest first), it counts
  /// as read when either row was read — the same rule the id merge above uses —
  /// and it carries the ids it swallowed so marking or deleting it covers them.
  List<NotificationModel> _collapseStatusDuplicates(
    List<NotificationModel> notifications,
  ) {
    final result = <NotificationModel>[];
    final indexByKey = <String, int>{};

    for (final notification in notifications) {
      final String? key = _statusChangeKey(notification);
      if (key == null) {
        result.add(notification);
        continue;
      }

      final int? keptIndex = indexByKey[key];
      if (keptIndex == null) {
        indexByKey[key] = result.length;
        result.add(notification);
        continue;
      }

      final NotificationModel kept = result[keptIndex];
      final List<String> swallowed = <String>{
        ...kept.duplicateIds,
        ...notification.duplicateIds,
        notification.id.trim(),
      }.where((id) => id.isNotEmpty && id != kept.id.trim()).toList();
      result[keptIndex] = kept.copyWith(
        isRead: kept.isRead || notification.isRead,
        // The kept row wins every field it has; the dropped row can still fill
        // a gap — one writer may carry `store_name` or `table_id` and the
        // other not.
        metadata: <String, dynamic>{
          ...notification.metadata,
          ...kept.metadata,
          'duplicate_notification_ids': swallowed,
        },
      );
    }

    return result;
  }

  /// The change a row is about, independent of which writer created it, or
  /// `null` when the row is not an order-status change or cannot say which one.
  static String? _statusChangeKey(NotificationModel notification) {
    final String order = notification.orderId?.trim() ?? '';
    if (order.isEmpty) {
      return null;
    }

    if (notification.type == NotificationType.orderStatusUpdate) {
      final String status =
          (notification.metadata['status']?.toString().trim() ?? '')
              .toLowerCase();
      return status.isEmpty ? null : 'orderstatus:$order:$status';
    }

    // A cancellation addressed to the customer is the same fact as a status
    // change to `cancelled`, and a store cancelling an order produces both: the
    // store's screen writes the status row, the trigger writes the cancellation
    // one. Same key, so the shopper is told once. The store's own copy (the
    // shopper's cancel action) is not a customer copy and never collapses.
    if (notification.type == NotificationType.orderCancelled &&
        notificationIsOrderCustomerCopy(notification)) {
      return 'orderstatus:$order:cancelled';
    }

    return null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(refresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notificationSubscription?.cancel();
    super.dispose();
  }
}

final notificationCenterProvider = StateNotifierProvider<
    NotificationCenterController, NotificationCenterState>((ref) {
  final repository = ref.watch(notificationRepositoryProvider);
  final userId = ref.watch(currentUserIdProvider);
  return NotificationCenterController(ref, repository, userId);
});

final userNotificationsProvider =
    Provider.autoDispose<AsyncValue<List<NotificationModel>>>((ref) {
  final state = ref.watch(notificationCenterProvider);

  switch (state.status) {
    case NotificationCenterStatus.idle:
    case NotificationCenterStatus.loading:
      return const AsyncLoading<List<NotificationModel>>();
    case NotificationCenterStatus.success:
    case NotificationCenterStatus.empty:
      return AsyncData<List<NotificationModel>>(state.notifications);
    case NotificationCenterStatus.error:
      return AsyncError<List<NotificationModel>>(
        state.errorMessage ?? 'Unable to load notifications.',
        StackTrace.current,
      );
  }
});

final filteredNotificationsProvider =
    Provider.autoDispose<AsyncValue<List<NotificationModel>>>((ref) {
  final notificationsAsync = ref.watch(userNotificationsProvider);
  final filters = ref.watch(notificationFiltersProvider);

  return notificationsAsync.whenData((notifications) {
    return notifications.where((notification) {
      if (!filters.showReadNotifications && notification.isRead) {
        return false;
      }

      switch (notification.type) {
        case NotificationType.newOrder:
        // A tab opened and a round sent are new orders arriving at the
        // counter, so the "New orders" row governs them rather than a seventh
        // filter nobody asked for.
        case NotificationType.cafeTabOpened:
        case NotificationType.cafeRound:
          return filters.showNewOrders;
        case NotificationType.newMessage:
          return filters.showNewMessages;
        case NotificationType.orderStatusUpdate:
          return filters.showOrderStatusUpdates;
        case NotificationType.orderCancelled:
          return filters.showOrderCancelled;
        case NotificationType.dailySummary:
          return filters.showDailySummaries;
        case NotificationType.general:
        case NotificationType.test:
          return filters.showGeneralNotifications;
      }
    }).toList(growable: false);
  });
});

final notificationUnreadCountProvider = Provider<int>((ref) {
  final state = ref.watch(notificationCenterProvider);
  return state.unreadCount;
});

final unreadNotificationsCountProvider =
    Provider.autoDispose<AsyncValue<int>>((ref) {
  final state = ref.watch(notificationCenterProvider);

  switch (state.status) {
    case NotificationCenterStatus.idle:
    case NotificationCenterStatus.loading:
      return const AsyncLoading<int>();
    case NotificationCenterStatus.success:
    case NotificationCenterStatus.empty:
      return AsyncData<int>(state.unreadCount);
    case NotificationCenterStatus.error:
      return AsyncError<int>(
        state.errorMessage ?? 'Unable to load unread count.',
        StackTrace.current,
      );
  }
});

class _NotificationRouteResolution {
  final String routeKey;
  final String? location;
  final String? namedRoute;
  final Map<String, String> pathParameters;
  final Map<String, String> queryParameters;
  final Object? extra;

  const _NotificationRouteResolution._({
    required this.routeKey,
    this.location,
    this.namedRoute,
    this.pathParameters = const <String, String>{},
    this.queryParameters = const <String, String>{},
    this.extra,
  });

  const _NotificationRouteResolution.location({
    required String routeKey,
    required String location,
  }) : this._(
          routeKey: routeKey,
          location: location,
        );

  const _NotificationRouteResolution.named({
    required String routeKey,
    required String namedRoute,
    Map<String, String> pathParameters = const <String, String>{},
    Map<String, String> queryParameters = const <String, String>{},
    Object? extra,
  }) : this._(
          routeKey: routeKey,
          namedRoute: namedRoute,
          pathParameters: pathParameters,
          queryParameters: queryParameters,
          extra: extra,
        );
}

class NotificationNavigationCoordinator {
  final Ref _ref;
  final Set<String> _handledNotificationIds = <String>{};
  bool _isRouting = false;
  String? _activeRouteKey;
  String? _lastRouteKey;
  DateTime? _lastRouteAt;

  NotificationNavigationCoordinator(this._ref);

  Future<void> openNotification(
    NotificationModel notification, {
    String source = 'notification_center',
  }) {
    return _routeNotification(
      notification,
      source: source,
      dedupeByNotificationId: false,
    );
  }

  Future<void> handleRemoteMessage(
    RemoteMessage message, {
    required bool navigate,
    required String source,
  }) async {
    final notification = _notificationFromRemoteMessage(message);
    _ref
        .read(notificationCenterProvider.notifier)
        .insertNotification(notification);

    if (!navigate) {
      return;
    }

    await _routeNotification(
      notification,
      source: source,
      dedupeByNotificationId: true,
    );
  }

  Future<void> _routeNotification(
    NotificationModel notification, {
    required String source,
    required bool dedupeByNotificationId,
  }) async {
    final notificationId = notification.id.trim();
    final currentUserId = _ref.read(currentUserIdProvider);
    final target = _resolveTarget(notification);

    if (currentUserId != null &&
        notification.recipientUserId.trim().isNotEmpty &&
        notification.recipientUserId != currentUserId) {
      AppLogger.warning(
        'Skipped notification route because the payload recipient does not match the current user.',
      );
      return;
    }

    if (_isRouting) {
      AppLogger.debug(
        'Skipping notification route while another notification is being processed.',
      );
      return;
    }

    if (dedupeByNotificationId &&
        notificationId.isNotEmpty &&
        _handledNotificationIds.contains(notificationId)) {
      AppLogger.debug(
        'Skipping duplicate notification tap for $notificationId from $source.',
      );
      return;
    }

    if (_lastRouteKey == target.routeKey &&
        _lastRouteAt != null &&
        DateTime.now().difference(_lastRouteAt!) <
            const Duration(milliseconds: 900)) {
      AppLogger.debug(
        'Skipping repeated navigation to ${target.routeKey} from $source.',
      );
      return;
    }

    _isRouting = true;
    _activeRouteKey = target.routeKey;

    AppLogger.info(
      'notification_route_requested source=$source routeKey=${target.routeKey} notificationId=$notificationId',
    );

    try {
      final ready = await _waitForRouterAndSessionReady();
      if (!ready) {
        AppLogger.warning(
          'Notification route skipped because the router was not ready in time.',
        );
        await _goSafeFallback(notification);
        return;
      }

      if (!notification.isRead && notificationId.isNotEmpty) {
        unawaited(_ref
            .read(notificationCenterProvider.notifier)
            .markAsRead(notificationId));
      }

      await _performNavigation(target);

      AppLogger.info(
        'notification_route_completed source=$source routeKey=${target.routeKey} notificationId=$notificationId',
      );

      if (dedupeByNotificationId && notificationId.isNotEmpty) {
        _rememberHandledNotificationId(notificationId);
      }

      _lastRouteKey = target.routeKey;
      _lastRouteAt = DateTime.now();
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to navigate from notification: $error',
        error,
        stackTrace,
      );
      await _goSafeFallback(notification);
    } finally {
      _isRouting = false;
      _activeRouteKey = null;
    }
  }

  NotificationModel _notificationFromRemoteMessage(RemoteMessage message) {
    final payload = _normalizePayload(
      <String, dynamic>{
        ...message.data,
        if (message.messageId != null && message.messageId!.trim().isNotEmpty)
          'id': message.messageId,
      },
      fallbackTitle: message.notification?.title,
      fallbackBody: message.notification?.body,
    );

    return NotificationModel.fromPayload(
      payload,
      fallbackTitle: message.notification?.title,
      fallbackBody: message.notification?.body,
      fallbackRecipientUserId: _ref.read(currentUserIdProvider),
    );
  }

  Map<String, dynamic> normalizePayload(
    Map<String, dynamic> payload, {
    String? fallbackTitle,
    String? fallbackBody,
  }) {
    return _normalizePayload(
      payload,
      fallbackTitle: fallbackTitle,
      fallbackBody: fallbackBody,
    );
  }

  Map<String, dynamic> _normalizePayload(
    Map<String, dynamic> payload, {
    String? fallbackTitle,
    String? fallbackBody,
  }) {
    final routeParams = _parseDynamicMap(
      payload['routeParams'] ?? payload['route_params'],
    );
    final notificationId = _firstString([
      payload['id'],
      payload['notificationId'],
      payload['notification_id'],
      routeParams['notificationId'],
      routeParams['notification_id'],
    ]);
    final routeName = _firstString([
      payload['routeName'],
      payload['route_name'],
      payload['route'],
      payload['routeTarget'],
      payload['route_target'],
    ]);
    final conversationId = _firstString([
      payload['conversationId'],
      payload['conversation_id'],
      payload['chatId'],
      payload['chat_id'],
      payload['roomId'],
      payload['room_id'],
      routeParams['conversationId'],
      routeParams['conversation_id'],
      routeParams['chatId'],
      routeParams['chat_id'],
      routeParams['roomId'],
      routeParams['room_id'],
    ]);
    final orderId = _firstString([
      payload['orderId'],
      payload['order_id'],
      payload['relatedEntityId'],
      payload['related_entity_id'],
      routeParams['orderId'],
      routeParams['order_id'],
      routeParams['extra'],
    ]);
    final storeId = _firstString([
      payload['storeId'],
      payload['store_id'],
      routeParams['storeId'],
      routeParams['store_id'],
    ]);
    final senderId = _firstString([
      payload['senderId'],
      payload['sender_id'],
      routeParams['senderId'],
      routeParams['sender_id'],
    ]);
    final senderName = _firstString([
      payload['senderName'],
      payload['sender_name'],
      routeParams['senderName'],
      routeParams['sender_name'],
    ]);
    final photoUrl = _firstString([
      payload['photoUrl'],
      payload['photo_url'],
      routeParams['photoUrl'],
      routeParams['photo_url'],
    ]);
    final userId = _firstString([
      payload['userId'],
      payload['user_id'],
      routeParams['userId'],
      routeParams['user_id'],
    ]);

    return <String, dynamic>{
      ...payload,
      if (fallbackTitle != null &&
          (payload['title'] == null ||
              payload['title'].toString().trim().isEmpty))
        'title': fallbackTitle,
      if (fallbackBody != null &&
          (payload['body'] == null ||
              payload['body'].toString().trim().isEmpty))
        'body': fallbackBody,
      if (notificationId != null) 'id': notificationId,
      if (notificationId != null) 'notificationId': notificationId,
      if (routeName != null) 'routeName': routeName,
      'routeParams': <String, dynamic>{
        ...routeParams,
        if (notificationId != null) 'notificationId': notificationId,
        if (conversationId != null) 'conversationId': conversationId,
        if (!routeParams.containsKey('conversation_id') &&
            conversationId != null)
          'conversation_id': conversationId,
        if (!routeParams.containsKey('chatId') && conversationId != null)
          'chatId': conversationId,
        if (!routeParams.containsKey('chat_id') && conversationId != null)
          'chat_id': conversationId,
        if (!routeParams.containsKey('roomId') && conversationId != null)
          'roomId': conversationId,
        if (!routeParams.containsKey('room_id') && conversationId != null)
          'room_id': conversationId,
        if (orderId != null) 'orderId': orderId,
        if (!routeParams.containsKey('order_id') && orderId != null)
          'order_id': orderId,
        if (storeId != null) 'storeId': storeId,
        if (!routeParams.containsKey('store_id') && storeId != null)
          'store_id': storeId,
        if (senderId != null) 'senderId': senderId,
        if (!routeParams.containsKey('sender_id') && senderId != null)
          'sender_id': senderId,
        if (senderName != null) 'senderName': senderName,
        if (!routeParams.containsKey('sender_name') && senderName != null)
          'sender_name': senderName,
        if (photoUrl != null) 'photoUrl': photoUrl,
        if (!routeParams.containsKey('photo_url') && photoUrl != null)
          'photo_url': photoUrl,
        if (userId != null) 'userId': userId,
        if (!routeParams.containsKey('user_id') && userId != null)
          'user_id': userId,
        if ((routeName == '/OrderDetail' || routeName == 'OrderDetail') &&
            orderId != null &&
            !routeParams.containsKey('extra'))
          'extra': orderId,
      },
    };
  }

  _NotificationRouteResolution _resolveTarget(NotificationModel notification) {
    final explicitTarget = notification.routeName?.trim();
    final conversationId = notification.conversationId?.trim() ?? '';
    final orderId = notification.orderId?.trim() ?? '';

    if ((notification.type == NotificationType.newMessage ||
            explicitTarget == '/chatPage' ||
            explicitTarget == 'chatPage') &&
        conversationId.isNotEmpty) {
      return _NotificationRouteResolution.named(
        routeKey: 'chat:$conversationId',
        namedRoute: 'chatPage',
        extra: <String, dynamic>{
          'name': notification.senderName ?? notification.storeName ?? 'Chat',
          'roomId': conversationId,
          'storeId': notification.storeId ?? '',
          'photoUrl': notification.photoUrl ?? '',
          'userId': notification.senderId ??
              _stringValue(notification.routeParams['userId']) ??
              '',
          'showFavoriteAction':
              _isCustomerOnboardingStep(_ref.read(onboardingStateProvider)),
          'returnRouteName': 'NotificationsPage',
        },
      );
    }

    // A tab opened at a table, or another round on one, is read at the
    // counter. The table detail is a panel inside the floor rather than a
    // route (pos's map), so the floor — `/ManageTables`, which is also the
    // till and the wall in their modes — is as close as a tap can land.
    if (notificationIsCafeTabEvent(notification)) {
      return const _NotificationRouteResolution.named(
        routeKey: 'cafe:floor',
        namedRoute: 'ManageTables',
      );
    }

    // A status update is addressed to the SHOPPER who placed the order, so it
    // lands on their own order history. The type is checked before the stored
    // route on purpose: rows written before 2026-09-14 carry `/OrderDetail`,
    // which is the store-side page.
    if (notification.type == NotificationType.orderStatusUpdate) {
      final _NotificationRouteResolution? tab = _cafeTabTarget(notification);
      if (tab != null) {
        return tab;
      }
      // `?orderId=` opens that order's sheet on arrival (lead, 2026-09-24):
      // the route takes it, and an id the list does not hold is ignored, so
      // the shopper still lands on their orders either way.
      return _NotificationRouteResolution.named(
        routeKey: orderId.isEmpty ? 'orders:customer' : 'orders:$orderId',
        namedRoute: 'UserOrders',
        queryParameters: orderId.isEmpty
            ? const <String, String>{}
            : <String, String>{'orderId': orderId},
      );
    }

    // A cancellation addressed to the shopper is read on their own pages, not
    // on the `/OrderDetail` the row may have stored: that is the store's.
    if (notification.type == NotificationType.orderCancelled &&
        notificationIsOrderCustomerCopy(notification)) {
      final _NotificationRouteResolution? tab = _cafeTabTarget(notification);
      if (tab != null) {
        return tab;
      }
      return _NotificationRouteResolution.named(
        routeKey: orderId.isEmpty ? 'orders:customer' : 'orders:$orderId',
        namedRoute: 'UserOrders',
        queryParameters: orderId.isEmpty
            ? const <String, String>{}
            : <String, String>{'orderId': orderId},
      );
    }

    if ((notification.type == NotificationType.newOrder ||
            explicitTarget == '/OrderDetail' ||
            explicitTarget == 'OrderDetail') &&
        orderId.isNotEmpty) {
      return _NotificationRouteResolution.named(
        routeKey: 'order:$orderId',
        namedRoute: 'OrderDetail',
        extra: orderId,
      );
    }

    final namedRoute = _normalizeNamedRoute(explicitTarget);
    if (namedRoute != null) {
      return _NotificationRouteResolution.named(
        routeKey: _buildRouteKey(namedRoute, notification),
        namedRoute: namedRoute,
        pathParameters: _stringMap(notification.routeParams['pathParameters']),
        queryParameters:
            _stringMap(notification.routeParams['queryParameters']),
        extra: notification.routeParams['extra'],
      );
    }

    if (explicitTarget != null && explicitTarget.isNotEmpty) {
      return _NotificationRouteResolution.location(
        routeKey: explicitTarget,
        location: _buildLocation(explicitTarget, notification.routeParams),
      );
    }

    return _fallbackTarget(notification);
  }

  /// A café tab's own page, or `null` when this row is not a tab or cannot say
  /// which one.
  ///
  /// An `in_store` order is a table's tab, not a line in the marketplace
  /// history: it is read on `InStoreOrderPage`, with its rounds, its table and
  /// its slip. `cloudehub_order` takes all four handles as query parameters, so
  /// nothing in the router changes; `qr` is passed on only when the row carries
  /// it, and the page otherwise falls back to the token remembered for that
  /// table.
  ///
  /// With any handle missing the page would render "order information is
  /// missing", so the shopper's own order list — which does list in-store
  /// orders — stays the fallback.
  _NotificationRouteResolution? _cafeTabTarget(NotificationModel notification) {
    if (!notificationIsCafeTab(notification)) {
      return null;
    }

    final String orderId = notification.orderId?.trim() ?? '';
    final String storeId = notification.storeId?.trim() ?? '';
    final String tableId = notification.tableId?.trim() ?? '';
    if (orderId.isEmpty || storeId.isEmpty || tableId.isEmpty) {
      return null;
    }

    final String qrToken = notification.tableQrToken?.trim() ?? '';
    return _NotificationRouteResolution.named(
      routeKey: 'cafe:tab:$orderId',
      namedRoute: 'cloudehub_order',
      queryParameters: <String, String>{
        'orderId': orderId,
        'storeId': storeId,
        'tableId': tableId,
        if (qrToken.isNotEmpty) 'qr': qrToken,
      },
    );
  }

  _NotificationRouteResolution _fallbackTarget(NotificationModel notification) {
    switch (notification.type) {
      case NotificationType.newMessage:
        return const _NotificationRouteResolution.named(
          routeKey: 'messages:list',
          namedRoute: 'ChatList',
          extra: <String, dynamic>{
            'returnRouteName': 'NotificationsPage',
          },
        );
      case NotificationType.newOrder:
        if (_isStoreOnboardingStep(_ref.read(onboardingStateProvider))) {
          return const _NotificationRouteResolution.named(
            routeKey: 'orders:store',
            namedRoute: 'OrderPage',
          );
        }
        return const _NotificationRouteResolution.named(
          routeKey: 'orders:customer',
          namedRoute: 'UserOrders',
        );
      // Always the shopper's: the RPC only sends it to the order's customer,
      // who may also own a store.
      case NotificationType.orderStatusUpdate:
        return const _NotificationRouteResolution.named(
          routeKey: 'orders:customer',
          namedRoute: 'UserOrders',
        );
      // The shopper's own cancel action sends this to the store owner, and
      // `_resolveTarget` normally lands on `OrderDetail` first, through the
      // stored `/OrderDetail` route and the order id. Since the status trigger
      // (2026-09-24) a cancellation can also be addressed to the CUSTOMER, and
      // that copy belongs on their own history.
      case NotificationType.orderCancelled:
        if (notificationIsOrderCustomerCopy(notification)) {
          return const _NotificationRouteResolution.named(
            routeKey: 'orders:customer',
            namedRoute: 'UserOrders',
          );
        }
        return const _NotificationRouteResolution.named(
          routeKey: 'orders:store',
          namedRoute: 'OrderPage',
        );
      // The counter's own two. `_resolveTarget` already sends them to the
      // floor; this is the path for a row that cannot say which tab it is.
      case NotificationType.cafeTabOpened:
      case NotificationType.cafeRound:
        return const _NotificationRouteResolution.named(
          routeKey: 'cafe:floor',
          namedRoute: 'ManageTables',
        );
      case NotificationType.dailySummary:
      case NotificationType.general:
      case NotificationType.test:
        return const _NotificationRouteResolution.named(
          routeKey: 'notifications:center',
          namedRoute: 'NotificationsPage',
        );
    }
  }

  Future<bool> _waitForRouterAndSessionReady() async {
    final deadline = DateTime.now().add(const Duration(seconds: 12));
    while (DateTime.now().isBefore(deadline)) {
      final onboarding = _ref.read(onboardingStateProvider);
      if (appNavigatorKey.currentContext != null &&
          onboarding != AppOnboardingStep.loading) {
        return true;
      }
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }

    return appNavigatorKey.currentContext != null;
  }

  Future<void> _performNavigation(_NotificationRouteResolution target) async {
    if (_activeRouteKey == target.routeKey &&
        _lastRouteKey == target.routeKey &&
        _lastRouteAt != null &&
        DateTime.now().difference(_lastRouteAt!) <
            const Duration(milliseconds: 900)) {
      AppLogger.info(
        'notification_route_suppressed routeKey=${target.routeKey} reason=duplicate_window',
      );
      return;
    }

    if (target.namedRoute != null) {
      clowdGoNamed(
        target.namedRoute!,
        pathParameters: target.pathParameters,
        queryParameters: target.queryParameters,
        extra: target.extra,
        source: 'notification',
      );
      return;
    }

    if (target.location != null && target.location!.trim().isNotEmpty) {
      clowdGo(target.location!, source: 'notification');
      return;
    }

    throw StateError('Notification route target could not be resolved.');
  }

  Future<void> _goSafeFallback(NotificationModel notification) async {
    final fallback = _fallbackTarget(notification);
    try {
      await _performNavigation(fallback);
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to navigate to notification fallback: $error',
        error,
        stackTrace,
      );
      clowdGoNamed('NotificationsPage', source: 'notification_fallback');
    }
  }

  void _rememberHandledNotificationId(String id) {
    _handledNotificationIds.add(id);
    if (_handledNotificationIds.length <= 100) {
      return;
    }
    _handledNotificationIds.remove(_handledNotificationIds.first);
  }

  String? _normalizeNamedRoute(String? rawRoute) {
    switch (rawRoute?.trim()) {
      case 'chatPage':
      case '/chatPage':
        return 'chatPage';
      case 'ChatList':
      case '/ChatList':
        return 'ChatList';
      case 'OrderDetail':
      case '/OrderDetail':
        return 'OrderDetail';
      case 'OrderPage':
      case '/OrderPage':
        return 'OrderPage';
      case 'UserOrders':
      case '/UserOrders':
        return 'UserOrders';
      case 'NotificationsPage':
      case '/NotificationsPage':
        return 'NotificationsPage';
      default:
        return rawRoute != null && !rawRoute.startsWith('/') ? rawRoute : null;
    }
  }

  String _buildRouteKey(String routeName, NotificationModel notification) {
    switch (routeName) {
      case 'chatPage':
        return 'chat:${notification.conversationId ?? 'unknown'}';
      case 'OrderDetail':
        return 'order:${notification.orderId ?? 'unknown'}';
      default:
        return routeName;
    }
  }

  String _buildLocation(String route, Map<String, dynamic> routeParams) {
    final queryParameters = _stringMap(routeParams['queryParameters']);
    if (queryParameters.isEmpty) {
      return route;
    }
    return Uri(
      path: route,
      queryParameters: queryParameters,
    ).toString();
  }

  static Map<String, dynamic> _parseDynamicMap(dynamic rawValue) {
    if (rawValue is Map<String, dynamic>) {
      return Map<String, dynamic>.from(rawValue);
    }
    if (rawValue is Map) {
      return rawValue.map(
        (key, value) => MapEntry(key.toString(), value),
      );
    }
    if (rawValue is String && rawValue.trim().isNotEmpty) {
      try {
        final decoded = json.decode(rawValue);
        if (decoded is Map<String, dynamic>) {
          return Map<String, dynamic>.from(decoded);
        }
        if (decoded is Map) {
          return decoded.map(
            (key, value) => MapEntry(key.toString(), value),
          );
        }
      } catch (_) {}
    }
    return const <String, dynamic>{};
  }

  static Map<String, String> _stringMap(dynamic rawValue) {
    final dynamicMap = _parseDynamicMap(rawValue);
    if (dynamicMap.isEmpty) {
      return const <String, String>{};
    }

    final result = <String, String>{};
    dynamicMap.forEach((key, value) {
      final normalized = _stringValue(value);
      if (normalized != null) {
        result[key] = normalized;
      }
    });
    return result;
  }

  static String? _firstString(Iterable<dynamic> values) {
    for (final value in values) {
      final normalized = _stringValue(value);
      if (normalized != null) {
        return normalized;
      }
    }
    return null;
  }

  static String? _stringValue(dynamic rawValue) {
    if (rawValue == null) {
      return null;
    }
    final normalized = rawValue.toString().trim();
    return normalized.isEmpty ? null : normalized;
  }

  static bool _isStoreOnboardingStep(AppOnboardingStep step) {
    return step == AppOnboardingStep.completedStoreOwner ||
        step == AppOnboardingStep.needsStoreProfileSetup;
  }

  static bool _isCustomerOnboardingStep(AppOnboardingStep step) {
    return step == AppOnboardingStep.completedCustomer ||
        step == AppOnboardingStep.needsCustomerProfileSetup;
  }
}

final notificationNavigationCoordinatorProvider =
    Provider<NotificationNavigationCoordinator>((ref) {
  return NotificationNavigationCoordinator(ref);
});

class NotificationActions {
  final Ref _ref;
  NotificationActions(this._ref);

  NotificationCenterController get _controller =>
      _ref.read(notificationCenterProvider.notifier);
  NotificationRepository get _repository =>
      _ref.read(notificationRepositoryProvider);
  NotificationNavigationCoordinator get _navigationCoordinator =>
      _ref.read(notificationNavigationCoordinatorProvider);

  Future<void> refresh() => _controller.refresh(showLoading: true);
  Future<void> markAsRead(String notificationId) =>
      _controller.markAsRead(notificationId);
  Future<void> markAllAsRead() => _controller.markAllAsRead();
  Future<void> deleteNotification(String notificationId) =>
      _controller.deleteNotification(notificationId);

  void insertPayload(
    Map<String, dynamic> payload, {
    String? fallbackTitle,
    String? fallbackBody,
  }) {
    _controller.insertPayload(
      _navigationCoordinator.normalizePayload(
        payload,
        fallbackTitle: fallbackTitle,
        fallbackBody: fallbackBody,
      ),
      fallbackTitle: fallbackTitle,
      fallbackBody: fallbackBody,
    );
  }

  Future<void> openNotification(
    BuildContext _,
    NotificationModel notification,
  ) async {
    await _navigationCoordinator.openNotification(notification);
  }

  /// `false` when nothing was sent (no valid store owner); see the repository.
  Future<bool> sendNewOrderNotification({
    required String storeId,
    required String customerName,
    required String orderNumber,
    required double totalAmount,
    String? orderId,
    int? itemCount,
  }) {
    return _repository.sendNewOrderNotification(
      storeId: storeId,
      customerName: customerName,
      orderNumber: orderNumber,
      totalAmount: totalAmount,
      orderId: orderId,
      itemCount: itemCount,
    );
  }

  Future<void> sendNewMessageNotification({
    required String recipientId,
    required String senderId,
    required String messageId,
    String? senderName,
    String? conversationId,
    String? storeId,
  }) {
    return _repository.sendNewMessageNotification(
      recipientId: recipientId,
      senderId: senderId,
      messageId: messageId,
      senderName: senderName,
      conversationId: conversationId,
      storeId: storeId,
    );
  }

  /// The four optional handles are pass-through: see
  /// `NotificationRepository.sendOrderStatusUpdateNotification`. A caller that
  /// knows the store or the table should pass them, so the shopper's row can
  /// name the store and a café tab can be opened from it.
  Future<void> sendOrderStatusUpdateNotification({
    required String customerId,
    required String orderNumber,
    required String status,
    required String orderId,
    String? storeId,
    String? storeName,
    String? orderType,
    String? tableId,
  }) {
    return _repository.sendOrderStatusUpdateNotification(
      customerId: customerId,
      orderNumber: orderNumber,
      status: status,
      orderId: orderId,
      storeId: storeId,
      storeName: storeName,
      orderType: orderType,
      tableId: tableId,
    );
  }

  Future<void> testNotification(String userId) {
    return _repository.testNotification(userId);
  }
}

final notificationActionsProvider = Provider<NotificationActions>((ref) {
  return NotificationActions(ref);
});

class NotificationForegroundBridge {
  final Ref _ref;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  bool _handledInitialMessage = false;

  NotificationForegroundBridge(this._ref);

  Future<void> initialize() async {
    _foregroundSubscription ??=
        FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    _openedSubscription ??= FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => unawaited(
        _ref
            .read(notificationNavigationCoordinatorProvider)
            .handleRemoteMessage(
              message,
              navigate: true,
              source: 'background_notification_tap',
            ),
      ),
    );

    if (_handledInitialMessage) {
      return;
    }

    try {
      final initialMessage =
          await FirebaseMessaging.instance.getInitialMessage();
      _handledInitialMessage = true;
      if (initialMessage != null) {
        await _ref
            .read(notificationNavigationCoordinatorProvider)
            .handleRemoteMessage(
              initialMessage,
              navigate: true,
              source: 'terminated_notification_tap',
            );
      }
    } catch (error, stackTrace) {
      AppLogger.error(
        'Failed to read the initial notification message: $error',
        error,
        stackTrace,
      );
    }
  }

  void _handleForegroundMessage(RemoteMessage message) {
    unawaited(
      _ref.read(notificationNavigationCoordinatorProvider).handleRemoteMessage(
            message,
            navigate: false,
            source: 'foreground_receive',
          ),
    );
  }

  void dispose() {
    _foregroundSubscription?.cancel();
    _openedSubscription?.cancel();
  }
}

final notificationForegroundBridgeProvider = Provider<void>((ref) {
  final bridge = NotificationForegroundBridge(ref);
  unawaited(bridge.initialize());
  ref.onDispose(bridge.dispose);
});

final localNotificationTapBridgeProvider = Provider<void>((ref) {
  final service = LocalNotificationService();

  service.setTapHandler((payload) async {
    final coordinator = ref.read(notificationNavigationCoordinatorProvider);
    final normalizedPayload = coordinator.normalizePayload(payload);
    final notification = NotificationModel.fromPayload(
      normalizedPayload,
      fallbackRecipientUserId: ref.read(currentUserIdProvider),
    );

    await coordinator.openNotification(
      notification,
      source: 'local_notification_tap',
    );
  });

  ref.onDispose(service.clearTapHandler);
});
