# Team `merchant` - reports

Append-only. Newest entry at the bottom.

## 2026-09-14 - Team formed: state of the lane
- **Built:** none - baseline
- **Fixed:** none - baseline
- **Planned:** (the lane's backlog, from CLAUDE.md open items and the baseline read; map: `docs/engineering/teams/merchant.md`)
  - `bug` - Saving the store form resets `stores.rating` and `stores.review_count` to 0 and overwrites `description` with "Store located in <city>". `saveStoreDraft` builds a fresh `StoreModel` (store_porvider.dart:372-391) and `updateStore` sends the full `toMap` verbatim (store.dart:66,69-70; store_repository.dart:352-362; db_service.dart:255). The `update_store_stats` trigger (attached AFTER INSERT/UPDATE/DELETE on `reviews`, 20260317_fix_top_ranks_and_rls.sql:77-102) restores rating and count only on the next review change. Fix on our side: build the update with `existing.copyWith(...)` and keep `existing.description`. The durable fix is storefront's (below).
  - `bug` - Catalogue groups report "saved" when nothing saved. `createProductType` swallows every failure (product_provider.dart:125-128,137-140,157-161), and product_type.dart:358-366 then shows success and leaves for `/Dashboard`. Make it return or throw, and localise the failure.
  - `bug` - Rank captions print the English category token in Arabic (dashboard_kpis.dart:173-175; dashboard_desktop_data.dart:46-55). Pass it through `localizedCategoryTitle`, as the header and nav now do.
  - `bug` - The `/ProductType` fulfilment panel reads `selectedCategoryProvider` (product_type.dart:283), which is null unless the store form ran this session, so a cafe is told "delivery". Read the owner's store category instead.
  - `bug` - Store and product photos are decoded at full size in the dashboard logo tiles and the manager grid (dashboard_header.dart:294; dashboard_desktop_nav.dart:291; edit_product_fileds.dart:767). Apply `coverDecodeWidth` / `remoteImageWebRender`.
  - `bug` - English strings shown verbatim: the location resolver's messages (store_porvider.dart:154-298, shown at add_business_from.dart:427-441), `_handleSubmit`'s throws (product.dart:740,744), and exceptions in snackbars (product.dart:727; add_business_from.dart:612). Map them to status codes and localise at render.
  - `bug` - "Add product" on the dashboard opens the manager, not the form (dashboard_actions.dart:56-58; dashboard_desktop_page.dart:265-269). Route it to `/AddProduct`, or relabel it "Products".
  - `bug` - The newest review's relative time is singular-only (dashboard_desktop_orders.dart:553-567). Move it to `_countPhrase` forms.
  - `risk` - `/ProductType` has no back button although it is pushed (product_type.dart:187-190; product.dart:464). Save `go`s to `/Dashboard` and drops the add form (`:366`). Add `onBack` when `canPop`, and pop back to the caller after save.
  - `risk` - The store form has no rollback after updating an existing store (add_business_from.dart:595-610). Once issue 1 is fixed, a partial update is harmless. Re-check then.
  - `risk` - One store per owner is assumed in four `.first` reads (product_provider.dart:135; store_porvider.dart:357; router.dart:363; streams_providers.dart:88) but not enforced by the schema.
  - `risk` - The add form cannot list a product at stock 0 (validator_provider.dart:223), while the editor can. It needs a CTO call; the fix is one threshold.
  - `risk` - `lib/ui/store/products/product_view.dart` is routed (router.dart:949) but nothing pushes it. It would throw on the first card: it reads camelCase keys off raw rows (product_view.dart:114-115,195), and it lists the whole marketplace. Delete it, with the route (a lead edit).
  - `risk` - Dead code that could be wired back in (`ProductManager.saveProduct` writes `quantity` without `stock_count` and would bring back the stock bug). Delete the dead files `ui/store/products/edit_product.dart` and `ui/store/products/map_dialog.dart` (no importers, checked by path) and the dead symbols listed in the map (`MapListOption`, `ProductManager.saveProduct`, `ProductProducttypProvider`, five unused `StoreManager` methods). Fix the stale comments about unapplied migrations and the dev-only top_ranks writer (map, Known issue 16).
  - `proposed feature - needs CTO approval` - Bring the store form's dashboard composition (`/EditStoreProfilePage`, add_business_from.dart:1526-1917, legacy `MyTextfiled`/`CloudButton`) onto `merchant_form_parts.dart`, so the four owner tools read as one.
  - `proposed feature - needs CTO approval` - Resize product and store photos on upload in the merchant forms (CLAUDE.md open item; `MediaUploader` is platform's, so it is a joint change).
- **Needs from the lead:**
  - OWNERS: `lib/ui/store/products/product_view.dart` is a shopper-facing grid that pushes `/product/:id` (product_view.dart:226). By meaning it is storefront's, not merchant's; or delete it and its `/ProductView` route (router.dart:56,948-958).
  - CLAUDE.md corrections:
    - "`stock_count` defaults to 0 and the product form never writes it" (Found by the 4a-4f batch) is out of date: both forms write it (product.dart:811-812; edit_product_fileds.dart:1450-1451).
    - The deliberate U+200E note lists only the ranking copy. dashboard_desktop_orders.dart:277 has a fifth deliberate mark.
  - No new strings are needed for the bugs above except the plural forms for relative time (shared with feed's use of `minutesAgo`/`hoursAgo`/`daysAgo`) and localised failure strings for the location resolver. The exact keys will come with that task.
- **Needs from other teams:**
  - storefront -> `lib/Models/store.dart` / `store_repository.dart` - `toMap` (`:54-78`) is used as a full-row UPDATE and writes trigger-owned `rating`/`review_count`. Offer an update map without those columns (or have `updateStore` drop them), so no caller can reset them.
  - storefront -> `lib/Models/product.dart` - `toInsertMap` is also the UPDATE map and skips empty `offer_text`/`photo_url` (`:198-203`), so a cleared offer text never persists. It needs an explicit clear for updates.
  - backend -> consider making `stores.rating`/`review_count` non-writable by clients (the trigger owns them), and decide whether `stores.owner_id` should be unique. Schema only; the app must keep working unmigrated.
- **Needs from the CTO:**
  - Decision: may the add-product form list a product at stock 0?
  - Decision: delete `/ProductView` and `product_view.dart`?
  - Approval (or not) for the two proposed features above.
- **Files touched:** `docs/engineering/teams/merchant.md`, `docs/engineering/reports/merchant.md`
- **Verified:**
  - Ran `tool/check_team_ownership.sh merchant` (24 files) and read every file in full.
  - Resolved importers of each file by import path, not basename.
  - Traced each save path hop by hop into the repositories, the models, `db_service.update` (passes the map through unchanged), the migrations (`stores` columns, `update_store_stats` trigger, RLS, buckets, realtime publication) and the router entries.
  - Reviewed `git status`/`git diff` of the 5 uncommitted files: localisation/RTL only.
  - One-pass en/ar parity check over the 247 `AppLocalizations` names our files use: no key missing from either map. The only 2 flagged names are plural helpers (`storeMovedThisMonth`, `checkoutItemCount`) built from other keys.
  - Invisible-character scan of all 24 files: one U+200E, deliberate (dashboard_desktop_orders.dart:277).
- **Not verified:**
  - Nothing was run: no analyze, build, test or app.
  - Visual rendering and RenderFlex overflow.
  - Whether the rating/review_count reset is visible on the live database (no SQL access; inferred from code and migrations).
  - The `ProductView` crash is from reading, not execution.
  - The live RLS and storage policies as applied.
  - Whether realtime delivers `products` events on every platform, which the manager grid relies on to refresh.

## 2026-09-14 - Fix pass batch 1: store edits wiping stars, silent catalogue save, stock 0, dashboard captions and photos, Add product route
- **Built:** the add-product form lists a product at stock 0 (CTO approved): `_stockValid` in `Widgets/Froms/product.dart` accepts 0-9999; 0 writes `quantity = 0` and `stock_count = 0`, as the editor does.
- **Fixed:**
  - **Editing a store reset its stars, review count and description.** `saveStoreDraft` built a fresh `StoreModel` (rating and count default to 0) with an invented "Store located in <city>" description, and `updateStore` wrote every column. The update now starts from `existing.copyWith(...)`, and `updateStore` drops `_serverOwnedColumns` (`id`, `rating`, `review_count`, `ranking_score`, `created_at`) before writing. All four `updateStore` callers were checked. The create path writes `description: ''`. (This batch held `store_repository.dart`, normally storefront's.)
  - **Catalogue groups said "saved" when the save failed.** `createProductType` now throws when signed out, when no store exists, when the update fails, or when a save is already running; the screen shows `productTypesSaveFailed` and keeps the typed groups. Its English event-bus notices are gone.
  - **Arabic dashboard rank captions showed the English category** on phone (`dashboard_kpis.dart`) and desktop (`dashboard_desktop_data.dart`). Both render `localizedCategoryTitle`; the raw value keys the provider.
  - **Dashboard logo tiles and the product manager grid decoded photos at camera size.** They now use `coverDecodeWidth` (with `remoteImageWebRender` on the network images).
  - **"Add product" opened the product manager** on phone and desktop. Both now push `/AddProduct`.
- **Planned:** localise remaining verbatim English errors; `/ProductType` fulfilment panel and back behaviour; plural relative time. **Proposed - needs CTO approval:** a description field on the store form (neither composition has one).
- **Needs from the lead:** none (no strings). Map corrections are recorded in the lead's copy of this entry's source report.
- **Needs from other teams:** storefront -> `Models/store.dart` `toMap` is still full-row; `updateStoreRating` has no callers. storefront/discovery -> new stores have an empty description, so searching a city name no longer finds a new store (no invented copy). backend -> optionally revoke client writes to `stores.rating` / `review_count`.
- **Needs from the CTO:** none
- **Files touched:** `store_repository.dart`, `store_porvider.dart`, `product_provider.dart`, `Widgets/Froms/product.dart`, `edit_product_fileds.dart`, `dashboard_actions.dart`, `dashboard_kpis.dart`, `dashboard_header.dart`, `web/dashboard_desktop_page.dart`, `web/dashboard_desktop_data.dart`, `web/dashboard_desktop_nav.dart`
- **Verified:** team parse check (11 files) and invisible-character scan clean. Lead reviewed the store-save and group-save diffs and confirmed `StoreModel.copyWith` accepts every field passed. **Not verified:** rendering; the save-failure path at runtime; analyze runs at batch end.

## 2026-09-15 — Lead fix: the owner's product-type grid retried the wrong provider
- **Built:** none
- **Fixed:** `_ProductTypeGrid` (`lib/ui/pages/profile/product_row.dart`) watches `getProductsFamily((storeId:, productType:))`, but its error branch's Retry refreshed `getProducts` (the all-products stream), so Retry reloaded data the grid does not show. Platform made `getProductsFamily` report failures on 2026-09-15, which made that branch reachable. Retry now invalidates the watched family with the same parameters. Found by platform, applied by the lead.
- **Planned:** none
- **Needs from the lead:** none
- **Needs from other teams:** none
- **Needs from the CTO:** none
- **Files touched:** `lib/ui/pages/profile/product_row.dart`
- **Verified:** `bash tool/team_verify.sh` on the file: PASS (parse, strings, invisible characters, owners). `storeId` and `productType` are the widget's own fields.
- **Not verified:** not run; the error state has not been seen on screen.

## 2026-09-15 — Store description (feature 14), edit-store page on the owner form parts (feature 16, merged into 14), shopper back arrow on store setup, dashboard freshness from createdAt
- **Built:**
  - **A description on both store forms.** `_buildDescriptionField` in `lib/Widgets/Froms/add_business_from.dart` sits under the store name in "Your store", in both compositions.
    - **Limit:** up to 300 characters (`_descriptionMaxLength`, counted in grapheme clusters), enforced by a `LengthLimitingTextInputFormatter`. A counter under the field shows how many are used, in Western digits (`AgoraTokens.numerals`).
    - **Field:** marked "Optional", multiline, up to 4 lines. It is pre-filled from `storeModel` or from the snapshot.
    - **Saving:** the text is trimmed and passed as `saveStoreDraft(description:)` (`lib/providers/store_porvider.dart`). An update writes `description ?? existing.description`; a create writes `description ?? ''`. The form sends null until it holds the store's own description (`_descriptionOwned`: set by the prefill or by typing). So the onboarding step, and a route whose store read failed, cannot blank a description they never showed.
    - **Why `_descriptionOwned` exists:** `AddBusiness` can open with no `storeModel` while the owner already has a store: the onboarding step, `/AddBusiness`, `_EditStoreProfileRoute`'s error branches. `saveStoreDraft` still finds that store and takes the update branch. Without the flag, the empty box would overwrite the stored description. Do not simplify it away.
    - **A longer description already on the store** is not cut by the formatter. Saving it is refused with `storeDescriptionTooLong`.
  - **Column check.** `stores.description` is `TEXT NOT NULL DEFAULT ''` (`20260314_init_schema.sql:62`), so **blank is saved as `''`, not null** (see Needs from the CTO). `StoreModel` already carries it: `toMap`, `fromMap` and `copyWith` include it, and `StoreRepository._serverOwnedColumns` does not strip it. So `updateStore` and `createStore` write it with no storefront change.
  - **The edit-store page is rebuilt on `merchant_form_parts.dart`.** `_buildDashboardForm` is now a `MerchantFormFrame` holding the onboarding composition's three sections, in the same order, with the same labels, notes and validation. It is painted with `MerchantSection`, `MerchantTextField`, `MerchantChoiceChip`, `MerchantPanel(+Header)`, `MerchantPanelAction`, `MerchantProgressLine` and `MerchantPrimaryButton`.
    - **One copy of the shared logic** now serves both compositions, so they cannot drift: `_categoryGroups`, `_chooseCategory`, `_pinBody`, `_pinActionLabel`, `_storeMediaUploader` (the unchanged `MediaUploader` call), `_buildDescriptionField` and `_buildHoursField`.
    - **Room for feature 11:** `_buildHoursField` is the one method both compositions call for opening hours. The weekly editor replaces it once storefront's `OpeningHours` lands. Nothing was built for it.
  - **`MerchantTextField.inputFormatters`** (`lib/Widgets/Froms/merchant_form_parts.dart`) is a new optional named parameter, passed to the `TextField` as given. Every importer was checked: pos `systems/edit_table_v2.dart`, feed `Froms/post_from.dart`, and our `product.dart`, `edit_product_fileds.dart` and `product_type.dart`. None needs a change.
  - **Accounts' diff** is applied verbatim in `_buildOnboarding`. `OnboardingScaffold` accepts null for all three parameters: `stepLabel` is `String?`, `stepProgress` is `double?` and `onBack` is `VoidCallback?`, and with both step values null `_hasRail` is false, so no rail is drawn. `hasCustomerProfile` is a field of `UserOnboardingProfile` (`features/roles/role_repository.dart`), which `AuthUserState.profile` carries.
    - **Effect:** a shopper opening a store sees no "Step 2 of 2", and gets a back arrow that opens the existing switch-back dialog. The arrow is hidden while a save runs.
    - **First run is unchanged.** The doc comment that said "There is no onBack" is rewritten.
  - **Ranking's request** (their 2026-09-16 entry): `dashboardStandingFrom` counts freshness from `review.createdAt`, as `public.ranking_score` counts `created_at`. The stale headers in `dashboard_data.dart`, `dash_bord.dart` and `web/dashboard_desktop_climb.dart` now say the server writes scores and `calculateExplainability` is only for breakdowns. They also correct two out-of-date claims: the wording term is wired at weight 0, and the helpful term's migration is applied. The optional sentiment diff was skipped, as instructed.
  - **Before and after, edit-store page** (`/EditStoreProfilePage`, also `/AddBusiness`, the add-product gate and the legacy profile page with no store):

    | What | Before | After |
    |---|---|---|
    | Frame | `Scaffold` + centred scroll, 550 cap, no back affordance | `MerchantFormFrame`: header with back arrow when `canPop` (pops), 424 cap below 900 and 700 above, pinned footer |
    | Title / subtitle | `updateStore` "Update Store" / `synchronizingUpdates` | `youEditStoreAction` "Edit store" with a store (`storeSetupTitle` without one) / `storeSetupSubtitle` |
    | Name | `businessIdentity`, `MyTextfiled` with an icon | "Your store": `storeSetupNameLabel`; error `invalidBusinessName` after the first Save |
    | Description | none | "Your store": new, optional, 300 characters, counter |
    | Category | `DropDown`, alphabetical, English token value | "Your store": grouped chips (delivered / visited), same token list, same writes (`selectedCategoryProvider` + `changeCategorise`), Required marker and missing note |
    | Photo | `MediaUploader` in a card, green tick | "Your store": same `MediaUploader` call and callbacks in a `MerchantPanel`: Required marker, photo note, "already has a photo" note |
    | Address | single line | "Where you are": 2 lines; error `pleaseProvideFullAddress` |
    | City | after the dropdown | "Where you are": error `cityNameTooShort` |
    | Map pin | green or red card; `_locationStatusMessage` text; Filled/Outlined buttons | "Where you are": `MerchantPanel`, the same state machine (`_ensureLocationReady`, `_openLocationSettings`) and the same four action labels; body text from `_pinBody` (Pin ready / missing / denied / blocked / services off / the resolver's message), coordinates in Western digits |
    | Phone | no error shown | "How customers reach you": LTR, Optional, error `invalidPhoneFormat` |
    | Email | no focus node, no error shown | "How customers reach you": LTR, Optional, error `invalidEmailWebsite` |
    | Hours | plain field | "How customers reach you": `_buildHoursField`; error `workingHoursFormatIncorrect` |
    | Progress | bar + status + % at the top of the card | `MerchantProgressLine` above the pinned button |
    | Save | `CloudButton` "SAVE UPDATES" | `MerchantPrimaryButton` `storeEditSave` "Save changes" (`storeSetupSubmit` without a store) |
    | Save path, rollback, success and error snackbars, `onComplete` | `_handleProcess` | unchanged |
    | Prefill | `_populateFromModel` / `_populateFromSnapshot` | unchanged, plus the description |

- **Fixed:**
  - **The edit-store page showed no field errors.** `MyTextfiled`'s `validator` needs a `Form`, and there was none. It now uses onboarding's `_submitted` gating on all six fields, plus the category and photo markers. Known issue 15 (off-system composition): rebuilt, not visually verified.
  - **The edit-store page had no back affordance.**
  - **A shopper opening a store was told "Step 2 of 2".** See Built.
  - **Dashboard freshness counted an edited old review as fresh; the server does not.**
  - **Dead files deleted (README rule 11).** Each was proven unreachable by import path: `lib/Widgets/drop_down.dart` (its only importer was this form), `lib/ui/store/products/edit_product.dart` and `lib/ui/store/products/map_dialog.dart` (no importers in `lib/` or `test/`). `MapListOption` went with `drop_down.dart`. `product_view.dart` is kept (pending a CTO decision).
- **Planned:**
  - **Feature 11:** the weekly hours editor in `_buildHoursField` (both compositions) and a structured value through `saveStoreDraft`, once storefront's `OpeningHours` model and backend's column land.
  - **Still open:** Known issue 7, where the location resolver's English messages are shown verbatim in the pin panel (both compositions now).
- **Needs from the lead:**
  - Strings (4), not added:

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `storeDescriptionLabel` | get | Description | الوصف | add_business_from.dart `_buildDescriptionField` (both compositions) |
    | `storeDescriptionHint` | get | What you sell, and what makes your store worth a visit | ما الذي تبيعه، وما الذي يجعل متجرك يستحق الزيارة | add_business_from.dart `_buildDescriptionField` |
    | `storeDescriptionTooLong` | get | Keep the description to 300 characters or fewer. | اجعل الوصف في حدود 300 حرف أو أقل. | add_business_from.dart `_handleProcess` (snackbar), `_buildDescriptionField` (field error) |
    | `storeEditSave` | get | Save changes | حفظ التغييرات | add_business_from.dart `_buildDashboardFooter` |

    Reused: `storeSetupOptional`, `storeSetupTitle`, `storeSetupSubtitle`, `storeSetupSubmit`, `storeSetupSection*` and their notes, `storeSetupNameLabel`, `storeSetupCategory*`, `storeSetupPin*`, `storeSetupPhoto*`, `storeSetupRequired`, `storeLocation`, `storefrontBanner`, `youEditStoreAction`. Now unused by this form: `updateStore`, `synchronizingUpdates` (still used as a save status), `businessIdentity`, `saveUpdates`, `storeSetupCategoryPick`. Not deleted; grep before removing.
  - OWNERS: remove the entries for the three deleted files (`lib/ui/store/products/edit_product.dart` line 144, `lib/ui/store/products/map_dialog.dart` line 145, `lib/Widgets/drop_down.dart` line 151). The owners check still passed with them in place.
  - Router: none.
- **Needs from other teams:**
  - storefront → none for `Models/store.dart` or `store_repository.dart`: `description` is already written on create and update. For showing it on 2b/4b:
    - A blank description is `''`.
    - Stores saved before the 2026-09-14 fix may still hold the invented "Store located in <city>" (see Needs from the CTO).
    - `teams/storefront.md` §Product detail names `edit_product` and `map_dialog`, now deleted.
  - pos → `lib/systems/providers.dart` doc comment on `selectedCategoryProvider` lists `drop_down.dart` as a writer; that file is deleted.
  - commerce → `teams/commerce.md` lists `map_dialog.dart` among `DeliveryFeeNotifier` importers; deleted.
  - accounts → the diff is applied. The `notBusinessOwner` / `switchToShopper*` copy (their feature 16 proposal) is untouched pending the CTO.
- **Needs from the CTO:**
  - **Blank description: the brief said null.** The column is `NOT NULL DEFAULT ''`, so blank is saved as `''`. Null would need a migration and a model change, which no reader needs (search's `imatch` on `description` is safe with `''`). Recommend keeping `''`.
  - **Confirm the 300-character limit** (the form's rule only; the column has no limit).
  - **Optional clean-up.** Stores saved through the form before 2026-09-14 may carry the invented description "Store located in <city>". Owners now see it pre-filled and can clear it. Or backend can clear it in one statement: `UPDATE stores SET description = '' WHERE description LIKE 'Store located in %'`. Count first with a read-only `SELECT count(*)` using the same filter.
- **Files touched:** `lib/Widgets/Froms/add_business_from.dart`, `lib/Widgets/Froms/merchant_form_parts.dart`, `lib/providers/store_porvider.dart`, `lib/ui/store/components/dashboard_data.dart`, `lib/ui/store/dash_bord.dart`, `lib/ui/store/web/dashboard_desktop_climb.dart`, `docs/engineering/teams/merchant.md`, `docs/engineering/reports/merchant.md`. Deleted: `lib/Widgets/drop_down.dart`, `lib/ui/store/products/edit_product.dart`, `lib/ui/store/products/map_dialog.dart`.
- **Verified:** `bash tool/team_verify.sh --team merchant` on the 6 Dart files:
  - `ok    every file is merchant's`
  - `ok    6 Dart file(s) parse`
  - `ok    invisible characters: 6/6 files add none`
  - `FAIL  missing string getter` ×4: `storeDescriptionHint`, `storeDescriptionLabel`, `storeDescriptionTooLong`, `storeEditSave`. These are exactly the 4 requested above.
  - `ok    strings: 121 uses checked against 1564 AppLocalizations members, 4 missing`
  - `ok    l10n: keys en 1578 -> 1580, ar 1622 -> 1624; Arabic characters 30968 -> 30991 (+23); parity en-only 11 -> 11, ar-only 55 -> 55`. This is a parallel edit to `app_localizations.dart` by someone else; merchant did not touch the file.
  - `ok    462  total` (owners). Re-run after the deletions and the map and report edits; same result. The three deleted paths still in OWNERS do not fail the check.
  - `ref.eyebrow` / `AgoraTokens.eyebrow10` in `_buildDashboardCategoryChooser` are the same calls the onboarding chooser in this file already makes. `add_business_from.dart` has no `Scaffold(` left (`MerchantFormFrame` is the page's only Scaffold).
  - Also checked: no identifier of the removed legacy widgets (`CloudButton`, `MyTextfiled`, `DropDown`, `text_styles` names) remains in the form, and every remaining import is used.
- **Not verified:** nothing has been rendered; RenderFlex overflow at 320 and at 1.6 text scale is unchecked; analyze runs at batch end. The save path and the shopper back arrow have not been run signed-in.

## 2026-09-16 — Weekly opening-hours editor on both store forms (feature 11, CTO approved)
- **Built:**
  - **The editor.** `_buildWeeklyHoursEditor` in `lib/Widgets/Froms/add_business_from.dart` sits in a panel under the free-text hours field, inside `_buildHoursField`. Both compositions use it: onboarding store setup, and edit store / `/AddBusiness`.
    - **Closed by default** for a store with no hours. It then shows one sentence and "Set weekly hours", so first-run setup gets no longer for an owner who skips it. It opens pre-filled when the store has hours.
    - **Open:**
      - A "Same hours every day" switch. It is on for a new set, and for loaded hours that match on every day. Switching it on when days differ copies the first day that has times, counting from Saturday.
      - One "Every day" row, or seven rows in `OpeningDay` order (Saturday first). Weekday names come from `DateFormat.EEEE(locale)` on a UTC reference date, so no weekday keys were added.
      - Each row offers Closed / Open 24 hours / Set times. Closed is hidden in every-day mode, because that would be a week with no open times.
      - Each range is two time buttons (Western digits, `AgoraTokens.numerals`, LTR) and a remove control. "Add more times" appears until there are 6 ranges.
      - A range that runs past midnight is captioned "until 02:00 the next day".
      - "Remove weekly hours" sets the value to null.
    - **Pickers:** `showTimePicker` in dial mode, forced to 24h through `MediaQuery.alwaysUse24HourFormat`, opened on the app theme in both compositions.
      - It fits at 320px. Checked in Flutter's `time_picker.dart`: the portrait dial's minimum is 238 wide, a 320 screen leaves 288, and the dialog sits in horizontal and vertical `SingleChildScrollView`s. Input mode needs 312, so it is not forced.
      - A picked close of 00:00 is stored as 1440 (`24:00`), so "until midnight" is not an overnight range and another range may follow it.
      - Nothing is pre-set: a day gets times only once both pickers return. The 09:00 dial start is not a value.
    - Every row is a `Wrap`, for the 240px a 320 screen leaves inside a panel.
  - **Validation.** Ranges are sorted by open time on every edit. Each day is validated on its own, so the issue appears under that day. `rangesUnsortedOrOverlapping` and `overnightRangeNotLast` read as "These times overlap", `openEqualsClose` as "can't be the same", and `tooManyRanges` as "Up to 6"; any other issue falls back to a generic line. `_openingHoursBlocker` stops the save with that message. It also stops a week with no open times, shown under the editor after the first Save (see Needs from the CTO).
  - **Saving** (`_handleProcess` step 3b):
    - The hours are written only when `_openingHoursChanged`, straight after `saveStoreDraft` returns the store id. That works for an edit and for a create.
    - The write goes through the new `StoreManager.saveOpeningHours({storeId, hours})` in `lib/providers/store_porvider.dart`. It wraps `StoreRepository.updateOpeningHours`, returns `OpeningHoursSaveOutcome` (`saved` / `notMigrated` / `failed`), emits `StoreUpdatedEvent` when saved, and **never throws**. The form's catch block deletes a store created in the same attempt, and an hours error must not do that.
    - `notMigrated` and `failed` show a 6-second warning in place of the success snackbar ("Store saved. Weekly hours can't be saved until…" / "…weren't. Try saving again."). Shown before the success message, the warning would be replaced, because `SnackBarHelper` hides the current snackbar. The rest of the store is saved either way.
    - **Null clears, so it is guarded more strictly than description's `_descriptionOwned`.**
      - `_hoursLoaded` is set by `_populateFromModel`, whose hours may be null, and by `_populateFromSnapshot` only when `OpeningHours.tryParse` returns hours.
      - A value is written when it differs from `_initialOpeningHours`. Null is written only when the form was opened with hours that were set.
      - So the onboarding step, `/AddBusiness` or an error branch cannot clear hours they never showed. An unchanged edit does not ask an unmigrated database on every save.
      - `_initialOpeningHours` moves only in `_onSuccess`, so a create rolled back after a failed photo upload writes the hours again on retry.
    - `saveStoreDraft` is unchanged. Its update branch carries the loaded row's hours through `existing.copyWith` into `updateStore`, which retries without the key on PGRST204. The create branch sends none.
  - **Free text (`working_hours`): kept independent, never generated from the structure.**
    1. Shoppers read it verbatim in either language. Generated text would be in the owner's language only, while storefront renders `opening_hours` in each reader's language.
    2. It carries what a table cannot ("closed on Eid"), and regenerating it would overwrite those words.
    3. It is the fallback wherever the structure is not read: an unmigrated database, a Cairo offset outside the model's 2023–2027 window, and screens not yet moved to `opening_hours`.
    4. `ValidatorProvider` requires it (4+ characters). Keeping it required leaves first-run setup asking exactly what it asked before, and existing text is never touched.
- **Fixed:** none (feature work).
- **Planned:**
  - Once the strings are in and migration 10 is applied, run the flow signed in: set, edit, clear, and an overnight range. Also check the unmigrated warning before applying.
  - **Proposed, needs CTO approval:** a "Fill in from weekly hours" action that writes a summary into the text field only when the owner presses it. It would save typing the hours twice without ever overwriting the owner's words.
- **Needs from the lead:**
  - Strings: 18 new getters.

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `storeHoursWeeklyTitle` | get | Weekly hours | مواعيد الأسبوع | `_buildWeeklyHoursEditor` header |
    | `storeHoursWeeklyNote` | get | Lets shoppers see whether you're open right now. The text above still shows wherever weekly hours aren't available. | تتيح للمتسوقين معرفة ما إذا كان متجرك مفتوحًا الآن. ويظل النص أعلاه ظاهرًا حيث لا تتوفر مواعيد الأسبوع. | `_buildWeeklyHoursEditor` note |
    | `storeHoursSetWeekly` | get | Set weekly hours | تحديد مواعيد الأسبوع | `_buildWeeklyHoursEditor` (closed) |
    | `storeHoursRemoveWeekly` | get | Remove weekly hours | إزالة مواعيد الأسبوع | `_buildWeeklyHoursEditor` (open) |
    | `storeHoursSameEveryDay` | get | Same hours every day | المواعيد نفسها كل يوم | `_buildSameEveryDaySwitch` |
    | `storeHoursEveryDay` | get | Every day | كل يوم | `_buildWeeklyHoursEditor` (row label, same-every-day mode) |
    | `storeHoursSetTimes` | get | Set times | تحديد المواعيد | `_buildOpeningDayRow` chip |
    | `storeHoursAddTimes` | get | Add more times | إضافة فترة أخرى | `_buildOpeningDayRow` |
    | `storeHoursOpensAt` | get | Opens at | يفتح الساعة | `_addOpeningRange`, `_editOpeningRange` (picker title); open button's semantics label |
    | `storeHoursClosesAt` | get | Closes at | يغلق الساعة | `_addOpeningRange`, `_editOpeningRange` (picker title); close button's semantics label |
    | `storeHoursUntilNextDay` | (time) | until {time} the next day | حتى {time} من اليوم التالي | `_buildOpeningDayRow`, under an overnight range; `{time}` is `HH:MM` |
    | `storeHoursIssueOverlap` | get | These times overlap. Change one so they don't. | هذه الفترات متداخلة. غيّر إحداها حتى لا تتداخل. | `_openingHoursIssueText` (day row error, save snackbar) |
    | `storeHoursIssueSameTime` | get | Opening and closing times can't be the same. | لا يمكن أن يكون وقت الفتح هو نفسه وقت الإغلاق. | `_openingHoursIssueText` |
    | `storeHoursIssueTooMany` | get | Up to 6 sets of times a day. | بحد أقصى 6 فترات في اليوم. | `_openingHoursIssueText` |
    | `storeHoursIssueNoneOpen` | get | Set the times you're open, or remove weekly hours. | حدد مواعيد فتح متجرك، أو أزل مواعيد الأسبوع. | `_openingHoursBlocker` (save snackbar), `_buildWeeklyHoursEditor` (after Save) |
    | `storeHoursInvalid` | get | Check the weekly hours before saving. | راجع مواعيد الأسبوع قبل الحفظ. | `_openingHoursIssueText` fallback |
    | `storeHoursNotSavedYet` | get | Store saved. Weekly hours can't be saved until a database update is applied, so shoppers see your text hours for now. | تم حفظ المتجر. لا يمكن حفظ مواعيد الأسبوع حتى يتم تطبيق تحديث لقاعدة البيانات، لذلك يرى المتسوقون نص المواعيد الذي كتبته حاليًا. | `_showSuccessFeedback` |
    | `storeHoursSaveFailed` | get | Store saved, but its weekly hours weren't. Try saving again. | تم حفظ المتجر، لكن لم تُحفظ مواعيد الأسبوع. حاول الحفظ مرة أخرى. | `_showSuccessFeedback` |

    Reused:
    - `storeHoursClosed` ("Closed" / مغلق) and `storeHoursOpen24h` ("Open 24 hours" / مفتوح على مدار الساعة) for the day chips. Storefront added both during this task for the shopper status line, so a rewording there also changes the chips; the meaning is the same.
    - `remove` (tooltip on a range's remove control), `storeSetupOptional`, `operatingHours`, `enterHours`, `workingHoursFormatIncorrect`.
    - The older `closed` getter is en-only (no `'ar'` entry), so it was not used.

    Weekday names use intl's `DateFormat.EEEE`, not new keys: full names in a row label, and no short labels needed.
  - OWNERS: none (no new file). Router, tokens: none.
- **Needs from other teams:**
  - **storefront** (FYI, no change needed): the editor never writes a `00:00` close (a picked midnight is `24:00`). Ranges are sorted. It never saves closed-all-week, and null means "no weekly hours". `updateOpeningHours('')` returning false would read as `notMigrated`, but the form always passes the id `saveStoreDraft` returned.
  - **discovery / storefront** status lines: none from merchant.
- **Needs from the CTO:**
  - Apply migration 10 (`20260916_store_opening_hours.sql`, STATUS §1). Until then an owner who sets weekly hours gets the "can't be saved yet" warning, and the store itself saves.
  - **Decision (made; reverse if wrong):** the editor refuses to save a week with every day closed **when the owner changed the hours** (`_openingHoursNoneOpen`). The server accepts that value, but from this editor it only happens when "Set weekly hours" is pressed and nothing is set, and it would tell every shopper the store is closed. "Remove weekly hours" is how to have none. A store closed for a while would say so in the text. A closed week already stored, which this editor never writes, does not block saving the rest of the store.
  - Confirm the free text stays required when weekly hours are set (reasons under Built).
- **Files touched:** `lib/Widgets/Froms/add_business_from.dart`, `lib/providers/store_porvider.dart`, `docs/engineering/teams/merchant.md`, `docs/engineering/reports/merchant.md`. Deleted: none. Rule 11: the map lists no dead files left in this area (three deleted 2026-09-15; `product_view.dart` is pending a CTO decision). `merchant_form_parts.dart` is unchanged, so no pos or feed importer is affected.
- **Verified:** final run of `bash tool/team_verify.sh --team merchant lib/Widgets/Froms/add_business_from.dart lib/providers/store_porvider.dart docs/engineering/teams/merchant.md docs/engineering/reports/merchant.md`:
  - `ok    every file is merchant's`
  - `ok    2 Dart file(s) parse`
  - `ok    invisible characters: 4/4 files add none`
  - `FAIL  missing string getter` ×18: `storeHoursAddTimes`, `storeHoursClosesAt`, `storeHoursEveryDay`, `storeHoursInvalid`, `storeHoursIssueNoneOpen`, `storeHoursIssueOverlap`, `storeHoursIssueSameTime`, `storeHoursIssueTooMany`, `storeHoursNotSavedYet`, `storeHoursOpensAt`, `storeHoursRemoveWeekly`, `storeHoursSameEveryDay`, `storeHoursSaveFailed`, `storeHoursSetTimes`, `storeHoursSetWeekly`, `storeHoursUntilNextDay`, `storeHoursWeeklyNote`, `storeHoursWeeklyTitle`. These are exactly the 18 getters requested above. The reused `storeHoursClosed` and `storeHoursOpen24h` resolve.
  - `ok    strings: 133 uses checked against 1579 AppLocalizations members, 18 missing`
  - `ok    l10n: keys en 1590 -> 1595, ar 1634 -> 1639; Arabic characters 31222 -> 31269 (+47); parity en-only 11 -> 11, ar-only 55 -> 55`. This is another team's parallel edit to `app_localizations.dart`. Merchant did not touch the file, and an earlier run in this task reported it unchanged from HEAD.
  - `ok    465  total` (owners)
  - Also checked:
    - `analysis_options.yaml` ignores `deprecated_member_use`, so the new `withOpacity` adds no info.
    - intl is imported `show DateFormat`, because intl's `TextDirection` would clash with Flutter's in this file.
    - Picker sizes were read from `C:\src\flutter\packages\flutter\lib\src\material\time_picker.dart`: `_kTimePickerMinPortraitSize` 238×326, `_kTimePickerMinInputSize` 312×196, 16px horizontal inset, and nested scroll views.
- **Not verified:**
  - Nothing has been rendered: the editor at 320px, in RTL and at a 1.6 text scale, the dark onboarding palette on the switch, and the time picker dialog in Arabic.
  - `flutter analyze` has not run (the record-typed palette parameters and the `Switch` `WidgetStateProperty` arguments are parse-checked only).
  - The save path has not been run signed in, and not against either an unmigrated or a migrated database.

## 2026-09-15 — Store form: short steps to create a store, one ordered page to edit it
- **Built:**
  - **One set of fields, arranged two ways, in both palettes** (`lib/Widgets/Froms/add_business_from.dart`). Each field and panel is now built once (`_buildNameField`, `_buildAddressField`, `_buildCityField`, `_buildPhoneField`, `_buildEmailField`, `_buildHoursField`, `_buildDescriptionField`, `_buildCategoryChooser`, `_buildPinPanel`, `_buildPhotoPanel`, all taking a `_FormPass`). They used to exist twice, once per composition. `_buildFormBody` arranges them:
    - **Steps**: creating a store below 900 px (onboarding, and `/AddBusiness` or `/EditStoreProfilePage` with no store).
    - **One page**: editing on any width, and creating at 900 px and up.
  - **Order and grouping (every arrangement):**
    - **Your store:** name, category, photo, then a collapsed **More details** group holding the description.
    - **Where you are:** address, city, pin.
    - **Hours & contact:** free-text hours, the weekly editor (collapsed as before), then **More details** with phone and e-mail.
    - A More details group opens by itself when it already holds text (an edit never hides a stored phone number). It also opens when a refusal points into it. While a field inside it is wrong, its row is drawn in the danger colour.
  - **Step 2 order: address, city, then the pin.** Nothing reverse-geocodes, so the pin fills neither field and there is no data dependency. The typing costs nothing. The pin can raise a permission prompt that fails and needs a retry or Settings, and its panel explains why it matters right above its button. On a phone, city's keyboard Next validates the step; with no pin it scrolls to the pin panel and puts the keyboard away, one tap from "Use my location".
  - **Step bar** (`_buildSectionNav(current:)`, private `_SectionSegment`):
    - Three tappable segments, each a glyph and a bar over the section's name: tick for done, filled ring for current, empty ring for to-do.
    - Done is read live from the same rules the save uses, so a mark comes and goes as fields change.
    - Going back is always allowed. Going forward checks each step in between and stops on the first that is not ready, showing that step's errors.
    - Semantics: "Step 2 of 3, Where you are, Done".
  - **Step footer** (`_buildStepFooter`, `_StepButton`):
    - Back takes 2/5 of the row and Next 3/5; on step 3, Next reads "Create my store".
    - Back on step 1: onboarding shopper path opens `_handleSwitchRole`; first run has no Back and keeps the "Not a business owner?" link; `/AddBusiness` has no footer Back (the header arrow pops, as before).
    - Next validates only its step (`_checkSection`, which calls that step's own `validate*` and never `validateAll`), shows that step's errors, then scrolls to and focuses the first invalid field (`_revealField`).
    - The keyboard action on a step's last text field acts as Next: name; city; hours, or e-mail while More details is open. On step 3 that means Create.
    - While saving, the progress line and the disabled or spinner state are the same as before.
    - The system back (`PopScope`) walks back one step.
  - **State survives between steps.** Hidden steps stay mounted: `Offstage` + `TickerMode` off + `ExcludeFocus`. `MediaUploader` would lose a picked file if rebuilt, and an `IndexedStack` would size every step to the tallest. Controllers, photo, pin, category, description and weekly hours are never refilled from the model.
  - **Create checks everything again.**
    - Each pre-check refusal in `_handleProcess` also calls `_revealFirstBlocking(includePin: false)`, which switches step, opens the group, scrolls and focuses.
    - A failure while reading the location reveals the pin (step 2); a failure while uploading the photo reveals the photo (step 1). The `failingField` local tracks this, and the catch reveals it after the unchanged error snackbar.
  - **One page** (`_buildDashboardForm`, `_buildOnboardingFooter`):
    - Phone edit: a pinned jump bar with the same three segments and no "current" (`MerchantFormFrame.pinnedHeader`).
    - Desktop edit and desktop `/AddBusiness`: a sticky side index (`MerchantFormFrame.aside`, `_SectionIndexEntry`).
    - Desktop onboarding: the index is a row in the pinned footer. `OnboardingScaffold` caps the form column at 460, so a 180 px side index would leave the fields 256 px wide at 1024. The footer is the one place that frame pins.
    - After a refused Create or Save, "N things left" appears by the button (`_buildThingsLeft`, plural). It counts every blocker including a missing pin, and tapping it goes to the first.
  - **`MerchantFormFrame` gains two optional parameters**, `pinnedHeader` and `aside` (both null by default), plus `kMerchantAsideWidth` 200 and `kMerchantAsideGap` 26 (`lib/Widgets/Froms/merchant_form_parts.dart`).
    - With `aside`, the body becomes the index beside its own scrolling column. The header spans both; the pinned band and the footer align to the column (`_MerchantColumnBox`). At 900 px: 836 inside the inset, so 200 + 26 + a 610 column.
    - Without either parameter, the frame builds the same tree as before. The five other callers pass neither: pos's `edit_table_v2.dart`, feed's `post_from.dart`, and `product.dart`, `product_type.dart`, `edit_product_fileds.dart`.
  - **Frame rail and step bar, per path:**

    | Path | Frame rail | Frame back arrow | Our navigation |
    |---|---|---|---|
    | Onboarding, first run, phone | none (was "Step 2 of 2" + bar) | none | step bar (inline, top of form) |
    | Onboarding, "Open a store", phone | none | none (was: arrow -> switch dialog) | step bar; footer Back on step 1 -> switch dialog |
    | Onboarding, first run, desktop | "Step 2 of 2" + bar (as before) | none | index row in pinned footer |
    | Onboarding, "Open a store", desktop | none (as before) | arrow -> switch dialog (as before) | index row in pinned footer |
    | `/AddBusiness` (no store), phone | n/a | header arrow pops (as before) | step bar pinned under the header |
    | `/AddBusiness` (no store), desktop | n/a | as before | side index |
    | Edit store, phone | n/a | as before | jump bar pinned under the header |
    | Edit store, desktop | n/a | as before | side index |

    "Step 2 of 2" next to a "1 of 3" bar would give two answers to one question, so on phone steps the rail is hidden on both onboarding paths. The frame's arrow is hidden too, because a footer Back that steps back and a head arrow that leaves setup would compete. `OnboardingScaffold` needs no change: the step bar sits inside `child`, and a step change scrolls the frame's own scroll view to 0 through `Scrollable.maybeOf`. I considered a pinned slot in the frame and it was not needed.
- **Fixed:** none (feature work). Two small things were done along the way:
  - The pin panel now marks a missing pin with a red border and a red Required after a refused Next or save. Before, it went red only after a failed location read.
  - The weekly editor's error states now follow the same per-section gate.
- **Planned:**
  - Run all eight paths in the table signed in, on a phone at 320 px in Arabic at a 1.6 text scale and on desktop. Check the Offstage step keeps the picked photo, the keyboard's Next and Done actions, and `PopScope` on the onboarding route.
  - **Proposed, needs CTO approval:** highlight the section in view on the jump bar and the index while scrolling (scroll-spy). Today they mark done or not done, but not "you are here".
- **Needs from the lead:**
  - Strings: 3 new getters. The gate's three FAILs are exactly these.

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `storeSetupSectionHours` | get | Hours & contact | المواعيد والتواصل | `_sectionTitle`: section 3 heading, step bar, jump bar, index |
    | `storeSetupMoreDetails` | get | More details | تفاصيل أخرى | `_buildMoreDetails` row (sections 1 and 3) |
    | `storeFormThingsLeft(int count, String formattedCount)` via `_countPhrase('storeFormThingsLeft', count, formattedCount)` | plural | One: `1 thing left` · Other: `{count} things left` | One: `بقي أمر واحد` · Two: `بقي أمران` · Few: `بقيت {count} أمور` · Many: `بقي {count} أمرًا` · Other: `بقي {count} أمر` | `_buildThingsLeft`, called as `l10n.storeFormThingsLeft(count, '$count')` (Western digits) |

  - `storeSetupSectionReach` ("How customers reach you") is no longer used: no reference remains outside `app_localizations.dart`, because section 3's title is now the shorter `storeSetupSectionHours`, which fits a roughly 88 px segment in two lines. It is safe to leave in place, so there is no deletion in this string pass; remove it later in a string-only pass if you want. `storeSetupSectionReachNote` is still used.
  - Reused, all present in both maps: `storeSetupSectionStore`, `storeSetupSectionPlace`, and the three `storeSetupSection*Note` strings. The notes still describe their sections: the store note names name, category and photo and never mentioned the description; the place note is about address and pin; the reach note is about hours, which now lead section 3. So no replacement is proposed. Also reused: `next`, `back`, `done`, `reviewStepOf(current, total)` (step bar semantics only; the name says review, the text "Step {current} of {total}" is generic), `storeSetupOptional`, `storeSetupRequired`, `storeSetupSubmit`, `storeEditSave`, `storeDescriptionLabel`, `storeContact` and `emailWebAddress` (the collapsed contact group's summary).
  - Router, tokens, shells, OWNERS: none (no new file).
- **Needs from other teams:**
  - **accounts:** none. `OnboardingScaffold` is unchanged. FYI: store setup now passes no `stepLabel`, `stepProgress` or `onBack` on a phone.
  - **pos, feed:** none. `MerchantFormFrame`'s new parameters are optional, and no existing part changed its signature or its rendering when they are unset.
- **Needs from the CTO:**
  - **Decision (made; reverse if wrong):** on phone steps, first run no longer shows "Step 2 of 2"; the three-step bar is the only progress drawn.
  - **Decision (made; reverse if wrong):** step 2's Next refuses without a pin and does not open the location prompt by itself. The panel's own button does that. Create and Save still try to resolve a missing pin, as before.
  - **Decision (made; reverse if wrong):** on step 3, the keyboard action on the last field creates the store, as the brief asked.
- **Before / after:**

  | | Before | After |
  |---|---|---|
  | Field order | Your store: name, description, category, photo / Where you are: address, city, pin / How customers reach you: phone, e-mail, hours, weekly hours | Your store: name, category, photo, [More details: description] / Where you are: address, city, pin / Hours & contact: hours, weekly hours, [More details: phone, e-mail] |
  | Blocks Create/Save | name, address, city, hours (4+ chars each); category; photo; description over 300; weekly hours with a clash or a changed all-closed week; phone or e-mail only when non-blank and malformed; pin, which the save resolves and refuses only if it cannot | Same, unchanged. On phone steps, each Next also refuses its own step's blockers, and step 2's includes a missing pin |
  | When errors show | All of them, only after pressing Save or Create (`_submitted`) | A step's errors after its Next is refused; all of them after Create or Save |
  | Name, address, city, hours, phone, e-mail error | Under the field; snackbar names the first by validator order; no scroll | Under the field; same snackbar; the page switches step, opens More details, scrolls to the first blocker in reading order and focuses it |
  | Description too long | Under the field, plus counter in red | Same; More details opens and the field is focused |
  | Category missing | Red Required plus a line under the chips | Same, and scrolled to |
  | Photo missing | Red panel border and Required | Same, and scrolled to. An upload failure reveals the photo panel |
  | Pin | Red only after a failed location read (panel body) | Also a red border and Required when missing after a refused Next or save; a failed read during save reveals it (step 2) |
  | Weekly hours | Red panel and day-row issue after Save | Same, gated on section 3; scrolled to |
  | Overall | Snackbar only | Snackbar, plus "N things left" by Create or Save on one page (tap goes to the first) |

- **Files touched:** `lib/Widgets/Froms/add_business_from.dart`, `lib/Widgets/Froms/merchant_form_parts.dart`, `docs/engineering/teams/merchant.md`, `docs/engineering/reports/merchant.md`. Deleted files: none. Rule 11: the map lists no dead files in this area (`product_view.dart` is pending a CTO decision). Symbols this rework orphaned were deleted in the same file: `_FieldHeading`, `_buildOnboardingForm`, `_buildDashboardFields`, `_buildDashboardCategoryChooser`, `_buildDashboardPinPanel`, `_buildDashboardPhotoPanel`. Every remaining private part was grepped for a reference. `MerchantFieldHeading`, `MerchantPanelHeader` and `MerchantNote` are no longer used by the store form but are still used by the product forms, so they are not dead.
- **Verified:** `bash tool/team_verify.sh --team merchant lib/Widgets/Froms/add_business_from.dart lib/Widgets/Froms/merchant_form_parts.dart`:
  - `ok    every file is merchant's`
  - `ok    2 Dart file(s) parse`
  - `ok    invisible characters: 2/2 files add none`
  - `FAIL  missing string getter storeFormThingsLeft` / `storeSetupMoreDetails` / `storeSetupSectionHours`. These are exactly the three requested above.
  - `ok    strings: 127 uses checked against 1602 AppLocalizations members, 3 missing`
  - `ok    l10n: app_localizations.dart unchanged from HEAD`
  - `ok    465  total` (owners)
  - Also checked:
    - **Line endings:** both files are uniformly LF in the working tree, and git converts them on checkout (`core.autocrlf`).
    - **Gate gap (fixed on our side):** the gate did not see a getter reached as `pass.l10n.x`, so that use was rebound to a local `l10n` and is now checked.
- **Width arithmetic (reasoned, not rendered):**
  - **Step bar and jump bar:** 320 px gives 276 in onboarding (22 px inset) and 284 on the page (18 px). Minus two 6 px gaps, that is about 88 or 90 per segment. The bar sits beside a 13 px glyph and the label is the full width, with 2 lines then an ellipsis and no fixed height. At a 1.6 scale, English label115 is about 18 px: "Your store", "Where you are" and "Hours & contact" each break into two lines of 70 px or less. In Arabic (9.5 px x 1.6, about 15 px), "المواعيد والتواصل" is two words of about 50 px each.
  - **Footer at 320, Arabic, 1.6:** Back 106 and Next 160, minus 2 x 10 padding, gives 86 and 140. "رجوع" plus a 17 px arrow is about 65; "التالي" plus arrow about 80; "إنشاء متجري" about 115. All fit. "Create my store" in English at 24 px is about 175 and scales down to about 0.8 through `FittedBox`, which cannot overflow or ellipsize.
  - **Side index:** 200 px, labels wrap to 3 lines. **Page column at 900:** 610 px.
  - The 424 frame and the 460 onboarding cap are unchanged.
  - **Where the form branches:** steps versus page, and jump bar versus side index, are decided by one `LayoutBuilder` at the root of `build`, from `constraints.maxWidth >= 900`, exactly as `MerchantFormFrame` and `OnboardingScaffold` decide. So an embedded host that gives the form a narrow box inside a wide window gets the phone arrangement, never a side index squeezed into a 424 box. For a full-screen route this is the same as the window width.
  - **Per keystroke:** the live done marks and the count make one `AppLocalizations` per build pass (`pass.l10n`), not one per field check.
- **Not verified:**
  - Nothing has been rendered: steps, bars, index, footer, More details, at 320, 424 or desktop, in RTL, or at 1.6.
  - `flutter analyze` has not run. Parse only: the Dart 3 switch expressions and or-patterns, record typedefs, the enhanced enum, and the `PopScope` callback shape (copied from `checkout.dart`) are unchecked for types.
  - Scroll and focus behaviour on a device (`ensureVisible` after the step switch, the keyboard opening on focus) is unverified.
  - The glyph widths above are estimates.
  - Whether `GlobalKey` reparenting on a live resize across 900 px keeps `MediaUploader`'s state is unverified.
  - The save path has not been run signed in; its code is unchanged apart from the reveal calls.

## 2026-09-15 — Product photos upload under the store's folder
- **Built:** none
- **Fixed:** Product photos were uploaded at the root of the `product-images` bucket as `<ms>_<name>`. Neither form passed `objectPath`, so the uploader used the bare file name. As a result only the uploader could replace a photo, and the storage rules could not tie a file to a store (STATUS §3; backend's 2026-09-17 upload-paths table). Both forms now upload to `objectPath: '<storeId>/<uuid>_<fileName>'` with `upsert` left off (the default), a new `Uuid().v4()` on every upload, and any `/` in the picked name replaced by `_`, so the store id is always the first folder. Where the store id comes from:
  - **Add product** (`lib/Widgets/Froms/product.dart` `_handleSubmit`): the store is already resolved before the upload (`getStore(user.uid)`, `storeData = stores.first`, `storeId = storeData.id`), and the product row is created with that same `storeId`. Nothing had to move.
  - **Edit product** (`lib/Widgets/Froms/edit_product_fileds.dart` `_handleSave`): `widget.product.storeId`, the row's own `store_id` (a required field on `ProductModel`), which `copyWith` keeps and `updateProduct` writes back. If it is blank, the save throws inside the existing upload `try`, so the owner sees `productMediaUploadFailed` and nothing is written. Added `import 'package:uuid/uuid.dart'`.
  - **MediaUploader:** no change was needed. `MediaUploaderHelper.uploadToSupabaseStorage` already takes `String? objectPath` and `bool upsert = false` and uploads to `_sanitizeFileName(objectPath ?? fileName)`, which keeps `/` (`lib/helpers/media_uploader.dart`). `add_business_from.dart` already uses it. So there is **no diff for platform**.
  - **Readers:** unchanged. The row stores the public URL the uploader returns, and old root-level URLs keep resolving.
- **Planned:**
  - **Orphaned photos on retry.** Because every upload gets a new name, a save that fails after its upload leaves that object in the bucket when the owner retries. The old fixed name would have hit a 409 instead. `post_from.dart` avoids this by reusing the uploaded URL for the same selection (`_uploadedMediaUrl` / `_uploadedForPath`), and the same guard could go in both product forms.
  - **Replaced photos.** The previous photo is never deleted when it is replaced, before or after this change.
- **Needs from the lead:** Tell backend that the store-folder path is live in code as of this change, so the bucket-root leg of `product_images_insert_store_owner` (block 5 of `20260917_scope_store_folders.sql`) can be dropped after this ships. Photos uploaded before the change stay readable after the drop; only new root uploads are refused. No strings.
- **Needs from other teams:**
  - **backend** -> `supabase/migrations/20260917_scope_store_folders.sql` -> once this ships, remove the root leg (`strpos(name, '/') = 0 AND EXISTS (...)`), or remove it before the migration is applied if the release goes first. Also update the upload-paths table in the header comment.
  - **platform** -> none. `objectPath` already exists.
- **Needs from the CTO:** none. The migration is still waiting, as already listed.
- **Files touched:** `lib/Widgets/Froms/product.dart`, `lib/Widgets/Froms/edit_product_fileds.dart`, `docs/engineering/teams/merchant.md` (Save paths 1.3 and 2.3, the Data row for `product-images`, a new Rules and traps entry, the stamp), `docs/engineering/reports/merchant.md`. Deleted: none. Rule 11: the map lists no dead files in this area. `ui/store/products/product_view.dart` is pending a CTO decision and is not ours to delete yet.
- **Verified:** `bash tool/team_verify.sh --team merchant lib/Widgets/Froms/product.dart lib/Widgets/Froms/edit_product_fileds.dart`:
  - `ok    every file is merchant's`
  - `ok    2 Dart file(s) parse`
  - `ok    invisible characters: 2/2 files add none`
  - `ok    strings: 111 uses checked against 1605 AppLocalizations members, 0 missing`
  - `ok    l10n: app_localizations.dart unchanged from HEAD`
  - `ok    468  total` (owners)
  - `PASS`
  - **Works before and after the migration (reasoned from the SQL):**
    - **Before it is applied:** the INSERT policy "Authenticated Upload" (init_schema) allows any path in any bucket, so `<storeId>/...` is accepted.
    - **After:** `product_images_insert_store_owner`'s first leg requires `(storage.foldername(name))[1]` to be the id of a store with `owner_id = auth.uid()`. The first folder is the id of the store the product is saved against, which `products_write_owner` already requires the caller to own.
    - **No overwrite:** a fresh uuid means no upload hits an existing object, so the uploader-only UPDATE rule (`product_review_images_update_uploader`) is never involved.
    - **The id is safe in a path:** a store id is a UUID (`[0-9a-f-]`), which `_sanitizeFileName` leaves unchanged.
- **Not verified:**
  - `flutter analyze` has not run. The two new `const Uuid().v4()` uses and the `StateError` are unchecked for types.
  - No signed-in upload was made, before or after the migration.
  - A product whose `store_id` points to a store the editor does not own would now fail at the upload step instead of at the row update. Either way it is refused; this was reasoned, not tested.

## 2026-09-17 — Product forms show a failed store or groups read (platform diffs B, D, E)
- **Built:** none (error handling only).
- **Fixed:**
  - **B, `lib/Widgets/Froms/product.dart`.** In Riverpod 2.6.1, `AsyncValue.value` rethrows on an `AsyncError` with no value (`common.dart:493`). Once platform makes `getStore` rethrow, that would put a red screen in `_buildFulfilmentNote` and throw in `_onSave`.
    - `_buildFulfilmentNote` and `_onSave` now read `valueOrNull`.
    - The `getStore` listener in `build` reads `valueOrNull`. Its old `hasValue`-guarded `value!` could not throw, but it no longer matches the grep either.
    - `_handleSubmit` refuses when `hasError && !hasValue`. It throws `Exception(somethingWentWrong)`, which `_onSave` shows with `Exception: ` stripped. It does this before any photo upload, and it invalidates `getStore(uid)` so the next Save reads the store again. A failed read no longer shows the English "Store not found. Please complete business setup first." `unableToLoadStore` does not exist, so `somethingWentWrong` is used.
    - **Also:** `final user = authState.value` sat *above* `authState.when(...)`, so an auth error threw before the `error:` branch could draw. It is now `valueOrNull`.
    - **Also:** `_buildGroupChooser`'s `error:` branch printed `e.toString()` (raw exception text). It now shows `errorLoadingCategories` and a Retry that invalidates `getStoreProductCategories`, the same as D and E.
  - **D, `lib/Widgets/Froms/edit_product_fileds.dart` `_buildGroupChips`.** The `error:` branch was `SizedBox.shrink()`, so the chips just vanished. It now shows a `MerchantNote(errorLoadingCategories, error colour)` and a `MerchantPanelAction` Retry that invalidates `getStoreProductCategories`.
    - **Blocking Save: not done, and not needed in this file.** These chips only set `_group`, the manager grid's filter. Nothing on this screen writes store groups.
    - The editor's own group chooser (`_ProductEditor._buildGroupChooser`) reads `selectedStoreStream`, not `getStoreProductCategories`. Platform keeps that provider's catch.
    - `_handleSave` writes `category: _selectedGroup ?? widget.product.category`. With the chooser unread, `_selectedGroup` stays null and the product keeps its category. It cannot write an empty set.
    - A guard keyed on `getStoreProductCategories` would refuse valid product edits because of an unrelated failure. The overwrite risk is real only in `product_type.dart`, and E guards it.
  - **E, `lib/Widgets/Froms/product_type.dart`.** `createProductType` (product_provider.dart) writes all four `productType0..3` columns from the typed values. So when the read failed, the empty form's Save would overwrite the owner's named groups.
    - `build` now computes `categoriesFailed = !_loaded && ref.watch(getStoreProductCategories).hasError`. When it is true, a note and a Retry appear at the top of the groups section.
    - `_onSave` refuses in that state with `errorLoadingCategories`, before validation.
    - After a successful Retry, the existing `ref.listen` fills in the fields and sets `_loaded`.
    - `_loadExistingCategories` reads `valueOrNull`.
    - A store with no saved groups still loads with `hasError` false, so it does not trip the guard.
  - **Skipped C and F, as briefed.** They are dead, proven by resolving imports by path:
    - `profile_radio.dart` and `profile_feed.dart` are imported only by `ui/pages/profile/profile_page.dart`.
    - `profile_page.dart` is imported only by `ui/WebUI/web_Profile.dart`.
    - `web_Profile.dart` has no importers, and `WebProfile(` is never constructed.
    - `/Profile` in router.dart redirects to `/`.
- **Planned:** Delete the `/Profile` chain when storefront retires it (feature 18): `profile_page.dart`, `profile_radio.dart`, `profile_feed.dart`, `profile/post.dart`, and `WebUI/web_Profile.dart` (not in our lane). I am not deleting it here because the brief said to skip those files. Also, `_ProductEditor._buildGroupChooser`'s `error:` branch in `edit_product_fileds.dart` still prints `e.toString()`. It is unreachable while `selectedStoreStream` keeps its catch. Give it the same note and Retry if platform ever makes that provider rethrow.
- **Needs from the lead:**
  - **Tell platform:** the merchant screens are ready for `getStore` and `getStoreProductCategories` to rethrow.
  - **Brief correction for D:** no Save on `/EditProduct` reads `getStoreProductCategories`, so there was nothing to block (see Fixed).
  - **Strings:** none. This reuses `somethingWentWrong`, `retry` and `errorLoadingCategories`, all in both maps.
  - | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | none | | | | |
- **Needs from other teams:**
  - **platform** -> `lib/helpers/streams_providers.dart` -> make `getStore` and `getStoreProductCategories` rethrow. Merchant readers are ready.
  - Other readers of `getStore`, not merchant's:
    - `router.dart` `_AddProductRouteGate`: lead's diff A.
    - `profile_radio.dart`: dead.
  - **Still-live `getUserPost` readers:** none. Every reader is dead:
    - `ui/pages/profile/profile_feed.dart` (dead chain above)
    - `ui/pages/profile/post.dart` (dead, marked)
    - Its only other reference is `providers/shoppingfeed_pro.dart` (feed), which invalidates it and does not read it.
    - So after `/Profile` goes, `getUserPost` has no watchers and platform can delete it.
- **Needs from the CTO:** none.
- **Files touched:** `lib/Widgets/Froms/product.dart`, `lib/Widgets/Froms/edit_product_fileds.dart`, `lib/Widgets/Froms/product_type.dart`, `docs/engineering/teams/merchant.md` (Providers rows for `getStore` and `getStoreProductCategories`; stamp not moved, no commit yet), `docs/engineering/reports/merchant.md`. Deleted: none.
- **Verified:**
  - `bash tool/team_verify.sh --team merchant lib/Widgets/Froms/product.dart lib/Widgets/Froms/edit_product_fileds.dart lib/Widgets/Froms/product_type.dart`:
    - `ok    every file is merchant's`
    - `ok    3 Dart file(s) parse`
    - `ok    invisible characters: 3/3 files add none`
    - `ok    strings: 144 uses checked against 1605 AppLocalizations members, 0 missing`
    - `WARN  l10n: keys en 1625 -> 1625, ar 1669 -> 1669; Arabic characters 32020 -> 32015 (-5); parity en-only 11 -> 11, ar-only 55 -> 55.` This comes from the lead's uncommitted `app_localizations.dart` edit already in the tree. This task did not touch that file.
    - `ok    469  total` (owners)
    - `PASS`
  - **Grep:** across all 32 merchant-owned `.dart` files (`check_team_ownership.sh merchant`), the lines naming `getStore(` or `getStoreProductCategories` are `watch`/`read`/`listen`/`invalidate`, `.when`, `.valueOrNull` or `.hasError`. None calls `.value`. The only other line is dead `profile_radio.dart`, which uses `maybeWhen` and has no `.value` on the store. Assign-then-read was closed by a `\.value\b` grep of the three edited files, where the only hits are `authStateStraem`, and by a grep for `AsyncValue<List<StoreModel>>` / `AsyncValue<QuerySnapshot` parameters across the 32 files, which found none.
  - **Constructors checked by hand:** `MerchantNote({key, required text, color})` and `MerchantPanelAction({key, required label, required onPressed, icon, isPrimary})` in `merchant_form_parts.dart`.
- **Not verified:**
  - `flutter analyze` has not run.
  - Nothing was checked visually: the note plus Retry layout in the groups section, and on the manager's chip row.
  - Nothing was tested against a failing provider, since the providers still swallow errors until platform flips them.
  - Three `authStateStraem` `.value` reads remain in `product.dart` (`_buildFulfilmentNote`, `_onSave`, `_handleSubmit`). They are reachable only after the auth `data:` branch has drawn the form, so they cannot see an `AsyncError` there. Left as is.

## 2026-09-17 — "Fill from weekly hours" (approved 2026-09-17, proposed 2026-09-16, STATUS §1.7)
- **Built:** a "Fill from weekly hours" action for the store form's free-text hours field, in `lib/Widgets/Froms/add_business_from.dart`, both compositions (steps and one-page):
  - **Placement.** In `_buildHoursField`, right under the text field, only when `_canFillHoursFromWeekly` is true: weekly hours are on, `_openingHoursValue!.validate()` is null, and the value is not `closedAllWeek`. A week with nothing open is valid to the server but never a thing to summarise into text every shopper reads (same reasoning as `_openingHoursBlocker`'s own "none open" case). Drawn with a new shared `_hoursAction(onboarding, label, icon, onPressed, {isDanger})`, factored out of `_buildWeeklyHoursEditor`'s local `action` closure (which now calls it), so the button matches the weekly editor's own "Set weekly hours"/"Remove weekly hours" actions in either palette.
  - **The summary.** A new top-level, pure function `buildOpeningHoursSummary({days, dayNames, closedLabel, untilNextDay})`, placed above `enum _LocationUiState` at the top of the file: no Flutter, no `intl`, and no `AppLocalizations` — only `Models/opening_hours.dart` (`OpeningDay`, `OpeningRange`, `formatOpeningMinute`). It groups consecutive days (week order, Saturday first — `OpeningDay.values`'s own order) whose ranges are exactly equal into "Start–End times"; a lone day is just its name. A closed day prints `closedLabel`. Two or more ranges in a day join with ", ". Times are Western digits, 24h, via `formatOpeningMinute`, so an all-day range reads "00:00–24:00" with no special "24 hours" wording needed. An overnight range's close goes through the `untilNextDay(time)` callback instead of a second time after a dash, so the sentence reuses the exact words the weekly editor already shows under that range (`storeHoursUntilNextDay`), not a new phrase.
  - **The caller**, `_fillHoursFromWeekly` (new): reads `_openingHoursValue`, builds `dayNames` from a new `_openingDayShortName(day, locale)` (`DateFormat.E`, the current form language via `ref.read(currentLanguageProvider)`) — sibling to the existing `_openingDayName` (`DateFormat.EEEE`, the day rows' full names), both now built from a shared `_openingDayReference(day)` (the fixed-date-advance logic, unchanged, only lifted out so it's not duplicated). If the field already holds text, confirms first with an `AlertDialog` in the same shape as `_handleSwitchRole`'s (title, body, `TextButton`/`ElevatedButton`), reusing `l10n.cancel`/`l10n.confirm` rather than new button labels. On confirmation (or if the field was empty), writes `_hoursController.text` inside `setState`, then calls `changeWorkingHours` and `validateWorkingHours` — the same two calls `_buildHoursField`'s own `onChanged` makes — so the result is validated exactly as if the owner had typed it. No cap was added: `_hoursController` has no `LengthLimitingTextInputFormatter` or `maxLength` today (only the description field does, at 300), and `ValidatorProvider.validateWorkingHours` has a minimum, not a maximum, so nothing currently limits the field to enforce.
  - This never runs on its own: `_canFillHoursFromWeekly` only gates whether the button *shows*; the write happens only inside `_fillHoursFromWeekly`, which only a press calls.
- **Fixed:** none.
- **Planned:** none beyond this feature. If the CTO later wants the summary's grouping rule (e.g. a different separator, or wrapping across the Fri→Sat week boundary) to change, `buildOpeningHoursSummary` is the one place.
- **Needs from the lead:**
  - **Strings** (three new getters; no edits made to `app_localizations.dart` by this team):
    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | storeHoursFillFromWeekly | get | Fill from weekly hours | تعبئة من مواعيد الأسبوع | add_business_from.dart `_buildHoursField` (the action's label) |
    | storeHoursFillOverwriteTitle | get | Replace the hours text? | استبدال نص المواعيد؟ | add_business_from.dart `_fillHoursFromWeekly` (confirm dialog title) |
    | storeHoursFillOverwriteBody | get | This replaces the text above with a summary of your weekly hours. | سيستبدل هذا النص أعلاه بملخص لمواعيد الأسبوع. | add_business_from.dart `_fillHoursFromWeekly` (confirm dialog body) |
  - No other shared file touched.
- **Needs from other teams:** none. `pos`'s use of `merchant_form_parts.dart` (`MerchantPanelAction`) and `feed`'s (`merchant_form_parts.dart`, `productPro`) are unaffected — nothing in that file changed.
- **Needs from the CTO:** none; this entry is the requested report on the already-approved proposal.
- **Files touched:** `lib/Widgets/Froms/add_business_from.dart`, `docs/engineering/teams/merchant.md` (Weekly hours (feature 11) bullets, and the "Opening hours" line under "Where to start for common changes"; stamp not moved, no commit yet), `docs/engineering/reports/merchant.md`. Deleted: none.
- **Verified:**
  - `bash tool/team_verify.sh --team merchant lib/Widgets/Froms/add_business_from.dart`:
    ```
    == 1 file(s) for merchant
    == lane
      ok    every file is merchant's
    == parse
      ok    1 Dart file(s) parse
    == strings and invisible characters
      ok    invisible characters: 1/1 files add none
      FAIL  missing string getter `storeHoursFillFromWeekly`, used at lib/Widgets/Froms/add_business_from.dart:953
      FAIL  missing string getter `storeHoursFillOverwriteBody`, used at lib/Widgets/Froms/add_business_from.dart:996
      FAIL  missing string getter `storeHoursFillOverwriteTitle`, used at lib/Widgets/Froms/add_business_from.dart:995
      ok    strings: 134 uses checked against 1605 AppLocalizations members, 3 missing
      ok    l10n: keys en 1625 -> 1625, ar 1669 -> 1669; Arabic characters 32015 -> 32138 (+123); parity en-only 11 -> 11, ar-only 55 -> 55
    == owners
      ok    395  total
    FAIL
    ```
    The three FAILs are exactly the three requested strings above, and no others. The Arabic-character delta (`+123`, run to run as other teams' own batches land in the shared tree) is `app_localizations.dart` already uncommitted and dirty from other teams' in-progress work (its key counts, en 1625/ar 1669, did not move across either run) — this task made zero edits to that file; noted per the lead's instruction rather than chased.
  - **The summary builder, standalone.** `buildOpeningHoursSummary` copied verbatim into a temp script beside a copy of `Models/opening_hours.dart` (which has no imports of its own) and run with `dart run` (`flutter test` cannot load tests in this checkout). Seven assertions, all passing:
    ```
    PASS  grouped days + closed day (en) -> Sat–Thu 09:00–23:00 · Fri Closed
    PASS  grouped days + closed day (ar) -> السبت–الخميس 09:00–23:00 · الجمعة مغلق
    PASS  overnight (en) -> Sat–Thu Closed · Fri 20:00 until 02:00 the next day
    PASS  overnight (ar) -> السبت–الخميس مغلق · الجمعة 20:00 حتى 02:00 من اليوم التالي
    PASS  24 hours, every day (en) -> Sat–Fri 00:00–24:00
    PASS  several ranges in a day (en) -> Sat 09:00–13:00, 17:00–23:00 · Sun–Fri Closed
    PASS  a closed day breaks the group (en) -> Sat–Sun 09:00–23:00 · Mon Closed · Tue–Fri 09:00–23:00
    ALL PASS
    ```
    Covers: grouped days (case 1), a closed day (cases 1, 5), overnight (case 2), 24 hours (case 3), several ranges in a day (case 4), and both English and Arabic weekday-name lists passed in (cases 1/1b, 2/2b) — all as the brief asked. Case 5 additionally checks that a closed day in the middle of an otherwise-identical week breaks the grouping into three, not one.
  - **Read, not run:** `flutter analyze`, `flutter build`, `flutter test`, `git` writes, SQL — none run, per the team's rules.
- **Not verified:**
  - The button and dialog have not been checked visually in either palette or width; the three strings are not yet in `app_localizations.dart`, so the field's `errorText` and the button's own label render as `''` until the lead adds them (silent-blank behaviour, not a crash, per `CLAUDE.md`'s l10n section).
  - **What `DateFormat.E` actually prints, in either language, is unverified.** The standalone assertions pass `enShort`/`arShort` as literal lists — correct for testing a pure function that only ever receives day names, but nothing in this session called `DateFormat.E('en')`/`('ar')` itself. The brief's own example ("Sat–Thu") assumes intl's English abbreviation; only the running app closes that link.
  - **The field is single-line.** `_storeTextField`/`_buildHoursField` still default to `maxLines: 1`, unchanged by this task, so a long summary (Arabic, with two or more overnight groups, can run past what one line shows) scrolls horizontally inside the field rather than wrapping. Not a length-cap problem (see Built: nothing currently limits the value written) — a display one, and out of scope here since changing `maxLines` would also rewrap typed input, which the brief did not ask for.

## 2026-09-17 — Fix pass D: "Finish later" on store setup for a shopper resuming "Open a store"
- **Built:**
  - A quiet **"Finish later · Nothing you've typed here is saved."** link in the store setup form's onboarding composition (`lib/Widgets/Froms/add_business_from.dart`), shown only when `fromShopperAccount` (`profile.hasCustomerProfile`, already computed in `_buildOnboarding`). It does `context.go('/')`: no role write, no dialog, not `_navigateAfterSuccessfulSetup`/`onComplete` (that is the success path). The account stays a shopper with "Continue store setup". The router's `completedCustomer` case (hunk 3, already at router.dart:710) redirects only from `/onboarding/*` and `/Dashboard`, so `/` holds.
  - New `_buildFinishLaterLink({centered})`: the action (underlined) and the note (plain) in one `Text.rich`, `maxLines: 2`, centred, so the "not saved" context sits in the action itself and the pinned footer grows by one line at most. Disabled while `_isProcessing` and hidden then.
  - **Phone (three steps):** "Not a business owner?" is not shown to a shopper there (step-0 Back is their switch-back dialog), so there is nothing to sit next to. "Finish later" sits in that slot under Back/Next on **all three steps** (a shopper on step 2 or 3 wants out too), above the step-3 footnote. Step-0 Back is unchanged.
  - **Desktop (one page):** after the footnote, a shopper gets a centred `Wrap` of "Not a business owner?" and "Finish later" (Wrap, not Row: it follows the reading direction and falls to two lines with the Arabic labels at the 460 column). A first-run owner gets the link alone, as before.
  - `_buildSwitchBackLink` gained `{bool centered = true}` (an `Align` inside the Wrap would take the whole line), and the two links share a new `_footerLinkStyle` getter, the old link's `TextButton.styleFrom` verbatim. `_buildOnboardingFooter` now takes `fromShopperAccount`.
  - Not wired into the dashboard composition (`_buildDashboardForm`): `/AddBusiness` and `/EditStoreProfilePage` sit inside the owner shell and have no role affordance.
- **Fixed:** none (accounts' fix pass C follow-up, a new affordance).
- **Planned:**
  - The gate does not see strings used as `ref.l((l) => l.x)` (see Verified). Worth a `platform`/lead fix in `tool/team_verify.sh`, since this form uses that form for most of its strings.
- **Needs from the lead:**
  - **Strings (2):**

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `storeSetupFinishLater` | get | Finish later | أكمل لاحقًا | add_business_from.dart `_buildFinishLaterLink` |
    | `storeSetupFinishLaterNote` | get | Nothing you've typed here is saved. | لا يُحفظ ما كتبته هنا. | add_business_from.dart `_buildFinishLaterLink` (after the label, in the same line) |

  - OWNERS: none (no file added or removed).
- **Needs from other teams:**
  - platform (or lead) -> `tool/team_verify.sh`: the missing-getter check reports `0 missing` for this file although both getters above are absent, so it does not match `ref.l((l) => l.<getter>)` uses.
- **Needs from the CTO:** none.
- **Files touched:**
  - `lib/Widgets/Froms/add_business_from.dart`
  - `docs/engineering/teams/merchant.md`
  - `docs/engineering/reports/merchant.md`
- **Verified:** `bash tool/team_verify.sh --team merchant lib/Widgets/Froms/add_business_from.dart`:
  - `ok    every file is merchant's`
  - `ok    1 Dart file(s) parse`
  - `ok    invisible characters: 1/1 files add none`
  - `ok    strings: 134 uses checked against 1620 AppLocalizations members, 0 missing` (**a false ok**: grep shows neither `storeSetupFinishLater` nor `storeSetupFinishLaterNote` in `app_localizations.dart`; the check misses the `ref.l((l) => l.x)` form)
  - `ok    l10n: app_localizations.dart unchanged from HEAD`
  - `ok    394  total`
  - `PASS`
  - The gate excludes first-run owners: accounts (fix pass C, Verified) established that `hasCustomerProfile` cannot be true for a first-run owner, because only shopper setup writes `customers` and `handle_new_user` writes only `users`. Router hunk 3 (`storeSetupPendingProvider` at router.dart:710) has landed, so a shopper can reach the form.
- **Not verified:** rendering, in both languages, of the phone footer at 320 px and the desktop Wrap at 460 px, including where the Arabic label and note break across the two lines. Until the lead adds the strings, the link renders as a bare " · ". Not checked either: type errors (no analyze) and the `go('/')` path at runtime.

## 2026-11-22 — Redesign screens pass
- **Built:** the redesign's look on every merchant screen, phone (<900) and desktop (>=900). Every live element, figure and action stays, in its live order. Colours are theme roles (no raw hex), cards are flat with a 1px line, and each screen has at most one filled plum.
  - **Role map:**
    - page `surface`
    - card `surfaceContainerLow`
    - quiet inset (surface-2) `surfaceContainer`
    - line `outlineVariant`
    - control edge `outline`
    - the one filled plum `primary`/`onPrimary`
    - selected or highlight `primaryContainer`/`onPrimaryContainer`
    - success / danger `secondary` / `error`
    - stars `tertiary`
    - offer badge `errorContainer`/`onErrorContainer`
  - **Insights, phone (2h):**
    - The navy band is now a white identity card. It keeps the mode row with "Switch to shopping" (outlined, plum), because there is no owner shell. The monogram is on the mint tint.
    - KPI tiles are quiet insets with sentence-case labels.
    - In the climb panel, bonuses are success-coloured, the bar track is white and the fill plum.
    - "Run the store" uses white cards with plum glyphs and a plum-tint open badge. Tables kept.
    - No filled plum on the phone.
  - **Insights, desktop (3c):**
    - White rail, selected row in the plum tint. Rows follow the prototype's owner nav where a live screen exists: Page (store form), What you offer (new row, opens the owner-scoped `/EditProduct`), Orders, Insights (selected). Reviews, Analytics and Tables follow, then Switch to shopping.
    - Masthead: Add product is the one filled plum, and New post is outlined.
    - KPI cards are white. The tier word is dropped and `dashboardTierLabel` deleted.
    - Breakdown: success bonuses, plum fill, plum-tint note.
    - Queue and review panels are white cards. Accept is outlined secondary. Stars use `tertiary`.
  - **Owner storefront header:** white top bar, "Your store" as a mint pill, Dashboard as the one filled plum, Edit store and Account outlined.
  - **Forms** (product manager, add/edit product, groups, store form's dashboard composition) via `merchant_form_parts.dart`:
    - Inputs are white with `outline` edges and a plum focus. Panels are white cards.
    - Chips: plum tint plus plum edge when selected. `MerchantPanelAction(isPrimary:)` is the plum tint. `MerchantPrimaryButton` is the plum fill.
    - Product cards and the search field are white. The offer badge uses `errorContainer`. The media "chosen" edges and switches are plum.
    - The store form's pin and photo edges and the same-hours switch follow the palette (`ink.accent`). The dashboard palette's `fill` (switch track, time buttons, inside white panels) is the quiet inset `surfaceContainer`. The unselected switch edge is `ink.faint`, which makes onboarding's `inkFaint` where it was `hairlineStrong`.
    - The onboarding composition keeps the fixed dark `ink` roles.
  - **owner-posts.html, my share:** only the form parts, which feed's `post_from.dart` imports (no signatures changed).
- **Fixed:**
  - The desktop rank card printed "Gold"/"Silver".
  - `AgoraTokens.accent` fills with navy text rendered as light plum in the light theme across the dashboard, owner header and forms.
- **Planned:** none beyond the requests below.
- **Not built:**
  - "What is selling": the live dashboard does not compute it. Analytics stays one tap away.
  - The desktop "quiet link row": it assumes the owner shell, and the rail already has those rows.
  - The climb panel's "How it earned its place" link: there is no owner route to the explainer.
  - The Posts & chat nav row: there is no owner posts-plus-chat screen.
  - Category-tinted monogram: no role exists, so the mint tint is used.
  - The owner bottom bar: shell work.
- **Needs from the lead:**
  - **Strings (3):**

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | `ownerNavPage` | get | Page | الصفحة | dashboard_desktop_nav.dart rail -> `/EditStoreProfilePage` |
    | `ownerNavOffer` | get | What you offer | اللي بتقدّمه | dashboard_desktop_nav.dart rail -> `/EditProduct` |
    | `ownerNavInsights` | get | Insights | الأرقام | dashboard_desktop_nav.dart rail (this screen, selected) |

  - **Tokens:**
    - A category-tint role (the 14 `--cat-*` tints, light and dark).
    - Dark `surfaceContainer` is #162F24 where the prototype's surface-2 is #1A3529. Align it or add a surface-2 role.
  - **Shell (`navigation_bar.dart`/`tab.dart`/router):** an owner mode with Page = `OwnerStorefrontPage`, What you offer = `/EditProduct`, Orders = `/OrderPage`, Posts & chat = a new screen (storefront Posts tab plus `/ChatList`), Insights = `/Dashboard`. Then the dashboard mode row and the rail's Switch to shopping could go.
  - **OWNERS:** none.
  - **Build dependency:** until the three `ownerNav*` getters exist, `dashboard_desktop_nav.dart` does not compile, and so neither does the app.
- **Needs from other teams:**
  - discovery -> `ranked_desktop_kit.dart` `RankedPanel` (holds the desktop breakdown): still a `surfaceContainerHighest` wash. It should be a white card.
  - feed -> `post_from.dart`: it repaints through the parts. Nothing to do unless it paints its own.
  - (Checked, no request: storefront's `ProfileView` fills plum only on its store-missing Retry state, never beside the owner header's Dashboard.)
- **Needs from the CTO:** none.
- **Files touched:**
  - `lib/Widgets/Froms/merchant_form_parts.dart`: input fill and edge, panel card, chip, panel action, primary button and progress track repainted. No signature changed.
  - `lib/Widgets/Froms/product.dart`: media-panel edge and offer switch on plum roles.
  - `lib/Widgets/Froms/edit_product_fileds.dart`: white search field, product cards and skeleton; offer badge `errorContainer`; media edge and switch plum.
  - `lib/Widgets/Froms/add_business_from.dart`: dashboard palette (`_formInk(false)`) hairline and fill; pin and photo edges and the same-hours switch follow `ink.accent`.
  - `lib/ui/store/dash_bord.dart`: comments only.
  - `lib/ui/store/components/dashboard_header.dart`: rewritten from a navy band to a white identity card on theme roles.
  - `lib/ui/store/components/dashboard_kpis.dart`: inset tiles, sentence-case labels, movement colours `secondary`/`error`.
  - `lib/ui/store/components/dashboard_climb.dart`: inset panel; `bonus` flag on `_TermRow` for success figures; white track, plum fill.
  - `lib/ui/store/components/dashboard_actions.dart`: white tiles, plum glyphs, plum-tint badge, sentence-case heading.
  - `lib/ui/store/web/dashboard_desktop_nav.dart`: white rail; rows reordered and relabelled (Page, What you offer [new], Orders, Insights); tint selection and badge.
  - `lib/ui/store/web/dashboard_desktop_page.dart`: masthead buttons, filled plum plus outlined secondary.
  - `lib/ui/store/web/dashboard_desktop_kpis.dart`: white cards, sentence-case labels, tier word dropped.
  - `lib/ui/store/web/dashboard_desktop_climb.dart`: success bonuses, plum bar, muted "full strength", plum-tint note.
  - `lib/ui/store/web/dashboard_desktop_orders.dart`: white panels, sentence-case eyebrow, outlined Accept, `tertiary` stars.
  - `lib/ui/store/web/dashboard_desktop_data.dart`: deleted `dashboardTierLabel`.
  - `lib/ui/pages/User/owner_storefront_page.dart`: white top bar, mint badge, plum Dashboard, outlined Edit store and Account.
  - `docs/engineering/teams/merchant.md`: stamp, header and rail descriptions, the pos contract (stale), the `/EditProduct` pushers, the desktop-only destinations, and the redesign role map.
  - `docs/engineering/reports/merchant.md`: this entry.
- **Verified:** `bash tool/team_verify.sh --team merchant <the 16 Dart files above>`:
  - `ok    every file is merchant's`
  - `ok    16 Dart file(s) parse`
  - `ok    invisible characters: 16/16 files add none`
  - `FAIL  missing string getter` ownerNavInsights / ownerNavOffer / ownerNavPage (requested above)
  - `ok    strings: 386 uses checked against 1921 AppLocalizations members, 3 missing`
  - `ok    l10n: app_localizations.dart unchanged from HEAD`
  - `ok    430  total`
  - By grep: `dashboardTierLabel` had no other referrer. `rankedGoldTier`/`rankedSilverTier` are still used by discovery and storefront. pos no longer imports `merchant_form_parts.dart`.
- **Not verified:**
  - Rendering in either theme or language, at any width.
  - Type errors: no analyze was run; checked by hand for `const` next to theme roles and for unused locals or imports.

## 2026-11-22 — Redesign screens pass: Posts & chat (`/OwnerPosts`) and "What is selling"
- **Built:**
  - `OwnerPostsPage` (`const OwnerPostsPage({super.key})`, no parameters), the redesign's `owner-posts.html`, in `lib/ui/store/owner_posts_page.dart`. Phone: 424 frame, back arrow (`canPop ? pop : go('/Dashboard')`). Desktop: the dashboard rail (`DashboardDesktopNav(current: posts)`) and content centred at 620. Two tabs, Posts and Chat; only the selected tab is built, so hidden feed videos cannot keep playing. Every working part is reused:
    - New post opens feed's `/AddPost` and re-reads `getStorePostsFamily` when it returns. It is opened, not embedded, because `AddPost` pops itself after a save.
    - Your posts are storefront's `ProfileFeedSliver` (phone) and `StoreDesktopFeedSliver` (desktop). These render feed's `EnhancedFeedPost`, whose `_PostOwnerMenu` supplies Edit caption and Delete. This page never deletes or edits anything itself.
    - When the same family key returns no posts, the page shows its own owner wording for the empty state.
    - Chat shows messaging's `conversationEntriesProvider`, filtered to the conversations where this account is the store (`!isCustomerView`), drawn with messaging's `ConversationRow` in one card. A tap calls `pushNamed('chatPage', extra: entry.toArgs(conversationNameLabel(...)).toMap())`, the same call `/ChatList` makes.
    - The Chat tab's badge is the sum of those conversations' `unreadCount`, and is hidden at zero.
  - "What is selling" (`owner-insights.html`) in `lib/ui/store/components/dashboard_selling.dart`. It sits after the "Run the store" grid on 2h and full width under the split on 3c. It shows the top 5 products by units ordered in the last 30 days. Revenue is the lines' recorded `subtotal`s (goods only, with a footnote saying so).
    - Data comes from the `items_detail` that `_enrichOrders` already puts on the rows `dashboardOrdersProvider` streams (`order_items`, else the `items` JSON). There is no new query, column or RPC.
    - The pure function is `dashboardSellingFrom` in `dashboard_data.dart`. It excludes only cancelled, canceled, refunded and returned orders, applies `created_at.toLocal()`, and groups by `product_id`, else by name.
    - There are four states: the stream has not answered yet (nothing is drawn), the stream failed (one line and Retry), no orders in the window, and orders whose line items were not recorded.
  - Links:
    - The 3c rail gains the "Posts & chat" row, between Orders and Insights in the prototype's order. From `/OwnerPosts`, the Insights row pops (or goes to `/Dashboard` on a cold link), and "Switch to shopping" always goes to `/`, because a pop there would land back on the dashboard.
    - The 2h grid gains a "Posts & chat" tile after New post. New post still opens `/AddPost`, and the desktop masthead's New post is unchanged, so writing a post is still one tap. I added a tile instead of retargeting New post as the prototype does; this removes no feature.
- **Fixed:** none
- **Planned:** none
- **Needs from the lead:**
  - Route, in `router.dart` beside `/Dashboard`: `GoRoute(path: '/OwnerPosts', name: 'OwnerPosts', pageBuilder: (context, state) => CustomTransitionPage(key: state.pageKey, child: const OwnerPostsPage(), transitionsBuilder: _buildOptimizedTransition))`, import `../ui/store/owner_posts_page.dart`. Please also add `/OwnerPosts` to the completed-customer bounce next to `currentPath == '/Dashboard'` (router.dart ~:734).
  - OWNERS: none. `lib/ui/store/` already belongs to merchant, so the gate's lane and owners checks pass.
  - Strings:

    | getter | kind | en | ar | used at |
    |---|---|---|---|---|
    | ownerPostsTitle | get | Posts & chat | المنشورات والشات | owner_posts_page.dart, dashboard_actions.dart, dashboard_desktop_nav.dart |
    | ownerPostsIntro | get | Show customers what you offer, and answer their messages. | ورّي الزباين بتقدّم إيه، وردّ على رسايلهم. | owner_posts_page.dart `_Header` |
    | ownerPostsTabPosts | get | Posts | المنشورات | `_Tabs` |
    | ownerPostsTabChat | get | Chat | الشات | `_Tabs` |
    | ownerPostsYours | get | Your posts | منشوراتك | `_YourPostsHead` |
    | ownerPostsEmptyTitle | get | No posts yet | لسه منشرتش منشورات | `_PostsTab` |
    | ownerPostsEmptyBody | get | Your first post shows customers what you offer. It appears in the Feed and on your page. | أول منشور ليك بيورّي الزباين بتقدّم إيه. بيظهر في المنشورات وعلى صفحتك. | `_PostsTab` |
    | ownerPostsChatIntro | get | Messages from customers. Only you and the customer see them. | رسايل الزباين. محدش بيشوفها غيرك إنت والزبون. | `_ChatTab` |
    | ownerPostsChatEmpty | get | No messages yet | لسه مفيش رسايل | `_ChatTab` |
    | ownerPostsChatEmptyBody | get | When a customer writes to you from your page or one of your posts, the conversation shows up here. | لما زبون يكتبلك من صفحتك أو من منشور من منشوراتك، المحادثة هتظهر هنا. | `_ChatTab` |
    | ownerPostsChatEmptyCta | get | Write a post | اكتب منشور | `_ChatTab` |
    | dashboardSellingTitle | get | What is selling | إيه اللي بيتباع | dashboard_selling.dart |
    | dashboardSellingNote | get | Items from your orders in the last 30 days, most ordered first. Cancelled orders are not counted. | الأصناف من طلباتك في آخر 30 يوم، الأكتر طلبًا الأول. الطلبات الملغية مش محسوبة. | dashboard_selling.dart |
    | dashboardSellingUnits | plural `(int count, String formattedCount)` via `_countPhrase` | One: `{count} ordered` · Other: `{count} ordered` | One: `اتطلب مرة واحدة` · Two: `اتطلب مرتين` · Few: `اتطلب {count} مرات` · Many: `اتطلب {count} مرة` · Other: `اتطلب {count} مرة` | `_SellerRow` |
    | dashboardSellingEmptyTitle | get | No orders in the last 30 days | مفيش طلبات في آخر 30 يوم | dashboard_selling.dart |
    | dashboardSellingEmptyBody | get | The items ordered most will show here. | الأصناف اللي بتتطلب أكتر هتظهر هنا. | dashboard_selling.dart |
    | dashboardSellingNoItems | get | Your orders in the last 30 days did not record which items were in them. | طلباتك في آخر 30 يوم متسجلش فيها الأصناف اللي اتطلبت. | dashboard_selling.dart |
    | dashboardSellingRevenueNote | get | Amounts are the item prices charged on each order, delivery not included. | المبالغ هي أسعار الأصناف في كل طلب، من غير التوصيل. | `_SellerList` |

    Existing getters reused: `dashboardNewPost`, `back`, `retry`, `tryAgain`, `chatLoadFailed`, `dashboardUnavailableTitle`/`Body`, `somethingWentWrong`, `egp`, `ownerNavInsights`. The "30" in `dashboardSellingNote` and `dashboardSellingEmptyTitle`/`NoItems` must match `dashboardSellingDays` (30) in dashboard_data.dart.
- **Needs from other teams:** none. Notes for them:
  - messaging: `ConversationListView` could not be used as it stands. Its empty state is shopper copy ("Find stores" → `go('/')`), and it lists the owner's shopper-side chats too. So the page draws messaging's `ConversationRow` itself. An `ownerOnly`/`emptyState` option on `ConversationListView` would let it be reused whole.
  - storefront: the slivers' empty state (`EmptyStates.noFeedPosts`) is shopper copy, so the page swaps it out itself.
- **Needs from the CTO:** none
- **Not built, and why:**
  - The composer opened in place: `AddPost` pops its route after a save, so embedding it would close this page. It opens as `/AddPost`.
  - The chat master-detail split inside this page: it would fork `ChatPage`. A tap pushes `ChatPage`, which draws its own rail beside the thread on desktop.
  - The prototype's "pickup orders" wording: this store's rows include delivery orders, so the copy says "your orders".
  - The "Run the store" grid's Analytics tile still opens `/AnalyticsDashboard`. The prototype points it at this section.
  - No raw hex was used; every colour is a `colorScheme` role.
- **Files touched:**
  - `lib/ui/store/owner_posts_page.dart` (new)
  - `lib/ui/store/components/dashboard_selling.dart` (new)
  - `lib/ui/store/components/dashboard_data.dart` (`dashboardSellingFrom` and its types)
  - `lib/ui/store/components/dashboard_actions.dart` (Posts & chat tile)
  - `lib/ui/store/dash_bord.dart` (section on 2h)
  - `lib/ui/store/web/dashboard_desktop_page.dart` (section on 3c)
  - `lib/ui/store/web/dashboard_desktop_nav.dart` (`DashboardNavDestination`, `current`, the Posts & chat row, header comment)
  - `docs/engineering/teams/merchant.md`
  - `docs/engineering/reports/merchant.md`
- **Verified:** `bash tool/team_verify.sh --team merchant <7 files>`:
  - `ok lane — every file is merchant's`
  - `ok 7 Dart file(s) parse`
  - `ok invisible characters: 7/7 files add none`
  - `ok strings: 60 uses checked against 1994 AppLocalizations members, 18 missing`, and the 18 FAILs are exactly the 18 getters in the table above
  - `ok l10n: app_localizations.dart unchanged from HEAD`
  - `ok 437 total` (owners)
  - Overall FAIL, from the missing strings only.
  - `dashboardSellingFrom` was copied to a temp file and run with `dart run` on sample rows:
    - It counts 3 orders in the window, 2 of them with items.
    - It prints `Latte 5 250.0` (the line named with the `'Product'` placeholder took the real name from its other line) and `Tea 1 20.0`.
    - The cancelled order, the 40-day-old order and the row with an unreadable date were left out.
    - Empty input gives 0 orders and no top items.
- **Not verified:**
  - Rendering at any width, theme or language.
  - Type errors: no analyze was run. Imports, named parameters and `const` were checked by reading the called code (`ConversationRow`, `ConversationEntry.toArgs`, `MessagingNotice`, `UnreadBadge`, both slivers, `getStorePostsFamily`, `orderProductNameLabel`, `orderPriceNumerals`).
  - That `messageList` marks a store-side conversation `isCustomerView: false` for an owner who has never chatted as a shopper. It should, since it compares `user_id` with the signed-in id.

## 2026-11-22 — Store sub-type picker in the store form
- **Built:** the owner's sub-type picker, in both compositions of `lib/Widgets/Froms/add_business_from.dart` (onboarding and dashboard), as specified in `reports/backend.md` 2026-11-22, Needs from other teams item 3.
  - **Placement:** the picker sits under the category chips. Options are `subTypesForStoreCategories(<chosen category>)`, labelled with `subTypeLabel(t, AppLocalizations.of(context)!.deviceLanguage)`. When the list is empty the picker is hidden, which includes the case where no category is chosen yet.
  - **Behaviour:**
    - The sub-type is optional and marked with the existing `storeSetupOptional`.
    - Tapping the picked chip again clears it.
    - The stored value is prefilled only when `subTypeBelongsTo(stored, categories)`, read from the model or a snapshot's `sub_type`.
    - A pick is dropped when the owner chooses a category it does not belong to.
  - **Save:**
    - The sub-type is written after the store row saves (`_handleProcess` step 3c), and only when it changed. The write goes through the new `StoreManager.saveSubType(storeId:, subTypeId:)` in `lib/providers/store_porvider.dart`, which calls storefront's `StoreRepository.updateSubType(storeId, picked?.id)`.
    - It never throws, so a store created in the same attempt is never rolled back over a sub-type.
    - It reuses `OpeningHoursSaveOutcome`. `false` from the repository is `notMigrated`.
    - On `notMigrated` or `failed`, `_showSuccessFeedback` shows a quiet warning instead of the success message, the same way opening hours does. When both the hours and the sub-type failed, only the hours note shows, because one snackbar replaces the other.
- **Fixed:** none
- **Planned:** none
- **Needs from the lead:** strings:

  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | storeSubTypeLabel | get | What kind of place | نوع المكان | add_business_from.dart `_buildSubTypePicker` |
  | storeSubTypeNote | get | Pick the one that fits best. Shoppers can filter by it on the category page. | اختار الأقرب ليك. الزباين يقدروا يفلتروا بيه في صفحة القسم. | `_buildSubTypePicker` |
  | storeSubTypeNotSavedYet | get | Store saved. Your kind of place can't be saved until a database update is applied. | المكان اتحفظ. نوع المكان مش هيتحفظ غير لما تحديث قاعدة البيانات يتطبق. | `_showSuccessFeedback` |
  | storeSubTypeSaveFailed | get | Store saved, but your kind of place wasn't. Try saving again. | المكان اتحفظ، بس نوع المكان متحفظش. جرّب تحفظ تاني. | `_showSuccessFeedback` |

- **Needs from other teams:** none. Storefront's `StoreModel.subType` and `StoreRepository.updateSubType` are already in the tree and are called as named.
- **Needs from the CTO:** none. `20261122_store_sub_type.sql` still needs applying for the pick to persist. Until then the form saves the store and shows the not-saved-yet note.
- **Files touched:**
  - `lib/Widgets/Froms/add_business_from.dart`
  - `lib/providers/store_porvider.dart`
  - `docs/engineering/teams/merchant.md`
  - `docs/engineering/reports/merchant.md`
- **Verified:** `bash tool/team_verify.sh --team merchant lib/Widgets/Froms/add_business_from.dart lib/providers/store_porvider.dart`:
  - `ok every file is merchant's`
  - `ok 2 Dart file(s) parse`
  - `ok invisible characters: 2/2 files add none`
  - `ok strings: 152 uses checked against 2033 AppLocalizations members, 4 missing`. The 4 FAILs are exactly the getters above.
  - `ok l10n` (parity unchanged)
  - `ok 437 total`
- **Not verified:**
  - Rendering.
  - Type errors: no analyze was run.
  - Behaviour against a migrated database. On an unmigrated one, the not-saved path depends on `updateSubType` returning false on PGRST204/42703.

## 2026-11-22 — Store form: steps at every width, a Review step, hours written from the weekly hours
- **Built** (`lib/Widgets/Froms/add_business_from.dart`; paint and flow only, CTO brief "easier to fill and follow up without being confused"):
  - **Creating a store uses steps at every width**, in both compositions: `steps = !_editing`. The steps are Basics, Location, Hours & contact, then Review.
    - Desktop onboarding keeps `OnboardingScaffold`'s value panel. The dashboard frame gets the step bar as `pinnedHeader`, and no `aside`. Back and Next sit in the pinned footer, and Next becomes Create on Review.
    - Review is a step, not a section. `_StoreSection` keeps its three values, and the top-level `_reviewStep` (3) and `_stepCount` (4) follow it, so editing, the index and every per-section rule are unchanged. Every `_StoreSection.values[step]` is guarded.
  - **Step bar** (`_buildStepBar`):
    - A live line reads "Step 2 of 4 · Location" (`reviewStepOf` + the step title).
    - Under it are four `_SectionSegment`s. The current step is a filled ring. A section with nothing left to fix is ticked, read live. Review is never ticked.
    - Every segment is tappable through `_goToStep`: back always, and forward only as far as the first step with something missing.
  - **Review step** (`_buildReview`, built only while it is on show, so no field key or `MediaUploader` is ever built twice):
    - At the top is either "Everything's in", or a "Still to do" panel. That panel lists each blocking field in `_StoreField` order, and a tap reveals the field with its errors.
    - Below that is one row per answer, each with an Edit link (`_revealField(field, showErrors: false)`). The rows are:
      - photo thumbnail;
      - name;
      - category · sub-type;
      - description, or "Not added";
      - address · city;
      - pin state;
      - hours (the hours text);
      - phone, or "Not added";
      - email, or "Not added".
    - Create is the footer primary. It runs `_handleProcess` unchanged, so a refusal still routes to the first thing to fix through `_revealFirstBlocking` / `_revealField`.
    - The thumbnail (`_buildReviewThumbnail`) is drawn from one of three sources, all at `coverDecodeWidth`:
      - on the web, the picked bytes (`MediaUploaderHelper.getWebMedia`);
      - elsewhere, the picked file (`Image.file`, behind `kIsWeb`);
      - otherwise, the stored URL through `CachedNetworkImage` + `remoteImageWebRender`.
    - A video shows an icon.
  - **Editing stays one page** with the jump bar (phone) or the side index (desktop). The sections and their order are the same, and there is no Review. `_buildSectionNav` lost its `current` parameter because only editing uses it now.
  - **Sections:**
    - Basics: name, category, the sub-type chips right under the category once one is picked, photo. The description is under More details.
    - Location: address, city, pin.
    - Hours & contact: weekly hours, phone, email. The hours text is under More details, with no "Optional" marker, and its closed row shows the text itself.
    - One name per section. Titles are `storeFormStepBasics`, `storeFormStepLocation`, `storeSetupSectionHours` and `storeFormStepReview`. Nothing renders "How customers reach you" any more (`storeSetupSectionReach` was already unused in code).
    - `_StoreField` order is now storeName, category, photo, description, address, city, pin, weeklyHours, phone, email, hours (the hours text has moreDetails; phone and email no longer do).
    - The keyboard chain follows the new order: city goes to phone, phone to email, and email goes to the hours text when More details is open.
  - **Copy, in plain words:**
    - Each step heading has one short line saying what the owner gets (`storeForm{Basics,Location,Hours,Review}Note`). The new form subtitles are `storeFormSubtitle` and `storeFormEditSubtitle`.
    - Replaced:
      - the old subtitle's "what the ranked board needs before it can list you";
      - the pin's "what Near me and delivery pricing actually read". The consequence is kept: "Without a pin, customers can't get delivery or find you on the map."
      - the photo's "frontage on the ranked board";
      - the category's "an in-store category is visited";
      - the group labels;
      - the field labels "Physical Location", "City Service Area", "Store Contact", "Storefront Banner" and "Store Location".
  - **Markers:** only optional controls say "Optional". The "Required" markers on the category, pin and photo are gone, and so is "Optional" on the weekly editor, which is now the hours input. The photo panel gains a danger line (`storeFormPhotoMissing`), because the marker was its only red text.
  - **"Finish later"** note is now `storeFormFinishLaterNote`: "You can come back to this from your account. What you've typed here won't be kept." It is wording only, with `maxLines` raised to 3.
  - **Sub-type on an unmigrated database:** `notMigrated` now shows `SnackBarHelper.info(storeFormSubTypeSavedLater)`, a calm note. A failed write still warns with `storeSubTypeSaveFailed`.
- **Fixed (hours, CTO decision 1; reverses the 2026-09-17 "Fill from weekly hours" ruling; header comment rewritten):**
  - **The weekly editor is the only hours input.**
    - "Set weekly hours" is now the panel's primary action.
    - In day-by-day mode, each open day without a clash gets "Use for every day" (`_copyDayToAll`). "Same hours every day" was already there.
    - The "Fill from weekly hours" button, its overwrite dialog, `_canFillHoursFromWeekly` and `_fillHoursFromWeekly` are deleted.
  - **The hours text is written automatically.** `_afterWeeklyHoursChanged` writes `buildOpeningHoursSummary` into the text, or '' when the week cannot be summarised (off, a clash, nothing open). It calls `changeWorkingHours` and `validateWorkingHours` exactly as typing does, so the global `ValidatorProvider` stays in step.
    - It runs after every weekly edit, after both populate methods, when the text field loses focus while empty, on the hours step's Next (`_checkSection`) and at the top of `_handleProcess`.
    - It does nothing when the text is already right, or when the owner wrote it.
  - **Hand edits are tracked** in `_hoursTextByHand`. Typing non-empty text sets it, and typing the field empty clears it.
    - On load, `_prefillHoursTextOwnership` marks the text as the owner's own unless it equals the summary of the loaded weekly hours in the form's language.
    - So a store with text and no weekly hours keeps its text, and the weekly editor is where the owner fills.
  - **A missing-hours refusal points at the weekly editor.** In `_fieldBlocks`, `weeklyHours` blocks on its own blocker, or on an invalid text that is not the owner's. `hours` blocks only when the owner wrote it and it is invalid. The weekly panel draws the danger border and `storeFormHoursMissing`, and the snackbar says "Set your opening hours." instead of "Working hours format incorrect".
  - The text field's helper line says which case it is in: written from your weekly hours, your own words, or empty. Its error shows only while the text is the owner's own.
  - A week with nothing open is now refused with `storeFormHoursNoneOpen` ("Set the times you're open."), in `_openingHoursBlocker` and under the editor. The old `storeHoursIssueNoneOpen` also offered "or remove weekly hours", and removing them blanks the auto text, which sent the owner round in a loop.
  - Defaults are unchanged: the editor still starts closed, so editing a store with no weekly hours does not trip `_openingHoursNoneOpen`.
- **Planned:** none. Possible follow-up, **proposed — needs CTO approval**: a "Back to review" shortcut after an Edit link. Today the Review segment of the step bar gets back in one tap.
- **Needs from the lead:**
  - Strings: 40 getters, all `get` except one `(field)`. The keys file is `C:\Users\User\AppData\Local\Temp\claude\1b8d3a718b29d9c4\489b9782-704b-48d0-acce-07eec3a84345\scratchpad\l10n-keys-storeform.json`, in the `["key","English","Arabic"]` format, and it lists them all:
    - `storeFormStepBasics`, `storeFormStepLocation`, `storeFormStepReview`
    - `storeFormSubtitle`, `storeFormEditSubtitle`
    - `storeFormBasicsNote`, `storeFormLocationNote`, `storeFormHoursNote`, `storeFormReviewNote`
    - `storeFormCategoryNote`, `storeFormCategoryDelivered`, `storeFormCategoryInStore`
    - `storeFormPhotoTitle`, `storeFormPhotoNote`, `storeFormPhotoMissing`
    - `storeFormAddressLabel`, `storeFormCityLabel`, `storeFormPhoneLabel`
    - `storeFormPinTitle`, `storeFormPinMissing`, `storeFormPinReady`
    - `storeFormHoursWeeklyNote`, `storeFormHoursMissing`, `storeFormHoursNoneOpen`, `storeFormHoursCopyToAll`
    - `storeFormHoursTextLabel`, `storeFormHoursTextAutoNote`, `storeFormHoursTextOwnNote`, `storeFormHoursTextEmptyNote`
    - `storeFormReviewHours`, `storeFormReviewNotAdded`, `storeFormReviewMissingValue`, `storeFormReviewPhotoAdded`, `storeFormReviewPinSet`, `storeFormReviewPinMissing`, `storeFormReviewMissingTitle`, `storeFormReviewReady`
    - `storeFormReviewEditField(field)`, text "Edit {field}"
    - `storeFormSubTypeSavedLater`, `storeFormFinishLaterNote`
  - No plurals.
  - Keys no longer used anywhere in `lib/`, for the lead to delete:
    - `storeHoursFillFromWeekly`, `storeHoursFillOverwriteTitle`, `storeHoursFillOverwriteBody`
    - `storeHoursWeeklyNote`, `storeHoursIssueNoneOpen`
    - `storeSetupSubtitle`
    - `storeSetupSectionStore`, `storeSetupSectionPlace`, `storeSetupSectionStoreNote`, `storeSetupSectionPlaceNote`, `storeSetupSectionReachNote`, and `storeSetupSectionReach` (already unused)
    - `storeSetupCategoryNote`, `storeSetupCategoryDelivered`, `storeSetupCategoryInStore`
    - `storeSetupPinMissing`, `storeSetupPinReady`
    - `storeSetupPhotoNote`
    - `storeSetupFinishLaterNote`
    - `storeSubTypeNotSavedYet`
    - `physicalLocation`, `cityServiceArea`, `storeContact`, `storefrontBanner`, `operatingHours`, `storeLocation` (a grep of `lib/` outside `l10n/` finds no other user)
  - `storeSetupRequired` is still used by post_from, product, product_type and edit_table_v2. Keep it.
- **Needs from other teams:** none.
- **Needs from the CTO:** one decision to confirm. Legacy text counts as hand-written (risk 1 below): a store's existing free text is kept and never overwritten automatically, even once weekly hours are set.
- **Risks in the hours auto-fill:**
  1. **Legacy text stays frozen (the most common case).** Almost every existing store has free text and no weekly hours, and that text counts as the owner's own. When those owners first set weekly hours, the old text (for example "9-5 daily") is kept. It keeps reaching shoppers verbatim and can contradict the new weekly hours until the owner clears or edits it. The field's note says so (`storeFormHoursTextOwnNote`). This is my reading of "keep their text, don't wipe it".
  2. **Language.** The text is written in the owner's app language, and shoppers read it verbatim in theirs. This was the 2026-09-17 reason not to generate it; the CTO overruled it.
  3. **Ownership after a language switch.** A loaded text counts as written for you only if it equals the summary in the current language. If the owner switches language, their old auto text is treated as theirs and frozen. It is kept, never wiped, but it stops following the weekly hours until they clear it.
  4. **Remove weekly hours, or an invalid week, blanks text that was written for the owner.** The save then refuses at the weekly editor, which is deliberate: no stale text. An owner who wants text-only hours has to type it.
  5. **Wording is not preserved.** Notes such as "closed on Eid" survive only if they were typed by hand. Editing the auto text by hand freezes it.
  6. **Unmigrated database.** `opening_hours` is not written there (`storeHoursNotSavedYet`), but the summary still is. Shoppers then see the summary as text, which is the intended fallback.
- **Files touched:**
  - `lib/Widgets/Froms/add_business_from.dart`
  - `docs/engineering/teams/merchant.md` (stamp, entry points, store form section, where-to-start)
  - `docs/engineering/reports/merchant.md`
- **Verified:**
  - `bash tool/team_verify.sh --team merchant lib/Widgets/Froms/add_business_from.dart`:
    - `ok every file is merchant's`
    - `ok 1 Dart file(s) parse`
    - `ok invisible characters: 1/1 files add none`
    - `ok strings: 192 uses checked against 2037 AppLocalizations members, 40 missing`. The 40 FAILs are exactly the getters above.
    - `ok l10n: app_localizations.dart unchanged from HEAD`
    - `ok 437 total`
  - `dart format --output=none` on the file parses cleanly.
  - The keys file was checked by script: 40 entries, matching the `l10n.storeForm*` getters used except the existing `storeFormThingsLeft`, with no new invisible characters.
- **Not verified:**
  - Rendering, and the layout at any width: four step segments at 320 get about 64 px each.
  - Type errors: no analyze was run.
  - The auto-fill behaviour in a running app.
  - The thumbnail on web and on device.

## 2026-11-30 — Store-operations forms brought into the redesign (visual pass)
- **Built:** nothing new. This was a restyle only. Save logic, validation, money and stock rules, uploads, repository calls, every field, every step (Basics, Location, Hours & contact, Review) and every constructor signature are unchanged.
  - `lib/Widgets/Froms/merchant_form_parts.dart` was done first, so every form and feed's `post_from.dart` carry it:
    - **Fields:** the label now sits above the field at 16 medium, in a `MergeSemantics` column, so screen readers announce label and field together. It no longer floats on the border. The field is white (`surfaceContainerLow`), at least 48 high, r12, with an `outline` edge, a 1.5 `primary` focus ring and a `primary` cursor. Field text is 16. Helper and error text sit under the field at 14 (the error at w500). The EGP unit inside the price field is 14.
    - **Chips:** at least 44 high, 16 labels. The selected chip is plum tint with a plum edge.
    - **`MerchantPanelAction`:** now the redesign's secondary button. It is white with an `outline` edge, plum content, 16 semibold, 44 high, r12. The `isPrimary` variant keeps the plum tint.
    - **`MerchantPrimaryButton`:** the one filled plum, now r12 with 16 semibold and no shadow.
    - **`MerchantIconButton`:** the back arrow, now 44, white with an `outline` edge.
    - **`MerchantProgressLine`:** plum, with 14 type.
    - **Section titles:** 17 on phones too (was 15). Section notes, header subtitles and `MerchantNote` are 14 (were 13.5 / 11.5). Headings and panel headers take 16 / 17.
    - **Rules:** every rule is `outlineVariant`.
    - **Constants:** the new ones are `kMerchantBodyStyle`, `kMerchantSmallStyle`, `kMerchantSmallStrongStyle`, `kMerchantLabelStyle`, `kMerchantControlStyle`, `kMerchantTapMin` (44), `kMerchantFieldMinHeight` (48) and `kMerchantControlRadius`. `kMerchantFieldPadH` went from 12 to 16.
  - `lib/Widgets/Froms/add_business_from.dart`:
    - **Themed composition** (`/AddBusiness`, `/EditStoreProfilePage`): `_FormInk.accent` is now `colorScheme.primary`, replacing the fixed `accentOn`. That carries to the step bar segments, the index, the switch, the review Edit links and the hours buttons.
    - **Same-every-day switch thumb:** it branches on `onboarding` instead of the colour test `ink.accent == AgoraTokens.accent`, which a user palette could break.
    - **Type and targets, both compositions:** the type is moved onto the 16/14 scale, the group eyebrow is 14 caps, headings are 17, and every `minTarget` (38) is now `kMerchantTapMin` (44).
    - **Onboarding fields:** `_StoreSetupField` now has the same layout as `MerchantTextField`: the label above the box, at least 48 high, helper and error at 14. It keeps its dark `ink` colours. The two compositions still differ only in paint.
    - **Header comment:** a REDESIGN note explains which palette references are deliberate.
  - `lib/Widgets/Froms/edit_product_fileds.dart`:
    - **Search field:** 48 high, `primary` ring, 16 text.
    - **Product cards:** the edge is `outlineVariant`, `primary` on hover. The price is `primary`, and the price row is pinned LTR ("250.00 EGP", as the dashboard's amounts are).
    - **Hover overlay:** the theme `scrim`, replacing fixed navy. The edit and delete quick actions are white discs with `primary` / `error` glyphs, replacing light plum and `movementDown` at 20%.
    - **Smaller items:** the subtitle is 14, the media header tint is `primary`, the offer heading is 17, and the targets are 44.
  - `lib/Widgets/Froms/product.dart` and `lib/Widgets/Froms/product_type.dart`: panel tints are `primary`; headings 17; the category line under the model panel 16.
  - `lib/ui/store/products/product_view.dart` (unreachable, CTO delete decision pending): `Colors.red` is now `colorScheme.error`, and the offer badge's black shadow is removed. Nothing else changed.
  - Dashboard leftovers: the score numerals in `dashboard_kpis.dart` and `dashboard_desktop_kpis.dart`, and the queue's "See all" button in `dashboard_desktop_orders.dart`, are `primary`, replacing `accentOn`. The queue dividers are `outlineVariant`. The deliberate U+200E before `#reference` is kept, and it is still the only one in the file.
- **Fixed:** two defects on the themed store form.
  - **Next/Create:** on `/AddBusiness` and `/EditStoreProfilePage`, `_StepButton` painted Next/Create with the fixed onboarding light plum (`AgoraTokens.accent` with navy text) instead of the theme's primary. It ignored dark theme and the user colour palettes. It now uses `primary`/`onPrimary` there, while onboarding keeps navy on light plum.
  - **Back:** Back used `hairlineOn` and is now a white secondary with an `outline` edge.
- **Planned:** none.
- **Needs from the lead:**
  - Optional: promote the form type constants (16 body, 14 small, 44 tap) into `AgoraTokens` if other teams adopt the redesign scale. They are local to `merchant_form_parts.dart` today because `design_tokens.dart` has no 16 or 14 style and no 44 floor.
  - No strings: every getter used already exists.
- **Needs from other teams:**
  - feed → `lib/Widgets/Froms/post_from.dart`: no change is needed. Its caption field (`MerchantTextField`) now shows "Post" above the box with the hint inside, and its panel actions are white secondaries with plum content. Feed should know its composer changed look.
  - discovery → `ranked_desktop_kit.dart` `movementInk`: optional. It still returns fixed hex values chosen by brightness rather than theme roles. BRIEF 1d maps movement to `--success`/`--danger`. It is used by `dashboard_desktop_kpis.dart`.
- **Needs from the CTO:** none.
- **Files touched:**
  - `lib/Widgets/Froms/merchant_form_parts.dart`
  - `lib/Widgets/Froms/add_business_from.dart`
  - `lib/Widgets/Froms/edit_product_fileds.dart`
  - `lib/Widgets/Froms/product.dart`
  - `lib/Widgets/Froms/product_type.dart`
  - `lib/ui/store/products/product_view.dart`
  - `lib/ui/store/web/dashboard_desktop_orders.dart`
  - `lib/ui/store/components/dashboard_kpis.dart`
  - `lib/ui/store/web/dashboard_desktop_kpis.dart`
  - `docs/engineering/teams/merchant.md` (stamp, the `merchant_form_parts.dart` entry, the "Redesign roles" line)
  - `docs/engineering/reports/merchant.md`
- **Deliberately left alone:**
  - **The onboarding composition's dark palette** in `add_business_from.dart`, about 70 `AgoraTokens.ink*`/`accent`/`surfaceDark`/`hairlineStrong` references in `_formInk(true)`, `_StoreSetupField`, `_CategoryChip`, `_Panel`, `_PanelAction`, `_OnDarkMaterial`, the onboarding footer, links and progress. It renders on accounts' fixed dark `OnboardingScaffold`, which the CTO kept as dark signage. The theme's plum on that canvas is about 2:1, and `onSurface` would be dark text on a dark canvas. It moves when accounts moves the canvas.
  - **`owner_posts_page.dart`, `dashboard_selling.dart`, `dashboard_header.dart` and `owner_storefront_page.dart`:** their only remaining hits are `Colors.transparent` on `Material` wrappers and tab underlines, which are not legacy colours. They are unchanged, and I did not re-size their `body135`/`label13` type: this brief asked for colours only there.
  - **The offer badge, offer toggle and offer field:** kept, because the brief keeps every field. BRIEF Part 1 lists "offers, promotions or discounts" as must-not-appear for the customer prototype, so this is a CTO call.
  - **The product card name (`title14`) and the offer pill (`title115`):** kept at their sizes inside the 2-column grid tile and on the photo.
  - **Radii:** panels keep r18 and cards r16. Controls moved to r12 (`--radius-md`).
- **Verified:** `bash tool/team_verify.sh --team merchant <the 9 Dart files>`:
  - `ok every file is merchant's`
  - `ok 9 Dart file(s) parse`
  - `ok invisible characters: 9/9 files add none`
  - `ok strings: 394 uses checked against 2132 AppLocalizations members, 0 missing`
  - `ok l10n: app_localizations.dart unchanged from HEAD`
  - `ok 443 total`
  - `PASS`
  - `dart format --output=none` parses all nine files.
  - U+200E count in `dashboard_desktop_orders.dart` is 1, as before.
  - No `accentOn`, `hairlineOn`, `BoxShadow` or gradient remains in the code of the nine files. One mention remains, in the store form's REDESIGN header comment.
- **Not verified:**
  - Rendering at any width or in Arabic: nothing was run.
  - **Field heights:** the label above the field adds about 32 px per field, so the forms are longer.
  - **Chip and step-segment wrapping:** at 16/14 at 320, the step segments are about 64–88 px each, and their labels are 14, two lines, then ellipsised.
  - **`MergeSemantics` on the label and field pair:** not checked with a screen reader.
  - **Type errors:** no analyze was run. New API uses are `MergeSemantics`, `Ink(width:, height:, decoration:)`, `OutlinedButton.styleFrom(backgroundColor:)`, `ElevatedButton.styleFrom(shadowColor:)` and `Row(textDirection:)`, all standard.
  - **Arabic sizes:** `localizedStyle` still takes 2px off in Arabic, so Arabic body is 14 and helpers 12. That is the house rule, but it is below the BRIEF floor. It is a cross-app decision for the lead or the CTO.

## 2026-11-30 — Store setup's onboarding composition on theme roles (follow-up)
- **Built:** nothing new. This is paint only. Layout, every field and step, the onboarding-versus-dashboard arrangement differences, and all behaviour are unchanged.
  - In `lib/Widgets/Froms/add_business_from.dart`, the onboarding composition now reads `colorScheme` roles below accounts' `OnboardingBrandTheme`, in the same paint as the onboarding screens:
    - **Palette:** `_formInk` returns one palette for both compositions. There is a new `_scheme` getter.
    - **Fields:** `_StoreSetupField` is white (`surfaceContainerLow`) with an `outline` edge, a `primary` ring and cursor, `onSurface`/`onSurfaceVariant` text and `error` errors.
    - **Sections:** `_StoreSetupSection` uses `outlineVariant` rules and `onSurface`/`onSurfaceVariant` text.
    - **Category chips:** `_CategoryChip` is white with an `outline` edge. Selected is the plum tint with a plum edge (`primaryContainer`/`onPrimaryContainer`). It was a filled light plum.
    - **Panels:** `_Panel` is white with an `outlineVariant` edge, or `error` when blocked.
    - **Panel actions:** `_PanelAction` is a white secondary with plum content. The emphasised one is the plum tint, not a second filled plum.
    - **Step buttons:** `_StepButton` is filled `primary`/`onPrimary` for Next/Create and a white `outline` secondary for Back, in both compositions.
    - **Page-arrangement footer:** Create uses accounts' `onboardingPrimaryButtonStyle(scheme)`.
    - **Links:** the footnote is `onSurfaceVariant`. The "Not a business owner?" and "Finish later" links are underlined `primary`, and their note is `onSurfaceVariant`.
    - **Progress:** a `primary` bar on `surfaceContainer`.
    - **Smaller items:** the description counter and the switch thumb (`onPrimary`) are on the same roles.
  - `_OnDarkMaterial` is deleted. `MediaUploader` now takes the brand theme as it is.
  - The header comments are rewritten.
- **Fixed:** none.
- **Planned:** none.
- **Needs from the lead:** none. No strings.
- **Needs from other teams:**
  - accounts → `lib/features/onboarding/onboarding_scaffold.dart`: the header's OWN-WORLD "Exception: merchant's `AddBusiness` still paints fixed dark-signage colours… `store_setup_screen.dart` pins the dark brightness" is now stale. Please delete that sentence. I did not edit their header.
- **Needs from the CTO:** none.
- **Shared/other-team edit (authorised by the lead for this follow-up):**
  - `lib/features/stores/store_setup/store_setup_screen.dart` (accounts): removed `brightness: Brightness.dark` from the `OnboardingBrandTheme` around `AddBusiness`.
  - The wrapper is kept, so store setup follows the app's brightness like the other onboarding screens.
  - Its comment is reworded to match.
- **Files touched:**
  - `lib/Widgets/Froms/add_business_from.dart`
  - `lib/features/stores/store_setup/store_setup_screen.dart`
  - `docs/engineering/teams/merchant.md` (the onboarding composition line, the compositions/palette rule, the redesign roles line)
  - `docs/engineering/reports/merchant.md`
- **Verified:**
  - `bash tool/team_verify.sh --team merchant lib/Widgets/Froms/add_business_from.dart`:
    - `ok every file is merchant's`
    - `ok 1 Dart file(s) parse`
    - `ok invisible characters: 1/1 files add none`
    - `ok strings: 192 uses checked against 2132 AppLocalizations members, 0 missing`
    - `ok l10n: app_localizations.dart unchanged from HEAD`
    - `ok 443 total`
    - `PASS`
  - `bash tool/team_verify.sh lib/features/stores/store_setup/store_setup_screen.dart`:
    - `ok 1 Dart file(s) parse`
    - `ok invisible characters: 1/1 files add none`
    - `ok strings: 0 uses checked …, 0 missing`
    - `ok l10n … unchanged`
    - `ok 443 total`
    - `PASS`
  - `dart format --output=none` parses both files.
  - A grep of `add_business_from.dart` for `AgoraTokens.(ink|inkMuted|inkFaint|inkDanger|accent|onAccent|surfaceDark|hairlineStrong|hairline|navy|onboardingCanvas|onboardingPanel)` and `_OnDarkMaterial`, excluding comment lines, finds nothing. The only mention left is the header comment that records their removal.
- **Not verified:**
  - Rendering in light or dark, at any width, and in Arabic.
  - Type errors: no analyze was run.
  - **`_formInk`'s parameter:** `_formInk(bool onboarding)` keeps its now-unused parameter so its callers are unchanged. Analyze may report nothing for it, because unused parameters are not a default lint.

### 2026-11-30 (lead) — offers dropped from the product forms

- CTO: drop the offer fields. The Offer section, its switch and text field are gone from `product.dart` and `edit_product_fileds.dart`, and the owner card no longer draws the offer badge (`_OfferBadge` deleted). New products save `hasOffer: false`; saving an edit clears an offer left on the row, so no badge outlives its control. The shopper-side `product_card.dart` still draws `has_offer` for rows nobody has re-saved. The `productOffer*` / `productSectionOffer*` strings are now unused.

## 2026-11-30 — Audit: gaps in the owner's operating loop (read-only)
- **Built:** none. This is an audit, and no code changed. I walked the loop end to end, phone (<900) and desktop (>=900), English and Arabic: Account → My business → Page / What you offer / Orders / Posts & chat / Insights, plus `/AnalyticsDashboard` and the café floor.
  - The items are ranked worst first.
  - Each item gives: the gap, the evidence, the owning team (from `OWNERS`), the effort, whether it needs a migration or strings, and the recommended fix.
  - **Real gaps:**
    1. **Off the Page tab, the owner's destinations lose the owner navigation, and desktop has three navigation models.**
       - Evidence:
         - The shells' owner nav makes only Page a tab. What you offer, Orders, Posts & chat and Insights are `context.push`ed full-screen routes (`navigation_bar.dart` `_OwnerBottomNav` routes list ~:276-282; `tab.dart` ~:318-350).
         - On a phone the owner bar disappears on all four of them.
         - At >=900 there are three models. Page shows the shell's 5-item owner side nav. `/Dashboard` and `/OwnerPosts` show merchant's own 8-row `DashboardDesktopNav` (`dashboard_desktop_nav.dart` ~:76-150). `/EditProduct`, `/OrderPage`, `/OrderDetail`, `/AnalyticsDashboard` and `/EditStoreProfilePage` show only a back arrow.
         - "Page" means two things. In the shell it is the storefront (`OwnerStorefrontPage`). In the rail it is the store form (`dashboard_desktop_nav.dart` ~:80, `/EditStoreProfilePage`).
         - Moving Offer → Orders always means Back, then a tap.
       - Owner: lead (`router.dart`, `navigation_bar.dart`, `tab.dart`) plus merchant (rail). Effort L. No migration. No strings.
       - Fix: draw the five owner destinations inside the shells (an owner `IndexedStack`, or a `ShellRoute` for the owner routes), then cut `DashboardDesktopNav` down to what the shell lacks. Until then, at least point the rail's Page at the storefront.
    2. **"Back to shopping" / "Switch to shopping" does not leave owner mode.**
       - Evidence:
         - `_LeaveBusinessMode` (`dashboard_header.dart` ~:150-160) and the rail's foot row (`dashboard_desktop_nav.dart` ~:185-197) only `pop()` or `go('/')`.
         - Nothing under `lib/ui/store` writes `ownerModeProvider`. Its writers are `you_page.dart:682`, `account_desktop_rail.dart:495`, `navigation_bar.dart:233` and `tab.dart:401,409`.
         - Effect: an owner on Insights who taps "Back to shopping" lands on the owner bar again.
       - Owner: merchant. Effort S. No migration. No strings.
       - Fix: set `ownerModeProvider` to false, then pop or `go('/')`, in both controls.
    3. **What you offer ignores `is_available`, so a café item that is off still reads as for sale, and café items have two editors.**
       - Evidence:
         - The manager card reads only `productEffectiveStock` (`edit_product_fileds.dart` ~:616-617).
         - The editor never shows or sets `isAvailable`; `copyWith` keeps the row's value (~:1381-1386).
         - So an item switched Off in pos's menu manager shows "N in stock" here, and checkout refuses it (`is_available = FALSE`, `20260916_checkout_server_fee_and_address.sql` ~:479).
         - Once `20260920_cafe_item_options.sql` is applied, its trigger forces Off at stock 0 (~:255-265). Restocking from `/EditProduct` would then leave the item Off. Only pos's item panel puts it back.
         - Price, stock and group are edited in both `/EditProduct` and `cafe/cafe_item_panel.dart`. BRIEF 1d forbids that duplication.
       - Owner: merchant + pos. Effort M. The migration is not needed for the first half, but the second half bites only once it is applied. Strings: about 2 (an "Off" marker and "Put back on").
       - Fix: show the Off state on the manager card and in the editor, and write `is_available: true` when the owner raises stock above 0 on an Off item. Then the CTO picks one editor for café items.
    4. **Stock is checked but never consumed.**
       - Evidence:
         - No migration decrements `products.stock_count` or `quantity` on an order. The only product updates are `20260918_hotels_travel_and_descriptions.sql:246` and the café repair in `20260920_cafe_item_options.sql:259,291`.
         - Checkout only compares stock with the cart line (`20260916_checkout_server_fee_and_address.sql` ~:474-479, ~:858-863).
         - So "5 in stock" allows any number of orders of up to 5 each. Only the owner typing 0 makes an item sold out.
         - BRIEF Part 1 lists "Stock or availability" as out of scope, so this is a decision, not a fix.
       - Owner: backend + commerce. Effort L. Needs a migration. No strings.
       - Fix: the CTO chooses. Either decrement inside `marketplace_checkout` (and give it back on cancel), or relabel stock as "available / sold out" only.
    5. **The owner cannot stop taking orders.**
       - Evidence:
         - `stores.is_active` is read-only in the app (`Models/store.dart:36-42`, never in `toMap`). It is what the cart and checkout refuse on.
         - There is no "closed today" or pause control. The weekly hours only govern Open now.
       - Owner: merchant (control) + backend (confirm the owner may write the column, and add a write path). Effort M. A migration is possibly needed. Strings: about 4.
       - Fix: **proposed — needs CTO approval**: a "Pause orders" switch on Page/Insights that writes `is_active` through a dedicated update, with the existing refusal copy on the shopper side.
    6. **Catalogue groups are hard to reach, and saving them throws the owner out of the flow.**
       - Evidence:
         - The only pusher of `/ProductType` is the add form (`product.dart:488`). The product manager, the 2h grid and both owner navs have no entry.
         - After a save, `product_type.dart:392` runs `context.go('/Dashboard')`. This wipes the stack. From the `/AddProduct` gate (no groups yet, `router.dart` `_AddProductRouteGate`) the owner lands on Insights instead of the add form they asked for.
       - Owner: merchant. Effort S. No migration. No strings (reuse the label at `product.dart:488`).
       - Fix: add an "Edit groups" action beside the manager's group chips. On save, pop when `canPop()`, else invalidate `getStore` and `getStoreProductCategories` so the gate rebuilds into `AddProduct`. `go('/Dashboard')` only on a cold link.
    7. **On a phone outside owner mode there is no way to the product list.**
       - Evidence:
         - The 2h "Run the store" grid has Add product but no What you offer (`dashboard_actions.dart` ~:55-110).
         - `/EditProduct` is pushed only by the owner bar, the rail, and the add form after a save (`product.dart:682`).
         - An owner who reaches Insights from the storefront header's Dashboard button (`owner_storefront_page.dart:289`) must add a product to see their products.
         - The map called this a deliberate desktop-only difference. In use it is a dead end.
       - Owner: merchant. Effort S. No migration. No strings (`ownerNavOffer` exists).
       - Fix: add a What you offer tile to the 2h grid.
    8. **The owner nav's Orders item carries no open-orders count.**
       - Evidence:
         - `navigation_bar.dart` ~:272 and `tab.dart` ~:336-341 draw Orders with no badge.
         - The 2h grid and the rail both badge open orders (`dashboard_actions.dart` ~:73; `dashboard_desktop_nav.dart` ~:94).
         - In owner mode, a new order shows only as the generic unread-notifications count on Page.
       - Owner: lead (shared shells). Effort S. No migration. No strings.
       - Fix: watch merchant's `dashboardOpenOrders` over `dashboardOrdersProvider`, for the owner's store, in both owner navs.
    9. **Insights and `/AnalyticsDashboard` answer the same questions from different reads, and the answers can disagree.**
       - Evidence:
         - "What is selling" (`dashboard_data.dart` `dashboardSellingFrom`: 30 days, top 5, excludes cancelled, refunded and returned) vs Analytics' "Most ordered items" (`analytics_dashboard.dart` `_TopItemsPanel` ~:1081, `getStoreAnalytics`: the whole read up to 1,000 orders, excludes cancelled and refunded).
         - Orders today vs today's takings and orders.
         - BRIEF Part 1 defines Insights as "what is selling and how your place was built". 1d forbids a feature in two homes.
         - Analytics is not on the old layout: it has width branches and the 3c vocabulary, so "not restyled" is dismissed.
       - Owner: pos (`lib/systems/`) + merchant. Effort M. No migration. Strings: maybe 1-2.
       - Fix: the CTO picks one home. Recommended: keep Analytics only for takings over time (the chart and money KPIs), drop its "Most ordered items", and link it from Insights' "What is selling".
    10. **The store's order page has no way to reach the customer, and a store cancel gives no reason.** These touch commerce's `/OrderPage` redesign.
        - Evidence:
          - `order_detail.dart` `_CustomerCard` (~:576-620) prints `customer_phone` as plain text. `url_launcher` is already a dependency (`pubspec.yaml:147`).
          - There is no "Message customer" action.
          - `_CancelOrderDialog` (`order_fulfilment.dart` ~:374-410) asks only for confirmation, while the café cancel takes a reason.
        - Owner: commerce (+ messaging to open a conversation). Effort S (tap-to-call) / M (chat, reason). No migration for call or chat. A reason may need a column. Strings: about 3-5.
        - Fix: tap-to-call on the phone line, a Message customer action, and a cancel reason passed through to the shopper's notification.
    11. **Offer badges outlive the offer controls (confirmed live).**
        - Evidence:
          - `product discovery/components/product_card.dart` ~:257-277 draws a "% off" badge from `original_price` and an `offerText` badge when `hasOffer`.
          - `DiscoveryProductCard` is live: `SearchProductGrid` builds it (`product_grid.dart:53,102`) and Favourites uses that grid (`favorite.dart:260`).
          - The owner can no longer clear either. The forms send `hasOffer: false` and `offerText: ''`, but `toInsertMap` skips an empty `offer_text` and writes `original_price` only when > 0 (map Known issue 6). So a "% off" set before today shows for good.
          - `ProductRepository.getFeaturedProducts` (`has_offer` filter, ~:436) has no caller.
        - Owner: discovery (card) + storefront (repository and model). Effort S. No migration. No strings.
        - Fix: drop both offer branches from the card. Delete `getFeaturedProducts`. The lead decides whether to null `original_price` and `has_offer` server-side.
    12. **The `/ProductType` model panel says "delivery" to every store unless the store form ran this session** (map Known issue 4, still open).
        - Evidence: `product_type.dart:302` reads `selectedCategoryProvider`, which only the store form sets.
        - Owner: merchant. Effort S. No migration. No strings.
        - Fix: read the category from `dashboardStoreProvider`.
  - **Cosmetic:**
    - C1. **Insights repeats the owner bar.** In owner mode the 2h grid repeats the bar's Orders, Posts & chat and "Edit profile" (= Page). The owner header's "Dashboard" (`owner_storefront_page.dart:286-289`) is the bar's "Insights". One destination has three names (Dashboard / Insights; Edit profile / Edit store / Page). Owner: merchant, S, no strings (reuse `ownerNavInsights` / `ownerNavPage`). Fix: in owner mode, keep only the grid tiles the bar lacks, and use the nav's words.
    - C2. **Analytics paint leftovers** (pos, S):
      - 6× `accentOn` / `hairlineOn`.
      - A stale note at `analytics_dashboard.dart` ~:116-121: `DashboardDesktopNav` already takes `current`.
      - An Arabic "keep the Latin size" workaround that is now redundant, since CLAUDE.md says the −2px is gone.
      - `MaterialLocalizations` dates in Arabic-Indic digits (~:852, ~:926, ~:1304).
    - C3. **`OrderCard`** (`lib/ui/Notification/commerce_ui.dart:683`, platform): old card, own status words. Its only caller is `ui/store/orders.dart:205`, which commerce is redesigning now. Commerce should replace it in that pass; platform then deletes `OrderCard`.
    - C4. **The stack grows on every save:** Add → Manager → Add → … (`product.dart:682`, `edit_product_fileds.dart:230`; map Known issue 17). Owner: merchant, S. Fix: `pushReplacement` or pop back to the manager when it is below.
    - C5. **No Reviews entry on the phone's 2h.** The desktop rail has one (`dashboard_desktop_nav.dart` ~:126-133). A phone owner reaches reviews only through their Page. Ranking's owner-replies work may want the entry. Owner: merchant, S.
    - C6. **Old routes:**
      - `/More`, `/FreeUser`, `/ReviewPage`, `/ProductView`, `/NaviBar` and `/ProfileView` have no in-app pushers (grep by path and by name) but are URL-reachable. The lead should remove the routes; check each widget file's other importers before deleting files.
      - `/SearchScreen` is live (7 pushers, e.g. `discover_page.dart:98`).
      - `/NotificationTest` is debug-gated (`redirect: kDebugMode ? null : '/'`). Keep it.
  - **Checked and dismissed:**
    - **Café wall display and floor** (`pos/wall_display.dart`, `table_management_grid.dart`, pos): rebuilt to the café spec on 2026-09-20/21, on `CafePalette` and fixed-dark signage by design. Not a redesign gap.
    - **Unmigrated-database fallbacks on the owner path all hold:**
      - status writes: `order_repository.dart` ~:350-395 falls back from `marketplace_set_order_status`;
      - weekly hours and sub-type: `OpeningHoursSaveOutcome.notMigrated`;
      - café columns: `cafeColumnsKnown`.
    - **How a new order reaches the owner while the app is open:** the applied 20260924 trigger writes the row, the realtime subscription reads it, and `_showLocalNotification` raises the banner (web `Notification` too). The double row (trigger + checkout's `_notifyStore`) is already tracked in STATUS §0b and with commerce.
- **Fixed:** none.
- **Planned:**
  - Waiting for the lead's pick. Merchant-owned and quick: items 2, 6, 7, 12, C1, C4 (and the rail half of 1). The merchant half of 3 is M.
  - **Map corrections, when this team next edits the map:**
    - Known issues #1, #2, #3, #5 and #9 are fixed per the map's own fix-pass note, but the table still lists them open.
    - #11 and the "add form cannot record stock 0" rule (~line 181) contradict line 12.
    - #10 is half-fixed: `onBack` exists, but Save still runs `go('/Dashboard')`.
    - "What you offer" missing from the phone grid should no longer be called deliberate.
- **Needs from the lead:**
  - Approve which items to do.
  - Item 1 (owner destinations inside the shells) and item 8 (Orders badge) are in shared files: `router.dart`, `navigation_bar.dart`, `tab.dart`.
  - C6: route removals in `router.dart`.
  - No strings yet. Items 3, 5, 9 and 10 will need some once scoped.
- **Needs from other teams:**
  - pos → `cafe/cafe_item_panel.dart` / `analytics_dashboard.dart`: items 3 (one editor for café items), 9 and C2.
  - commerce → `order_detail.dart` / `order_fulfilment.dart` / `orders.dart`: item 10 and C3. Item 4 with backend.
  - discovery → `product_card.dart`: item 11.
  - storefront → `product_repository.dart` `getFeaturedProducts`, and `toInsertMap` clearing: item 11.
  - backend → item 4 (stock decrement) and item 5 (owner write to `is_active`).
- **Needs from the CTO:**
  - Item 4: should stock be consumed by orders, or shown only as available / sold out?
  - Item 5: approve "Pause orders" (proposed feature).
  - Item 9: one home for "what is selling".
  - Item 3: one editor for café items.
- **Files touched:** `docs/engineering/reports/merchant.md` (this entry only).
- **Verified:**
  - Every claim above is from a read or grep of the cited file in this session. No Dart changed.
  - Read-only checks:
    - grep of every pusher of `/EditProduct`, `/AddProduct`, `/OrderPage`, `/ProductType`, `/AnalyticsDashboard` and the old routes;
    - grep of `ownerModeProvider` writers;
    - grep of `supabase/migrations` for any `UPDATE products` or stock write;
    - grep of `has_offer` / `hasOffer` readers.
- **Not verified:**
  - Nothing was rendered, at any width or in Arabic.
  - The café trigger's behaviour on restock (item 3) is read from its migration and the menu manager's header, not run.
  - Whether `stores_update_owner` admits an `is_active` write (item 5) is not checked against the live database.

## 2026-11-30 — Owner loop: leaving owner mode, What you offer on phones, groups from the manager, one café editor
- **Built:**
  - **Audit item 7.** The phone 2h grid has a "What you offer" tile (`ownerNavOffer`, `/EditProduct`) right after Add product (`lib/ui/store/components/dashboard_actions.dart:71`, `DashboardActions.build`). The grid now has 8 tiles, or 7 for a store without counter service.
  - **Audit item 6 (entry).** The product manager's group row ends with "Name your groups" (`productCategoryAction`), which pushes `/ProductType` (`lib/Widgets/Froms/edit_product_fileds.dart:429`, `_buildGroupChips`).
    - The action is shown whether or not the store has groups.
    - `/ProductType` now has a back arrow whenever `canPop` (`product_type.dart:211`, `onBack`).
  - **Decision D (audit item 3, merchant half).** Café items have one editor.
    - For a store where `dashboardHasInStoreService` is true, the manager shows `productManagerCafeNote` (new string, below) and an "Open the menu" action (`tableGoToMenuAction`).
    - A card tap opens pos's `showCafeMenuManager(context, storeId:)` instead of the editor (`edit_product_fileds.dart:178` card tap, `:258`-`:267` note and action in `_buildHeader`).
    - Café items can still be listed, searched and deleted there. The add form is unchanged for cafés, because the café menu manager has no "add".
  - **Off state for every store.**
    - The manager card prints "Off · <stock line>" in the error colour when `is_available` is false (`PremiumProductCard`, `edit_product_fileds.dart:668`).
    - The editor shows an Off note under stock: `cafeMenuOff · cafeMenuNeedsStock` at stock 0, otherwise `cafeMenuOff` alone (not `cafeMenuOffNow`, whose Arabic says "off the menu").
    - `_availableAfterSave` (`edit_product_fileds.dart:1172`; `_wasSoldOutOff` `:1165`) writes `is_available: true` when an Off item at stock 0 is saved with stock above 0, and otherwise keeps the row's flag. The preview follows the same rule.
- **Fixed:**
  - **Audit item 2. "Switch to shopping" did not leave owner mode.**
    - Cause: `_LeaveBusinessMode` (`dashboard_header.dart`) and the rail's foot row (`dashboard_desktop_nav.dart`) only popped or ran `go('/')`, and nothing cleared `ownerModeProvider`.
    - Fix: both now set `ref.read(ownerModeProvider.notifier).state = false` and then always `context.go('/')` (`dashboard_header.dart:158`, `dashboard_desktop_nav.dart:195`). A pop could land on `/EditProduct` or `/OwnerPosts`, which are owner screens.
    - The rail fix also covers `OwnerPostsPage` and pos's analytics page, which draw the same rail.
  - **Audit item 6 (save). `/ProductType` threw the owner out of the flow** with `go('/Dashboard')`. The new `_leaveAfterSave` (`product_type.dart:446`; `_atAddProductGate` `:433`) handles three cases:
    - Rendered by `_AddProductRouteGate` (`GoRouterState.uri.path == '/AddProduct'`): it invalidates `getStore`. That provider never refreshes itself, so this is what makes the gate rebuild into the add form the owner asked for.
    - Pushed: it pops back to the manager or the add form. Both re-read `getStoreProductCategories`, which is invalidated first.
    - Cold link: it runs `go('/EditProduct')`.
    - "Next: list your first product" now shows only at the gate, where it is true (`product_type.dart:376`).
  - **Audit item 12 (map #4). The `/ProductType` model panel told every store "delivery".**
    - Cause: it read `selectedCategoryProvider`, which only the store form sets.
    - Fix: it reads the owner's store from `dashboardStoreProvider` (`product_type.dart:318`) and applies the rule `_handleSubmit` writes with: the store's `productType` when it is DELIVERY or IN_STORE, else `resolveProductType(categories)`.
    - Until the store is known, only the note is drawn.
    - Dropped the `systems/providers.dart` import.
  - **C4 (map #17). The stack grew Add → Manager → Add on every save.**
    - Fix: `product.dart` `_returnToManager` (`:702`, called at `:683`) invalidates `productRow`. If the route match beneath is `/EditProduct` (`routerDelegate.currentConfiguration.matches`), it pops. Otherwise it runs `pushReplacement('/EditProduct')`, or `go` on a cold link.
    - The manager's own Add button is unchanged.
  - **Lost update in the product editor (lead, before `20261130_orders_reduce_stock.sql`).**
    - Cause: `ProductModel.toInsertMap` always sends `quantity` and `stock_count` (and `is_available`). Every editor save, even a price-only one, wrote back the stock loaded when the form opened, which silently undid orders placed meanwhile. The same applied to an Off that the café trigger set at stock 0.
    - Fix (`edit_product_fileds.dart:1467-1496`, `_handleSave`):
      - The row is written through `SupabaseDBService().update(table: 'products', filters: {'id'}, returnData: false)`, with the same map, `updated_at` and rethrow as storefront's `ProductRepository.updateProduct`, minus these keys:
        - `quantity` and `stock_count` are dropped when the parsed stock equals the `productEffectiveStock` the editor loaded. When it differs, both are written from the one field, as before.
        - `is_available` is dropped unless this save changes it (the restock rule above).
      - `ProductModel` and the repository were not edited.
    - Storefront may want an `updateProduct(product, {omit})` so this does not bypass the repository. That is listed under Needs from other teams.
  - Today's offer removal in `product.dart` and `edit_product_fileds.dart` stays removed (`hasOffer: false`, `offerText: ''` still written).
- **Note:** this is a separate 2026-11-30 entry, placed directly after the audit entry. It holds the audit's Built/Fixed; the audit entry itself is unchanged, because reports are append-only.
- **Planned:**
  - C1 (one name per destination, no duplicate tiles in owner mode) and C5 (Reviews on 2h), after the lead's item 1 settles the owner navigation.
  - Map known issue #18: there is no "put back on" control for a non-café Off item that has stock. This needs a CTO call, because a toggle in the editor would give the flag a second home.
- **Needs from the lead:**
  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | productManagerCafeNote | get | Your café's items are edited in the menu, the one list the till and the QR menu read. | أصناف الكافيه بتتعدّل من القائمة، نفس القائمة اللي بيقرا منها الكاشير ومنيو الـQR. | lib/Widgets/Froms/edit_product_fileds.dart:258 |
  - Item 1 stays with the lead, as briefed. None of `router.dart`, `navigation_bar.dart` or `tab.dart` was touched.
- **Needs from other teams:**
  - pos: a route for the café menu manager. Today `showCafeMenuManager` is a `Navigator.push`, and the manager calls it directly. When it gets a route, tell merchant and the call becomes a `context.push`.
  - storefront → `product_repository.dart`: optionally an `updateProduct` that can omit columns. The editor now writes its partial update directly through `SupabaseDBService` (see Fixed), because the repository always sends the full `toInsertMap`.
  - commerce and backend: no stock-rule change. `quantity`/`stock_count` are still written from one field. The only new write is `is_available: true` on an Off item restocked from 0, plus the stock columns left out of an editor save when the stock did not change (the lost-update guard). That guard matters once backend's `20261130_orders_reduce_stock.sql` decrements stock.
- **Needs from the CTO:** issue #18 above, whether a non-café owner may switch an Off item back on from the editor.
- **Files touched:**
  - lib/ui/store/components/dashboard_header.dart
  - lib/ui/store/web/dashboard_desktop_nav.dart
  - lib/ui/store/components/dashboard_actions.dart
  - lib/Widgets/Froms/edit_product_fileds.dart
  - lib/Widgets/Froms/product_type.dart
  - lib/Widgets/Froms/product.dart
  - docs/engineering/teams/merchant.md (stamp; entry points; code map; save paths; providers; rules; known issues #1–5, #9–11 and #17 marked fixed or resolved, #18–19 added; the "deliberate desktop-only" note removed; stale decode-helper rule)
  - docs/engineering/reports/merchant.md
- **Verified:**
  - Gate (`bash tool/team_verify.sh --team merchant <6 files>`):
    ```
    ok    every file is merchant's
    ok    6 Dart file(s) parse
    ok    invisible characters: 6/6 files add none
    FAIL  missing string getter `productManagerCafeNote`, used at lib/Widgets/Froms/edit_product_fileds.dart:258
    ok    strings: 166 uses checked against 2144 AppLocalizations members, 1 missing
    ok    l10n: keys en 2168 -> 2180, ar 2212 -> 2224; Arabic characters 43529 -> 43748 (+219); parity en-only 11 -> 11, ar-only 55 -> 55
    ok    445  total
    ```
    - The one FAIL is the string requested above.
    - The l10n key and Arabic changes come from other teams' uncommitted strings. Merchant did not edit `app_localizations.dart`.
  - `dart analyze` on the six files reports one issue: `error - edit_product_fileds.dart:258:41 - The getter 'productManagerCafeNote' isn't defined` (undefined_getter). That is the same requested string, and there are no other errors, warnings or infos.
- **Not verified:**
  - Nothing was rendered.
  - Not yet checked in the running app:
    - the gate rebuilding into the add form after a group save;
    - `matches[length-2].matchedLocation` under the shell's route tree (if the match is not found, the fallback is `pushReplacement`, which is still correct);
    - the "Name your groups" action wrapping with the chips at 320 px and in Arabic;
    - the café redirect on a real café store.
  - Not run: a save racing a live order, i.e. a price-only save while an order decrements stock. The guard is read from the code only.
  - Not run: the trigger interplay with `is_available: true` on restock, because `20260920_cafe_item_options.sql` is not applied.

## 2026-11-30 — One owner navigation on every owner screen (audit item 1, item 8, C1, C5)
- **Built:**
  - **Design: one wrapper in the router, drawing the shells' own owner nav.** New `lib/ui/store/components/owner_chrome.dart`.
    - `OwnerChrome(current:, child:)` (`:163`). When `ownerNavActiveProvider` is true (a completed store owner and `ownerModeProvider`, the same test the shells make; `:60`), it draws the owner nav around the page:
      - Phone (`!AgoraTokens.isWeb`, the width the `/` builder uses to pick a shell): `Scaffold(body: page, bottomNavigationBar: OwnerBottomBar(current))`. This is NaviBar's own arrangement, and the shells already nest page Scaffolds this way.
      - Desktop: `OwnerSideNavLayout(current)`, the shell's side nav and top strip, with the page given a `MediaQuery` at its real width, as in `MyTab`.
      - Otherwise it is a pass-through.
    - `OwnerChromeScope` (`:143`) lets a page ask `isActive(context)`.
    - The nav is a single widget, not a copy. In the shells, `_OwnerBottomNav` and `_SideNav`'s owner list now take the current destination. `OwnerBottomBar` (`navigation_bar.dart:187`) and `OwnerSideNavLayout` (`tab.dart:246`) are public. The shells draw them with `OwnerDestination.page`, and `OwnerChrome` draws them with the route's own destination.
    - Why this approach, and not an owner `ShellRoute` or `IndexedStack`:
      - The owner routes stay top-level. `_returnToManager`, `_leaveAfterSave` and analytics' `_open` read `matches[length-2]`, and they keep working.
      - The shells' IndexedStack and visited set are untouched.
      - A shopper sees exactly what they saw before. Outside owner mode, including on a cold deep link (owner mode is session-only and starts false), the chrome is a pass-through, so an owner's page keeps its own layout. That page does carry this task's C1/C5 changes:
        - "Edit store" in the rail and the 2h grid;
        - "Back to browsing" in the 2h header and the rail;
        - "Insights" with an insights icon in the storefront header;
        - a Reviews tile on 2h;
        - the header and rail exits now pop to the shell instead of `go('/')`.
  - **Moving between destinations: `openOwnerDestination` (`owner_chrome.dart:90`). It is a "replace" that keeps the shell underneath.** I chose this over a literal `go`, which would dispose the shell and its kept tabs on every tap, and would make Android back exit the app.
    | Situation | What happens |
    |---|---|
    | Already on the destination | Nothing |
    | Destination is beneath (Orders tapped on `/OrderDetail`) | Pop to it |
    | Shell is beneath | Pop to `/`, then push the destination. Page stops at the shell |
    | Cold link, no shell beneath | `go` |
    - The router is captured before popping.
    - go_router 14.8.1 updates `currentConfiguration` synchronously on a pop: the Navigator is built with `onPopPage` (`builder.dart:443`, not `onDidRemovePage`), its handler calls `_completeRouteMatch` (`delegate.dart`), and no route here has `onExit`. `push` uses `currentConfiguration` as its base.
    - The stack is never deeper than shell + one destination + its details.
  - **Leaving: `leaveOwnerMode` (`:118`).** It clears the flag, then pops to the shell, or runs `go('/')` on a cold link. Four controls use it: the strip's "Back to browsing" (`navigation_bar.dart:251`), the side nav's foot (`tab.dart:482`), 2h's header exit and the rail's foot (both below). On an owner route, flipping the flag alone would have left a pass-through page with no way back.
  - **Router (granted).** `ownerRoutePage(state, destination, page)` (`router.dart:595`) wraps these routes, highlighted as shown:
    | Highlight | Routes |
    |---|---|
    | orders | `/OrderPage` (`:1110`), `/OrderDetail` (`:1121`) |
    | offer | `/AddProduct` (`:1132`), `/ProductType` (`:1200`), `/EditProduct` (`:1297`) |
    | posts | `/OwnerPosts` (`:1154`) |
    | insights | `/Dashboard` (`:1164`), `/AnalyticsDashboard` (both branches, `:1472`, `:1494`) |
    | page | `/EditStoreProfilePage` (`:1286`) |
    - Each route keeps one page type (`CustomTransitionPage`). In owner mode both its `transitionDuration` and its `reverseTransitionDuration` are zero, and its builder returns the child, so the web scale-in does not animate the nav in on every tap. A 300 ms reverse would have left a popped page frozen on screen. Outside owner mode the transition is unchanged.
    - Not wrapped, as briefed: the café routes (`/ManageTables`, `/CreateTables`, `/table`, `/cloudehub/*`), `/AddPost`, `storeReviews` and `chatPage`.
  - **Desktop collapsed choice is shared.** `tab.dart` has one `_sideNavCollapsed` notifier, loaded once per session (`:105`). Its frame `_ShellLayout` (`:288`) is used by both `MyTab` and `OwnerSideNavLayout`, so the nav keeps its width across owner routes.
  - **Audit item 8: Orders badge.** `ownerOpenOrdersProvider` (`owner_chrome.dart:70`; `dashboardOpenOrders` over the owner's `dashboardOrdersProvider`; null means no badge) puts a count on Orders in both owner navs (`navigation_bar.dart:284`, `tab.dart:419`). It is watched only while the owner nav is drawn.
  - **One navigation model per page:**
    - 3c and `/OwnerPosts` skip `DashboardDesktopNav` inside the chrome (`dashboard_desktop_page.dart:84-92`, `owner_posts_page.dart:132-160`).
    - The rows only the rail had move to 3c's masthead when the store has resolved: Reviews (`storeReviews`), Analytics (`extra: id`) and Tables (café only) (`_Masthead`, `dashboard_desktop_page.dart:175`).
    - `/OwnerPosts` drops its phone back arrow inside the chrome, and its title takes the page inset.
    - The 2h header drops its exit inside the chrome, because the strip carries it (`dashboard_header.dart:129`).
    - Outside owner mode the rail stays. It is those screens' only navigation there.
  - **C1, one name per destination:**
    - The store form is "Edit store" (`ownerEditStore`) in the rail (it was "Page", which in the owner nav means the storefront; `dashboard_desktop_nav.dart:91`) and in the 2h grid (it was "Edit profile").
    - The owner header's "Dashboard" is now "Insights" (`ownerNavInsights`, `owner_storefront_page.dart:289`).
    - The exit is "Back to browsing" (`navBackToShopping`) in the header and the rail, as in both shells. `dashboardSwitchToShopping` now has no reader.
    - Inside the chrome the 2h grid drops What you offer, Orders and Posts & chat, because the bar has them (`dashboard_actions.dart:62-102`).
  - **C5.** The 2h grid has a Reviews tile (`/store/<id>/reviews`, once the store has resolved) in both modes.
- **Fixed:**
  - Audit item 1. Off the Page tab, the owner lost the owner navigation (phone), and desktop mixed three models.
    - Cause: only Page was a shell tab, and the other owner destinations were full-screen pushes.
    - Fix: every owner route now draws the shell's owner nav in owner mode (above).
    - `/EditProduct` had no back control at all on a phone. In owner mode it now has the bar.
- **Planned:**
  - The 3c identity block (logo, name, category) was part of the rail, so it is not shown inside the chrome. If the CTO wants it, it can go in the masthead (no new strings).
  - The bar's Orders badge is not spoken by screen readers: `_NavButton` exposes only the label, while the rail and grid say "N open orders". This is a small follow-up in `navigation_bar.dart` (lead-held) that reuses `dashboardOpenOrders`.
  - Map known issues #18 and #19 are unchanged.
- **Needs from the lead:**
  - **OWNERS:** add `lib/ui/store/components/owner_chrome.dart` → merchant. The owners check passed only because the file is untracked.
  - **Expected lane FAILs** for the three granted shared files: `lib/helpers/router.dart`, `lib/Widgets/tab.dart` and `lib/Widgets/navigation_bar.dart`.
  - Strings: none added or needed.
  - `dashboardSwitchToShopping` is now unused. Delete it from both maps when convenient.
- **Needs from other teams:**
  - commerce → `lib/ui/store/orders.dart` `_OrdersHeader`: inside the owner nav, `/OrderPage` is a destination, but it still draws its back arrow. After an owner-nav tap the arrow pops to the shell (Page). This is harmless, but the arrow could hide when `OwnerChromeScope.isActive(context)` is true, as `/OwnerPosts` now does. `/OrderDetail` should keep its back arrow.
  - pos → `lib/systems/analytics_dashboard.dart`: nothing required. It no longer draws `DashboardDesktopNav` (checked today), so the chrome adds the side nav with no double rail. Its own back control stays, which is right for a detail screen.
  - commerce/backend: no change to stock or money.
- **Needs from the CTO:** none.
- **Files touched:**
  - lib/ui/store/components/owner_chrome.dart (new)
  - lib/helpers/router.dart (granted)
  - lib/Widgets/navigation_bar.dart (granted)
  - lib/Widgets/tab.dart (granted)
  - lib/ui/store/web/dashboard_desktop_page.dart
  - lib/ui/store/web/dashboard_desktop_nav.dart
  - lib/ui/store/owner_posts_page.dart
  - lib/ui/store/components/dashboard_header.dart
  - lib/ui/store/components/dashboard_actions.dart
  - lib/ui/pages/User/owner_storefront_page.dart
  - docs/engineering/teams/merchant.md (stamp; entry-point row "Owner navigation"; code-map section "Owner navigation"; header, grid, rail, masthead and owner-header lines; contracts; "where to start")
  - docs/engineering/reports/merchant.md
- **Verified:**
  - Gate (`bash tool/team_verify.sh --team merchant <10 files>`):
    ```
    FAIL  lib/helpers/router.dart is not merchant's (fine only if the brief handed it over)
    FAIL  lib/Widgets/tab.dart is not merchant's (fine only if the brief handed it over)
    FAIL  lib/Widgets/navigation_bar.dart is not merchant's (fine only if the brief handed it over)
    ok    10 Dart file(s) parse
    ok    invisible characters: 10/10 files add none
    ok    strings: 97 uses checked against 2145 AppLocalizations members, 0 missing
    ok    l10n: keys en 2168 -> 2181, ar 2212 -> 2225; Arabic characters 43529 -> 43815 (+286); parity en-only 11 -> 11, ar-only 55 -> 55
    ok    446  total
    ```
    - The three FAILs are the granted shared files.
    - The l10n movement is other teams' uncommitted strings. Merchant did not edit `app_localizations.dart`.
  - `C:/src/flutter/bin/dart.bat analyze` on the same 10 files: `No issues found!` After the reverse-duration fix, router.dart and owner_chrome.dart were analyzed again (`No issues found!`) and the gate was re-run, with the same lines as above.
  - go_router 14.8.1 source was read for the synchronous-pop assumption (`delegate.dart` `_completeRouteMatch`, `router.dart` `push` with `base: routerDelegate.currentConfiguration`).
  - Phone height, by arithmetic only, for a form inside the chrome at 320×568: strip 44 + bar 64 leave 460, and the status bar (about 24) leaves about 436. The store form's header, pinned step bar and Save footer take about 200, which leaves about 236 for fields. That is tight but scrolls, and a notched phone's home-indicator inset takes more. The keyboard covers the bar (the outer Scaffold places the bar under it and resizes only the body).
- **Not verified:**
  - Nothing was rendered, at any width or in Arabic.
  - Not yet run in the app:
    - the pop-then-push sequence;
    - Android system back on an owner destination (it should pop to the shell);
    - the shared collapsed width across routes;
    - 3c's masthead wrapping five buttons at 900-1000 px.
  - The Orders badge needs a signed-in owner with open orders.

## 2026-12-01 — Add product and Edit product: one plain column
- **Built:** CTO: "the color yes but the layout and fields placement are old and confusing make them simple". Same 2026-11-30 kit and colour roles; new layout and field order on both screens.
  - **`/AddProduct`** (`lib/Widgets/Froms/product.dart` `_buildForm` :308). Before: subtitle; "The product" (name, description*) / "Price and stock" (price, stock, stock note) / "Where it belongs" (group chips with a Required marker and a missing line, fulfilment readout panel) / "The photo" (panel, header, note, uploader); "Save Product". After: Photo (`_buildPhotoField` :550) -> Name (autofocus) -> Price (EGP) | Stock (`MerchantFieldPair`, stacks below 336) -> Group (`_buildGroupChooser` :415: optional, nothing preselected, a second tap clears, "Name your groups" always at the end of the chip row) -> [fulfilment chips, only for a store whose categories span both kinds, `_buildFulfilmentChoice` :510] -> Description (optional, 3 lines, last). One pinned "Add Product" (:595). Keyboard: Name -> Price -> Stock -> Description (done).
  - **Editor in `/EditProduct`** (`lib/Widgets/Froms/edit_product_fileds.dart` `_ProductEditor.build` :1073). Before: subtitle; "How it will look" (live preview card) / "The product" (name, description) / "Price and stock" (pair, stock note, Available switch, Off note) / "Where it belongs" (group chips, fulfilment chooser, always shown) / "The photo" (panel, on-file note, uploader); "SAVE UPDATES". After: Photo (stored photo or the new pick, drawn large; `_buildPhotoField` :1356) -> Name -> Price | Stock -> Available to order switch + the existing Off/needs-stock note -> Group (chips + "Name your groups", `_buildGroupChooser` :1230) -> [fulfilment chips only when the owner's store spans both kinds, or the row's word disagrees with the store's, `_buildFulfilmentChooser` :1315] -> Description (optional, last) -> Delete, a quiet text action (`_buildDeleteAction` :1393). One pinned "Save" (:1435). The manager grid is unchanged.
  - Shared parts in `lib/Widgets/Froms/merchant_form_parts.dart`, **usable by feed's `post_from.dart`**: `MerchantTextField.autofocus` (:645, default false, additive) and `MerchantPhotoField` (:1369: label + optional marker, a 180-high preview of the pick or a stored URL decoded at `coverDecodeWidth`, drawn only when there is a photo, then the `uploader` widget passed in). No existing signature changed.
  - `lib/core/utils/store_type_resolver.dart`: `productTypeWordForStore` (:43, the rule `_handleSubmit` and `/ProductType` already apply) and `storeCategoriesSpanBothTypes` (:60, each comma segment matched against the two lists; an unknown segment counts as neither).
  - Delete in the editor: the card's dialog and `deleteProduct`, lifted into top-level `_confirmAndDeleteProduct` (:610, returns bool); the editor closes after a delete.
  - "Name your groups" in the editor (new there). `/ProductType` invalidates `getStoreProductCategories`, while the editor reads `selectedStoreStream`, so the editor awaits the push and then invalidates `selectedStoreStream(storeId)`.
- **Removed:** every `MerchantSection` title and note on both screens, both frame subtitles, `productStockNote`, the photo panel, its header and notes (`productMediaOptionalNote`, `productEditorMediaOnFile`), the add form's fulfilment readout panel (`_buildFulfilmentNote`), the editor's always-on fulfilment chooser, the editor's live preview card (`_buildPreview`), the group's Required marker and its `productCategoryMissing` line (it never blocked the save), and the add form's `getStore` listener that preselected the store category as the group.
- **Deliberate rule changes (not presentation):**
  - The add form no longer requires a description (`_validateForm` :154 drops `isDescriptionValid`), as the brief's "Description: optional" asks; the editor never required one. `_triggerAllValidation` keeps its four keys.
  - The group starts empty: `initState` (:126) clears `productPro` after the first frame (it is not autoDispose). Saved with no group, `_handleSubmit`'s fallback writes the store category, which is what the preselect used to write.
  - Fulfilment: the add form writes the store's word as before; only a both-kinds store sees two chips (`_chosenProductType`, applied in `_handleSubmit` :741 only when the store still spans both). The editor writes the row's own `product_type` back unchanged unless the chooser is drawn and used. It never re-derives, because that would retype rows and move items across the café redirect.
- **Kept exactly:** `_handleSubmit` (store lookup, upload to `product-images/<storeId>/<uuid>_<name>`, category fallback, stock to `quantity` + `stock_count`), `_returnToManager`, `_clearForm`; the editor's `_handleSave` lost-update guard, `_availableAfterSave` / `_availableChoice` / `_wasSoldOutOff`, `hasOffer: false, offerText: ''`, the café redirect in the manager, and validation thresholds (name >= 4, price > 0, stock 0..9999 on add / >= 0 on edit). `AddProduct.build` now `ref.watch`es `getStore(uid)`. The removed listener was what kept that autoDispose family alive for `_onSave` / `_handleSubmit`.
- **Fixed:**
  - The editor's group error printed the raw exception. It now shows `errorLoadingCategories` + Retry.
  - Checked: an Add with no description inserts `''`. `products.description` is `TEXT DEFAULT ''` with no CHECK (20260314_init_schema.sql).
- **Planned:** once platform exposes a pick trigger on `MediaUploader`, make the photo preview itself the tap target and fold the uploader's "Photo selected" row into it.
- **Needs from the lead:** optional sentence-case strings. The closest existing ones are used meanwhile, so the gate shows no missing getter:
  | getter | kind | en | ar | used at |
  |---|---|---|---|---|
  | productFormAddButton | get | Add product | أضف المنتج | product.dart `_buildFooter` (now `addProduct`, "Add Product") |
  | productPhotoLabel | get | Photo | الصورة | both `_buildPhotoField` (now `productSectionMedia`, "The photo") |
  | productDeleteAction | get | Delete this product | امسح المنتج ده | edit_product_fileds.dart `_buildDeleteAction` (now `deleteProduct`, "Delete Product") |
- **Needs from other teams:** platform -> `lib/helpers/media_uploader.dart` -> a way for the caller to open the picker, either a `child`/`builder` slot or a controller with `pick()`. Today the picker is private, so a form's own large photo box cannot be the tap target, and the uploader always draws its own "Photo selected" row and a 56-high button under the preview. feed -> `post_from.dart` may use `MerchantPhotoField` and `MerchantTextField(autofocus:)`. Nothing of theirs changed.
- **Needs from the CTO:** none. (The description becoming optional on add follows the brief; say so if it should stay required.)
- **Files touched:** `lib/Widgets/Froms/product.dart`, `lib/Widgets/Froms/edit_product_fileds.dart`, `lib/Widgets/Froms/merchant_form_parts.dart`, `lib/core/utils/store_type_resolver.dart`, `docs/engineering/teams/merchant.md`, `docs/engineering/reports/merchant.md`.
- **Verified:**
  - `bash tool/team_verify.sh --team merchant` on the four Dart files: lane ok; parse ok (4 files); invisible characters ok (4/4 add none); strings ok (90 uses, 0 missing); owners ok; **PASS**. The gate also reported `app_localizations.dart` moving (en 2182 -> 2183, ar 2226 -> 2227, +4 Arabic characters, parity unchanged). That change is not merchant's: it is another batch in the shared tree.
  - `dart analyze` on the four files: "No issues found!"
- **Not verified:**
  - Nothing was rendered: the 320 / 424 / 900+ layouts, RTL and the photo preview on web and on a device.
  - Autofocus opening the keyboard on a phone.
  - The both-kinds chips on a real "Fashion, Coffee Shops" store.
  - A delete from the editor against the live database.

## 2026-12-02 — lead — product group is a required dropdown (`fe3b60fc`)
- **Built:** `MerchantDropdownField` / `MerchantDropdownOption` in `merchant_form_parts.dart`; both product forms use it in place of the group chips. Save is refused with no group (`_groupValid`). A store with no groups sees `productCategoryNone` and "Name your groups".
- **Supersedes:** the 2026-12-01 "group is optional" rule. `_handleSubmit`'s category fallback in `product.dart` is now unreachable from the form, and the file header comments in both forms still say "group chips".
- **Verified:** `dart analyze` clean on the three files; `team_verify.sh` PASS; live hashes match on both domains.
- **Not verified:** nothing rendered signed in.

## 2026-12-02 — lead — product groups are real records (not committed, migration not applied)
- **Why:** the CTO: renaming a group left its products behind, and a store could not have a fifth. Approved: real records, a maximum (20), names from 2 letters, cafés too, every change applied to all the group's products.
- **Built:** `20261202_store_product_groups.sql` (backend lane), `product_group_repository.dart`, `product_type.dart` rewritten (rename, delete with a destination, move up, add). Both product forms, the manager chips, the add gate, the store tabs and the café screens read `StoreModel.productGroups` / `groupSlotsOf`. `updateStore` no longer sends the group names. `ProductTypeManager` and the `productType*` validators are deleted.
- **Overrides:** CAFE_SUITE_SPEC §6 "exactly four groups" and acceptance item 5 (CTO, 2026-12-02). "Rename one to free a slot" is gone.
- **Unmigrated database:** group names still show everywhere; the groups screen says the groups could not be loaded. Apply the migration before deploying.
- **Verified:** the migration and 41 behaviour checks on an in-process Postgres (PGlite) with a reduced schema; `dart analyze` 0 errors, 0 warnings on the touched areas; `team_verify.sh` PASS.
- **Not verified:** nothing rendered signed in; the migration has not run on Supabase.
