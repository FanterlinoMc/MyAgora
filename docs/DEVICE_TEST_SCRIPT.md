# Device test script — the first time this app is seen running

Written 2026-10-06 by the team lead, for the CTO to run on a real Android phone
and a tablet, on the sideloaded release build.

**Why this exists.** Not one screen of this app has ever been drawn on a device.
Everything claimed in this repo comes from reading the code, the gate and the
analyzer — all of which are blind to the single likeliest defect, which is a row
of text or buttons that does not fit the screen. This script is what turns
"checked" into "seen". Run it once before the first Play upload.

**Order matters.** The tests are ordered by what costs most if it is broken, not
by where things sit in the menu. If you only have twenty minutes, do tests 1–6.

---

## Before you start

- **Install:** the `.aab` cannot be installed directly. Use the `.apk` the lead
  gives you (`flutter build apk --release`), sideloaded. It is signed with a
  debug key, so Android will warn about an unknown source. That is expected.
- **Two accounts:** your shopper account, and the **La cafe** owner account. The
  café screens appear only for a store whose category is exactly
  **Coffee Shops**.
- **Two phones help** for tests 4 and 5 (one as the counter, one as the guest).
  One phone plus the tablet also works.
- **A third, throwaway Google account** for test 11, which deletes an account
  for good.

### Four things that look broken and are not

1. **Maps are blank.** The Android Maps key is not set yet, so Near me and the
   checkout map draw no tiles. Everything around them should still work.
2. **Nothing arrives while the app is closed.** Push has no sender yet.
   Notifications appear while the app is open or in the background with the
   process alive.
3. **No round numbers, no "Served", no price on extras.** Café file 3 is not
   applied. A tab reads as one round. Options can be chosen but add nothing to
   the bill, and the app says so.
4. **No zones, and no table ever turns red.** Café file 4 is not applied, so
   there is no late rule.

If you hit one of those, it is expected. Anything else, write it down.

---

## 1. The café loop, on the tablet (the highest-value test)

Sign in as the **La cafe** owner, open the dashboard, tap **Tables**.

1. **Make a table.** Tap **+**. Type a number and seats, type a zone, save.
   *Expect:* you land back on the floor with the new table on it, and a message
   offering **Show its code**.
2. **Take it out of service.** Open the table, edit it, choose **Out of order**.
   *Expect:* it refuses to save until you type a reason, and once saved the
   table's QR code is switched off. Put it back in service — it should offer to
   switch the code back on.
3. **Open a tab.** Tap a free table on the floor, then **Seat guests** or **New
   tab**. *Expect:* the **till** opens with that table already chosen. It must
   **not** open the guest menu or a shopping cart. This is the single most
   important check on the page.
4. **Punch two drinks** and tap **Send to the bar**. *Expect:* a slip appears,
   and the floor shows the table as occupied with its total.
5. **Move it along.** On the table, tap **Start preparing**, then **Mark ready**.
   *Expect:* the word changes on the floor tile each time. There is no "Served"
   yet.
6. **Check the wall.** Open the wall display. *Expect:* the ticket sits under
   **Ready** after step 5. The wall must have **no buttons** that change
   anything.
7. **Take payment.** On the table, tap **Take payment**. *Expect:* a sheet with
   the amount due, a discount field, cash / card / wallet, cash handed over, and
   the change worked out as you type. Pay it.
   *Expect after:* a short summary of what was paid, the table goes free, and the
   tab leaves the wall.
8. **Cancel one.** Open another tab and use **Cancel tab**. *Expect:* it will
   not proceed without a reason.
9. **Check Trade.** Open **Trade**. *Expect:* today's takings include the tab you
   just paid, in Western digits.

**Write down:** any text cut off mid-word, any button you cannot reach, any
figure that disagrees with another figure on the same screen.

## 2. The same loop on the phone

Sign in as the owner on the **phone**. *Expect:* the bottom bar reads
**Floor · Till · Menu · Trade**, and all four open. The till is one column: pick
a tab at the top, the item grid in the middle, the lines and **Send** at the
bottom.

Repeat steps 3, 4, 5 and 7 above on the phone. This composition has never been
drawn, so look hard at the till with the keyboard open.

## 3. The menu manager

From the till rail (tablet) or the bottom bar (phone), open **Menu**.

1. Switch an item **off**. *Expect:* it disappears from the till grid and from
   the guest menu.
2. Change a price. *Expect:* the till shows the new price next time you open it.

## 4. The guest, by QR code

On the **second phone**, scan a table's printed code (or open the link from the
table's QR card).

1. *Expect:* the café's menu, in the warm café colours, with that table's number
   on it — never a long string of letters and numbers.
2. Add an item. *Expect:* if you are not signed in, a clear prompt with a
   sign-in button that brings you **back to the same table's menu**.
3. Order. *Expect:* a status page showing **Received**.
4. On the counter device, tap **Start preparing**, then **Mark ready**.
   *Expect:* the guest's status page moves each time, within a few seconds.
5. Take payment at the counter. *Expect:* the guest's page says the tab is
   closed, and **does not** offer to order more.

## 5. Notifications, both directions

1. **Shopper → store.** As your shopper account, order from a store you own.
   *Expect:* the owner's device shows a notification, and the bell has a number.
2. **Store → shopper.** As the owner, move that order's status. *Expect:* the
   shopper gets a notification **in their own language**, naming what happened —
   "Your order is being prepared" — with the shop and the order reference under
   it. Tapping it opens **that order**, not just the list.
3. **⚠️ Expect duplicates for now.** Until the new build is deployed to the web
   too, one change can produce **two rows**. The phone build you are testing
   collapses them; the website may not. Note which one you saw it on.
4. **Café.** Open a tab as a QR guest. *Expect:* the owner is told a guest opened
   a tab, and tapping it opens the table.

## 6. Notification settings

**Settings → Notifications.**

1. Switch **Messages** off, then have someone message you. *Expect:* no pop-up,
   but the message still appears in the inbox and still counts on the bell.
2. Set **quiet hours** to a window covering now. *Expect:* the same — nothing
   pops up, everything still arrives.
3. Force-close the app and reopen it. *Expect:* your switches are still as you
   left them.

## 7. The shopper's path

1. Sign in with Google on a clean install. *Expect:* you land where the app
   promised, not on the home page.
2. Browse **Ranked**, open a store, open a product, add to cart.
3. Checkout with delivery. *Expect:* it refuses to price delivery without a
   location, and the fee appears once you give one. **The map is blank** — see
   the note above — but the flow must work.
4. Place the order, then cancel it from your orders. *Expect:* the store is told.
5. Open a chat with a store and send a message.

## 8. Arabic, everywhere you went

Switch the language in **Settings** and walk tests 1, 4, 5 and 7 again, quickly.

*Expect:* every screen mirrors — back arrows point the other way, text starts
from the right. Prices, table numbers and times stay in **Western digits**
(1, 2, 3), never ١٢٣. No English word left in the middle of an Arabic screen.

**This is where I expect the most problems**, because Arabic words are longer
than their English counterparts and nothing has been measured on a real screen.

## 9. Both widths, for the café screens

The café screens were drawn for a tablet and then fitted to a phone. Open each
one on **both**: floor, table panel, till, menu manager, item panel, Trade, wall.

*Expect:* nothing overlapping, no row running off the edge, no text clipped to a
single letter.

## 10. The small screens nobody thinks about

1. **Your profile photo** — upload one. *Expect:* it appears, and quickly.
2. **A review** with a photo on a store you ordered from.
3. **Favourites**, **following a store**, and the feed.

## 11. Deleting an account — use the throwaway account

Sign in with the **third** account, place one order so it has something, then
**Settings → Delete my account**.

*Expect:* a screen that explains what goes and what stays, a confirmation, then
the app signs you out. Afterwards:

- Signing in again with that account should look like a brand-new account.
- Tell the lead and they will check the server: the deletion row should be marked
  complete, and the profile photo's URL should return "not found".

*If you own a shop on that account,* it should insist on closing the shop first,
and refuse entirely while the shop has unfinished orders.

---

## Results

| # | Test | Pass / fail | Phone or tablet | Language | Note |
|---|---|---|---|---|---|
| 1 | Café loop, tablet | | | | |
| 2 | Café loop, phone | | | | |
| 3 | Menu manager | | | | |
| 4 | Guest by QR | | | | |
| 5 | Notifications | | | | |
| 6 | Notification settings | | | | |
| 7 | Shopper path | | | | |
| 8 | Arabic | | | | |
| 9 | Both widths | | | | |
| 10 | Photos, reviews, feed | | | | |
| 11 | Account deletion | | | | |

## What makes a failure fixable

For anything that goes wrong, four things turn it from a hunch into a fix:

1. **A screenshot.** Nothing beats it for a layout problem.
2. **Which screen**, in your words — "the till on the phone", "the Arabic table
   panel".
3. **English or Arabic.**
4. **Phone or tablet**, and roughly how wide the phone is if you know.

Send them as a list, not a conversation. "Test 2, step 4, phone, Arabic: the Send
button is half off the screen" is enough to fix something; "the till looks wrong"
is not.
