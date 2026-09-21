# Team `accounts` - Accounts & Onboarding
> Agent `eng-accounts` - report `docs/engineering/reports/accounts.md` - files: `bash tool/check_team_ownership.sh accounts` (42 files)
> Last verified against the code: 2026-09-17 at commit da0d199c, plus fix pass C's uncommitted edits (return path through onboarding, resumable Open a store): `auth_redirect_config.dart`, `role_selection_screen.dart`, `customer_setup_screen.dart`, `onboarding_providers.dart`, `you_sections.dart`, `you_page.dart`, `settings_page.dart`, `web/account_desktop_rail.dart`, `store_setup_screen.dart`, `you_data.dart`; the matching `router.dart` hunks are requested from the lead (reports/accounts.md, 2026-09-17). Line numbers are hints; grep the symbol.

> **Delete my account, 2026-09-21** (Google Play's requirement; body updated below): `delete_account_data.dart` + `delete_account.dart` are new in `lib/ui/pages/User/` (covered by OWNERS' `lib/ui/pages/User/` entry, no OWNERS edit needed), and `/Settings` ends with `DeleteAccountBand`. The server half, `supabase/migrations/20260921_delete_my_account.sql`, is **not applied**, so the band draws nothing yet.

> **Ownership changes 2026-09-14** (lead's OWNERS review; the file count above predates them, run the checker for today's):
> - **Gained:** `lib/Data/firestore_service.dart`, from platform. It holds our profile save path and the only `customers` writer; its bugs are in Known issues below.
> - **Lost:** `lib/ui/pages/User/web/account_desktop_data.dart`, to commerce (it is 4f's order data). Rows about it below are kept as reference.

> **Fix pass 2026-09-14** (details in `reports/accounts.md`; the body below predates it, and line numbers may have shifted):
> - Changed: `updateUserProfile` merges metadata only when adding keys (a failed read fails the save), writes `customers` through `CustomerRepository.upsertCustomerFields`, and throws `ProfilePhotoUploadException` before any write. `observeStoreFavoriteCustomers` queries by `store_id` plus a realtime channel. `setUserRole` fills name and photo only when empty.
> - Sign-in: `AuthRedirectConfig` gained `knownWebOrigins`, `webReturnOrigin`, `safeInAppPath`, `fromQueryParameter`; `signInWithGoogle({from})` carries the return path through OAuth, and `router.dart` filters `from` through `safeInAppPath` for both callers.

## Mission
Who the user is, and the shopper's own account. Google sign-in and the auth callback, role resolution, onboarding (2i/4h role choice, shopper setup, the frame that store setup also uses), the You tab 2g / account shell 4f, settings, edit profile, favourites, and the auth, role, user, customer and favourite data paths. Sign-in is a protected path (README rule 5): presentation may change, behaviour may not unless briefed.

## Entry points
| Route | File | Phone (<900) / desktop (>=900) |
|---|---|---|
| `/SignInPage` (router.dart:887) | `Widgets/Froms/sign_in_page.dart:72` `SignInPage` | `OnboardingScaffold` 2i column / 4h split (onboarding_scaffold.dart:158-163). Embedded (`redirectAfterSignIn: false`) it is clamped to 424 (sign_in_page.dart:133-167) |
| `/auth/callback` (router.dart:640) | `ui/auth/auth_callback_page.dart:44` `AuthCallbackPage` | same frame; progress bar or error card + retry |
| `/onboarding/role-selection` (router.dart:669) | `features/roles/role_selection_screen.dart:75` | `_buildChooser` 2i / `_buildDesktopChooser` 4h (`:252-257`). NOT on `OnboardingScaffold`; has its own copy of the frame |
| `/onboarding/customer-setup` (router.dart:689) | `features/customers/customer_setup/customer_setup_screen.dart:8` -> `UserProfileForm(isOnboarding: true)` | frame, step 2 of 2 |
| `/onboarding/business-setup` (router.dart:679) | `features/stores/store_setup/store_setup_screen.dart:8` -> merchant's `AddBusiness(isOnboarding: true)` | frame |
| Shell tab 4 "You/Business" (navigation_bar.dart:75, tab.dart:104) | merchant's `owner_storefront_page.dart:49` -> our `YouPage` (you_page.dart:86) for anyone not a completed owner (`:60-61`, `:81`) | `_YouBody` 2g / `AccountDesktopPage` 4f (you_page.dart:128-137) |
| `/Account` (router.dart:1129) | `AccountRoutePage` you_page.dart:69 (YouPage + app bar) | pushed from owner_storefront_page.dart:304, :407 |
| `/More` (router.dart:789) | `ui/pages/more.dart:15` alias of `YouPage` | legacy door |
| `/Settings` (router.dart:1144) | `ui/pages/User/settings_page.dart:69` | 424 column / 720 column |
| `/EditProfilePage` (router.dart:1050) | `ui/pages/User/edit_profile_screen.dart:75` | 424 / 700 column |
| `/FavoritePage` (router.dart:1105) | `ui/pages/User/favorite.dart:108` | 424, products 2-up / grid capped 1120 |
| `/FreeUser` (router.dart:767) | `ui/pages/User/user_profile.dart:36` legacy `UserProfile` | URL only: the one in-app caller is dead `auth_guards.dart:89` |
| `/UserOrders` >=900 (commerce) | our `AccountDesktopPage(showBack: true)` | 4f shell with commerce's order cards |

## Flows
### New visitor
1. Protected path while signed out -> redirect `protected_route_requires_auth` to `signInLocation(from:)` (router.dart:549-557, :254-266). Or the You tab renders `SignInPage(redirectAfterSignIn: false)` in place (you_page.dart:94-98).
2. "Continue with Google" (sign_in_page.dart:318) -> `_handleSignIn` (`:172-212`) -> `AuthNotifier.signInWithGoogle` (auth_provider.dart:149-162) -> `SupabaseAuthService.signInWithGoogle` (auth_service.dart:36-72) with `AuthRedirectConfig.googleOAuthRedirectTo` (auth_redirect_config.dart:49-55). Web: same tab, `https://myagoraz.com/auth/callback` unless built with `MYAGORAZ_WEB_APP_ORIGIN` / the loopback flag (`:11-18`, `:29-47`; auth_service.dart:47-51). Mobile: external browser, `com.believers.myagoraz://auth-callback` (`:20-23`; AndroidManifest.xml:79; Info.plist:59; auth_service.dart:57-61).
3. First Google sign-up: trigger `handle_new_user` inserts `users` with `role = 'customer'` (20260314_init_schema.sql:613-634). The SDK consumes the callback; our deep-link parser ignores it (deep_link_parser.dart:10-13).
4. `/auth/callback` -> `AuthCallbackPage` waits on `supabaseUserStreamProvider` (auth_callback_page.dart:78), 12 s timeout (`:59`), 4 ordered error messages (`:96-107`), retry (`:148-159`).
5. `supabaseUserStreamProvider` (supabase_auth_providers.dart:6) -> `authUserStateProvider` (auth_user_state.dart:27) -> `authUserProfileProvider` (`:20`) -> `RoleRepository.fetchUserOnboardingProfile` (role_repository.dart:33): 4 parallel reads `user_roles`, `users.role`, `customers`, `stores` (`:35-40`). No `user_roles` row and `users.role` 'customer' without a `customers` row -> role null (`:57-62`, `:123-135`).
6. `onboardingStateProvider` (onboarding_providers.dart:28) -> `needsRoleSelection` (`:43-45`) -> `routerRefreshListenableProvider` (router.dart:496-507) -> callback branch (`:575-579`) -> `_resolvedAuthenticatedLocation` (`:278-279`) -> `/onboarding/role-selection`.
7. `RoleSelectionScreen.build` (role_selection_screen.dart:218-260) -> `_handleContinue` (`:165-207`) -> `UserRoleNotifier.selectRole` (role_provider.dart:40-55) -> `RoleRepository.setUserRole` upserts `user_roles` and `users` (role_repository.dart:83-112) -> invalidates profile (`:178-179`) -> `context.go` setup (`:186-188`). The invalidation makes the step `loading`, so the redirect passes through `/auth/callback` first (router.dart:558-561).
8. Shopper: `CustomerSetupScreen` (customer_setup_screen.dart:19) -> `UserProfileForm._submitForm` (user_profile_form.dart:208-294) -> platform's `FirestoreService.updateUserProfile` (firestore_service.dart:146-223): upload to `profile-images` (`:159-172`), merge `users.metadata` (`:180-195`), `customers` upsert when role is customer (`:202-213`), `users` update (`:215-222`) -> refresh profile and assert `hasCustomerProfile` (user_profile_form.dart:249-256) -> `_navigateAfterSuccessfulSetup` -> `onComplete` -> `go(returnPath ?? '/')` (customer_setup_screen.dart). The router also bounces a completed customer off `/onboarding/*`, to the same `from`.
   **Return path (fix pass C):** the page a guest was on rides every step as `?from=`: `/SignInPage?from=` or `/auth/callback?from=` -> the router's loading/error/callback redirects and its `needs*` redirects (`AuthRedirectConfig.withReturnPath` + `returnPathOf`) -> role selection's `_handleContinue` -> `/onboarding/customer-setup?from=` -> finish. `safeInAppPath` rejects `/onboarding/*`, so a step is never a return target. A store owner is not returned: store setup finishing, and the router's owner bounce, land on `/`.
9. Owner: `StoreSetupScreen` (store_setup_screen.dart:19) -> merchant's `AddBusiness` saves the store, refreshes the profile and asserts `hasStoreProfile` (add_business_from.dart:583-590) -> `go('/')` (`:1449-1462`); router `:606-609`.
10. Landing `/` -> `NaviBar` or `MyTab` by width (router.dart:664-666); tab 4 is `OwnerStorefrontPage`.

### Returning user
1. `SupabaseClientManager.initialize` (main.dart:101 -> supabase_client.dart:56-61) restores the stored session; no `authFlowType` is set, so the SDK default applies.
2. The same chain as steps 5-6 runs on every launch (4 reads, no cache) and resolves to `completedCustomer` / `completedStoreOwner` (onboarding_providers.dart:47-57).
3. Redirect (router.dart:515-638): on `/auth/callback` -> `/`, ignoring `from` (`:575-579`); on `/SignInPage` -> `from` if safe, else `/` (`:566-574`, `:284-286`); a completed customer on `/Dashboard` -> `/` (`:612-615`). A half-onboarded account (role set, profile row missing) is pushed to its setup step from every path except bypass links (`:581-605`, `:547`).
4. Tab 4: owner -> storefront (owner_storefront_page.dart:64-69); shopper -> `YouPage` completed branch (you_page.dart:122-137).

### Sign out
1. Row in 2g settings (you_page.dart:494-499) or `/Settings` (settings_page.dart:161-166) -> confirm dialog (you_page.dart:562-583; settings_page.dart:257-279).
2. `AuthNotifier.signOut` (auth_provider.dart:132-140) -> `SupabaseAuthService.signOut` (auth_service.dart:120-129).
3. `context.go('/SignInPage')` (you_page.dart:586; settings_page.dart:281).
4. Stream emits null -> `AuthUserState(user: null)` (auth_user_state.dart:34-41) -> `notAuthenticated` (onboarding_providers.dart:35) -> router leaves `/SignInPage` alone (router.dart:549-551). `unifiedFavoritesProvider` rebinds to null and empties (unified_favorites_provider.dart:124-127, :347-353); `appUserStreamProvider`/`appStoreStreamProvider` yield null (auth_provider.dart:35, :51); tab 4 shows embedded sign-in. Nothing else is cleared explicitly (Known issue 9).

### Shopper opens a store (feature 15, 2026-09-15)
1. Shown only when `youCanOpenStoreProvider` (you_data.dart) is true: `completedCustomer` and `hasStoreProfile == false`. The entry points are 2g `_YouSettings` (the Business row's slot), 4f `_OpenStoreSwitch` (the rail foot) and `/Settings` (above Sign out).
2. `confirmAndOpenStore` (you_sections.dart): confirm dialog, then `AuthNotifier.switchRole(true)` → `FirestoreService.changeUser` → `RoleRepository.setUserRole` (`user_roles` and `users.role`), then a profile refresh. On failure: snackbar `storeSetupSwitchFailed`, and `authUserProfileProvider` is invalidated. On success: `go('/onboarding/business-setup')`. The router redirect would also take it there, because the step is now `needsStoreProfileSetup`.
3. `StoreSetupScreen` → merchant's `AddBusiness(isOnboarding: true)` creates the store and asserts `store_owner` plus a store row. That is the same path as first run.
4. `onboardingStateProvider` → `completedStoreOwner`. Both shells' tab 4 and `OwnerStorefrontPage` follow it with no re-login. `StoreSetupScreen`'s `ref.listen` invalidates `appStoreStreamProvider` on that transition, via the container, after a microtask.
5. Cancel: `AddBusiness`'s "Not a business owner?" link → `switchRole(false)`. The `customers` row still exists, so the step is `completedCustomer` → `/`.
6. Kept: orders, favourites, cart, `customers`, `users.metadata` (none is written). RLS: `user_roles` own insert/update (20260318_fix_auth_role_persistence.sql), `users` own insert/update and `stores` insert with `owner_id = auth.uid()` (20260314_init_schema.sql). No role check exists server-side.
7. Abandoned mid-setup (fix pass C): the role stays `store_owner` with no store, but because a `customers` row exists `onboardingStateProvider` reads `completedCustomer`, so the account is a shopper everywhere and is not held. `storeSetupPendingProvider` (onboarding_providers.dart) is true; the router lets such an account onto `/onboarding/business-setup` (lead hunk), the three entries read "Continue store setup" (`youResumeStoreAction`, rail caption `youResumeStoreCaption`), and `confirmAndOpenStore` skips the dialog and the role write. First run (no `customers` row) still reads `needsStoreProfileSetup` and is held.

## Map of the code
**Auth core**
- `services/supabase/auth/auth_service.dart` - `SupabaseAuthService`; live: `signInWithGoogle`, `signOut`, getters. Unused: `signInWithOAuth`, `updateUserMetadata`, `isSessionValid`, `refreshSession`, `getAccessToken`, `onAuthStateChange`, `verifyOTP`, `getMFAFactors` (`:77-194`).
- `services/supabase/auth/auth_redirect_config.dart` - callback URIs, `isAuthCallbackUri` (used by platform's deep_link_parser.dart:11), `safeInAppPath` (also rejects `/onboarding/*`), `onboardingPathPrefix`, `withReturnPath(path, returnPath)`, `returnPathOf(uri)` (the `from` on sign-in/callback/onboarding routes, else the route itself).
- `providers/supabase_auth_providers.dart` - the two base providers; must not import router or UI.
- `providers/auth_user_state.dart` - `AuthUserState`, `authUserProfileProvider`, `authUserStateProvider`.
- `providers/onboarding_providers.dart` - `AppOnboardingStep`, `onboardingStateProvider` (the single source of truth; `store_owner` + no store + a `customers` row reads `completedCustomer`), `storeSetupPendingProvider` (that case; deliberately not `autoDispose`, because the router `ref.read`s it).
- `providers/auth_provider.dart` - re-exports base providers; `authProvider`/`AuthNotifier` (`signInWithGoogle`, `signOut`, `switchRole`), `appUserStreamProvider`, `appStoreStreamProvider`.
- `Models/auth_user.dart` - `AppAuthUser` (state type of `authProvider`).

**Roles** - `features/roles/role_repository.dart` (`UserOnboardingProfile`, `RoleRepository.fetchUserOnboardingProfile`, `setUserRole`); `role_provider.dart` (`roleRepositoryProvider`, `userRoleProvider`, `UserRoleNotifier`); `role_selection_screen.dart` (2i/4h: `_RoleCard`, `_RoleCardDesktop`, `_ValuePanel`, `_BlockingState`, `_RailAndLanguageRow` :607, `_LanguageToggle` :1354).

**Onboarding** - `features/onboarding/onboarding_scaffold.dart` (`OnboardingScaffold` :113: title/subtitle/step rail/pinned footer/onBack; `_HeadRow` :401 with the EN/AR toggle on every mobile screen :204-214; `_LanguageToggle` :738 writes `languageProviderInstance` :794). Used by sign-in, callback, `UserProfileForm`, merchant's `AddBusiness`. `Widgets/Froms/sign_in_page.dart`. `ui/auth/auth_callback_page.dart`. `features/customers/.../customer_setup_screen.dart`, `features/stores/.../store_setup_screen.dart` (thin gates: signed out -> `SignInPage`). `Widgets/Froms/user_profile_form.dart` (`UserProfileForm`, `_FormPalette.signage/themed`, `_PhotoRow` 512 px pick :150-158, `_CategoryChip`, `_SwitchRoleLink` :1200; metadata keys `city`, `favorite_categories` :83-84).

**You / account**
- `ui/pages/User/you_page.dart` - `AccountRoutePage`, `YouPage` (state switch), `_YouBody`, `_YouProfileCard(isStoreOwner)` (shopper: one "Edit" chip → `/EditProfilePage`; owner: "Edit store" → `/EditStoreProfilePage` and "Edit personal details" → `/EditProfilePage`, as a `Wrap` under the identity), `_EditChip(label)`, `_YouAvatar`, `_YouSettings` (language, theme, Business row for an owner or "Open a store" for `youCanOpenStoreProvider`, sign out), `_BusinessRow` (push `/Dashboard`), `_YouPending`, `_YouMessage`.
- `you_data.dart` - `youCanOpenStoreProvider` (completed shopper with no store row), `youSavedCountProvider`, `youActiveOrderCountProvider`, `youCartItemCountProvider` (also tab.dart:653), `youUnreadChatCountProvider`, `youReviewImpactProvider`, `youLatinInt`, `youLocaleInt`. Null means not loaded, never 0.
- `you_sections.dart` - `YouTileGrid`, `YouReviewsCallout`, `YouSettingsRow`, `YouSettingsRule`, `confirmAndOpenStore(context)` (the feature 15 entry: dialog, `switchRole(true)`, go to store setup), `showYouChoiceSheet` (reused by settings and the 4f rail).
- `web/account_desktop_page.dart` (`AccountDesktopPage`, `_OrdersPane`, `_OrdersTabs`), `web/account_desktop_rail.dart` (`AccountDesktopRail`, `_ProfileCard(isStoreOwner)` (shopper: whole card → `/EditProfilePage`; owner: not tappable, two `_ProfileEditLink`s), `_BusinessSwitch`, `_OpenStoreSwitch`), `web/account_desktop_data.dart` (commerce's since 2026-09-14: `AccountOrder`, `AccountOrdersSplit`, `accountOrderTotalProvider`, `accountPlacedLabel`).
- `delete_account_data.dart` — the `delete_my_account` client: `DeleteAccountService` (`isAvailable` probes with `p_confirm: false`, which the function refuses before it writes; `delete({closeStores})`), `DeleteAccountOutcome` (`deleted` / `mustCloseStores` / `storeHasOpenOrders` / `sessionGone` / `failed`), `DeleteAccountStore`, `deleteAccountFunctionMissing` (PGRST202/PGRST203/42883), `deleteAccountServiceProvider`, `deleteAccountAvailableProvider`. Decodes with `MarketplaceOperationResult.fromMap`; server `warnings` are never displayed, only their code before the colon (`open_orders_anonymised`).
- `delete_account.dart` — `DeleteAccountBand` (the `/Settings` foot; `SizedBox.shrink()` until the probe answers), `showDeleteAccountFlow` (owns the unconditional sign out, `_clearAccountCaches`, `go('/SignInPage')` and the done snackbar), `_DeleteAccountSheet` (`_Stage.explain` → what goes / what stays / owner note / checkbox → `working` → `closeStores` (shops named) / `blocked` (order refs, no retry) / `failed` (retry) / `sessionGone`), `_SheetTitle`, `_Lead`, `_Paragraph`, `_Block`, `_NamedRow`, `_DestructiveButton`, `_QuietButton`.
- `settings_page.dart` (`SettingsPage`; owner: "Edit store" and "Edit personal details" rows, everyone else: "Edit profile" → `/EditProfilePage`; "Open a store" above Sign out; reset language to device; `DeleteAccountBand` last), `edit_profile_screen.dart` (`EditProfilePage`, name + phone + photo; email is not editable), `user_profile.dart` (legacy `UserProfile`), `ui/pages/more.dart`.
- `features/stores/store_setup/store_setup_screen.dart` - `StoreSetupScreen`: signed-out gate, then merchant's `AddBusiness(isOnboarding: true)`. Its `ref.listen` on `onboardingStateProvider` invalidates `appStoreStreamProvider` when the step becomes `completedStoreOwner`.

**Favourites** - `ui/pages/User/favorite.dart` (`FavoritePage`, Products/Stores tray, `_FavouriteStoreRow`, `_StoreFavouriteButton` waits for hydration :768); `providers/unified_favorites_provider.dart` (`FavoritesState`, `FavoritesController`, derived family providers, `storeFavoriteCustomersProvider`, `storeFavoriteCountProvider`); `services/.../favorite_repository.dart`; `ui/Notification/favorite_heart_button.dart` (`FavoriteHeartButton`, `showFavoriteFeedback`).
- Toggle path: `toggleStore` / `toggleProduct` (unified_favorites_provider.dart:153, :220) set a pending override, then `addFavorite`/`removeFavorite` (favorite_repository.dart:142-158) or the product pair (`:160-235`). Adds select first and then insert into `favorites`; removes delete.
- Read path 1, the hearts and the 2g count: `bindUser` (`:116`), then `observeFavorites` (favorite_repository.dart:18). It streams the whole table, filters `user_id` in Dart and runs `RealtimeMerge.dedupeByLatest`. `_applyRemoteRows` (`:302`) splits the rows by `type` into two id sets, and the family providers (`:359-399`) read those sets.
- Read path 2, the lists on `/FavoritePage`: platform's `getFavorites` / `getFavoriteStores` (streams_providers.dart:851, :879) run separate type-filtered streams and fetch one product or store row per favourite, dropping inactive or missing ones. That is why the counts differ, and why Known issue 11 is two costs.

**Users and customers** - `services/.../user_repository.dart` (`UserRepository`; live: `getUserById`, `updateUser`, `updateUserRole`, `ensureUserExists`), `customer_repository.dart` (`upsertCustomer` live only), `Models/customer.dart` (`CustomerModel`), `Models/user.dart` (`ChangeUseModel` live; `UserModel` unused).

## Who-is-the-user providers
| Name | Type | Source | Status | Watched / read by |
|---|---|---|---|---|
| `supabaseUserStreamProvider` | `StreamProvider<User?>` | supabase_auth_providers.dart:6, `onAuthStateChange` | live, root | auth_user_state.dart:28; sign_in_page.dart:107; auth_callback_page.dart:78; unified_favorites_provider.dart:348; role_selection_screen.dart:176,210; you_page.dart:114 |
| `authStateStraem` | alias of the above | streams_providers.dart:40 (platform) | live | getFavorites :853, getFavoriteStores :881; router.dart:340,388; notification_provider.dart:689 |
| `currentUserIdProvider` | `Provider<String?>` | supabase_auth_providers.dart:12 | live, ~25 files | router.dart:519, checkout, reviews, chat, store orders, you_data.dart:102, setup gates |
| `authUserProfileProvider` | `FutureProvider.autoDispose.family<UserOnboardingProfile,String>` | auth_user_state.dart:20 -> role_repository.dart:33 | live | auth_user_state.dart:44; refreshed by user_profile_form.dart:250, add_business_from.dart:584, auth_provider.dart:196 |
| `authUserStateProvider` | `Provider<AsyncValue<AuthUserState>>` | auth_user_state.dart:27 | live | onboarding_providers.dart:29; role_selection_screen.dart:219; auth_callback_page.dart:77; user_profile_form.dart:298; add_business_from.dart:730; profile_textrow.dart; review_providers.dart |
| `onboardingStateProvider` | `Provider<AppOnboardingStep>` | onboarding_providers.dart:28 | live, the routing and owner/shopper source | router.dart:499,516; navigation_bar.dart:138; tab.dart:702; owner_storefront_page.dart:54; you_page.dart:91; settings_page.dart:116; account_desktop_page.dart:90; profile_page.dart; notification_provider.dart |
| `authProvider` | `StateNotifierProvider<AuthNotifier, AsyncValue<AppAuthUser>>` | auth_provider.dart:78, mirrors `authUserStateProvider` (`:91-129`) | methods live; its state is watched only by dead auth_guards.dart | `.notifier`: sign_in_page.dart:180; you_page.dart:585; settings_page.dart:280; user_profile_form.dart:638; add_business_from.dart:1488 |
| `authStatusProvider` | `Provider<AuthState>` | auth_provider.dart:23 | dead (no reader) | - |
| `appUserStreamProvider` | `StreamProvider.autoDispose<DocumentSnapshot?>` | auth_provider.dart:33, realtime `users` own row | live | you_page.dart:266; account_desktop_rail.dart:171; user_profile.dart:42; checkout.dart |
| `appStoreStreamProvider` | same type | auth_provider.dart:49, `stores` by `owner_id` | live | you_page.dart:602; account_desktop_rail.dart:414; owner_storefront_page, dashboard_data, dash_bord, dashboard_desktop_page, post_from, profile_view, profile_page, orders_sections |
| `userRoleProvider` | `FutureProvider.autoDispose<String?>` | role_provider.dart:13, repeats the 4 reads | live only as the seed of `UserRoleNotifier` | role_provider.dart:35; invalidated auth_provider.dart:190 |
| `userRoleNotifierProvider` | `StateNotifierProvider<UserRoleNotifier, AsyncValue<String?>>` | role_provider.dart:22 | `selectRole` live; state unwatched | role_selection_screen.dart:175 |
| `customerProfileProvider` | `StreamProvider.autoDispose` on `customers` | onboarding_providers.dart:65 | dead | - |
| `splashShownProvider` | `StateProvider<bool>` | onboarding_providers.dart:21 | dead | - |
| `userProvider`, `userByEmailProvider`, `updateUserProvider`, `deactivateUserProvider`, `searchUsersProvider`, `userStreamProvider` | families over `UserRepository` | user_provider.dart:14-74 | dead file | - |
| `userDataProvider` | Firestore `Users` | user_data_provider.dart:26 | dead file | - |
| `currentUserProvider` | `Provider.autoDispose<AsyncValue<User?>>` | notification_provider.dart:688 (messaging) | dead | - |
| `getUserInfo`, `getchangeUser` | identical `FutureProvider`s over `users` | streams_providers.dart:46,55 (platform) | dead | - |
| `isChangeUserNotifer` / `UserRoleProvider` | `ChangeNotifierProvider`, writes `users.role` only | change_notifiiers.dart:21-50 (commerce) | dead | - |
| `SupabaseClientManager().userId` via `supabaseProvider` | non-reactive getter | streams_providers.dart:32; supabase_client.dart:36 | live | getUserOrders :381, getCart :543 |
| `FirebaseAuth.instance.currentUser` shim | Supabase user behind a Firebase name | compat/firebase_auth_adapter.dart:12-16 (platform) | live legacy | reviews_widget.dart:17, review_model.dart:17, messages_model.dart:29, optimize_widgets.dart:233, In_store_cart.dart:107 |
| `storeSetupPendingProvider` | `Provider<bool>` | onboarding_providers.dart: `completedCustomer` with role `store_owner`, a `customers` row and no store | live | router.dart `completedCustomer` case (lead hunk); you_sections.dart `confirmAndOpenStore`; you_page.dart `_YouSettings`; settings_page.dart; account_desktop_rail.dart `_OpenStoreSwitch` |
| `deleteAccountAvailableProvider` | `FutureProvider<bool>` | delete_account_data.dart, one `delete_my_account` probe per app run (deliberately not `autoDispose`; applying the migration mid-session needs a restart) | live | delete_account.dart `DeleteAccountBand` |
| `deleteAccountServiceProvider` | `Provider<DeleteAccountService>` | delete_account_data.dart | live | delete_account.dart `_DeleteAccountSheet._run`; the availability provider |
| `youCanOpenStoreProvider` | `Provider.autoDispose<bool>` | you_data.dart, `onboardingStateProvider` == `completedCustomer` and `authUserStateProvider` profile `hasStoreProfile == false` | live | you_page.dart `_YouSettings`; settings_page.dart; account_desktop_rail.dart |

## Data
| Object | Touched by |
|---|---|
| Supabase Auth (Google OAuth) | `signInWithOAuth` auth_service.dart:47,57; `signOut` :123; `onAuthStateChange` supabase_auth_providers.dart:7; `auth.currentUser` role_repository.dart:84, role_provider.dart:41, user_repository.dart:238 |
| `users` | trigger insert init_schema.sql:613-634; select `role` role_repository.dart:37; upsert role/email/name/photo role_repository.dart:107; realtime stream auth_provider.dart:38; `getUserById` user_repository.dart:55 (edit_profile_screen.dart:121 via firestore_service.dart:99; merge read firestore_service.dart:182); `updateUser` user_repository.dart:85 (firestore_service.dart:215; commerce checkout); `updateUserRole` :119 (firestore_service.dart:49); `ensureUserExists` :236 (firestore_service.dart:43; cart, order, store, POS repos) |
| `user_roles` | select role_repository.dart:115; upsert `onConflict: user_id` :100 |
| `customers` | exists role_repository.dart:38; upsert customer_repository.dart:18 via firestore_service.dart:204 (the only writer in lib) |
| `stores` | exists by `owner_id` role_repository.dart:39; stream auth_provider.dart:54 |
| `public_profiles` view (id, name, photo_url; email/phone NULL) | favorite_repository.dart:346, falling back to `users` :351 (protect_user_contact.sql:160-177) |
| `favorites` (`type` store/product) | realtime streams :18, :114, :257, :278; select+insert `addFavoriteStore` :35/:49, `addFavoriteProduct` :168/:182; delete :81, :219 |
| `saved_posts` | favorite_repository.dart:392-455, no live caller |
| Storage `profile-images` | storage_service.dart:15,21 (backend) via firestore_service.dart:162-167 |
| `products`, `stores` per favourite | getFavorites streams_providers.dart:867; getFavoriteStores :895 |
| RPCs | `delete_my_account(p_confirm, p_close_stores)` — delete_account_data.dart (`isAvailable` probe and the real call). Not applied yet, so it answers PGRST202 and the band is hidden |

RLS that shapes this lane: `users` SELECT own row, a store owner fulfilling that user's order, or admin (protect_user_contact.sql:150-153); INSERT/UPDATE/DELETE own (init_schema.sql:476-481). `customers` own (`:484-489`). `favorites_own FOR ALL USING (auth.uid() = user_id)` (`:551-552`), never widened. `user_roles` own select/insert/update, no delete (fix_auth_role_persistence.sql:22-56); `user_id` is the primary key (`:5`).

## Contracts
### We depend on
- **lead (shared)**: router.dart redirect (`:515-638`), `isPublicAppPath` (`:222`), `signInLocation` (`:254`), `_resolvedAuthenticatedLocation` (`:268`), our route entries; navigation_bar.dart / tab.dart hosting tab 4; `userRepositoryProvider`, `favoriteRepositoryProvider` (repository_providers.dart:24,48); l10n; `AgoraTokens`; main.dart:101 Supabase init.
- **platform**: `Data/firestore_service.dart` (`updateUserProfile`, `changeUser`, `getUserProfile`: the profile save path of both our forms); `streams_providers.dart` (`getFavorites`, `getFavoriteStores`, `getUserOrders`, `getCart`, `unreadMessagesCountProvider`, `authStateStraem`); `language_provider`, `theme_provider`, `localization_helper` (`ref.l`), `compat/firestore_adapter` (`DocumentSnapshot`), `media_url_resolver`, `remote_image_decode`, `error_handler`/`error_mapper`, `snackbar_helper`.
- **backend**: `SupabaseDBService`, `SupabaseClientManager`, `SupabaseStorageService.uploadProfileImage`, `RealtimeMerge.dedupeByLatest`, the RLS above.
- **merchant**: `AddBusiness(isOnboarding:, onComplete:)` for store setup; `OwnerStorefrontPage` hosts `YouPage`; `dashboardStoreProvider`.
- **commerce**: `ShopperOrder`, `orderIsSettled`, `OrdersTab` (orders_data.dart); `account_desktop_orders.dart` cards inside `AccountDesktopPage`.
- **ranking**: `RealtimeRankingService.calculateExplainability` (role_selection_screen.dart:145; onboarding_scaffold.dart:91); `userReviewsProvider` (you_data.dart:107).
- **discovery**: `SearchProductGrid` (favorite.dart:88); `discoverCategoryOrder` (user_profile_form.dart:77). **messaging**: `unreadNotificationsCountProvider` (user_profile.dart:60).

### Others depend on us   (changing these needs a note in the report)
- **everyone**: `currentUserIdProvider`, `supabaseUserStreamProvider` (also re-exported by auth_provider.dart:14), `onboardingStateProvider` and its enum. Role literals `'customer'` / `'store_owner'` are what `onboardingStateProvider` branches on.
- **shells (lead)**: `onboardingStateProvider` decides the tab 4 label and destination (navigation_bar.dart:138; tab.dart:702); `youCartItemCountProvider` (tab.dart:653).
- **merchant**: `OnboardingScaffold` (add_business_from.dart:85); `authUserProfileProvider`/`authUserStateProvider` (`:584-585`, `:730`); `AuthNotifier.switchRole` (`:1488`); `appStoreStreamProvider` (dashboard_data.dart, dash_bord.dart, dashboard_desktop_page.dart, post_from.dart); `YouPage`, `AccountRoutePage`.
- **commerce**: `AccountDesktopPage(showBack:)` (orders.dart:42); `AccountOrder`, `accountPlacedLabel` (account_desktop_orders.dart:71); `appUserStreamProvider`, `UserRepository.updateUser/ensureUserExists` (checkout.dart; cart/order repositories).
- **discovery / storefront / ranking / messaging**: `unifiedFavoritesProvider.notifier.toggleStore/toggleProduct` and `isStore/ProductFavorited[Pending]Provider` (stores_grid.dart:595, top_ranks_section.dart:519, product_card.dart:540, product_detail_media.dart:296, profile_textrow.dart:373, store_reviews_page.dart:119, chat_screen.dart:452); `favoriteStoreIdsProvider` (chat_sections.dart); `FavoriteHeartButton`, `showFavoriteFeedback`; `storeFavoriteCustomersProvider`/`storeFavoriteCountProvider` (profile_textrow.dart:46,402).
- **pos / merchant / ranking**: `UserRepository.ensureUserExists` (servicescoffee_shop_service.dart, store_porvider.dart:355, review_repository.dart).
- **platform**: `AuthRedirectConfig.isAuthCallbackUri` (deep_link_parser.dart:11); `FavoriteRepository`, `CustomerRepository`, `RoleRepository`, `ChangeUseModel`, `CustomerModel` inside firestore_service.dart.

## Rules and traps
- **`onboardingStateProvider` is the only ownership source.** Routing, both shells' tab 4, the owner storefront and 4f all read it. A change to role resolution (role_repository.dart:57-62) changes tab labels and redirects app-wide.
- **Role resolution is strict.** `user_roles` wins; `users.role` counts only when the matching profile row exists (role_repository.dart:123-135), because the signup trigger stamps every new user `'customer'` (init_schema.sql:622). More than one `user_roles` row throws (`:50-52`).
- **Setup "done" means the profile row exists**, not a flag: `hasCustomerProfile` = a `customers` row, `hasStoreProfile` = a `stores` row. `metadata.profile_completed` is written (firestore_service.dart:193-195) but nothing routes on it.
- **Never pass `metadata:` from edit profile.** `updateUserProfile` merges on top of the stored map (firestore_service.dart:180-195); passing a map overwrites keys (edit_profile_screen.dart:177-180). The merge falls back to overwrite when the read fails (Known issue 5).
- **Invalidate the profile after any role or setup write**: `authUserProfileProvider(userId)` and `authUserStateProvider` (role_selection_screen.dart:178-179; user_profile_form.dart:249-251). Expect the step to go `loading`, so the router detours via `/auth/callback` (router.dart:558-561).
- **Onboarding screens are signage**: fixed onboarding canvas in both themes, `ink` roles, no `Theme.of` colour (onboarding_scaffold.dart:10-15). Account pages (2g, settings, favourites, edit) are themed (you_page.dart:9-12).
- **Branch on constraints, not MediaQuery**: the embedded sign-in and the tab can be narrower than the window (onboarding_scaffold.dart:156-163; you_page.dart:126-131).
- **Every mobile onboarding screen carries the EN/AR toggle** (onboarding_scaffold.dart:191-214; role selection's own row :607). Read strings through `ref.l` so the page follows it (auth_callback_page.dart:92-94); callbacks read `AppLocalizations(ref.read(currentLanguageProvider))` (user_profile_form.dart:144-145).
- **`PopScope` is per screen**: sign-in refuses pop while OAuth runs or a session exists (sign_in_page.dart:112, :125-128); the callback always refuses (auth_callback_page.dart:122-123).
- **A pushed tab needs a back door**: `AccountRoutePage` wraps `YouPage` (you_page.dart:57-84); settings, favourites, edit profile and 4f carry `canPop`-guarded back buttons (settings_page.dart:343-345; favorite.dart:428-430; edit_profile_screen.dart:392-394; account_desktop_page.dart:284-286).
- **Favourites: wait for hydration before drawing a toggle** (favorite.dart:768; `isHydrated` unified_favorites_provider.dart:27). A second tap while pending is ignored (`:163-169`). Writes are select-then-insert (favorite_repository.dart:35-57), backed by unique indexes (20260319_favorites_and_chat_hardening.sql:6-11).
- **Three favourite counts legitimately differ**: ids (`youSavedCountProvider` you_data.dart:32) vs rows still present (favorite.dart:27-34).
- **Null is not zero** on every count (you_data.dart:7-11; account_desktop_data.dart:83-89).
- **Name clashes when grepping**: `ResponsiveHelper` is declared in user_profile.dart:23 and helpers/responsive.dart:3; `CreateStoreParams` in create_store_params.dart:7 and ranking's store_review_provider.dart:147.
- **Western digits** for plates (`youLatinInt`), locale digits for prose counts (`youLocaleInt`) (you_data.dart:126-133). Email and phone render LTR (you_page.dart:325).

## Dead code
Files nothing imports (resolved by path). Re-proven 2026-09-15 (a grep of `lib/` for each basename and declared class finds only the file itself). Deletion under README rule 11 is **pending with the lead**: this team's `rm` was refused by the permission system, so the files and their OWNERS lines are still in place.
- `lib/Models/favorite_model.dart`, `lib/Models/favorite_store_model.dart` - Firestore-era models.
- `lib/features/onboarding/models/create_store_params.dart` - unused; see the name clash above.
- `lib/helpers/auth_guards.dart` - `AuthProtectedScreen`, `RoleAwareScreen`; every `AuthRedirects` method returns null (`:16-55`), so anything wired to them is unprotected.
- `lib/helpers/web_google_signin.dart` - `google_sign_in` + `dart:html`; the app uses Supabase OAuth.
- `lib/providers/user_data_provider.dart` - reads Firestore `Users`.
- `lib/providers/user_provider.dart` - six providers; sole caller of `UserRepository.getUserByEmail/deactivateUser/searchUsers` (`searchUsers` selects the whole table, user_repository.dart:185-199).
- `lib/ui/Notification/more_screen_state.dart`.

Dead paths inside live files: `authStatusProvider`, `customerProfileProvider`, `splashShownProvider` (above); `UserModel` (Models/user.dart:5-53); `SupabaseAuthService` methods listed in the map; `UserRepository.createUser/deleteUser/getUsersByRole/getUserCount`; `CustomerRepository.getCustomerById/streamCustomerById`; `FavoriteRepository.isFavorite`, `getUserFavoriteProducts`, `isFavoriteProduct`, `getStoreFavoriteCount`, the `saved_posts` block (`getUserFavorites`/`isFavoriteStore` are called only by dead platform `features_provider.dart`); `favoriteProductIdsProvider`; `UserProfileForm(isOnboarding: false)` and `_FormPalette.themed` (only caller passes true, customer_setup_screen.dart:19); `SignInPage.onLoginSuccess`, `RoleSelectionScreen.onRoleSelected` (never passed); `user_profile.dart` `_showComingSoon` (`:365`). Outside the lane: `ui/WebUI/web_Profile.dart` (storefront) has no importer, though sign_in_page.dart:82-85 and you_page.dart:21-25 still cite it.

## Known issues
| # | Issue | Where | Status |
|---|---|---|---|
| 1 | Owner's "Saved by N" and favourite-customers sheet can only see the owner's own favourite: `favorites_own` limits SELECT to `user_id = auth.uid()`, and the stream filters `store_id` in Dart. The `public_profiles` fallback is correct but never gets other users' ids | init_schema.sql:551-552; favorite_repository.dart:278-296; unified_favorites_provider.dart:401-413; profile_textrow.dart:46,67,402 | open bug, needs backend |
| 2 | Web OAuth returns to `https://myagoraz.com/auth/callback` whatever origin the user started on (live site is myagoraz.web.app). No `MYAGORAZ_WEB_APP_ORIGIN` define found in the repo; firebase.json has no site/target. Breaks unless myagoraz.com serves the same app and the origin switch keeps the session | auth_redirect_config.dart:11-18, :40; auth_service.dart:39,47-51 | risk, not verified, needs CTO |
| 3 | Post-sign-in destination lost on web: `from` is honoured only on `/SignInPage`; OAuth lands on `/auth/callback`, whose redirect drops it | router.dart:254-266, :566-579; auth_redirect_config.dart:42-46 | fixed 2026-09-14 for returning users; for a brand-new guest through onboarding, fix pass C 2026-09-17 (accounts files done, router hunks pending with the lead) |
| 4 | A shopper's profile save blanks `customers.photo_url` (and `name` to '') unless a new photo is picked: `CustomerModel.toMap` writes every column, `updateUser` guards nulls | Models/customer.dart:24-33; firestore_service.dart:204-212 vs user_repository.dart:95-102 | latent bug (nothing reads it yet), platform file |
| 5 | Metadata merge degrades to overwrite: a failed read leaves only the caller's keys, and edit profile then writes `{}` over `users.metadata` (and `customers.metadata`). Client read-modify-write also races | firestore_service.dart:180-195, :210, :221; user_repository.dart:100 | open bug, platform file |
| 6 | Photo upload failure is swallowed; both forms report "saved" without the photo | firestore_service.dart:169-171; edit_profile_screen.dart:203-204; user_profile_form.dart:258-266 | open bug, platform file |
| 7 | Every role write re-stamps `users.name`/`photo_url` from Google metadata, so a setup "switch role" reverts a typed name | role_repository.dart:85-110; firestore_service.dart:46; auth_provider.dart:174 | low bug |
| 8 | Favourite toggle messages and the `'Customer'` fallback are hard-coded English, shown verbatim on 5 screens | unified_favorites_provider.dart:149, 203-205, 214, 273-275, 284; favorite_repository.dart:385; showFavoriteFeedback callers chat_screen.dart:460, store_reviews_page.dart:126, profile_textrow.dart:342,378, product_detail_media.dart:287,303 | open bug, needs strings |
| 9 | Order and cart streams read the user id non-reactively; a consumer kept alive across sign-out/sign-in can show the previous account | streams_providers.dart:379-388, :541-548; you_data.dart:43,57 | risk, not verified, platform |
| 10 | 4 queries per launch with no cache; `userRoleProvider` repeats them when role selection mounts | role_repository.dart:35-40; role_provider.dart:13-19 | perf risk |
| 11 | Favourite streams subscribe to the whole table and filter in Dart; the Favourites page reads one product/store per favourite on every change | favorite_repository.dart:18-26, :114-123, :257-266; streams_providers.dart:860-876, :888-904 | perf risk |
| 12 | Role Continue and setup switch flash `/auth/callback` before the next step | role_selection_screen.dart:178-188; router.dart:558-561 | UX risk, not visually verified |
| 13 | ~~Owner's Edit target differed: 2g chip and 4f card -> person, Settings row -> storefront, same label~~ | you_page.dart `_YouProfileCard`; account_desktop_rail.dart `_ProfileCard`; settings_page.dart `_SettingsBody` | fixed 2026-09-15: owners see "Edit store" and "Edit personal details" in all three (strings pending with the lead) |
| 14 | `/FreeUser` `UserProfile` draws a permanent "No messages / Loading..." block and English fallbacks | user_profile.dart:135, :433-449, :51-52, :87 | cleanup, URL-only page |
| 15 | Stale public-copy rationale: follows "unapplied", "nothing writes ranking scores", helpful term "0"; CLAUDE.md says applied and pg_cron writes scores. Several sign-in/role strings also over-claim (tracking wording, "switch later", untested following) | sign_in_page.dart header; role_selection_screen.dart header; strings listed in reports/accounts.md 2026-09-15 | copy proposal filed 2026-09-15, awaiting CTO approval (feature 16) |
| 16 | Role selection keeps its own frame and a second `_reviewsToFullStrength` | role_selection_screen.dart:143-154; onboarding_scaffold.dart:84-100 | maintenance risk |
| 17 | A shopper who taps "Open a store" and abandons setup stays `store_owner` with no store. The router then holds every route (orders, cart) on store setup until they finish or tap "Not a business owner?" | router.dart redirect `needsStoreProfileSetup`; you_sections.dart `confirmAndOpenStore`; add_business_from.dart footer | fixed in fix pass C 2026-09-17: `completedCustomer` + `storeSetupPendingProvider`, resume from "Continue store setup" (router hunk pending with the lead; not verified signed-in) |

| 18 | Delete my account says "deleted" and "nobody can bring it back". That is only true once the `auth.users` row goes: SQL alone cannot remove it on a normal Supabase project (backend, 2026-09-21, Needs from the CTO 2 and 3). Until read-only check 2 reports `can_delete_auth = true` or the `delete-account` edge function is deployed, the credential still works after the rows are gone | delete_account.dart strings `deleteAccountLead`, `deleteAccountDone`; 20260921_delete_my_account.sql | ship gate, with the CTO |

CLAUDE.md contradictions found: the non-spec screens table ("Sign in ... 0 AgoraTokens uses", "Not started") is stale; sign-in, callback and setup are on the token frame (sign_in_page.dart:61-65; auth_callback_page.dart:36-37), as CLAUDE.md's later "done 2026-09-12" section says. The tab cite `navigation_bar.dart:55` is now `:75`.

## Where to start for common changes
- **Sign-in button, copy or layout**: sign_in_page.dart `_SignInActions` :303 and `_WhatAnAccountIsFor` :222; frame in onboarding_scaffold.dart. Keep `_handleSignIn` :172 as is.
- **Where a user lands after sign-in**: `onboardingStateProvider` onboarding_providers.dart:28, then the lead's router.dart:268-294 and :549-622.
- **A new onboarding step**: add to `AppOnboardingStep` and `onboardingStateProvider`, a route (lead), the callback's `_targetLocationFor` auth_callback_page.dart:161, and `YouPage`'s switch you_page.dart:93.
- **Role storage**: role_repository.dart `fetchUserOnboardingProfile` :33 / `setUserRole` :83 (plus `switchRole` auth_provider.dart:167 through firestore_service.dart:27).
- **Profile fields**: user_profile_form.dart `_buildFields` :382 and `_optionalMetadata` :191; edit_profile_screen.dart `_saveProfile` :181; the write is firestore_service.dart:146.
- **2g tiles, counts, settings rows**: you_sections.dart `YouTileGrid` :51; counts you_data.dart; rows you_page.dart `_YouSettings` :460; 4f rail account_desktop_rail.dart :63.
- **Favourite behaviour**: `FavoritesController` unified_favorites_provider.dart:110; storage favorite_repository.dart; lists `getFavorites`/`getFavoriteStores` (platform).
- **Sign out**: auth_provider.dart:132, callers you_page.dart:562 and settings_page.dart:257 (keep both confirm dialogs identical).
- **Delete my account**: `delete_account_data.dart` for the RPC contract and the outcome kinds, `delete_account.dart` for the sheet and for everything that happens after success (sign out, cache clearing, routing). The entry point is `/Settings` only, on both shells. Any change to the refusal codes is backend's `20260921_delete_my_account.sql` first.
