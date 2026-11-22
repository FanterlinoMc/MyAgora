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

## 2026-09-24 — Order status, on the shopper's side: their own words, their own page, once
- **Built:**
  - **A sentence a shopper reads at a glance.** `orderStatusShopperSentence` (`lib/ui/pages/chat_sections.dart`) turns `data.status` into the title of a status notification — placed, confirmed, being prepared, ready, on the way, delivered, complete, cancelled — and the body becomes `<store name> · Order <reference>`, either half omitted when `data` lacks it. Both the inbox and the OS/browser banner already went through `notificationTitleOf` / `notificationBodyOf`, so one change covers both and they cannot disagree. Nothing says where the order is or when it will arrive (M-16). Western digits throughout: the reference is printed as stored and no new numeral formatting was introduced.
  - **Café tabs get café words and a café page.** `notificationIsCafeTab` (`data.order_type = 'in_store'`, or a `table_id`; `'pickup'` deliberately excluded) makes `completed` read "Your tab is closed" instead of the marketplace's "Delivered" — `orderStatusLabel` maps both `delivered` and `completed` to `l10n.delivered`, the mistake `in_store_order_page.dart` documents fixing on its own screen. Tapping such a row opens `cloudehub_order` (the guest's `InStoreOrderPage`) with `orderId` / `storeId` / `tableId` / `qr` as query parameters — `_cafeTabTarget` in `notification_provider.dart`; **no router change was needed**, that route already reads all four. The glyph is `local_cafe_outlined`, not the delivery van (`_TypeGlyph.icon`). A tab missing any handle falls back to `/UserOrders`, which does list in-store orders.
  - **A cancellation now knows which side it is on** (the apply gate for backend's trigger). `notificationIsOrderCustomerCopy` decides whether an order row was addressed to the customer or to the store, and `orderCancelled` branches on it: the store keeps "The shopper cancelled this order." exactly as today; the shopper reads "Your order was cancelled." with "The store cancelled this order." or "You cancelled this order." beneath it, and a reference-only body when the row records no actor. The shopper's copy also stops landing on the store's `/OrderDetail`: `_resolveTarget` and `_fallbackTarget` send it to `/UserOrders` or to the café tab.
  - **One change, one row, one banner** — ahead of `20260924_notify_customer_on_order_status.sql`. `NotificationCenterController` collapses rows by `_statusChangeKey` = `orderstatus:<order_id>:<status>`, and a customer copy of `orderCancelled` keys as `…:cancelled`, because a store cancelling an order writes **both** a status row (its own screen) and a cancellation row (the trigger) to the same shopper. The newest row survives, it is read when either row was read, `data` is merged (kept row wins, so the other can still supply `store_name` / `table_id`), and the swallowed ids go into `data.duplicate_notification_ids` (`NotificationModel.duplicateIds`) so `markAsRead` and `deleteNotification` cover them too — otherwise a swiped row returns on the next refresh. Banners are guarded by the change, not by the id (`_announcedStatusChanges`), because the surviving row's id changes between emissions and `LocalNotificationService`'s id guard cannot see that; keys for everything already in the table are recorded on the first sync, so a twin arriving later announces nothing.
  - **Handles for the writers.** `sendOrderStatusUpdateNotification` (repository and the `NotificationActions` wrapper) gained four optional parameters — `storeId`, `storeName`, `orderType`, `tableId` — written into `data` as `store_id` / `store_name` / `order_type` / `table_id` when given. Optional, so commerce's existing call compiles unchanged.
  - New model getters `orderType`, `tableId`, `tableQrToken`, `changedBy`, `duplicateIds` (`lib/Models/notification_model.dart`).
- **Fixed:**
  - A closed café tab told the shopper their order was "Delivered", and a café status row carried the delivery van.
  - Known issue 2 (a shopper's status notification landing on a page that is not theirs) is closed for a café tab and for a customer's cancellation; it was already `/UserOrders` for a marketplace status change. It still lands on a *list*, not on that order — see **Needs from the lead**.
  - Known issue 5 was already stale: the banner has been composed in the reader's language since `_showLocalNotification` started passing `notificationTitleOf` / `notificationBodyOf` into `showModelNotification`. Verified in code; the map said otherwise and is corrected.
  - A status change reaching the device twice once both writers are live — fixed before it can happen, in the list, in the badge (which counts the collapsed list) and in the banner.
  - Store-facing cancellation copy about to be shown to the shopper it was about, once the trigger lands.
- **How reader-versus-actor was decided:** the reader is always the **recipient** — `notifications` is own-rows-only under RLS and the inbox renders nothing else — so the only question is which side the recipient is on. `orderStatusUpdate` is the customer's by construction (the RPC enforces `orders.user_id = p_user_id`; the trigger writes to `NEW.user_id`). For `orderCancelled` there are two writers: the shopper's own cancel action writes to the **store owner** with route `/OrderDetail` and no `changed_by`, and the trigger writes to the **customer** and records the actor in `data.changed_by`. So (1) an actor recorded on the row proves the customer's copy; (2) with no actor — a cron run or a hand fix, and every row on the live database today — the stored route decides, `/UserOrders` being the shopper's own history and `/OrderDetail` the store's page; (3) a café tab's handles only ever reach a guest, so they count as the customer's too. Who acted is then `changed_by == recipientUserId`, and it is only ever compared, never printed. The claim "the store cancelled it" is made **only** when an actor is recorded and is not the reader; with no actor the body names the order and says nothing about who, because the row cannot support it.
- **Planned:** nothing further on this path until the trigger and its `data` keys land; then re-check the collapse against real trigger ids and the actor comparison against a real `changed_by`. Deleting the 13 dead notification files is still requested (earlier entries) and was not touched here.
- **Needs from the lead:**
  - Twelve new strings. The gate's twelve FAILs are exactly these, and `C:\Users\User\AppData\Local\Temp\order_notif_strings.json` holds the same twelve.

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `notificationOrderStatusPlaced` | get | Your order was placed. | تم تسجيل طلبك. | chat_sections.dart `orderStatusShopperSentence` |
    | `notificationOrderStatusConfirmed` | get | Your order is confirmed. | تم تأكيد طلبك. | same |
    | `notificationOrderStatusPreparing` | get | Your order is being prepared. | جارٍ تحضير طلبك. | same |
    | `notificationOrderStatusReady` | get | Your order is ready. | طلبك جاهز. | same |
    | `notificationOrderStatusOnTheWay` | get | Your order is on the way. | طلبك في الطريق. | same (`out_for_delivery`, legacy `shipped`) |
    | `notificationOrderStatusDelivered` | get | Your order was delivered. | تم تسليم طلبك. | same |
    | `notificationOrderStatusCompleted` | get | Your order is complete. | تم إكمال طلبك. | same (marketplace `completed`) |
    | `notificationOrderStatusTabClosed` | get | Your tab is closed. | تم إغلاق حسابك. | same (café `completed`) |
    | `notificationOrderStatusCancelled` | get | Your order was cancelled. | تم إلغاء طلبك. | same, and the shopper's `orderCancelled` title |
    | `notificationOrderCancelledByStore` | get | The store cancelled this order. | ألغى المتجر هذا الطلب. | chat_sections.dart `notificationBodyOf`, shopper's copy, actor ≠ reader |
    | `notificationOrderCancelledByYou` | get | You cancelled this order. | لقد ألغيت هذا الطلب. | same, actor = reader |
    | `notificationOrderStatusRef` | (order) | Order {order} | الطلب {order} | chat_sections.dart `notificationBodyOf` |
  - **A route change we did not make, for the shopper's order detail.** Tapping a marketplace status notification lands on `/UserOrders`, the list; the shopper's detail is a bottom sheet (`showOrderDetailsSheet`, commerce's `orders_sections.dart`), not a route, so it cannot be opened from a notification today. To close it: give `/UserOrders` an optional `orderId` query parameter in `router.dart` and pass it to `UserOrders`, then commerce opens the sheet for that order once the list has loaded. We will send `queryParameters: {'orderId': …}` from `_resolveTarget` as soon as the parameter exists. No café change is needed — `cloudehub_order` already takes everything.
- **Needs from other teams:**
  - **backend → `20260924_notify_customer_on_order_status.sql`:** these keys in the row's `data` are what the customer's device reads — `order_id` (required: without it a row cannot be collapsed or routed), `order_number`, `status` (the raw token: `pending`, `confirmed`, `preparing`, `ready`, `out_for_delivery`, `delivered`, `completed`, `cancelled`), `store_id`, `store_name` (`stores.business_name`), `order_type` (`orders.order_type`, so `'in_store'` for a tab), `table_id` for a café tab, and `changed_by` (already planned). Please also store `route_name = '/UserOrders'` on every customer-addressed row, including a cancellation: it is the second signal for "this copy is the customer's" when no actor was recorded, and without it a cron-driven cancellation would read and route store-side. A `qr` token is accepted but not wanted — the guest's page falls back to the token it remembered for that table. The stored `title` / `body` may stay English; no reader prints them when `data` can say what happened.
    **The `type` column decides whether any of this runs.** `NotificationModel.parseType` lowercases and strips every non-letter, then matches a fixed list, so it must be `orderstatusupdate` for a status change (`orderStatusUpdate`, `order_status_update`, `orderUpdated` all reduce correctly) and `ordercancelled` / `ordercanceled` for a cancellation (`order_cancelled` is fine). **Any other word falls through to `general`**, which by design prints the stored English verbatim, skips `orderStatusShopperSentence` and the collapse entirely, draws the bell glyph and routes to `/NotificationsPage`. No test on an unmigrated database can catch that, because there is no trigger row yet to mis-parse.
  - **commerce → `lib/ui/store/components/order_fulfilment.dart` (`applyStoreOrderStatus`):** pass the handles it already holds — `storeId: target.storeId`, plus `orderType` / `tableId` where the row has them — to `sendOrderStatusUpdateNotification`. Without them a client-written row cannot name the store, and a café tab written by the client cannot be opened from its notification.
  - **commerce → `orderStatusLabel`:** unchanged and still the fallback for an unknown token. If a new status word starts being written it needs a case there *and* in `orderStatusShopperSentence`.
- **Needs from the CTO:** apply `20260924_notify_customer_on_order_status.sql` once backend has it (with the `data` keys above), so a café till's Preparing / Ready and a closed or cancelled tab reach the shopper at all — today only the marketplace store's own screen writes these rows. Nothing here needs a migration to be safe: with the trigger unapplied the collapse never finds a twin, `changed_by` is absent, and every reader falls back as before.
- **Files touched:**
  - `lib/ui/pages/chat_sections.dart`
  - `lib/ui/pages/notifications_page.dart`
  - `lib/providers/notification_provider.dart`
  - `lib/Models/notification_model.dart`
  - `lib/services/supabase/database/repositories/notification_repository.dart`
  - `docs/engineering/teams/messaging.md`
  - `docs/engineering/reports/messaging.md`
  - `C:\Users\User\AppData\Local\Temp\order_notif_strings.json` (the strings request, outside the repo)

  Deleted: none.
- **Verified:**
  - `bash tool/team_verify.sh --team messaging lib/ui/pages/chat_sections.dart lib/ui/pages/notifications_page.dart lib/providers/notification_provider.dart lib/Models/notification_model.dart lib/services/supabase/database/repositories/notification_repository.dart`:
    ```
    == 5 file(s) for messaging
    == lane
      ok    every file is messaging's
    == parse
      ok    5 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 5/5 files add none
      FAIL  missing string getter `notificationOrderCancelledByStore`, used at lib/ui/pages/chat_sections.dart:1117
      FAIL  missing string getter `notificationOrderCancelledByYou`, used at lib/ui/pages/chat_sections.dart:1116
      FAIL  missing string getter `notificationOrderStatusCancelled`, used at lib/ui/pages/chat_sections.dart:1019, lib/ui/pages/chat_sections.dart:1209
      FAIL  missing string getter `notificationOrderStatusCompleted`, used at lib/ui/pages/chat_sections.dart:1206
      FAIL  missing string getter `notificationOrderStatusConfirmed`, used at lib/ui/pages/chat_sections.dart:1193
      FAIL  missing string getter `notificationOrderStatusDelivered`, used at lib/ui/pages/chat_sections.dart:1202
      FAIL  missing string getter `notificationOrderStatusOnTheWay`, used at lib/ui/pages/chat_sections.dart:1200
      FAIL  missing string getter `notificationOrderStatusPlaced`, used at lib/ui/pages/chat_sections.dart:1191
      FAIL  missing string getter `notificationOrderStatusPreparing`, used at lib/ui/pages/chat_sections.dart:1195
      FAIL  missing string getter `notificationOrderStatusReady`, used at lib/ui/pages/chat_sections.dart:1197
      FAIL  missing string getter `notificationOrderStatusRef`, used at lib/ui/pages/chat_sections.dart:1086, lib/ui/pages/chat_sections.dart:1107
      FAIL  missing string getter `notificationOrderStatusTabClosed`, used at lib/ui/pages/chat_sections.dart:1205
      ok    strings: 59 uses checked against 1861 AppLocalizations members, 12 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    422  total
    FAIL
    ```
    The twelve FAILs are exactly the twelve strings requested above and nothing else: no other key is referenced, and no requested key is unused.
  - **Works on the live (unmigrated) database.** With the trigger unapplied there is one writer, so `_collapseStatusDuplicates` finds nothing to collapse and the path is what it was. Today's `data` has no `store_name` / `order_type` / `table_id` / `changed_by`, so `notificationIsCafeTab` is false, `_cafeTabTarget` returns null, and a status row reads "Your order is being prepared" over "Order 1043" and opens `/UserOrders` exactly as before. A store's `orderCancelled` row has no actor and route `/OrderDetail`, so `notificationIsOrderCustomerCopy` is false and its copy and target are byte-for-byte unchanged. No new RPC, no new column, no new parameter on an existing RPC.
  - **Every status the app writes is covered**, checked against `orderStatusLabel` (commerce) and `_statusText` / `_stageIndex` (`in_store_order_page.dart`, the till's six words): `pending`, `confirmed`, `preparing`, `ready`, `out_for_delivery` (+ legacy `shipped`), `delivered`, `completed` (café: tab closed), `cancelled` (+ `canceled`). `refunded` / `returned` are deliberately given no sentence — the app writes neither as a status change — so they fall back to "Your order is now Refunded / Returned" through `orderStatusLabel`.
  - **Contract kept:** the four new parameters on `sendOrderStatusUpdateNotification` are optional, so commerce's existing call site compiles unchanged; `notificationUnreadCountProvider` / `unreadNotificationsCountProvider`, `ChatPageArgs`, `MessagesPro.saveRoom` and `GlobalEventOverlay` were not touched. The badge counts the collapsed list, so list and badge cannot disagree.
  - **No tracking copy:** every new sentence names the status and nothing else — no ETA, no courier, no position (M-16, README rule 7).
  - **Local notifications already work for a status row** and were not rewired: `_applyNotifications` → `_showLocalNotification` → `showModelNotification` raises one on Android (channel `order_notifications`) and on web (a browser `Notification`), in the reader's language. No package added, no server key needed.
- **Not verified:**
  - Visual rendering (standing caveat): nothing was built or shown. The row's title and body are the same two `Text` widgets as before, so the 3:2 split and its ellipsising are unchanged, but the new sentences are longer than "Order 1043 update" and were not measured on screen.
  - **Web browser notifications may never appear:** permission is requested on arrival, outside a user gesture (known issue 11), and browsers ignore or deny that. We did not invent a prompt, as briefed — asking at a gesture (on the notifications page, or right after sign-in) is a decision for the lead and the CTO, not something to fix quietly inside our lane. On web the inbox and the badge are the reliable path.
  - Nothing was tested signed in. Whether a status change writes a row *today* still depends on the `marketplace_create_notification` TEXT-vs-UUID bug for the two order kinds (known issue 1, backend's): if that is still live, the store's own screen writes nothing and the trigger becomes the only writer — which makes applying it the whole feature.
  - The café branch and the actor branch are unexercised until a writer stores `order_type` / `table_id` / `store_id` / `changed_by`. The route, its parameter names and the guest page's own fallbacks were read, not run.
  - A guest with no account receives none of this: `notifications` rows are keyed to an auth user. A tab opened by an anonymous guest is told nothing, which is a gap to close in the trigger's scope, not on the device.
  - **Cross-type collapse makes one row's filter and glyph depend on which writer was newer.** When a store cancels, the `orderStatusUpdate` row and the customer's `orderCancelled` row collapse into one, and the survivor's type decides whether `showOrderStatusUpdates` or `showOrderCancelled` governs it, and whether the glyph is the van or the cross. Filters default to all-true and reset every launch, so it only shows for a shopper who toggled one in that session; the collapse is still the right call (one change, one row), but the nondeterminism is worth knowing before anyone next touches `filteredNotificationsProvider`.
  - A shopper who cancels their own order will get one banner for their own tap once the trigger is live. It reads "You cancelled this order." when the trigger records them as the actor, which is at least truthful; suppressing it would need the device to know it was the actor before the row arrives.

## 2026-09-24 — Notification fix batch: no English to an Arabic reader, one row per thread, and a café tab the bell can name
- **Built:**
  - **One conversation, one row** (`_collapseMessageThreads`, `lib/providers/notification_provider.dart`). Every `newMessage` row of one `conversation_id` is folded into the newest, after the status collapse and inside the same `_mergeNotifications`, so the inbox, the badge (`unreadCount` counts the collapsed list) and the banner all see one thread instead of twenty messages. The fold carries `data.collapsed_unread_count` (how many unread rows it stands for — `NotificationModel.unreadInThread`) and the swallowed ids in `duplicate_notification_ids`; it is read only when **every** row is.
  - **One banner per thread, not per message.** `_announcedThreads` (keyed `chat:<conversationId>`) is seeded on the first sync — so nothing already in the table rings at launch — and is **dropped again as soon as the thread has no unread row left**, here or on another device, so the next message after the reader catches up rings once more. Keying by id could not work: the surviving row's id changes with every message that lands in the thread.
  - **One request per gesture.** A tap on a collapsed thread marks it with one `markConversationNotificationsAsRead`, and a swipe deletes it with one new `NotificationRepository.deleteConversationNotifications` (its mirror: `user_id` + `type ilike 'newMessage'` + `data->>conversation_id`, columns from `20260314_init_schema.sql` only, allowed by the `notifications_own` policy). The per-id loop stays for a status pair, which is two rows, not twenty.
  - **The café pair the counter is about to be sent.** `NotificationType.cafeTabOpened` / `cafeRound`, folded by `parseType` from several spellings each, with `/ManageTables` as the default route, the `local_cafe_outlined` glyph, a `cafe_notifications` Android channel ("Table Service"), the **New orders** filter row, copy in the reader's language ("A guest opened a tab" / "Another round was sent", over `Table <number> · Round <n>`), and a tap that opens the owner's floor. New model getters `tableNumber`, `roundNumber`, `unreadInThread`.
- **Fixed:**
  - **P0 #3 — a notification printing English to an Arabic reader whenever one `data` key was missing.** `notificationBodyOf`'s `newOrder` arm returned the stored English sentence when *either* `customer_name` or `total_amount` was absent; the stored text is now the **last** resort of every arm, not the first missing key's. A `newOrder` body walks customer + amount → customer → amount → `Order <ref>`; its title falls to "New order"; a status title with neither status nor reference falls to "Order update"; a status body with no status names the store and the order; a store's cancellation with no reference falls to "Order cancelled". The plain titles are gated by `_notificationHasFacts`, which ignores bookkeeping keys (`type`, `source`, `route_name`, the two collapse keys), so "the row really says nothing" is decided, not assumed.
  - **P1 #6 — a 20-message thread wrote 20 rows, 20 badge counts and 20 banners.** Closed on the reader's side (above). The reader sees one row: "3 new messages" over "From Cairo Roastery", or the message it has always shown when one is unread.
  - **A café row arriving as a bare `general` bell.** Three guards, because backend's type strings are not published yet (below): the folded spellings in `parseType`; `notificationIsCafeTabEvent`, which recognises the row from its `data` (`order_type = 'in_store'`, or a table id) for `newOrder` and `general` too, and which **every** reader goes through — title, body, glyph, filter, tap; and a round/opening split that falls back to `round_number > 1` and reads an unmarked row as the opening, because "another round" is the claim a row cannot support.
- **What a reader now sees, case by case:**

  | row | before | now |
  |---|---|---|
  | `newOrder`, `data` has `order_number` but no `customer_name` | the stored English body | title "New order 1043", body "Order 1043" |
  | `newOrder`, customer but no amount | the stored English body | "قدّم أحمد طلباً." |
  | `newOrder`, amount but no customer | the stored English body | "طلب جديد بقيمة 240.00 ج.م." |
  | `newOrder`, no `order_number` | the stored English title | "طلب جديد" |
  | `orderStatusUpdate`, no `status` in `data` | the stored English body | "Cairo Roastery · Order 1043" |
  | `orderStatusUpdate`, no `status` and no reference | the stored English title | "تحديث الطلب" |
  | store's `orderCancelled`, no reference | the stored English title | "تم إلغاء الطلب" |
  | 3 unread messages in one thread | 3 rows, badge 3, 3 banners, each "New message" | 1 row, badge 1, 1 banner: "3 رسائل جديدة" over "من Cairo Roastery" |
  | 1 unread message | — | unchanged: "New message from X" / "You have a new message." |
  | a QR guest opens a tab at table 4 | nothing today; a bare bell once the trigger lands | "A guest opened a tab" over "Table 4", café glyph, tap → the floor |
  | another round on that tab | as above | "Another round was sent" over "Table 4 · Round 3" |
- **The collapse decision — reader, not writer, and why.** A stable id per conversation with an upsert at `sendNewMessageNotification` was rejected on four grounds. (1) It cannot produce the count: the **sender** writes the row, and the sender may not read the recipient's notifications (`notifications_own` is own-rows-only), so "N new messages" is not computable there. (2) It cannot tell "thread read, new message" from "thread unread, another message" without the RPC resetting `is_read` on conflict — and `marketplace_create_notification` must not be touched: `20260916_notify_store_on_shopper_cancel.sql` is an unapplied `CREATE OR REPLACE` of that same body, and a second unapplied replace is the ordering trap backend already documented. (3) It would not cover **an app already in the field**, which keeps writing one row per message; those rows still have to collapse for anyone to benefit. (4) Rows already in the table would stay uncollapsed for ever. The reader-side fold covers all four, needs no migration, and is the shape `_collapseStatusDuplicates` already proved. The cost is honest and in the map: the table still grows by one row per message, and a swipe now deletes a thread's whole notification history.
- **Planned:** nothing further until backend publishes `20260924_notify_store_on_new_order.sql` — then re-check the type strings and the `data` keys assumed below against the real ones and fix the parse case, which is a two-line change. Known issue 3 (the send glyph flipped by hand in `chat_screen.dart:691-707`) is the next thing this team should fix; it is ours and untouched here.
- **Needs from the lead:**
  - **Thirteen keys, nine getters.** `C:\Users\User\AppData\Local\Temp\notif_fixes_strings.json` holds the same thirteen as `[{key,en,ar,params}]`; the five plural keys there are the `_countPhrase` forms of one getter.

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `notificationNewOrderTitlePlain` | get | New order | طلب جديد | chat_sections.dart `notificationTitleOf`, `newOrder` with no reference |
    | `notificationNewOrderBodyFrom` | (customer) | {customer} placed an order. | قدّم {customer} طلباً. | `notificationBodyOf`, customer but no amount |
    | `notificationNewOrderBodyTotal` | (amount) | A new order worth {amount} EGP. | طلب جديد بقيمة {amount} ج.م. | same, amount but no customer |
    | `notificationOrderUpdateTitlePlain` | get | Order update | تحديث الطلب | `notificationTitleOf`, status row with neither status nor reference |
    | `notificationOrderCancelledTitlePlain` | get | Order cancelled | تم إلغاء الطلب | same, store's cancellation with no reference |
    | `notificationNewMessagesCount` | plural, base `notificationNewMessages`, signature `(int count, String formattedCount)` → `_countPhrase('notificationNewMessages', count, formattedCount)` | One: 1 new message · Two/Few/Many/Other: {count} new messages | One: رسالة جديدة واحدة · Two: رسالتان جديدتان · Few: {count} رسائل جديدة · Many and Other: {count} رسالة جديدة | `notificationTitleOf`, a thread with 2+ unread |
    | `notificationNewMessagesFrom` | (name) | From {name} | من {name} | `notificationBodyOf`, same row |
    | `notificationCafeTabOpenedTitle` | get | A guest opened a tab | فتح ضيف حساباً | `notificationTitleOf`, café tab event |
    | `notificationCafeRoundTitle` | get | Another round was sent | أُرسلت جولة أخرى | same, a later round |

    Reused rather than added: `tableWithNumber`, `cafeRoundNumber`, `notificationOrderStatusRef`, `notificationNewOrderBody`, `notificationNewMessageFrom`.
  - **The phone shell's unread badge (`lib/Widgets/navigation_bar.dart`).** `tab.dart:707` (the web shell, ≥900) already draws one from `unreadNotificationsCountProvider`; `NaviBar`'s four tabs draw none, so a phone — the majority case — shows an unread count nowhere outside the feed's bell and the inbox itself. Ask: watch `unreadNotificationsCountProvider` (`lib/providers/notification_provider.dart`, `AsyncValue<int>`, 0 while loading or on error) in `NaviBar` and draw the same dot/count the web shell draws, on the tab that reaches notifications. It now counts **threads and changes**, not rows, so the number is small and true. No change of ours is needed for it.
  - **`/UserOrders` needs an optional `orderId` (re-requested, unchanged from the 2026-09-24 order-status entry).** In `router.dart`, add an optional `orderId` query parameter to the `UserOrders` route and pass it to `UserOrders`; commerce then opens `showOrderDetailsSheet` for that order once the list has loaded. We will send `queryParameters: {'orderId': …}` from `_resolveTarget` the moment the parameter exists — one line, nothing else moves. Until then a status notification lands on the list.
  - **Gate `/NotificationTest`.** `router.dart:233` has its path in the public / auth-bypass list, so anyone who types the URL reaches a page that writes real rows. Ask: remove that path from the public list (and, if the CTO prefers, drop the two routes at `router.dart:1094-1103` entirely). Gating is the cheap half of known issue 13; the page itself is also wrong in three ways we have not fixed — "Test new order" passes a user id as `storeId` so nothing is sent while success is shown, the status test routes to `order123`, and the raw `$e` is printed — and it is ours to delete once it is no longer reachable.
- **Needs from other teams:**
  - **backend → `20260924_notify_store_on_new_order.sql` — the following are ASSUMPTIONS, because the report entry was not there when this was written. Please reconcile, or tell us the real spellings and we will change the parse case.** Assumed `type`: `cafeTabOpened` for the opening and `cafeRound` for a later round (`parseType` also folds `cafe_tab_opened`, `tab_opened`, `new_tab`, `cafe_tab`; and `cafe_round`, `new_round`, `round_added`, `another_round`, `order_round`). Assumed `data` keys: `order_id` (required — without it nothing can route), `order_number`, `store_id`, `table_id`, **`table_number`** (the number printed on the table, from `tables.table_number`; a uuid must never be printed — pos known issue 23 — so with no `table_number` the copy names the order instead), `order_type = 'in_store'`, `round_number` (1 = the tab opening, 2+ = a round), and optionally `qr`. Recipient `stores.owner_id`. Nothing in `lib/` writes these rows and nothing should.
  - **backend (same file), one request:** please write `order_type = 'in_store'` on every row even when the type string is unambiguous. It is the client's second signal and the one that survives a spelling this build has never seen.
  - **pos / lead → the café table detail has no route.** A tap on a tab notification lands on `/ManageTables` (the floor/till/wall shell). Landing on the table itself would need the floor to accept a table id — a route parameter on `/ManageTables`, or a named route for the detail panel. We did not invent one. (Map: known issue 20.)
- **Needs from the CTO:** nothing new. The two migrations this touches — `20260924_notify_customer_on_order_status.sql` and the unwritten `20260924_notify_store_on_new_order.sql` — are backend's asks, and everything here runs correctly with both unapplied.
- **Files touched:**
  - `lib/ui/pages/chat_sections.dart`
  - `lib/providers/notification_provider.dart`
  - `lib/Models/notification_model.dart`
  - `lib/ui/pages/notifications_page.dart`
  - `lib/Data/local_notification_service.dart`
  - `lib/services/supabase/database/repositories/notification_repository.dart`
  - `docs/engineering/teams/messaging.md`
  - `docs/engineering/reports/messaging.md` (this entry)
  - `C:\Users\User\AppData\Local\Temp\notif_fixes_strings.json` (the strings request, outside the repo)

  Deleted: none. (The 13 dead files the map still listed were already gone; the map now says so.)
- **Verified:**
  - `bash tool/team_verify.sh --team messaging lib/ui/pages/chat_sections.dart lib/providers/notification_provider.dart lib/Models/notification_model.dart lib/ui/pages/notifications_page.dart lib/Data/local_notification_service.dart lib/services/supabase/database/repositories/notification_repository.dart`:

    ```
    == 6 file(s) for messaging
    == lane
      ok    every file is messaging's
    == parse
      ok    6 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 6/6 files add none
      FAIL  missing string getter `notificationCafeRoundTitle`, used at lib/ui/pages/chat_sections.dart:998, lib/ui/pages/chat_sections.dart:1073
      FAIL  missing string getter `notificationCafeTabOpenedTitle`, used at lib/ui/pages/chat_sections.dart:999, lib/ui/pages/chat_sections.dart:1074
      FAIL  missing string getter `notificationNewMessagesCount`, used at lib/ui/pages/chat_sections.dart:1057
      FAIL  missing string getter `notificationNewMessagesFrom`, used at lib/ui/pages/chat_sections.dart:1192
      FAIL  missing string getter `notificationNewOrderBodyFrom`, used at lib/ui/pages/chat_sections.dart:1109
      FAIL  missing string getter `notificationNewOrderBodyTotal`, used at lib/ui/pages/chat_sections.dart:1111
      FAIL  missing string getter `notificationNewOrderTitlePlain`, used at lib/ui/pages/chat_sections.dart:1010
      FAIL  missing string getter `notificationOrderCancelledTitlePlain`, used at lib/ui/pages/chat_sections.dart:1046
      FAIL  missing string getter `notificationOrderUpdateTitlePlain`, used at lib/ui/pages/chat_sections.dart:1031
      ok    strings: 77 uses checked against 1873 AppLocalizations members, 9 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    423  total
    FAIL
    ```

    The nine FAILs are exactly the nine getters requested above — the five plural keys are one of them — and nothing else. No requested getter is unused.
  - **Works on the live (unmigrated) database.** No new column, table, RPC or parameter. `deleteConversationNotifications` uses only `user_id`, `type`, `data->>conversation_id` and the `notifications_own` policy, all from `20260314_init_schema.sql`, and it is best-effort: its failure is a warning about rows the reader has already seen leave the inbox. The café types cannot arrive at all until the trigger exists, and `notificationIsCafeTabEvent` is false for every row any live writer produces (nothing writes `order_type` on a `newOrder` row — `sendNewOrderNotification` is called only from marketplace checkout and the test page), so today's inbox is what it was apart from the fallbacks and the thread fold.
  - **The exhaustive switches were re-walked.** Five in our files (`parseType`/`_defaultRouteNameForType`, `notificationTitleOf`/`notificationBodyOf`/`notificationIsCafeTabEvent`, `filteredNotificationsProvider`/`_fallbackTarget`, `_iconFor`, `_channelForType`) all got the two new arms; nothing outside our lane switches on this enum (the `NotificationType` in `global_event_overlay.dart` is the event-bus enum of the same name).
  - **The fold's arithmetic was reasoned through every path it has.** A row is counted once; a row that is *itself* a previous fold — which is what `insertNotification` merges against, since it merges the new row into the collapsed state rather than into the table — contributes its own `collapsed_unread_count`, not 1, so the count cannot shrink on that path. The kept row's id is what `_pendingReadIds`, `markConversationRead` and `_isUnreadMessageOf` already work on, and the server-side filter they use is unchanged, so the local flip and the UPDATE still agree. A read row never shows a count ("N new messages" is gated on `!isRead`).
  - **No tracking copy and no claim the data cannot support** (M-16, README rule 7): the café copy names the table and the round and nothing else, and an unmarked round is read as the opening rather than asserted to be a round.
- **Not verified:**
  - Visual rendering (standing caveat): nothing was built or shown. "3 new messages" and "A guest opened a tab" are longer than the strings they replace and were not measured in the row's 3:2 title/body split.
  - **Everything about the café pair is unexercised**, and its type strings and `data` keys are an assumption, not a contract — backend's entry was not written when this landed. If the real type is something else *and* the row carries no `order_type`, it still lands as `general` and prints the trigger's English. That is the one case the three guards cannot cover, and it is why `order_type` is requested above.
  - The banner guard's re-arm was reasoned from the code, not run: a thread read on another device re-arms on the next emission that carries the read rows, so a message arriving in the same emission as that read state is the one ordering we could not test.
  - Nothing was tested signed in, nothing was run against a database, and `flutter analyze` was not run (a team does not run it). Whether a `newOrder` row lands at all still depends on known issue 1 (the RPC's TEXT-vs-UUID comparison), which is backend's.
  - `deleteConversationNotifications` has never been executed. If PostgREST refuses the `data->>conversation_id` filter on a DELETE, the swipe still removes the row the reader saw (that delete is a separate call) and the folded rows return on the next refresh, logged as a warning.
  - Two English fallbacks remain reachable only in theory and were left: a `newOrder` row with no customer, no amount **and** no reference, and the customer's `orderCancelled` with no actor, no store **and** no reference. Every live writer supplies at least one of those keys.

## 2026-09-26 — a notification the reader can turn off: five switches, quiet hours in Cairo time, and the banner gate
- **Built:** the settings gap this team's own audit reported (2026-09-24, question 6) is closed. A user can now decide what may interrupt them, the choice survives a restart, and it decides something.
  - **The screen**, `lib/ui/Notification/notification_preferences_page.dart` (new; `lib/ui/Notification/` is already messaging's in `OWNERS`, so no ownership change was needed). `AgoraTokens` throughout, the 424 mobile frame below 900 and `webReadingColumnMax` (720) centred above it — `settings_page.dart`'s arrangement, because a preferences list is prose and never spreads. Full RTL: `EdgeInsetsDirectional` everywhere, no hand-flipped arrows (`Icons.chevron_right_rounded` mirrors itself), text through `ref.localizedStyle`. It carries a DIRECTION CONTRACT header in the house voice.
  - **Five switches**, worded for the person reading them rather than by type name: *My orders* (`orderStatusUpdate`, and the customer's half of `orderCancelled`), *Orders at my store* (`newOrder`, and the store's half of `orderCancelled`), *Messages* (`newMessage`), *My tables* (`cafeTabOpened`/`cafeRound` and anything `notificationIsCafeTabEvent` recognises), *Everything else* (`general`, `test`, `dailySummary`). The mapping is `notificationAlertKindOf` in `notification_provider.dart`: the café recogniser first (backend's trigger may write a type string this build has never heard of, and every other café reader already goes through `data`, so the switch governs the row the reader can actually see), then an exhaustive `switch` with **no `default`**, so a `NotificationType` added later will not compile until somebody places it.
  - **Quiet hours**, in Cairo time like the rest of the app: a master switch, a From and an Until, half-hour steps picked from a sheet this file draws. `holdsBannerAt` reads Cairo's offset from storefront's `cairoUtcOffset`; `from` later than `to` wraps midnight; each picker excludes the other endpoint so `from == to` cannot be produced, and a stored blob that says it is treated as *no* window rather than a silent day. **It holds back the banner only** — one line on screen says the notification still waits in the inbox and still counts on the bell — and that is the truth: the row is already in the controller's state before the gate runs, so the inbox, the badge and every tap target are untouched.
  - Each time row writes the picked minute through **its own** `ref`, and only while its own context is still mounted: the picker sheet can outlive the build that opened it, so a callback closing over the parent's `ref` across that `await` would be a question worth not asking.
  - **Times are Western digits**, drawn with storefront's `formatOpeningMinute` (the same `22:00` the opening-hours form prints) and pinned `TextDirection.ltr` so the colon cannot flip. `showTimePicker` is deliberately not used: its dial prints Arabic-Indic digits under `ar`.
  - **Where the choice lives: on the device**, one `SharedPreferences` key `notification_alert_preferences_v1` (`NotificationAlertPreferencesNotifier` in `notification_provider.dart`). Chosen because it works against the live database exactly as it is — no migration, no table, no RLS, nothing to fail offline — and because the answer has to be available before the first realtime insert of a session, which a network read could not promise. **Plainly: it does not follow the reader to another device or to the web, and every account that signs in on this device shares it.** A per-account row is the upgrade and is requested below as a proposal, not built.
  - **Wired where it decides something**: `NotificationCenterController._showLocalNotification`. It awaits `NotificationAlertPreferencesNotifier.ready` before deciding — the first banner of a cold session is usually what *creates* the provider, so reading the state unawaited would answer with the defaults and ring once for a kind the reader had switched off — then returns quietly when the kind is off or the clock is inside the window. Neither arm is an error and neither touches the row; both log at `debug`.
  - **The two questions are now named in the code.** `NotificationFilters` carries a comment saying it is *what I am shown now* (in memory, reset every launch, inbox list only); `NotificationAlertPreferences` says it is *what I am told about* (on the device, banner only). The inbox's existing filter behaviour is unchanged, and the notifications header now carries both controls side by side: the funnel for the list, a `tune_rounded` slider for the preferences.
  - **Defaults: everything on, quiet hours off**, and `fromMap` treats every *missing* key as on, so a blob written before a kind existed still means "tell me everything". A reader who never opens the screen sees no change.
- **Fixed:** the dead weight this replaces is gone, per rule 11. Deleted `NotificationSettingsNotifier`, `notificationSettingsProvider`, `notificationPreferencesProvider`, `NotificationPreferencesAdapter` and `currentUserProvider` from `notification_provider.dart` (with the `supabase_flutter` import they were the only users of), and `NotificationSettings` from `notification_model.dart`. Sound and vibration were **not** carried over: on Android those belong to the channel `_channelForType` registers once at first use, which the OS — not this app — lets the reader change afterwards, so a switch here would gate nothing, which is exactly why the old screen was deleted. `notifications_page.dart`'s contract header, which argued at length that the settings page was gone because its switches gated nothing, now says why it is back and which control answers which question.
- **Planned:** a per-account server row for these preferences, so the choice follows the reader between their phone and the web — **proposed — needs CTO approval**, and it needs backend (one table plus own-rows RLS, read at sign-in, with the device store as the offline fallback). Also proposed: honouring the same switches on the FCM path once push is live, which is the same gate in `NotificationForegroundBridge`.
- **Needs from the lead:**
  - **A route.** Path `/NotificationSettings`, name `NotificationSettings`, builder `NotificationPreferencesPage` from `lib/ui/Notification/notification_preferences_page.dart`. Signed-in only (do **not** add it to `isPublicAppPath`). It is pushed from our `notifications_page.dart` header (`context.pushNamed('NotificationSettings')`, already written) and, once accounts adds its row, from `/Settings`. Until the route exists that header button throws — it is the only line in this batch that depends on the lead.
  - **Strings**, seventeen, all `get`, all used in `lib/ui/Notification/notification_preferences_page.dart`. Also in `C:\Users\User\AppData\Local\Temp\notif_settings_strings.json` as `[{key,en,ar}]`.

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `notificationAlertsIntro` | get | Choose what may interrupt you. Everything still arrives in your inbox. | اختر ما يمكنه مقاطعتك. كل شيء يبقى واصلاً إلى صندوق الإشعارات. | the masthead's second line |
    | `notificationAlertsTitle` | get | What we tell you about | ما نُنبّهك إليه | the first band's title |
    | `notificationAlertsMyOrders` | get | My orders | طلباتي | switch 1 |
    | `notificationAlertsMyOrdersNote` | get | When a store confirms, prepares, sends or cancels an order of yours. | عندما يؤكد متجر طلبك أو يجهزه أو يرسله أو يلغيه. | switch 1's note |
    | `notificationAlertsStoreOrders` | get | Orders at my store | طلبات متجري | switch 2 |
    | `notificationAlertsStoreOrdersNote` | get | When a customer places an order, or cancels one. | عندما يضع عميل طلباً أو يلغيه. | switch 2's note |
    | `notificationAlertsMessages` | get | Messages | الرسائل | switch 3 |
    | `notificationAlertsMessagesNote` | get | When someone writes to you in a chat. | عندما يكتب إليك أحد في محادثة. | switch 3's note |
    | `notificationAlertsTables` | get | My tables | طاولاتي | switch 4 |
    | `notificationAlertsTablesNote` | get | When guests open a tab or send another round. | عندما يفتح الضيوف حساباً أو يطلبون جولة أخرى. | switch 4's note |
    | `notificationAlertsEverythingElse` | get | Everything else | كل ما عدا ذلك | switch 5 |
    | `notificationAlertsEverythingElseNote` | get | Notices that are not an order, a message or a table. | الإشعارات التي ليست طلباً ولا رسالة ولا طاولة. | switch 5's note |
    | `notificationQuietHours` | get | Quiet hours | ساعات الهدوء | the second band's title and its switch |
    | `notificationQuietHoursNote` | get | Between these times nothing pops up on your screen. Cairo time. | بين هذين الوقتين لا يظهر شيء على شاشتك. بتوقيت القاهرة. | the quiet-hours switch's note |
    | `notificationQuietHoursKeptNote` | get | A notification that arrives in quiet hours still waits in your inbox and still counts on the bell. | الإشعار الذي يصل في ساعات الهدوء يبقى في صندوق الإشعارات ويُحسب على الجرس. | the honest line under the band |
    | `notificationQuietFrom` | get | From | من | the From row and its sheet title |
    | `notificationQuietTo` | get | Until | إلى | the second time row and its sheet title. The getter is `…To` and the word is "Until" on purpose, not a typo: `From … To` reads like a date range, `From 22:00 … Until 07:00` reads like a night. Rename the getter to `…Until` if you prefer them to match |

    Existing keys were reused where one fitted and no new one was needed: `notificationSettings` (page title and the header tooltip), `back`. The old screen's `notificationTypes`, `notificationPreferences`, `newOrdersSubtitle`, `newMessagesSubtitle`, `orderStatusUpdatesSubtitle`, `sound*` and `vibration*` were **not** reused — they are type-named or owner-only, and two of them describe controls that no longer exist. They are now unread by any live file; deleting them is the lead's call, not ours.
  - **`OWNERS`:** nothing. The new file is under `lib/ui/Notification/`, which the directory entry already gives messaging; the checker lists 14 messaging files.
- **Needs from other teams:**
  - **accounts** → `lib/ui/pages/User/settings_page.dart`: the shopper's settings entry belongs to you, so we did not touch it. One row after the Theme row and before the `canOpenStore` block, using the existing `notificationSettings` string:

    ```dart
        const YouSettingsRule(),
        YouSettingsRow(
          icon: Icons.notifications_none_rounded,
          label: l10n.notificationSettings,
          onTap: () => context.push('/NotificationSettings'),
        ),
    ```

    Nothing else in that file changes, and the row needs no new string.
- **Needs from the CTO:** a decision on the proposal above — device-local preferences (shipped) versus a per-account row that follows the reader to another device (one migration, backend's). Nothing in this batch needs a migration, a key or an applied SQL file.
- **Files touched:**
  - `lib/ui/Notification/notification_preferences_page.dart` (new)
  - `lib/Models/notification_model.dart`
  - `lib/providers/notification_provider.dart`
  - `lib/ui/pages/notifications_page.dart`
  - `docs/engineering/teams/messaging.md`, `docs/engineering/reports/messaging.md`
  - Outside the repo: `C:\Users\User\AppData\Local\Temp\notif_settings_strings.json` (the strings for the lead), and two standalone checks under `C:\Users\User\AppData\Local\Temp\quiet_hours_check\`
- **Verified:**
  - `bash tool/team_verify.sh --team messaging lib/Models/notification_model.dart lib/providers/notification_provider.dart lib/ui/Notification/notification_preferences_page.dart lib/ui/pages/notifications_page.dart`

    ```
    == 4 file(s) for messaging
    == lane
      ok    every file is messaging's
    == parse
      ok    4 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 4/4 files add none
      [17 FAIL lines: the seventeen getters requested above, and nothing else]
      ok    strings: 43 uses checked against 1882 AppLocalizations members, 17 missing
      ok    l10n: app_localizations.dart unchanged from HEAD
    == owners
      ok    427  total
    FAIL
    ```

    The seventeen FAILs are exactly the seventeen rows of the table above. No requested getter is unused, and no other check fails.
  - **The quiet-hours logic was run**, standalone (`flutter test` cannot load a test in this checkout): `cairoUtcOffset` and `holdsBannerAt`/`quietWindowHolds` copied verbatim to a temp dir and `dart run`, **29 assertions, all pass** — a cross-midnight window (22:00 holds, 23:30, 00:00 and 06:00 hold, 07:00 and 08:00 and 21:59 do not), a same-day window (13:00–15:00), equal endpoints holding nothing, Cairo versus the device zone in both winter (UTC+2) and summer (UTC+3) including the two UTC instants that would flip if the offset were read wrong, one minute either side of the April and October switches for 2026, and an instant before 2023 where the offset is unknown → banner shown, never silence.
  - **The defaults were run** the same way, **17 assertions, all pass**: an empty blob is every kind on with quiet hours off; a blob missing a kind reads that kind as on; an explicit `false` is honoured; a nonsense value reads as on; quiet hours need an explicit `true`; an out-of-range or negative minute falls back; a numeric string minute is read; midnight is legal; unreadable JSON, an empty string and a JSON list all give the defaults; and a full round trip through `toJson`/`fromJson` keeps every field.
  - **Works on the live (unmigrated) database.** No column, table, RPC, parameter or policy is touched. The preferences never leave the device; the only new package call is `SharedPreferences`, already a dependency and already used by the language, theme, video-cache and retry-queue paths.
  - **Nothing can lose a notification.** The gate sits inside `_showLocalNotification`, which runs *after* `_applyNotifications` has put the row into state; `unreadCount`, `filteredNotificationsProvider`, the two badge providers and every tap path are untouched. Both suppression arms `return` without throwing, so the `catch` that logs "Failed to dispatch local notification" cannot fire for them.
  - **The dead symbols were proven dead before deletion**, by path not basename: `NotificationSettings`, `notificationSettingsProvider`, `notificationPreferencesProvider`, `NotificationPreferencesAdapter` and `currentUserProvider` had no reader anywhere in `lib/` or `test/` (only two prose mentions in `notifications_page.dart`'s contract header, rewritten in this batch), and after the deletion no use of `authStateStraem` or of any `supabase_flutter` type remains in `notification_provider.dart`, so removing that import is safe.
  - `bash tool/check_team_ownership.sh messaging` lists 14 files, the new one among them, and the owners check passes.
- **Not verified:**
  - **Visual rendering** (standing caveat): nothing was built or rendered. The switch rows and the 48-row time sheet were sized by arithmetic only (mobile column 388, label column 322 after a 52 switch and a 14 gap; 284 and 218 at 320), and Arabic notes are the long side. RenderFlex overflow is the likeliest defect and the only flexible child in every row is the label column, which wraps.
  - **`flutter analyze` was not run** (a team does not run it). The gate does not catch type errors, wrong arguments or bad imports; the new file's uses of `WidgetStateProperty`, `theme.colorScheme.surfaceContainerHighest`, `AgoraTokens.label125` and `AgoraTokens.numerals` were checked against existing callers in the tree by grep, not by the analyzer.
  - **The banner gate was not exercised on a device.** Nothing was run signed in, no banner was raised, and the `ready` await was reasoned from the code rather than observed: the ordering it protects (a realtime insert arriving before the disk read completes on a cold start) is exactly the one that cannot be produced without a device.
  - **The route does not exist yet**, so the header's slider button throws until the lead adds it. Deliberate: a try/catch around `pushNamed` with a second push path was considered and rejected.
  - **Android and web behaviour of a withheld banner** is unobserved. This is **not** a fix for known issue 11: the web permission prompt is asked inside `_showWebNotification`, on arrival and outside a user gesture, and every kind left on — which is all of them by default — still reaches it exactly as before. What the call chain establishes, by reading and not by measuring, is only that a kind the reader has switched off never reaches that path, so it cannot raise a prompt of its own.
  - The café switch governs rows nothing writes yet (backend's `20260924_notify_store_on_new_order.sql` is not applied), so that arm has never had a real row pass through it.


## 2026-11-22 — Redesign screens pass
- **Built:** Chat (list and conversation), the notifications inbox, its filter rail and sheet, and the notification preferences page and its time sheet are restyled in the redesign palette at phone and desktop. Every element and its order are kept. Behaviour is unchanged: realtime, read marking, send and idempotency, badges, filters, quiet hours and banner gating.
  - `lib/ui/pages/chat_sections.dart`: own bubble `primary`/`onPrimary` with its clock at `onPrimary` 80%. Their bubble, the avatar monogram and hovers use `controlSurfaceOn`. `UnreadBadge` is a plum pill. A selected `ConversationRow` is `primaryContainer`, and a new `flush` flag gives square rows inside a card. `MessagingNotice` has a new `tinted` flag for empty states, which puts the glyph in a plum-tint disc. Only a tinted notice's button is filled `primary`. A failure's "Try again" is outlined (`outline` edge, `primary` text), because it can sit beside the send button, and a page gets at most one filled plum button. `MessagingIconButton` is borderless at 44 (`.ma-iconbtn`). The header contract is updated.
  - `lib/ui/pages/chat_list.dart`: new `MessagingSplit` (rail + 1px rule + pane in one white bordered r16 card, inset 32 on the paper page), used by both chat routes above 900. The phone list is one bordered card with rules between rows (`ConversationListView(framed: true)`, `.ma-convlist`). The rail's rows stand apart with a 4 gap. The empty state is tinted.
  - `lib/ui/pages/chat_screen.dart`: desktop uses `MessagingSplit`. The phone conversation is one white bordered card (`.ma-chat`), holding the header with a rule under it, the thread, and the composer with a rule over it. Bubble width is computed from the card's inside width. `_Composer` takes `bottomInset` so the safe area stays outside the card. The field is the quiet fill with an `outline` edge and a `primary` focus edge. The send button is `primary`/`onPrimary`.
  - `lib/ui/pages/notifications_page.dart`: each row is a flat white card (1px rule, r14). An unread row is `primaryContainer` with a plum glyph and dot and a bold title. Read glyphs use the quiet fill. The filter rail is a white panel. A checked box is `primary` with an `onPrimary` tick, and an unchecked box has an `outline` edge. The unread count and Reset are `primary`. The sheet is `surfaceContainerLow`. The header's glyph buttons sit with no gaps, since each carries a 44 target. The empty state is tinted.
  - `lib/ui/Notification/notification_preferences_page.dart`: both bands are flat white cards (`_Band`) with rules between rows. Rows are square, inset 16. The switch is `primary`/`onPrimary` when on, with an `outline` thumb and edge when off. Clocks are `primary`. The time sheet is white, and the picked row is `primaryContainer`.
- **Fixed:** Every filled surface in these screens used `AgoraTokens.accent` with `onAccent`, the dark-signage light plum with navy content. On the new light paper page that drew pale-pink bubbles, badges, send buttons and switches. They now use theme roles, which are correct in both themes.
- **Planned:** none
- **Not built, and why:**
  - Category-tinted business avatars (`.ma-avatar--biz ma-cat-*`) are not built: `ConversationEntry` carries no category, so the avatar stays a photo or a monogram on the quiet fill.
  - The prototype's linked business name in the conversation header is not built: there was no link in the live header, and adding one is a behaviour change.
  - The prototype's Enter-to-send on desktop is not built either. The live `TextInputAction.send` is kept.
  - The prototype draws the back button in the shell's top bar. Here it stays in each page's own header, which is the live layout.
  - `lib/ui/pages/notification_test_page.dart` and `lib/ui/Notification/test_notification_button.dart` (developer page, reachable only by URL) still use raw `Colors.*`. They were left out of scope.
  - `lib/ui/Notification/global_event_overlay.dart` (app-wide save snackbars) belongs to platform, so it was not touched. The OS and browser banners (`lib/Data/local_notification_service.dart`) carry no app colour (no `Color`, `Colors` or `AgoraTokens` in that file), so there was nothing to change there.
- **Needs from the lead:**
  - Token: there is no single role for the prototype's `--surface-2` (#EDF4EF light / #1A3529 dark). The light scheme has it as `surfaceContainer` and the dark scheme as `surfaceContainerHigh`. I used `AgoraTokens.controlSurfaceOn(context)` (light `surfaceContainerHigh` #E6EFE9, dark #1A3529), which is close in light and exact in dark. A `surface2On(context)` helper in `design_tokens.dart` would make it exact.
  - No new strings.
- **Needs from other teams:** none
- **Needs from the CTO:** none
- **Files touched:** `lib/ui/pages/chat_sections.dart`, `lib/ui/pages/chat_list.dart`, `lib/ui/pages/chat_screen.dart`, `lib/ui/pages/notifications_page.dart`, `lib/ui/Notification/notification_preferences_page.dart`, `docs/engineering/teams/messaging.md` (a Rules-and-traps note on the colour roles and the new widgets; the Entry points row for `/NotificationSettings` now points at router.dart:1213, since the route exists), `docs/engineering/reports/messaging.md`
- **Verified:**
  ```
  == 5 file(s) for messaging
  == lane
    ok    every file is messaging's
  == parse
    ok    5 Dart file(s) parse
  == strings and invisible characters
    ok    invisible characters: 5/5 files add none
    ok    strings: 119 uses checked against 1921 AppLocalizations members, 0 missing
    ok    l10n: app_localizations.dart unchanged from HEAD
  == owners
    ok    428  total
  PASS
  ```
  - No `AgoraTokens.accent` or `onAccent` remains in code in the five files; the only mentions are in comments. All users of the changed shared widgets (`MessagingIconButton`, `MessagingNotice`, `UnreadBadge`, `ConversationAvatar`, `ConversationListView`) are inside these five files, so no other team's screen changes look.
  - `notifications_page.dart` keeps its CRLF line endings.
- **Not verified:**
  - Visual rendering: nothing was built or rendered.
  - `flutter analyze` (not run, per the brief). Constructor parameters (`ElevatedButton.styleFrom(shadowColor:)`, `InkWell.hoverColor`/`highlightColor`, `Material.shape`, `OutlineInputBorder.disabledBorder`) and the tokens used (`iconBox44`, `avatar62`, `icon20`, `controlSurfaceOn`) were checked by reading, not by the analyzer.
  - The phone conversation card now insets the bubbles 14 a side, so a bubble is 258 at the 424 frame and 183 at 320 (previously 279 / 204). This is arithmetic only.
