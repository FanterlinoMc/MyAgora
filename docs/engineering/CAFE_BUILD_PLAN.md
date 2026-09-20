# Café suite — build plan

Source of truth for pixels and rules: `docs/design/CAFE_SUITE_SPEC.pdf` (v1.0, design file
*Cafe POS and Table System*, 20 Sep 2026). `CAFE_SUITE_SPEC.txt` beside it is the same
document as text, so it can be grepped and quoted. This file is the engineering plan only:
what ships in which order, who owns it, and what is decided.

Thirteen surfaces for a café with table service and cash at the counter. A tab belongs to a
**table**, not a guest. No in-app payment, no courier, no delivery anywhere in this suite.

## Decided (CTO, 2026-09-20)

| Question | Ruling |
|---|---|
| Till layout (§5C) | **1b, tabs first.** 1a is not built and not kept behind a flag. |
| Guest status ladder (§11.1) | **Allowed**, as a narrow exception to M-16: staff mark the stages inside one room, no courier, no dispatch, no map. Note: the five-stage ladder **already ships** in `in_store_order_page.dart`, so this ruling keeps what is live. Record it in the vault decision log and in `docs/PRODUCT_SCOPE.md`. |
| "Five to seven minutes" (§11.2) | **Cut.** No timing prose anywhere on a guest surface. Elapsed counts of events that happened stay allowed ("waiting 14 minutes", "ready 40 s ago"). |
| Reservations (§13.5) | **Reserved stays a state** staff can set, with a name and time held. No booking flow, nothing guest-facing, in v1. |
| Zone revenue (§13.2) | Owner-only, **off by default** on a shared counter tablet (`showZoneRevenue`). |
| Split tab (§13.3) | **One cash event with two lines**, not two cash events. |
| Out of order (§13.4) | **Requires a reason string**, and switches the table's QR off with it. |

## Still open

1. **Guest surface theming (§3).** The spec says the three guest surfaces inherit the
   merchant's storefront theme (Warm / Espresso / Matcha / Slate). **No such mechanism
   exists**: `stores` has no theme column and the app has no merchant-chosen palette.
   Proposal: v1 ships the guest surfaces on the one warm café palette, and merchant themes
   become their own piece of work. Needs a CTO answer before Phase 3.
2. **Item off-state (§6, criterion 4).** `is_available` exists on `products` and
   `in_store_products` and **nothing reads it**; the live gates are `is_active` and
   `quantity != 0`. Either `isAvailable` becomes the real flag (the spec's wording) or
   `is_active` is kept as the flag and the spec's name changes. Backend's Phase 0 migration
   D decides it; the lead confirms with the CTO before it is applied.

## What the code has today (survey, 2026-09-20)

The blocking finding: **there is no round entity.** One `orders` row is the whole tab, and
`pos_submit_order` merges a second round into the first, so round boundaries are destroyed
on write. Everything in the spec hangs off rounds, and one live bug follows from the same
hole: the late clock measures `now − orders.created_at`, so **a second round can never turn
a table red** today.

Also missing: `source: 'till'|'qr'` is validated then discarded; option definitions with a
price-on-top have nowhere to live; `stores.lateMinutes` and `showZoneRevenue`,
`tables.zone` and `outOfOrderReason` do not exist; item groups bind by free-text category;
"one open tab per table" is not an invariant in live behaviour.

Worth keeping as they are: the QR token path (token from the scanned link, never from the
row), `pos_submit_order`'s envelope and error vocabulary, `pos_set_order_status` (applied
2026-09-20) as the backbone for "Mark served", the rule that **the client never prices a
line**, and the wall's fixed dark signage with its "All caught up" empty state.

## Phases

Order follows the spec's §14, adjusted for the round hole.

| Phase | Ships | Owner | Needs first |
|---|---|---|---|
| **0 · Foundations** | Rounds and round lines, `pos_submit_order` v2 (stamps a round, records source, old clients still work), café settings and table fields, item availability and options; the café warm palette as a theme extension; a monospace face for the slip | backend, lead, platform | — |
| **1 · Serve** | Floor plan (tablet), table detail panel, till 1b, bar slip | pos | Phase 0 rounds + palette |
| **2 · The room** | Wall display rebuilt to two columns, menu manager and item panel | pos, merchant | Phase 1 round model |
| **3 · Guest QR** | QR menu, confirm the table, status (header + ladder as ruled) | pos | Guest theming answer |
| **4 · Owner** | Owner phone floor, Trade (closed tabs only, last-Tuesday shape, order-to-table median) | pos | `showZoneRevenue` |
| **5 · Arabic** | RTL pass across all of it, from the same components mirrored | pos, lead | Alexandria (already bundled) |

Each phase ends with `/release-gate`: gate, one analyze, review, strings, unmigrated-database
proof, migration order, build, then ask the CTO before deploying.

## Rules this suite adds to the house rules

- **Times are counts of what happened, never predictions.** "Sent 13:41", "waiting 14
  minutes", "ready 40 s ago". No countdown, no ETA, on any surface.
- **Prices freeze on the round at send.** Reprinting a slip or reading an old tab must never
  pick up a menu price that changed since.
- **A ticket leaves the wall only on a human tap.** Nothing self-clears on a timer.
- **No rank, score, tier chip, movement arrow or opening-hours judgement** on any café
  surface.
- **One colour vocabulary for table state** across tablet, phone, till, wall and Arabic.
- **The late rule is per café** (`lateMinutes`, 3–25, default 10) and must recompute on a
  ticking clock, not only when data changes.
- **Staff surfaces use the warm café palette**, never the shopper app's dark blue.

## Verbatim copy (§8)

These ship word for word, in both languages: "BAR SLIP — NOT A RECEIPT" directly under the
shop name; "pay at the counter"; "Wrong table? Scan the card in front of you again."; "Put
them all back"; "Off since 11:04 · beans ran out"; "Rename one to free a slot" (never "new
group"); "All caught up"; and late always as a count, "Waiting 14 minutes".

## Accessibility floor (§9, §10)

Five controls are drawn below 44 px and need an expanded hit area without changing the
visual box: the guest Add button, the round stepper, the availability On/Off segments, the
QR row actions, and the late banner's two actions. `c-amber #E28B3A` is a dark-ground colour
only; on a card use `c-accent-deep #8E4315`. The wall is the only surface with a viewing
distance: nothing below 15 px, table numbers 46 px and up, and no information carried by
colour alone. Every fixed height in the design becomes a **minimum** in code.
