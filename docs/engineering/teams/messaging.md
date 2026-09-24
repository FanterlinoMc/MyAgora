# Team `messaging` - Messaging & Notifications
> Agent `eng-messaging` - report `docs/engineering/reports/messaging.md` - files: `bash tool/check_team_ownership.sh messaging` (26 files)
> Last verified against the code: 2026-09-24 at commit f429eda8 for the order-status pass (uncommitted: the shopper's per-status sentence, the café tab's tap target, and the two-writer collapse — Notification path → Show / Tap / **Two writers, one change**); 2026-09-15 at commit caa4b4ac for the chat notification read state (Chat path → Receive, Notification path → Tap, repository live list; uncommitted); at commit aac60765 for the notification-kind sections (orderCancelled added, uncommitted); at commit 781ca066 for the Cancelled filter (2026-09-17, Show, Providers, "A new notification kind"; uncommitted) — `orderCancelled` now has its own `showOrderCancelled` toggle and filter row instead of sharing `showOrderStatusUpdates`; the rest is as of 2026-09-14 at commit b77120a8. 1 of our 26 files had uncommitted changes: `lib/ui/pages/chat_sections.dart` (`messagingBackIcon` no longer swaps chevrons by hand, `:930-933`; correct, because `Icons.chevron_left_rounded` declares `matchTextDirection`). The other dirty files under `lib/ui/Notification/` (`commerce_ui.dart`, `favorite_heart_button.dart`) belong to commerce and accounts. Line numbers below are the working tree.

> **Ownership changes 2026-09-14** (lead's OWNERS review; the file count above predates them, run the checker for today's):
> - **Lost to platform:** `lib/ui/Notification/global_event_overlay.dart`. It is app-wide save feedback, not notifications. Rows about it below are kept as reference.
> - **Gained:** `test/models/notification_model_test.dart`.
> - **Deferred until the code is moved:** the four chat providers in `lib/helpers/streams_providers.dart` (platform's file).

> **Fix pass 2026-09-14** (details in `reports/messaging.md`; the body below predates it, and line numbers may have shifted):
> - Changed: `orderStatusUpdate` notifications store and resolve to `/UserOrders` with a neutral body; read marking is `_markReadIfNeeded` on every thread update and invalidates `messageList`; banner and inbox text come from `notificationTitleOf` / `notificationBodyOf` in `chat_sections.dart`; `OpenConversationRegistry` suppresses banners for the open chat; the notification target carries `senderName`; `messagesProvider` watches `currentUserIdProvider`; `sendNewOrderNotification` returns `Future<bool>`; the send arrow is no longer flipped by hand.
> - Known issues 2, 3, 5, 6, 7 and 13 closed (13's sample data remains); 4 closed on the app side.

## Mission
Shopper-to-store chat (the conversation list and a conversation), and the notification system: the in-app inbox, how a notification row is created, delivered (Supabase realtime plus OS/browser local notifications; FCM is wired but inert) and where tapping it goes. No spec screen covers any of this; the three screens extend the system (see their DIRECTION CONTRACT headers).

## Entry points
| Route | File | Phone (<900) | Desktop (>=900) |
|---|---|---|---|
| `/ChatList` (router.dart:778-788, extra passed as `senderInfo`) | `ui/pages/chat_list.dart:56` `ChatList` | `_buildMobile` :198, 424 frame, `ConversationListView` :287 | `ConversationRail` :364 (340 wide) + `MessagingNotice` "pick a conversation" :181 |
| `/chatPage` (router.dart:699-714, extra = `ChatPageArgs` map) | `ui/pages/chat_screen.dart:87` `ChatPage` | `_ConversationPane` isWide=false :221 | `ConversationRail` + pane :187-205; rail switches with `pushReplacementNamed` :243-248 |
| `/NotificationsPage` (router.dart:1083-1092) | `ui/pages/notifications_page.dart:106` | header + list, filters in a bottom sheet :293-306 | `_FilterRail` :780 + list centred at max 720 :136-160 |
| `/NotificationTest` (router.dart:1094-1103; public path router.dart:233) | `ui/pages/notification_test_page.dart:9` | one layout, raw `Colors.*`, no tokens | same |

Who opens them (other teams): `/ChatList` from you_sections.dart:95, user_profile.dart:353, account_desktop_rail.dart:114, profile_textrow.dart:326-328 (pushes `ChatList` *with* a room, which auto-opens the chat, chat_list.dart:91-112). `/chatPage` from store_action_pills.dart:132 (`openStoreChat`, also used by store_profile_desktop_card.dart:50), orders_sections.dart:964 (2f), account_desktop_orders.dart:1138 (4f), and from notification taps. `/NotificationsPage` from shopping_feed.dart:116 (phone feed bell), feed_desktop_page.dart:144, user_profile.dart:56, profile_page.dart:140. Nothing links to `/NotificationTest`; it is reachable by URL.

## Chat path
**Open** (shopper side only; a store owner never starts a chat, they answer from `/ChatList`)
1. Caller checks sign-in, then `ref.read(sendMessageNotifer)` (commerce's change_notifiiers.dart:19, an alias of our `messagesProvider`, messages_pro.dart:230).
2. `MessagesPro.saveRoom(roomId: store.id, ...)` messages_pro.dart:155. **`roomId` is the store id here** (:166), not a conversation id.
3. `MessageRepository.getOrCreateStoreConversation` message_repository.dart:41: select an existing `conversations` row by `user_id`+`store_id` (:50, `_findExistingStoreConversation` :541) -> else RPC `marketplace_get_or_create_chat(p_user_id, p_store_id, p_idempotency_key)` (:58-65) -> on any error, re-select (:74); on **42P10** direct insert `_createStoreConversationFallback` :581-626 (participants = shopper + owner when `stores.owner_id` is a UUID, :597-600).
4. The RPC's insert raises 42P10 whenever it runs: `ON CONFLICT (user_id, store_id)` (20260319_favorites_and_chat_hardening.sql:118) cannot infer the partial index `idx_conversations_user_store_unique ... WHERE user_id IS NOT NULL AND store_id IS NOT NULL` (:14-16). So a new conversation is always created by the Dart fallback.
5. `saveRoom` writes six `WriteCache` keys (:190-195, nothing reads them in our lane) and returns `roomId` = conversation id; caller pushes `chatPage` with `ChatPageArgs(...).toMap()`.

**Send**
1. `_Composer` chat_screen.dart:596 -> `_handleSendMessage` :264; idempotency key `roomId:hash:micros` (:276-277), so a key is per tap, not per text.
2. `MessagesPro.sendMessage` messages_pro.dart:22 -> `sendMessageSafe` message_repository.dart:207 -> RPC `marketplace_send_message(p_conversation_id, p_sender_id, p_content, p_media_url, p_media_type, p_idempotency_key)` (:226-236).
3. The RPC's insert has `ON CONFLICT (conversation_id, sender_id, idempotency_key)` (20260318_marketplace_reliability.sql:667) against the partial index `idx_messages_idempotency_unique ... WHERE idempotency_key IS NOT NULL` (:149-151) -> 42P10 on every call -> `_sendMessageFallback` :651-709: look up by idempotency key, direct `messages` insert (:669-680), direct `conversations` update of `last_message`/`last_message_at` (:682-691). In practice every message is written by this fallback.
4. Transient errors (08006, 57014, socket/network/timeout, :526-539) -> retry queue `send_message` (:261-285, handler :24-39). The queued payload drops `media_url`/`media_type` (:266-271).
5. Success -> `_notifyConversationRecipient` messages_pro.dart:63 -> `getConversationNotificationTarget` message_repository.dart:450 (customer sends -> store owner; owner sends -> `conversations.user_id`; else first other participant) -> `sendNewMessageNotification` (see Notification path). Failure leaves the text in the field and shows `chatMessageNotSent` (chat_screen.dart:294-304).

**Receive**
- Thread: `chatMessagesStreamProvider(roomId)` streams_providers.dart:535 (platform file) -> `onConversationMessagesChange` message_repository.dart:324 (`.stream()` on `messages` filtered by `conversation_id`). Sorted newest first with id tie-break chat_screen.dart:517-528; auto-scroll only when the newest id changes :530-537; `ListView(reverse: true)` :539.
- Read state: `_markReadIfNeeded` in chat_screen.dart -> `markConversationAsRead` in message_repository.dart (reads 200 messages, one UPDATE per unread message). Runs whenever the thread holds an untried unread message from the other party, then invalidates `messageList`.
- Notification read state (since 2026-09-15): `NotificationCenterController.markConversationRead(conversationId)` flips the chat's unread `newMessage` rows in the controller's state (the source of every badge and list provider; nothing is invalidated), then sends one UPDATE, `NotificationRepository.markConversationNotificationsAsRead` (`user_id`, `type ilike 'newMessage'`, `data->>conversation_id`, `is_read = false`). It makes no request unless local state holds such a row, which is what keeps a chat opened from its notification from marking twice. Called from `ChatPage.didChangeDependencies` (microtask, when the page claims its room), after a successful mark in `_markReadIfNeeded`, and from `_applyNotifications` for rows whose chat is open (`OpenConversationRegistry`) while the app is resumed. Keep the local match (`_isUnreadMessageOf`) and the server filter identical.
- List: `messageList` streams_providers.dart:443-520 (platform file) -> `onUserConversationsChange` message_repository.dart:170 (`.stream()` on all visible `conversations`, filtered client-side :177) -> `asyncMap` per conversation: `getStoreById`, `getUserById`, `getConversationUnreadCount` (200-message read) (:464-473). English placeholders `'Store unavailable'`, `'Customer'`, `'Started a conversation'` (:476-489) are mapped back at render by `conversationNameLabel`/`conversationPreviewLabel` chat_sections.dart:136-161. `conversationEntriesProvider` chat_sections.dart:370 types and sorts it; `unreadMessagesCountProvider` streams_providers.dart:522 sums it.

## Notification path
**Create.** Every kind goes through `NotificationRepository.createNotification` notification_repository.dart:16 -> RPC `marketplace_create_notification(p_notification_id, p_user_id, p_title, p_body, p_type, p_data)` (:44-54). Non-UUID ids become UUID v5 (:496-505), so re-sends upsert (`ON CONFLICT (id) DO UPDATE`, 20260321_add_notification_rpc.sql:202-208). If the RPC errors with 42883/PGRST202 or its name, a direct insert is tried **only when the recipient is the caller** (:62-72, gates :484-494); everything else rethrows.

| Kind | Sender (team, file) | Recipient | Stored route | Lands today? |
|---|---|---|---|---|
| `newOrder` | commerce, checkout.dart:425 `_notifyStore` (swallows :435-437) -> notification_repository.dart:299 | store owner (`stores.owner_id`) | `/OrderDetail`, extra orderId (:327-330) | **No.** RPC `v_order.user_id <> auth.uid()` compares TEXT with UUID (rpc.sql:118) -> 42883 -> rethrown -> swallowed |
| `orderStatusUpdate` | commerce, order_fulfilment.dart:281 via `NotificationActions` (swallows :292-296) -> notification_repository.dart:383 | shopper | `/OrderDetail` (:396) - the store's page | **No.** `v_order.user_id <> p_user_id`, TEXT vs UUID (rpc.sql:157) |
| `newMessage` | messaging, messages_pro.dart:85 after each successful send | the other party | `/chatPage` with conversationId/roomId (:364-371) | Yes: that branch compares UUID columns only (rpc.sql:34-96; `messages.sender_id`, `conversations.user_id` are UUID, init_schema.sql:335, reliability.sql:36) |
| `orderCancelled` (since 2026-09-15) | commerce, `OrderCancelAction._cancel` (orders_sections.dart, once the lead applies the diff) -> `sendOrderCancelledByShopperNotification`; **and backend's status trigger, to the customer** | store owner (`stores.owner_id`); the trigger's copy goes to `orders.user_id` | `/OrderDetail`, extra orderId; id `<orderId>_cancelled_by_shopper` | **Only once backend's `20260916_notify_store_on_shopper_cancel.sql` is applied.** Without it the function's `ELSE` raises 42501 `cross_user_notification_forbidden`; the method logs it and returns false |
| `test` | messaging, test_notification_button.dart:43 | self | `/NotificationsPage` | Yes (self) |
| `dailySummary`, `general` | nobody in `lib/` | - | - | `general` is only `parseType`'s fallback (notification_model.dart:431-433) |

Titles and bodies are composed in **English** at write time (notification_repository.dart:322-324, :358-361, :392-393), and **no reader prints them unless `data` cannot say what happened**: both the inbox and the OS/browser banner go through `notificationTitleOf` / `notificationBodyOf` (chat_sections.dart). `sendNewMessageNotification` is never given `senderName` (messages_pro.dart:85-91), so the title is always "New message".

`sendOrderStatusUpdateNotification` also takes four optional handles — `storeId`, `storeName`, `orderType`, `tableId` — written into `data` when given (`store_id`, `store_name`, `order_type`, `table_id`). Commerce's caller passes none of them yet, so today's rows carry only `order_id`, `order_number`, `status`; backend's `20260924_notify_customer_on_order_status.sql` trigger is asked for the same four keys.

**A status row's text** (`orderStatusShopperSentence`, chat_sections.dart): the title is the sentence a shopper reads — placed / confirmed / being prepared / ready / on the way / delivered / complete / cancelled — and the body is `<store name> · Order <reference>`, either half omitted when `data` lacks it. `order_type = 'in_store'` (or a `table_id`) makes it a café tab, where `completed` is "Your tab is closed" rather than the marketplace's "Delivered" (`orderStatusLabel` maps both `delivered` and `completed` to `l10n.delivered`, which is wrong for something eaten at a table). An unrecognised status token falls back to `notificationOrderStatusBody(orderStatusLabel(...))`, and a row with no `status` in `data` to the stored sentence. Nothing in the copy says where the order is or when it arrives (M-16).

**Which side is the reader on** (`notificationIsOrderCustomerCopy`, chat_sections.dart). `orderStatusUpdate` is always the customer's (the RPC enforces `orders.user_id = p_user_id`). `orderCancelled` has two writers and two recipients: the shopper's cancel action writes to the **store owner** (route `/OrderDetail`, no `changed_by`) and backend's trigger writes to the **customer**, recording the actor in `data.changed_by`. So an actor on the row proves the customer's copy; with none (a cron run or a hand fix) the stored route decides — `/UserOrders` is the shopper's, `/OrderDetail` the store's — and a café tab's handles only reach a guest. The customer's copy reads "Your order was cancelled." with "The store cancelled this order." / "You cancelled this order." beneath it when an actor is recorded, and a reference-only body when none is; it routes to `/UserOrders` or the tab, never the store's `OrderDetail`. The store's copy is untouched.

**Two writers, one change** (2026-09-24). The store's screen writes an `orderstatusupdate` row itself, and backend's trigger writes one for every status change including the café till's. The ids differ, so `NotificationCenterController` collapses them: `_statusChangeKey` = `orderstatus:<order_id>:<status>` — and a **customer copy of `orderCancelled` keys as `…:cancelled`**, because a store cancelling an order writes both a status row and a cancellation row to the same shopper — `_collapseStatusDuplicates` keeps the newest row, reads when either row was read, merges `data` (kept row wins) and records what it swallowed in `data.duplicate_notification_ids` (`NotificationModel.duplicateIds`). `markAsRead` and `deleteNotification` cover those ids too (`_markCollapsedRowRead`, `_deleteCollapsedRow`, both best-effort), or the twin would come back on the next refresh. One banner per change: `_announcedStatusChanges` is keyed by the change, not by id, because the surviving row's id changes between emissions — the id guard inside `LocalNotificationService` cannot see that.

**Deliver.**
- Realtime (the live path): `notificationCenterProvider` notification_provider.dart:530 is created eagerly in main.dart:197, keyed on `currentUserIdProvider`. `NotificationCenterController._start` :163 does a full fetch (`getUserNotificationModels` repository :119), then subscribes to `watchUserNotifications` repository :134 (`.stream()` on `notifications` by `user_id`). It also refreshes on app resume (:515-520).
- Local notification: `_applyNotifications` :434-463 skips the first sync (:453-456); after that, every new unread id -> `LocalNotificationService().showModelNotification` local_notification_service.dart:205 -> native plugin `show` (:119-144, channels by type :369-393), or on web a browser `Notification` (:243-275). The text is the reader's language, composed by `_showLocalNotification` through `notificationTitleOf` / `notificationBodyOf` and passed to `showModelNotification(title:, body:)`; the stored English is only its fallback. A chat's banner is suppressed while that conversation is open and resumed (`OpenConversationRegistry`); a status change is suppressed only when the same change already reached this device (`_announcedStatusChanges`). **Web asks for permission on arrival**, outside a user gesture, so a browser may ignore or deny it (known issue 11) — the inbox and the badge are the reliable path there.
- FCM: **not live.** Receive plumbing only: `onBackgroundMessage` main.dart:82 with handler :41-73, `NotificationForegroundBridge` notification_provider.dart:1409-1472 (`onMessage`, `onMessageOpenedApp`, `getInitialMessage`), started main.dart:198; Android service in AndroidManifest.xml:96-103. No `getToken()` call, no token column or table, no `supabase/functions/`, no `web/firebase-messaging-sw.js`, and the only FCM permission request (`helpers/notification_permissions.dart`) has no importers. Nothing can push. The manifest's default channel `high_importance_channel` (AndroidManifest.xml:107) is not a channel the app creates.
- `supabase_realtime_service.dart:66-76` (backend) also emits `MessageReceivedEvent`/`NotificationReceivedEvent`; neither has a consumer.

**Show.** `/NotificationsPage`: `filteredNotificationsProvider` notification_provider.dart:708 (`NotificationFilters` :26-63, in memory, reset every launch; six independent toggles — new orders, new messages, order status updates, **cancelled** (2026-09-17, its own `showOrderCancelled`, no longer shared with order status updates), general, read — every row shown unconditionally, not gated by role or by whether one exists; the only filter ever removed outright is `dailySummary`, which has no sender anywhere in `lib/`), grouped by local day (notifications_page.dart:401-425). `notificationTitleOf`/`notificationBodyOf` (chat_sections.dart) re-compose the sentence in the reader's language from `data` (`order_number`, `store_name`, `customer_name`, `total_amount`, `status` via commerce's `orderStatusLabel`), and rows arrive already collapsed by change and sorted newest first from the controller. Swipe deletes (:496-501). Badges: `notificationUnreadCountProvider` :584 (shopping_feed.dart:85, feed_desktop_page.dart:116, our page :209); `unreadNotificationsCountProvider` :589 (tab.dart:707 web shell, user_profile.dart:60, profile_page.dart:145).

**Tap.** Row -> `NotificationActions.openNotification` :1343 -> `NotificationNavigationCoordinator._routeNotification` :774: recipient check (:783-790), single flight (:792), 900 ms same-route dedupe (:808-816), waits up to 12 s for navigator + onboarding (:1120-1132), marks the tapped row read by id (`markAsRead`, optimistic in the controller), `clowdGoNamed` (:1146-1154). A tapped chat notification is therefore already read when `ChatPage` opens, and the page's `markConversationRead` sends nothing for it (Chat path → Receive).
- Target `_resolveTarget`: newMessage + conversationId -> `chatPage` with `returnRouteName: 'NotificationsPage'` (also from an OS tap); **orderStatusUpdate -> the shopper's `UserOrders`**, checked before the stored route, **except a café tab** (`_cafeTabTarget`: `order_type = 'in_store'` or a `table_id`, plus order, store and table ids) which opens `cloudehub_order` with `orderId` / `storeId` / `tableId` / `qr` as query parameters — no router change was needed, the route already reads all four. **orderCancelled -> `UserOrders` or the tab when it is the customer's copy** (`notificationIsOrderCustomerCopy`), checked before the stored route; the store's copy still opens `OrderDetail`. newOrder (and any row storing `/OrderDetail`) with an order id -> `OrderDetail`, the store's page. `_fallbackTarget` splits `orderCancelled` the same way.
- `_fallbackTarget` :1088-1118 does split by role (store -> `OrderPage`, shopper -> `UserOrders`) but is only used when there is no order id or navigation fails.
- OS/browser taps: `localNotificationTapBridgeProvider` :1480-1498 (main.dart:199) -> `normalizePayload` :885 -> same coordinator. Taps arriving before the handler is set are queued (local_notification_service.dart:307-313).

## Map of the code
**Chat UI**
- `ui/pages/chat_list.dart` - `ChatList`, `ConversationListView`, `ConversationRail`. Live.
- `ui/pages/chat_screen.dart` - `ChatPage`, pane, header (favourite heart via accounts' `unifiedFavoritesProvider`), thread, composer; re-exports `ChatPageArgs` (:75). Live.
- `ui/pages/chat_sections.dart` - `ChatPageArgs`, placeholder mappers, time formatters (`messagingClock`, `messagingRelativeStamp`, `messagingAgoStamp`, `messagingDayLabel`), `messageTextDirection`, `ConversationEntry`, `conversationEntriesProvider`, `ConversationRow`, `ConversationAvatar`, `UnreadBadge`, `ChatBubble`, `MessagingNotice`, `MessagingIconButton`, `messagingBackIcon`. Live (also used by notifications_page).

**Chat data**
- `providers/messages_pro.dart` - `MessagesPro` + `messagesProvider`. Live: `sendMessage`, `saveRoom`, `_notifyConversationRecipient`, `name`. Dead: `updateMessageDetails`, `createChatRoom`, `updateRoom`, `determineMessageSender`, `generateNewRoomId`, `getChatMessages`, `getUserChatRooms`.
- `services/.../message_repository.dart` - Live: `getOrCreateStoreConversation`, `onUserConversationsChange`, `sendMessageSafe`, `getConversationMessages`, `onConversationMessagesChange`, `markMessageAsRead`, `getConversationUnreadCount`, `markConversationAsRead`, `getConversationNotificationTarget`. Dead: see Dead code.
- `Models/messages_model.dart` - Firestore `ChatRoomModel`/`MessagesModel`/`UpdateMessagesModel`. Dead.

**Notifications UI**
- `ui/pages/notifications_page.dart` - the inbox, filters rail/sheet, `_NotificationRow`, `_TypeGlyph` (its `icon` overrides the type's glyph, used for a café tab). The sentence itself is `chat_sections.dart`'s. Live.
- `ui/pages/notification_test_page.dart` + `ui/Notification/test_notification_button.dart` - developer page. Live by URL only.
- `ui/Notification/global_event_overlay.dart` - wraps the app (main.dart:545); turns event-bus `AppNotificationEvent` (success/error strings from product_provider.dart:77-159 and store_porvider.dart:326-330) into snackbars. Live, but not a notification: it is app-wide feedback.
- `ui/Notification/` others (8 files) - dead, see Dead code.

**Notifications data**
- `providers/notification_provider.dart` (1,498 lines). Live:
  - `NotificationFilters` + notifier + provider :22-82
  - `NotificationCenterState`/`Controller` :84-528 (except `insertPayload` :287-303)
  - providers :530-606
  - route resolution + `NotificationNavigationCoordinator` :692-1307
  - `NotificationActions` :1309-1407 (except `insertPayload` :1327-1341)
  - `NotificationForegroundBridge` :1409-1478 (runs, but FCM is inert)
  - tap bridge :1480-1498

  Dead:
  - `NotificationSettingsNotifier`, `notificationSettingsProvider`, `notificationPreferencesProvider`, `NotificationPreferencesAdapter` :608-686 (read only by the dead settings screen)
  - `currentUserProvider` :688-690 (no readers)
- `services/.../notification_repository.dart` - Live: `createNotification`, `getUserNotifications(+Models)`, `watchUserNotifications`, `getUnreadNotifications` (via `markAllAsRead`), `markAsRead`, `markAllAsRead`, `markConversationNotificationsAsRead` (2026-09-15, one filtered UPDATE), `deleteNotification`, `testNotification`, the three `send*`, and `sendOrderCancelledByShopperNotification` (2026-09-15; called once commerce's diff lands). Dead: `getUnreadCount`, `getNotificationsByType`, `deleteOldNotifications`.
- `Models/notification_model.dart` - `NotificationType`, `NotificationModel` (key-alias getters, `toDatabaseMap`, `fromMap`/`fromPayload`, `parseType`, default routes :507-519). `NotificationSettings` :553-636 is dead. Tested by `test/models/notification_model_test.dart` (outside the checker's scope; it imports `cloud_firestore`).
- `Data/local_notification_service.dart` - singleton; live except `triggerNewOrderNotification` :219-241 (no callers). `showBackgroundRemoteMessageNotification` is called only by the inert FCM handler.
- `Data/notification_service.dart` (7-line stub), `Data/notification_triggers.dart`, `helpers/notification_permissions.dart`, `Models/fcm.dart` - dead.

## Providers
| Name | Type | Source | Watched / read by |
|---|---|---|---|
| `messagesProvider` | `Provider<MessagesPro>` | messages_pro.dart:230 | chat_screen.dart:163; alias `sendMessageNotifer` change_notifiiers.dart:19 -> store_action_pills.dart:119, orders_sections.dart:951, account_desktop_orders.dart:1125, profile_textrow.dart:29, product_text_view.dart:26 (dead file) |
| `messageList` | `StreamProvider.autoDispose<List<Map>>` | streams_providers.dart:443 (platform) | chat_sections.dart:372; invalidated chat_list.dart:322,336 |
| `unreadMessagesCountProvider` | `Provider.autoDispose<AsyncValue<int>>` | streams_providers.dart:522 (platform) | chat_list.dart:245,380; user_profile.dart:341; you_data.dart:69 |
| `chatMessagesStreamProvider` | `StreamProvider.autoDispose.family<.., String>` | streams_providers.dart:535 (platform) | chat_screen.dart:490,505 |
| `conversationEntriesProvider` | `Provider.autoDispose<AsyncValue<List<ConversationEntry>>>` | chat_sections.dart:370 | chat_list.dart:306 |
| `notificationCenterProvider` | `StateNotifierProvider<NotificationCenterController, ..>` | notification_provider.dart:530 | main.dart:197; notifications_page.dart:322; internal |
| `userNotificationsProvider` | `Provider.autoDispose<AsyncValue<List<NotificationModel>>>` | notification_provider.dart:537 | `filteredNotificationsProvider` only. Same name in dead features_provider.dart:104 |
| `filteredNotificationsProvider` | `Provider.autoDispose` | :556 | notifications_page.dart:317 |
| `notificationFiltersProvider` | `StateNotifierProvider` | :79 | notifications_page.dart:891,920-922 |
| `notificationUnreadCountProvider` | `Provider<int>` | :584 | notifications_page.dart:209; shopping_feed.dart:85; feed_desktop_page.dart:116 |
| `unreadNotificationsCountProvider` | `Provider.autoDispose<AsyncValue<int>>` | :589 | tab.dart:707; user_profile.dart:60; profile_page.dart:145 |
| `notificationNavigationCoordinatorProvider` | `Provider` | :1304 | actions, bridges |
| `notificationActionsProvider` | `Provider<NotificationActions>` | :1405 | notifications_page.dart; notification_test_page.dart; test_notification_button.dart:42; order_fulfilment.dart:281 (commerce) |
| `notificationForegroundBridgeProvider` / `localNotificationTapBridgeProvider` | `Provider<void>` | :1474 / :1480 | main.dart:198 / :199 |
| `messageRepositoryProvider` / `notificationRepositoryProvider` | `Provider` | repository_providers.dart:56 / :52 (shared) | above; checkout.dart:425 uses the repository directly |

## Data
| Object | Touched by |
|---|---|
| `conversations` (id, participant_ids UUID[], last_message, last_message_at; +user_id UUID, store_id UUID, is_active, updated_at from reliability.sql:35-39) | select message_repository.dart:111,145,455,546; stream :171; insert :602; update :437,682; RLS `auth.uid() = ANY(participant_ids)` FOR ALL (init_schema.sql:573-575) |
| `messages` (sender_id UUID, content, is_read; +media_url, media_type, idempotency_key, updated_at, read_at, edited_at, reliability.sql:41-47) | select :302,717; stream :327; insert :669; update :341,414; delete :404; RLS via conversation participants (init_schema.sql:576-580) |
| `notifications` (user_id UUID, title, body, type, is_read, data JSONB) | select notification_repository.dart:83,104,240,262; stream :139; update :161,186; delete :205,272; count :221; direct insert fallback :67; RLS own rows FOR ALL (init_schema.sql:583-584) |
| `stores` (owner_id TEXT), `users` | read for chat targets message_repository.dart:473,586; `messageList` reads both per conversation (streams_providers.dart:465-467) |
| RPC `marketplace_get_or_create_chat(UUID,UUID,TEXT)` | message_repository.dart:58; 42P10 in practice |
| RPC `marketplace_send_message(UUID,UUID,TEXT,TEXT,TEXT,TEXT)` | message_repository.dart:226; 42P10 in practice |
| RPC `marketplace_create_notification(UUID,UUID,TEXT,TEXT,TEXT,JSONB)` | notification_repository.dart:44; 42883 on the two order kinds |
| Realtime | `conversations`, `messages`, `notifications` are added to `supabase_realtime` by 20260317_enable_full_realtime.sql:58-60 (errors swallowed there; not verified live) |
| Local | `WriteCache` keys `roomId/senderId/userId/name/photoUrl/storeId` (messages_pro.dart:190-195) |

## Contracts
### We depend on
- **backend**: the three RPCs and tables above, RLS, realtime publication; `SupabaseDBService`, `MarketplaceOperationResult`, `MarketplaceRetryQueueService`, `RealtimeMerge`; `StoreRepository.getStoreById` (notification_repository.dart:308).
- **platform**: `streams_providers.dart` (`messageList`, `unreadMessagesCountProvider`, `chatMessagesStreamProvider`, `supabaseProvider`), `media_url_resolver`, `localization_helper` (`ref.l`, `localizedStyle`), `app_logger`, `clowdGoNamed`/`appNavigatorKey` (router), event bus.
- **accounts**: `currentUserIdProvider`, `authStateStraem`, `onboardingStateProvider` (coordinator :1048, :1100), `unifiedFavoritesProvider`/`favoriteStoreIdsProvider`/`FavoriteHeartButton` (chat header and row), `UserRepository.getUserById` (via `messageList`).
- **commerce**: `orderStatusLabel`, `orderLocaleInt`, `orderPriceNumerals` (notifications_page.dart:96-97); `sendMessageNotifer` alias lives in their change_notifiiers.dart:19.
- **lead (shared)**: l10n keys, `AgoraTokens`, routes, repository providers, main.dart start-up calls.

### Others depend on us   (changing these needs a note in the report)
- `ChatPageArgs` map keys `name, roomId, storeId, photoUrl, userId, showFavoriteAction, returnRouteName` (chat_sections.dart:119-129) and the route names `chatPage`/`ChatList`: storefront (store_action_pills, product_text_view), commerce (orders_sections, account_desktop_orders), accounts (profile_textrow), router.dart:703, coordinator :1039-1050.
- `MessagesPro.saveRoom(senderId, roomId=storeId, photoUrl, userName, storeName)` -> map with `roomId`, `userId`: the same five callers.
- `NotificationRepository.sendOrderCancelledByShopperNotification({storeId, orderId, orderNumber})` (commerce `OrderCancelAction._cancel`): returns false for a store with no uuid owner and for a 42501 refusal (logged), true once written, and rethrows anything else. Data keys `order_id`, `order_number`, `store_id`, `status`.
- `NotificationRepository.sendNewOrderNotification` (commerce checkout.dart:425) and `NotificationActions.sendOrderStatusUpdateNotification` (commerce order_fulfilment.dart:281): signatures and "throws on failure" (both callers swallow).
- `notificationUnreadCountProvider` / `unreadNotificationsCountProvider` names and types (feed, accounts, shell tab.dart).
- `notificationCenterProvider`, `notificationForegroundBridgeProvider`, `localNotificationTapBridgeProvider`, `LocalNotificationService().initialize()` and `firebaseMessagingBackgroundHandler` contract, all called from main.dart.
- `GlobalEventOverlay` (main.dart:545) and the `AppNotificationEvent` it listens for (merchant/platform emitters).

## Rules and traps
- **Two IDs called `roomId`.** Callers pass the *store id* as `saveRoom(roomId:)` (messages_pro.dart:166); everywhere after that `roomId` is the conversation id (chat_sections.dart:74). Never push `chatPage` with the value you gave `saveRoom`.
- **Chat writes go through fallbacks.** Both RPC inserts raise 42P10 (partial unique indexes vs bare `ON CONFLICT`, reliability.sql:145-151, :667; 20260319...sql:118). Keep `_createStoreConversationFallback` and `_sendMessageFallback` until backend fixes the SQL. The fallback does not write `marketplace_idempotency_keys`; dedupe is the `idempotency_key` lookup (message_repository.dart:660-667).
- **Notification RPC fallback is own-user only** (notification_repository.dart:62-63). A 42883 on a cross-user send is rethrown; callers must catch.
- **Stored notification text is English.** Render through `notificationTitleOf`/`notificationBodyOf` (chat_sections.dart), never `notification.title` directly. Anything new that displays a notification needs the same — the OS/browser banner already does.
- **`messagesProvider` freezes the user id** at first read (`SupabaseClientManager().userId`, messages_pro.dart:233; provider is not autoDispose and watches no auth provider). After sign-out and sign-in as another account in one session, sends carry the old `p_sender_id`.
- **Icons that declare `matchTextDirection` mirror themselves.** `chevron_left_rounded` and `send_rounded` both do (flutter icons.dart:5496-5499, :22579-22583), and `Icon` applies a -1 scaleX for them under RTL (flutter widgets/icon.dart:334-342). Never flip by hand: chat_screen.dart:697-707 still does, and its comment (:691-696) says the opposite of the framework source.
- **Bubble side follows the sender, text direction follows the message**: `AlignmentDirectional` + `BorderRadiusDirectional` (chat_sections.dart:713-730), `messageTextDirection` per bubble (:277-293, :698-699). The composer must not pin `TextDirection` (chat_screen.dart:590-595).
- **Clock and dates are Western digits and LTR** (chat_sections.dart:176-188, `UnreadBadge` :659); the notifications day label forces LTR on numeric dates (notifications_page.dart:464).
- **Placeholders are matched by exact English string** (chat_sections.dart:136-142 vs streams_providers.dart:476-489). Change one, change both.
- **Watch providers in `build`, choose the composition inside `LayoutBuilder`** (chat_list.dart:146-149; notifications_page.dart:113-118).
- **Name clash:** `userNotificationsProvider` exists in notification_provider.dart:537 and dead features_provider.dart:104. Import by path.
- **Basename clash risk**: two test buttons, `test_notification_button.dart` (live) and `notification_test_button.dart` (dead).
- `_translate` returns `''`, so every `?? 'English fallback'` in notification_test_page.dart and test_notification_button.dart is unreachable; a missing key renders blank.
- Ledger (README rule 7): the `orderStatusUpdate` glyph is `local_shipping_outlined`, **except a café tab, which gets `local_cafe_outlined`** (`_TypeGlyph.icon`) — nothing is being driven anywhere. Keep status copy free of tracking claims.

## Dead code
Files nothing imports (resolved by path):
- `lib/Data/notification_triggers.dart` - would open unfiltered streams of all `orders`, `messages`, `notifications` (:34, :53-55, :74-76).
- `lib/Data/notification_service.dart` - 7-line stub; only importer is the dead `notification_test_button.dart`.
- `lib/helpers/notification_permissions.dart` - FCM/permission_handler prompts; `_getAndroidVersion` hard-codes 33 (:94).
- `lib/Models/fcm.dart`, `lib/Models/messages_model.dart` - Firestore-era models.
- `lib/ui/Notification/local_notification_badge.dart`, `notification_badge.dart`, `notification_list_widget.dart`, `notification_overlay.dart`, `notification_settings_screen.dart` (the removed settings page, still on disk), `notification_snackbar.dart`, `notification_test_button.dart`, `notification_tile.dart` (imported only by the dead list widget).
- Rechecked 2026-09-15 (imports grepped by basename across every `.dart` file): the only inbound edges are dead-to-dead (`notification_list_widget` -> `notification_tile`, `notification_test_button` -> `Data/notification_service`). All 13 files above are requested for deletion in `reports/messaging.md`. Tile, snackbar and overlay gained an `orderCancelled` case only so analyze stays clean until they go.
- `lib/ui/Notification/feed_states.dart` is already deleted in the working tree (another batch) but still has an OWNERS row.

Dead symbols in live files:
- `MessageRepository`: `getOrCreateDirectConversation`, `getUserConversations`, `sendMessage`, `getUnreadMessageCount`, `deleteMessage`, `editMessage`, `searchMessages`, `archiveConversation`, `getLastMessage`. Their only readers are dead `MessagesPro` methods or `lib/providers/features_provider.dart` (platform, no importers).
- `MessagesPro`: the seven methods listed in the map.
- `NotificationRepository`: `getUnreadCount`, `getNotificationsByType`, `deleteOldNotifications`.
- `notification_provider.dart`: :608-690, and both `insertPayload`.
- `NotificationSettings` (notification_model.dart:553-636); `displayMetadata` (:126-138, English 'Order', no readers in live files); `LocalNotificationService.triggerNewOrderNotification`.
- Outside our files: `getMessages` streams_providers.dart:791 (platform, no readers).

## Known issues
| # | Issue | Where | Status |
|---|---|---|---|
| 1 | New-order and order-status notifications never land: TEXT `orders.user_id` compared with UUID -> 42883, rethrown, swallowed by callers | 20260321_add_notification_rpc.sql:118,157; notification_repository.dart:73-74; checkout.dart:435; order_fulfilment.dart:292 | open bug, needs backend |
| 2 | Shopper's status notification opens the store's `/OrderDetail` | notification_repository.dart; `_resolveTarget` / `_cafeTabTarget`; notification_model.dart | closed 2026-09-14 (`UserOrders`) and 2026-09-24 for a café tab (`cloudehub_order`). It still lands on a LIST, not on that order: the shopper's detail is a bottom sheet on `/UserOrders`, so opening it needs a route parameter (lead + commerce) |
| 3 | Send glyph double-mirrored in Arabic (points LTR); comment contradicts framework | chat_screen.dart:691-707 | open bug (ours) |
| 4 | Unread counts go stale: reading a chat updates `messages` only, `messageList` re-emits only on `conversations`; and messages that arrive while a chat is open are never marked read (once-per-room guard) | chat_screen.dart:142-157; streams_providers.dart:454-456 | open bug |
| 5 | OS/browser notifications print the stored English text | `showModelNotification`; `_showLocalNotification` | closed: the banner is composed in the reader's language. Web permission is still asked on arrival — issue 11 |
| 6 | Every message creates a notification row and a local banner, including while the recipient is reading that thread; title never names the sender | messages_pro.dart:46-49,85-91; notification_provider.dart:458-462 | open bug |
| 7 | `messagesProvider` freezes the user id; account switch sends as the previous user (RPC rejects, fallback insert then fails RLS) | messages_pro.dart:233 | risk |
| 8 | Store owner chatting with a shopper who never ordered sees "Customer" and no photo: `getUserById` reads `users`, closed by `protect_user_contact` | streams_providers.dart:467 | open bug, needs platform (`public_profiles`) |
| 9 | Conversation list is N+1: store + user + a 200-message read per conversation, re-run on every conversations change; `markConversationAsRead` and `markAllAsRead` do one UPDATE per row | streams_providers.dart:459-473; message_repository.dart:374-380; notification_repository.dart:180-192 | perf risk |
| 10 | FCM inert: no token, no sender, no service worker; manifest channel not created | main.dart:82; AndroidManifest.xml:107 | risk / proposed feature |
| 11 | Web banners call `Notification.requestPermission()` on arrival, outside a user gesture; browsers ignore or deny it | local_notification_service.dart:254-257 | risk |
| 12 | Android asks for notification permission at every cold start, before sign-in | local_notification_service.dart:57-62; main.dart:116 | risk |
| 13 | `/NotificationTest` is public; "Test new order" passes a user id as `storeId`, so nothing is sent but success is shown; status test routes to `order123`; hard-coded 'John Doe'/'Jane Smith'/'Shipped'; copy says Firestore; raw `$e` shown | router.dart:233; notification_test_page.dart:135-146,171-172,206-207,148-149; app_localizations.dart:278-279,2516-2517 | open cleanup |
| 14 | `notificationsUnreadCount` has One/Other only, not `_countPhrase` (Arabic dual/few wrong) | app_localizations.dart:5701-5705 | open bug, needs lead |
| 15 | Retry-queued message drops its media fields | message_repository.dart:266-271 | minor |
| 17 | A café tab's status row cannot open the tab, and no status row can name its store: `data` carries only `order_id`, `order_number`, `status`. The readers handle `store_name`, `order_type`, `table_id` (and `qr`) already; nothing writes them | notification_repository.dart `sendOrderStatusUpdateNotification` (four optional params, unused by commerce); backend's `20260924_notify_customer_on_order_status.sql` | open, needs commerce + backend |
| 19 | A collapsed pair of different types (`orderStatusUpdate` + the customer's `orderCancelled`) is governed by the surviving row's type: which filter row hides it, and which glyph it draws, depend on which writer was newer | `_statusChangeKey`; `filteredNotificationsProvider` | minor (filters default true and reset every launch) |
| 18 | A shopper who cancels their own order will get a banner for their own tap once the trigger is applied. The row cannot say who acted, so there is nothing honest to suppress | trigger + `_applyNotifications` | accepted |
| 16 | A chat notification stayed unread after its chat was read (only a tap on the row marked it) | `NotificationCenterController.markConversationRead`; `ChatPage.didChangeDependencies` | closed 2026-09-15 (app side; rows keyed only by `route_params`/`room_id` still unmatched) |

## Where to start for common changes
- **Chat look**: `chat_sections.dart` (row, bubble, notice); page layout in `chat_list.dart` / `chat_screen.dart`.
- **Opening a chat from a new place**: copy `openStoreChat` (store_action_pills.dart:105) - `saveRoom` then `pushNamed('chatPage', extra: ChatPageArgs(...).toMap())`.
- **Send behaviour / idempotency**: `MessagesPro.sendMessage` messages_pro.dart:22 -> `sendMessageSafe` message_repository.dart:207 (keep the 42P10 fallback).
- **Unread logic**: `markConversationAsRead` message_repository.dart:363, `_markConversationRead` chat_screen.dart:142, `messageList` streams_providers.dart:443 (platform).
- **A new notification kind** (the `orderCancelled` checklist, 2026-09-15): `NotificationType` + `parseType` (lowercased, letters only) + `_defaultRouteNameForType` + the `relatedEntityId` fallbacks in the `orderId` getter and `fromMap` (notification_model.dart); a `send*` in notification_repository.dart; an RPC arm (backend); `notificationTitleOf`/`notificationBodyOf` (chat_sections.dart); `filteredNotificationsProvider` and `_fallbackTarget` (notification_provider.dart; `_resolveTarget` already honours a stored `/OrderDetail` plus order id) — since 2026-09-17 also `NotificationFilters.showOrderCancelled`/`toggleOrderCancelled` and the `_NotificationFilter`/`_FilterRow` case in notifications_page.dart, if the kind needs its own filter row rather than sharing an existing one; `_iconFor` (notifications_page.dart); `_channelForType` (local_notification_service.dart). Grep `NotificationType\.` for exhaustive switches: the dead tile, snackbar and overlay widgets have them too and fail analyze until deleted.
- **Where a tap goes**: `_resolveTarget` notification_provider.dart:1027, and the stored `routeName` in notification_repository.dart.
- **Banner text/language**: composed in `NotificationCenterController._showLocalNotification`, printed by `showModelNotification` (local_notification_service.dart). The words themselves are `notificationTitleOf` / `notificationBodyOf` / `orderStatusShopperSentence` in chat_sections.dart — one place for the inbox and the banner both.
- **A status word the app starts writing**: add its case to `orderStatusShopperSentence` (chat_sections.dart) *and* to commerce's `orderStatusLabel`; without the first it falls back to "Your order is now <label>".
- **Push (FCM)**: needs a token store (backend), a sender (edge function), a web service worker, then `NotificationForegroundBridge` already handles receipt.
