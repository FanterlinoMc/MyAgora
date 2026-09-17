# Team `messaging` - reports

Append-only. Newest entry at the bottom.

## 2026-09-14 - Team formed: state of the lane
- **Built:** none - baseline
- **Fixed:** none - baseline
- **Planned:** the lane's backlog, from CLAUDE.md open items, the backend and commerce findings and this baseline read. Map: `docs/engineering/teams/messaging.md`. Nothing below is written yet.
  1. `bug` - The shopper's order-status notification opens the store-side `/OrderDetail`. The target is set in three places: the stored route (notification_repository.dart:396), `_resolveTarget`, which sends both order kinds to `OrderDetail` (notification_provider.dart:1054-1064), and the model default (notification_model.dart:511). Route `orderStatusUpdate` to `UserOrders`, as `_fallbackTarget` already does by role (:1098-1109). Also stop the body printing the raw status token (:393). Commerce asked for this.
  2. `bug` - The send glyph is double-mirrored in Arabic. `Icons.send_rounded` declares `matchTextDirection` (flutter icons.dart:22579-22583), and chat_screen.dart:697-707 also flips it by hand. Its comment at :691-696 claims the icon does not mirror. Remove the manual flip and correct the comment.
  3. `bug` - Unread counts go stale. `markConversationAsRead` updates only `messages` (message_repository.dart:374-380), while `messageList` re-emits only on `conversations` changes (streams_providers.dart:454-456). Messages that arrive while a thread is open are never marked read, because of the once-per-room guard (chat_screen.dart:144). Mark read on each newest-message change, and invalidate the list after marking. The provider half needs platform (see below).
  4. `bug` - OS and browser banners show the stored English title and body (local_notification_service.dart:207-209). Arabic readers get English banners, although the inbox re-composes the text (notifications_page.dart:704-761). Move `_titleOf`/`_bodyOf` somewhere both can use.
  5. `bug` - Message notifications are noisy and anonymous. Every message writes a notification row and raises a banner, even while the recipient is reading that thread (messages_pro.dart:46-49; notification_provider.dart:458-462). `senderName` is never passed (messages_pro.dart:85-91), so the title is always "New message". Suppress banners for the open conversation and pass the sender's display name.
  6. `bug` - New-order notification copy (commerce's second ask): the stored body is English and quotes the goods-only total (notification_repository.dart:318-324). The inbox already re-composes it. Decide with commerce whether "worth X" should say goods only.
  7. `risk` - `messagesProvider` captures the user id once (messages_pro.dart:233) and never rebuilds on auth change. Make it watch `currentUserIdProvider`.
  8. `bug` - `/NotificationTest` is publicly routable (router.dart:233).
     - "Test new order" passes a user id as `storeId`, so nothing is sent but success is shown (notification_test_page.dart:135-146).
     - The status test routes to order `order123` (:207).
     - Sample names and status are hard-coded (:137, :172, :206).
     - The copy says notifications are saved to Firestore (app_localizations.dart:278-279).
     - Raw exceptions are printed (:148-149).
     - The page has zero design tokens.

     Fix the page, or propose removing the route (lead).
  9. `risk` - Chat reads are heavy. `messageList` does a store read, a user read and a 200-message unread count per conversation, on every conversations event (streams_providers.dart:459-473). Marking read and mark-all-read do one UPDATE per row (message_repository.dart:374-380; notification_repository.dart:180-192). Candidate for a server-side unread count (backend) and a batched update (ours).
  10. `risk` - Web banners request permission outside a user gesture (local_notification_service.dart:254-257), and Android prompts for notification permission at every cold start before sign-in (:57-62, main.dart:116). Move both prompts behind a user action.
  11. `risk` - Cleanup, no behaviour change: delete the 13 dead files and the dead symbols listed under "Dead code" in the map, after the lead confirms. That includes `notification_provider.dart:608-690` and the Firestore models.
  12. `proposed feature - needs CTO approval` - Real push notifications (FCM). The receive side is wired (main.dart:82, notification_provider.dart:1409-1478). Missing are token registration, a token table, a sender (Supabase edge function or database webhook), `web/firebase-messaging-sw.js`, and the Android channel named in AndroidManifest.xml:107. Until then nothing reaches a closed app.
  13. `proposed feature - needs CTO approval` - Persisted notification preferences (the removed settings page), only if a sender or banner path actually reads them.
- **Needs from the lead:**
  - Strings: `notificationsUnreadCount` (app_localizations.dart:5701-5705) uses One/Other only; move it to `_countPhrase` (README rule 10). `notificationsSavedToFirestore` (en :278-279, ar :2516-2517) states the wrong backend. Reword it, or drop it with the test page.
  - Routes: a decision on `/NotificationTest` being public (router.dart:233) and shipped at all.
  - OWNERS review:
    - `lib/helpers/streams_providers.dart` holds four chat providers: `messageList` :443, `unreadMessagesCountProvider` :522, `chatMessagesStreamProvider` :535, and dead `getMessages` :791. Moving them into a messaging-owned file would let items 3 and 8 be fixed inside this lane.
    - `lib/ui/Notification/global_event_overlay.dart` is app-wide success/error feedback for the event bus (emitters product_provider.dart, store_porvider.dart), not notifications, so it belongs to platform.
    - `lib/helpers/change_notifiiers.dart:19` (`sendMessageNotifer`, commerce) is only an alias of `messagesProvider`.
    - `test/models/notification_model_test.dart` is outside the checker's scope (lib and migrations only).
  - CLAUDE.md corrections for the next edit:
    - "`/NotificationTest` still English": every key on that page has en and ar entries (checked). What is left is hard-coded sample data, raw colours and the Firestore line.
    - "notification settings page removed": the route and entry points are gone, but `lib/ui/Notification/notification_settings_screen.dart` and its dead providers are still on disk.
- **Needs from other teams:**
  - backend -> `20260321_add_notification_rpc.sql:118,157` -> cast (`v_order.user_id <> auth.uid()::text`, `v_order.user_id <> p_user_id::text`) so `newOrder`/`orderStatusUpdate` stop raising 42883. This is backend's planned item 7. The `newmessage` branch (:34-96) compares UUID columns only and needs no change.
  - backend -> `20260318_marketplace_reliability.sql:667` and `20260319_favorites_and_chat_hardening.sql:118` -> add the partial-index predicate to `ON CONFLICT` (backend item 8). Our 42P10 fallbacks stay either way.
  - backend -> confirm `conversations`, `messages` and `notifications` are in the `supabase_realtime` publication on the live project. 20260317_enable_full_realtime.sql:58-60 swallows errors, and every chat and inbox stream depends on it.
  - platform -> `streams_providers.dart:467` -> read the counterpart's name and photo from `public_profiles`, not `users` (closed to store owners by `protect_user_contact` unless that shopper ordered from them). Or hand the provider to us (see OWNERS).
  - platform -> `streams_providers.dart:443-520` -> re-emit `messageList` when the reader's messages are marked read (item 3), or hand it over.
  - commerce -> `checkout.dart:435` and `order_fulfilment.dart:292` swallow notification failures. That is correct and should stay, but after backend's cast they will start landing, so expect store and shopper inbox traffic. Also confirm item 6's goods-only wording.
- **Needs from the CTO:**
  - Apply backend's fix for item 1 once written. Until then, stores get no new-order notification and shoppers get no status notification.
  - Approve or reject item 12 (FCM push) and item 13 (preferences).
  - Decide whether `/NotificationTest` stays in production.
- **Files touched:** `docs/engineering/teams/messaging.md`, `docs/engineering/reports/messaging.md`
- **Verified:**
  - Read all 26 files the checker lists: the ten live and non-trivial ones in full, and the eight dead `lib/ui/Notification/` widgets by structure and imports.
  - Resolved importers of every basename by path with `git grep` on import and export lines; the 13 dead files have no importers, or only dead ones.
  - Grepped every public symbol of the repositories, `MessagesPro` and `notification_provider.dart` for readers outside their files.
  - Read `marketplace_create_notification` (20260321), `marketplace_send_message` and the conversation and message indexes (20260318), `marketplace_get_or_create_chat` (20260319), the table definitions and RLS policies (20260314_init_schema.sql:323-354, :573-584), and the realtime publication list.
  - Confirmed the column types behind the 42883 claim: `orders.user_id` and `stores.owner_id` are TEXT; `messages.sender_id`, `conversations.user_id` and `notifications.user_id` are UUID.
  - Read Flutter's `icons.dart` for `send_rounded` and `chevron_left_rounded`, both `matchTextDirection: true`.
  - Checked en/ar/getter parity for 71 keys the lane renders: no gaps.
  - Confirmed there is no FCM token code, no `supabase/functions/` and no web service worker.
  - `git status` and `git diff` on our files: one dirty file, `chat_sections.dart` (back-chevron cleanup).
- **Not verified:**
  - Runtime behaviour and visual rendering, including RenderFlex overflow and the send-glyph direction on a device.
  - Live database state: the column types as applied, publication membership, and whether 42P10 and 42883 actually fire. These are reasoned from the migrations and Postgres semantics; the 42P10 case is corroborated by the Dart fallbacks.
  - Browser permission behaviour for web banners.
  - No analyze, build, test or SQL was run, per the rules.

## 2026-09-14 - Fix pass batch 2: notification routing and language, chat unread state, send glyph, honest test page
- **Built:** none
- **Fixed:**
  1. **The shopper's order-status notification opened the store's `/OrderDetail`.** New rows store `/UserOrders`, the model default is `/UserOrders`, and `_resolveTarget` routes `orderStatusUpdate` to `UserOrders` before the stored route (so older rows land correctly too). The stored body is neutral; the status is translated from `data.status` when shown. Ships ahead of backend's notification type fix.
  2. **The send arrow was flipped twice in Arabic.** The manual flip is removed.
  3. **Unread counts went stale.** `_markReadIfNeeded` runs on every thread update while the other party has unread messages and the chat is the top route (one mark at a time, no retry loop), then invalidates `messageList`.
  4. **Banners were always English.** `notificationTitleOf` / `notificationBodyOf` (moved to `chat_sections.dart`) compose both the inbox and the banner in the app's language.
  5. **Banners fired for the chat being read, and never named the sender.** `OpenConversationRegistry` suppresses the banner for an open chat in the foreground (the row is still written). The sender name comes from `public_profiles` (fallback: the sender's own `users.name`) or the store's `business_name`.
  6. **`messagesProvider` kept the first account's user id.** It watches `currentUserIdProvider`.
  7. **`/NotificationTest` reported success when nothing was sent.** It uses the tester's own active store, `sendNewOrderNotification` returns `bool`, raw exceptions are no longer shown, and the Firestore line is replaced (4 new strings). The route stays, per the CTO.
- **Planned:** mark a message's notification read when its chat is read (a suppressed banner still leaves an unread row); cache sender names per conversation (each send now waits for one lookup, ~250-400 ms estimated); the status test's `order123` sample data.
- **Needs from the lead:** 4 strings and the `notificationsUnreadCount` plural conversion (added 2026-09-14 by the lead); `notificationsSavedToFirestore` is now unreferenced; format `notification_repository.dart` at commit; map corrections for `teams/messaging.md`.
- **Needs from other teams:** commerce -> `sendNewOrderNotification` returns `Future<bool>` (call site still compiles; information only).
- **Needs from the CTO:** none
- **Files touched:** `ui/pages/chat_sections.dart`, `ui/pages/chat_screen.dart`, `ui/pages/notifications_page.dart`, `ui/pages/notification_test_page.dart`, `providers/notification_provider.dart`, `providers/messages_pro.dart`, `Models/notification_model.dart`, `Data/local_notification_service.dart`, `notification_repository.dart`, `message_repository.dart`
- **Verified:** team parse check (10 files) and invisible-character scan clean; no references left to removed helpers; route names match `router.dart`; `db_service.select` rethrows so the name fallback runs unmigrated. **Not verified:** runtime marking against live realtime, suppression, banner language and arrow direction on a device; analyze runs at batch end.

## 2026-09-15 - The store is notified when a shopper cancels (feature 4, STATUS §1.8 item 4)
- **Built:**
  - **`NotificationType.orderCancelled`** (`lib/Models/notification_model.dart`):
    - `parseType` reads `'ordercancelled'` (and `'ordercanceled'`). The type is lowercased and stripped to letters first, so `'orderCancelled'` and the server's lowercased `'ordercancelled'` both match.
    - The default route is `/OrderDetail`.
    - The type is added to both `relatedEntityId` fallbacks for the order id (the `orderId` getter and `fromMap`), which is what lets `fromMap` put the order id into `extra` for `/OrderDetail`.
  - **`NotificationRepository.sendOrderCancelledByShopperNotification({storeId, orderId, orderNumber})`** returns `Future<bool>`:
    - The recipient is `stores.owner_id`, and the id is `<orderId>_cancelled_by_shopper` (UUID v5, so a repeat send upserts the same row).
    - The data keys are `order_id`, `order_number`, `store_id` and `status: 'cancelled'`. The route is `/OrderDetail` with `extra` set to the order id.
    - It returns **false** when the owner id isn't a UUID, and **false with a warning log** on any 42501 refusal. It returns **true** once the row is written, and rethrows anything else (network, timeout), the same as `sendNewOrderNotification`.
  - **Every exhaustive switch now has the case:**
    - `notificationTitleOf` / `notificationBodyOf` (`chat_sections.dart`) compose the text in the reader's language from `data`, and fall back to the stored English title only when there is no order number. They serve both the inbox and the OS/browser banner.
    - `filteredNotificationsProvider` groups the type under the "order status updates" filter.
    - `_fallbackTarget` sends it to the store's `OrderPage`.
    - `_iconFor` uses `Icons.cancel_outlined`.
    - `_channelForType` puts it on `order_notifications`.
    - The dead tile, snackbar and overlay widgets get a fall-through case beside `orderStatusUpdate`. That keeps `flutter analyze` clean until they are deleted.
  - `_resolveTarget` needed no change: the stored `/OrderDetail` plus a non-empty order id already lands on `OrderDetail`.
- **Fixed:** one premise in the brief and in commerce's proposal was wrong.
  - They said an unmigrated database returns `order_cancel_notification_forbidden`. It does not: `marketplace_create_notification` has no `ordercancelled` arm, so it falls to `ELSE` and raises 42501 **`cross_user_notification_forbidden`** (20260914_fix_notification_rpc_types.sql:217-218).
  - The method therefore matches the code 42501, not the message.
  - The direct-insert fallback never applies here, because the recipient is not the caller.
- **Planned:**
  - Once backend's `20260916_notify_store_on_shopper_cancel.sql` is written, check that its arm keeps `lower(p_type) = 'ordercancelled'` and reads `p_data->>'order_id'`, which is what this method sends.
  - Consequence of the filter choice: a store owner who turns off the "order status updates" filter also hides cancels. A separate filter would need a field, a filter entry and a string. **proposed - needs CTO approval**, and only if asked.
- **Needs from the lead:**
  - Strings:
    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `notificationOrderCancelledTitle` | `(order)` | Order {order} cancelled | تم إلغاء الطلب {order} | `chat_sections.dart` `notificationTitleOf` |
    | `notificationOrderCancelledBody` | get | The shopper cancelled this order. | ألغى المتسوق هذا الطلب. | `chat_sections.dart` `notificationBodyOf` |

    Getter shapes to copy: `notificationOrderStatusTitle(String order)` / `notificationOrderStatusBody`. المتسوق is the app's Arabic word for shopper (11 uses, against 3 for العميل and 2 for المشتري).
  - **Apply commerce's diff** (in this entry's final message) to `OrderCancelAction._cancel` in `lib/ui/pages/User/orders_sections.dart`.
  - **README rule 11 deletions** (shell deletes are refused here). All 13 are proven dead by resolving imports by path: every `.dart` file was grepped for each basename, and the only inbound edges are dead-to-dead.
    - `lib/ui/Notification/local_notification_badge.dart`
    - `lib/ui/Notification/notification_badge.dart`
    - `lib/ui/Notification/notification_list_widget.dart`
    - `lib/ui/Notification/notification_overlay.dart`
    - `lib/ui/Notification/notification_settings_screen.dart`
    - `lib/ui/Notification/notification_snackbar.dart`
    - `lib/ui/Notification/notification_test_button.dart`
    - `lib/ui/Notification/notification_tile.dart`
    - `lib/Data/notification_triggers.dart`
    - `lib/Data/notification_service.dart`
    - `lib/helpers/notification_permissions.dart`
    - `lib/Models/fcm.dart`
    - `lib/Models/messages_model.dart`

    Remove their OWNERS rows as well. Delete tile, snackbar and overlay in the same batch as this change, or keep this batch's case edits; either keeps analyze clean.
  - **OWNERS:** `lib/ui/Notification/feed_states.dart` is already deleted in the working tree but keeps its OWNERS row. The gate's owners check also fails on `lib/Models/comment_model.dart`, `lib/Models/like_model.dart` and `lib/Models/top_rank.dart`. None of them were touched by messaging: they are other batches' deletions.
- **Needs from other teams:**
  - backend -> `20260916_notify_store_on_shopper_cancel.sql`: the client sends `p_type = 'orderCancelled'` (the server lowercases it) and `p_data.order_id`. Restate the function with the same six parameters (no overload).
  - commerce -> the lead applies the diff to `orders_sections.dart`:
    - The send is awaited after the invalidation **and after** the "Order cancelled" snackbar, so confirmation is not delayed.
    - It still adds a store read plus one RPC before `if (!mounted) return;`. That widens the window in which realtime disposes the leaf first, so `widget.onCancelled` may not fire and the receipt sheet may stay open on the stale order.
    - Commerce's call: move `onCancelled` above the send, or run the send unawaited. Messaging did not restructure their flow.
- **Needs from the CTO:** apply backend's `20260916_notify_store_on_shopper_cancel.sql` once it is written. Until then, cancels are not notified: each one logs a warning, and the cancel itself still succeeds.
- **Files touched:**
  - `lib/Models/notification_model.dart`
  - `lib/services/supabase/database/repositories/notification_repository.dart`
  - `lib/ui/pages/chat_sections.dart`
  - `lib/providers/notification_provider.dart`
  - `lib/ui/pages/notifications_page.dart`
  - `lib/Data/local_notification_service.dart`
  - `lib/ui/Notification/notification_tile.dart`
  - `lib/ui/Notification/notification_snackbar.dart`
  - `lib/ui/Notification/notification_overlay.dart`
  - `docs/engineering/teams/messaging.md`
  - `docs/engineering/reports/messaging.md`

  Deleted: none (requested above).
- **Verified:**
  - `bash tool/team_verify.sh --team messaging` on the 9 Dart files:
    ```
    == 9 file(s) for messaging
      ok    every file is messaging's
      ok    9 Dart file(s) parse
      ok    invisible characters: 9/9 files add none
      FAIL  missing string getter `notificationOrderCancelledBody`, used at lib/ui/pages/chat_sections.dart:1053
      FAIL  missing string getter `notificationOrderCancelledTitle`, used at lib/ui/pages/chat_sections.dart:1007
      ok    strings: 43 uses checked against 1552 AppLocalizations members, 2 missing
      ok    l10n: keys en 1564 -> 1568, ar 1608 -> 1612; Arabic characters 30451 -> 30620 (+169); parity en-only 11 -> 11, ar-only 55 -> 55
      FAIL  UNOWNED: lib/Models/comment_model.dart
      FAIL  UNOWNED: lib/Models/like_model.dart
      FAIL  UNOWNED: lib/Models/top_rank.dart
    FAIL
    ```
  - The two string FAILs are exactly the two getters requested above.
  - The three owners FAILs are other batches' deletions (see Needs from the lead).
  - The l10n deltas come from the lead's uncommitted edits to `app_localizations.dart`; messaging did not touch the file.
  - One grep for `NotificationType.orderStatusUpdate`/`orderCancelled` case lines and `NotificationType.values` across every `.dart` file returned exactly the eight Dart files edited here. So no other file switches on or iterates the enum, and in each of the eight the two case lines are paired.
  - `_resolveTarget` handles `/OrderDetail` plus the order id.
  - `getStoreById` returns null for a non-UUID store id and rethrows on a database error, and `db_service.rpc` rethrows `PostgrestException`, so the 42501 catch sees the server's code.
- **Not verified:**
  - Nothing was run; type errors wait for the lead's analyze.
  - The live refusal path on an unmigrated database, the store owner's banner, and the tap landing on `OrderDetail`, all signed in.
  - `test/models/notification_model_test.dart` was left alone. It was already unrunnable: it imports `cloud_firestore` and asserts `createdAt` is a `Timestamp`, but `createdAt` is a `DateTime`.
  - An order with an empty `reference` shows the stored English title ("Order  cancelled").

## 2026-09-15 - A chat's notifications are marked read when the chat is read (STATUS §3)
- **Built:** none (bug fix).
- **Fixed:**
  - **Bug:** a new-message notification stayed unread in the inbox and on the bell badges after its conversation was opened and read.
  - **Cause:** reading a chat updated `messages` only. The notification row was marked read solely by tapping it (`NotificationNavigationCoordinator`, `markAsRead` by id), so a chat opened any other way (the conversation list, a store's chat pill, an order card) left it unread for good.
  - **Fix, server side:** `NotificationRepository.markConversationNotificationsAsRead({userId, conversationId})` sends one UPDATE: `is_read = true` where `user_id` = reader, `type ilike 'newMessage'`, `data->>conversation_id` = the chat and `is_read = false`.
    - `conversation_id` in `data` is the key `sendNewMessageNotification` writes.
    - `ilike` because the functions store `p_type` verbatim, so a wrong-case `eq` would update nothing and look like success.
  - **Fix, local state:** `NotificationCenterController.markConversationRead(conversationId)` first flips the matching rows in the controller's own state.
    - That state is the source every badge and list provider watches (`notificationUnreadCountProvider`, `unreadNotificationsCountProvider`, `userNotificationsProvider`, `filteredNotificationsProvider`), so they update at once. Nothing is invalidated: invalidating the controller would tear down its realtime subscription and re-fetch.
    - Then it makes the one call, and reverts those rows if the call fails.
    - Ids whose write is still running are kept read if a stale realtime emission arrives first (`_pendingReadIds`). One write runs per conversation at a time.
  - **When it runs:**
    1. `ChatPage.didChangeDependencies` calls it when the page claims its room (after the frame, via a microtask). This covers every chat opened directly.
    2. `_markReadIfNeeded` calls it after a successful `markConversationAsRead`.
    3. `_applyNotifications` calls it for unread rows whose chat is open (`OpenConversationRegistry`) while the app is in the foreground. This covers a row that arrives while the chat is on screen and a chat opened before the inbox had loaded. The call runs before the first-sync return, so a cold open works too.
  - **No double work:** the method makes no request unless the controller holds an unread row whose `type` and `data.conversation_id` match the chat, which is exactly what the server filter matches. A chat opened from its notification finds the tapped row already flipped by the coordinator, so that row is not written twice. Only other unread rows of the same chat, if there are any, go out in the single UPDATE.
  - **RLS:** no server change. `notifications_own` is `FOR ALL USING (auth.uid() = user_id)` (`20260314_init_schema.sql:583-584`). With no `WITH CHECK`, `USING` also gates the updated row, and `user_id` is not changed.
  - **Unmigrated database:** only `user_id`, `type`, `is_read` and `data` are used, all created by `20260314_init_schema.sql:345-354`. No RPC and no new column. A failed write is logged and the rows stay unread, and the message read marking is unaffected.
  - Also fixed a comment in `notification_model.dart` `parseType`, which claimed the RPC lowercases the stored type. It lowercases only to pick its permission arm.
- **Planned:**
  - Delete the 13 dead notification/chat files once the lead clears them (STATUS §1.8). Their `OWNERS` rows are the lead's.
  - Known issue 9: `markConversationAsRead` and `markAllAsRead` still write one row at a time. Both could become one filtered UPDATE like this one.
- **Needs from the lead:** strike the `docs/engineering/STATUS.md` §3 row "A chat notification stays unread after its chat is read | messaging". The app side is closed (see Fixed). No strings, tokens, routes or shared files.
- **Needs from other teams:** none. Backend: no RLS or schema change is required.
- **Needs from the CTO:** none.
- **Files touched:**
  - `lib/services/supabase/database/repositories/notification_repository.dart`
  - `lib/providers/notification_provider.dart`
  - `lib/ui/pages/chat_screen.dart`
  - `lib/Models/notification_model.dart` (comment only)
  - `docs/engineering/teams/messaging.md`
  - `docs/engineering/reports/messaging.md`

  Deleted: none.
- **Verified:**
  - `bash tool/team_verify.sh --team messaging` on the 4 Dart files:
    ```
    == 4 file(s) for messaging
      ok    every file is messaging's
      ok    4 Dart file(s) parse
      ok    invisible characters: 4/4 files add none
      ok    strings: 10 uses checked against 1605 AppLocalizations members, 0 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
      ok    465  total
    PASS
    ```
  - The stored `type` spelling was read from source. Both notification functions insert `COALESCE(p_type, 'general')` unchanged (`20260914_fix_notification_rpc_types.sql:249`, `20260916_notify_store_on_shopper_cancel.sql:360`), and the client sends `NotificationType.newMessage.name`.
  - `NotificationModel.fromMap` puts the row's `data` into `metadata` as-is, so the local match on `metadata['conversation_id']` checks the same value as `data->>conversation_id`.
  - No double write, from the code: the coordinator's `_routeNotification` calls `unawaited(markAsRead(id))` before `await _performNavigation(target)`. `NotificationCenterController.markAsRead` assigns `state` before its first `await`, and an async body runs synchronously up to its first await. So the tapped row is already read in state before the chat page mounts, and `_isUnreadMessageOf` skips it.
  - The complementary case: an OS tap on a cold start, when the row is not in state yet. `markAsRead` returns early at `index == -1` and writes nothing, and the row is cleared once by `_applyNotifications` -> `_markOpenConversationsRead` when the inbox loads with the chat open.
  - No storm: the UPDATE's own realtime echo reaches `_applyNotifications` with the rows already read, so nothing fires; `_conversationMarksInFlight` covers the window before it lands.
- **Not verified:**
  - **Main risk: the `data->>conversation_id` filter.** No other repository filters on a JSON path through the Dart client, and an UPDATE that matches nothing still returns success. Device check: signed in, open a chat that has an unread notification from the conversation list, leave, and reload the inbox (or background and resume). The row must stay read. If it comes back unread, the filter key is the first suspect. The fallback is `.inFilter('id', ids)` over the ids `markConversationRead` already computes, which is still one call.
  - Nothing was run; type errors wait for the lead's analyze. Worth a look there: `ref.read` inside `didChangeDependencies`, and the new import cycle `chat_screen.dart` -> `notification_provider.dart` -> `chat_sections.dart`, which Dart allows.
  - Signed in, on a device: a chat opened from the list clears its badge; a chat opened from the notification sends no second UPDATE (network tab); a message arriving while the chat is open leaves no unread row.
  - Older rows that carry the chat id only in `route_params` or under `room_id` are not matched on either side (the current writer always sets `data.conversation_id`).
  - Several open tabs of one account: another tab's badge updates only through realtime.

## 2026-09-17 - A separate Cancelled filter in the notifications page (STATUS §1.7)
- **Built:** `orderCancelled` now has its own filter, on phone and desktop:
  - `NotificationFilters` gained `showOrderCancelled` (default `true`) and `NotificationFiltersNotifier.toggleOrderCancelled` (`lib/providers/notification_provider.dart`).
  - `filteredNotificationsProvider` routes `NotificationType.orderCancelled` to `filters.showOrderCancelled` instead of `filters.showOrderStatusUpdates`; removed the now-wrong "a cancel is a status change" comment. Unread count and badge logic (`notificationUnreadCountProvider`, `unreadNotificationsCountProvider`) are untouched — neither reads the filters.
  - `_NotificationFilter.cancelled` added to the enum, `_filterRows()` (both the desktop `_FilterRail` and the phone `NotificationFiltersSheet` build from the same list, so one row addition reaches both), and the `_FilterRow` switch, in `lib/ui/pages/notifications_page.dart`. Placed after "Order status updates" and before "Notifications" (general) — `read` stays last, a different axis.
  - Label reuses the existing `l10n.cancelled` getter ("Cancelled" en / "تم الإلغاء" ar, `app_localizations.dart:862`/`:2434`), the same one already used for the order-status word in `orders_sections.dart`, `wall_display.dart` and `table_management_grid.dart`. No new string.
  - Updated the file's DIRECTION CONTRACT header (`notifications_page.dart:22-45`) from "four types" to "five", with `orderCancelled`'s own entry and why it gets a row of its own rather than being merged (it has a real sender, unlike `dailySummary`).
- **Fixed:** none — this is new capability, not a bug fix.
- **Visibility decision (brief asked for a pick): unconditional, matching every existing filter, not "owners only" and not "only when one exists".** Every filter row today — `newOrders`, `newMessages`, `orderStatus`, `general`, `read` — is shown to every reader regardless of role or of whether any matching notification exists; `newOrders` is the exact precedent (a store-owner-only type whose checkbox a shopper sees too, and unchecking it or having none just yields the empty state). The only filter this app has ever hidden outright is `dailySummary`, and that was removed as a *row*, not gated, because nothing anywhere in `lib/` can ever produce one (a structural fact, not a per-user one) — `orderCancelled` does have a real sender (commerce's cancel action), it just needs backend's migration to land, so it follows `newOrders`'s pattern instead. A shopper who checks "Cancelled" sees nothing, via the existing `notificationsFilteredEmptyTitle`/`hasAnyAtAll` empty state — already correct, unchanged.
- **Planned:** none new. Existing backlog is STATUS/report history above (issues 1–16 in the map).
- **Needs from the lead:** strings: none — reused `l10n.cancelled`, present in both maps (`app_localizations.dart:862` en, `:2434` ar). Table below is empty for that reason but included per format:
  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | *(none — reused `l10n.cancelled`)* | | | | |
- **Needs from other teams:** none.
- **Needs from the CTO:** none new — the existing ask stands: `20260916_notify_store_on_shopper_cancel.sql` must be applied for any `orderCancelled` row (including ones this filter now surfaces) to be written at all (STATUS §1.7/§1.8).
- **Files touched:**
  - `lib/providers/notification_provider.dart`
  - `lib/ui/pages/notifications_page.dart`
  - `docs/engineering/teams/messaging.md`
  - `docs/engineering/reports/messaging.md`

  Deleted: none.
- **Verified:**
  - `bash tool/team_verify.sh --team messaging lib/providers/notification_provider.dart lib/ui/pages/notifications_page.dart`:
    ```
    == 2 file(s) for messaging
    == lane
      ok    every file is messaging's
    == parse
      ok    2 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 2/2 files add none
      ok    strings: 22 uses checked against 1605 AppLocalizations members, 0 missing
    ```
    The gate's `l10n` and `owners` lines are noise from a concurrent, uncommitted batch already in this shared working tree (the lead's dead-file deletion pass, STATUS-adjacent): `git status` shows `docs/engineering/OWNERS` and `lib/l10n/app_localizations.dart` modified by that batch, neither touched by us. Confirmed by re-running the same gate against a clean `git stash` (our two files reverted along with everything else): `l10n: app_localizations.dart unchanged from HEAD` and `owners: ok 469 total, PASS`. So both our files are clean on their own; the FAILs are pre-existing state in the shared tree, not ours to fix (`app_localizations.dart` and `OWNERS` are files we don't own).
  - `notificationUnreadCountProvider` and `unreadNotificationsCountProvider` are unchanged (grepped both files: no edits near either), so the badge and unread-count contract other teams depend on is untouched.
  - The new filter row renders no count of its own — it is a checkbox with a label, like every other row — so the brief's "Western digits for any counts" is vacuous here; the screen's one count (`notificationsUnreadCount` in the header) already goes through `orderLocaleInt`, unchanged.
  - RTL/Arabic: the new `_FilterRow(filter: _NotificationFilter.cancelled)` reuses the existing `_FilterRow` widget verbatim (no new layout code), which already uses `EdgeInsetsDirectional`, `AlignmentDirectional`-free `Row` ordered logically (icon-then-label, mirrored by the framework under RTL the same as the four existing rows), and `ref.localizedStyle`. No direction-specific code was added.
  - Grepped `NotificationFilters(` and the two changed field names across `lib/`: both the constructor and every read/write are confined to the two files above (all-named-with-defaults, so the new field is safe by construction); no other reader or a stale `copyWith` call missing the field.
- **Not verified:**
  - Visual rendering (standing caveat, README/map): nothing here was checked on a device or a build.
  - Whether "Cancelled" (reused, general-purpose word) reads well as a filter label versus a more specific "Cancellations" — a judgement call, not a defect; flagging in case the CTO or a later design pass wants a dedicated string.
  - Any device/behavioural test of `orderCancelled` notifications actually arriving, which still depends on backend's migration (unrelated to this change).
