# Team `accounts` - reports

Append-only. The newest entry is at the bottom.

## 2026-09-14 - Team formed: state of the lane
- **Built:** none - baseline
- **Fixed:** none - baseline
- **Planned:** (from CLAUDE.md open items and the baseline read; details and `path:line` in `docs/engineering/teams/accounts.md`, Known issues)
  - `bug` The owner's "Saved by N" count and the list of customers who favourited the store always come back empty. The one exception is the owner's own favourite. `favorites_own` limits SELECT to the favouriting user (20260314_init_schema.sql:551-552), and `observeStoreFavoriteCustomers` (favorite_repository.dart:278-296) filters `store_id` in Dart. This needs a backend policy or RPC first (see Needs from other teams). Then the repository can switch to it, keeping the `public_profiles` read.
  - `risk` Web sign-in always returns to `https://myagoraz.com/auth/callback` (auth_redirect_config.dart:11-18). The live site is myagoraz.web.app, and no build passes `MYAGORAZ_WEB_APP_ORIGIN`. Planned: once the CTO confirms the domain setup, return to the origin the user started on, or pin the define in the release build.
  - `bug` Web sign-in always lands on `/`: the `from` destination is dropped at `/auth/callback` (router.dart:575-579). Planned with the lead: carry `from` through the OAuth round trip and honour it in the callback branch.
  - `bug` The metadata merge falls back to overwriting. If the read fails, edit profile writes `{}` over `users.metadata` (firestore_service.dart:180-195, :221). Also: a shopper save blanks `customers.photo_url` and `name` (Models/customer.dart:24-33; firestore_service.dart:204-212), and a failed photo upload is swallowed while the form reports success (`:169-171`). All three are in platform's `firestore_service.dart`: fix there, or after an OWNERS move.
  - `bug` Every role write re-stamps `users.name`/`photo_url` from Google metadata, so a setup "switch role" reverts a name the user typed (role_repository.dart:85-110). Planned: send name and photo only when the row has none.
  - `bug` Favourite toggle feedback is hard-coded English, shown verbatim on five screens (unified_favorites_provider.dart:149, 203-205, 214, 273-275, 284), and so is the `'Customer'` fallback (favorite_repository.dart:385). Planned: return localisable codes, or read l10n at the call site.
  - `risk` The order and cart streams read the user id non-reactively (streams_providers.dart:379-388, :541-548), so the You tiles could show the previous account after a sign-out and sign-in in one session. Needs a signed-in two-account test before any change.
  - `risk` Performance. Role resolution runs 4 queries per launch with no cache, and `userRoleProvider` repeats them (role_repository.dart:35-40; role_provider.dart:13-19). The favourite streams subscribe to the whole table, and the Favourites page makes one read per favourite (favorite_repository.dart:18-26; streams_providers.dart:860-904).
  - `risk` Role Continue and the setup "switch role" pass through the `/auth/callback` screen for a moment (role_selection_screen.dart:178-188; router.dart:558-561). Needs a visual check. If confirmed, stop invalidating before `go`, or let the redirect own the move.
  - `risk` Dead code that looks live. `helpers/auth_guards.dart` offers route guards that all return null. Seven more files have no importer: `Models/favorite_model.dart`, `Models/favorite_store_model.dart`, `helpers/web_google_signin.dart`, `providers/user_data_provider.dart`, `providers/user_provider.dart`, `ui/Notification/more_screen_state.dart`, `features/onboarding/models/create_store_params.dart`. Also dead: `authStatusProvider`, `customerProfileProvider`, `splashShownProvider`, `UserModel`, and the unused service and repository methods listed in the map. Planned: delete in one batch, which needs the lead for the `/FreeUser` route decision.
  - `risk` The legacy `/FreeUser` `UserProfile` page is reachable by URL only. It draws a permanent "No messages / Loading..." block (user_profile.dart:135, :433-449). Planned: retire it with the route, or redirect it to `/Account`.
  - `risk` Role selection still carries its own copy of the onboarding frame and of `_reviewsToFullStrength` (role_selection_screen.dart:143-154; onboarding_scaffold.dart:84-100). Planned: move 2i/4h onto `OnboardingScaffold`, as presentation only.
  - `risk` The owner's Edit target is inconsistent. The 2g chip and the 4f card open `/EditProfilePage`, but the Settings row opens `/EditStoreProfilePage` (you_page.dart:338-342; account_desktop_rail.dart:199; settings_page.dart:120-122). Awaiting a CTO decision.
  - `proposed feature - needs CTO approval` Revisit the public copy on sign-in and on the 4h value panel. Their comments rely on "follows unapplied", "nothing writes ranking scores" and "helpful term is 0" (sign_in_page.dart:26-37; role_selection_screen.dart:11-20), none of which is true per CLAUDE.md. Any new claim is bound by MARKETING_BRIEF.md.
  - `proposed feature - needs CTO approval` Let a completed shopper open a store. Today there is no reversible role switch after onboarding (you_page.dart:17-19); the only switch is inside the two setup forms.
- **Needs from the lead:**
  - router.dart: carry `from` through the OAuth return (`:254-266`, `:575-579`), and decide whether `/FreeUser` (`:767`) is retired.
  - Strings, en + ar + getter: favourite added (`{name}`), favourite removed (`{name}`), favourite update failed, sign in to manage favourites. For the fallback name, reuse the existing `customer` key: it has both entries and a getter (app_localizations.dart:49, :1980, :4624).
  - OWNERS: move `lib/Data/firestore_service.dart` from platform to accounts. Its only importers are `user_profile_form.dart`, `edit_profile_screen.dart`, `auth_provider.dart` and our dead `favorite_model.dart`, and it holds our profile save path and the only `customers` writer. Also `ui/WebUI/web_Profile.dart` (storefront): nothing imports it, so delete it or give it to accounts. And `providers/features_provider.dart` (platform): nothing imports it; it wraps `FavoriteRepository`.
- **Needs from other teams:**
  - backend -> new migration: let a store owner read `favorites` rows for their own store (`store_id` in stores where `owner_id = auth.uid()`), or a SECURITY DEFINER RPC returning `user_id, created_at` plus `public_profiles` name/photo and a count. Why: Known issue 1. Optionally, a server-side jsonb merge for `users.metadata`, to end the client read-modify-write (Known issue 5).
  - platform -> `Data/firestore_service.dart`: fix Known issues 4, 5 and 6, unless the file moves to accounts.
  - platform -> `helpers/streams_providers.dart`: make `getUserOrders`/`getCart` watch `currentUserIdProvider` (Known issue 9). `getUserInfo`/`getchangeUser` (`:46`, `:55`) are dead.
  - storefront -> `ui/pages/StoerViews/product_text_view.dart`: nothing imports it, and it still has the literal `'Saved by $favoriteCount'` (`:62`). The live `profile_textrow.dart` already uses `arFixCSavedBy`, but it will show 0 until backend lands.
  - commerce -> `helpers/change_notifiiers.dart:21-50`: `UserRoleProvider`/`isChangeUserNotifer` is dead and writes `users.role` only. Delete it when convenient.
  - messaging -> `providers/notification_provider.dart:688`: `currentUserProvider` is dead.
- **Needs from the CTO:**
  - Confirm how web sign-in should resolve its origin. Is myagoraz.com the same Firebase Hosting site as myagoraz.web.app? Which callback URLs are on the Supabase Auth redirect allow-list? Then run one signed-in test starting from myagoraz.web.app.
  - Apply backend's favourites policy migration once it is written.
  - Decide what the owner's "Edit" opens: the person or the storefront.
  - Approve or decline the two proposed features above.
- **Files touched:** `docs/engineering/teams/accounts.md`, `docs/engineering/reports/accounts.md`
- **Verified:**
  - Ran `bash tool/check_team_ownership.sh accounts` (42 files) and read all 42. For the large screens: declarations, providers, navigation and the save/sign-in paths.
  - Traced the three flows hop by hop.
  - Resolved every file's importers by path (`import`/`export` lines). No basename clashes among our files, but two declared-name clashes are noted.
  - Grepped usage of every provider and public repository/service method.
  - l10n: all 159 keys the 15 UI files reference exist in both the en and ar maps. `authErrorMessage` reads `'authError'`, present at app_localizations.dart:735 and :2738.
  - Read the RLS for `users`, `customers`, `favorites`, `user_roles` and `public_profiles`, and the signup trigger, in `supabase/migrations`.
  - Checked `git status` for our files (8 with uncommitted presentation/l10n edits).
- **Not verified:** runtime behaviour of any flow; visual rendering; whether web OAuth completes from myagoraz.web.app; the `/auth/callback` flash; whether realtime `favorites` streams behave as the RLS reading implies on the live project; the stale-account risk in Known issue 9. No analyze, build, test or SQL was run.

## 2026-09-14 - Fix pass batch 2: profile save, "Saved by N", role write, web sign-in return, favourite messages
- **Built:** none
- **Fixed:**
  - **Profile save** (`Data/firestore_service.dart`):
    - `users.metadata` is read and merged only when the caller adds keys or sets the completion flag; edit profile leaves the column out entirely. A failed read now fails the save instead of overwriting the column.
    - `customers` is written through the new `CustomerRepository.upsertCustomerFields`, which sends only supplied fields, so a save without a photo no longer blanks `photo_url` or writes `name: ''`.
    - The photo uploads before any write; a failure throws `ProfilePhotoUploadException` and the screens show `profilePhotoUploadFailed`.
  - **"Saved by N" and the owner's customer list** query favourites by `store_id` on the server, refreshed by a realtime channel (a filtered `.stream()` would miss deletes without `REPLICA IDENTITY FULL`). Names still via `public_profiles`. Works fully once backend's favourites migration is applied.
  - **Choosing a role again re-stamped the name** from Google. `setUserRole` now fills `name` / `photo_url` only when the stored value is empty; if the read fails it sends neither.
  - **Web sign-in returned to `myagoraz.com`** regardless of start. `webReturnOrigin` returns the current origin when it is a known app origin (`myagoraz.com`, `myagoraz.web.app`, `myagoraz.firebaseapp.com`, loopback), else `myagoraz.com`.
  - **Web sign-in always landed on `/`.** `from` now travels through the OAuth round trip (`SignInPage` -> `AuthNotifier` -> `SupabaseAuthService` -> `googleOAuthRedirectTo`) and is honoured by the `/auth/callback` branch, filtered by `AuthRedirectConfig.safeInAppPath` (relative in-app paths only). This batch held `router.dart` for that hand-off.
  - **Favourite feedback was hard-coded English**; it now reads localised strings (6 new keys) and uses a name-less sentence when no name is known.
- **Planned:** `bug` a brand-new guest signing in with `from` still lands on `/` after onboarding (needs a router decision). Dead code noted, not deleted: `FirestoreService.clearProfileCompleted` (same replace-the-column bug), `CustomerRepository.upsertCustomer`, `FavoriteRepository.getStoreFavoriteCount`.
- **Needs from the lead:** 7 strings (added 2026-09-14). The `/SignInPage` branch's `from` was not filtered: **fixed by the lead** - `_resolvedAuthenticatedLocation` now applies `safeInAppPath` for both callers.
- **Needs from other teams:** pos -> return a guest to their table through `signInLocation(from: ...)` (brief sent). backend -> optional `REPLICA IDENTITY FULL` on `favorites`.
- **Needs from the CTO:**
  - Apply `20260914_store_owner_reads_favorites.sql`.
  - Supabase Auth -> URL Configuration -> Redirect URLs, add: `https://myagoraz.com/auth/callback`, `https://myagoraz.com/auth/callback?**`, `https://myagoraz.web.app/auth/callback`, `https://myagoraz.web.app/auth/callback?**`, `http://localhost:*/auth/callback`, `http://localhost:*/auth/callback?**`. Either add the two `myagoraz.firebaseapp.com` forms too, or say to drop that origin.
  - One signed-in web test from `myagoraz.web.app` starting on a protected page such as `/FavoritePage`.
- **Files touched:** `Data/firestore_service.dart`, `customer_repository.dart`, `User/edit_profile_screen.dart`, `Widgets/Froms/user_profile_form.dart`, `features/roles/role_repository.dart`, `favorite_repository.dart`, `auth/auth_redirect_config.dart`, `auth/auth_service.dart`, `providers/auth_provider.dart`, `Widgets/Froms/sign_in_page.dart`, `helpers/router.dart`, `providers/unified_favorites_provider.dart`
- **Verified:** team parse check (12 files) and invisible-character scan clean; supabase 2.10.2 stream and channel APIs read. Lead reviewed the profile-save, customer and role diffs, and confirmed `getUserById` rethrows and `updateUser` omits a null metadata. **Not verified:** the OAuth round trip with `?from=`, the favourites channel live, rendering; analyze runs at batch end.

## 2026-09-15 — Open a store (feature 15), owner edit labels, sign-in and role copy proposal (feature 16)
- **Built:**
  - **A shopper can open a store** (CTO feature 15). "Open a store" appears on 2g (in the Business row's slot in the settings band), at the foot of the 4f rail (in `_BusinessSwitch`'s slot, with a caption) and in `/Settings` (above Sign out). It shows only when `youCanOpenStoreProvider` (`you_data.dart`) is true: `completedCustomer` and no `stores` row. Tapping it opens a confirmation, then runs `confirmAndOpenStore` (`you_sections.dart`).
  - **How ownership is stored.** Two tables, plus the store row. `user_roles.role` wins; `users.role` counts only when the matching profile row exists (`RoleRepository.fetchUserOnboardingProfile`). "Owner" means role `store_owner` plus a `stores` row with `owner_id` = the user (`onboardingStateProvider`). At first run, role selection calls `RoleRepository.setUserRole('store_owner')` (both tables), the router holds the account on `/onboarding/business-setup`, and merchant's `AddBusiness._handleProcess` creates the store, refreshes the profile and asserts `store_owner` plus a store.
  - **Reuse, not a second path.** `confirmAndOpenStore` calls `AuthNotifier.switchRole(true)`, which goes `FirestoreService.changeUser` → `RoleRepository.setUserRole` and refreshes the onboarding profile. That is the call the setup form's "Not a business owner?" link already makes with `false`. The account then reads `needsStoreProfileSetup`, and the router's existing redirect takes it to the same `StoreSetupScreen` → `AddBusiness(isOnboarding: true)`. On success, `onboardingStateProvider` becomes `completedStoreOwner`. Both shells' tab 4 and `OwnerStorefrontPage` watch it, so the owner tabs appear without a re-login. `StoreSetupScreen` now listens for that transition and invalidates `appStoreStreamProvider`, the source stream. It does this from a listener because the router leaves the route on that same transition, and `AddBusiness` skips `onComplete` once it is unmounted.
  - **What is kept.** Nothing touches orders, favourites, cart, the `customers` row or `users.metadata`, all keyed on the user id. `setUserRole` fills `users.name`/`photo_url` only when they are empty.
  - **Cancel.** The setup form's existing "Not a business owner?" link calls `switchRole(false)`. With the `customers` row still in place the account resolves to `completedCustomer`, and the router sends it to `/`.
  - **If the role write fails,** a snackbar shows (`storeSetupSwitchFailed`) and the profile is re-read, because `setUserRole` writes two tables and one may have landed.
  - **RLS/RPC: no backend change needed.**
    - `user_roles`: insert and update own row (`20260318_fix_auth_role_persistence.sql` :36-56), with `role IN ('customer','store_owner')` (:6).
    - `users`: insert and update own row (`20260314_init_schema.sql` :476-479).
    - `stores`: insert with `auth.uid()::text = owner_id` (:495-496); delete own, for `AddBusiness`'s rollback (:499-500).
    - The store photo uploads after the row exists, so the `20260914_scope_storage_objects.sql` owner check (:105-134) passes.
    - No trigger, policy or function reads `users.role`/`user_roles.role` before a store write (grep of `supabase/migrations` for `store_owner`, `user_roles`, triggers).
  - **No router change.** The existing redirect already routes `needsStoreProfileSetup` to setup, and `completedCustomer` to `/`.
  - **Owner edit labels** (CTO decision, 2026-09-15):
    - 2g's card: a shopper keeps the single "Edit" chip. An owner gets "Edit store" (`/EditStoreProfilePage`) and "Edit personal details" (`/EditProfilePage`) as two chips in a `Wrap` under the identity.
    - 4f's card: a shopper's card still opens the person. An owner's card is not a tap target and carries two `_ProfileEditLink`s instead.
    - `/Settings`: an owner sees both rows. A shopper keeps "Edit profile" → `/EditProfilePage`.
- **Fixed:** Known issue 13. An owner's "Edit" opened the person from the 2g chip and the 4f card, but the storefront from the Settings row, under the same "Edit profile" label. Each action is now named for the form it opens.
- **Planned:**
  - Signed-in test of the three paths: open → create → owner tabs; open → "Not a business owner?" → shopper again; open → close the app mid-setup.
  - **Risk.** An account that abandons setup stays `store_owner` with no store. The router then holds every route on store setup (the first-run behaviour, now reachable by an established shopper) until they finish or tap "Not a business owner?". Orders and cart are unreachable meanwhile. The merchant diff below makes the way back more visible.
  - **Risk, failure path.** `switchRole` can fail after `setUserRole` has already written `user_roles` (for example, the legacy `updateUserRole` throws). Then the "could not switch" snackbar shows while the profile re-read resolves to `needsStoreProfileSetup`, and the router takes the user into store setup anyway. The message contradicts the screen. It is not built around; the signed-in test should cover it.
  - Dead code: see Needs from the lead.
- **Needs from the lead:**
  - Strings (6), not added:

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `youOpenStoreAction` | get | Open a store | افتح متجراً | you_page.dart `_YouSettings`; settings_page.dart `_SettingsBody`; web/account_desktop_rail.dart `_OpenStoreSwitch`; you_sections.dart `confirmAndOpenStore` (dialog button) |
    | `youOpenStoreCaption` | get | Sell from this account. Your orders and favourites stay. | ابدأ البيع من هذا الحساب. تبقى طلباتك ومفضلتك كما هي. | web/account_desktop_rail.dart `_OpenStoreSwitch` (202 px, 3 lines, so kept near `accountBusinessCaption`'s length) |
    | `youOpenStoreConfirmTitle` | get | Open a store? | هل تريد فتح متجر؟ | you_sections.dart `confirmAndOpenStore` |
    | `youOpenStoreConfirmBody` | get | Next you set up your store: its name, category, photo, address, map pin and opening hours. Your orders, favourites and profile stay on this account. Until the store is created, you can go back to shopping from the setup page. | ستُعدّ متجرك في الخطوة التالية: اسمه وتصنيفه وصورته وعنوانه وموقعه على الخريطة وساعات العمل. تبقى طلباتك ومفضلتك وملفك الشخصي على هذا الحساب. وما دام المتجر لم يُنشأ بعد، يمكنك العودة إلى التسوق من صفحة الإعداد. | you_sections.dart `confirmAndOpenStore` |
    | `youEditStoreAction` | get | Edit store | تعديل المتجر | you_page.dart `_YouProfileCard`; settings_page.dart `_SettingsBody`; web/account_desktop_rail.dart `_ProfileCard` |
    | `youEditPersonalAction` | get | Edit personal details | تعديل البيانات الشخصية | you_page.dart `_YouProfileCard`; settings_page.dart `_SettingsBody`; web/account_desktop_rail.dart `_ProfileCard` |

    Reused: `youEditAction`, `editProfile`, `cancel`, `storeSetupSwitchFailed`.
  - **Delete 8 dead files (README rule 11).** My `rm` was refused by the permission system. All are proven dead: a grep of `lib/` for each basename and each declared class/provider (`WebGoogleSignIn`, `AuthProtectedScreen`, `RoleAwareScreen`, `FavoriteStoreModel`, `MoreScreenState`, `userDataProvider`) finds only the file itself. The files are `lib/helpers/web_google_signin.dart`, `lib/helpers/auth_guards.dart`, `lib/providers/user_data_provider.dart`, `lib/providers/user_provider.dart`, `lib/Models/favorite_model.dart`, `lib/Models/favorite_store_model.dart`, `lib/features/onboarding/models/create_store_params.dart`, `lib/ui/Notification/more_screen_state.dart`. Then drop OWNERS lines 205, 213, 214, 220, 221, 228, 229 (`create_store_params.dart` is covered by the `lib/features/onboarding/` directory entry). Deleting `web_google_signin.dart` removes the last importer of `google_sign_in` (platform's report).
  - OWNERS: the gate reports `lib/Models/comment_model.dart`, `lib/Models/like_model.dart` and `lib/Models/top_rank.dart` UNOWNED. They are not accounts files and appeared during this batch from other sessions.
  - Router: none.
- **Needs from other teams:**
  - merchant → `lib/Widgets/Froms/add_business_from.dart` `_buildOnboarding`. Optional; the feature works without it. For an account that already has a shopper profile, "Step 2 of 2" is untrue, and the only way back is the small footer link. Add a back arrow to the existing switch-back dialog:
    ```diff
       Widget _buildOnboarding() {
    +    // A shopper who chose "Open a store" already has a customer profile:
    +    // this is not step 2 of first run, and back is the switch-back dialog.
    +    final bool fromShopperAccount = ref
    +            .watch(authUserStateProvider)
    +            .valueOrNull
    +            ?.profile
    +            ?.hasCustomerProfile ??
    +        false;
         return OnboardingScaffold(
           title: ref.l((l) => l.storeSetupTitle),
           subtitle: ref.l((l) => l.storeSetupSubtitle),
    -      stepLabel: ref.l((l) => l.step2of2),
    -      stepProgress: 1,
    +      stepLabel: fromShopperAccount ? null : ref.l((l) => l.step2of2),
    +      stepProgress: fromShopperAccount ? null : 1,
    +      onBack: fromShopperAccount && !_isProcessing
    +          ? () => _handleSwitchRole(context)
    +          : null,
           footer: _buildOnboardingFooter(),
    ```
  - backend: none.
- **Needs from the CTO:**
  - **Feature 16, proposal only, no string changed.** Every sentence on sign-in (`sign_in_page.dart`), the auth callback, role selection (2i/4h and the value panel), customer setup, and store setup's header and footer was checked against CLAUDE.md, the code and MARKETING_BRIEF.md §8. Rows with a problem:

    | getter | current en | current ar | problem | proposed en | proposed ar |
    |---|---|---|---|---|---|
    | `roleSwitchLaterBody` | You can switch later. This just decides what you see first. | يمكنك التبديل لاحقاً. هذا يحدد فقط ما تراه أولاً. | Not true. The choice sets the account type, the setup form and what tab 4 opens. Only a shopper can change later (feature 15); an owner has no way back once the store exists. Ship with feature 15 | Shoppers can open a store later from their account. Store owners set up their store next. | يمكن للمتسوق أن يفتح متجراً لاحقاً من حسابه. أما صاحب المتجر فيُعدّ متجره في الخطوة التالية. |
    | `signInCanOrder` | Place an order and follow it from confirmed to delivered. | اطلب ما تريد وتابع طلبك من التأكيد حتى التسليم. | "Follow it" reads as live tracking, which M-16 bars. What ships is a status the store sets, and pickup orders are not "delivered" | Place an order and see its status change as the store handles it. | اطلب ما تريد وشاهد حالة طلبك تتغير بينما يجهّزه المتجر. |
    | `signInWhyBody` | Sign in with Google to place orders, write reviews, and follow the stores you care about. | سجّل الدخول باستخدام Google لتطلب من المتاجر، وتكتب مراجعات، وتتابع المتاجر التي تهمك. | Following has not passed its signed-in test (founder decision 3; STATUS §1.5). "with Google" repeats the button | Sign in to place orders and write reviews. (Restore the follow clause after the test passes.) | سجّل الدخول لتطلب من المتاجر وتكتب مراجعات. |
    | `signInCanFollow` | Follow a store and its posts arrive in your feed. | تابع متجراً لتصل منشوراته إلى موجزك. | Same test gate. Followed posts show in the Following tab, not the whole feed. Hide the row until the test passes, then use | Follow a store to see its posts under Following. | تابع متجراً لترى منشوراته في «أتابعها». |
    | `roleShopBody` | See the ranking of local stores, follow the ones you like, order delivery or pick up in store. | تابع ترتيب المتاجر القريبة، وتابع ما يعجبك منها، واطلب توصيلاً أو استلم من المتجر. | The Arabic says "nearby" stores, but the board is not location-scoped (founder decision 7); "تابع" is used in two senses; the follow clause has the same test gate | See local stores ranked by their reviews, and order delivery or pick up in store. | شاهد المتاجر المحلية مرتّبة حسب مراجعاتها، واطلب توصيلاً أو استلم من المتجر. |
    | `roleNextForShopper` | Next: your name, phone number, and a photo if you want one. | التالي: اسمك ورقم هاتفك وصورة إن أردت. | Implies the phone is required and omits city and categories. The form requires only the name (`customerSetupSubtitle`) | Next: your name. Phone, city, photo and what you shop for are optional. | التالي: اسمك. أما الهاتف والمدينة والصورة وما تتسوّقه فاختيارية. |
    | `roleNextForStore` | Next: your business name, where to find you, and opening hours. | التالي: اسم متجرك وموقعه وساعات العمل. | Omits three things `_handleProcess` refuses to save without: category, photo and map pin | Next: your store's name, category, photo, address, map pin and opening hours. | التالي: اسم متجرك وتصنيفه وصورته وعنوانه وموقعه على الخريطة وساعات العمل. |
    | `customerSetupSwitchBody` | You will set your store up next instead of your shopper profile. You can switch back later. | ستُعدّ متجرك بعد ذلك بدلاً من ملف المتسوق. يمكنك الرجوع لاحقاً. | "Switch back later" holds only until the store is created | You will set up your store next instead of your shopper profile. Until the store is created, you can switch back from the setup page. | ستُعدّ متجرك بعد ذلك بدلاً من ملف المتسوق. ويمكنك الرجوع من صفحة الإعداد ما دام المتجر لم يُنشأ بعد. |
    | `notBusinessOwner` (merchant screen) | Not a business owner? Switch profile | لست صاحب عمل؟ تبديل الملف الشخصي | "Switch profile" names nothing the reader has seen, and reads oddly to a shopper who just chose "Open a store" | Not opening a store? Go back to shopping | لن تفتح متجراً؟ عُد إلى التسوق |
    | `switchToShopper` (merchant screen) | Switch to Shopper? | التبديل إلى متسوق؟ | Title case, and "Shopper" as an account type | Go back to shopping? | العودة إلى التسوق؟ |
    | `switchToShopperDesc` (merchant screen) | This will update your account type to Customer. | سيؤدي هذا إلى تحديث نوع حسابك إلى عميل. | "Customer" appears nowhere else in onboarding, and the line does not say what is lost (nothing: no store exists yet) | You'll be a shopper again. No store is created. | ستعود متسوقاً، ولن يُنشأ أي متجر. |
    | `continueWithGoogle` | Continue with Google | المتابعة باستخدام جوجل | The Arabic transliterates the brand, while the line under it and every other Arabic string write "Google" | (unchanged) | المتابعة باستخدام Google |
    | `authError` | Auth Error: {error} | خطأ في المصادقة: {error} | Developer wording on the callback page. Showing the raw error is behaviour and stays | Sign-in failed: {error} | تعذّر تسجيل الدخول: {error} |
    | `welcomeTitle` | Welcome to MyAgoraz | أهلاً بك في MyAgoraz | Brand spelling is unsettled (MARKETING_BRIEF §9.1); the value panel beside it prints "myagoraz" | Decision: pick the public name first | — |

    - **Checked, no change:** `signInCanReview`, `signInGoogleOnlyNote`, `openingGoogleSignIn`, `googleSignInOpenFailed`, `privacyPolicy`; the callback's `signingYouIn`, `finishingYourAccountSetup`, `preparingYourAccount`, `pleaseWaitWhileWeConfirmYourGoogleSession`, `signInCouldNotBeCompleted`, `signedInButCouldNotLoadSavedAccountDataYet`, `couldNotFinishLoadingYourAccountAfterGoogleSignIn`, `googleSignInDidNotFinishInTimePleaseTryAgain`; `roleWhichSideTitle`, `roleRunStoreTitle/Body`, `roleShopTitle`, `roleStoreGetsRank/Orders`, `roleShopGetsBoard/Nearby`, `roleContinue*`, `roleChooseOneHint`, `rolePreparing*`, `roleVerifyFailed*`, `roleWelcomeBack*`, `roleSaveFailedTitle`, `step1of2`; `roleValueHeadline`, `roleValueBody` (ratings weighted by count, plus recency), `roleValueReviewsLabel` (9, derived from the formula), `roleValueRtlLabel`; the other `customerSetup*` strings; `storeSetupTitle/Subtitle/Footnote/Section*Note` (the server scores every active store with a category, `20260912_refresh_top_ranks.sql` :78-96).
    - `roleValueBody` can add "and which reviews shoppers found helpful" once a helpful vote is shown to move a score signed-in.
    - **MARKETING_BRIEF.md is stale against CLAUDE.md.** It says sentiment is live, the helpful term is inert, and no scores are written in production. CLAUDE.md says pg_cron writes scores and no scorer applies sentiment. It needs a refresh before it can govern copy.
    - The HONESTY comments in `sign_in_page.dart` and `role_selection_screen.dart` repeat that stale rationale. Refresh them with the approved copy.
- **Files touched:** `lib/ui/pages/User/you_data.dart`, `lib/ui/pages/User/you_sections.dart`, `lib/ui/pages/User/you_page.dart`, `lib/ui/pages/User/settings_page.dart`, `lib/ui/pages/User/web/account_desktop_rail.dart`, `lib/features/stores/store_setup/store_setup_screen.dart`, `docs/engineering/teams/accounts.md`, `docs/engineering/reports/accounts.md`. Nothing deleted (refused, see above). `OWNERS` unchanged.
- **Verified:** `bash tool/team_verify.sh --team accounts` on the 6 Dart files:
  - `ok    every file is accounts's`
  - `ok    6 Dart file(s) parse`
  - `ok    invisible characters: 6/6 files add none`
  - `FAIL  missing string getter` ×6: `youEditPersonalAction`, `youEditStoreAction`, `youOpenStoreAction`, `youOpenStoreCaption`, `youOpenStoreConfirmBody`, `youOpenStoreConfirmTitle`. These are exactly the 6 requested above.
  - `ok    strings: 80 uses checked against 1552 AppLocalizations members, 6 missing`
  - `ok    l10n: keys en 1564 -> 1568, ar 1608 -> 1612; Arabic characters 30451 -> 30620 (+169); parity en-only 11 -> 11, ar-only 55 -> 55`. This is another session's concurrent edit; accounts did not touch `app_localizations.dart`.
  - `FAIL  UNOWNED: lib/Models/comment_model.dart`, `FAIL  UNOWNED: lib/Models/like_model.dart`, `FAIL  UNOWNED: lib/Models/top_rank.dart`. Not accounts files. The gate was re-run after the dialog `scrollable` fix with the same result.
  - **Also verified:** the RLS and trigger reads cited above; the router redirect branches for `needsStoreProfileSetup`/`completedCustomer`/`completedStoreOwner`; `AddBusiness._handleProcess`'s role assertion; the importer greps for the dead files.
- **Not verified:** anything at runtime. That covers the role switch and setup round trip, the tab switch without re-login, the cancel and abandon paths, and the partial role-write failure. Also not verified: rendering of the owner chips at 320 and in Arabic, the rail links and the dialog, and type errors or imports (no analyze).

## 2026-09-17 — Fix pass C: the return path survives onboarding, an abandoned "Open a store" can be resumed
- **Built:**
  - **The return path is carried through every onboarding step** as `?from=`, in the URL. The web OAuth round trip reloads the page, and the callback page may never mount when the profile resolves quickly, so in-memory state would be lost. Each step is a redirect or a `go`, and all of them now pass `from` on. The path: `/SignInPage?from=` (mobile) or `/auth/callback?from=` (web) -> `/onboarding/role-selection?from=` -> `/onboarding/customer-setup?from=` -> the page itself. Only the sanitiser that already exists decides what is safe: `AuthRedirectConfig.safeInAppPath`, which now also rejects `/onboarding/*`, so a step can never be a return target (no loops).
  - `AuthRedirectConfig.withReturnPath(path, returnPath)` adds `?from=` when the path is safe and not `/`. `AuthRedirectConfig.returnPathOf(uri)` gives the `from` of a sign-in, callback or onboarding URL, and for any other route the route itself. The router hunks below and the two screens share both.
  - Role selection's `_handleContinue` passes the `from` it arrived with to the setup route it opens. `CustomerSetupScreen.onComplete` goes to `from ?? '/'`. The router's bounce off `/onboarding/*` for a completed shopper (hunk 3) goes to the same place, whichever runs first.
  - **Store owners (decision + recommendation):** a new owner still goes to store setup first. `from` is carried to `/onboarding/business-setup`, so tapping "Not a business owner?" there still returns the guest to their page. But **finishing store setup lands on `/`**: `StoreSetupScreen.onComplete` and the router's `completedStoreOwner` bounce are unchanged. Recommendation: keep it that way. A pre-sign-in page is a shopper's page (cart, checkout, a store action). An account that has just created a store needs its Business tab, and the owner's `/` shows that tab.
  - **Resumable "Open a store".** `onboardingStateProvider` returns `completedCustomer` when the role is `store_owner` with no store *and* a `customers` row, which can only be a shopper part-way through feature 15. First run has no `customers` row and still reads `needsStoreProfileSetup`, so it is held as before. Existing owners have a store row and are unaffected. The enum is unchanged, so no exhaustive switch in the shells, router or `you_page.dart` breaks.
  - New `storeSetupPendingProvider` (onboarding_providers.dart) flags that case. The router lets it onto `/onboarding/business-setup` (hunk 3). "Open a store" in 2g `_YouSettings`, `/Settings` and the 4f `_OpenStoreSwitch` reads "Continue store setup" for it, and the rail caption changes too. `confirmAndOpenStore` then goes straight to setup with no dialog and no second role write. Cancel ("Not a business owner?" -> `switchRole(false)` -> `go('/onboarding/customer-setup')`) is bounced to `/` by the `completedCustomer` case.
  - `youCanOpenStoreProvider` is unchanged and already covers the pending account (`completedCustomer`, no store).
- **Fixed:**
  - STATUS §3 "A brand-new guest signing in with a return path lands on `/` after onboarding": **fixed pending router hunks 1-3; keep it open in STATUS until they land.** **Cause:** every redirect into or between onboarding steps dropped the query. That covers the loading redirect to a bare `/auth/callback`, `_resolvedAuthenticatedLocation`'s `needs*` cases, the else-branch `needs*` redirects, role selection's hard-coded `go`, and shopper setup's `go('/')` and the router's bounce to `/`. **Fix:** as above. This needs the router hunks.
  - STATUS §3 "An account that abandons 'Open a store' mid-setup is held on store setup": **fixed pending router hunk 3; keep it open in STATUS until it lands.** **Cause:** the step derivation read `store_owner` with no store as `needsStoreProfileSetup`, the first-run hold. **Fix:** as above. The router hunk is needed so the shopper can reach setup at all (see the warning under Needs from the lead).
  - Side effect of hunk 2, worth knowing: a signed-in cold open of a protected URL (e.g. `/UserOrders`) used to go loading -> `/auth/callback` -> `/`. It now returns to that URL. The same holds after the error page's retry.
- **Planned:**
  - Signed-in tests, all at once. (a) Web, a guest on `/CartPage` -> Google as a new account -> Shop -> shopper setup -> should land on `/CartPage`. (b) The same on Android. (c) A new account choosing Run a store -> store setup -> `/`. (d) A shopper taps Open a store, leaves via browser back or closes the app, and should get the shopper shell with "Continue store setup" -> resume -> create -> owner tabs. (e) Resume -> "Not a business owner?" -> `/` with "Continue store setup" gone.
  - Carry `from` through shopper setup's own "switch to business" link (`user_profile_form.dart` `_handleSwitchRole`, which goes to `business-setup?refresh=`). Low value, because owners do not return; not done.
- **Needs from the lead:**
  - **Strings (2):**

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `youResumeStoreAction` | get | Continue store setup | أكمل إعداد متجرك | you_page.dart `_YouSettings`; settings_page.dart `_SettingsBody`; web/account_desktop_rail.dart `_OpenStoreSwitch` |
    | `youResumeStoreCaption` | get | Your store isn't created yet. Your orders and favourites stay. | لم يُنشأ متجرك بعد. تبقى طلباتك ومفضلتك كما هي. | web/account_desktop_rail.dart `_OpenStoreSwitch` (the 202 px rail, max 3 lines, about as long as `youOpenStoreCaption`) |

  - **`lib/helpers/router.dart`, three hunks.**
    - ⚠️ **`onboarding_providers.dart` and hunk 3 are one atomic unit: ship both or neither.** Without hunk 3, a shopper who taps "Open a store" now reads `completedCustomer`, and the router's existing bounce sends `/onboarding/business-setup` to `/`, so feature 15 breaks. Without `onboarding_providers.dart`, hunk 3 does not compile, because it references `storeSetupPendingProvider`.
    - **The return path needs all three hunks, not just one.** Hunk 1 carries `from` through the sign-in and callback resolutions. Hunk 2 carries it across the loading hop to `/auth/callback`: on mobile the OAuth redirect has no `from` (`googleOAuthRedirectTo` returns the bare `mobileCallbackUri`), so this hop is the only carrier from `/SignInPage?from=`. Hunk 3 carries it between steps and lands the finished shopper on it. `AuthRedirectConfig` and `onboarding_providers.dart` are already imported. The `isLoggingIn` and `isAuthCallback` branches need no edit: they already go through `_resolvedAuthenticatedLocation` (hunk 1).

    Hunk 1, `_resolvedAuthenticatedLocation`:
    ```dart
    // old
        case AppOnboardingStep.needsRoleSelection:
          return '/onboarding/role-selection';
        case AppOnboardingStep.needsCustomerProfileSetup:
          return '/onboarding/customer-setup';
        case AppOnboardingStep.needsStoreProfileSetup:
          return '/onboarding/business-setup';
        case AppOnboardingStep.completedStoreOwner:
        case AppOnboardingStep.completedCustomer:
          return isSafeDestination ? normalizedFrom : '/';
        case AppOnboardingStep.loading:
          return '/auth/callback';
    // new
        // Onboarding hands `from` on to its next step, so a new account ends
        // on the page it signed in from (fix pass C).
        case AppOnboardingStep.needsRoleSelection:
          return AuthRedirectConfig.withReturnPath(
              '/onboarding/role-selection', normalizedFrom);
        case AppOnboardingStep.needsCustomerProfileSetup:
          return AuthRedirectConfig.withReturnPath(
              '/onboarding/customer-setup', normalizedFrom);
        case AppOnboardingStep.needsStoreProfileSetup:
          return AuthRedirectConfig.withReturnPath(
              '/onboarding/business-setup', normalizedFrom);
        case AppOnboardingStep.completedStoreOwner:
        case AppOnboardingStep.completedCustomer:
          return isSafeDestination ? normalizedFrom : '/';
        case AppOnboardingStep.loading:
          return AuthRedirectConfig.withReturnPath(
              '/auth/callback', normalizedFrom);
    ```

    Hunk 2, the loading and error branches in `redirect`:
    ```dart
    // old
          } else if (onboarding == AppOnboardingStep.loading) {
            if (hasSession && !isAuthCallback) {
              scheduleRedirect('/auth/callback', 'awaiting_onboarding_resolution');
            }
          } else if (onboarding == AppOnboardingStep.error) {
            if (hasSession && !isAuthCallback && !isLoggingIn) {
              scheduleRedirect('/auth/callback', 'onboarding_resolution_error');
            }
    // new
          } else if (onboarding == AppOnboardingStep.loading) {
            if (hasSession && !isAuthCallback) {
              scheduleRedirect(
                AuthRedirectConfig.withReturnPath(
                  '/auth/callback',
                  AuthRedirectConfig.returnPathOf(state.uri),
                ),
                'awaiting_onboarding_resolution',
              );
            }
          } else if (onboarding == AppOnboardingStep.error) {
            if (hasSession && !isAuthCallback && !isLoggingIn) {
              scheduleRedirect(
                AuthRedirectConfig.withReturnPath(
                  '/auth/callback',
                  AuthRedirectConfig.returnPathOf(state.uri),
                ),
                'onboarding_resolution_error',
              );
            }
    ```

    Hunk 3, the else-branch `switch (onboarding)`: the three `needs*` cases and `completedCustomer`. `completedStoreOwner` is unchanged.
    ```dart
    // old
              case AppOnboardingStep.needsRoleSelection:
                if (currentPath != '/onboarding/role-selection') {
                  scheduleRedirect(
                    '/onboarding/role-selection',
                    'role_selection_required',
                  );
                }
                break;
              case AppOnboardingStep.needsCustomerProfileSetup:
                if (currentPath != '/onboarding/customer-setup') {
                  scheduleRedirect(
                    '/onboarding/customer-setup',
                    'customer_setup_required',
                  );
                }
                break;
              case AppOnboardingStep.needsStoreProfileSetup:
                if (currentPath != '/onboarding/business-setup') {
                  scheduleRedirect(
                    '/onboarding/business-setup',
                    'store_setup_required',
                  );
                }
                break;
    // new
              case AppOnboardingStep.needsRoleSelection:
                if (currentPath != '/onboarding/role-selection') {
                  scheduleRedirect(
                    AuthRedirectConfig.withReturnPath(
                      '/onboarding/role-selection',
                      AuthRedirectConfig.returnPathOf(state.uri),
                    ),
                    'role_selection_required',
                  );
                }
                break;
              case AppOnboardingStep.needsCustomerProfileSetup:
                if (currentPath != '/onboarding/customer-setup') {
                  scheduleRedirect(
                    AuthRedirectConfig.withReturnPath(
                      '/onboarding/customer-setup',
                      AuthRedirectConfig.returnPathOf(state.uri),
                    ),
                    'customer_setup_required',
                  );
                }
                break;
              case AppOnboardingStep.needsStoreProfileSetup:
                if (currentPath != '/onboarding/business-setup') {
                  scheduleRedirect(
                    AuthRedirectConfig.withReturnPath(
                      '/onboarding/business-setup',
                      AuthRedirectConfig.returnPathOf(state.uri),
                    ),
                    'store_setup_required',
                  );
                }
                break;
    ```
    ```dart
    // old
              case AppOnboardingStep.completedCustomer:
                if (currentPath == '/Dashboard' ||
                    currentPath.startsWith('/onboarding/')) {
                  scheduleRedirect('/', 'completed_customer_blocked_from_setup');
                }
                break;
    // new
              case AppOnboardingStep.completedCustomer:
                // A shopper part-way through "Open a store" may be on store
                // setup; they are no longer held there (fix pass C).
                if (currentPath == '/onboarding/business-setup' &&
                    ref.read(storeSetupPendingProvider)) {
                  break;
                }
                if (currentPath.startsWith('/onboarding/')) {
                  // Shopper setup just finished: the page they signed in from.
                  scheduleRedirect(
                    AuthRedirectConfig.returnPathOf(state.uri) ?? '/',
                    'completed_customer_blocked_from_setup',
                  );
                } else if (currentPath == '/Dashboard') {
                  scheduleRedirect('/', 'completed_customer_blocked_from_setup');
                }
                break;
    ```
  - OWNERS: none (no file added or removed).
- **Needs from other teams:**
  - merchant -> `lib/Widgets/Froms/add_business_from.dart`, optional. A shopper resuming setup can now leave by browser or system back and lose nothing, but the setup screen offers only "Not a business owner?" (which switches the role back). A "Finish later" action beside it, when `fromShopperAccount`, doing `context.go('/')`, would make that visible. No role write is needed: the account stays a shopper with "Continue store setup". The strings would come from merchant's own request.
- **Needs from the CTO:** none new. The Supabase Auth redirect URLs from 2026-09-14 still gate the web leg of test (a).
- **Files touched:**
  - `lib/services/supabase/auth/auth_redirect_config.dart`
  - `lib/features/roles/role_selection_screen.dart`
  - `lib/features/customers/customer_setup/customer_setup_screen.dart`
  - `lib/providers/onboarding_providers.dart`
  - `lib/ui/pages/User/you_sections.dart`
  - `lib/ui/pages/User/you_page.dart`
  - `lib/ui/pages/User/settings_page.dart`
  - `lib/ui/pages/User/web/account_desktop_rail.dart`
  - `lib/features/stores/store_setup/store_setup_screen.dart` (doc comment only)
  - `lib/ui/pages/User/you_data.dart` (doc comment only)
  - `docs/engineering/teams/accounts.md`
  - `docs/engineering/reports/accounts.md`
  - Not touched: `router.dart` (hunks above), `app_localizations.dart`.
- **Verified:** `bash tool/team_verify.sh --team accounts` on the 10 Dart files:
  - `ok    every file is accounts's`
  - `ok    10 Dart file(s) parse`
  - `ok    invisible characters: 10/10 files add none`
  - `FAIL  missing string getter youResumeStoreAction` (you_page.dart:543, settings_page.dart:182, web/account_desktop_rail.dart:532)
  - `FAIL  missing string getter youResumeStoreCaption` (web/account_desktop_rail.dart:543)
  - `ok    strings: 85 uses checked against 1618 AppLocalizations members, 2 missing`
  - `ok    l10n: keys en 1637 -> 1638, ar 1681 -> 1682; Arabic characters 32554 -> 32582 (+28); parity en-only 11 -> 11, ar-only 55 -> 55`. On the first run this line read "unchanged from HEAD"; the change is another session's concurrent edit, and accounts did not touch `app_localizations.dart`.
  - `ok    393  total` (owners)
  - The two FAILs are exactly the two strings requested above. The gate was re-run after moving role selection's `from` read into `build`: same lines.
  - `StoreSetupScreen`'s `ref.listen` (invalidate `appStoreStreamProvider` when `next == completedStoreOwner && previous != completedStoreOwner`) still fires for a pending shopper, whose transition is now `completedCustomer -> completedStoreOwner`. Nothing to re-home.
  - `hasCustomerProfile` cannot be true for a first-run owner: only shopper setup writes `customers`, and `handle_new_user` writes only `users`.
  - Traced by reading: every redirect in `router.dart` that targets `/auth/callback` or `/onboarding/*`, for the web path (callback with `from`) and the mobile path (`/SignInPage?from=`, loading, callback). Also the consumers of `AppOnboardingStep` (`you_page.dart`, `notification_provider.dart` `_isStore/CustomerOnboardingStep`, and `auth_callback_page.dart`, which only logs it), and merchant's `_handleSwitchRole` (goes to customer setup, which the bounce sends home).
- **Not verified:** anything at runtime. That covers both OAuth round trips, the ordering between the router's refresh and `confirmAndOpenStore`'s `go` after `switchRole(true)` (the router allows setup once `storeSetupPendingProvider` is true, and `switchRole` awaits the profile refresh first), and `GoRouterState.of(context)` in role selection's `build` (the idiom `In_store_cart.dart` uses). Also not verified: type errors and imports (no analyze), and rendering of the longer Arabic label at 320 and in the 202 px rail.

## 2026-09-21 — Delete my account: the screen Google Play requires

- **Built:** an in-app account deletion, in accounts' own files, reachable from `/Settings` on both shells.
  - `lib/ui/pages/User/delete_account_data.dart` (new) — the client half of backend's `delete_my_account`. `DeleteAccountService.delete({closeStores})` calls `SupabaseDBService.rpc('delete_my_account', {'p_confirm': true})`, decodes with `MarketplaceOperationResult.fromMap`, and returns one `DeleteAccountOutcome`: `deleted` (with `openOrdersAnonymised`), `mustCloseStores` (the shops from `data['stores']`), `storeHasOpenOrders` (the references from `data['open_orders']`), `sessionGone`, `failed`. `store_owner_must_close_store` is answered by calling again with `p_close_stores: true`; `confirmation_required` (our own bug) and `account_delete_internal_failure` both fold into `failed`, "nothing was changed", so no server code is ever shown raw.
  - `DeleteAccountService.isAvailable()` probes with `{'p_confirm': false}`. It is the only way to know the function exists, and it is safe by the migration's own construction: the confirmation guard returns the `confirmation_required` envelope before the first DELETE (`20260921_delete_my_account.sql`, "guard: explicit confirmation", which sits above every write). PGRST202 / PGRST203 / 42883 → false, and `DeleteAccountBand` then renders `SizedBox.shrink()`: no row, no error, no dead button. `deleteAccountAvailableProvider` is deliberately not `autoDispose` — one probe per app run; applying the migration mid-session needs a restart before the row appears.
  - `lib/ui/pages/User/delete_account.dart` (new) — the band and the sheet. The band is a gap, a rule, the one red row and a caption saying what it does. The sheet explains **before** anything happens, in two blocks: *What is deleted* (name, photo and contact details, reviews and the votes on them, favourites, cart, chats, notifications — removed, not hidden, and the scores those reviews counted toward are worked out again without them) and *What stays* (orders already placed stay with the store as its sales record; the name, phone number and address come out of them). An owner also reads, before ticking anything, that a shop cannot be handed to anyone else.
  - Two deliberate acts, not one: a checkbox that must be ticked before the red button does anything, then the button. A boolean rather than a typed word is the migration's own reasoning (`20260921_delete_my_account.sql:521-522`: "a typed 'DELETE' cannot be asked for in Arabic without shipping an English word"), and it keeps the confirmation bilingual.
  - `store_owner_must_close_store` → a second sheet naming each shop from `data['stores']` (falling back to a generic noun when `business_name` is blank — the payload does not coalesce it) and saying they close for good, stop taking orders and leave the board and search, with the sales history kept. Its button is the one that sends `p_close_stores: true`.
  - `store_has_open_orders` → the order references, the sentence that somebody is waiting for them, "complete or cancel them at the till or in your shop's orders", and **no retry button**: no flag overrides that refusal. `order_number` can arrive null or blank, so the first block of `order_id` is the fallback; references render `TextDirection.ltr` in Arabic too, with no bidi marks added.
  - On success: `showDeleteAccountFlow` signs out **unconditionally** (`authProvider.notifier.signOut()`, which bottoms out in the same `_clientManager.auth.signOut()` backend names, and swallows its own exception, so the route and the cache clearing happen either way), then `_clearAccountCaches` invalidates `authUserProfileProvider(uid)`, `authUserStateProvider`, `youReviewImpactProvider` and the *stream* providers `getUserOrders`, `getCart`, `getFavorites`, `getFavoriteStores`, `messageList` (never the derived counts — invalidating a derived `Provider` refreshes nothing), then `go('/SignInPage')` and a snackbar. The messenger, router, container and user id are captured before the first await.
  - `unauthorized` → the sheet says the session ended before anything was deleted, and its "Sign in" button signs the client out **before** it routes: `auth.uid()` was null server-side while this client still believed it held a session, and the router bounces a believed-authenticated client straight off `/SignInPage`. Without the sign-out that button lands on the home tab with nothing explained.
  - The server's `warnings` are never displayed. Only the code before the first colon is read: `open_orders_anonymised` switches the done message to the one that says orders still on their way were left with the store without the shopper's name, phone number or address, so it cannot reach them about those orders.
  - `lib/ui/pages/User/settings_page.dart` — one import, `const DeleteAccountBand()` as the last child, and the header's HONESTY list gains the band.
- **Fixed:** none — new ground.
- **Planned:** when the migration is applied, walk the four refusals signed-in (backend's tests a-e) and confirm the band appears. Nothing further is proposed; a "download my data" companion is not proposed here.
- **Needs from the lead:**
  - **Strings.** 23 getters, all new, all `get`. These are exactly the gate's 23 FAILs.

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `deleteAccountAction` | get | Delete my account | حذف حسابي | delete_account.dart, the `/Settings` row and the red button |
    | `deleteAccountRowCaption` | get | Your profile, reviews, favourites, cart and chats are deleted for good. Past orders stay with the store, without your details. | يُحذف ملفك ومراجعاتك ومفضلاتك وسلتك ومحادثاتك نهائيًا. تبقى الطلبات السابقة لدى المتجر بدون بياناتك. | delete_account.dart `DeleteAccountBand` |
    | `deleteAccountTitle` | get | Delete my account | حذف حسابي | the sheet's first stage |
    | `deleteAccountLead` | get | This cannot be undone. Once it is done the account is gone, and nobody — not you and not us — can bring it back. | لا يمكن التراجع عن هذا. بعد تنفيذه يختفي الحساب ولا يستطيع أحد، لا أنت ولا نحن، استعادته. | `_Lead` |
    | `deleteAccountGoesTitle` | get | What is deleted | ما الذي يُحذف | `_Block` |
    | `deleteAccountGoesBody` | get | Your name, photo and contact details, your reviews and the votes on them, your favourites, your cart, your chats and your notifications. They are removed, not hidden. The scores your reviews counted toward are worked out again without them. | اسمك وصورتك وبيانات الاتصال بك، ومراجعاتك والتصويتات عليها، ومفضلاتك وسلتك ومحادثاتك وإشعاراتك. تُزال فعليًا ولا تُخفى فقط. وتُحتسب النتيجة التي ساهمت فيها مراجعاتك من جديد بدونها. | `_Block` |
    | `deleteAccountStaysTitle` | get | What stays | ما الذي يبقى | `_Block` |
    | `deleteAccountStaysBody` | get | Orders you already placed stay with the store as its sales record, because the shop's books need them. Your name, phone number and address are taken out of them, so they no longer point at you. | تبقى الطلبات التي سبق أن قدّمتها لدى المتجر كسجل مبيعات له، لأن دفاتر المتجر تحتاجها. يُزال منها اسمك ورقم هاتفك وعنوانك فلا تعود تشير إليك. | `_Block` |
    | `deleteAccountStoreNote` | get | You have a shop on Agora. A shop cannot be handed to anyone else, so deleting your account closes it for good. If it is still open you will be asked to confirm that before anything is deleted. | لديك متجر على Agora. لا يمكن تسليم المتجر إلى شخص آخر، لذا فإن حذف حسابك يُغلقه نهائيًا. وإذا كان ما زال مفتوحًا فسنطلب تأكيد ذلك قبل حذف أي شيء. | shown when `onboardingStateProvider == completedStoreOwner` |
    | `deleteAccountUnderstand` | get | I understand my account and its data are deleted for good. | أفهم أن حسابي وبياناته سيُحذفان نهائيًا. | the checkbox |
    | `deleteAccountWorking` | get | Deleting your account… | جارٍ حذف حسابك… | the working stage |
    | `deleteAccountStoresTitle` | get | Your shop closes too | متجرك سيُغلق أيضًا | the second sheet |
    | `deleteAccountStoresBody` | get | A shop cannot be handed to anyone else, so these shops close for good. They stop taking orders and leave the board and search. Their past sales stay as each shop's own record. | لا يمكن تسليم المتجر إلى شخص آخر، لذا تُغلق هذه المتاجر نهائيًا. تتوقف عن استقبال الطلبات وتختفي من الترتيب ومن البحث. تبقى مبيعاتها السابقة كسجل لكل متجر. | the second sheet |
    | `deleteAccountStoresAction` | get | Close them and delete | أغلقها واحذف الحساب | the second sheet's button |
    | `deleteAccountUnnamedStore` | get | Your shop | متجرك | fallback when `business_name` is blank |
    | `deleteAccountOpenOrdersTitle` | get | Finish these orders first | أنهِ هذه الطلبات أولًا | the `store_has_open_orders` stage |
    | `deleteAccountOpenOrdersBody` | get | Someone is waiting for these orders from your shop. Complete or cancel them at the till, or in your shop's orders, then come back and delete your account. Nothing has been deleted. | هناك من ينتظر هذه الطلبات من متجرك. أكملها أو ألغها من الكاشير أو من طلبات متجرك، ثم عد واحذف حسابك. لم يُحذف أي شيء. | the same stage |
    | `deleteAccountFailedTitle` | get | Your account was not deleted | لم يُحذف حسابك | the failure stage |
    | `deleteAccountFailedBody` | get | Something went wrong on our side and nothing was changed — your account and everything in it are still here. Try again. | حدث خطأ لدينا ولم يتغيّر شيء؛ حسابك وكل ما فيه ما زال موجودًا. حاول مرة أخرى. | the failure stage |
    | `deleteAccountSessionGoneTitle` | get | You are signed out | تم تسجيل خروجك | the `unauthorized` stage |
    | `deleteAccountSessionGoneBody` | get | Your session ended before anything was deleted. Sign in again to delete your account. | انتهت جلستك قبل حذف أي شيء. سجّل الدخول مرة أخرى لحذف حسابك. | the same stage |
    | `deleteAccountDone` | get | Your account is deleted. | تم حذف حسابك. | the snackbar after sign-out |
    | `deleteAccountDoneOpenOrders` | get | Your account is deleted. Orders still on their way were left with the store without your name, phone number or address, so it cannot reach you about them. | تم حذف حسابك. الطلبات التي ما زالت في الطريق بقيت لدى المتجر بدون اسمك أو رقم هاتفك أو عنوانك، فلن يتمكن من الوصول إليك بشأنها. | the same snackbar, when `warnings` carries `open_orders_anonymised` |

  - **Routes: none.** The flow is a modal sheet, so `router.dart` needs no hunk and the feature is not blocked behind one. It also means no deep link can open it, which is deliberate: this is not an action a link should be able to start.
  - **OWNERS: none.** Both new files sit under the existing `lib/ui/pages/User/  accounts` entry; the gate's owners check reads 419 total.
  - **One ruling to make, or to let stand:** the entry point is `/Settings` only. That page is the account's settings on both shells — 2g's gear (`you_page.dart:228`) reaches it on a phone, 4f's rail row (`account_desktop_rail.dart:125`) on desktop, which is already where sign out, language and theme live for a desktop account — so "Settings, and wherever the account lives on desktop" is one place. It is not repeated on 2g's inline settings band or 4f's rail, because a destructive action repeated on three surfaces is how one of them drifts.
- **Needs from other teams:** none. Backend's three notes to commerce, pos and feed about anonymised orders and a closed owner's posts are theirs, and are not answered here.
- **Needs from the CTO:**
  1. **Apply `supabase/migrations/20260921_delete_my_account.sql`.** Until it is applied the band is invisible and the app is unchanged, so this screen can ship before the migration without risk — it simply does nothing.
  2. **The ship gate is backend's, and this screen's copy depends on it.** `deleteAccountLead` says "nobody — not you and not us — can bring it back" and `deleteAccountDone` says "Your account is deleted." Those sentences are false if the `auth.users` row survives: the credential would still sign in, against a schema where the account's rows are gone. **Delete my account must not be shown to users until read-only check 2 reports `can_delete_auth = true`, or the `delete-account` edge function is deployed** (backend, 2026-09-21, Needs from the CTO 2 and 3). The warning `auth_user_not_deleted` is deliberately not surfaced to the user — it is a server fact, not something a person leaving can act on — which is exactly why that gate has to be honoured upstream.
  3. **If read-only check 10 shows `with_owner = 0` for `review-images`**, review photos are not removed by the migration, and `deleteAccountGoesBody`'s "removed, not hidden" needs qualifying. Say so and the string changes.
- **Files touched:**
  - `lib/ui/pages/User/delete_account_data.dart` (new)
  - `lib/ui/pages/User/delete_account.dart` (new)
  - `lib/ui/pages/User/settings_page.dart`
  - `docs/engineering/teams/accounts.md` (header note; the two files in §You / account; two rows in §Who-is-the-user providers; the RPCs row in §Data, which was `none`; §Where to start; known issue 18)
  - `docs/engineering/reports/accounts.md` (this entry)
- **Verified:**
  - Gate, `bash tool/team_verify.sh --team accounts lib/ui/pages/User/delete_account.dart lib/ui/pages/User/delete_account_data.dart lib/ui/pages/User/settings_page.dart`: `== 3 file(s) for accounts` / `ok every file is accounts's` / `ok 3 Dart file(s) parse` / `ok invisible characters: 3/3 files add none` / 23 × `FAIL missing string getter deleteAccount*` / `ok strings: 54 uses checked against 1776 AppLocalizations members, 23 missing` / `ok l10n: app_localizations.dart unchanged from HEAD` / `ok 419 total` / `FAIL`. **The 23 FAILs are exactly the 23 getters requested above, in both directions.**
  - The probe cannot delete: read in `20260921_delete_my_account.sql` that the `p_confirm IS NOT TRUE` guard returns at the top of the body, after only the `auth.uid()` guard and before every DELETE, UPDATE and the tombstone.
  - The payload shapes were read from the migration, not from the report alone: `data.stores[] = {id, business_name}` and `data.open_orders[] = {order_id, order_number, store_id, status}`, both built with `jsonb_build_object` and **no COALESCE**, which is why the client falls back for a blank name and a null order number. The warning format `'<code>: <sentence>'` was read at the `open_orders_anonymised` and `store_closed` statements.
  - `MarketplaceOperationResult.fromMap` decodes `data` before it reads `success` (`operation_result.dart`), so the two refusals' payloads survive — checked in the file, not assumed.
  - Sign-out equivalence: backend asks for `SupabaseClientManager().signOut()`; `AuthNotifier.signOut` → `SupabaseAuthService.signOut` → `_clientManager.auth.signOut()` is the same call, and is this lane's single sign-out path. Chosen deliberately. The protected sign-in path is otherwise untouched: no sign-in method added, no redirect or role logic changed, `router.dart` not touched.
  - `AgoraTokens.title15` carries no `color` (design_tokens.dart: `fontSize`, `fontWeight`, `height` only), so the two buttons inherit `FilledButton`/`TextButton`'s `foregroundColor` — `onError` on the red one — rather than overriding it with ink.
  - Every string is reached through a variable typed `AppLocalizations`, so the gate sees all 54 uses; no visible string in either new file is a Dart literal.
- **Noted, not a defect:** on an unmigrated database the availability probe makes `SupabaseDBService.rpc` log one `RPC delete_my_account failed` error line per app run. That is the shared rpc helper's logging, not a user-visible failure.
- **Not verified:** anything at runtime, and anything the gate does not check — type errors, argument shapes and imports (no analyze was run; `FilledButton`, `CheckboxListTile`, `MediaQuery.sizeOf` and `ProviderContainer.invalidate` are used as the rest of the tree uses them). Also not verified: that the RPC behaves as read (it is not applied, and no SQL was run); the four refusal paths signed-in; that the captured `ScaffoldMessenger` really outlives the `go('/SignInPage')` on both shells (it is `MaterialApp`'s, above the router, which is why it was captured); rendering at 320 and in Arabic, including the longest block (`deleteAccountGoesBody`) inside the sheet's 86%-height cap; and whether the probe's one extra RPC per app run is noticeable from Egypt (~250-400 ms, off the critical path).

## 2026-11-22 — Redesign screens pass
- **Built:** Account (2g phone, 4f desktop), Settings, Edit profile and Favourites are restyled to the redesign palette by role. Layout, copy and element order are unchanged except one reorder on the 2g tile grid.
  - `lib/ui/pages/User/you_page.dart`: the profile card is a flat `surfaceContainerLow` card with a 1px `outlineVariant` border. The settings icon button gets a `surface` fill and an `outline` edge. The avatar fallback is `surfaceContainer`. The Edit chip is a `primary` outline with a `primaryContainer` press. The error-state Retry is filled `primary`/`onPrimary`; it was the dark-signage `accent`/`onAccent`.
  - `lib/ui/pages/User/you_sections.dart`: the tile grid now reads **Orders · Chats / Favourites · Cart**. Orders leads Account (BRIEF Part 1b, and the prototype's door order). Favourites and Cart are kept. Tiles are `surfaceContainerLow` on the Material, so the splash still draws, with an `outlineVariant` border and `primary` icons. The reviews callout is `surfaceContainer` with a `primary` numeral. Settings rules are `outlineVariant`. Rows hover `primaryContainer`, and sign out hovers `errorContainer`. The choice sheet is `surfaceContainerLow`, and its current option is `primary` and semibold.
  - `lib/ui/pages/User/web/account_desktop_rail.dart`: the profile card gets a fill and an `outlineVariant` border. The shopper card uses `Ink` so its splash shows. The selected Orders row is `primaryContainer` with `primary`, replacing `AgoraTokens.accent` at 14%. Rows hover `surfaceContainer`. The avatar disc is `surfaceContainer`, and the foot dividers are `outlineVariant`.
  - `lib/ui/pages/User/web/account_desktop_page.dart`: the Active/Completed tray is a `surface` tray with an `outline` edge. Its selected segment is `primaryContainer`/`onPrimaryContainer`, replacing the light-plum fill with navy text. The rail rule is `outlineVariant`. The back button gets a `surface` fill and an `outline` edge. The pane's retry is filled `primary`.
  - `lib/ui/pages/User/settings_page.dart`: the back button gets a `surface` fill and an `outline` edge. The header comment is updated.
  - `lib/ui/pages/User/edit_profile_screen.dart`: fields are `surfaceContainerLow` with an `outline` edge and a `primary` focus ring, as the prototype's `.ma-input` is. Save is filled `primary`/`onPrimary`, and its spinner is `onPrimary`; the subtree is no longer `const`. The back button and the avatar fallback are restyled the same way.
  - `lib/ui/pages/User/favorite.dart`: the Products/Stores tray and its selected segment are restyled as on 4f. The empty-state action is filled `primary`. The back button and store rules are restyled. The header comment is updated.
  - `lib/ui/pages/User/user_profile.dart` (legacy `/FreeUser`): the one raw hex, `Color(0xFF374151)` on the quick-action labels, is now `colorScheme.onSurface`. It was near-invisible in dark.
  - Part 1b rows: **nothing added**. The live page already has Orders (2g tile → `/UserOrders`; 4f rail row, selected, first), Chats (2g tile and 4f rail row → `/ChatList`), and the owner's switch into My business (2g `_BusinessRow`, 4f `_BusinessSwitch` → `/Dashboard`).
- **Fixed:** the filled buttons and selected segments on themed account pages used `AgoraTokens.accent`/`onAccent`, which are dark-signage values: light plum #E8B6DB with navy text. On the paper page that is not the redesign's plum primary. They now use theme roles, so they are correct in both themes.
- **Splash screens (CTO: keep them, palette only), what I found.** No change was needed, and none was made.
  - `onboarding_scaffold.dart`, `role_selection_screen.dart`, `sign_in_page.dart`, `user_profile_form.dart`, `auth_callback_page.dart`, `customer_setup_screen.dart` and `store_setup_screen.dart` render only through the signage tokens: `onboardingCanvas`, `onboardingPanel`, `surfaceDark`, `ink`, `inkMuted`, `accent`, `onAccent`, `hairline`, `hairlineStrong`, `movementDown`/`inkDanger`. All of these already hold the new dark-green and light-plum values.
  - They contain no `Colors.blue*`, no old-palette hex (#4FB8F0, #0166A0, #020817, #04101F, #0A0E12, #121820, #141C24), no gradients other than the Google G (left alone, with its white tile), no images or assets, and no shadows.
  - Every `ElevatedButton`, `TextButton`, progress indicator and dialog on them sets explicit signage colours, so none inherits the light theme's plum on the dark canvas. The text field sets `cursorColor`.
  - Deliberately not moved to `colorScheme`: onboarding is fixed dark signage in both themes. Light-theme plum #6B2D5C on #0A1A12 would be about 2:1.
  - Stale comments only, not rendered: several say "white on #4FB8F0 is 2.22:1" (sign_in_page.dart `_SignInActions`, role_selection_screen.dart both CTAs, user_profile_form.dart, auth_callback_page.dart). I left them as they are, since the brief says layout and copy must not change. They could be reworded in a later cleanup.
  - Merchant's `lib/Widgets/Froms/add_business_from.dart` (the store-setup form) was grepped read-only. It has no raw `Color(0x`, `Colors.blue*`, gradient or shadow.
- **Not built, and why:**
  - The prototype drops Favourites and Cart from Account. I kept both, because the brief's rule 2 is to remove no working feature.
  - The prototype's 4f pane beside the rail is Settings. The live 4f pane is Orders, with Settings as a rail row to `/Settings`. I kept the live layout (BRIEF Part 1d).
  - The prototype puts the desktop Settings rows inside a white bordered card. `/Settings` keeps its flat ruled list, because wrapping it would restructure the ListView. I can add this if you want it.
  - Radii are left at the live values (r15 tiles, r18 cards, r9 chip, r10 icon buttons, r11/r8 trays) instead of the prototype's 16/12/pill, to keep geometry unchanged.
  - The prototype's 44px tap height on the Edit chip is not applied; the live chip is 7×11 padding.
  - The store mark in Favourites keeps a neutral `surfaceContainerHighest` fallback rather than a category tint. The favourite store row's data is not read for its category here.
- **Planned:** none
- **Needs from the lead:** none. No new strings, tokens, routes or shared-file edits. Every role used exists in `AgoraTokens.lightScheme`/`darkScheme`.
- **Needs from other teams:** none
- **Needs from the CTO:** none
- **Files touched:** `lib/ui/pages/User/you_page.dart`, `lib/ui/pages/User/you_sections.dart`, `lib/ui/pages/User/web/account_desktop_rail.dart`, `lib/ui/pages/User/web/account_desktop_page.dart`, `lib/ui/pages/User/settings_page.dart`, `lib/ui/pages/User/edit_profile_screen.dart`, `lib/ui/pages/User/favorite.dart`, `lib/ui/pages/User/user_profile.dart`, `docs/engineering/teams/accounts.md` (a note on the roles in Rules and traps), and this report.
- **Verified:** `bash tool/team_verify.sh --team accounts <the 8 files>`:
  - `ok every file is accounts's`
  - `ok 8 Dart file(s) parse`
  - `ok invisible characters: 8/8 files add none`
  - `ok strings: 141 uses checked against 1921 AppLocalizations members, 0 missing`
  - `ok l10n: app_localizations.dart unchanged from HEAD`
  - `ok 428 total`
  - `PASS`

  By reading: `theme`/`Theme.of(context)` is in scope at every swapped site. `Ink(padding:, decoration:, child:)` and `InkWell(hoverColor:, highlightColor:)` exist as named parameters. The one `const` subtree that now reads a runtime colour (edit profile's Save spinner) had its `const` removed.
- **Not verified:** analyze, build and rendering were not run (per the brief). Not checked: visual contrast on device, the tile reorder at 320 px in Arabic (the row structure is unchanged), and the hover colours (web only).

## 2026-11-30 — Onboarding and sign-in brought into the MyAgora redesign
- **Built:** a visual and layout pass on first run. Auth logic, routing, providers and data writes are unchanged.
  - `lib/features/onboarding/onboarding_scaffold.dart`: the dark `onboardingCanvas`/`onboardingPanel` signage is gone.
    - The page is paper (`surface`), and on desktop (>=900) the value panel is the mint brand surface (`secondaryContainer`). The split still starts at 1008, and the phone layout is unchanged.
    - New shared public pieces: `OnboardingBrandTheme` / `onboardingBrandTheme()`, `onboardingPrimaryButtonStyle`, `OnboardingType`, `kOnboardingTapTarget`, `OnboardingStepRail`, `OnboardingFormColumn`, `OnboardingValuePanel` and `OnboardingLanguageToggle`.
    - `OnboardingBrandTheme` swaps the shopper's palette for `AgoraTokens.lightScheme`/`darkScheme`, chosen by the app's brightness. This keeps dcd7d875's rule that welcome and sign-in use the MyAgora colours, and dark mode still works.
    - Sizes: the EN/ع options are now 44px targets (they were 34), the back button is 44 (was 40), and the mobile footer is pinned on a white bar with a hairline.
    - Text: body 16 and secondary/label 14 in English. Through `localizedStyle`, Arabic renders them 2px smaller, at 14 and 12, so the brief's floor is not met in Arabic (see Needs from the lead).
    - The plum primary button (`onboardingPrimaryButtonStyle`) keeps a hairline edge while disabled (`.ma-btn:disabled`).
  - `lib/features/roles/role_selection_screen.dart`: there were 61 fixed colours and 0 theme roles; now every colour is a scheme role.
    - Cards are white with a hairline and a mint icon tile. A chosen card gets a plum edge, the plum-tint tile and a filled check. Continue is the one plum action, and the blocking states use the same page.
    - Its duplicated value panel, language switch and `_reviewsToFullStrength` are deleted in favour of the scaffold's widgets. The state logic (`_handleContinue`, `_retryRoleCheck`, `build`'s branches, the return path) is byte-identical.
  - `lib/Widgets/Froms/sign_in_page.dart`:
    - The reasons card is white with hairline rules, and each reason has a mint 44px icon tile.
    - "Continue with Google" is the plum primary action; Google's white tile and four-colour G are kept.
    - The privacy link is plum with a 44px target.
    - The embedded (You tab) column sits on the brand paper page.
  - `lib/ui/auth/auth_callback_page.dart`: the bar is plum on a quiet track, the error notice is a white card with an icon in the error colour, and Try again is the plum button.
  - `lib/Widgets/Froms/user_profile_form.dart` (shopper setup):
    - `_FormPalette` is now built from one `ColorScheme` (`fromScheme`).
    - Fields are white with an `outline` edge, a plum focus ring, radius 12 and 16px text.
    - Chips are 44 tall, and a selected chip is the plum tint with a plum edge.
    - Errors sit on `errorContainer`.
    - The "switch to store" dialog is a white sheet in the brand theme.
  - Five account pages: `accentOn(context)` became `colorScheme.primary` and `hairlineOn(context)` became `outlineVariant`, and the header comments now say so. The files are `web/account_desktop_rail.dart` (edit glyph, selected rail row), `edit_profile_screen.dart` (photo link), `delete_account.dart` (block edge), and the comments only in `you_sections.dart` and `you_page.dart`.
- **Fixed:**
  - A shopper's custom colour palette could no longer reach first run once these screens read theme roles. Each screen wraps itself in `OnboardingBrandTheme`, and the colours are read below the wrapper.
  - `UserProfileForm` builds its palette from `onboardingBrandTheme(Theme.of(context))`, because its State context sits above the frame. Its dialog wraps itself for the same reason.
- **Planned:** move role selection fully onto `OnboardingScaffold` (Known issue 16). Today its desktop Continue row (a button with a footnote beside it) and its blocking states do not fit the scaffold, so this needs a footer variant first.
- **Needs from the lead:**
  - Strings: none.
  - A decision on `AgoraTokens.arabic()`: should it still take 2px off now that the body face is IBM Plex Sans Arabic in both locales? The rule dates from Alexandria.
    - As it stands, Arabic body text is 14 and secondary text 12, below the redesign's 16/14 floor.
    - Merchant's `merchant_form_parts.dart` header makes the same call, so one decision covers both teams.
  - `AgoraTokens.minTarget` is 38, below the redesign's 44. Consider a 44 token; accounts uses a local `kOnboardingTapTarget` and merchant a local `kMerchantTapMin`.
- **Needs from other teams:**
  - merchant → `lib/Widgets/Froms/add_business_from.dart`: its `isOnboarding: true` composition still paints fixed dark-signage colours (`AgoraTokens.ink`, `surfaceDark`, `inkDanger`, `_OnDarkMaterial`, about 83 sites), which would be near-white on the new paper page.
    - Until it reads `colorScheme` roles, `store_setup_screen.dart` pins it to `OnboardingBrandTheme(brightness: Brightness.dark)`. Store setup therefore stays dark: on the dark brand scheme (#0D1F17), with a dark-mint panel.
    - When merchant converts it, delete that wrapper and keep the child.
    - Checked at handback: merchant's in-progress diff to `add_business_from.dart` keeps the onboarding composition as dark signage on purpose (its new REDESIGN header says so), so the pin is still needed. Store setup will read light, light, then dark until merchant decides otherwise.
- **Needs from the CTO:** none.
- **Files touched:**
  - `lib/features/onboarding/onboarding_scaffold.dart`
  - `lib/features/roles/role_selection_screen.dart`
  - `lib/Widgets/Froms/sign_in_page.dart`
  - `lib/ui/auth/auth_callback_page.dart`
  - `lib/Widgets/Froms/user_profile_form.dart`
  - `lib/features/stores/store_setup/store_setup_screen.dart`
  - `lib/ui/pages/User/web/account_desktop_rail.dart`
  - `lib/ui/pages/User/edit_profile_screen.dart`
  - `lib/ui/pages/User/delete_account.dart`
  - `lib/ui/pages/User/you_sections.dart`
  - `lib/ui/pages/User/you_page.dart`
  - `docs/engineering/teams/accounts.md`
  - `docs/engineering/reports/accounts.md`
  - No files were deleted. The dead files the map lists are still pending with the lead.
- **Verified:** `bash tool/team_verify.sh --team accounts <11 files>`:
  - `ok every file is accounts's`
  - `ok 11 Dart file(s) parse`
  - `ok invisible characters: 11/11 files add none`
  - `ok strings: 203 uses checked against 2132 AppLocalizations members, 0 missing`
  - `ok l10n: app_localizations.dart unchanged from HEAD`
  - `ok 443 total`
  - `PASS`

  Role selection's state block was compared verbatim against HEAD (identical). By reading:
  - `ThemeData.brightness` follows `colorScheme.brightness` (Flutter 3.44).
  - `WidgetStatePropertyAll` padding and minimum-size overrides are typed correctly.
  - Readex Pro is registered in pubspec, so it carries "ع".
- **Not verified:**
  - No analyze, build or render was run (per the brief), so type errors are possible.
  - Visual checks still needed: the light page at 320/424/1008/1440 in EN and AR, the dark brand scheme, store setup under the dark pin, and the 44px switch beside the rail at 320 with a raised text scale.
  - Left alone deliberately:
    - Google's white tile and four-colour G (a brand mark).
    - `Colors.transparent` on `Material`/`InkWell` wrappers (not a legacy colour).
    - `color_theme_sheet.dart`'s `Colors.black12` overlay (not in the brief's list).
    - Snackbars, which use the app theme.
    - The role-save failure dialog (`ErrorHandler.showErrorDialog(context, …)` in `_handleContinue`). It is opened from the State's context, above the brand wrapper, so it renders in the shopper's palette. Fixing it means touching the role-write callback.
    - `customer_setup_screen.dart`: it draws nothing of its own, so it is unchanged.

### 2026-11-30 (lead) — first-run shopper step cut to two fields

- CTO: "make the onboarding fields page simple and easy to fill". `UserProfileForm` with `isOnboarding` now shows only Full name (required, autofocus, name autofill, word caps) and Phone number · Optional (phone autofill, LTR, Enter saves) via `_buildQuickFields`. Photo, city and categories stay on the settings form (`isOnboarding: false`) only. Nothing read city or categories, so no behaviour is lost.

## 2026-12-03 — lead — duplicate `supabaseSchemaReadyProvider` removed
- `lib/providers/onboarding_providers.dart` declared a hard-coded `StateProvider<bool>((ref) => true)` ("Simplified for now") with the same name as the real check in `lib/providers/system_provider.dart`. Nothing read it (`main.dart` imports `system_provider.dart`), so it is deleted.
