# Redesign agent brief

Read this before touching any screen. It exists so 26 screens do not each
re-decide the same things.

Source of truth: `docs/design/SCREEN_SPECS.txt` (extracted text, one section
per screen) and `docs/design/screen-specs.pdf` (the rendered designs).

---

## 1. Use the tokens. Never hardcode a value.

`lib/Widgets/design_tokens.dart` (`AgoraTokens`) carries every measurement from
spec pages 2–3: canvas, radius scale, spacing rhythm, type scale, icon and
avatar sizes, control heights.

If the spec gives your screen a value that is not in `AgoraTokens` and is not
screen-specific, **add it to the tokens file** rather than inlining it — and say
so in your report so the other agents pick it up.

## 2. Colour and contrast

- Navy `#0D2136` (`AgoraTokens.navy`), accent `#4FB8F0` (`AgoraTokens.accent`).
- **Content on a filled accent surface is navy, not white.** White on `#4FB8F0`
  measures 2.22:1; navy on accent measures 7.33:1. PRODUCT.md commits to 4.5:1
  for body text. Use `AgoraTokens.onAccent`.
- The old accent `#0185cc` is being retired. Do not introduce new uses.
- Both themes must work. Check your screen in light *and* dark.

## 3. The shell is owned by the parent

`lib/Widgets/navigation_bar.dart` is done: four tabs, **Ranked · Feed · Near me
· You**. Do not edit it. If your screen needs a shell change, message the parent
rather than editing it yourself — concurrent edits to the shell will conflict.

Search is no longer a tab. It stays reachable at `/SearchScreen`.

## 4. Missing backend: build it

Where the design shows something the backend cannot currently support, **build
the backing feature** — do not fake it, and do not silently drop it.

Known gaps at time of writing:

| Design element | Reality | What is needed |
|---|---|---|
| Feed "Following" tab | `toggleStore` in `lib/Data/firestore_service.dart` is a no-op stub; no UI; `getFeedPosts` is a global unfiltered feed | A real follow feature: table + RLS, repository, provider, and feed filtering |
| Product "distance" tile | Products carry `latitude`/`longitude`; no distance is computed for display | Distance derived from the user's location signal, with an honest empty state when there is none |
| Rank on map pin | `google_maps_flutter ^2.10.0` **is** a dependency | Feasible; wire real rank data to the pin |

If you find another gap, report it to the parent before inventing data.

**Render nothing you cannot source.** A control that looks live and does
nothing is worse than an honest empty state. This codebase already had a
decorative like button, a wishlist icon with no `onTap`, a discarded review
title and an unreachable "Verified" badge — do not add to that list.

## 5. Right-to-left is per-screen, not a separate screen

Every screen ships working in Arabic. Screen 1f is the Arabic rendering of 1a;
treat it as an acceptance criterion for 1a, not a separate task.

- Use `EdgeInsetsDirectional` / `PositionedDirectional` / `AlignmentDirectional`.
- Icons that carry direction mirror; vertical arrows (up/down rank movement) do
  not.
- Arabic type sits 2px smaller with 1.4–1.5 leading — `AgoraTokens.arabic()`.
- Prices and rank numerals stay Western digits in Roboto 900, per the spec and
  the existing `DiscoveryProductCard` treatment.

## 6. Localisation: populate both languages

`lib/l10n/app_localizations.dart` is hand-written — there are no `.arb` files
and no codegen. A new string needs **three** edits:

1. an entry in the `'en'` map,
2. an entry in the `'ar'` map,
3. a getter.

Miss the second and `_translate` silently returns `''`. Several existing keys
have this bug (`somethingWentWrong` was English-missing, `preview` was
Arabic-missing, `back` was English-missing). Do not add another.

## 7. Verification

**Required before you report done:**

- `flutter analyze lib/` — zero errors, zero warnings, and **no increase** over
  the baseline of 69 info-level issues.
- State in your report which viewport widths you reasoned about. The mobile
  frame is 424×764 and this spec is dense fixed-height boxes (`post media 392`,
  `hero frontage 172`, stat tiles). **RenderFlex overflow is the most likely
  defect here and `flutter analyze` cannot see it.**

**Do not run `flutter build web`.** It takes ~18 minutes on this project. The
parent runs it once per merged batch.

There is no widget-test harness available: `flutter test` cannot load any test
in this checkout because the repository path contains an apostrophe
("Fanterlin's Projects") and Flutter's generated test listener does not escape
it. Pure-Dart logic can still be verified by running it standalone.

## 8. Working agreement

- One screen per workspace. Stay in your screen's files.
- Message the parent (`hivecontrol workspace message-parent`) at these points:
  start, any spec/reality gap, any token addition, and when done.
- When done, report: files changed, tokens added, gaps found, widths reasoned
  about, and the `flutter analyze` count.
- The parent merges. Do not merge into `building` yourself.
