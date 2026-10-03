# Google Play Data Safety - the code-derived inventory

Written 2026-09-27 by team `backend` from the migrations in `supabase/migrations/`
and the client in `lib/`. Every answer below is traceable to a file, a line or a
migration named in the Proof column. Nothing here is inferred from a design doc,
a root `*.md` report or a marketing page.

**How to use it.** The Data Safety form asks, per data type: collected? shared?
required or optional? why? encrypted in transit? can a user request deletion?
The table answers exactly those, one row per Play data type. The three sections
after it cover the deletion path, the answers Play treats as sensitive, and what
cannot yet be answered from the code.

**Two standing facts that apply to every row.**

- *Encrypted in transit: yes, everywhere.* Every server call goes over HTTPS:
  Supabase PostgREST / GoTrue / Storage and Realtime (`wss`) from
  `SupabaseConfig.projectUrl` (`lib/config/supabase_config.dart`), Firebase over
  its own TLS channels, Google Maps over `https://maps.googleapis.com`
  (`web/index.html:130`). No plaintext endpoint exists in the app.
- *"Shared" in Play's sense* means data leaving to a third party for that
  party's own purposes. Supabase and Firebase are processors for this app, so
  their rows read "collected, not shared". The one row judged as sharing is
  precise location to Google Maps Platform; see section 2.

## The inventory

| Play category > type | Collected | Shared | Required / optional | Why | In transit | User can delete | Proof |
|---|---|---|---|---|---|---|---|
| Personal info > Name | Yes | No | Required (comes with sign-in); cafe guest name optional | App functionality | Encrypted | Yes | `20260314_init_schema.sql:613-629` copies Google's `full_name` into `users.name`; edited at `lib/ui/pages/User/edit_profile_screen.dart:197`; a cafe guest may type a name into `orders.metadata.customer_name` (`p_customer_name`, `20260915_pos_submit_order.sql`) |
| Personal info > Email address | Yes | No | Required | App functionality, account management | Encrypted | Yes | `20260314_init_schema.sql:616-619`. Never shown to other users: `public_profiles` NULLs email and phone, and `users` SELECT is narrowed to self or a store owner fulfilling that user's order (`20260912_protect_user_contact.sql:105,:150-198`) |
| Personal info > Phone number | Yes | No | Optional | App functionality (delivery contact, store contact) | Encrypted | Yes | `users.phone` from `edit_profile_screen.dart:321`; store contact `lib/Widgets/Froms/add_business_from.dart:1668-1672`; `table_reservations.contact_phone`, owner-only since `20260914_scope_cafe_guest_tables.sql:148-160` (applied) |
| Personal info > User IDs | Yes | No | Required | App functionality | Encrypted | Auth row needs a manual step (section 1) | The Supabase `auth.users` uuid is the app's identity everywhere (`users.id`, `orders.user_id`, `reviews.user_id`) |
| Personal info > Address | Yes | No | Optional (delivery orders only) | App functionality | Encrypted | Blanked; the order row stays | `orders.delivery_address` (`20260314_init_schema.sql:172-185`); split into `delivery_street` / `delivery_area` by `20260916_checkout_server_fee_and_address.sql:156-188` (not applied). Cleared by `delete_my_account` |
| Location > Precise location | Yes, transiently | **Yes - Google Maps Platform** | Optional | App functionality (delivery fee, Near me, store pin) | Encrypted | N/A - not stored | `getCurrentLocation` in `lib/providers/delivery_fee.dart` (~:144-215) calls `location.getLocation()` at default (high) accuracy; `ACCESS_FINE_LOCATION` at `android/app/src/main/AndroidManifest.xml:3`. Sent to the server only as RPC arguments `p_delivery_lat/lng` (`order_repository.dart:653-657`); `orders` has no coordinate column (`order_repository.dart:461-462`), only the derived `delivery_distance_km` |
| Location > Approximate location | No | - | - | - | - | - | No IP or city-level location is derived anywhere. `stores.city` is typed by the owner |
| Photos and videos > Photos | Yes | No | Optional | App functionality | Encrypted | Owner can delete the object; a profile photo is **not** removed by account deletion (warning `profile_photo_not_removed`) | `MediaUploader` at `lib/helpers/media_uploader.dart:705-741`; buckets `profile-images`, `store-images`, `product-images`, `post-media`, all `public = true` (`20260314_init_schema.sql:654-666`) |
| Photos and videos > Videos | Yes | No | Optional (store owners only) | App functionality | Encrypted | As above | Post composer `lib/Widgets/Froms/post_from.dart:398` uploads to `post-media`; `posts.video_url` |
| Messages > Other in-app messages | Yes | No | Optional | App functionality | Encrypted | Own threads and own sent messages, yes; the other party's copy of a shared thread stays | `conversations` / `messages`, participants only (`20260314_init_schema.sql:574-580`). There is no attachment UI: `media_url` is accepted by the RPC (`message_repository.dart:232`) and no screen sets it |
| App activity > Other user-generated content (reviews) | Yes | No | Optional | App functionality, ranking | Encrypted | Yes; the store is re-scored by the existing DELETE triggers | `reviews` (`20260314_init_schema.sql:542-548`). Note a stored **inference**: `reviews.metadata.sentiment.score`, written from the review text, weighted 0 in the formula |
| App activity > Other user-generated content (posts) | Yes | No | Optional (store owners) | App functionality | Encrypted | Kept, with `user_id` set NULL | `20260914_scope_post_writes.sql`; the keep-rule is in `20260921_delete_my_account.sql` |
| App activity > Purchase history | Yes | No | Required to place an order | App functionality | Encrypted | The person is removed; the sale stays with the store | `orders`, `order_items`, `user_orders`, `store_orders` (`20260314_init_schema.sql:523-532`) |
| App activity > App interactions | Yes | No | Optional | App functionality | Encrypted | Yes | `cart_items` (:570), `favorites` (:552), `saved_posts` (:554), `likes` (:558-562) in `20260314_init_schema.sql`, `store_follows` (`20260908_add_store_follows.sql`), `notifications` (:584, own rows only) |
| App activity > In-app search history | No | - | - | - | - | - | Searches go straight to PostgREST; nothing is written server-side and no device key stores them |
| Device or other IDs > Device or other IDs (push token) | **Not today** (designed) | No | Optional | App functionality (notifications) | Encrypted | Planned as an `ON DELETE CASCADE` | `lib/services/push/push_token_repository.dart` holds the contract; the `register_push_token` RPC and the `push_tokens` table **do not exist**, so every call degrades to silence. The token is also cached on the device under `push_token_last` (`push_token_service.dart:99`) |
| Device or other IDs > Device or other IDs (crash reports) | Yes, Android/iOS, when enabled | No (Google as processor) | Required (no in-app opt-out) | Diagnostics | Encrypted | No | `crash_reporting_native.dart:197-202` sets the Supabase auth uuid as the Crashlytics user identifier, and nothing else |
| App info and performance > Crash logs | Yes, Android/iOS, when enabled | No | Required | Diagnostics | Encrypted | No | `crash_reporting_native.dart:39-41` (Android/iOS only; the web build compiles a stub, `crash_reporting.dart:20`). Report text is scrubbed of emails, phone-shaped digit runs, JWTs, bearer tokens and `qr=` / `token=` values (`crash_reporting_rules.dart:38-49`); the `route` key is the route template, never the concrete URL (`:62-70`) |
| App info and performance > Diagnostics, other app performance data | No | - | - | - | - | - | No analytics SDK: `firebase_analytics` is not in `pubspec.yaml`; `AppLogger` writes to the console only |
| Financial info > Payment info | No | - | - | - | - | - | Cash only. `orders.payment_method` is `cash`; the till's `payments` jsonb records method and amount, never an instrument (`20260922_pos_close_tab.sql`) |
| Contacts, Calendar, Health and fitness, Audio, Web browsing, Files and docs, Device email/SMS | No | - | - | - | - | - | No such permission is declared and no such API is called. The manifest asks only for INTERNET, fine/coarse location, WAKE_LOCK, VIBRATE and POST_NOTIFICATIONS (`android/app/src/main/AndroidManifest.xml:1-42`) |

### Where the data goes, party by party

- **Supabase** (project `asafsxkxrogbzjkmajxq`): everything in the table above
  that is stored - identity, profile, orders and addresses, reviews, messages,
  notifications, cart, favourites, cafe tabs, and every uploaded image or video.
  Processor for this app. Not sharing.
- **Google Sign-In, through Supabase GoTrue**: identity flows *from* Google *to*
  us (`signInWithOAuth(OAuthProvider.google)`,
  `lib/services/supabase/auth/auth_service.dart:51-62`). The `google_sign_in`
  package is commented out of `pubspec.yaml`. Google learns that the account
  signed in to this app; that is inherent to OAuth, not an app transfer.
- **Firebase Cloud Messaging**: nothing today. There is no sender and no token
  store, and the device half fails silently.
- **Firebase Crashlytics** (Android/iOS): stack traces, the route template, and
  the auth uuid. Per `CLAUDE.md` it is **not yet enabled for the Android app**,
  so no crash data flows today.
- **Firebase Hosting**: serves the web build; sees ordinary request metadata, no
  app payload.
- **Google Maps Platform**: on web, the browser's coordinates go to the Maps JS
  geocoder under the key in `web/index.html:130`, and Near me renders Google
  tiles. On Android, `package:geocoding` (`address_geocoder_io.dart:31,:55`)
  reaches the platform geocoder. This is the one row declared as **shared**.
- **Firestore is not used for data.** `cloud_firestore` remains in `pubspec.yaml`
  and is imported only for the `Timestamp` type in map codecs
  (`lib/systems/In_store_cart.dart:29`). Firebase Storage appears only in video
  read and cache paths.

### Kept on the device

`SharedPreferences` holds: `selected_language` (`language_provider.dart:8`),
`theme_mode` (`theme_provider.dart:6`), `notification_alert_preferences_v1`
(`notification_provider.dart:121`), `push_token_last`
(`push_token_service.dart:99`), Firebase video-URL cache keys
(`video_cache_service.dart:59-82`), and `marketplace_retry_queue_v1` - which can
hold a pending order's `delivery_address` and `notes`, or an unsent message
(`retry_queue_service.dart`; payload built at `order_repository.dart:139-151`).
Play does not ask about on-device storage, but that last key is personal data at
rest and is listed for completeness.

## 1. Data the user can delete, and how

The path is `/Settings` -> the red band at the foot -> a sheet naming what goes
and what stays, a checkbox, then one red button
(`lib/ui/pages/User/delete_account.dart`, service in `delete_account_data.dart`).
It calls `delete_my_account(p_confirm => true[, p_close_stores => true])`
(`supabase/migrations/20260921_delete_my_account.sql`), and on success the app
signs out unconditionally.

**Removed outright:** `users`, `customers`, `user_roles`, `reviews` (the store is
re-scored), `review_reactions`, `review_likes`, `likes`, `favorites`,
`saved_posts`, `store_follows`, `cart_items`, `notifications`, `user_orders`,
`marketplace_idempotency_keys`, the user's own conversations (messages cascade)
and every message they sent.

**Kept, with the person taken out:** `orders` - the money columns are untouched,
`user_id` goes NULL and `delivery_address` / `notes` are blanked, because the
sale is the store's own record; `posts` with `user_id` NULL;
`deliveries.driver_id`; `table_reservations` with the phone cleared;
`table_orders.user_id`. A store row is kept as a sales record: an owner must pass
`p_close_stores => true`, which sets `is_active = false` and clears the shop's
phone and email, and the call is refused outright while a store has open orders.
Two residues the function reports itself: the profile photo object in
`profile-images` is not deleted (`profile_photo_not_removed`), and the other side
of a chat keeps its copy (`chat_history_one_sided`).

**APPLIED 2026-10-03** (by the CTO in the SQL editor, after the lead fixed a
guard in the file that made every run roll back — commit `d15535bc`). Verified
from the catalogue, not taken on trust:

- `public.delete_my_account(boolean, boolean)` exists, SECURITY DEFINER, owned by
  `postgres`, EXECUTE granted to `authenticated` and **refused to `anon`**. The
  signature carries no user id, so it can only ever delete its own caller.
- `public.account_deletion_requests` exists with RLS on and one read-own policy.

`DeleteAccountService.isAvailable` probes the function with the confirmation
withheld (`delete_account_data.dart:155-165`) and the band is drawn only when
that probe answers (`settings_page.dart:212`). Before this file was applied the
entry point was therefore **not rendered at all** — absent rather than broken,
which is the better of the two failures but still left Play's in-app-deletion
requirement unmet. It renders now.

**The identity row goes too, and so do the photos.** The claim that SQL cannot
remove an `auth.users` row on Supabase is **false on this project**:
`has_table_privilege('postgres', 'auth.users', 'DELETE')` and the same for
`storage.objects` both answer true (checked 2026-10-03). The function runs as
`postgres`, so a deletion finishes in one call — `data.auth_user_deleted` comes
back true, and the `profile-images` and `review-images` objects are removed, which
matters precisely because those buckets are public (section 4). **No edge
function is needed.** If that privilege is ever revoked the function degrades
honestly: it reports `auth_user_deleted: false`, warns
`profile_photo_not_removed`, and leaves the row in `account_deletion_requests`
with `completed_at` NULL as the work list.

Still true, and worth saying on the form: the other side of a chat keeps its own
copy of what was said (`chat_history_one_sided`), and a completed order stays
with the shop with the person removed from it.

## 2. Answers that will be read as sensitive

- **Precise, not approximate, location.** `ACCESS_FINE_LOCATION` is declared and
  `location.getLocation()` uses default (high) accuracy, so the honest answer is
  Precise. What limits it: it is asked for only inside a screen the user is
  looking at (checkout's "Use my location", the store pin, Near me), it is sent
  as an RPC argument and never stored as coordinates, and
  `ACCESS_BACKGROUND_LOCATION` and `FOREGROUND_SERVICE` were **deleted** on
  2026-09-21 for exactly this form, with the reasoning recorded in
  `android/app/src/main/AndroidManifest.xml:5-40`. One caveat to state plainly:
  after a successful fix, `_followDevice` subscribes to `onLocationChanged` so
  the reading can settle; it is foreground-only and cancelled, but it is a
  stream, not a one-shot.
- **Sharing location with Google.** A strict processor reading would let this be
  "collected, not shared". Maps Platform terms are not a pure processor
  arrangement, and under-declaring is the rejection risk, so the row is written
  as shared. The CTO may overrule this with counsel; it is the only judgement
  call in the table.
- **Photos can contain people.** They come from the camera or gallery through
  `image_picker`, are resized to 1600px, then uploaded to buckets that are
  `public = true` with a `Public Read Access` policy for every bucket
  (`20260314_init_schema.sql:654-666`): anyone holding the URL can fetch the
  object. Nothing lets an anonymous reader enumerate a bucket, but that is
  obscurity, not access control. Overwrite and delete were scoped to the
  uploader or the path owner (`20260914_scope_storage_objects.sql`, applied);
  per-folder INSERT scoping is written and **not applied**
  (`20260917_scope_store_folders.sql`), so any signed-in user can still create an
  object in any bucket.
- **Message content.** Chat is text only and readable by the two participants
  (`20260314_init_schema.sql:577-580`). Nothing scans or classifies it, and there
  is no server-side copy outside `messages`.
- **Reviews carry a stored inference.** `reviews.metadata.sentiment.score` is
  derived from the user's own words. It is weighted 0 in the ranking, and no app
  copy claims wording counts.
- **Still open, and worth knowing before signing the form:** `tables` remains
  world-readable including the QR token (fix in the unapplied
  `20260915_pos_submit_order.sql`), and a user can still set their own
  `users.role` (`20260314_init_schema.sql:479`). Neither is a form answer; both
  are access-rule debt on tables that hold personal data.

## 3. Gaps to close before the form is filled

1. ~~**Apply `20260921_delete_my_account.sql`.**~~ **Done 2026-10-03**, and the
   answer to the open question is: `postgres` can delete from both `auth.users`
   and `storage.objects`, so a deletion completes in one call and **no edge
   function is needed**. See section 1. Answer "users can request that their data
   be deleted" as **yes, in the app**.
2. **The push-token store does not exist.** `push_tokens`,
   `register_push_token` and `delete_push_token` are specified in
   `lib/services/push/push_token_repository.dart` and unwritten. Fill the form as
   "Device or other IDs: not collected" **today**; the moment that migration
   ships the answer changes and the form must be re-submitted. The contract
   already forbids device model, advertising id, IP and coordinates in that
   table - keep it that way, or the answer grows.
3. **Crashlytics is not enabled for the Android app** (`CLAUDE.md`, Pending).
   Declaring crash logs as collected is the right forward-looking answer, but
   nothing flows yet. Decide before submitting whether the first APK ships with
   it on.
4. **Cannot be proven from this repo; check in the dashboard.** Which RLS
   policies and grants are actually live (the migrations are the only evidence
   here, and nobody in engineering can run SQL); Supabase's own log retention and
   whether it holds request metadata beyond the tables; the live storage bucket
   visibility; and whether any `auth.users` row still carries a provider token.
   Supabase's and Google's retention periods are not in the code.
5. **Data-retention wording.** The form does not ask for a schedule, but the
   privacy policy it links to must match the "order stays, person removed" rule
   above. Nothing in the repo states a retention period for orders, so the policy
   has to.
6. **Unapplied migrations change two answers.**
   `20260916_checkout_server_fee_and_address.sql` adds `orders.delivery_street` /
   `delivery_area` (a more granular address), and `20260922_pos_close_tab.sql`
   adds the settlement columns (method and amount, still no instrument). Re-read
   this file after either is applied.

---

## 4. Checked against the live database by the lead, 2026-10-03

Four of the unknowns in section 4 above can be answered, because the team lead's
session can run read-only SQL (CLAUDE.md, "No psql"). Read these as the live
state on `asafsxkxrogbzjkmajxq`, not as a claim about the migrations.

- **RLS is on, with policies, on every table that holds personal data.** Checked:
  `users` (4 policies), `stores` (4), `orders` (1), `reviews` (4), `messages` (1),
  `conversations` (1), `notifications` (1), `cart_items` (1), `favorites` (2),
  `tables` (1), `cafe_rounds` (1), `cafe_round_lines` (1), `table_orders` (4),
  `product_options` (2). No table in that list has RLS off, and none has
  `FORCE ROW LEVEL SECURITY` on.
- **⚠️ Six of the seven storage buckets are PUBLIC**, so anything in them is
  readable by anyone holding the URL, with no sign-in: `profile-images`,
  `review-images`, `product-images`, `store-images`, `posts`, `post-media`. Only
  `Myagoraz` is private. **This changes the honest Data Safety answer for Photos:**
  a profile photo, a review photo and a product photo are not merely "collected",
  they are published at a guessable-by-sharing URL. Deleting the row that points
  at a file does not delete the file, so a deleted account's photo can outlive it
  unless the object is deleted too — check `delete_my_account`'s storage arm
  before answering "users can request deletion" for Photos.
- **No bucket has a size limit or a MIME allow-list** (`file_size_limit` and
  `allowed_mime_types` are null on all seven). Not a Data Safety answer, but it is
  the upload-abuse hole next to it: a signed-in account can put any file type of
  any size into a public bucket. Worth a decision before launch.
- **No provider token is stored.** `auth.identities` holds 14 rows and not one
  carries an `access_token` in `identity_data`, so Google's token is not at rest
  in this project. The form needs no row for it.

Still unanswerable from here, as section 4 says: Supabase's own log retention,
Google's retention, and whether request metadata is kept beyond these tables.
Those are dashboard and vendor questions.
