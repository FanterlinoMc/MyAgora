# Motion video — colours, type, assets and components

Written 2026-10-06 by the team lead, pulled from the code rather than from a
mood board: every hex below is a constant in `lib/Widgets/design_tokens.dart` or
`lib/Widgets/cafe_palette.dart`, so what the video shows and what the app draws
cannot drift.

**Read §6 before you plan shots.** There is one real constraint on footage, and
it decides how the whole video gets made.

---

## 1. Two themes, never mixed

The app has two palettes and they mean different things. Mixing them in one shot
is the fastest way to make the video look wrong to anyone who uses the product.

### The shopper app — dark navy

| Role | Hex | Use it for |
|---|---|---|
| Navy (brand, backgrounds) | `#0D2136` | The app's own colour. Cards, bars, the frame around everything. |
| Page, dark | `#0A0E12` | The deepest background, behind the navy. |
| Surface, dark | `#121820` | A card sitting on the page. |
| Onboarding canvas | `#020817` | Near-black, for the first-run screens. |
| **Accent (cyan)** | `#4FB8F0` | The one bright colour. Highlights, the live rank, calls to action. |
| On accent | `#0D2136` | Text **on** the accent — navy, never white. White on `#4FB8F0` is 2.2:1 and fails. |
| Accent deep | `#0166A0` | The accent on light backgrounds. |
| Accent soft | `#8FCBEE` | Secondary strokes, inactive states. |
| Hairline | `#8FCBEE` at 14% | Every divider. **The system is hairlines, not shadows.** |
| Ink | `#E9EFF4` | Primary text on dark. |
| Ink muted | `#92A2B0` | Secondary text. |
| Ink faint | `#6E7E8C` | Captions, timestamps. |
| Rank up | `#56D364` | A store moving up. |
| Rank down | `#FF7B72` | A store moving down. Also danger. |
| Gold / silver tier | `#E8B23A` / `#A8B4BE` | Tier chips. |
| Sale | `#C0392B` | A price cut. |

### The café suite — warm, for staff and café guests

Never the shopper navy. This palette is the whole point of the café surfaces.

| Role | Hex | Use it for |
|---|---|---|
| Page | `#F6E8D2` | Warm paper, the floor plan's ground. |
| Card | `#FFF8EC` | A table tile, a panel. |
| Dark / ink | `#33210F` | Headers, and the darkest warm tone. |
| Ink secondary | `#4A3520` | Body text. |
| Ink muted | `#7A6247` | Captions. |
| **Accent** | `#B4571E` | Burnt orange — the café's own call to action. |
| Accent deep | `#8E4315` | Pressed, and prices. |
| Amber | `#E28B3A` | Attention without alarm. |
| Available | `#5F7548` | A free table. Olive, not a traffic-light green. |
| Reserved | `#2F6F7E` | A reserved table. |
| Alarm | `#A8291B` | A late table, a refusal. |
| Fill | `#EBD6B6` | A sunken area inside a card. |
| Night mode page | `#1A1108` | The same palette after dark. |

**How to use the two:** open on navy (the marketplace), switch to warm when the
video reaches the café, and let the switch itself be a beat. Don't cross-fade
them; cut.

## 2. Type

- **Latin: Roboto**, weights 300 / 400 / 500 (and 700 where you need a title).
  `fonts/Roboto-*.ttf` in this repo.
- **Arabic: Alexandria**, weights 300 / 400. `fonts/Alexandria-*.ttf`.
- **Arabic is set 2px smaller than its Latin equivalent, with no added letter
  spacing.** Positive tracking breaks the cursive joins. This is a rule in the
  app (`AgoraTokens.arabic()`), and it must hold in the video: Arabic type that
  is tracked out reads as an outsider's Arabic.
- **Numbers are always Western digits** — 1 2 3, never ١ ٢ ٣ — including in
  Arabic shots: prices, ranks, table numbers, times. The app does this
  deliberately and consistently.
- **Money keeps a left-to-right pin** even in Arabic, so "250 EGP" never flips
  into nonsense.

## 3. Shapes and motion

- **Corner radii in use:** 10, 11, 12, 13, 14, 15, 16, 18. Use 14–18 for cards,
  10–12 for chips. Nothing in this product is a sharp rectangle, and nothing is
  a pill unless it is a chip.
- **Hairlines, not drop shadows.** One pixel at low opacity. If the video adds
  shadows and glows, it stops looking like the app.
- **Right-to-left mirrors the layout, not the icons' meaning.** In an Arabic
  shot, arrows point the other way and everything starts from the right — but a
  clock, a logo and a photo never flip.

## 4. Assets that exist in the repo

| File | Size | What it is |
|---|---|---|
| `assets/agora.png` | 512×512 | The app mark. |
| `web/icons/Icon-512.png` | 512×512 | The same mark, launcher version. |
| `web/icons/Icon-maskable-512.png` | 512×512 | Mark with safe padding. |
| `web/og-image.png` | 1200×630 | The share card. Closest thing to a title plate. |
| `web/favicon.svg` | vector | The only vector mark. Use this when you need to scale the logo cleanly. |
| `assets/heart_animation.json` | — | A Lottie heart, used for the favourite action. |

**What does not exist, and you will want it:** a wordmark (the word "Agora" as
artwork rather than live text), a vector logo at video scale, a feature graphic
(1024×500, Play needs one too), and any kind of brand pattern or texture. If the
video needs those, they have to be made — and whatever is made should come back
into the repo so the app and the video stay the same product.

## 5. Components worth rebuilding in motion

These are the screens that carry the product's idea. Each is worth a beat; none
of them is worth a slow pan.

1. **The ranked board row.** Position, store name, score, the movement arrow.
   This is the product's signature surface — the app opens on it.
2. **The score breakdown.** Rating × confidence, helpful votes, freshness. It
   shows the ranking is arithmetic, not opinion. **See §7 for what you may claim
   about it.**
3. **A store card and a product card**, with a real photo and a real price.
4. **The café floor plan.** Warm tiles, a table turning from olive (free) to
   occupied, the total on the tile.
5. **The till.** Items on the left, the round building on the right, "Send to the
   bar".
6. **The QR table card**, and a guest's phone opening the menu from it. This is
   the most filmable thing in the whole product: a real phone, a real table.
7. **The order status line** — placed, confirmed, being prepared, ready — moving
   one step. Each step is a real notification.
8. **A notification arriving**, in Arabic and in English.

## 6. ⚠️ There is no footage of this app, and that shapes everything

**No screen of this product has ever been drawn on a device**, so there are no
screenshots and no screen recordings to cut. Three ways forward, in the order I'd
pick them:

1. **Record the real thing first.** Run `docs/DEVICE_TEST_SCRIPT.md` on a phone
   and a tablet and screen-record while you do. It is the test the app needs
   anyway, and it yields honest footage of every surface in §5. **This is the
   one I recommend** — a real tap, a real table, a real notification landing.
2. **Rebuild the screens in the motion tool** from the colours and type above.
   Fast, fully controllable, and legitimate as long as every number and label is
   something the app actually shows. The risk is a video promising a screen that
   does not exist.
3. **Shoot the café**, not the app: the printed QR card on a table, a phone in a
   hand, a cup arriving. The least software-looking option and often the most
   persuasive for a café owner.

## 7. What the video may and may not say

`MARKETING_BRIEF.md` is the binding list; these are the three that trip people
up most.

- **The ranking is live and it is arithmetic.** You may show the formula and say
  the board moves within seconds of a review. You may **not** say that *how a
  review is worded* counts — that term exists in the code and is weighted **zero**
  because the Arabic lexicon is not good enough yet.
- **Order status may be shown. Live tracking may not.** There is no courier app,
  so no map with a moving dot, no "your order is 5 minutes away".
- **No "best price", no "trusted stores", no "exclusive offers".** Those claims
  were removed from the app's own share copy; they cannot come back in a video.

For the words themselves, two skills in this repo already hold the house voice:
`agora-copy` for ad and caption lines, `agora-video-script` for a timed beat
table in Egyptian Arabic. Use them rather than writing fresh copy — they check
against the claim ledger as they go.

---

**If you want me to build it:** the `motion-reel` skill renders a video from
code, which means every frame uses the real hex values above rather than an
approximation. Say the word and I'll draft the beat table first, for you to
approve before anything is rendered.
