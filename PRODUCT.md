# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

Recorded as `web` because this session's surface is the Flutter web build. The
codebase is a single Flutter app that also ships Android and iOS from the same
widget tree with one Material-derived design language, so it is not `adaptive`
in the "different design language per OS" sense. The user confirmed mobile and
desktop are equally weighted targets for this surface.

## Stack

Existing codebase: Flutter (Dart 3.12, Flutter 3.44) with Riverpod for state,
go_router for routing, Supabase for data/auth and Firebase for messaging and
storage. Not a greenfield choice.

## Users

Shoppers in Egypt looking for local brands and stores — browsing on a phone
most of the time, on desktop web some of the time. On the Explore surface the
primary user arrives **without a specific target**: they want to be shown good
local stores they don't already know, and decide which one to open first.
(Confirmed by the user, 2026-09-06.)

Store owners are a second audience elsewhere in the app (dashboard, products,
orders); they are not the audience for Explore.

## Product Purpose

Make it easy for people to connect with their favourite local brands — discover
nearby stores, compare them, and order with less friction. Success on Explore is
the visitor opening a store they had not heard of.

## Positioning

A **live ranking of local stores**. The user confirmed this is the signature
feature and the thing a neighbouring product could not truthfully copy: rankings
update in real time from actual activity, with rank movement tracked per store.
Explore should be built around it rather than treating it as a side module.

## Operating Context

- Bilingual English / Arabic, including full RTL layout. Arabic uses the
  `Alexandria` face, English uses `Roboto`.
- Light and dark themes, driven by `ThemeMode.system`.
- Data arrives as Riverpod streams and is frequently empty, loading, or partial:
  in the current test data only three stores exist, and some have no score.
  Skeletons and empty states are part of the normal experience, not edge cases.

## Capabilities and Constraints

- Explore currently composes: a title bar with search + filter actions, a
  horizontally scrolling category strip, a category summary header, an active
  filter row, a Top-10 ranking section (podium + compact list), and a store grid
  split into "Recommended" and "Browse stores".
- Sort options: popularity, rating, newest, nearest. Service filter: all,
  delivery, in-store. Location-aware sorting only when a location signal exists.
- Ranking carries a rank number, a movement indicator, a score, and a tier
  label (Gold / Silver).
- Store records carry name, category, city, image, rating, review count, and
  optional distance.
- Categories are themed: each has its own primary colour and icon
  (`category_theme.dart`).

## Brand Commitments

- Name: MyAgoraz. Product surfaces read "Agora" in the tab bar.
- Existing palette in `lib/Widgets/text_styles.dart`: accent blue `#0185cc`,
  navy `#0D2136`, app bar `#082032`. The accent blue is the established brand
  colour and is used across sign-in, CTAs and selection states.
- Per-category colours are an existing identity element.

## Evidence on Hand

- Real Supabase data for three stores (Style Syndicate, La cafe, اورجينال) with
  real ratings, review counts and scores. No other store data exists.
- No testimonials, press, benchmarks, pricing or customer counts exist. Future
  work must not fabricate them.

## Product Principles

1. **Show, don't ask.** The visitor has no target; the page's job is to put good
   stores in front of them, not to make them specify what they want.
2. **The ranking is the product.** Live rank and movement are the differentiator
   and should carry visual weight, not hide inside a card.
3. **Sparse data is the normal case.** Three stores, missing scores and loading
   streams must look deliberate, never broken.
4. **Two real compositions.** Phone and desktop each get a layout that suits
   them; desktop is not a centred phone column.
5. **Bilingual and bidirectional by default.** Every layout decision must survive
   RTL and a taller Arabic face.

## Accessibility & Inclusion

- Light and dark must both meet contrast: body text ≥4.5:1, large text ≥3:1.
- RTL is a first-class layout direction, not a mirror-image afterthought.
