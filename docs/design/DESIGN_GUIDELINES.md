# MyAgoraz design guidelines

**For:** every designer, and anyone briefing a screen. **Status:** binding from
2026-09-15. Written by the team lead from what the product already ships.

**Where the truth lives, in order of precedence:**

1. `lib/Widgets/design_tokens.dart` (`AgoraTokens`): every measurement and colour
   in the app. If this document and the tokens disagree, the tokens win and this
   document is wrong; tell the lead.
2. This document: the rules for using them, and the language.
3. `docs/design/SCREEN_SPECS.txt` / `screen-specs.pdf`: the per-screen designs
   (29 pages, 8 September 2026).
4. `PRODUCT.md` and `MARKETING_BRIEF.md` §7–8: who it is for, and what may be claimed.

> ⚠️ `PRODUCT.md` and `MARKETING_BRIEF.md` still name the old accent `#0185cc`.
> It is **retired**. The accent is `#4FB8F0`, with `#0166A0` for accent text on
> light surfaces (§3).

---

## 1. Principles

1. **The ranking is the product.** MyAgoraz is a live ranking of local stores.
   Rank, score and movement carry visual weight; they never hide inside a card.
2. **Show, don't ask.** A shopper usually arrives with no target. Put good stores
   in front of them before asking them to search or filter.
3. **Render nothing you cannot source.** Every value on a screen comes from real
   data. If the data does not exist, design the honest substitute (a monogram
   instead of a fake logo, the store's own written hours instead of an invented
   "open until") and report the gap. A control that looks live and does nothing
   is worse than an empty state.
4. **Sparse data is the normal case.** Few stores, missing scores, loading streams:
   design these as deliberate states, not edge cases.
5. **Two real compositions.** Phone and desktop each get a layout that suits them.
   Desktop is never a centred phone column.
6. **Bilingual and bidirectional by default.** Every screen is designed in English
   and Arabic, left-to-right and right-to-left, at the same time.
7. **Say it once.** A store, a figure or an action appears in one place per
   screen, not as a podium, a shelf and a grid of the same three items.

---

## 2. Layout

### Canvases and breakpoint

| | Phone | Desktop |
|---|---|---|
| Design frame | 424 × 764 | 1440 × 900 |
| Must also work at | **320 wide** | 900 wide (the breakpoint) |
| Page inset | 18 | 32 |
| Grid | 2 columns, gap 12–13 | 4 columns, gap 18 |
| Navigation | Bottom bar, 64 h, four tabs: Ranked · Feed · Near me · You | Top bar, 64 h, nav 13.5/700, 3px underline |

- **The composition changes at 900 px of width, never by device.** A phone
  browser is still "phone"; a narrow desktop window below 900 is "phone".
- **Phone content is clamped to 424**, even on a wider screen below 900.
- Both shells keep tabs alive. Design tabs to be returned to, not reloaded.

### Desktop measures

| Role | Width |
|---|---|
| Spine (max content width) | 1200–1376 |
| Split layout | flex column + fixed side column 326–436, gap 26–28 |
| Named side columns | 352 store card · 376 decision column · 396 overview · 400 order summary · 412 buy column |
| Rails | 210 feed rail · 236 business nav · 256 account rail · 264 filter rail · 340 conversation list · 452 list beside a map |
| Form fields | cap at **700** |
| Running prose (reviews, captions, messages) | cap at **720** |
| Two fields side by side | only when the column is at least **336**; below that, stack them |

A new column width is a new token with a role name, not a bare number (§12).

---

## 3. Colour

### Brand and roles

| Role | Value | Use |
|---|---|---|
| Navy | `#0D2136` | Brand dark; **all content on a filled accent, gold, silver or state fill** |
| Accent | `#4FB8F0` | Filled primary actions, selection, focus ring, accent text **on dark** |
| Accent on light | `#0166A0` | Accent **text and icons** on light surfaces (`#4FB8F0` is ~2:1 on white) |
| Accent soft | `#8FCBEE` | Secondary map pins; the base of dark-theme rules |
| Page / surface (dark) | `#0A0E12` / `#121820` | Dark page and raised cards |
| Control surface (dark) | `#141C24` | Fields, chips, icon buttons sitting on the page |
| Placeholder fill (dark) | `#1B242D` | An image box before its photo loads |
| Ink on dark | `#E9EFF4` · `#92A2B0` · `#6E7E8C` | Primary · muted · faint (**faint is decoration only, never text**) |
| Metadata ink (dark) | `#8FA0AE` | Counts, units (EGP, km), area lines, hours |
| Qualifier ink (dark) | `#7E8B98` | Right-hand qualifiers only; never below 10.5 px, never for anything needed to act |
| Movement up / down | `#56D364` / `#FF7B72` | A rank that climbed / fell. **Nothing else.** |
| Tier gold / silver | `#E8B23A` / `#A8B4BE` | Rank 1 / the rest of the podium |
| State ready / busy / blocked | same hues as movement and gold | Free · in use · unusable (tables, open/closed). Fills, never text |
| Danger on dark | `#FF7B72` | A field the owner must fix, on the fixed-dark onboarding canvas |
| Sale | `#C0392B` | The discount badge on a photo, nothing else |
| Onboarding canvas / panel | `#020817` / `#04101F` | First-run screens, **dark in both themes** |

Light-theme values for the control, raised, placeholder and ink roles follow the
Material colour scheme until Design's light pass supplies its own. The dark
values above are the spec's.

### Rules

- **Content on a filled accent is navy, never white.** White on `#4FB8F0` is
  2.22:1; navy is 7.33:1. The same applies to gold, silver and state fills.
- **Measure contrast, never guess it.** Body text ≥ 4.5:1 and large text ≥ 3:1,
  **in both light and dark**. State the measured ratio in the handoff for any new
  pairing.
- **A colour's role is its meaning.** Green-up means a rank climbed; do not reuse
  it for "success" or "open". Use the state roles, which share the hue but are
  named separately so they can diverge.
- **Category colours are an identity mark, not a surface.** A category appears
  as its 13 px mark. No category colour at size: a tile band filled with a pastel
  per category read as a colour chart, not as MyAgoraz. The exception is a store
  with no photo, whose frontage is its category colour plus mark.
- **A QR plate is white in both themes,** captioned in navy. Cameras read it.
- **Both themes ship.** The app follows the system theme. Every screen is checked
  in light and dark, except onboarding, which is fixed dark.

---

## 4. Typography

**Families:** Roboto for Latin, Alexandria for Arabic, both with real weight
files (300–900). **Numerals** (ranks, scores, prices, counts) are Western digits
in Roboto **in both languages**.

| Role | Weight | Sizes (px) | Leading |
|---|---|---|---|
| Display | 900 | web 40 · 34 · 28 — phone 30 · 27 · 24 · 22 | 1.05–1.15 |
| Numerals | 900 | 96 · 86 · 52 · 44 · 34 · 30 · 26 · 24 · 22 · 19 · 17 | 0.9–1 |
| Title | 700 | 28 · 22 · 20 · 17 · 15 · 14 · 13.5 · 11.5 | 1.15–1.3 |
| Body | 400 | 14.5 · 13.5 · 13 · 12.5 | 1.55–1.6 |
| Label | 600 | 13 · 12.5 · 12 · 11.5 · 11 | — |
| Eyebrow | 700, caps, tracked .1–.16em | 11 · 10 · 9.5 | — |
| Footnote | 400 | 11.5 | 1.5 |

- **Same size, different role, different token.** 22/900 is a page title and
  22/900-at-height-1 is a stat numeral; they are not interchangeable.
- **Arabic:** the same role sits **2 px smaller, leading 1.45, letter-spacing 0**.
  Tracking breaks Arabic's joined letters, so eyebrows are never tracked or set
  in caps in Arabic (Arabic has no caps).
- **Sentence case everywhere** except Latin eyebrows. Not "SAVE UPDATES", but
  "Save changes".
- Labels ellipsize after the lines a layout allows; they never overflow. Design
  the ellipsized state.

---

## 5. Shape, space and elevation

| | Values |
|---|---|
| Radius scale | 5 · 8 · 9 · 11 · 13 · 14 · 16 · 18 · 20 · pill 999 (small badges 3 · 6 · 10 · 12 · 15 by role) |
| Spacing rhythm | 10 · 14 · 16 · 18 · 22 · 26 |
| Hairline | 1 px; dark `rgba(143,203,238,.10–.26)` by role; light from the scheme's outline |
| Focus ring | 1.5 px accent |
| Elevation | **None.** Separate with hairlines. (Light theme may use 0 2 8 / 0 4 16 where the spec asks.) |
| Bars (score, progress) | 4 · 5 · 6 · 10 · 11 tall, radius half the height |
| Bottom sheets | top radius 22 (peeking) or 24 (near full height); at most to 120 from the top |

- **Cards:** r16–18, padding 12–18, hairline, no shadow.
- **Hero cards:** r18–20, media plus a quiet band.

---

## 6. Components and patterns

### Targets and controls

| Control | Size |
|---|---|
| Minimum hit target | 38 (painted boxes may be smaller; the row supplies the target) |
| Primary button | 48–52 h · r13–14 · 14.5/700 · accent fill, navy label |
| Secondary button | 40–48 h · 1 px border · r11–13 |
| Text input | 44–46 h · r11–12 · textarea 104 h |
| Search field | phone 42 h r12 · desktop 38 h r11, 200–440 wide (collapses to an icon below 200) · over a map 46 h r14 |
| Filter chip | 29 h · r9 · 12/500–700 |
| Selectable chip | padding 7×12 · r999 · grows with text scale |
| Segmented control | 34 h buttons in a 3 px tray · r8 in r11 |
| Icon button | 34 r10 in headers · 36/38 circles over photos |
| List row | 11–14 vertical padding + 1 px rule |
| Status pill | 6×11 · r999 · 11.5/700 |
| Rank chip / tier chip | 2×6–7 r5 10/700 / 4–5×9–10 r999 10/700 caps (Latin) |

### Action pairs

Two actions in one row are **never equal columns**. The secondary is a fixed
width, and the primary takes the rest:

- product dock: 118 + flex, 50 h
- desktop buy column: 150 + flex, 52 h
- sheet footer: Back 104 + Next flex, 48 h

The primary is on the trailing side, which is the left in Arabic.

### Forms (from the store form, 2026-09-15)

- **Required fields first, optional ones grouped** under a collapsed "More
  details".
- **Long creation flows on a phone are short steps:**
  - a tappable step bar (done / current / to do)
  - Back and Next pinned in thumb reach
  - Next checks only its own step
- **Errors appear after the first submit, not while typing.** A refused submit
  scrolls to and focuses the first problem, and a one-page form says how many
  things are left beside its button.
- **Nothing typed is lost** when moving between steps, sections or tabs.
- Phone numbers, emails and codes are **left-to-right in both languages**.

### Navigation

- **Four phone tabs:** Ranked · Feed · Near me · You. For a store owner, You is
  Business. Search is reached from an icon, not a tab.
- **Back from a page opened as a tab** must not be a dead arrow. The caller
  decides whether a back arrow is shown.

---

## 7. States

Every screen is designed in all of these. A missing state is a missing screen.

| State | Rule |
|---|---|
| **Loading** | Skeletons in the shape of the content, never a blank page. A spinner only for an action in flight |
| **Empty** | Say what is missing and offer the next step. Deliberate, not broken |
| **Sparse** | Two stores, no score, no photo: still a finished composition |
| **Error** | Say what happened and what to do, with a retry. **Never show an error as "no results"** |
| **Partial** | A list that may be incomplete says so ("N+", "some stores may be missing") |
| **Busy** | The control that was pressed shows progress and cannot be pressed twice |
| **Not yet available** | A feature waiting on the server shows an honest note, not a working-looking control |
| **Signed out** | Public pages work signed out; actions that need an account ask to sign in at the moment they are needed |

---

## 8. Right-to-left and Arabic

- **Design both directions.** Screen 1f (Arabic) is the acceptance test of 1a,
  not a separate screen. Use start/end, never left/right, in specs.
- **Icons with direction mirror** (back, forward, chevrons). **Vertical arrows do
  not** (rank up/down).
- **Numbers stay Western digits** in Arabic: prices, ranks, scores, times,
  counts. A number or order reference inside Arabic text may need a
  left-to-right mark so it does not reorder. Say so in the handoff.
- **Arabic text runs longer and sits taller.** Design at a raised text scale
  (1.6×) in Arabic at 320 px. That is where layouts break.
- **Plurals:** Arabic needs **five forms** (one · two · few 3–10 · many 11–99 ·
  other). Hand off all five for any counted phrase. English needs one and other.
- **First-run screens carry the EN / ع language switch.**

---

## 9. Imagery

- **Store photography is the brand's surface.** Frontage on top, a quiet neutral
  band below. The live rank sits on a plate hung off the frontage edge.
- **Design for photos being absent.** No photo means category colour plus mark;
  no logo means a monogram. Never a grey box, never a stock image.
- New uploads are scaled to 1600 px on the longest edge. Older store photos are
  camera size, so design image boxes at fixed sizes (122 · 132 · 168 · 186
  product media; 172 phone frontage, 216–508 desktop; 216 / 228 store cover).
- Post media is full-bleed: 392 phone, 420 desktop.

---

## 10. Language

### Voice

**Plain, specific, honest, calm.** Write like a knowledgeable neighbour, not an
advert.

- **Lead with the mechanism, not the scale.** Say "ratings count at full strength
  after nine reviews", not "thousands of shoppers trust us".
- **Talk to the reader as "you".** Use "we" sparingly.
- **One idea per sentence, no filler.** No "Oops", no exclamation marks on errors,
  no "Please note that".
- **Specific beats clever.** A button names what happens: "Place order", "Save
  changes", "Cancel order".

### Patterns

| Situation | Pattern | Example |
|---|---|---|
| Button | Verb + object, sentence case | Add to cart · Save changes · Open a store |
| Confirm dialog | Title asks the question; body states the consequence; buttons name both outcomes | "Cancel this order?" / "This cannot be undone…" / Cancel order · Keep order |
| Error | What happened + what to do | "Could not cancel the order. Check your connection and try again." |
| Too late / not allowed | Why + the alternative | "This order can no longer be cancelled. Chat with the store instead." |
| Empty | What is missing + next step | "No shop that lists its opening hours is open right now." |
| Success | Short past tense | Order cancelled · Caption saved |
| Partial save | What worked + what did not + what to do | "Store saved, but its weekly hours weren't. Try saving again." |
| Optional field | Mark it "Optional". Don't star required ones | |

### Arabic copy

- **Modern Standard Arabic that reads naturally to Egyptians.** Translate the
  meaning, not the words.
- **Match the app's existing forms:**
  - imperatives in the singular (حاول مرة أخرى, افتح متجراً)
  - المتسوق for shopper
  - متجر for store
- **Brand names stay in Latin letters inside Arabic:** Google, not جوجل.
- **Every string ships in both languages at once.** A missing Arabic string
  renders as a blank.

### What we may and may not say

These are product rules, not marketing preferences. Copy that breaks them is a
defect.

- ❌ **No live tracking language** ("track your order", "on its way to you live")
  until a courier app exists. Order *status* is fine.
- ❌ **No traction or scale:** no user, store, order or review counts as claims;
  no "hundreds of brands", no coverage claims, no testimonials, press, awards or
  benchmarks.
- ❌ **No pricing or commission promises** ("free for merchants", "0% commission").
- ❌ **Review wording does not affect the score today** (its weight is 0). Don't
  say it does, and never call it "AI".
- ❌ **"Monthly movers" is hidden** until there is history. Don't reference it.
- ⚠️ **"Live" ranking** is true: scores update within seconds of a review. In-app
  movement is session movement, not a weekly chart.
- ⚠️ **Following** stays out of sign-in and marketing copy until its signed-in
  test passes.
- ✅ **Fair claims:**
  - ranked by customers, not ad spend
  - one review doesn't make a reputation
  - see exactly why a store ranks where it does
  - rewards active stores

### Glossary (as shipped)

Use these words. Don't coin synonyms. Rows marked ⚠️ are known problems waiting
on a decision (§11).

| English | Arabic | Notes |
|---|---|---|
| Ranked (tab), and generic "sort" | الترتيب | The board and the ordering |
| Rank (a store's position, "#3") | المرتبة | Decided 2026-09-17 |
| Score (0–5) | النتيجة | Decided 2026-09-17; never التقييم |
| Rating (stars) | التقييم | |
| Reviews (written) | المراجعات / المراجعة | Decided 2026-09-17 |
| Feed | المنشورات | Decided 2026-09-17 (not الموجز) |
| For you / Following / Top ranked | لك / أتابعها / الأعلى ترتيبًا | |
| Near me | بالقرب مني | |
| Open now | مفتوح الآن | |
| You / Business | حسابي / أعمالي | |
| Stores / Products / Categories | المتاجر / المنتجات / الفئات | |
| Cart / Checkout | السلة / الدفع | |
| Place order / Add to cart | تأكيد الطلب / أضف إلى السلة | |
| Delivery / Pickup | توصيل / استلام | |
| Orders / My orders | الطلبات / طلباتي | |
| Follow | متابعة | |
| Open a store / Edit store | افتح متجراً / تعديل المتجر | |
| Save changes / Cancel / Delete | حفظ التغييرات / إلغاء / حذف | |
| Try again | حاول مرة أخرى | Also used for "Retry" |
| Next / Back / Done | التالي / رجوع / تم | |
| More details / Weekly hours | تفاصيل أخرى / مواعيد الأسبوع | |
| Sign in / Sign out | تسجيل الدخول / تسجيل الخروج | |
| Notifications / Messages / Settings | الإشعارات / الرسائل / الإعدادات | |

---

## 11. Open decisions (do not design around them silently)

1. **Public brand name.** MyAgoraz, myagoraz, Agora and "Agora Market" all
   appear today. Until the founder decides, use **MyAgoraz** in new designs and
   flag every occurrence.
2. ~~Glossary fixes~~ **Decided 2026-09-17:** المرتبة for a position, النتيجة
   for the score, المراجعات for reviews, المنشورات for the Feed.
3. **Light-theme values** for the control, raised, placeholder and ink roles
   (only dark is specified).
4. **Motion.** No motion system is defined. Keep motion functional (a state
   change, a rank moving), short, and off when the device asks for reduced
   motion. Propose a motion spec rather than improvising per screen.
5. **The 13 sign-in copy corrections** proposed by accounts (STATUS §1.7).

---

## 12. Handoff checklist

A design is ready for engineering when it has:

- [ ] **Tokens only.** Every size, colour, radius and type style is from
      `AgoraTokens`. A genuinely new value is proposed as a named token with its
      role and why no existing one fits.
- [ ] **Both compositions:** phone (checked at 320 and 424) and desktop (checked
      at 900 and 1440).
- [ ] **Both themes:** light and dark (onboarding: dark only).
- [ ] **Both languages:** English and Arabic mirrored, at 1.6× text scale.
- [ ] **Every state from §7.**
- [ ] **Measured contrast** for any pairing not already in §3.
- [ ] **Data sources:** each value on screen names where it comes from, and
      anything the data can't support is listed as a gap, not drawn.
- [ ] **A strings table:** key · English · Arabic (all plural forms) · where it
      appears. Copy follows §10.
- [ ] **Claims checked** against §10 "What we may and may not say".
