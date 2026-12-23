# Open questions

Each item: the problem in plain words, the options, and my recommendation. "Blocks" says which milestone
needs the answer. Details and code references are in `docs/plan.md`.
Status 2026-11-12: the owner accepted **all recommendations** below. Each item records that as its decision.
To change a decision later, edit its **Decision** line and update `docs/plan.md` in the same PR.

---

### Q1. Budgets in v1?
Your "remaining balance" means the balance of the selected cash accounts, not Sure budgets. The budget
endpoints are read-only. Their list versions leave out the spent amounts, and one of them can even change data on the server.
- **Recommendation:** no budget endpoints in v1. "Remaining budget while entering" stays a later item. It will use one
  `GET /budgets/:id` per month, cached.
- Blocks: nothing.
- **Decision (2026-11-12):** recommendation accepted.

### Q2. Login method: API key only, or also email/password like the official app?
The spec asks for both "login like the official app" and "revoking the lost phone's key is enough". In Sure 0.7.6,
email/password logins create tokens that **cannot be revoked per phone**. Only deactivating the whole user does it.
API keys can be revoked one by one in Settings → API keys.
- Options: (a) API key only; (b) both, API key recommended in the UI; (c) email/password only.
- **Recommendation:** (a) for v1. One key per phone, scope `read_write`, named after the phone. Email/password (with
  MFA code) as an optional later milestone, with a warning about revocation.
- Blocks: M1.
- **Decision (2026-11-12):** recommendation accepted.
- **Update (2026-11-16, issue #15):** the owner asked for the optional second way in. It is built (key screen → "Sign in with email and
  password instead"), with the revocation warning in plain words, and the **API key stays the recommended way**. See plan section 14,
  "Email and password login (issue #15)".

### Q3. Transfers: build them, and how?
Sure 0.7.6 cannot create transfers through the API. We can send two halves (expense on A, income on B). Sure then
suggests them as a transfer, and you confirm once in the web app. Until confirmed, budgets and reports count them as
expense + income. Balances are right either way.
- Options: (a) two halves + confirm in web (M7); (b) leave transfers out of v1; (c) first get a
  `POST /api/v1/transfers` endpoint accepted upstream in Sure, then build it properly.
- **Recommendation:** (a) as M7, and in parallel open an issue/PR upstream for (c). If cash-to-cash transfers are
  rare for you, (b) is perfectly fine.
- Also check: in Sure → Settings → (auto-match), is automatic transfer matching switched on for your family?
- Blocks: M7.
- **Decision (2026-11-12):** recommendation accepted.

### Q4. Family: separate Sure users or one shared login?
Separate users work, but Sure 0.7.6 only lets a member **add** transactions to an account that is shared with them with
**full control**. The app cannot see the share level. A missing share shows up as a server error, which the app explains.
- Options: (a) separate users in one family, each account shared with full control, each phone its own key;
  (b) one shared user, each phone its own key under that user.
- **Recommendation:** (a): you see who entered what, and each person can lose a phone without affecting the others.
  To do once in Sure: invite members with role `member` (not `guest`), share each cash account with **full control**.
  Verify with the test user in M2/M3.
- Blocks: M3 (testing with a second user).
- **Decision (2026-11-12):** recommendation accepted.

### Q5. "Notify me when a sync fails": in-app only, or a real phone notification?
v1 only syncs while the app is open, so you always see a failure in the app. A phone notification only makes sense with
background syncing (Android WorkManager: runs every ≥15 min at the system's discretion, needs the notification
permission, harder to test).
- **Recommendation:** v1: a red banner on the home screen that stays until a sync succeeds, plus the "unsynced for …"
  timer. Later (M10, optional): a background check every few hours that posts a notification only if entries have
  waited more than, say, 24 h or the last sync failed.
- Blocks: M4.
- **Decision (2026-11-12):** recommendation accepted.

### Q6. Server-side changes to accounts, categories, tags while an entry waits
The spec says to ask on delete **and rename**. The app stores ids, so a rename changes nothing for the entry.
- **Recommendation:** ask only when the item was **deleted** (or the account was disabled or archived). After a rename, just show the new
  name. Merchants are treated the same way.
- Blocks: M5.
- **Decision (2026-11-12):** recommendation accepted.

### Q7. New merchants from the phone
Sure 0.7.6 only creates merchants by CSV upload (`POST /merchants` with a file). It finds or creates by name, so
repeating it is safe.
- Options: (a) pick existing merchants only, create new ones in the web; (b) the app creates new merchants with a
  one-line CSV upload during sync; (c) put a new payee only into the description.
- **Recommendation:** (b), with (a) as a fallback if the CSV route misbehaves on your server. Merchants have no colour
  in the API, so they show as plain text.
- Blocks: M6.
- **Decision (2026-11-12):** recommendation accepted.

### Q8. What does the app's "Note" map to in Sure?
Sure transactions have a required **name** (the description in all lists) and an optional **notes** text.
- **Recommendation:** Note → `name`, because that is what you see and search in the web app. If empty, use the merchant name,
  else the category name. Leave Sure's `notes` untouched (not shown in v1). Note suggestions come from previous names.
- Blocks: M3.
- **Decision (2026-11-12):** recommendation accepted.

### Q9. LAN without Tailscale: encrypted or not?
Over Tailscale, everything is encrypted. On the home Wi-Fi with `http://192.168.x.x`, the API key and amounts travel
unencrypted. Away from home, a network that happens to use the same address could receive your key.
- Options: (a) Tailscale only; (b) allow plain HTTP for private addresses as an opt-in; (c) HTTPS on the LAN via a small
  reverse proxy (Caddy) with the certificate remembered (pinned) by the app.
- **Recommendation:** Tailscale with HTTPS (`tailscale serve`) as the main address for everyone. (b) as an opt-in for
  now, off by default, with a warning. (c) when the server moves to the home server (M10).
- Blocks: M1.
- **Decision (2026-11-12):** recommendation accepted.
- **Revised decision (2026-11-20):** (c) without a domain: HTTPS on the LAN only, through Caddy with a self-made
  10-year certificate for the server's LAN IP, remembered (pinned) by the app on first connect. Plain HTTP and
  Tailscale are dropped; sync happens only on the home Wi-Fi. Server setup first, app change after it passes:
  see `docs/lan-https-setup.md`. `docs/plan.md` section 9 is updated with the app change.

### Q10. Final package name
- **Recommendation:** `io.github.botrops1.surecompanion` (app label "Sure Companion"). It is based on a domain you control,
  does not clash with anyone, and does not look official. Changing it later means reinstalling and losing local data, so decide
  before M0.
- Alternatives: `com.<yourdomain>.surecompanion` if you own a domain.
- Blocks: M0.
- **Decision (2026-11-12):** recommendation accepted.

### Q11. Pinned Flutter version
The workflow uses 3.38.10 and the sandbox has 3.50.0 (released 2026-11-11).
- **Recommendation:** 3.47.9 for both, written once in `pubspec.yaml`. Move to 3.50.x in a separate small step after it
  has had a few patch releases.
- Blocks: M0.
- **Decision (2026-11-12):** recommendation accepted.

### Q12. Release signing key
Without your own signing key, every build needs an uninstall first, and that deletes waiting entries.
- **Recommendation:** you create the key on your laptop with Docker (command in plan 12.3) and add 4 GitHub secrets
  before M0's build. Keep a backup in your password manager. Nobody else, including the cloud session, ever sees the key.
- Blocks: M0.
- **Decision (2026-11-12):** recommendation accepted.

### Q13. Will the app open offline without logging in again?
- **Recommendation:** yes. The key stays in secure storage. The app shows cached data offline, and login is only asked again
  when the server says the key is invalid (401). The app lock (if on) is the protection when opening. Queued entries
  are never deleted by a re-login.
- Blocks: M1.
- **Decision (2026-11-12):** recommendation accepted.

### Q14. App lock grace period
"On every open" means even a 2-second switch to the calculator asks for your fingerprint.
- **Recommendation:** v1 exactly as specified (off / every open). Add an optional "after 1 minute" later only if it annoys you.
- Blocks: M9.
- **Decision (2026-11-12):** recommendation accepted.
- **Update (2026-11-16, issue #16):** the owner asked for the grace period. Settings → App lock → "Ask again": *every time the app
  opens* (still the default), *after 1 minute away* or *after 5 minutes away*. A cold start always asks; the blank recent-apps card and
  the fail-closed rules are unchanged. See plan section 14, "App lock grace period (issue #16)".

### Q15. Editing synced transactions: how far?
- **Recommendation:** allowed for transactions in the cached month, except splits and transfers created in the web app.
  Changing the account means delete + re-create (new id in Sure). "Remove merchant" is impossible through the API.
  Every edit checks the server version first (one extra request) and asks on conflict.
- Blocks: M5.
- **Decision (2026-11-12):** recommendation accepted.

### Q16. Name, branding, community sharing
"Sure" is the upstream project's name. Before sharing with the community:
- **Recommendation:** call it "Sure Companion (unofficial)". Use no Sure logo, and state "Not affiliated with the Sure project"
  in the README and About. Ask in the Sure community/Discord whether the maintainers are fine with the name. Keep AGPL-3.0.
- Blocks: sharing only.
- **Decision (2026-11-12):** recommendation accepted.

### Q17. Which accounts are "cash accounts"?
Sure has no "cash" type. Cash wallets are usually `depository` (or `other_asset`) accounts.
- **Recommendation:** offer all accounts except investment, crypto, loan and other liabilities, and preselect nothing. You pick.
  Credit cards: hidden by default too (changed by issue #20, see below).
- Blocks: M2.
- **Decision (2026-11-12):** recommendation accepted.
- **Update (issue #20):** the owner wants credit cards offered too. Still hidden: investment, crypto, loan, other liability.

### Q18. Balance shown: server only, or including waiting entries?
- **Recommendation:** show the server balance as the main number with "last updated hh:mm". Below it, show a small line
  "−23,50 € waiting on this phone" when entries are waiting. Never mix the two silently.
- Blocks: M2/M4.
- **Decision (2026-11-12):** recommendation accepted.

### Q19. Upgrading Sure later
The plan is verified against 0.7.6. Newer Sure versions may add `/api/v1/version`, transfer creation, etc.
- **Recommendation:** the app reads nothing version-specific in v1. Re-check `docs/plan.md` section 1 when you
  upgrade Sure, before relying on new features.
- Blocks: nothing.
- **Decision (2026-11-12):** recommendation accepted.

### Q20. App language (UI text): only English so far
The M9 plan line said "number-format and language override". M9 built the **number format** (amounts) as a setting. A **language**
setting would currently list one language, because every text of the app is English (`lib/l10n/app_en.arb`).
- Options: (a) stay English; (b) a German translation (`app_de.arb`) plus a language setting (system / English / Deutsch); (c) more
  languages later, with the community.
- **Recommendation:** (a) for v1, and (b) as its own small step only if you want it: the translation is about 425 short texts, and it needs
  *you* to proofread, because a wrong word in a money app is worse than an English one.
- Blocks: nothing.
- **Decision (2026-11-13):** open. M9 leaves the app English-only and says so in the Number format setting.

### Q21. Home-screen widgets and the app lock (issue #30)
A widget is drawn by Android without starting the app, so it cannot open the encrypted database. What it shows has to be kept in a
small plain file in the app's private folder (shortcut names, account names, and balances). A balance on the home screen is also
visible while the app lock is on.
- Options: (a) hide the balance while the lock is on; (b) always show it; (c) a switch per widget.
- **Recommendation:** (a).
- Blocks: the balance widget.
- **Decision (2026-11-15):** (a). With the app lock on, the app writes **no balances** to that file (not only hides them), and the
  balance widget says "Open Sure Companion". Shortcut and account names are still in the file (they are what the widgets list).

### Q22. Deeper history (issue #19)
Open design points were: how many requests per tap, whether older entries are editable, how long they stay on the phone.
- **Decision (2026-11-15):** one month per tap ("Load one older month" under the history list, at most 24 months back); older entries
  are **view only** (stored with `read_only_reason = older`, no swipe, tap says why); they are a cache that the first successful
  download of the next app session drops again (only entries the server has and the phone did not change; anything that waits or
  needs attention stays). Loaded months survive saving and pull-down within a session.
- **Changed by issue #70 (owner, 2026-12-02):** "Once loaded, keep history of transactions in the app, do not clean it up. Update it
  from server when online." Older months are no longer dropped; see Q31.

### Q23. Remaining budget while entering (issue #18)
- **Decision (2026-11-15):** only the **household** budget of the family's current month, no setting. Cached in the `budgets`
  table (schema v7), replaced as a whole after each month download (at most every 5 minutes, two GET requests). Shown as
  "€X left in Groceries" (or "€X over budget in …") under the category field for expenses dated in the current month, in the
  account's currency. A subcategory without its own line uses its parent's. Entries that only wait on the phone are taken off.
- **Not verified against a real Sure:** the nested `budget_categories` list inside `GET /budgets/:id` and the field names are taken
  from `docs/sure-api-findings.md`. If the real answer differs, the line simply does not appear (nothing breaks).

### Q24. Background check and "sync failed" notification (issue #17)
Q5 left this for later ("M10, optional"). Issue #17 asked whether the red banner had been enough. The owner asked for the feature to be
built (2026-11-15), so the answer is "no, build it".
- Design points settled while building (change them here if you disagree):
  - **Off by default**, one switch in Settings; switching on asks for the notification permission.
  - **Every 3 hours** (Android decides the exact time), not when the battery is low, **also without network**.
  - **Warns only** for: entries that need attention; a key the server refuses (with entries waiting); entries waiting **more than 24 h**.
    No network, busy server and server errors alone never warn.
  - **At most one warning per reason per 24 h**; a new kind of problem at once; cleared when the problem is gone.
  - The text is **fixed per reason** (no amounts, names, addresses, counts).
  - The background run only **sends** (no month download, no accounts refresh beyond the normal connection check).
  - The database switches to **write-ahead mode** so the app and the check can have it open together.
- **Decision (2026-11-15):** as above. Revisit after a week of use: the interval (3 h), the 24 h limits and whether the daily reminder is
  too much.

### Q25. Drafts and reading payment notifications
The owner asked (2026-11-18) for the app to read notifications of chosen apps (Google Wallet, a bank app) and turn payments into
entries to finish later. Samsung Routines was looked at and dropped: it can react to a notification but cannot pass its text on.
- **Decision (2026-11-18, owner):** full notification access, made as safe as possible; a filter of watched apps; masks the user can
  edit; **drafts** that stay on the phone (never synced), shown above the shortcuts only when there are any; "Save as draft" in the
  entry form as a quiet button under "Save".
- Design points settled while building (change them here if you disagree), details in plan "Drafts and payment notifications":
  - Drafts are their own table, not a state of entries. Saving a draft as an entry removes it in the same transaction.
  - Mask syntax: the message text with `{amount}`, `{merchant}` and `*`; separate optional patterns for title and text.
  - A watched app's message that matches no mask still makes a **date-only reminder draft** (switch per app, default on).
  - The notification text is kept on the draft (encrypted database) so the user can check it, and is deleted with the draft.
  - No notification of our own when a draft is made.

### Q26. Filters, search and sorting in the history (issue #50)
The owner asked (2026-11-19) for filters in the transaction history: accounts, tags, categories and merchants as drop-downs with several
choices, the type (income or expense), a period with a few ready-made choices, free text search, an amount (above, below, range) and a sort
button by date or amount.
- **Decision (2026-11-20, built as asked; the points below were settled while building, change them here if you disagree):**
  - Everything works on the months already on the phone. Looking further back would mean asking the server from a filter, which breaks
    the "screens read only the local database" rule; the existing "Load one older month" button stays for that.
  - The old account chips are replaced by the account choice in the filters (they were the same thing with one choice only).
  - "Type" also has **Transfer**, because transfers are lines of the list and would otherwise vanish from "expense" without a way to see them.
  - Choosing a parent category includes its subcategories.
  - The filters are not remembered after leaving the screen.
  - Amounts are compared by size (without sign) in minor units; there is no currency conversion.


### Q27. Creating tags in the app (issue #61)
The owner asked (2026-11-25) to create tags in the app. **Decision (2026-11-26): the offline version.** A new tag is made on the phone
first (a row in `pending_tags`, schema 11) and created on the server with the next sync, before the entry that uses it, so it works without a
connection like everything else. The online-only alternative (a button that needs the server) was not chosen because it breaks the offline-first
rule. Details: `docs/plan.md`, "Tags made in the app".

### Q28. Widgets: drafts, one button of three kinds, budgets side by side (issue #57)
The owner asked (2026-11-25) for: a drafts button with the number of waiting drafts (grey with none, green with the number otherwise); the strip widget
back as "Add, Drafts and shortcuts", default 1x4, resizable from 1x1 to 1x5; the 1x1 widget to choose Add, Drafts or a shortcut; the balance ("budget") widget
to show the chosen accounts **side by side** or as a total, with a tap on an account opening a new entry for it and Back leading to the app's home screen; and
longer shortcut names on two lines. **Decision (2026-11-26):** built as asked (see `docs/plan.md`, "Widgets rebuilt"). Points settled while building, change them
here if you disagree: the Drafts button opens the **oldest draft** (nothing to open: the home screen); the drafts count is shown **also while the app lock is
on**; "budget" is read as the existing **balance** widget (account balances), not the Sure budgets.

### Q29. Split between two accounts (issue #58)
The owner asked (2026-11-25) to split a transaction by account, "similar to categories", with a small button next to the account picker opening a second
account. Answered (2026-11-26): **separate transactions to the accounts, with the same values except the amount.** The entries are **not linked**
afterwards; if one fails to send the others stay sent; a split by account is **not combined** with a split by category (Q30): while one is on, the other
is off; the button is the same small split button as next to the category field.
**Changed by issue #69 (owner, 2026-12-01):** the split by account works like the split by category: the main amount is the **total**, the rows each have
an amount and an account, `+` and `X` add and remove rows (one row left = no split), the last row fills itself in, and the parts must add up to the total
before anything is sent. **It can be kept as a draft** even when the parts do not add up. Settled while building, change here if you disagree: only
accounts in the first row's currency can join a split (otherwise the parts cannot add up to one total); never more rows than such accounts. The owner
then asked (2026-12-01) that a split by category can be a draft too (Q30).

### Q30. Splitting one purchase between categories (owner request 2026-11-22; brought to main 2026-11-27)
The owner asked for a way to enter an order with two categories (gifts and household items) without replacing one transaction by two,
so the link to the real bank transaction stays.
- **Answer from the Sure v0.7.6 source:** Sure has this (`POST /transactions/:id/split`): the transaction stays, becomes excluded from
  the totals, and parts carry the categories. Details and the rules we keep: plan "Split entries".
- **Decision (2026-11-22, built as asked; the points below were settled while building, change them here if you disagree):**
  - The entry is created whole first and then split, so a failure of the second step never loses or doubles anything.
  - ~~A split cannot be a draft (a draft has one category).~~ **Changed by issue #69 (owner, 2026-12-01):** a split can be kept as a
    draft, also while its parts do not add up; the draft keeps the rows and its category is the first part's.
  - After the split is on the server the entry is read-only on the phone (change or delete in the web app), like a web split.
  - The parent keeps the first part's category in Sure (it is excluded from totals, the parts carry the money).
  - A split made in the web app still shows its parts as separate lines on the phone (Sure's list does not mark them).
  - It was built on 2026-11-22 on a branch that was never merged; it came to `main` on 2026-11-27 (database change now **schema version 12**).
  - **Not together with the account split** (Q29): while one is on, the other is off. Combining them (every account part with its own category parts)
    is left for later.

### Q31. Keep the transaction history (issue #70)
The owner asked (2026-12-02): "Once loaded, keep history of transactions in the app, do not clean it up. Update it from server when online."
Settled while building (change them here if you disagree):
- **Nothing is cleaned up any more.** The phone remembers the first day of the oldest month it has downloaded (`settings` key
  `history_kept_from`, no schema change). The history shows everything from there to the end of the current month, also after the app
  restarts. When a month ends, the month that was current stays in the history.
- **Updated from the server:** the first successful download of each app session, and every pull down, reads all kept older months again
  in one request series (the current month first, then `start_date` = the oldest kept day, `end_date` = the day before the current month).
  Changes made in the web app arrive; a transaction the server no longer lists goes, but only when the list was read completely (as for the
  current month). A failure there changes nothing and is tried again by the next pull down or app start (not on every resume); it
  does not show a problem on the home screen. Older months loaded with an earlier version are kept too.
- **Older months stay view only** (Q22): change or delete them in the web app. That now also applies to the month that was current
  before, once it has been read again.
- "Load one older month" goes on from the oldest kept month; the 24-month safety stop still counts from the current month.

### Q32. Widget sizes, rows and look (issue #67)
Issue #67 asked for sharper button pictures and widgets that can also be made taller. Mock-ups (`docs/mockups/widgets-review.html`) were
reviewed with the owner. **Decision (owner, 2026-12-02):**
1. A taller strip shows a **second row of buttons** (not just bigger buttons).
2. Choosing and ordering the strip's buttons: **not yet**. (Asked for on 2026-12-23: Q40.)
3. The widgets **follow the phone's light or dark mode** (no wallpaper colours, no transparency setting).
4. Balance widget, two rows high: a **list**; which accounts are shown is chosen in the widget's settings. One row high: **no "+ more"** box (it
   takes a place); accounts that do not fit are not shown, and the owner resizes the widget or adds another one.
5. The single button can be resized **up to 2×2**, kept clean, with well-sized text and picture.
6. Names under the buttons can be **switched off in the widget's settings**.
Settled while building (change them here if you disagree): two rows from 150 dp of height; a button at least 64 dp wide, a balance box at least
76 dp; pictures drawn at 256 px; the strip gets a small settings screen only for the names switch. Details: plan "Widgets resized".

### Q33. Interface review, part 3 (issue #88)
The interface review (`docs/ui-review.md`) left five questions to the owner. **Decision (owner, 2026-12-02):**
1. The app **follows the phone's light or dark mode** (it was always dark).
2. Home shows the **last 4 entries**, only of the accounts listed on the home screen, instead of the "Transaction history" card. "See all"
   opens the history with **no filter** (all accounts).
3. Account names on Home stay **as large and bold as their balances** (#49).
4. The "+" button says **"+ New entry"** and shrinks to "+" when the list is scrolled.
5. History: **no day totals**; **real calendar months** (1st to last day) for the history, its download, "Load one older month" and the
   "This month" / "Last month" filters, whatever day the family's month starts on; budgets keep the family's month. The title is the month
   name; day headers are "Today", "Yesterday", then "Mon 16.11.".

### Q34. Where an error came from, and a diagnostics list that includes the background check (issues #96 and #97)
Found while troubleshooting "entries did not sync in the background": the copied log looked as if the background check had stopped, and it showed
`uiError error=_TypeError` five times without saying where.
1. **#96, built:** "Copy diagnostics" reloads the saved events first. No design question: the background check's events were always saved, they were
   only not shown.
2. **#97, built, confirmed by the owner (2026-12-17):** an `uiError` / `platformError` line names the first two places in the app's own code from the stack
   trace (`file.dart:123`). This **adds one kind of text to the log**, which `CLAUDE.md` does not list under "Allowed in logs". It is code, not data
   (the file name and line number come from a strict pattern; message and arguments are never read), and without it the error cannot be found.
   If the owner agrees, add "the file name and line of a place in the app's own code (issue #97)" to the allowed list in `CLAUDE.md`. If not,
   revert the second part of the PR; the cause of the `_TypeError` stays unknown.
3. **Not decided here:** the cause of the `_TypeError`. It is not fixed by this work. Issue #97 stays open until a log names the place.
4. **Decided by the owner (2026-12-17):** the first log from a build with point 2 (app 0.1.0+125) still said only `uiError error=_TypeError`:
   the trace had no place in the app's own code, so the error is thrown inside Flutter. When that happens, the line now names the first two
   places in Flutter's or a package's code (`_TypeError@flutter/widgets:framework.dart:5512`). Still code, never data. `CLAUDE.md` allows it.

### Q35. Earlier entries for notification drafts, and drafts without keyboard (issues #95 and #99)
Issue #95 asked to "check for similar transactions in local app history to propose category, notes and tags" for drafts from
notifications. **Settled while building (change it here if you disagree):**
1. **Proposed, not filled silently**: a box with "Use these" and "Not now", so a wrong match never ends up in an entry unseen.
2. "Similar" = the **same merchant**; for a draft without merchant, the **same amount and currency**. The **newest** such entry wins
   (not the most frequent combination): simple to predict.
3. Only **empty** fields are offered; what a mask or the user already chose is never replaced.
4. Only drafts **made from a notification** (the issue's wording); drafts saved from the form are what the user typed.
Issue #99 (owner): a draft opens with no field focused, so no keyboard.

### Q36. Two halves on a foldable or tablet (issue #102)
**Decided by the owner (2026-12-17):**
1. Pairs: home + history, home + new entry, home + settings, settings + a settings page (owner's list), plus history + the tapped
   entry, the waiting list + resolve, shortcuts + the shortcut editor, notification settings + a watched app or mask.
   Entry form + picker and history + filter are left for later.
2. Split only foldables and tablets (smallest side 600 dp or more), **not** a phone held sideways.
3. The right half shows the history until something else is opened.
4. Test device: Galaxy Z Fold 6. The split follows the fold.

**Settled while building (change it here if you disagree):**
5. Back closes the right page; the left page moves back to the right. No back arrow on the left page.
6. Replacing a form on the right asks first ("Close the form on the right?"); other pages are replaced without a question.
7. A home-screen widget's request opens on top and never replaces anything (as on one screen).
8. Pickers, the history filter, sign-in and dialogs stay full-screen.

### Q37. Look and words like Sure (issue #101)
Compared with Sure v0.7.6 on a narrow phone screen (the web app's mobile layout) and Sure's own mobile app (`mobile/lib/theme/`).
**Decided by the owner (2026-12-17):**
1. **Words: Sure's everywhere.** Sure's English web app says "Transactions" (a translated Sure may say otherwise, e.g. Russian
   "Операции"; this app is English only). So "entry" becomes "transaction" in every text, "Transaction history" becomes
   "Transactions", "New entry" becomes "New transaction", "Recent entries" becomes "Recent transactions", and the field "Note"
   becomes "Description" (it fills Sure's name field, which Sure's form calls "Description"). The meaning of every text stays.
   Code names (`Entry`, `entryTitle`, …) stay as they are.
2. **Colours: Sure's palette.** Sure's design tokens (copied from Sure's mobile app, `lib/app/sure_tokens.dart`, listed in plan 4.2):
   neutral greys, no colour accent. Main buttons near-black in light mode and white in dark mode; Sure's green for income and
   "online", its blue for transfers, its red for problems. The teal accent (plan 13, issue #86 U9) is gone; section headings are
   Sure's grey.
3. **Font: Geist,** Sure's font, bundled (SIL Open Font Licence, the same files as Sure's mobile app).
4. **Transactions list: Sure's day groups,** with Sure's day totals (this replaces "no day totals" of issue #88): each day a grey
   rounded box, a small header "YESTERDAY · 2" with the day's total on the right, the lines on a card inside.
5. **Category badges tinted** like Sure's: the icon in the category's colour on a light tint of it (before: a filled circle with a
   white icon). Transfers the same, in blue.

**Not taken (ideas for later, ask first):** Sure's bottom navigation bar (Home / Transactions / …) and Sure's summary card above
the list (number of transactions, income, expenses).

**Settled while building (change it here if you disagree):**
6. A day's total counts income plus and expenses minus, per currency; transfers are left out (their halves cancel out). Sorted by
   amount, the list is one box without a header and no total.
7. The home-screen widgets keep their own look (filled round tiles, decision Q28/Q32): they sit on the phone's wallpaper, where a
   light tint is hard to see.
8. Corners: buttons and cards 10 to 12 px, text fields 8 px (Sure: `rounded-lg`, `rounded-md`). Text sizes stay as they were (Sure's
   web uses 14 px for rows; the app keeps the larger phone sizes).
### Q38. Monthly stats: what counts and where it shows (issue #106)
**Decided by the owner (2026-12-17):**
1. Not Sure's budgets or reports: computed on the phone from its own copy, without a budget, for the accounts on the home screen.
2. Count like Sure's reports (option A): the app stores each entry's `kind` and `excluded` mark (schema version 14). Transfers between
   own accounts, credit card payments, one-time and excluded entries are left out; loan payments count as expenses.
3. Split entries count by their parts. Entries waiting to be sent count.
4. Calendar month, like the history.
5. Subcategories in their parent's slice; one grey "Uncategorized" slice.
6. Two rings: the active one outside, full width and colour; the other inside, thin and faded. Expenses and income with amounts in
   the centre, the active one bigger and bold. A tap in the centre switches; a tap on a slice scrolls the list to the category and
   makes it blink (no empty space added under the list).
7. One currency (the family's); several currencies with conversion later (issue #105).
8. A small card on home above the shortcuts and accounts. The folded status moves into the header between the app name and the
   gear; open, it is the first card, above everything else.
9. The rings are drawn by the app's own code (no chart package).

**Settled while building (change it here if you disagree):**
10. Only the outer ring's slices react to a tap; the thin inner ring does not (the centre switches).
11. Transactions in other currencies are left out with a note "N transactions in other currencies are not counted".
12. Investment contributions count as expenses (Sure's default; the API does not say when a family changed it).
13. A category the phone does not know keeps its own slice, "Unknown category".
14. The folded header shows short texts: "Online · 14:32", "Offline · 3 pending", or a short problem title ("Key problem", "Server
    problem", "Wrong family", "Certificate problem", "Needs https://", "Server busy"); the box keeps the long ones.
15. Going back is one month at a time; a month not on the phone is downloaded on arrival (at most 24 months back, like the history).

**Owner, after the first phone test (2026-12-17):**
16. The rings stay fixed on the screen; only the category list scrolls. (Settled while building: on a short screen the rings shrink
    to at most 45% of the height, so the list keeps room; another month or the other ring starts the list at its top.)
17. A small toggle in the stats header switches between the accounts on the home screen and all accounts. (Settled while building:
    "All" means every account added to the app, because the phone downloads entries of those only; the home card always counts
    the home screen's accounts.) The owner asked for the choice to be **remembered** (stored on the phone, Home by default).

### Q39. Second design review: one wording and one behaviour everywhere
**Asked by the owner (2026-12-22):** review the design of all screens and fix inconsistencies, gaps and flaws.

**Settled while building (change it here if you disagree):**
1. **Unsaved changes.** Back from a changed form (transaction, shortcut, mask) asks "Discard your changes?". An untouched form, or one
   changed back to how it was opened, closes at once. The mask's "Try it" example does not count: it is never saved. On a wide
   screen, replacing the form on the right (Q36.6) now also asks only when something was changed.
2. **Destructive actions** all use one dialog: a question as the title, what happens, and the action in red. New questions:
   removing a server address, removing an account from the app, deleting a mask.
3. **The small line** of a transaction is always date, merchant, account, category (no date under a day header).
4. **No category** is "Uncategorized" (Sure's word). "Unknown category" is only for a category the phone does not know (as Q38.13).
5. **Drafts** show an expense with a minus, like every other list, and what is known of account and category.
6. **Login or key:** a user signed in with email and password reads "login" where a key user reads "key". Key users see no change.
7. **The open status box** leaves out its title when the line above already starts with the same words.
8. **Colours:** a chosen chip and a secondary button use Sure's `surface-inset-hover` grey; a switch that is off uses the secondary
   text grey. Before, both nearly vanished in light mode. The filter count is no longer red: red means a problem.
9. **Large text:** from 1.3 times, the check mark in the type buttons is left out; from 1.5 times, a balance goes under its account name.

**Not taken (ideas for later, ask first):** changing the order of masks (the first that fits is used), tapping a category in the stats
to see its transactions, searching in the category list, dragging server addresses like accounts and shortcuts.

### Q40. One widget you put together yourself
**Asked by the owner (2026-12-23):** rebuild the home-screen widgets: a clearer, more consistent design, and more to configure, e.g.
choose between account balance (one or several), new, drafts and shortcuts.

**Settled while building (change it here if you disagree):**
1. **One widget instead of three kinds.** Every widget can show any mix of balances and buttons (New, Drafts, each shortcut), in your
   order. This replaces Q32.2 ("not yet") and the three separate settings. Android's list offers it in two sizes, "Sure Companion"
   (4 cells) and "Sure Companion, small" (1 cell); that is only the size when added.
2. **One settings screen**, made like the app's own screens: a picture of the widget at its real size on top, then tick and drag. It
   opens when a widget is added, and later from the widget's settings (press and hold it). It says when something does not fit.
3. **The layout follows the size.** One row high: balances left, buttons right. Taller: balances on top as a list, buttons in rows
   under them. What does not fit is left out, the last ones first.
4. **One look.** Sure's colours like the app: a white or near-black card (now fully opaque), black "New" button (white in dark mode),
   shortcuts as a tinted circle with the icon in its colour. This changes Q37.7 (widgets kept filled tiles). Drafts stay grey with none
   and green with their number.
5. **Taps** as before: a balance opens a new transaction with that account, a total or an empty part opens the app.
6. **Widgets that are already on the home screen** keep their place and their choice, and get the new look. The old balance widget is
   no longer offered in Android's list (Android 8 and older still show it).
7. **App lock on:** no balance, as Q21. The widget now says "Hidden" and "The app lock is on" in the place of the balances; its
   buttons keep working.

**Not taken (ask first):** a transparent background, a text size setting, more than one total per widget.
