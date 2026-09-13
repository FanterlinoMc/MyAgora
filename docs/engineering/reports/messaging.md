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
