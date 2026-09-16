# MyAgoraz — what we are building

**For:** everyone outside engineering — design, marketing, operations, support,
partners. **Written:** 2026-09-16, from the shipped code and the live database,
not from plans. **Kept by:** the engineering team lead.

Two companion documents:

- `docs/design/DESIGN_GUIDELINES.md` — how it must look, behave and be worded.
- `docs/engineering/STATUS.md` — what is waiting, decided or broken this week.

If this document and the app disagree, the app is right and this is stale: tell
the lead. **Nothing here may be claimed publicly beyond §11.**

---

## 1. In one paragraph

MyAgoraz is a marketplace for local Egyptian brands, built around a **live
ranking of stores**. Shoppers open it without a particular shop in mind and are
shown local stores ordered by what their customers actually did — ratings
weighted by how many people left them, recent activity, and votes on which
reviews were useful. Shoppers browse, follow, chat, order for delivery or
pickup, and review. Store owners set up a storefront, list products, post to a
feed, take orders, and watch their rank. Cafés get a point-of-sale layer: QR
codes on tables, a guest ordering flow, a till, a kitchen slip and a wall
display. It is bilingual English/Arabic with full right-to-left support, live on
the web, with an Android build in hand.

**Positioning:** not another marketplace, but *the ranked marketplace*. Placement
cannot be bought.

---

## 2. Who it is for

**Shoppers in Egypt**, mostly on a phone browser, sometimes on desktop. The
typical visitor has **no specific target**: the job of the first screen is to
show them good stores they don't know yet. Signing in is only required at the
point where an action needs an account (ordering, reviewing, chatting).

**Store owners**, a second audience inside the same app. They run their store
from the same phone: setup, products, orders, posts, chat, and their standing in
the ranking.

**Café owners and their guests**, a third case: the café suite is switched on
for stores in the *Coffee Shops* category.

**Categories today.** Delivered: General, Fashion, Tech Stores, shopping,
Electronic, Grocery, Pets, Home Services. Visited in person: Restaurants, Coffee
Shops, Cinema, Art & Entertainment, Health & Medical, Event Planning & Services,
Beauty & Spa, Local & Flavor, Active Life, Hotels & Travel. The category decides
whether a store sells for delivery or for a visit.

---

## 3. The ranking — the heart of the product

Every active store with a category gets a score out of 5:

| Term | What it means | Cap |
|---|---|---|
| Rating × confidence | The store's average stars, weighted by how many reviews it has. A single five-star rating scores about 1.5, not 5. Confidence saturates at about **nine reviews** | — |
| Helpfulness | Reviews other people marked helpful | +0.30 |
| Freshness | How much of the review history is from the last 30 days. A bonus for being active, never a penalty for being old | +0.20 |
| Wording | Read from each review's own text | **±0.05, currently switched off** |

**Live:** since 2026-09-15 the server rescores a store and re-ranks its category
inside the same transaction as the review or helpful vote, so the board moves
within about a second. A scheduled job re-runs the whole board every 15 minutes
as a backstop.

**Explainable:** owners see their score broken into these terms, with the
headroom left in each, on their dashboard. Shoppers can see why a store sits
where it does. Ranks are per category, with an "All" board.

**Movement:** the board shows in-session movement (a store that climbed or fell
since you opened it) and a gold/silver tier on the podium. Month-over-month
"movers" is built but hidden, because it needs a month of history and at least
five ranked stores in a category.

**The wording term is off.** It reads a keyword list, not AI. Tested on 44
reviews it read English correctly 82% of the time and Arabic only 55%, which
would have handed English-reviewed stores an advantage. It ships at weight 0
until the Arabic list is fixed. **Until then, nothing may say review wording
affects rank.**

---

## 4. What a shopper can do

**Four tabs on a phone** (Ranked · Feed · Near me · You), five on desktop.

- **Ranked.** The live board: #1 as a storefront with its rank, then a compact
  ladder. Filter by category and by delivery or in-store. An explainer states
  why a five-star store can sit below a four-star one.
- **Feed.** Posts from stores, photos and video, with For you, Following and Top
  ranked. Videos play when visible. It loads endlessly rather than stopping at
  the newest 50. Likes and follows are real; **comments are not built**.
- **Near me.** A map plus a list of nearby stores, sorted by distance, with rank
  badges on the pins, and an **Open now** filter for stores that have set
  structured opening hours.
- **Search.** Products and stores, paged from the server with load-more.
  Filters: category, city, price range, sort (cheapest, dearest, newest,
  closest). **Arabic search folds spelling variants** (hamza, ta marbuta, alef
  maqsura), so one spelling finds the others. Results default to cheapest first
  and show no rank.
- **A store's page.** Cover, name, description, category, rating, review count,
  "saved by", opening hours as "Open · closes 23:00" with a weekly table, the
  product catalogue, and the store's posts.
- **A product's page.** Photos, price, stock, the store's stats, related
  products, add to cart or buy now. Stores that are inactive or closed cannot be
  ordered from.
- **Cart and checkout.** One store per order. Delivery or pickup, contact
  details, address as street/building plus area, a map pin or "use my location",
  notes. The order total separates goods from the delivery fee.
- **Orders.** A list with status, a timeline, the items, and the fee. Shoppers
  can **cancel** while an order is pending or confirmed, and the store is told.
- **Reviews.** Star rating plus text, in a three-step sheet, and a helpful vote
  on other people's reviews. A shopper cannot review their own store.
- **Favourites and following.** Save stores; follow stores to see their posts.
- **Chat.** Direct messages between a shopper and a store, with unread badges.
- **Notifications.** In-app: new orders, order status, messages, cancellations.
- **Account.** Google sign-in, profile, addresses through checkout, language
  switch, theme follows the system, and **"Open a store"** to become a seller
  without losing orders, favourites or profile.

---

## 5. What a store owner can do

- **Set up a store** in three short steps on a phone: the store (name, category,
  photo, description), where you are (address, city, map pin), hours and contact
  (written hours, weekly opening hours, phone, email).
- **Edit the store** on one page, in the same order, with a jump bar.
- **Products.** Add and edit, with photos, price, stock, fulfilment type and
  catalogue groups. Photos are scaled to 1600 px on upload and stored under the
  store's own folder.
- **Orders.** A queue with the shopper's contact details, and a status ladder:
  pending → confirmed → preparing → out for delivery → delivered, plus cancel
  while it is still early. The app only offers moves the server accepts.
- **Dashboard.** Standing in the ranking, score breakdown with headroom, review
  and rating counts, order counts, and analytics.
- **Posts.** Photo or video posts to the feed, and now deleting or editing the
  caption of their own posts.
- **Chat and notifications** with shoppers.
- **Opening hours.** A weekly editor (per day, up to six ranges, overnight
  ranges, "open 24 hours", copy to all days) that drives "Open now" for
  shoppers. Free-text hours remain as a fallback.

---

## 6. The café suite (Coffee Shops category)

- **Tables.** A floor plan with table numbers, capacity and state (free, in use,
  reserved, out of order).
- **QR codes.** Each table has a printable QR code carrying a secret token. The
  owner can create, replace, switch off and switch on a table's code.
- **Guest ordering.** A guest scans, browses the café menu, and orders for that
  table. **A guest's order must carry the table's current QR token**, so someone
  cannot order onto a table they are not sitting at; the owner at the till is
  exempt. Guests sign in before the cart.
- **One server function writes a café order**, so the order, its lines and the
  table link can never again be saved half-finished.
- **Second rounds** merge into the existing order and keep each line's recorded
  price.
- **Till, kitchen slip and wall display** for staff, plus café analytics.
- Guests and staff see the **table number**, never an internal id.

---

## 7. Money, delivery and payment

- **Currency:** EGP. Prices are goods only; the delivery fee is a separate line.
- **Delivery fee:** 5 EGP per straight-line kilometre between the store and the
  shopper's location. Since the latest release the **server** calculates it, so
  the figure cannot be edited by the app. No fee is charged when a location is
  missing on either side.
- **Payment:** there is **no online payment**. Orders are placed with payment on
  delivery or in store. No card, wallet or commission flow exists.
- **Stock** is checked when the order is placed; a price that changed while
  shopping is refused rather than silently charged.
- **Repeat protection:** each checkout carries an idempotency key, so a
  double-tap or a retry cannot create two orders.

---

## 8. Languages, accessibility, platforms

- **English and Arabic**, with full right-to-left layout, not a mirrored
  afterthought. Arabic uses Alexandria; Latin uses Roboto. Numbers, prices and
  ranks stay Western digits in both languages. Arabic plurals use all five
  grammatical forms.
- **About 1,630 phrases** are translated by hand. A missing translation renders
  blank, so both languages ship together.
- **Light and dark** themes, following the device.
- **Contrast:** body text at least 4.5:1, large text 3:1, checked in both themes.
- **Web is live** at myagoraz.com and myagoraz.web.app, phone and desktop
  layouts from one codebase, switching at 900 px of width.
- **Android:** a release build exists (32 MB) and is sideloadable. It is signed
  with a debug key, so it **cannot go on Google Play** until a release signing
  key exists. Crash reporting is wired for Android only.
- **iPhone:** not built. It needs a Mac or a cloud build service, an Apple
  developer account, and one dependency raised to iOS 15.

---

## 9. What we hold about people

- **Shoppers:** name, photo, phone if given, city, categories they shop, their
  orders, cart, favourites, follows, reviews, posts they saved, messages.
- **Stores:** name, description, category, photo, address, city, coordinates,
  contact details, hours, products, orders, posts.
- **Never stored:** card or payment details, because there is no payment.
- **Crash reports** (Android) carry the screen name and the signed-in user's
  internal id only. Emails, names, phone numbers and access tokens are stripped
  before a report is sent.
- **Access rules** are enforced by the database, not only the app: a shopper
  sees their own orders and cart, an owner sees their store's, café guests see
  only their table's order, and derived figures (ratings, like counts, ranking
  scores) can only be written by the server.

---

## 10. Deliberately not built yet

| | State |
|---|---|
| **Comments on posts** | Not built. Every comment tap says "coming soon" |
| **Live order tracking** | Not built and must not be advertised. Status only, set by the store. A courier app would be needed |
| **Push notifications** | Built to the point of needing a Firebase key and a server function. In-app notifications work today |
| **Link previews** | A shared store or product link does not yet show a title and image in WhatsApp or social apps. Needs a paid Firebase plan |
| **Links opening the app** | A link always opens the website, even with the Android app installed. Needs a release signing key and an Apple team ID |
| **Web analytics** | Not wired. Needs a Google Analytics ID |
| **Monthly movers** | Built and hidden until a month of history and five stores per category exist |
| **Online payment, wallets, commission** | No design, no code |
| **Delivery partner / courier** | None. Stores deliver themselves |
| **Admin dashboard** | An old internal one exists in the code, unreachable, waiting to be deleted |

---

## 11. What may and may not be said publicly

**Fair claims:**

- ranked by customers, not by ad spend
- one review doesn't make a reputation — ratings are weighted by how many people left them
- see exactly why a store ranks where it does
- rewards active stores
- bilingual, Arabic-first where it counts, including Arabic search that forgives spelling
- order for delivery or pickup, with the status the store sets
- for cafés: order from the table by scanning its code

**Never claim:**

- **any number** of users, stores, orders, downloads or reviews
- testimonials, press, awards, or a named competitor comparison
- pricing, commission or "free for merchants"
- city or nationwide coverage
- real-time order tracking
- that review wording affects rank, or that any of this is "AI"
- coverage of iPhone, or availability on Google Play

**Why the restraint:** the database currently holds **three real stores**. The
honest story is the mechanism, which is genuinely unusual, not the scale.

---

## 12. What the product is waiting on (not engineering work)

1. **Decisions:** the public spelling of the brand (MyAgoraz, myagoraz and Agora
   all appear today); whether to switch the review-wording term on after the
   Arabic word list is fixed; approval of 13 corrections to the sign-in copy.
2. **Accounts and keys:** a Google Analytics ID; a Firebase key for push; the
   paid Firebase plan for link previews; an Android signing key and a Play
   account; an Apple developer account; a Google Maps geocoding key so typed
   addresses can be located on the web.
3. **Supply.** The ranking is the product, and a Top-10 of three stores
   undercuts it. A narrow beachhead — one category, one area — is the only
   credible launch shape.
4. **Testing on real devices.** Most of the last two weeks' work has been
   verified by review and static checks, not by using it. It has not been seen
   on an Android phone, or in Arabic at a large text size, by anyone.
