# Reviews & Ratings UI — Master Prompt (UI only)

Design and implement a world-class Reviews & Ratings UI for myagoraz (mobile-first Flutter) inspired by the best patterns from Reddit, Yelp, and Google Reviews. This is strictly UI/UX work — no backend logic, no repository or service changes, and no architecture refactors. Consume existing Riverpod providers with `ref.watch` and keep state handling in providers. Use stateless widgets where possible and separate UI from state.

## Objective

Build a polished, production-ready reviews & ratings UI focused on clarity, trust, community, and mobile usability. Integrate seamlessly with the existing Flutter + Riverpod app by consuming providers (do not modify providers or backend services).

## Non-Negotiable Rules

- UI only. No backend, DB, or repository work.
- Do not refactor Riverpod providers or services.
- Consume providers via `ref.watch` and use `AsyncValue.when`.
- Prefer stateless widgets; keep side-effects in the existing providers.

## Core Screens & Components

1. Store Reviews Overview

- Store name + category, large average rating, star visualization, total review count.
- Rating distribution bars (5★ → 1★) with animated fills; tapping a bar filters reviews.
- AI summary cards: “What people love” and “Common complaints”. Sticky summary header.

2. Sorting & Filters

- Sorting tabs: Best (default), Most Helpful, Newest, Lowest Rating, Most Discussed.
- Filters: Verified only, With owner reply, Rating (1–5), Keyword search. Advanced filters appear in a bottom sheet.

3. Review Card

- Header: avatar, username, reviewer badge, Verified Purchase badge, relative timestamp.
- Rating & sentiment: star rating + sentiment chip (Positive green, Neutral gray, Negative red).
- Body: expandable text, AI-highlighted key phrases.
- Footer: reply count, helpful counts, share.

4. Reddit-Style Actions

- Actions: 👍 Helpful (count), 👎 Not helpful, 💬 Reply, Share.
- UI-only: optimistic UI animations, brief undo affordance, disabled after vote.

5. Threaded Comments

- Nested comments with subtle connectors, collapse/expand, owner replies pinned and highlighted.

6. Store Owner Reply UI

- Distinct background, “Response from Store Owner” label, store logo avatar; editable UI state for owners (UI only).

7. Write-A-Review Flow

- Step 1: star selection with animation + emoji per star.
- Step 2: guided prompts, character counter, auto-save draft UI affordance.
- Step 3: preview and submit confirmation modal.

8. User Profile — Review History

- User header: avatar, badges, review count.
- Reuse `ReviewCard` for listing; filters: Most liked, Recent, Lowest rated.

9. Empty & Edge States

- No reviews: friendly CTA to encourage first review.
- No results after filters: clear message + reset CTA.
- Loading skeletons and error retry UI.

## Visual Design System

- Typography: clear hierarchy, large rating numbers, readable body text.
- Color: neutral base, trust colors (green = positive, amber = neutral, red = negative).
- Motion: subtle transitions, vote micro-animations, expand/collapse motion.
- Accessibility: contrast, font scaling, screen reader labels, reachability.

## Mobile UX

- Thumb-reachable actions and sticky bottom CTA `Write a Review`.
- Bottom sheets for filters and review compose.
- Keyboard-safe compose UI.

## Riverpod Consumption Rules (UI only)

Example:

```dart
final reviews = ref.watch(storeReviewsProvider(storeId));
```

- Use `AsyncValue.when` for loading/error/data.
- Show skeleton loaders while loading and error UI on failure.
- Keep provider consumption inside widgets (do not change providers).

## Deliverables (UI only)

- `ReviewCard` widget (reusable, configurable)
- `StoreReviewsOverview` widget (summary + distribution)
- `ReviewsList` with sorting and filter controls
- `WriteReviewSheet` (3-step preview flow)
- `ThreadedComments` and `OwnerReply` components
- Loading skeletons, empty/error states, and a small style guide (typography, color tokens, motion durations)

## Final Notes for the UI Engineer

- Build components that plug into the existing Flutter + Riverpod app without touching backend code.
- Favor stateless, testable widgets and small composable units.
- Include accessibility notes, expected provider inputs (e.g., `AsyncValue<List<Review>>`), and brief usage examples.
- Provide annotated screenshots or storybook examples for each major component.

-- End of UI Master Prompt
