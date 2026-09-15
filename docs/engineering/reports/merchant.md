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
