# Sure Companion: implementation plan

Status: approved 2026-11-12 (all recommendations in `docs/open-questions.md` accepted). Milestones M0 (foundations), M1 (server setup and connect), M2 (accounts with balances), M3 (add a transaction), M4 (offline queue and sync), M5 (history, edit and delete), M6 (categories, tags, merchants, note suggestions), M7 (transfers), M8 (shortcuts) and M9 (settings, app lock, polish) are implemented; see section 14.
Server target: Sure **v0.7.6** (tag `v0.7.6`, commit `605d002`, 2026-10-30).
Everything marked "verified" below was checked in that exact version of the code, not in `main`.
`docs/sure-api-findings.md` was written from a newer `main` commit (`426fefe`). Where they disagree, this file wins.

Open decisions are in `docs/open-questions.md`. Rules for future coding sessions are in `CLAUDE.md`.

---

## 0. Summary in plain words

- The app is a **small notebook that keeps its own copy** of your accounts, categories, tags and this month's
  transactions on the phone. You always write into that notebook first. A separate "sync" step copies new
  and changed entries to the Sure server when it can reach it. This is what "offline-first" means.
- Every entry gets a random id when you save it on the phone. The app sends that id with the transaction.
  If the phone sends the same entry twice (for example after a timeout), Sure recognises the id and does not
  create a duplicate. Sure 0.7.6 supports this (verified).
- Your Sure server runs in Docker with `SELF_HOSTED=true`. In that mode **Sure turns the 100 requests/hour
  limit off** (verified). We still design the app to be frugal, so it also works on a hosted Sure.
- Transfers, editing transactions that are already on the server, and the family setup each have a catch.
  They are all doable, but each needs a decision from you (section 2 and `open-questions.md`).

---

## 1. Answers to your eight questions (verified in Sure v0.7.6)

### 1. Can a transfer between two accounts be created through the API?

**No.** `/api/v1/transfers` is read-only (`index`, `show`). The web app creates transfers with
`Transfer::Creator`, which the API does not expose. Transactions also cannot be given the "transfer" kind
through the API (`kind` is not an accepted field).

**What we can do:** create two ordinary transactions with the same amount and date: an expense on the
"from" account and an income on the "to" account. When Sure next recalculates the accounts, its automatic
transfer matcher (`Family::AutoTransferMatchable#auto_match_transfers!`, run by `Account::Syncer`) pairs them,
because they have opposite amounts, the same currency and dates within 4 days.

The catch: an automatically matched transfer starts as **pending**. Until you confirm it once in the web app,
Sure keeps counting the two halves as a normal expense and a normal income in budgets and reports.
Balances are correct either way. Auto-matching can also be switched off per family. If it is off,
the two halves stay unlinked.

Recommendation: support transfers as two linked halves in a later milestone (M7). The app shows them as
one transfer and edits or deletes both halves together. Each half has its own duplicate-protection id. You
confirm the match in the web app when convenient. Long term, propose a small `POST /api/v1/transfers`
endpoint upstream to the Sure project. See open question Q3.

### 2. Are there endpoints for tags and merchants?

- **Tags: yes.** `GET /tags` returns `id`, `name`, `color`, without paging. Create, update and delete also exist.
- **Merchants: read yes, create awkward.** `GET /merchants` returns `id`, `name`, `type` without paging (the
  family's own merchants plus provider merchants seen on your accounts). There is **no colour and no
  update**. In 0.7.6, `POST /merchants` only accepts a **CSV file upload** with a `name` column, and it
  finds or creates by name (so sending the same name twice is safe).
  Transactions accept `merchant_id` only, not a merchant name.

  Recommendation: pick from existing merchants. If you type a new name, the app creates it with a
  one-line CSV upload before sending the transaction (a separate step in the sync, safe to repeat). If that
  turns out to be fragile, fall back to putting the payee into the transaction's description. See Q7.

### 3. Does the categories response include colour and icon?

**Yes.** `GET /categories` returns `id`, `name`, `color` (hex, for example `#e99537`), `icon` (a **Lucide icon
name** such as `shopping-cart`, not an emoji), `parent` (`id`, `name`), `subcategories_count`, `created_at`,
`updated_at`. It is paged: `per_page` up to 100.
Sure only offers about 150 icon names (`Category.icon_codes`). The app ships a lookup table from those names
to Flutter icons (package `lucide_icons_flutter`). An unknown name falls back to a coloured circle with the
first letter. Categories no longer have an income or expense type (`classification` was removed).

### 4. Can several users of one family each get their own API key? Does the rate limit apply to login tokens?

- **Yes.** API keys belong to a *user*. Each user can create several keys in Settings → API keys (the names must
  be unique among their active keys). Recommendation: one key per phone, named after the phone
  (for example "Pixel 8 – Mum"), with scope `read_write`.
- **The rate limit applies only to API keys, never to login tokens.** `check_api_key_rate_limit` returns early
  unless the request was authenticated with a key (`base_controller.rb`).
- **On your server there is no limit at all.** `ApiRateLimiter.limit` returns `NoopApiRateLimiter` (infinite)
  when `SELF_HOSTED=true`, which the Docker compose example sets. The headers then say `Infinity`, and the
  app must parse that safely.
- **Family catch (important):** accounts in Sure 0.7.6 have an *owner*. Another family member only sees an
  account if it is shared with them, and can only **add** transactions to it if it is shared with
  **"full control"** (`Account.writable_by`). With "read/write" or "read only" sharing, creating a transaction
  fails. Sure then answers with a generic HTTP 500, because the "not found" error is caught by a broad
  rescue in `TransactionsController#create`. The app must show a clear hint for this case.
  The app has no way to find out the share level beforehand: `/accounts` does not report it.

### 5. Can the API return the user's locale, currency and number/date format?

Partly. `GET /family_settings` returns the **family's** `id`, `name`, `currency`, `locale`, `date_format`, `timezone`,
`month_start_day`, `country`, `enabled_currencies` and `id`. There is no per-user locale in the API (the user
record has one, but the login response and the API do not expose it) and no explicit number format.
Recommendation: on first sync, take currency, locale and `month_start_day` from the family settings. Derive
the number format from the locale (German locale gives `12,50 €`), and allow overriding it in the app's
settings. **Use `month_start_day` for "current month"**: if your family's month starts on the 25th,
the history should too.

### 6. Do `/accounts` responses include current balances, and how fresh are they?

**Yes:** `balance`, `balance_cents`, `cash_balance(_cents)`, `currency`, `account_type` (for example `depository`),
`subtype`, `status`, `classification`. Disabled accounts are hidden unless `include_disabled=true`.
The balance is a value Sure **stores** and recalculates in a background job after every change
(`sync_account_later`). Right after you add a transaction, the balance is usually seconds behind. If
Sure's background worker container is not running, it stays behind. The app therefore:
- shows the server balance with "last updated hh:mm",
- shows separately "includes / does not include N entries waiting on this phone",
- re-reads the accounts once more about 10 seconds after an upload, if the app is still open.

### 7. Is there idempotency or a client-generated id for `POST /transactions`?

**Yes, verified in 0.7.6.** Send `transaction[external_id]` (our local UUID) and `transaction[source]`
(we use `sure_companion`). Sure looks for an existing entry with the same `external_id` and `source` *in the same
account*. If it finds one, it returns that entry (HTTP 200) instead of creating a second one (HTTP 201). A
unique database index backs this up, even for two requests at the same moment.
Two catches the design handles (section 6.4):
- The lookup is **per account**. If an upload timed out and you then change the entry's account on the phone,
  a retry to the new account would create a duplicate. So the app **locks** the "attempted" account until
  it knows what happened.
- If a retry finds the existing entry, Sure returns it **unchanged**, even if you edited the entry in the
  meantime. The app compares and, if needed, sends a normal edit afterwards.

### 8. Does v1 need the budget endpoints?

**No.** Your "remaining balance" means the **balance of the selected accounts**, which `/accounts` already
gives. v1 does not call any budget endpoint. The later feature "remaining budget while entering" fits in
without changes to the data model (section 11). Note for later: the budget *list* endpoints leave out the
spent amounts. Only the single-item endpoints include them, and `GET /budget_categories` can even trigger
writes on the server. So when we build it, we read one `GET /budgets/:id` per month and cache it.
See Q1.

### Other verified details that shape the design

| Fact (v0.7.6) | Consequence |
|---|---|
| `PATCH /transactions/:id` cannot change the account. | Moving a synced transaction to another account = delete + create. It gets a new server id. |
| `PATCH` ignores blank `category_id` and `merchant_id`. | A merchant cannot be removed from a synced transaction via the API. The app disables "clear merchant" on synced entries. |
| `PATCH` replaces tags only if `tag_ids` is sent. | Always send the full `tag_ids` list on edit. `[]` clears tags. |
| Sure requires a transaction `name` (`Entry` validation). | The app must always send a name. See section 5.3. |
| Without `currency`, Sure uses the **family** currency, even for a USD account. | Always send the **account's** currency. |
| Without `nature`, the amount sign is taken as given. | Always send a positive amount plus `nature: expense` or `income`. |
| Transaction JSON has `updated_at` of the *transaction* row. Edits to amount, date or name change a different row (the entry). | `updated_at` cannot detect web edits. Conflicts are detected by comparing the fields themselves (section 7). |
| Split transactions: children cannot be edited or deleted, and parents cannot change amount or date. | The app shows split transactions read-only. |
| `POST /transactions/:id/split` exists in v0.7.6 (`Api::V1::SplitsController`). Body `{split: {splits: [{amount, category_id, tag_ids, ...}]}}`. The parts must add up to the parent's amount **exactly**, in the parent's own sign (money out positive, money in **negative**). Refused with 422 when the transaction is pending, excluded, a transfer or already split. The parent becomes `excluded`, the parts get its account, date, currency and (unless one is sent) merchant, **but not its tags**. A repeat answers 422, so the answer to a 422 is `GET .../split`. The list `GET /transactions` shows the parts as ordinary transactions (only the parent has `split_parent: true`). | Split entries (below): the entry is created whole, then split; the parts are sent with the tags; the downloaded parts are left out of the history. Checked against the Sure source at tag v0.7.6 on 2026-11-22. |
| `GET /transactions` filters: `account_ids[]`, `start_date`, `end_date`, `per_page` ≤ 100. Sorted newest first. | One request usually covers a month for the selected accounts. |
| Health check `GET /up` exists (no login, not rate limited). `GET /api/v1/version` does **not** exist in 0.7.6. | Use `/up` to choose between server addresses. |
| Login tokens (`/auth/login`) last 30 days and can be refreshed. In 0.7.6 there is **no page to revoke one phone's login**. Only deactivating the whole user revokes them. | "Revoke the lost phone" works with **API keys**, not with email/password login. See Q2. |

---

## 2. Where I challenge the spec

1. **Editing transactions already on the server**: keep it, but limit it. Allowed: amount, date, category,
   tags, note, merchant (change, not clear), type expense↔income. Changing the account becomes "delete and
   re-create". Split transactions, transfers created in the web app and transactions outside the cached
   period are read-only on the phone. Every edit of a synced transaction first re-reads it from the server
   (one extra request) so we never overwrite a change made in the web app. Without that, the phone would
   silently undo your web edits.
2. **Transfers**: the API cannot create real transfers (question 1). Building them as two halves is
   doable, but it is the most complex entry type. It comes after the basics (M7), and you confirm each one
   once in the web app. If you rarely move cash between cash accounts, consider dropping it from v1 (Q3).
3. **Family with separate users**: this works and is the better choice (each person has their own key,
   name and history). It needs one-time setup in Sure: every cash account must be **shared with full
   control** with each member, and members must have the `member` role (not `guest`). One shared login is
   simpler but loses "who entered what" (Q4).
4. **"Ask me when an account, category or tag was renamed"**: renames are harmless, because the app stores ids, not
   names. Asking would only be noise. Recommendation: ask only when something was **deleted** (or an
   account was disabled). Silently show the new name after a rename (Q6).
5. **Category required for every entry**: fine for expenses and income. Sure itself does not require
   one, and **transfers must not have one**, so the requirement does not apply to transfers.
6. **"Notify me when a sync fails"**: syncing only happens while the app is open (on open and on save). So
   a failure is always seen in the app. A system notification would need background work, which on Android is
   unreliable and adds permissions. v1: a clear red banner that stays until the next successful sync (Q5).
   **Since issue #17** there is an optional background check (Settings, off by default, decision Q24) that sends waiting
   entries every few hours and posts a notification only when something needs the owner. The banner stays as it was.
7. **"Login works like the official app"** and **"revoking its key is enough"** conflict, because email/password
   logins cannot be revoked per phone in 0.7.6. v1 uses API keys. Email/password was added later as an optional second way (Q2, issue #15).
8. **App lock "on every open"**: v1 locks on cold start and every time the app comes back from the
   background, as you asked. A short grace period is a common comfort option; it was added with issue #16 (off by default).

---

## 3. Architecture

### 3.1 Layers (from screen to server)

```
 Screens & widgets (lib/ui)          what you see; no business logic, no HTTP
        │ read/watch
 State objects (lib/state)           ChangeNotifiers: "form state", "sync status", "home list"
        │ call
 Repositories (lib/data/repo)        the app's single source of truth = the local database
        │                 │
 Local DB (lib/data/db)   Sync engine (lib/sync)  ── uses ──> Sure API client (lib/api)
 drift + SQLCipher        one run at a time                  http, auth headers, address choice
```

- **Screens only read from the local database.** They never wait for the network. That is why the app
  opens instantly offline.
- **Only the sync engine talks to the server.** It moves data between the local database and Sure.
- **Money is always integer cents** (`int amountCents` plus a currency code), never floating point. It is
  formatted only at the edge, by one `MoneyFormat` helper that reads the locale setting.

### 3.2 Folder layout (target)

```
lib/
  main.dart                  app start, lock gate, providers
  app/                       theme (dark, calm colours), routes, localisation setup
  l10n/                      app_en.arb (+ later app_de.arb …)   — all UI text lives here
  api/                       copied/adapted from Sure mobile: api_config, auth, client, DTOs
  data/db/                   drift tables, DAOs, migrations, encryption key handling
  data/repo/                 accounts, entries, lookups (categories/tags/merchants), settings, shortcuts
  sync/                      sync engine, address selector, conflict detection, backoff
  domain/                    Money, EntryType, validation rules, note-suggestion ranking
  security/                  app lock (local_auth), secure storage, safe logger
  state/                     ChangeNotifiers used by screens
  ui/                        screens and widgets
test/                        unit + widget tests; fake data only
third_party/sure/            LICENSE copy + NOTICE listing every copied file
```

### 3.3 State management: `provider`

The official app uses `provider` with `ChangeNotifier`. It is simple, well documented, and matches the code
we copy. The database (drift) offers "watch" queries that update the screen automatically when data changes.
We do not need anything heavier.

---

## 4. Copying from Sure's `mobile/` folder (AGPLv3)

### 4.1 Licence and attribution

- Sure is **AGPL-3.0**. Because we copy its code, **this whole app must be AGPL-3.0** too. That is fine for a
  public repo. In M0: add the full licence text as `LICENSE` at the repo root, add `third_party/sure/NOTICE`
  listing each copied file with its source path and Sure commit `605d002`, and give every copied file a header
  comment:
  `// Adapted from we-promise/sure mobile/lib/<path> @ 605d002 (AGPL-3.0). Changes: <short list>.`
- The app's About screen shows "Unofficial companion for Sure. Not affiliated with the Sure project.",
  the licence, and a link to this repo's source. AGPL requires the source to be available to anyone
  you give the APK to. The public repo covers that.

### 4.2 What to copy (from tag `v0.7.6`, `mobile/lib/`)

| Sure file | Lines | Take | Adapt |
|---|---|---|---|
| `services/api_config.dart` | 116 | base URL handling, `getAuthHeaders`, `jsonHeaders` | Replace the single URL with our address list (section 9). Drop custom proxy headers and shared_preferences. |
| `services/auth_service.dart` | 755 | API-key validation; later the email/password + OTP + refresh parts | v1 keeps only API-key mode. Remove SSO, signup and AI calls. Store via our secure storage wrapper. |
| `services/device_service.dart` | 78 | device payload | Only needed when email login is added later. |
| `services/biometric_service.dart` | 50 | whole file | Use our safe logger. |
| `screens/biometric_lock_screen.dart` | 101 | lock UI | Our theme and l10n strings. Remove the logout button, or ask "log out and keep queued entries?" first. |
| `screens/login_screen.dart` | 621 | only the API-key dialog and validation flow | Rewrite the layout. Drop SSO, signup and server field (server setup is its own screen). |
| `models/auth_tokens.dart`, `models/user.dart` | 153 | later, for email login | — |
| `services/log_service.dart` | 155 | the redaction idea | Replace with a stricter logger that never receives payloads (section 10). |
| `theme/sure_tokens.dart` | 171 | Sure's colour, corner and font tokens (issue #101, Q37) | Copied as `lib/app/sure_tokens.dart`. Geist is bundled, so the Inter/Arial fallback and the unused mono font name are dropped. The theme (`lib/app/theme.dart`) is our own. The Geist font files and their `OFL.txt` come from `mobile/assets/fonts/`. |

**M1 note:** nothing from this table was copied in M1 (issue #101 copied `theme/sure_tokens.dart`, see `third_party/sure/NOTICE`). The address handling, the API client and the key check were
written from scratch (they differ a lot: address list, `/up` probing, no redirects). `third_party/sure/NOTICE` stays empty
until a file is really copied.

**Not copied:** the official offline queue (`offline_storage_service`, `sync_service`, `database_helper`). It does
not use `external_id`, stores data unencrypted in sqflite, and has no conflict handling. Ours is designed
from scratch. Also not copied: providers (rewritten small), budgets, chat, Sentry, upgrader.

---

## 5. Local data model

All tables live in one **encrypted** SQLite database (drift + SQLCipher). The database key is 32 random bytes
created on first start and kept in Android's keystore through `flutter_secure_storage`. If the key is lost
(for example, app data cleared), the database cannot be opened and the app starts fresh. That loses only
unsynced entries, so the home screen always shows how many are waiting.

### 5.1 Cached server data ("lookups")

| Table | Columns (main) | Notes |
|---|---|---|
| `family_settings` | `family_id`, currency, locale, date_format, timezone, month_start_day, fetched_at | One row. `family_id` is also used to detect "wrong server". |
| `accounts` | `id`, name, account_type, subtype, currency, classification, status, balance_cents, cash_balance_cents, fetched_at, **`selected`**, **`show_on_home`**, **`sort_order`**, `gone_on_server_at` | `selected` ("added to the app"), `show_on_home` and `sort_order` are your personal choices, local to this phone. **Since issue #42 (schema version 9):** `selected` means the account is added to the app (the entry form, transfers, shortcuts, the history filter and the downloads use it); `show_on_home` (default true) says whether it is also listed on the home screen and the home-screen widget. A phone that upgrades keeps every chosen account on the home screen. Removing an account and adding it again puts it back on the home screen. |
| `categories` | `id`, name, color, icon, parent_id, parent_name, fetched_at, `gone_on_server_at` | Rows that disappear from the server are flagged, not deleted, while something still uses them. |
| `tags` | `id`, name, color, fetched_at, `gone_on_server_at` | |
| `merchants` | `id`, name, type, fetched_at, `gone_on_server_at` | |
| `budgets` | `period_start`, `category_id`, `parent_id`, currency, `available_cents`, fetched_at | Issue #18 (schema v7): what is left of the household budget's categories for the current month. Replaced as a whole after each month download. |

### 5.2 Entries (yours and the server's in one table)

One row per transaction, whether it was typed on this phone or downloaded from the server.

| Column | Meaning |
|---|---|
| `local_id` (UUID, key) | Created on the phone. For phone-made entries it is also the `external_id` sent to Sure. |
| `server_id` | Sure's transaction id once known. |
| `external_id` | Empty for almost every entry (then the create carries `local_id`). Set to a fresh UUID only when a synced entry is **moved to another account** (delete + create, rule 6.4.3): the new transaction needs its own id. *(Added in schema version 3, M5.)* |
| `type` | `expense` / `income` / `transfer_out` / `transfer_in` |
| `transfer_group_id` | Links the two halves of a transfer made on the phone (M7). Each half is an ordinary row with its own `local_id` / `external_id`; `type` is `transfer_out` on the account the money leaves and `transfer_in` on the one it arrives in. A half has no category, merchant or tags. Transfers made in the web app are NOT given a group id: they stay plain read-only expense / income rows. |
| `account_id`, `amount_cents` (always positive), `currency`, `date` (calendar date, no time) | |
| `category_id`, `merchant_id`, `tag_ids` (JSON list), `name`, `notes` | `name` is Sure's visible description (section 5.3). |
| `new_merchant_name` | A merchant the user typed that the server does not have yet. The sync makes it first (6.2 step 4), then writes the id to `merchant_id` and clears this. *(Added in schema version 4, M6.)* |
| `origin` | `phone` or `server` (downloaded) |
| `sync_state` | `synced`, `pending_create`, `pending_update`, `pending_delete`, `needs_attention` |
| `attempt` | `none`, `in_flight`, `unknown` (a request was sent but we do not know if it arrived) |
| `attempted_account_id` | Account used in the last create attempt. Locked while `attempt = unknown` (section 6.4). |
| `base_snapshot` (JSON) | The server version we last saw. Used to detect web edits (section 7). |
| `unsynced_since` | When this row first differed from the server. Drives "unsynced for 2 h 14 min". |
| `attempt_count`, `last_attempt_at`, `next_attempt_at`, `last_error` (code only) | Retry bookkeeping. Since M4: `attempt_count` = server errors (HTTP 5xx) in a row (see 6.3), `last_attempt_at` = when the last send started, `next_attempt_at` stays empty (the in-session retries are timers in memory). |
| `read_only_reason` | `split`, `web_transfer`, … or null. |
| `kind`, `excluded` | Sure's `kind` (`standard`, `funds_movement`, `cc_payment`, `loan_payment`, `one_time`, `investment_contribution`, or null before the server described the entry) and its `excluded` mark, as last downloaded. Only the monthly stats read them, to count the way Sure's reports do. *(Added in schema version 14, issue #106; rows stored before are filled by the next download, whose first run of each session also reads the older months again.)* |
| `created_at`, `updated_at` (phone clock) | |

Why one table with a state, instead of a list of "operations"? If you edit an entry three times offline,
the app sends **one** final version, not three requests. If you create and then delete an entry before it
ever left the phone, **nothing** is sent. The sync engine looks at each row's state and decides what to do.

### 5.3 What goes into Sure's fields

| App field | Sure field | Rule |
|---|---|---|
| Description (called "Note" before issue #101) | `name` (the description shown in Sure's lists) | If the description is empty: merchant name, else category name. Sure requires a name. |
| — | `notes` | Not used in v1 (kept unchanged on edit). See Q8. |
| Merchant | `merchant_id` | |
| Type | `nature` | `expense` or `income`; amount always positive. |
| Account currency | `currency` | Always sent explicitly. |
| `local_id` | `external_id`, with `source = "sure_companion"` | Duplicate protection. |

### 5.4 Local-only tables

| Table | Purpose |
|---|---|
| `settings` | Key/value: server addresses, category sort mode, number-format override (`number_format`, an `intl` locale, no row = same as Sure), lock on/off (`app_lock` = `on`, no row = off; **since M9**), last sync time, last error. **M1** kept the server addresses, the "allow unencrypted" switch, the last working address and the family id/name in the Keystore-backed secure storage. **Since M2** they are in this table (keys `server_addresses`, `last_working_address`, `family_id`, `family_name`; `allow_unencrypted` existed until the HTTPS-only change and is deleted on the next save; **since then** also `server_certificates`, the trusted certificate fingerprint per address, see 9.2). The first start after the update imports the old secure-storage entries once and deletes them. Only the API key and the database key stay in secure storage. |
| `shortcuts` | **Since M8 (schema versions 5 and 6):** `id` (UUID), `label`, `position`, `type` (`expense`, `income` or `transfer_out` for a transfer), `account_id` (for a transfer: the account the money leaves), `to_account_id` (transfer only), `category_id`, `merchant_id`, `new_merchant_name`, `note`, `amount_cents` + `currency` (an optional amount in the currency of the account it was typed for; integer minor units, never a double), `tag_ids` (JSON list), `created_at`, `updated_at`. Only `label` and `type` are always set; the rest is optional (what is empty is not prefilled). A transfer shortcut has no category, merchant or tags. Local to the phone, never sent to Sure. The ids are not checked by the database: a shortcut whose account, category, merchant or tag is gone on the server is flagged on screen and keeps its id until the user replaces or removes it. |
| `note_history` | text, use_count, last_used_at. Fed by the notes you type (not a name that is only the category's or merchant's name) and by the 90-day read. |
| `category_usage` | category_id, use_count_90d. **Since M6:** not recomputed from `entries` (the phone only keeps the current month). It is replaced by the 90-day read (6.2 step 6) and raised by one for every entry saved on the phone (in the same database transaction as the entry). |
| `diagnostics` | **Since issue #22 (schema version 8):** the last 200 **sanitised** events (section 10), so "Copy diagnostics" still has them after Android killed the app. Columns are exactly the fields of the safe logger's `LogEntry`: `id` (order of writing), `time`, `event` (the `LogEvent` name), `method`, `path_template`, `status_code`, `count`, `duration_ms`, `error_type`. No free text, so nothing private can be stored. `DiagnosticsPersister` writes in batches (5 s after the first new event, and when the app goes to the background), asynchronously and never blocking the UI; a failed write is retried with the next one and logs nothing. At app start the saved events are loaded into the logger, in front of the new run's. Rows beyond 200 (oldest first) are deleted in the same transaction as the write. **Since issue #96:** "Copy diagnostics" first calls `DiagnosticsPersister.refresh()`, which writes what waits and reads the whole table back into the logger (in time order). The background check (issue #17) runs in another process and saves its events here after the app started; the in-memory list alone never showed them until the app was restarted. |

---

## 6. Sync flow, step by step

### 6.1 When does sync run?

- On app start and when the app comes back to the foreground (at most once per 60 s).
- Right after you save, edit or delete an entry.
- When you pull down on the home or history screen (manual).
- **Never in the background** in v1 (Q5), **unless** the owner switched on the optional background check (issue #17, decision Q24,
  section "Background check" after M10). That check sends only (no month download) and never runs while the app is sending.
- Only **one sync at a time**. A trigger during a running sync sets a "run again when done" flag.

### 6.2 The run

1. **Pick the server address** (section 9). If none answers: stop, set status "Server not reachable".
   Nothing is lost.
2. **Refresh lookups if older than 24 h** (or on manual pull): `family_settings`, `categories` (paged),
   `tags`, `merchants`. If the `family_id` differs from the stored one: stop and ask ("This address points to
   a different Sure family"). This protects against a wrong address.
3. **Check references of waiting entries.** Any waiting entry whose account, category, tag or merchant is now
   gone on the server → `needs_attention`, with a "pick a replacement" prompt. It is not sent.
   *(M4: the accounts and categories are downloaded by the connection check before this step, so that step 3 sees fresh data. An account or category that the phone does not know at all counts as gone, which also holds back entries of an old family after a confirmed family switch, rule 7.)*
4. **Upload waiting entries**, oldest first, one at a time:
   - `pending_create` → (if a new merchant is needed, create it first: section 1 question 2, Q7) → `POST /transactions`
     with `external_id`. On 201/200: store `server_id` and `base_snapshot`, set `synced`. If the server
     returned an existing entry (200) that differs from the phone version, set `pending_update` and continue.
   - `pending_update` → `GET /transactions/:id` → compare with `base_snapshot` (section 7) → if unchanged,
     `PATCH` with the full set of fields; if changed, `needs_attention` (conflict).
   - `pending_delete` → `GET /transactions/:id` → 404 means already gone (done) → unchanged means `DELETE` →
     changed means `needs_attention` ("it was edited in the web app, delete anyway?").
   - Transfers: both halves are uploaded in one step, the out-half first. *(M7: they are two ordinary entries in the
     queue. The out-half is first because the queue sorts it before the in-half when both were saved in the same
     second. The in-half is **held back** while the out-half was not sent in this run or needs the user: so a problem can
     never leave only the receiving half on the server, which would show money in an account that never left the other.
     This also holds for changes and deletes.)* If one half fails, the group stays
     pending and the next run retries only the missing half. This is safe because each half has its own
     `external_id`.
5. **Download**: `GET /accounts` (balances), then `GET /transactions?account_ids[]=…&start_date=<month
   start>&end_date=<month end>&per_page=100` (more pages only if needed). Merge: rows the phone has not
   changed are overwritten by the server version. Rows with local changes keep the phone version. Rows that
   vanished from the server in that window, and that the phone did not change, are deleted locally.
6. **Finish**: store last-sync time, clear the error banner if everything went well. *(Category usage and note
   history are not recomputed here. Since M6 they come from the 90-day read, which runs with the lookups of step 2, see
   M6 below.)* If something was uploaded, schedule one extra `GET /accounts` after
   about 10 s (balances catch up, section 1 Q6).

### 6.3 Errors and retries

| What happened | Meaning | What the app does |
|---|---|---|
| No connection, DNS failure, timeout | network | Entry stays pending. `attempt=unknown` if the request may have been sent. Retry later in the same session (10 s, 30 s, 2 min), then wait for the next trigger. |
| HTTP 5xx | server problem (or missing "full control" share, Q4) | Entry stays pending, `attempt=unknown`. At most 3 tries per entry per day: after the 3rd server error in a row (each within 24 h of the previous try; any other result in between, such as no connection, starts the count again), `needs_attention` with the hint "check the account is shared with full control", and the account stays locked. The user can tap "try this entry again". **Since M4:** server errors are retried only at the next trigger (open, resume, save, pull, "try now"), not by the 10 s / 30 s / 2 min timer, so a short server restart cannot use up all three tries. A server error for one account does not stop entries of other accounts. |
| HTTP 401 | key revoked or wrong | Stop sync, show "Your key no longer works. Enter a new one." **Keep every queued entry.** |
| HTTP 403 `insufficient_scope` | key is read-only | Same, with "the key needs read_write". |
| HTTP 404 on update/delete | deleted in web | Update: ask ("re-create as new, or discard?"). Delete: done. |
| HTTP 422 | Sure rejected the data | `needs_attention` with Sure's error codes (shown, not logged with content). |
| HTTP 429 | rate limited (hosted Sure only) | Stop until `Retry-After`. Show "Server busy until hh:mm". |

Timeouts: connect 5 s, whole request 20 s. All waiting is cancelled when the app goes to the background.
Waiting entries stay safely in the database.

### 6.4 Never lose, never duplicate: the rules

1. **Saving is local first.** The entry is written to the database in one transaction **before** the
   screen says "Saved". A crash after that cannot lose it.
2. **Every create carries `external_id = local_id`.** Retrying is always safe.
3. **Uncertain creates lock their account.** While `attempt = unknown`, the next create attempt goes to
   `attempted_account_id`, even if you changed the account on the phone. Once the server confirms the id,
   the account change is applied as "delete on old account + create on new one" (a fresh `external_id`
   for the new one).
4. **Deleting an uncertain create** first re-sends the create (it returns the existing entry if it
   arrived), then deletes it by its server id. This avoids a "ghost" entry on the server.
5. **Deleting a never-sent entry** just removes it locally.
6. **Nothing is ever dropped silently.** A problem becomes `needs_attention`, which is visible on the home
   screen until you resolve it.
7. **Logging out** asks first if entries are waiting, and offers "sync now" or "keep them for after the new
   login". The queue belongs to a `family_id`. After logging in to a different family, old entries are only
   sent after you confirm. *(M4 holds old entries back by the reference check in 6.2 step 3, because their accounts do
   not exist in the new family; the dialog on logout and the explicit "send anyway" come with M9.)*

### 6.5 Edit and delete: the full matrix

| Entry state | Edit | Delete |
|---|---|---|
| Waiting, never sent | change locally, still `pending_create` | remove locally |
| Waiting, send result unknown | change locally; account locked until resolved (rule 3) | resolve, then delete (rule 4) |
| Synced, made on phone or web | `pending_update` → conflict check → PATCH; account change = delete + create | `pending_delete` → conflict check → DELETE |
| Synced, edited again before upload | merged into one pending update | becomes `pending_delete` (the edit is dropped) |
| Split made on the phone, not sent yet | change locally (also the parts); stays waiting until the split is sent | as "never sent" or "synced" above |
| Split, web transfer, outside cached month | read-only, with a short reason | read-only |
| Transfer made on phone | edit both halves together; **every** change of a half = delete that half + create a new one (never a PATCH); a half that did not change is left alone | delete both halves, also after Sure matched the pair |

---

## 7. Conflicts with web-app changes

Sure has no "only update if unchanged" feature, and `updated_at` misses edits to amount, date and name
(section 1). So, **before** every PATCH or DELETE, the app reads the transaction (`GET /transactions/:id`)
and compares the fields it cares about (amount, date, account, name, category, merchant, tags) with
`base_snapshot`.

- **Same** → nobody changed it in the web app → send our change.
- **Different** → show a small screen with both versions side by side: "Keep phone version" (send ours),
  "Keep server version" (drop ours), or "Edit" (start from the server version).
- **404** → it was deleted in the web app → "Re-create it?" or "Discard".

This costs one extra request per edit. That is negligible.
Web edits to transactions that the phone did **not** change simply arrive with the next download (server wins).

---

## 8. Request budget and caching

Even though your server has no limit, the app stays well below the hosted limit (100/h per key):

| Action | Requests | Typical per day per person |
|---|---|---|
| App open / resume sync (accounts + month transactions) | 2 (+1 per extra page of 100) | 5 opens → 10 |
| Save a new entry (POST + accounts refresh later) | 2 | 6 entries → 12 |
| Edit / delete a synced entry (GET + PATCH/DELETE) | 2 | 2 → 4 |
| Lookups once a day (family settings, categories, tags, merchants) | 4–5 | 5 |
| 90-day read for note suggestions and category frequency (first download, then at most once a week) | ≤ 5 each | ≈ 5 per week |
| **Total** | | **≈ 30–35 per day; busiest hour ≈ 10–15** |

Caching rules: lookups 24 h (or pull-to-refresh); balances on every sync; resume-sync at most every 60 s.
The client reads `X-RateLimit-Remaining` (accepting `Infinity`). Below 20, it skips optional downloads and
only uploads.

---

## 9. Server addresses: HTTPS on the home network

**Changed on 2026-11-20 (Q9 revised):** Tailscale and plain `http://` were dropped. The app talks only HTTPS, and
the home server is trusted by its own certificate's fingerprint. Server setup: `docs/lan-https-setup.md`.

### 9.1 How the app chooses

- Settings hold up to three addresses, in your preferred order, normally just one: `https://192.168.1.20` (the
  home server's fixed LAN address, behind Caddy).
- At the start of each sync, the app tries the **last address that worked first**, then the others. The test is
  `GET /up` (Sure's health check: no key is sent, it is not counted, 3 s timeout). The first one that answers is used
  for the whole run. If a request fails mid-run with a network error, it re-chooses once.
- Sync happens only where the server can be reached (in practice the home Wi-Fi). Away from home the app is
  offline and entries wait (offline-first).
- The home screen shows which address is in use ("Using your home server" / "Using your secure address").

### 9.2 HTTPS only, and the home server's own certificate

- **Only `https://` addresses are accepted.** `http://` is refused everywhere: on the Wi-Fi it would send the API
  key and amounts readable by anyone on that network. Android's network security config also blocks cleartext.
  An `http://` address saved by an older version stays in the list, marked "not used", and is never contacted.
- **The home server** runs Caddy in front of Sure with a self-made 10-year certificate for its LAN IP. Android does not
  know that certificate, so the app trusts it **by its SHA-256 fingerprint** ("pinning"):
  1. "Test" next to the address finds a certificate the app does not trust and shows its fingerprint, four lines of
     eight pairs, written like `openssl x509 -noout -fingerprint -sha256` writes it.
  2. The user compares it with the fingerprint noted at server setup and taps "Trust". Nothing (no key, no
     password) is sent to an address before its certificate is trusted.
  3. From then on, that address trusts **only** this certificate: the connection uses no certificate authority at
     all, and accepts the server certificate only if its fingerprint is exactly the trusted one
     (`lib/api/server_transport.dart`). The address written inside the certificate and its expiry do not matter;
     the fingerprint decides.
- **Certificate changed** (new certificate on the server, or another device pretending to be the server, for
  example at the same `192.168.x.x` address on another Wi-Fi): the app refuses to connect, sends nothing, and the
  home screen says "Server certificate not trusted" (with "changed" wording). "Test" shows the new fingerprint with
  a warning; the user trusts it only if they made a new certificate.
- An address without a trusted fingerprint uses the phone's usual certificate authorities, so a server with a public
  certificate (for example a hosted Sure) works with no extra step.
- The trusted fingerprints are stored in the encrypted database (`settings` key `server_certificates`, one per
  address). Removing an address forgets its fingerprint, so adding it again asks again.

---

## 10. Security

- **Secrets storage:** API key (or, with an email and password login, the access and refresh token) and database key live only in `flutter_secure_storage` (Android Keystore). The email and the password are never stored.
  Never in the database, settings or logs. The plugin's default `resetOnError: true` would **wipe** the stored secrets
  when the Keystore reports an error (which would make the encrypted database unreadable from M2 on), so the app sets
  `resetOnError: false`: an error is shown ("secure storage cannot be read, try again") and nothing is deleted.
- **Encrypted database:** SQLCipher (section 5). The app applies the key with `PRAGMA key` and then checks that SQLCipher is really loaded (`PRAGMA cipher_version`). If it is not, it refuses to open the database instead of writing a plain file. A test proves the file on disk has no readable header or text. `android:allowBackup="false"`, so Google backups do not copy the data.
- **App lock:** setting `Off` / `On` (and, since issue #16, "ask again: every time / after 1 minute / after 5 minutes"). Uses `local_auth` with the device PIN as fallback (like the official app).
  It locks on cold start and whenever the app returns from the background. While locked, the app switcher shows a
  blank screen (`FLAG_SECURE` only while the lock is on). In plain words: the lock is a door in front of the app.
  The data underneath is encrypted with a key Android protects, but the lock itself is not that key.
  Three safety rules (M9): the lock **fails closed** (an error never opens the app), it can only be **switched on after one
  successful unlock** (so a broken prompt cannot lock the owner out), and on a phone **without any screen lock** the app opens
  and says so (nobody can be asked, and whoever holds such a phone can open everything anyway).
- **Lost phone:** revoke that phone's API key in Sure (Settings → API keys). The app then gets 401 and stops. (A phone signed in with email and
  password cannot be revoked on its own in Sure 0.7.6; only deactivating the whole user does it. The sign-in screen says so.)
  Data on the phone stays encrypted behind the phone's own screen lock.
- **Logging rules** (also in `CLAUDE.md`): never log amounts, balances, tokens, API keys, account, category,
  merchant or tag names, notes, server addresses or emails. Only event codes, HTTP method, a path *template*
  (`/transactions/:id`), status codes, counts and durations. No `print`/`debugPrint` (lint `avoid_print`).
  No crash-reporting or analytics SDKs. A "Copy diagnostics" button in settings shares the last 200
  sanitised events, for bug reports. **Since issue #97 (decision Q34, confirmed by the owner 2026-12-17):** an `uiError` or `platformError` line also
  names the first two places in the app's own code that the error went through, as `file.dart:123` (`error=_TypeError@home_screen.dart:123>sync_controller.dart:45`).
  A file name and a line number are code, not data; the message, the arguments and every other part of the stack trace are never read.
  **Since 2026-12-17 (Q34 point 4):** when no place in the app's own code is in the trace, the line names the first two places in Flutter's
  or a package's code instead (`error=_TypeError@flutter/widgets:framework.dart:5512>provider:consumer.dart:180`; for Flutter its part, such
  as `widgets` or `rendering`, for other packages the package name).
- **Public repo hygiene:** `.gitignore` covers `*.jks`, `*.keystore`, `key.properties`, `.env*`. Test data is invented.
  No real server addresses, emails or amounts in code, tests, issues or screenshots.
- **Release signing** (see 12.3): one private signing key, stored as GitHub secrets, set up **before the first build
  you keep data in**.

---

## 11. Hooks for "later" (kept minimal)

- **Remaining budget while entering** (built, issue #18, decision Q23): a `budgets` cache table filled by
  `BudgetsSync` (`GET /budgets` to find the household budget of the current month, `GET /budgets/:id` for the lines;
  never `/budget_categories`) after each month download, shown as "€X left in Groceries" under the category field.
  Not yet checked against a real Sure.
- **Deeper history** (built, issue #19, decision Q22): "Load one older month" on the history screen downloads one month
  per tap (`TransactionsSync.runOlder`), stored view-only (`read_only_reason = older`). **Since issue #70 (Q31)** the
  older months are kept for good (`settings` key `history_kept_from`) and read again by the first download of each
  session and by every pull down (`TransactionsSync.refreshOlderMonths`); nothing is dropped any more.
- **More languages / currencies / formats**: all text in ARB files from M0 on. All money goes through `Money` +
  `MoneyFormat`, and the locale comes from settings (default: family locale).
- **Email/password login** (built, issue #15): the "key" the whole app passes around is one string; `ApiCredential` (`lib/api/api_credential.dart`)
  turns it into the right header, so the sync code did not change. See section 14, "Email and password login".

---

## 12. Packages, toolchain and workflow

### 12.1 Packages (exact versions pinned in `pubspec.yaml`, lockfile committed)

| Package | Why |
|---|---|
| `http` 1.6.0 | Simple HTTP client, same as the copied Sure code. `package:http/testing.dart` gives a fake server for tests. |
| `provider` 6.1.5+1 | Small, standard state management, same as Sure. |
| `flutter_secure_storage` 11.2.0 | Keystore-backed storage for the API key and database key. |
| `drift` 2.35.4 + `drift_dev` 2.35.3 + `build_runner` 2.17.1 (dev) | Typed SQLite with migrations. The generated code (`lib/data/db/app_database.g.dart`) is committed, so CI does not run `build_runner`. |
| `sqlite3` 3.9.1 with `hooks: user_defines: sqlite3: source: sqlcipher` in `pubspec.yaml` | Database encryption (decided in M2). `sqlcipher_flutter_libs` is end-of-life; the `sqlite3` 3.x build hook now ships the SQLCipher build. The hook downloads a prebuilt, hash-checked binary from the package's GitHub releases at build time. |
| `path_provider` 2.1.6, `path` 1.9.1 | Where to put the database file (the app's private folder). |
| `local_auth` 3.0.2 | Biometric / PIN lock (added in M9; MainActivity became `FlutterFragmentActivity`, the launch themes AppCompat, and the manifest declares `USE_BIOMETRIC`). |
| `intl` + `flutter_localizations` | Number, date and currency formatting; translations via ARB files. |
| `uuid` | Local ids = `external_id`. |
| `lucide_icons_flutter` 4.0.1 | The same icon set Sure uses for categories (added in M6). |
| `package_info_plus` | Version shown in About and diagnostics. |
| `workmanager` 0.10.10 | **Issue #17.** Android's WorkManager runs the optional background check every few hours, even when the app is closed. Only the Android part is used; no manifest change. All code that touches it is in `lib/background/`. |
| `flutter_local_notifications` 22.3.3 | **Issue #17.** Shows the one "entries not sent" notification. It needs Java library desugaring in `android/app/build.gradle.kts`, the `POST_NOTIFICATIONS` permission, and a small icon plus a resource keep rule. It also pulls in `timezone` and the Linux/Windows/web implementations, which the app never uses. **Why not 23.x:** 23.0.x needs `androidx.core` 1.19, which needs Android Gradle plugin 9.1 and `compileSdk` 37; this project is on plugin 8.11.1 and `compileSdk` 36 (the first CI build failed on exactly that), and CLAUDE.md forbids upgrading the Android plugin as a side effect. 22.3.3 is the newest version built for `compileSdk` 36. Move to 23.x together with a planned Android plugin upgrade. All code that touches it is in `lib/background/`. |
| `flutter_lints` (dev) | Code checks; plus `avoid_print`. |

Deliberately **not** used: `shared_preferences` (settings live in the encrypted DB), `connectivity_plus` (we
just try the server), `sentry`/analytics (privacy). (`workmanager` and notifications were left out of v1 and added for issue #17.)

### 12.2 One pinned Flutter version

Recommendation: **Flutter 3.47.9 (Dart 3.13.7)**, the latest patch of the previous stable line. 3.50.0 came out
on 2026-11-11, one day ago. A brand-new x.0 often gets fixes in the following weeks, and plugins catch up. We move
to 3.50.x on purpose later, in its own small step.
- `pubspec.yaml`: `environment: { sdk: ">=3.13.0 <4.0.0", flutter: "3.47.9" }`.
- Workflow: the script `tool/install_flutter.sh` reads the version from `pubspec.yaml` and clones that Flutter tag, so the
  version is written in one place only. The same script is used in the sandbox and by the cloud environment setup.
  (Changed in M0: this replaces `subosito/flutter-action`, so the workflow uses **no third-party action** at all and there is
  no commit SHA to look up or keep updated.)
- Sandbox: every session checks `flutter --version`. If it is not 3.47.9, it installs that version
  (`git clone --depth 1 -b 3.47.9 https://github.com/flutter/flutter.git`) before running analyze or tests.

### 12.3 Workflow changes (M0)

1. **Remove the deprecation warnings:** move to the current majors that run on Node 24 (on 2026-11-12 these are
   `actions/checkout@v7`, `actions/setup-java@v6`, `actions/upload-artifact@v7`). Flutter itself is installed by
   `tool/install_flutter.sh` (see 12.2), so no third-party action is used. If one is added later, pin it to a commit SHA.
   Keep Java 17 (Temurin) unless the Android build asks for 21.
2. **Build on every branch push** (not only `main`), plus manual runs, so each milestone can be tested before merging.
   Cancel older runs of the same branch.
3. **Two jobs:** `check` (`flutter analyze`, `flutter test`) must pass before `build`.
4. **Release APK, signed with your own key.** This is important. Today's debug APK is signed with a throw-away
   key that GitHub creates fresh for every run. Android refuses to install an update signed with a different
   key, so you must uninstall first, and **uninstalling deletes waiting entries**. From M0 on:
   - Secrets: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.
   - `android/app/build.gradle.kts` reads them from environment variables. If they are missing (for example a
     fork), it builds an unsigned debug APK named `…-UNSIGNED-debug` and prints a warning.
   - `--build-number=${{ github.run_number }}`, so every build is an installable update.
   - Artifact name `sure-companion-<version>-<run>`, kept 2 days (Actions storage on the free plan), with a `.sha256` file
     next to the APK. `permissions: contents: read`.
   - **Releases (added before the first public release):** pushing a tag `v<version>` runs the same workflow, which then
     refuses to build unless the tag equals `v` + the `pubspec.yaml` version and all four signing secrets exist, and a third job
     `release` (the only one with `contents: write`) makes a **draft** GitHub release with the APK, its SHA-256 and the signing
     certificate's SHA-256 in the notes, followed by the version's section of `CHANGELOG.md` (a tag without such a section stops the
     build early). The owner publishes the draft by hand. GitHub does not apply the docs-only `paths-ignore` to tag pushes. Kept in
     this workflow on purpose: the build number is this workflow's run counter, so a release always installs over an earlier
     test build. Steps for a release: raise `version:` in `pubspec.yaml` and move the "Unreleased" notes of `CHANGELOG.md` under
     `## [<version>]` (merged to `main`), then tag that commit on `main` and push the tag.
   - **Release from the browser (the owner has no local git):** "Run workflow" on `main` with the box **Make a release** does the
     same without a tag. It refuses other branches and a version whose tag exists; the draft gets `--target <built commit>`, and
     GitHub makes the tag on that commit when the draft is published. That tag push starts one more run, which sees the published
     release and only builds. A release run has its own concurrency group, so a push to `main` does not cancel it. The release job
     also refuses when a release or draft of the version exists already.
5. **Your one-time key setup** (on your laptop, with Docker, which you already have; nothing secret goes through the cloud session):
   ```
   docker run --rm -it -v "$PWD":/out eclipse-temurin:17 \
     keytool -genkeypair -v -keystore /out/sure-companion.jks -alias surecompanion \
     -keyalg RSA -keysize 4096 -validity 10000
   base64 -w0 sure-companion.jks > sure-companion.jks.b64
   ```
   Then in GitHub: repo → Settings → Secrets and variables → Actions → add the four secrets (paste the `.b64`
   content into `ANDROID_KEYSTORE_BASE64`). **Back up the `.jks` file and both passwords in your password
   manager.** Without them you can never update the installed app again. Delete the `.b64` file afterwards.
6. **Built (issue #23):** a separate workflow, `.github/workflows/contract-tests.yml`, starts Sure in Docker on the GitHub
   runner (`tool/contract/compose.yml`: web, Postgres 16, Redis 7; no worker) and runs `test/contract/` with the app's real
   `SureApiClient` against it. The image tag is pinned (`SURE_IMAGE_TAG`, default `0.7.6`: the image tag has no `v`; `v0.7.6` is the git tag only); a manual run can pick another tag, which
   is how to check a newer Sure before upgrading the server. `tool/contract/seed.rb` creates invented data through `rails runner`
   (a family, an admin user, one EUR checking account, one category, one `read_write` API key) and prints the key; the workflow masks
   it and passes it to the tests in environment variables. The tests are skipped when those variables are missing, so a normal
   `flutter test` never touches a server. They check: `/up`, a wrong key (401), family settings, accounts and categories, tags and
   merchants lists, create expense and income (amount as text, `nature`, `source`, `external_id`), the same `external_id` twice (HTTP
   200, same transaction), patch, read back, delete and 404, and the "source needs external_id" 422. The app only talks plain http to a
   private address, so the tests use the container's address on Docker's network (not 127.0.0.1). It runs when `lib/api/`,
   `test/contract/` or `tool/contract/` change, not on every push, and it is not a required check for the APK.
   **Verified in CI** (the sandbox has no Docker): the first run failed on the image tag (`v0.7.6` does not exist, the tag is `0.7.6`); after that fix all 10 tests passed against a real Sure 0.7.6, and the seed script worked unchanged. Not covered yet: shares with full control, merchant create from CSV, transfers.

### 12.4 Final package name

Recommendation: **`io.github.botrops1.surecompanion`** (Dart package `sure_companion`, app label "Sure Companion").
A reverse domain you actually control (your GitHub Pages domain) avoids clashes with anyone else, keeps
personal names out of a community-shared app, and does not look like an official Sure app. It must be set in M0, because Android treats a different package name as a different app (Q10).

---

## 13. Screens

1. **Welcome / server setup**: add the server's `https://` address, test it ("reachable ✓"; for the home server
   first compare and trust its certificate, see 9.2).
2. **Connect**: paste the API key (with a short guide: Sure → Settings → API keys → New → `read_write`, name it after the phone). Validated with `GET /family_settings`.
3. **Home** (changed by issues #29, #41 and #46), from the top: one status line, folded, in the form
   "icon Online/Offline, updated 14:32[, N pending]" (the date is added when the check was not today; "pending" counts
   waiting entries plus those that need the user). **Since issue #87, while all is well (green) the line is shorter:**
   "Online · 14:32" or "Online · N waiting · 14:32" (only the date when the check was not today); the long form is kept
   for offline and for every problem. Three looks: **green** online; **grey** offline with nothing pending;
   **red** offline with pending entries, and **red also while online** when an entry needs the user or the last try to send
   one failed (a problem must not hide behind a folded green line; decision Q5, issue #46). A problem such as a revoked key
   shows its short title in red instead. A tap expands the line **in place** into a box of the same colour with the full
   status (family, current address, last check, **when the balances were last downloaded**, the fix-it button, "Check
   again") **and, since #46, the queue**: how many entries wait or need the user, "Oldest entry: unsynced for ...", the
   reason nothing is sent (said once: the connection text of the box, or "the last try did not work"), "Nothing is lost ...",
   "Show list" (the waiting-and-problems screen) and "Try now". The queue part is only there while something is pending. A
   second tap folds the box again (before #41 this was a bottom sheet; before #46 the queue was a separate red/amber
   "N waiting" card under the line, which is gone). **Since issue #106** the folded line is a short chip in the header, between the app name and the
   settings gear ("Online · 14:32", "Offline · 3 pending", or a short problem title such as "Key problem"); open, the box is the
   first card of the home screen, above the monthly stats card, with the long line as its first row (a tap there folds it too). Then the **drafts** (only while there are any; decision Q25), the shortcut chips, the chosen accounts **grouped by
   currency** (one card per currency: its accounts in the user's order, then the total of that currency; a card with one account has no total line, issue #86), and last
   **"Recent transactions"** (issue #88, replaced the "Transaction history" card; "Recent entries" before issue #101): the last 4 entries of the accounts listed on the home screen,
   the same rows as in the history with their date (tap opens the entry, no swipe), and "See all", which opens the history with no filter.
   Big "+ New transaction" button ("+ New entry" before issue #101) that shrinks to "+" once the list is scrolled (issue #88). Tap an account → new entry for that account.
4. **Entry form** (new/edit): type (expense default / income / transfer), amount with numeric keypad,
   account (default: last used), category, date (today; quick "yesterday"), merchant, description (called "note" before issue #101)
   with 3 suggestions, tags. Save.
   A new entry also has a quiet "Save as draft" under Save; a draft opened from home can be finished, kept or deleted (Q25).
5. **Category picker**: coloured icon tiles, subcategories under parents, sorted by use (or by name, setting).
6. **Merchant picker** and **Tag picker** (multi-select chips with tag colours).
7. **Transactions** (named "History" before issue #29, "Transaction history" before issue #101): current **calendar** month (since issue #88; it was the family's month; budgets
   keep the family's month), titled by its months ("November 2026"), grouped by day with headers "Today", "Yesterday", then "Mon 16.11."
   (issue #88). **Since issue #101 in Sure's style:** each day is a grey rounded box with the header in small capitals, the number of
   lines and the **day's total** ("YESTERDAY · 2 … +2,00 €"), and its lines on a card inside; **search, filters and
   sorting since issue #50** (see "History filters" below);
   amounts are in the text colour for expenses, Sure's green for income and Sure's blue for transfers; each entry starts with its
   category's round badge (since issue #101 the icon in the category's colour on a light tint of it; a blue two-arrows badge for a transfer; the tiles are left out at the largest text sizes, where they
   would squeeze the description; the category is still named in the second line); waiting entries
   marked with their unsynced time (since issue #87: a clock badge on their round icon; the time is read by a screen reader,
   and written out at the largest text sizes, where the icon is left out); tap → edit; swipe/delete with confirmation.
8. **Waiting & problems**: every entry not yet synced, with its state and the error in plain words; "retry now".
9. **Resolve**: the conflict / missing-reference sheet (section 7, 6.2 step 3).
10. **Accounts setup** ("Choose accounts"): "Your accounts" = the accounts added to the app, in the user's order, each with a red minus in a circle (remove it from the app), a drag handle and, on its own line, an "On the home screen" switch (listed on the home screen or not; an eye icon before issue #87); "Other accounts on your Sure server" = the offered accounts not added yet, ordered by kind (cash and bank, credit card, other asset, property, vehicle, then unknown kinds) and then by name; tap one to add it (investment, crypto, loan accounts hidden). *(Issue #42.)*
11. **Shortcuts**: create, edit, reorder shop buttons.
12. **Settings**: server addresses, API key (replace / log out), app lock, payment notifications (watched apps and masks, Q25), category order, number format & language,
    copy diagnostics, About (version, build time, licence, source link, "unofficial").
13. **Lock screen**.
14. **Monthly stats** (issue #106, decision Q38): opened from the small card on home (this month's expenses and income, above the
   shortcuts). The month with arrows (a swipe also changes it, never past this month), two rings (the active side outside, full width and
   colour; the other inside, thin and faded), in the centre expenses and income with their amounts (active one bigger and bold), the
   difference, and the categories of the outer ring with amount and share. A tap in the centre switches the rings; a tap on a slice
   scrolls its category into view and makes it blink. The month, the rings and the difference stay in place; only the category
   list under them scrolls (owner, after the first phone test). On a short screen the rings shrink (at most 45% of the height).
   A small **Home | All** toggle in the header switches between the accounts on the home screen (the default) and all accounts added
   to the app (owner, after the first phone test). The choice is remembered (`settings` key `stats_all_accounts` = `on`; no row =
   Home). The home card always counts the home screen's. Details in section 14, "Monthly stats".

Look: Material 3 shaped by **Sure's design** (issue #101, decision Q37; see "Sure's look and words" below), the phone's light or dark
mode (issue #88; dark only before), large readable amounts, colour only for income/transfer amounts and problems, no gradients.
(Before issue #101: one calm accent colour, muted teal.)

---

## 14. Milestones

Every milestone is small, ends with a green CI run and an APK artifact, and has test steps for your phone.
**Prerequisite before M0's build:** the signing-key setup in 12.3 step 5.
On your Sure server: create a **test user** in your family, with test cash accounts shared with **full
control**, and one API key with `read_write` for the test phone.

### M0: Foundations (no features)
Package rename, AGPL licence + NOTICE, pinned Flutter 3.47.9, workflow update (signing, branch builds,
analyze+test gate, Node 24 actions), dark theme shell, l10n setup, safe logger, About screen with version
and build time.
**Test:** 1) Uninstall the old "Sure Quick Entry" app. 2) Download the artifact from the Actions run, install it.
3) App opens dark, shows "Sure Companion", version and build time in About. 4) Push any tiny change, install
the new APK **over** the old one without uninstalling. It must install as an update. This proves the
signing works.

### M1: Server setup and connect
Address list (up to 3, reorderable), `/up` probing with the last working address first, HTTPS / private-HTTP rule,
API-key entry and check, secure storage, app opens offline without asking again. Remove / replace key.

**Done in M1 (implementation notes):**
- `ServerAddress` (`lib/domain/server_address.dart`) is the only way to build a server URL, so the rule in 9.2 cannot be
  skipped: `https://` always; `http://` only for `10.*`, `172.16–31.*`, `192.168.*`, `100.64–127.*`, `*.local`, `*.home.arpa`
  **and** only with the opt-in switch. Odd spellings of IPv4 (hex, decimal, leading zeros), IPv6, `user@host` tricks
  and look-alike hosts (`192.168.1.20.evil.example`) are refused. Typing no scheme means `https://`.
- The API client (`lib/api/`) never follows redirects (a redirect could carry the key to another host), sends the key only in
  `X-Api-Key`, and never sends it to `/up`. Logs hold method, path template (without `/api/v1`), status and duration only.
- The key is checked with `GET /family_settings` and stored **only after** the server accepted it. The family `id`/`name`
  are stored with it. Replacing a key keeps the old one until the new one works. A key from a **different** family asks for
  confirmation. A 401 never deletes the key (home shows a red "Your key no longer works" with "Enter a new key").
  A different family answering at an address (stored `family_id` differs) shows a warning and does not touch the key.
- The home screen only shows the connection (connected via Tailscale / home network / secure address, offline, key problems,
  last checked). The check runs at start, on pull-down / "Check again", and when the app returns to the foreground (at most
  once per 60 s). Accounts arrive in M2.
- Android: the main manifest now declares `INTERNET` (Flutter's template only adds it to debug builds, so a release APK had no
  network at all), `allowBackup="false"`, and a network security config that trusts only system CAs and allows cleartext at the OS
  level (Android cannot say "private addresses only"; our own code enforces that).
- Settings live in secure storage in M1 (see 5.4); M2 moves them to the database.
- **Changed later (2026-11-20, HTTPS-only, section 9.2):** `http://` is refused for every address and the opt-in switch is
  gone; the network security config blocks cleartext; the home server is trusted by its certificate fingerprint. The private-
  address rule above no longer exists. Address kinds are now "home server" (trusted certificate) and "secure address".

**Test (phone):** 1) Enter your Tailscale address and LAN address, tap "test". Both show reachable (when the phone can
reach them). 2) Paste the test key, see your family name. 3) Turn on airplane mode, close and reopen the app.
It opens straight to the (empty) home screen with "offline". 4) Revoke the key in Sure, reopen the app: it says
the key no longer works. 5) Enter a new key: works again. 6) Try `http://` with a public address: refused.

### M2: Accounts with balances
Encrypted database, family settings, accounts download, pick and order, home list with balances in
German format, "last updated", per-currency total.
**Done in M2 (implementation notes):**
- **Database:** `lib/data/db/`. Schema version 1 has three tables: `settings`, `family_settings`, `accounts` (the other tables of section 5
  arrive with the milestones that need them, each with a migration). The 32-byte key is created on first start, stored in the
  Keystore **before** the file exists, and never leaves secure storage. If the key is missing but a file exists, the file is
  unreadable by definition and is replaced by a fresh one (section 5). A storage *error* never deletes anything: the app shows
  "Try again". The generated drift code is committed; `tool/dump_schema.sh` writes `drift_schemas/drift_schema_v<N>.json` for the
  future migration tests.
- **Download** (`lib/sync/accounts_sync.dart`): runs right after the connection check succeeded: it stores the family settings that check
  just downloaded, then `GET /accounts?per_page=100`, all pages, stored in one transaction. A half-read list is never stored (that would
  make accounts look deleted). *Deviation from 6.2 step 2:* the family settings are stored at **every** check, not only every 24 h,
  because the connection check already is that request. Requests per check: `/up`, `/family_settings`, `/accounts` (3).
- **Accounts the server stops listing** (deleted or disabled; Sure hides everything but `draft` and `active`) are kept with
  `gone_on_server_at` and, if chosen, shown with a red note and their last balance. They are left out of the total. The user decides.
  Accounts from a different family (wrong address) are never stored.
- **Which accounts are offered** (decision Q17): every kind except `investment`, `crypto`, `loan`, and `other_liability` (issue #20: credit cards are offered).
  That includes `depository`, `credit_card`, `other_asset`, `property` and `vehicle`, and kinds Sure may add later. Nothing is preselected.
- **Home:** the chosen accounts in the chosen order, the balance of each, "Balances updated <time>" (with the date if not today), and one
  total line per currency (gone accounts excluded). It reads only the database, so it is the same offline. A balance is always
  shown in the account's own currency, formatted by `MoneyFormat` from the family's locale (override in M9).
  "Entries waiting on this phone" (Q18) comes with the queue in M4.
- **Choose accounts:** one screen (plan screen 10): "shown" list with drag handles and a hide button, "other accounts" list (tap to show). *(Changed by issue #42: see section 13, screen 10, and the `accounts` table in section 5. "Hide" became a red minus that removes the account from the app; the eye now only decides whether the home screen lists it.)*
- **Test coverage:** all test steps below are covered by widget tests with a fake server (`test/ui/accounts_screens_test.dart`);
  the encryption by `test/data/database_opener_test.dart` (real SQLCipher in the sandbox).

**Test (phone):** 1) Pick 3 cash accounts and reorder them. 2) Balances match the web app, shown like `1.234,56 €`.
3) Change a balance in the web app, pull to refresh, see the new value and time. 4) Airplane mode, reopen:
same list, old time shown. 5) Investment accounts are not offered.

### M3: Add a transaction (online path, built offline-first)
Entry form with type expense/income, amount, account (last used), category (plain list for now), date, note.
Saves locally, then uploads at once with `external_id`. Basic status only.

**Done in M3 (implementation notes):**
- **Database version 2** adds two tables with a migration step and a migration test (`test/data/migration_test.dart`, helper code in
  `test/generated_migrations/`, made by `tool/dump_schema.sh`): `categories` (plan 5.1) and `entries` with **every** column of plan 5.2,
  so M4 to M7 need no further table change. Unused columns stay empty for now. `date` is stored as text `yyyy-MM-dd` so a calendar
  date never moves with the time zone. Two new keys in `settings`: `last_used_account_id` and `categories_fetched_at`.
- **Save, then send** (`lib/state/entries_controller.dart`): `save()` writes the entry (`pending_create`) and "last used account" in
  **one database transaction** and returns; only then does the screen say "Saved". The form closes at once, and the send result
  appears as a message on the home screen. Message texts for every outcome are in `app_en.arb` (`entryResult…`).
- **The send** (`lib/sync/entry_uploader.dart`): marks the entry `in_flight` (with the account used) in the database **before** the
  request leaves, then one `POST /transactions` with `external_id` = the local id and `source = sure_companion`. The amount goes as
  **text** (`12.50`, made from the integer by `Money.toDecimalString()`) because Sure converts it with `to_f`; the account's currency and
  `nature` are always sent. Outcomes written to the entry: 201 or 200 with matching values → `synced` (with `server_id` and
  `base_snapshot`); network, timeout, 5xx or an unreadable answer → stays `pending_create`, `attempt = unknown`, account locked (rule 3);
  401, 403, 429, redirect → stays `pending_create`, `attempt = none`; 422 → `needs_attention` with Sure's error code; an answer whose values
  differ from what was typed (for example another number of decimals) → `needs_attention` (`differs_from_server`) and never "synced".
- **Which address:** a send first calls `ConnectionController.openSession()`: the connection check of the last 60 s counts (a running
  check is waited for, an old one is repeated), so a send normally costs one `POST`; with an older check it is `/up`, `/family_settings`
  and then the `POST`. If the address belongs to another family, nothing is sent and the key is not sent there either.
- **Balance refresh:** 10 s after the first successful send, `GET /accounts` runs once more (plan 6.2 step 6). Sends within those 10 s share it.
- **Categories** (`lib/sync/categories_sync.dart`, `lib/sync/server_data_sync.dart`): downloaded right after the accounts when none were
  downloaded yet, when older than 24 h, on pull-to-refresh and after a new key. A category the server drops stays, flagged. Tags and
  merchants are not downloaded yet (M6). Requests per check: `/up`, `/family_settings`, `/accounts` (+ `/categories` about once a day).
- **Form:** expense/income, amount (digits, one comma or dot, the currency's number of decimals, more than zero, up to 10 digits before the
  separator; `1.234,56` is refused instead of guessed), account (tapped one, else the last used one, else the first), category (a plain
  list sorted by name, subcategories as "Parent › Child"; required, plan section 2 point 5), date (today, yesterday or a picker, shown in
  the family's date format), note. An empty note becomes the category name (decision Q8; merchant name from M6).
  The home screen has the big **+** button and, when entries are not on the server, a card with their number.
- **Sure shows these entries as "cleared".** Sure marks every entry that has an `external_id` as acknowledged by an institution
  (`Entry#cleared?`, v0.7.6). That is the price of the duplicate protection and changes nothing else.
- **Known limits (on purpose, later milestones):** an entry that could not be sent **stays on the phone and is not sent again** until M4
  (retries, backoff, the "unsynced for …" timers, the waiting and problems screen). An app stop while a request is running leaves
  `attempt = in_flight`; M4 treats that like `unknown`. There is no list, edit or delete of entries (M5). The queue is not yet tied to a
  `family_id` (plan 6.4 rule 7; M4/M9).
**Test:** 1) Add a 12,50 € expense to account A. Within seconds it is in the web app with the right category,
date and description. 2) Add an income, check the sign in the web app. 3) Add an entry dated yesterday and
one next week. 4) After about 10 s, the balance on the phone updates.
(Also in M3's phone test: an offline entry stays on the phone, with a note on the home screen; the sending itself is M4.)

### M4: Offline queue and sync
Waiting states, "unsynced for …" timers, sync on open/resume/save/pull, retries and backoff, uncertain-send
handling, error banner, waiting & problems screen, 401/403 handling.
**Done in M4 (implementation notes):**
- **No database change.** M3 already created every column; M4 only gives some of them their meaning (5.2 above).
- **Who does what.** `lib/sync/queue_sync.dart` (`QueueSync`) is one queue run: reference check (6.2 step 3), then the
  `pending_create` entries oldest first through `EntryUploader` (one request each). `lib/state/sync_controller.dart`
  (`SyncController`) decides *when*: one run at a time, a trigger during a run sets a "run again when done" flag (so an entry
  saved while the queue is busy is never missed). Triggers: app start (after the connection check), return to the foreground
  (the connection check is skipped if under 60 s old), right after Save, pull down / "Check again", "Try now", and the
  in-session retry timer. `EntriesController.save()` writes the entry, calls the sync controller, and builds the message for
  the form from what is stored on the entry, so it is the same however the send was started.
- **Retries:** only when the server cannot be reached (no address answers, or the connection breaks during a send): after 10 s,
  30 s and 2 min, then it waits for the next trigger. After a broken connection the connection is checked again (plan 9.1), so
  the home screen does not say "connected" while nothing can be sent. The timer is cancelled when the app goes to the
  background. A request that is already running is not cancelled (it has its own 20 s timeout).
- **A run stops** on 401, 403, 429 (the rest stays untouched and gets the reason written to it), on a broken connection, and on a
  redirect. It does **not** stop on a 422 (only that entry needs attention) or on a server error (only the entries of that
  account are skipped for this run).
- **The unclear lock (6.4 rule 3) survives everything:** the state "a request went out, result unknown" is kept through later
  clear refusals (401, 403, 429, 422), through "needs attention" for a gone account, and through three server errors. An entry left
  "in flight" by a stopped app is treated as unclear at the start of the next run. Retrying always uses the same `external_id`
  and goes to the account of the unclear attempt. If the entry's account was changed on the phone meanwhile, the server
  has it in the old account, so the result is `needs_attention` (`differs_from_server`), never "synced" (the delete +
  create of rule 3 comes with editing in M5).
- **Reference check (6.2 step 3):** accounts and categories only (tags and merchants arrive in M6). Gone or unknown means
  `needs_attention` (`account_gone`, `category_gone`), nothing sent, nothing deleted. Resolving ("pick a replacement") is M5.
- **Home screen:** the queue (number waiting, number needing attention, "Oldest entry: unsynced for 2 h 14 min", which
  counts up while the app is open; **since issue #46 it sits inside the expandable status line, not in a card of its
  own**) is **red** when the server cannot be reached, when the key does not work, when the last try
  of an entry failed, or when an entry needs attention (decision Q5). Under each account: "−23,50 € waiting on this phone"
  (decision Q18; only entries the server does not have, never added to the server balance). "Show list" opens the waiting-and-
  problems screen (plan screen 8); "Try now" sends at once.
- **Waiting-and-problems screen:** every entry the server does not have, with its amount, account, category, date, how long it
  has been waiting, and the reason in plain words. An entry that stopped with a problem and that the server does not hold
  (for example after three server errors, or a 422) has "Try this entry again". Editing and deleting waiting entries is M5.
- **Not done on purpose (later milestones):** download of transactions and history (M5), edit/delete and the rows of 6.5
  (M5), tag and merchant references (M6), transfers (M7), the logout dialog and "send anyway" for an old family (M9),
  "Server busy until hh:mm" (hosted Sure only; the run just stops and waits for the next trigger).
- **Test coverage:** `test/sync/queue_sync_test.dart` (rules 6.4 and the answers of 6.3, with a fake server),
  `test/data/entries_repository_test.dart`, and the five test steps below as widget tests in `test/ui/queue_screens_test.dart`.
  Nothing here was tried against a real Sure server.

**Test:** 1) Airplane mode, add 3 entries. Home shows "3 waiting, unsynced for 1 min" and counts up.
2) Force-close the app, reopen: still 3 waiting. 3) Airplane off, open the app: all 3 arrive in the web app
**once**. 4) Stop the Sure container (`docker stop …`), add an entry: red banner. Start it again and reopen
the app: the entry syncs and the banner clears. 5) Duplicate test: add an entry, and switch on airplane
mode immediately after tapping save. Later sync. Exactly one copy is in the web app.

### M5: History, edit and delete
Current-month history (family month start), edit and delete for waiting and synced entries, conflict check
and resolve screen, missing-reference prompts, read-only reasons.

**Done in M5 (implementation notes):**
- **Database version 3** adds one column, `entries.external_id` (see 5.2), with a migration step and a migration test
  (`test/data/migration_test.dart`). The test found that a phone coming from version 1 must not add the column twice
  (the version-2 step already creates the table the way it looks now); the step only runs for phones that had the version-2 table.
- **Who does what.** `lib/sync/entry_changes.dart` (`EntryChangeUploader`) sends changes and deletes of entries the server
  has; `EntryUploader` still only creates. `QueueSync` now walks *all* waiting entries oldest first and picks by state. When a
  create answer shows that a change or delete is waiting too (the user edited while the request was on its way, or moved the
  entry), that goes up right away. `lib/sync/transactions_sync.dart` downloads the month. `SyncController` has a new flag:
  triggers that ask for a download are app start, a resume (at most once per 60 s), and pull down (home and history). Save, edit
  and delete only send (plan 8: no extra request per save). A download-only run does not probe the server again and sets no
  retry timer when the phone is offline: nothing is lost, the next trigger tries again.
- **Edit** (`EntriesRepository.updateLocal`): a waiting entry stays one `pending_create`; a synced entry becomes one
  `pending_update` (edited again before it went up = still one change, 6.5 row 4); a problem goes back to waiting (create if the
  server does not have it, else change). `attempt` and the locked account are never touched by an edit (rule 3). Splits, web
  transfers and entries about to be deleted refuse edits. An entry that was named after its category ("note empty") follows a
  new category.
- **Delete** (`requestDelete`): never sent and clear (`attempt = none`) → removed on the phone, nothing is sent (rule 5);
  unclear send → `pending_delete` without a server id: the queue first sends the create again (same `external_id`, same locked
  account), then deletes by the returned id (rule 4); on the server → `pending_delete` (a waiting edit is dropped). After a
  successful DELETE, or a 404, the row is removed from the phone. Entries about to be deleted are not in the history.
- **Check before every change or delete (plan 7)** compares the fresh `GET /transactions/:id` with `base_snapshot` on amount,
  date, account, name, category, merchant, tags and direction/currency (`ServerVersion.sameAs`). Same: the change goes up
  (`PATCH` with date, amount as text, currency, `nature`, name, category; **never** account, tags, merchant or notes, so what
  the web app set there survives). Different: nothing is sent, the entry becomes `needs_attention` (`conflict`, or
  `delete_conflict` for a delete) and the freshly read version replaces `base_snapshot`, so "keep phone version" is compared
  against it next time. If the server already holds exactly what the phone wants (a PATCH whose answer was lost), the entry
  is simply `synced`; repeating a PATCH or DELETE is safe, so these sends have no "unclear" state.
  *A tag or merchant changed in the web app counts as a change too, because plan 7 lists them, even if the phone's edit does
  not touch them.*
- **Move to another account** = check, DELETE the old transaction, then in one database step the row becomes a
  `pending_create` with a fresh `external_id` and the create is sent. If the app stops in between, a plain waiting create is
  left. Rule 6.4.3 is now complete: after an unclear create the retry goes to the locked account; once the server confirms,
  a different account on the phone makes a "change follows" (the move).
- **Answers of the server are applied to the row as it is *now*** (`settleCreated`, `settleUpdated`, in one transaction): an edit
  made while the request was on its way is kept as a change; a delete asked meanwhile stays a delete; values that are not what
  was sent need the user (`differs_from_server`, as in M4, now resolvable).
- **Resolve screen** (plan screen 9, `lib/ui/resolve_screen.dart`): both versions side by side (differing lines are bold and
  marked, not only coloured) with "Keep phone version", "Keep server version" and "Edit…" (the form starts from the server
  version); "deleted in the web app" → "Re-create it" (a new transaction with a fresh `external_id`) or "Discard"; a delete
  that finds a web edit → "Delete anyway" or "Keep it"; a gone account or category → pick another (accounts of the same
  currency only). Nothing is sent or deleted before the user chooses.
- **Three server errors** in a row on a change or delete stop it like on a create (6.3), with codes that remember what "try
  again" has to do (`server_error_update`, `server_error_delete`). A 422 on a change keeps the entry (`needs_attention`, the
  server's code), and "try again" sends it as a change.
- **History** (plan screen 7): the family's current month (`month_start_day`), newest day first, account filter (chips; since issue #50 a multi-select in the filters), pull
  down downloads again, entries not on the server are marked with how long they have waited, entries that need a decision say
  so. It also shows every entry that is not on the server in its final form whatever its date, so nothing waiting is ever hidden.
  Tap = edit (or the resolve screen); swipe = delete, always after "sure?"; the swipe is also offered as a screen-reader action.
  Under the list, "Load one older month" (issue #19) adds the month before the oldest one shown, view-only. Since issue #70
  (Q31) the older months the phone has (loaded ones and months that were current before) stay in the history.
  Splits and web transfers say why they cannot be changed. "Outside the cached month" is reached by the screen only showing
  the current month (no separate reason is stored).
- **Download merge** (6.2 step 5, `mergeServerTransactions`): new transactions are added (`origin = server`); an entry the
  phone has not changed is overwritten by the server's version; one with a change of the phone keeps the phone's version (the
  check before the upload finds out who is right); an entry the phone made but never saw confirmed is found by its
  `external_id` (source `sure_companion`) and linked instead of added twice; entries of the downloaded accounts and period that
  the server no longer lists are removed, **but only when the whole list was read and understood**. The list is all-or-nothing
  like the accounts list.
- **Known limits (on purpose):**
  - Tags and merchants cannot be edited before M6; they are kept as the web app has them.
  - A transaction dated before the oldest month the phone keeps disappears from the history once it is on the server.
  - The "waiting on this phone" line under an account (Q18) only counts entries the server does not have; a waiting edit or
    delete of a synced entry is not added to it (the server balance changes when it is sent).
  - Read-only detection uses `split_parent`, `parent_entry_id` / `split_parent_id`, a non-empty `transfer` and the kinds
    `funds_movement`, `cc_payment`, `loan_payment`. **Checked against the Sure v0.7.6 source on 2026-11-22:** only the split
    *parent* is marked (`split_parent: true`); the parts carry no marker in the list JSON, so a part from a split made in the web
    app is shown as an ordinary, editable entry, and the server then refuses a change with a 422, which the app keeps as an entry
    that needs attention. (Splits made on the phone are recognised by their stored part ids, see "Split entries".)
  - Editing while an unclear create had a different first version on the server needs the resolve screen once
    (`differs_from_server`), because the phone cannot know what the first version was.
  - **A 404 is believed to mean "deleted".** The answer to `GET /transactions/:id` is not checked for being Sure's own
    "not found". A proxy that answered 404 for a transaction that still exists would make a waiting delete look done (the
    entry then comes back with the next download) or a waiting change ask "re-create or discard?" (re-creating would make
    a duplicate, which is visible). Test step 5 tries the real 404 once.
  - The list of transactions is read up to 20 pages of 100. A longer month is marked as not complete, so nothing is removed
    from the phone because of it (the accounts and categories lists from M2/M3 have the same page limit but do not yet say
    so; no family has 2000 accounts).
- **Found by the code review of M5 and fixed:** a delete of an entry that was clearly never created is removed instead of
  being sent to the server first; a delete that runs into trouble keeps its purpose (`delete_rejected`,
  `server_error_delete`: "try again" deletes, such an entry is not in the history and cannot be edited); a move writes its
  fresh `external_id` before the DELETE, so a stop right after the DELETE is finished at the next check instead of asking
  "re-create or discard?" (the id is cleared once the server id is known); a pull while offline also downloads when the
  retry goes through; a list cut short never removes entries.
- **Test coverage:** `test/sync/changes_sync_test.dart` (every row of 6.5 except the transfer row, which belongs to M7; rules
  6.4.1 to 6.4.6 for edit and delete; plan 7; references; errors; the download), `test/data/entries_changes_test.dart`,
  `test/domain/*`, `test/api/transactions_read_write_client_test.dart`, and the phone steps below as widget tests in
  `test/ui/history_screens_test.dart`. **Nothing here was tried against a real Sure server.**

**Test:** 1) Edit a waiting entry offline, go online: only the final version arrives. 2) Edit a synced entry's
amount: changed in the web app. 3) Change the same transaction in the web app, then edit it on the phone: the
conflict screen appears. Try each choice. 4) Delete on phone → gone in the web. 5) Delete it in the web, then edit
on phone → "re-create or discard?". 6) Move a synced entry to another account: the old one disappears, a new
one appears. 7) While offline, add an entry with category X. Delete X in the web, go online → "pick a replacement".

### M6: Categories, tags, merchants, note suggestions
Category colours and icons, frequency order + "by name" setting, subcategories, tags with colours,
merchant picker (+ new merchant via CSV create if Q7 = yes), note suggestions after 3 letters, 90-day seed.
**Test:** 1) Categories show the same colours and icons as the web app. 2) After several "Groceries" entries, Groceries moves
to the top. Switch to "by name" (the ⇅ menu of the category list; the settings screen comes in M9). 3) Tag an entry with 2 tags: visible in the web. 4) Type "Bäc" in the
note: up to 3 earlier notes appear. 5) Pick a merchant: shown in the web app.

**Done in M6 (implementation notes):**
- **Database version 4** adds four tables (`tags`, `merchants`, `category_usage`, `note_history`) and one column
  (`entries.new_merchant_name`), with a migration step and a migration test for every older version
  (`test/data/migration_test.dart`). `lib/ui/category_icon_table.dart` is a lookup from Sure's icon names to icons of the new
  package `lucide_icons_flutter` 4.0.1 (all 143 names of Sure's `Category.icon_codes` exist in it; a name that is not in the
  table is shown as a coloured circle with the first letter).
- **Tags and merchants** are downloaded after the categories, under the same 24 h rule (`lib/sync/lookups_sync.dart`).
  *Found in Sure's source (v0.7.6):* `GET /tags` and `GET /merchants` answer with a plain JSON **array** (no wrapper, no
  paging; plan 1 said "no paging" but not that), and `POST /merchants` answers `201` with `{imported, skipped, merchants}`.
  A name the family already has is skipped (empty `merchants`), so the app then looks the name up in the list.
- **Category list:** subcategories sit under their parent; the order is "most used first" (a group counts its own use plus its
  children's; ties by name) or "by name". *Deviation from plan 14/13:* the choice is a menu on the category list itself, not
  in a settings screen (that screen is M9, which will show the same switch). It is stored as the `category_sort` setting.
- **Most used and note suggestions.** `category_usage` and `note_history` are fed (a) when an entry is saved on the phone,
  in the same transaction as the entry, and (b) by a **90-day read** (`lib/sync/usage_seed.dart`): up to 5 requests of 100
  transactions of the chosen accounts, newest first, run on the first download and again when the last one is older than
  **7 days** (plan 8 said "once"; a weekly repeat lets old uses drop out and picks up what others typed in the web app, for
  about 5 requests a week). The read replaces the category counts and adds notes; entries that are only on the phone are
  counted on top. It is a convenience: a failure is only logged, never shown, and the next check tries again. Names that are
  only the category's or merchant's name are not remembered as notes. Transactions that the web app adds between two reads are
  not counted until the next read.
- **Suggestions** appear after three letters, at most three, matching the start of a note or of one of its words, ignoring
  case (also for Ä, Ö, Ü), most used first (`lib/domain/note_suggestions.dart`). Tapping one fills the note.
- **Merchant picker** (search box over the family's merchants). A typed name that does not exist, ignoring case, can be added as
  a new merchant (decision Q7). The entry then carries `new_merchant_name`; **before** the transaction is sent the sync makes
  the merchant with a one-line CSV upload (`POST /merchants`, multipart, part `file`, header `name`), writes the id to the
  entry, and sends. Making a merchant can be repeated without harm, so there is no "unclear" state: if it fails nothing of the
  transaction has been sent (offline: the entry waits; server error: tried again at the next trigger, written as
  `merchant_unavailable`, not counted; 422: `needs_attention` `merchant_rejected`; 401/403/429: like any send). An entry with
  no note takes the merchant's name (decision Q8).
- **Tags** go up as the full `tag_ids` list on every create and every change (`[]` clears them). **Merchant** goes up when
  there is one. *Changes to M5:* a change no longer leaves tags and merchant out; because the form always starts from the
  entry's own tags and merchant, what the web app set survives. `Entry.matches` and the "did the server keep what we sent"
  check now include merchant and tags. A merchant that the server has cannot be removed (Sure ignores a blank one): the picker
  hides "No merchant" for such an entry and the repository keeps the merchant even if a draft without one arrives.
- **Reference check (6.2 step 3)** now also looks at tags and merchants: one that the server stopped listing makes the entry
  `needs_attention` (`tag_gone`, `merchant_gone`) and it is not sent. A tag or merchant the phone has never heard of is **not**
  treated as gone (it may be newer than the 24 h list; if it really does not exist Sure answers 422 and the user sees that).
  Resolve screen: "Remove the missing tags"; "Use this merchant" (pick another) or, for an entry the server does not have,
  "Send without a merchant".
- **Open issue, to check later (reported on the phone, M6 step 2):** after adding 4 entries to one category and 4 to a
  subcategory, the "most used" order did not visibly change. No bug was found in the code (a test with the seeded counts and
  saves through the form orders correctly). The likely reason is that the order counts the last 90 days of the **chosen
  accounts only** (up to the newest 500 transactions), plus entries saved on the phone: a category with more history than 4
  entries does not move, and the counts differ from the web app's report, which counts all accounts (the owner's screenshots
  show Cash Back above Transportation and Entertainment on the phone, which does not match the web's counts). To check:
  compare the counts of the chosen accounts only in the web app, and, if wanted, rank the entries saved on this phone first
  (needs a new column, so a migration) or add a "recently used" list on top. Nothing was changed for this.
- **Not done on purpose (later milestones):** a merchant/tag/category chosen by shortcuts (M8), the settings screen (M9),
  creating tags from the phone (not in the plan), transfers (M7).
- **Test coverage:** `test/sync/lookups_sync_test.dart` (download and cache, create and change with tags and merchant, the new
  merchant in every failure case, references, the 90-day read, counting), `test/api/lookups_client_test.dart` (the CSV upload
  and the plain-array answers), `test/domain/category_order_test.dart`, `note_suggestions_test.dart`, `merchant_test.dart`,
  `test/ui/category_icon_test.dart` and the phone steps below as widget tests in `test/ui/m6_screens_test.dart`. **Nothing
  here was tried against a real Sure server.** Two things in particular are only known from reading Sure's source: the CSV
  upload (content type `text/csv`, part name `file`) and that `GET /tags` and `GET /merchants` are plain arrays.

### M7: Transfers (Q3 = yes, decided 2026-11-12)
Transfer type with from/to cash accounts, two halves with their own ids, shown as one entry, edit/delete both,
note in the app: "confirm the match once in Sure".
**Test:** 1) Transfer 50,00 € from A to B. Both balances change after sync. 2) In the web app the pair appears as a
suggested transfer. Confirm it. 3) Delete the transfer on the phone: both halves are gone. 4) Do one offline, kill the
app between the two uploads (hard to time; optional): no duplicates, both halves arrive.


**Done in M7 (implementation notes):**
- **No database change** (schema version stays 4). `type` and `transfer_group_id` existed since M3. Installing over M6 keeps all data.
- **A transfer is two ordinary entries** (the halves) in the `entries` table, linked by one `transfer_group_id`
  (`lib/domain/transfer.dart`, `EntriesRepository.createTransferLocal`: both rows in ONE database transaction, so the screen
  says "Saved" only when both are stored). Every rule of 6.4 therefore holds for each half by itself: own `external_id`,
  uncertain send locks the account of that half, delete of an unclear half re-sends its create first. The sync sends them as
  `nature = expense` (out) and `income` (in) with the account's currency and **no category** (Sure does not need one for a
  transfer, plan 2 point 5). `Entry.isCredit` replaces `isIncome` wherever the direction goes to Sure or is compared with the
  server.
- **Names (plan 5.3):** the note goes to both halves. Without a note they are named like Sure names its own halves:
  "Transfer to <account>" (out) and "Transfer from <account>" (in), always in English because Sure shows them in its web app.
  The form shows an empty note again when the two halves have different names (a typed note is the same text in both), so
  an account renamed on the server changes nothing, and Save on an untouched transfer sends nothing.
- **Same currency only.** The "to" account list offers only other accounts with the same currency as the "from" account (one
  amount for both halves). If there is none the form says so.
- **Edit = replace** (6.5 last row). Changing a transfer writes both halves as waiting changes (only a half that really
  differs; a waiting create stays one create). Upstairs, `EntryChangeUploader` never PATCHes a transfer half: after the usual
  check against `base_snapshot` (plan 7) it deletes the old transaction and creates a new one with a fresh `external_id`, the
  same path as moving an entry to another account. Reason: we cannot see from the sandbox how Sure treats a PATCH on a half
  that it has paired as a transfer; delete + create works whatever Sure did with the pair. The two halves keep their
  `local_id`s (the history never shows a flicker), the server ids change.
- **Delete** (`requestDeleteTransfer`): both halves in one transaction, each by the rules of 6.5 (a transfer that never left the
  phone just disappears; an unclear half is re-sent and then deleted; synced halves become waiting deletes with the check of plan
  7). The controller's `delete(localId)` deletes the whole transfer whenever the entry is a transfer half, so swiping,
  the form's bin and "Delete anyway" all behave the same.
- **Hold-back rule** (6.2 step 4, `QueueSync`): the in-half is skipped while the out-half of its group was not sent in this
  run, failed, or needs the user. It stays waiting and visible; nothing is dropped.
- **After Sure has paired them.** Sure marks both halves `transfer` / `funds_movement`. The app ignores that for a transfer it
  made (`Entry.readOnlyReason` is null when a group id exists; the download keeps `transfer_out` / `transfer_in` instead of
  turning the rows into plain expense / income). The pair stays editable and deletable on the phone. A transfer made in the web
  app is still a read-only plain row.
- **Found by the code review of M7 and fixed:** the waiting list built a card from one half when the other half was already on
  the server (the controller now also loads the synced partners); a transfer with one half left could open the form of an
  ordinary entry from the resolve screen ("Edit…") and turn the half into a plain expense (now it shows the "only half" text);
  the resolve screen could throw on such a transfer (now it offers only "Delete the transfer"); an untouched transfer looked
  changed after an account was renamed (now the note is compared, not the generated names); the in-half order is an SQL
  `ORDER BY`; the grouped lists are computed once per load.
- **Screens:** the entry form has a third segment "Transfer" (new entries only; an existing transfer opens as "Edit transfer"
  with no type switch). Category, merchant and tags are hidden. History and the waiting list show one line / card per
  transfer ("Transfer: A → B", amount without sign or colour; the card's status is the half that has a problem, else the one
  that waits), the home screen counts a transfer once ("1 entry is waiting"), the filter by account shows it for either
  account, the delete dialog says "Delete this transfer?". Under each account the "waiting on this phone" line still shows the
  signed effect of the half on that account (Q18).
- **Resolve screen for a transfer half:** says it is half of a transfer, has no category line, and offers only choices that keep
  the halves equal: "Keep phone version", "Edit…" (starts from the server version and changes both halves), "Re-create it", "Delete
  the transfer" (instead of "Discard") and "Delete anyway" (instead of also "Keep it"). "Keep server version", "Discard" and "Keep
  it" are not offered, because taking the server's side for one half only would leave the two halves different. A gone account
  is replaced for the whole transfer.
- **Note suggestions:** the 90-day read no longer learns "Transfer to <account>" / "Transfer from <account>" names of the family's accounts, nor halves Sure has paired. A real note that merely starts that way is still learned.
- **Known limits (on purpose or unverified):**
  - **Not verified against a real Sure:** (1) that Sure accepts DELETE of a half it has paired; (2) that pairing changes none
    of amount, date, account, name, category (it would show up as "changed in the web app" on the next edit or delete: the
    user then uses "Delete anyway" or "Keep phone version"); (3) that the auto-matcher pairs two halves created one after the
    other within seconds. The phone steps below check all three.
  - A transfer with only one half left on the phone (the other was deleted in the web app, or "Re-create" was not chosen)
    cannot be edited, only deleted (a dialog says so).
  - Pair matching in Sure can be switched off per family; then the two halves stay unlinked there (plan 1). The balances are
    right either way.
  - The transfer of a half that has "Keep phone version" waiting while the other half waits behind it: both are sent in order
    once the user has decided.
  - No transfers between accounts of different currencies; no tags, merchant or category on a transfer.
- **Test coverage:** `test/sync/transfers_sync_test.dart` (last row of 6.5 for create, edit and delete; rules 6.4.1 to 6.4.5 for
  halves; the order, hold-back and "only the missing half" cases of 6.2 step 4; plan 7 for a changed half; paired halves),
  `test/data/transfer_repository_test.dart`, `test/domain/transfer_test.dart` and the phone steps below as widget tests in
  `test/ui/transfer_screens_test.dart`. **Nothing here was tried against a real Sure server.**

### M8: Shortcuts
Create/edit/reorder shop buttons that prefill account, merchant, category, note (and tags); the cursor jumps
straight into the amount.
**Test:** 1) Create "Bakery" → account A, merchant Bakery, category Food, note "Bread". 2) Tap it on home: the form is
prefilled, type the amount, save: 3 taps total. 3) Delete the Food category in the web: the shortcut shows a
warning and asks for a replacement.

**Done in M8 (implementation notes):**
- **Database v5 and v6:** v5 adds the table `shortcuts` (columns in 5.4). v6 (the follow-up below) adds three optional columns
  to it: `to_account_id`, `amount_cents`, `currency`; old shortcuts keep working and simply have none of them. Installing over M7
  or over the first M8 build keeps all data (tests: `test/data/migration_test.dart`, v4 to v5 and v5 to v6).
- **What a shortcut holds:** a name (the button's text, at most 30 characters, blanks collapsed), expense or income, and
  optionally an account, a category, a merchant (an existing one, or a typed new name that the sync creates, exactly like the
  entry form, Q7), a note and tags. Only the name is required: a shortcut without an account uses the account used last, one
  without a category leaves it for the user to choose (the entry form still needs a category to save).
- **Home:** a "Shortcuts" section between the status/waiting cards and the history card, one button per shortcut in the
  user's order, and "Manage". With no shortcut it says what a shortcut is and offers "Create a shortcut". It reads only the
  local database, so it looks the same offline.
- **Using one:** a tap opens the normal entry form, prefilled (type, account, category, merchant, note, tags). The cursor is
  already in the amount field, so the shop visit is: tap the button, type the amount, tap Save. The date is today. The form
  is the same form as before: everything can still be changed, and the entry is saved and sent by the same code (it carries
  `external_id` and `source`, plan 6.4). A typed merchant name that the server has by now is used by its id, so it is never
  created twice.
- **Follow-up after the first phone test (changes the design of the first M8 build, on the owner's request):**
  - **Look of the button:** a shortcut with a category is outlined (2 dp) in that category's colour and shows the category's
    coloured icon (the same tile as in the category picker) before its name. A shortcut without a category stays plain. While
    something it uses is gone, the outline is the warning colour and the icon is the warning triangle (the category icon is
    not shown then). The Shortcuts list shows the same picture.
  - **Optional amount:** the editor has an "Amount (optional)" field. It needs an account, because the amount is stored in
    that account's currency (`amount_cents` + `currency`; parsed with the same rules as the entry form, no `double`). When the
    button is tapped the form starts with the amount filled in **and selected**, so Save alone is enough (tap, Save) and typing
    a new amount replaces it. The amount is only used when the account is still there **and still has the currency the amount
    was saved in**; otherwise the amount is left empty (a number is never read in another currency than it was typed in) and the
    rest is still prefilled. With the account gone, "use anyway" leaves the amount out too.
  - **Transfer shortcuts:** the editor has a third segment "Transfer". It needs both accounts (the second one is offered only
    if it has the same currency as the first, like the entry form), and may hold an amount and a note; category, merchant and
    tags are hidden and not stored. The button shows two arrows (swap icon) and no colour. A tap opens the entry form in transfer
    mode with both accounts, the amount and the note filled in; Save makes the two halves exactly as a transfer made by hand
    (M7, plan 6.4/6.5). A gone second account is a problem like any other part ("The account it moves money to is gone…"), also
    shown in red in the editor when no other account is left to choose. Changing a shortcut's type to expense or income drops its
    second account.
- **Screens:** `ShortcutsScreen` (list, drag handle to reorder, tap to edit, "New shortcut") and `ShortcutEditorScreen`
  (name, expense/income, account, category, merchant, note, tags; an "x" removes a part; delete with a confirmation that says
  only the button goes).
- **Gone parts (M8 test step 3):** a shortcut points at an account, category, merchant or tag that the phone no longer has
  or that the server stopped listing (the same rule as for waiting entries, 6.2 step 3: unknown counts as gone). An
  **account that was removed from the app** (issue #42: not merely taken off the home screen) counts as gone too, because the entry form would not offer it and
  would silently use another account. Such a shortcut gets a red warning on its button and in the list. Tapping the button
  does **not** open the form but asks: "Choose a replacement" (opens the editor, where the missing part is red and the
  shortcut cannot be saved until it is replaced or removed), "Use it without the missing parts" (opens the form with
  everything else prefilled; the shortcut itself is not changed) or Cancel. Nothing is dropped or replaced by itself. The
  warning follows the downloads: the lists are refreshed every 24 h or on a pull-down, so a deletion in the web app shows
  up then (the test uses "check again").
- **A different family** (confirmed switch, rule 7): the shortcuts are kept, not deleted (a shortcut is the user's own work),
  and all of them show warnings until the user points them at the new family's accounts and categories.
- **Not synced between phones.** Shortcuts live in the phone's database only; a second phone has its own.
- **Known limits:** a shortcut cannot hold a date on purpose (the date is today). An amount, if the shortcut has one, is
  a fixed number: there is no "ask me" per tap other than typing over it. The warning for a deleted category needs a download first; offline the phone does not know yet. Nothing here was
  tried against a real Sure server (shortcuts add no new server request: they only fill in the form that already existed).
- **Test coverage:** `test/domain/shortcut_test.dart` (what is gone, what the form is given), `test/data/
  shortcuts_repository_test.dart` (create, change, delete, reorder), the migration test, and the phone steps above as
  widget tests in `test/ui/shortcuts_screens_test.dart` (create, use with the amount typed and Save, offline, restart,
  deleted category / merchant / tag / account, replace, remove, use anyway, reorder by drag, delete, large text on a small
  screen; and for the follow-up: outline colour and icon, warning look, saved amount, amount rules, amount currency guard,
  transfer shortcut made, used (both halves sent), same-currency second account, deleted second account).

### M9: Settings, app lock, polish
App lock (off / every open), blank app-switcher preview while the lock is on, number-format and language override,
copy diagnostics, empty and error states, accessibility (font scaling, contrast), README for the community.
**Test:** 1) Turn the lock on, switch apps and come back: fingerprint/PIN asked. 2) Cold start: asked.
3) The recent-apps view shows a blank card. 4) Switch the number format to English: `€12.50`. 5) Copy diagnostics, paste in
a note: no amounts, names or addresses in it.
(The test steps for the owner's phone are in the M9 pull request.)

**Done in M9 (implementation notes):**
- **No database change.** The new choices are two keys in `settings` (`app_lock`, `number_format`, see 5.4), read and written by
  `PreferencesRepository`.
- **Settings screen** (`lib/ui/settings_screen.dart`, plan screen 12) replaces the two icons of the home screen's top bar (connection
  settings and About) by one gear. It lists: **Server and key** (the M1 screen with addresses and key, unchanged), **App lock**,
  **Category order** (the same choice as the order menu in the category list), **Number format**, **Copy diagnostics** and **About**
  (moved here from the home screen's top bar).
- **App lock** (`lib/state/lock_controller.dart`, `lib/ui/lock_gate.dart`, `lib/security/`): off, or on every open (Q14; a grace period came later, issue #16, see below
  – the text from here on describes the default, "every time"). The app locks on a cold start and whenever it goes to the background (Flutter's `paused` state, not `inactive`, because the
  system's own prompt also takes the focus), and asks again when it is back in front. `LockGate` sits **above the Navigator**, so while
  locked no screen, dialog or text is visible, tappable or read by a screen reader; the app below is kept (`Offstage`), so a half-typed
  entry is still there after unlocking. Before the setting has been read the screen is blank (never the content). The prompt is
  `local_auth`'s: fingerprint or face, with the screen-lock PIN, pattern or password as the fallback. Safety rules (also in section 10):
  *fail closed* (an unreadable setting, or an error while asking, keeps the app locked; the lock screen then offers "Try again", which
  reopens the protected storage for the lock and the app in one tap), *prove it before switching on* (the lock is stored only after one
  successful unlock), and *no screen lock, no lock* (a phone without any screen lock cannot show the prompt, so the app opens and
  Settings says so in red).
- **Blank recent-apps card:** while the lock is **on**, the window is marked `FLAG_SECURE` (`MainActivity.kt`, a method channel
  `…/screen_privacy`, set when the setting is read and when it changes). Android then shows a blank card and also **blocks
  screenshots**; the setting's text says so. `MainActivity` is now a `FlutterFragmentActivity` (required by `local_auth`), the two
  launch themes now have AppCompat parents (the plugin's README: the prompt crashes on Android 8 and older otherwise), and the manifest
  declares `USE_BIOMETRIC`, so the guard test that allowed only `INTERNET` now allows exactly those two permissions.
- **Number format (deviation from the plan's "number-format and language override"):** the setting is a list of eight formats
  (`lib/domain/number_format_choice.dart`) plus "Same as your Sure server", each shown with an example (`€1,234.56`, `1.234,56 €`). It changes
  how **amounts** are written and typed (the decimal separator of the amount field follows) through `MoneyFormat`, everywhere at once.
  Dates keep the family's date format. A **language** override was **not** built, because the app has only one translation (English),
  so a language list would have one entry. Adding a language is `lib/l10n/app_<code>.arb` plus a proofread translation; see Q20 in
  `docs/open-questions.md`.
- **Copy diagnostics:** shows the report first (so the owner can read what would leave the phone), and copies it on "Copy". The report
  (`lib/domain/diagnostics_report.dart`, `lib/state/diagnostics_builder.dart`) has **no free-text input**: the app version, build and build
  time; `key=value` facts whose values are enum names or counts (connection state, kind of address *but not the address*, number of
  accounts, entries by state and error code, lock on/off, number-format locale); and the safe logger's last 200 lines (event codes,
  method, path template, status, counts, durations, exception type names). Fact values are cleaned again to letters, digits and `_-.+:,`
  as a backstop. Since issue #22 the events are also saved in the database (5.4), so a report made after the app was killed still has the log of the run before. Since issue #96 the report is made from the saved events (reloaded when "Copy diagnostics" is tapped), so the background check's events are in it too. Nothing is sent anywhere; the clipboard is the only way out.
- **Accessibility:** Flutter's own checks (tap target at least 48 dp, a label on everything tappable, text contrast) run in
  `test/ui/accessibility_test.dart` on home, settings, lock screen, entry form, history, waiting list, shortcuts (list and editor),
  account chooser, category picker, About and "Server and key". They found two real problems, now fixed: an account row on the home screen
  and a history row were tappable but had **no spoken label** (a screen reader read "button" with nothing else); each is now one element
  that reads its text, the balance and what a tap does. The same screens are also opened on a 360 x 640 dp phone at **2x text size**
  (no overflow).
- **Empty and error states:** an audit found every list already had an empty text (accounts, shortcuts, history, waiting list, categories,
  tags, merchants); the merchant picker's had no test. `test/ui/empty_states_test.dart` covers the first-run-offline home, merchants, tags
  and history at the largest text size. New error state: the lock screen when the lock setting cannot be read.
- **README for the community** rewritten: what it is, what Sure needs (member role, full control, API key), installing and updating,
  privacy and the lock's limits, known limits, reporting problems with diagnostics.
- **Tested only with fakes:** the fingerprint / PIN prompt (a fake authenticator answers), the blank recent-apps card and the screenshot
  block (the Kotlin side is not compiled in the sandbox; the Dart side is tested against a fake and a test checks the channel name and
  method match on both sides), the Android 8 theme fix, and the install-over-previous check.
- **Test coverage:** `test/state/lock_controller_test.dart` (every rule), `test/ui/lock_screens_test.dart` (phone steps 1 to 3),
  `test/ui/settings_screens_test.dart` (steps 4 and 5, category order), `test/domain/diagnostics_report_test.dart`,
  `test/domain/number_format_choice_test.dart`, `test/data/preferences_repository_test.dart`, `test/ui/accessibility_test.dart`,
  `test/ui/empty_states_test.dart`, and the Android guards in `test/repo_rules_test.dart`.

### App lock grace period (issue #16, decision Q14)

Settings → App lock → **Ask again** (shown only while the lock is on): *Every time the app opens* (default), *After 1 minute away*,
*After 5 minutes away*. **No schema change:** one more key in `settings` (`app_lock_grace`, seconds; no row = every time; an unknown or
damaged value counts as every time).

- **What stays as it was:** a cold start always asks; the window stays `FLAG_SECURE` while the lock is on (so the recent-apps card is blank
  during the grace period too); fail closed; prove it before switching on; no screen lock, no lock.
- **How it works** (`LockController`): with "every time", going to the background locks at once, as before. With a grace period the app
  stays open when it goes to the background and only notes **when it left**. When it comes back it first hides itself (phase `checking`,
  a blank screen for a few milliseconds), then compares: away for less than the grace period, open again without a prompt; the same or
  longer, locked and asked. Leaving again before that check ends locks at once.
- **The clock** is `SystemClock.elapsedRealtime()` through a new method channel (`…/boot_clock`, `lib/security/boot_clock.dart`,
  `MainActivity.kt`). It is not the wall clock (changing the phone's date or time does not unlock) and, unlike Dart's `Stopwatch` or Android's
  uptime clock, it **keeps counting while the phone sleeps** (a phone in a pocket for an hour must not look like 30 seconds). The time is
  kept in memory only; a restart is a cold start, which asks.
- **Everything unclear means ask:** a clock that cannot be read (before or after), one that went backwards, or no clock at all.
- **Tests:** `test/state/lock_controller_test.dart` (group "grace period"), `test/ui/lock_screens_test.dart` (group "issue #16"), the channel
  guard in `test/repo_rules_test.dart`. **Tested only with fakes:** the real clock (Kotlin is not compiled in the sandbox; the guard test checks
  that both sides use the same names and that the clock counts sleep).

### Email and password login (issue #15, decision Q2)

An optional second way in, next to the API key. On the key screen: **"Sign in with email and password instead"**. The API key stays the
recommended way; the sign-in screen starts with a warning box in plain words: *a login cannot be switched off for one phone; Sure 0.7.6
has no page for it and only deactivating the whole user ends it.*

- **Flow.** `POST /api/v1/auth/login` with `email`, `password` and a `device` object (`device_id`, `device_name` "Sure Companion",
  `device_type` "android", `os_version` "Android", `app_version`). An account with two-factor sign-in answers 401 with `mfa_required: true`
  (the password was right): the screen then asks for the 6-digit code and sends the **same call again with `otp_code`**. The answer holds an
  access token (30 days) and a refresh token. `ConnectionController.signIn` then does exactly what pasting a key does: the token is
  checked with `GET /family_settings` first and stored **only after the server accepted it**; a different family asks first (the tokens
  are kept in memory for that one question, so the code is not asked for twice); the old key stays until the new one works.
- **What is stored, and what is not.** In secure storage: the access token (as the "key", with a prefix, see below), the refresh token
  (`login_refresh_token`) and a random **device id** (`device_id`, made once per installation, not the phone's own id; Sure keeps one login
  per device id). **Never stored:** the password and the email. They live in two text fields and in one request body (never logged); the
  fields are cleared after a successful sign-in. Replacing the login by an API key, or "Remove key", deletes the refresh token too.
- **One string, two headers.** `ApiCredential`: an API key is sent as `X-Api-Key`; a login's access token is kept as `login-token:<token>`
  and sent as `Authorization: Bearer <token>`. The prefix is the only difference, so the 80-odd places that pass "the key" did not change.
  A key typed by hand that starts with the prefix is refused (`invalidFormat`), so only the sign-in code can make one.
- **The 30 days.** When the check at the start of a sync gets 401 for a login token, `ConnectionController` exchanges the refresh token
  (`POST /auth/refresh`) and checks again. The server ends the old pair, so the new refresh token is written **before** the new access
  token. A refresh the server refuses is "Your key no longer works" (nothing is deleted; sign in again). A refresh that fails because the
  server cannot be reached is "offline", not "key rejected". An API key never refreshes.
- **"Server and key" screen.** It says which way this phone uses. An API key: "Replace key" and "Remove key" (as before). A login: the title
  "Email and password login", the revocation note, and **Refresh login** (asks for a new token pair now, tells the owner if the server
  refused it or could not be reached; nothing is deleted either way), **Sign in again**, **Use an API key instead** and **Sign out**. Sign out
  removes the tokens from the phone only; its text says the login stays valid on the server until it expires (Sure 0.7.6 cannot end it for
  one phone). `ConnectionController.usesLogin` and `refreshLoginNow` drive it.
- **Rate limit.** Sure counts the 100 requests per hour only for API keys (plan section 1, question 4), so a login token is not limited.
- **Known limits.** If the app and the background check (issue #17) refresh at the very same moment, the second one is refused (the first
  one ended the old pair); the worst case is one "key no longer works" until the next check reads the new tokens. If the answer of a
  refresh is lost on the way, the stored refresh token is already ended and the owner signs in again. No SSO, no sign-up. A server that
  allows only single sign-on answers 403 and the screen points to the API key.
- **Files.** `lib/api/api_credential.dart`, `lib/api/api_login.dart`, `SureApiClient.login` / `refreshLogin`, `ConnectionService.signIn` /
  `refreshLogin`, `ConnectionRepository` (refresh token, device id), `ConnectionController.signIn` and the refresh in `_checkOnce`,
  `lib/ui/sign_in_screen.dart`.
- **Tests:** `test/state/sign_in_test.dart` (every rule above), `test/api/login_client_test.dart`, `test/ui/sign_in_screens_test.dart`, the
  accessibility test. **Tested only with fakes:** the fake Sure (`test/support/fake_sure.dart`) answers `/auth/login` and `/auth/refresh` the way
  `docs/sure-api-findings.md` describes them (answer fields, `mfa_required`, 403 for a server without local login). **Nothing was tried
  against a real Sure.** Things only a real server can show: whether it accepts the `device` values the app sends, whether it wants a `device`
  in the refresh call, and whether a wrong code answers 401 the way the fake does.

### Split entries (owner request 2026-11-22)
One purchase, several categories (an online order with gifts and household items) **without** replacing it by two transactions: the
transaction stays one, with its link to the real bank transaction, and Sure's own split feature carries the parts.

- **What the owner sees (entry form).**
  1. A small split button (two-way arrow) sits right of the category field. The quick-category chips stay under the field.
     *(Since issue #87: a labelled text button "Split between categories" under the field, which keeps the full width.)*
  2. Pressed: the chips and the field go away. Row 1 = `+` button, amount, category drop-down (the category chosen so far is kept);
     row 2 = `X` button, amount, category drop-down. Rows are labelled "Part 1", "Part 2" (the main field keeps "Amount").
  3. `+` adds one more row at the bottom (up to 20). `X` deletes that row. With **one** row left the form goes back to the plain
     category field and chips, keeping that row's category.
  4. **The last row fills itself in** (total minus the other rows) as soon as every other row has an amount, while the total is known
     and something is left. It follows later changes of the total or the other rows **until the user types in it**; after that it is
     the user's number. Clearing it hands it back to the form. `+` empties a last row the form had filled (it was only a suggestion);
     `X` on the last row hands the job to the new last row.
  5. A line under the rows says "x still to assign" / "x too much" / "The parts add up to the total". **Saving needs the parts to add
     up to the total exactly**, every part an amount above zero and a category; otherwise nothing is saved and red text says what is
     missing.
  6. Not available for transfers (the Transfer switch drops the split). **A split can be kept as a draft** (owner, issue #69, 2026-12-01),
     also while the parts do not add up or a row is empty; only a typed part must be a valid amount. The draft keeps the rows in
     `drafts.category_split` (JSON `[{category_id?, amount_cents?, currency?}]`, schema version 13) and its `category_id` is the first
     part's. The home screen lists it by its categories ("Food + Salary"). Opening it brings the rows back; a category that is gone, or
     an amount in another currency than the chosen account's, comes back empty.
- **Data.** `entries.split_lines` (JSON `[{category_id, amount_cents, server_id?}]`, two or more, adding up to `amount_cents`) and
  `entries.split_sent` (schema version 12; drift migration and test). `category_id` of the entry = the first part's category, so
  every place that knows one category keeps working; the parent on the server therefore carries the first part's category (it is
  excluded from totals, the parts carry the money). The entry's name, when no note or merchant is given, is the part categories
  joined with " + ".
- **Sending (the rule that makes it safe).** An entry with an unsent split is **never `synced`**. When the create (or change) has
  reached the server it becomes `pending_update`, and the normal change path does the rest: `GET /transactions/:id`, compare with
  `base_snapshot` (conflict = ask, nothing sent), then `POST .../split` with the parts (amount as text in Sure's sign, category, and
  the entry's tags on every part). So the "read first" rule of plan 7 covers the split too.
  - 201: the parts' ids are stored on the lines, `split_sent = true`, the entry becomes `synced` and read-only (`split`).
  - Network error, timeout or 5xx on the split: the entry keeps waiting; the next sync repeats the POST.
  - **422 (also what a repeat after a lost answer gets): `GET .../split`.** Same parts (category and amount, any order) = the first
    request did work: record it, done. Other parts = `needs_attention` / `split_differs` (the web app split it differently; nothing
    is overwritten). 404 = Sure refused to split (pending, transfer…): `needs_attention` / `split_refused`; the user opens the entry,
    takes the split away and saves (a normal change), or splits it in the web app.
  - A split is therefore never sent twice, nothing is dropped, and a lost answer needs no user decision.
- **Editing.** Allowed while the split is not on the server (the rows come back as typed amounts) and for an entry the server has
  **without** a split (the user can split it afterwards: it becomes a waiting change, read first, then split). Once the server holds
  the split, the entry is read-only on the phone like a split made in the web app (decision Q15): change or delete it in the web app.
  "Keep server version" on the resolve screen gives up an unsent split with the rest of the phone's change.
- **Downloads.** Sure lists the parts as ordinary transactions (nothing marks them). The merge skips every transaction whose id is a
  stored part id of an entry of this phone, and recording the split removes a copy that slipped in earlier. So the history shows the
  entry once, with "Food 30,00 € + Salary 20,50 €" in its second line, and the filters find it by any of its categories. A split made
  in the web app is still shown as the parent (read-only) **plus its parts as separate entries**: Sure's JSON does not mark the
  parts, and recognising them would need one extra request per split parent (not built).
- **Logging.** One new event code `entrySplit` (count). Paths are templates (`/transactions/:id/split`); no amount, category or id.
- **Files.** `lib/domain/split_lines.dart` (lines, sum check, Sure's sign, balance of the rows), `lib/ui/split_editor.dart` (the rules
  of the rows), `lib/ui/widgets/split_rows.dart`, the form in `entry_form_screen.dart`, `ApiSplit`/`SplitRequest` and
  `createSplit`/`fetchSplit` in the API client, `_split` in `lib/sync/entry_changes.dart`, `markSplitSent` and the part skipping in
  `entries_repository.dart`.
- **Known limits (on purpose).** One level of split; no change of a split on the phone once it is on the server (the endpoint to
  replace or remove a split, `PATCH`/`DELETE .../split`, exists but is not used); no split of a transfer; the parent in Sure shows
  the first part's category; a split made in the web app still shows its parts as separate lines.
- **Tests.** `test/domain/split_lines_test.dart`, `test/ui/split_editor_test.dart` (the owner's rules 2-9), `test/ui/split_form_test.dart`
  (the real form), `test/data/split_repository_test.dart`, `test/sync/split_sync_test.dart` (fake server shaped like the v0.7.6
  controller: happy path, income sign, offline, lost answer, other split meanwhile, refusal, edit around a split, conflict),
  `test/api/split_client_test.dart`, `test/data/migration_test.dart` (v11 to v12). The split call is also checked against a real Sure 0.7.6 in CI
  (`test/contract/sure_contract_test.dart`, green 2026-11-26). **Only tested with fakes:** the phone.
- **Database note (found on a phone, 2026-11-26).** The unmerged split branch of 22 November also used schema version 11 (with the two split columns, without
  `pending_tags`). A phone that ever ran that build is at "version 11" with a different table set, and the plain version 12 upgrade failed on it with
  "duplicate column name" (the app then stayed locked: "could not open its protected storage"; nothing was deleted). The step to version 12 now looks before it
  changes anything (creates `pending_tags` only when missing, adds each split column only when missing); `test/data/migration_test.dart` has a test with such a
  database.

### Home-screen widgets (issue #30, after M9)
*Replaced in large parts by "One widget, put together by the user" (decision Q40) at the end of this file.*

Three Android widgets, built as one pack because they share one set-up. Decision Q21 (balance and the app lock) is in
`docs/open-questions.md`.

- **What the owner sees.**
  1. *Add and shortcuts* (resizable, 1 to 4 cells wide): one cell is the **Add** button (opens the empty entry form). Every extra
     cell shows one more shortcut in the user's order (so 1x4 = Add + 3 shortcuts), each with its category's colour and icon (two
     arrows for a transfer, a letter tile without a category, a red warning tile when something it uses is gone).
  2. *One shortcut* (1x1): when added, a list asks which shortcut. A tap does what a tap on that shortcut in the app does.
  3. *Balance*: when added, a list asks which accounts (several allowed, **same currency only**; picking another currency says why).
     One account shows its balance, several show their total, with "as of" the time the server last confirmed the balances.
- **A tap on a widget opens the app**, never changes data by itself: "Add" opens the empty form, a shortcut opens the form as a tap
  on the home screen does (including the question when something it uses is gone). It waits for the app lock and for the local data
  to be loaded, and the form is pushed on top of whatever is open (an entry being typed is never thrown away). A shortcut deleted
  meanwhile gives a short message.
- **How the data gets there.** The app (`WidgetSyncController`) writes one JSON text (`lib/domain/widget_snapshot.dart`) and one small PNG
  per shortcut (`lib/ui/widget_tiles.dart`) through a method channel `.../widgets` to private storage (`WidgetData.kt`), after the
  accounts, shortcuts, categories or lock change (400 ms apart; the lock setting at once). Android redraws the widgets from that file.
  Widgets are therefore as fresh as the last time the app was open and synced; there is no background work (plan 6.3, Q5).
  Amounts are written with Android's own number formatting in the number-format locale (so a rare currency may look slightly
  different from the app).
- **Privacy.** The file is **not** encrypted (a widget cannot open the database). It holds shortcut names, account names and currencies,
  and balances **only while the app lock is off** (Q21: with the lock on, no balance is written, and the balance widget says "Open Sure
  Companion"; switching the lock on rewrites the file at once). Nothing of it is logged or sent. No new permission, no new package.
- **Files.** Dart: `lib/domain/widget_snapshot.dart`, `lib/security/home_widgets.dart`, `lib/state/widget_sync_controller.dart`,
  `lib/state/widget_launch_controller.dart`, `lib/ui/widget_launch_listener.dart`, `lib/ui/widget_tiles.dart`. Kotlin (next to
  `MainActivity.kt`): `WidgetData`, `ShortcutsStripWidget`, `SingleShortcutWidget`, `BalanceWidget`, `PickShortcutActivity`,
  `PickAccountsActivity`; resources: `res/layout/widget_*.xml`, `res/xml/widget_info_*.xml`, `res/values/strings.xml`.
- **Known limits.** English only. The widgets never talk to the server. A widget set up while the app has not yet downloaded
  accounts or shortcuts cannot list them (it says so; open the app once). Which accounts or shortcut a widget uses is stored per widget
  on this phone only. A shortcut or account deleted later shows "gone" in the widget until it is set up again.
- **Tested only with fakes / not at all here.** The Dart side is tested with a fake Android side (`test/ui/widget_flows_test.dart`,
  `test/domain/widget_snapshot_test.dart`). The Kotlin side and the real home-screen behaviour (resizing, the pickers, taps,
  bringing a running app to the front) are **not** run in the sandbox (no Android SDK); `test/repo_rules_test.dart` checks that channel,
  field and resource names match on both sides.

### M10 (optional, later)
LAN HTTPS with certificate pinning (Q9, **built on 2026-11-20** together with dropping Tailscale and `http://`: see 9.2 and
`docs/lan-https-setup.md`); email/password login (Q2, **built as issue #15**: see "Email and password login" below); background check + "sync failed"
notification (Q5, **built as issue #17**: see "Background check" below). (CI contract tests against Sure in Docker: issue #23, see 12.3 point 6. Remaining budget in the entry form and deeper history were
built separately: issues #18 and #19.)

### Background check and "sync failed" notification (issue #17, decision Q24)

An optional check that Android starts every few hours. It sends what waits and posts **one notification, only when something needs the
owner**. Off by default (Settings → Sending → "Check in the background"). The red banner and the "unsynced for …" timer are unchanged.

- **Schedule.** `WorkmanagerScheduler` registers one repeating job (unique name `sure_companion_background_check`) every 3 hours
  (`BackgroundRules.checkEvery`), policy `update` (the app start refreshes it without losing the timing), constraint "battery not
  low", **no network constraint** (with no network the check still reports entries that waited more than a day). Android decides the
  exact times and may delay or skip runs (battery saver, standby); 15 minutes is the shortest possible interval.
- **What a run does** (`lib/background/background_check.dart`, started by `backgroundDispatcher` in `background_entry.dart`):
  1. Switch off, or no valid database key, or a database that cannot be opened: do nothing (the background never creates or resets
     anything: opening without a key would delete the file).
  2. Read the entries. A request left the phone less than 2 minutes ago (`in_flight`): the app is sending, so stay away (two senders
     could mark each other's requests as "unclear", plan 6.4). The check cannot know about a send that starts a moment later:
     then both may send the same entry. That is harmless: every create carries the same `external_id`, so the server returns the entry it
     already has (rule 2 of 6.4), and at worst the entry is shown as "unclear" until the next sync clears it.
  3. Nothing waits: no request at all. Something waits: the **same code as the app's sync** (`SyncStack`, shared with `main()`;
     connection check, then the queue; no month download). Rule 2 of 6.4 makes a repeated send safe.
  4. Decide about the notification (`decideAlert`, pure and tested), then save the events to the diagnostics table, close the database.
- **When it warns** (one notification, replaced, never stacked; the text depends only on the reason, so no amounts, names or addresses):

  | Reason | When | Text |
  |---|---|---|
  | `needsAttention` | at least one entry is `needs_attention` | "Some entries need your attention. Open the app to look at them." |
  | `keyProblem` | something waits and the server refused the key (401/403) or the address is another family | "Waiting entries cannot be sent: the server refuses the key. Open the app to see why." |
  | `waitingLong` | something waits and the oldest has waited more than 24 h, whatever the reason (also no network) | "Some entries have been waiting to be sent for more than a day. Open the app to send them." |

  "No network", "server busy" and "server error" are **not** a failure by themselves (the owner cannot fix them); they only count
  through `waitingLong`. With several reasons the order above names the most important.
- **No spam.** The same reason is shown again at most every 24 h (`reminderEvery`); another reason is shown at once. The last
  warning (`reason|time`) is two key/value rows in `settings` (`background_check`, `background_last_alert`; **no schema change**). When
  nothing needs the owner any more the notification is removed and the memory cleared, so a later problem is shown at once. Opening
  the app removes a warning that is still showing; the 24 h rule still holds.
- **Switching on** asks for the notification permission first (Android 13+ dialog). Refused: the switch stays off and says why. A
  check that cannot warn would only cost battery. Switching off cancels the job, removes the notification and forgets the last warning.
- **Database.** The background run opens the same encrypted file as the app (SQLCipher, same key from the Keystore). Since issue #17
  the file is in write-ahead mode (`PRAGMA journal_mode = WAL`, plus `busy_timeout`), so a reader never blocks a writer. Only two
  writes at the very same moment can collide; the cost is one failed save (the screen says so, nothing was lost) or one skipped
  check. Existing databases switch mode the first time they are opened by this version.
- **Logging.** New event codes only (`backgroundCheckStart`, `…Done` with the number still waiting, `…Skipped`, `backgroundAlertShown`,
  `…Cleared`, `backgroundEnabled`, `…Disabled`, `notificationPermissionDenied`). They go to the same saved list as the app's, so
  "Copy diagnostics" shows when the check ran (since issue #96 without restarting the app first).
- **Files.** `lib/background/` (`background_check.dart`, `background_entry.dart`, `background_scheduler.dart`, `alert_notifier.dart`,
  `send_waiting.dart`), `lib/domain/background_alert.dart`, `lib/data/repo/background_repository.dart`,
  `lib/state/background_controller.dart`, `lib/app/sync_stack.dart`, `lib/api/app_api_client.dart`, the switch in
  `lib/ui/settings_screen.dart`; Android: `res/drawable/ic_stat_check.xml`, `res/raw/keep.xml`, the permission and desugaring.
- **Known limits.** English only. The notification is about the whole phone, not per account. WorkManager timing is the system's
  (a phone that rarely wakes may check only once or twice a day; "battery optimisation: unrestricted" for the app helps). If the app
  is force-stopped from Android's settings, Android cancels the job until the app is opened again (the next start re-registers it).
  There is no "snooze". A key problem is shown only if something waits.
- **Tested only with fakes / not at all here.** The rules, the check, the controller, the switch and the wiring (`SyncStack`) run in
  `test/background/`, `test/domain/background_alert_test.dart`, `test/state/background_controller_test.dart` and
  `test/ui/settings_screens_test.dart` against a fake server, a fake scheduler and a fake notification shade. **Not run anywhere
  except the phone:** WorkManager really starting the Dart code, the background isolate opening the SQLCipher file, the permission
  dialog, the notification itself (icon, channel, tap opens the app), and the release (R8) build. The Android build is checked by
  the Actions run only.

### Drafts and payment notifications (decision Q25)

Two features that belong together: **drafts** (unfinished entries that stay on the phone) and **reading payment notifications**
of chosen apps (Google Wallet, a bank app), which turns each payment message into a draft. Asked by the owner on 2026-11-18. The
owner chose the "full notification access" way over Samsung Routines (Routines cannot pass the notification text to another app).

#### Drafts
- **What a draft is.** An entry that is not finished: every field may be empty except the date. A draft lives **only on the phone**:
  it is never sent, never counted as "waiting", never shown in the history or the balances. It is a row in its own table `drafts`
  (schema version 10), not a state of `entries`, so the sync code cannot see it by mistake.
- **Columns of `drafts`:** `id` (UUID), `type` (`expense`, `income`, `transfer_out`), `account_id`, `to_account_id` (transfer only),
  `amount_cents` + `currency` (integer minor units, both set or both empty, never a double), `date` (`yyyy-MM-dd`, always set),
  `category_id`, `merchant_id`, `new_merchant_name`, `note`, `tag_ids` (JSON list), `account_split` and `category_split` (issue #69,
  schema version 13: an unfinished split by account or by category, JSON `[{account_id?|category_id?, amount_cents?, currency?}]`, or empty), `origin` (`form` or `notification`),
  `source_app` (the package name of the app whose notification made it), `source_text` (the notification's title and text, at most
  1000 characters; only for `notification` drafts, see below), `capture_id` (unique; the id of the notification capture it was made
  from, so one capture never makes two drafts), `created_at`, `updated_at`.
- **Home.** A "Drafts" section **above the shortcuts**, shown only while at least one draft exists. One row per draft: the amount
  (or "No amount"), the merchant or note, the date, and a small bell icon when a notification made it. Tap = the entry form, filled
  with the draft. (Issue #47) **Closed, the section shows only the oldest draft**, so a long list never pushes the shortcuts and
  accounts down; the draft that has waited longest is the one in view. Next to the heading a small count: "(1 item)" when there is
  one, "(1 item shown and 2 more)" when others are hidden. On the right of the heading a button "Show all" opens the whole list,
  **oldest first**; it then reads "Show fewer" and closes it again. With one draft there is no button. The section starts closed
  each time the app opens (not remembered).
- **Entry form.**
  - A new entry has a second, quiet button **"Save as draft"** under "Save" (a text button, not a filled one). Nothing is required
    for a draft; an amount that is typed must still be a valid amount.
  - A draft opened from home: "Save" makes the real entry (same rules as always) and removes the draft **in the same database
    transaction** (so there is never both, or neither). "Save as draft" keeps it as a draft with the changes. The bin icon in the bar
    deletes the draft (after "Delete this draft?").
  - The amount of a draft is only put in the amount field when the chosen account has the draft's currency (the same rule as for
    shortcuts: a number is never read in another currency than it was saved in). Otherwise the field stays empty and a line under
    it says "The draft says 12,50 €".
  - A notification draft shows its `source_text` in a box at the bottom ("From the notification"), so the user can check what was
    read. The text is never sent to Sure (the note field is separate).
  - Editing an entry that already exists has no "Save as draft".
  - (Issue #99) **A draft opens without the keyboard**: the amount field is not focused, because a draft is mostly filled and
    finished by picking from lists. The keyboard appears when the user taps the amount or the note. A new entry (and a shortcut)
    still starts in the amount field.
  - (Issue #95, decision Q35) **Earlier entry for a notification draft.** `lib/domain/similar_entry.dart` (pure, tested) looks at
    the entries on the phone (history and waiting list; never a transfer, never one being deleted) of the same type. With a merchant
    on the form (also the one picked by #60): the same merchant (a new merchant by name, any case). Without one: the same amount
    and currency as the draft. The newest by date that offers anything wins. It offers its category (not of a split entry, only one
    the phone still lists), its note (not the automatic name, i.e. the merchant's or category's name) and its tags still listed.
    Only the form's **empty** fields are offered; nothing is filled on its own. Under the merchant a box shows
    "Like your entry of 10.11.2026:" and "Food · "Weekly shop" · Home", with **Use these** (fills those fields) and **Not now**
    (closes it until the form is opened again). It follows the merchant: picking another merchant shows that merchant's entry.
    Drafts saved from the form get no box. No schema change; nothing is logged or sent. Limit: it only sees the months the phone keeps.

#### Reading payment notifications
- **Android's rule.** An app can only read other apps' notifications with "Notification access", which the user switches on in
  Android's settings, and which then hands the app **every** notification. There is no narrower permission. So the app keeps the
  exposure small itself:
  1. **Off by default.** Settings → "Payment notifications". While off, the Android part (`PaymentNotificationListener`) is
     **disabled as a component**: even with access granted, Android does not start it and it receives nothing.
  2. **App filter first, in native code.** The listener holds the list of watched apps (package names). A notification from any
     other app is dropped at once: its title and text are not even read. Ongoing notifications (music, downloads) and group summaries
     are dropped too. (Android 15 additionally hides one-time codes from listeners like this one.)
  3. **Only title and text** of a watched app's notification are read (the long text if there is one), at most 1000 characters.
  4. **Encrypted at rest until the app takes it.** The listener cannot open the database (it has no Flutter engine), so it writes
     each capture as one file in the app's no-backup folder, encrypted with AES-GCM under a key that lives in the Android Keystore
     and never leaves it. At most 100 files wait; more are dropped (counted in the log). When the app is open, or the next time it
     is opened, it takes the files, turns them into drafts in **one database transaction**, and only then deletes the files. A
     crash in between makes no double draft (`capture_id` is unique).
  5. **The text is kept only on the draft** (`source_text`, inside the encrypted database), and goes away with the draft. It is
     never logged, never sent. Captures that match no mask and whose app does not want reminder drafts are thrown away right after
     the check.
  6. Nothing goes to the network. The only new manifest entries are the listener service (guarded by
     `BIND_NOTIFICATION_LISTENER_SERVICE`, which only the system holds) and a `<queries>` entry for launcher apps (to list apps to
     watch), not `QUERY_ALL_PACKAGES`.
- **Watched apps** (table `notification_apps`, schema 10): `package`, `label` (the app's name when it was added), `reminder_drafts`
  (when no mask matches: make a draft with only the date and the text; default **on**, so a message is never missed), `created_at`.
  Added from a list of the phone's apps; removed from the same screen (its masks go with it).
- **Masks** (table `notification_masks`, schema 10): `id`, `package`, `position`, `title_pattern`, `text_pattern` (each optional,
  at least one set), `type` (expense or income), `account_id`, `category_id` (both optional; prefilled in the draft).
  - A pattern is the notification text as it looks, with **placeholders**: `{amount}` (a number with an optional currency sign or
    code: `12,50 €`, `€12.50`, `EUR 1.234,56`), `{merchant}` (any text) and `*` (any text that is ignored). Upper/lower case and the
    number of spaces do not matter. A pattern may match a part of the text. Example: title `{merchant}`, text `{amount} with Visa*`.
  - The masks of an app are tried in their order; the first one where every set pattern matches wins.
  - **The amount** is read without `double`: the last `.` or `,` followed by one or two digits is the decimal point, other
    separators are thousands separators; a single separator followed by exactly three digits is a thousands separator. The currency
    is the sign or code in the text (`€`, `$`, `£`, `zł`, `Kč`, or a three-letter code such as `CHF`), else the mask's account's
    currency, else the family currency.
  - The mask editor has a **test box**: type or pick an example (the texts of this app's current drafts are offered) and see what
    the mask reads, before saving.
- **Status on the settings screen:** "Notification access: allowed / not allowed" with a button to Android's page. For APKs installed
  from a file, Android 13+ first greys that switch out; the screen explains: *Settings → Apps → Sure Companion → ⋮ → Allow restricted
  settings*.
- **Logging:** only event codes and counts (`notificationCapturesImported` with a count, `notificationCapturesDropped` with a count,
  `notificationReaderEnabled`, `…Disabled`). Never a package name, text, amount or merchant.
- **Files.** `lib/domain/draft.dart`, `lib/domain/notification_mask.dart` (the pattern matcher and amount reader, pure),
  `lib/data/repo/drafts_repository.dart`, `lib/data/repo/notification_rules_repository.dart`, `lib/state/drafts_controller.dart`,
  `lib/state/notification_reader_controller.dart`, `lib/security/notification_reader.dart` (the method channel),
  `lib/ui/notification_settings_screen.dart`, `lib/ui/notification_mask_editor_screen.dart`, the drafts section in
  `home_screen.dart`, the draft buttons in `entry_form_screen.dart`. Android: `PaymentNotificationListener.kt`, `CaptureStore.kt`,
  the channel in `MainActivity.kt`, the service and `<queries>` in the manifest.
- **Known limits.** Every app writes its messages differently, and an app update can change the wording: then the mask stops
  matching and (with reminder drafts on) a date-only draft with the text appears instead. A notification that is posted again with
  the same text within 10 minutes makes one draft only. English UI only. No notification "draft created" of our own.
- **Tested only with fakes:** the matcher, the amount reader, the drafts table, the import (with a fake native side), the screens.
  **Only on the phone:** Android delivering notifications to the listener, the Keystore encryption, the access switch and the
  "restricted settings" step, the component switching on and off.

### History filters (issue #50, decision Q26)
The history (screen 7) has a search box, a filters button and a sort button. Everything works on the entries the phone already holds (the
current month plus the older months the phone keeps, issue #70): nothing is sent to the server, nothing is stored, no schema change.
The choice is kept only while the screen is open.
- **Search box** (always visible): free text, any case; every word has to be found somewhere on the line: the note, the category (with its
  parent), the merchant (also one not created yet), the tags and the account names. Works at once while typing.
- **Filters screen** (button with a badge showing how many are on): accounts, categories, merchants and tags are closed lists that open to
  checkboxes (several choices each); **type** (all, expense, income, transfer); **period** (any date, last 7 days, last 30 days, this month,
  last month, or own dates with a calendar, either end may stay open); **amount** (at least, at most, or both; the size without sign, typed
  like in the entry form, empty or 0 means no limit). Choices of different kinds are combined with AND, several choices of one kind with OR.
  Categories, merchants and tags offer only what the loaded entries use (a category's parent too). Choosing a parent category also finds
  its subcategories. A transfer has no category, merchant or tag, so it is left out as soon as one of those filters is on; it matches an
  account filter by either of its two accounts. "Reset" empties the screen; "Show entries" applies it (a typo in an amount stays on the screen).
- **Chips** under the search box show each filter that is on; the x removes it, a tap reopens the screen, "Clear all filters" removes all.
  When nothing fits, the list says "No entries match" with a button to clear.
- **Sort button** (app bar): date newest first (default), date oldest first, amount largest first, amount smallest first. Date sorts keep the
  day headers. Amount sorts show one flat list and write the date in each line. The same amount: the newer date first.
- **The account chips** of earlier versions are gone; accounts are now one of the filters.
- **Known limits (on purpose):** filters only see the months that are loaded (the screen says so; "Load one older month" still works with
  filters on and the new month is filtered at once). The amount is compared as a number of minor units, whatever the currency (a family with
  several currencies should add an account filter). Searching does not look at amounts.
- **Tests:** `test/domain/history_filter_test.dart` (every rule), `test/ui/history_filter_screens_test.dart` (search, each filter, sorting,
  small phone with large text), the account test of `test/ui/transfer_screens_test.dart`. **Nothing here was tried on a real phone yet.**

### History rows, the + button and merchant look-alikes (issues #59 and #60)
- **History row (#59).** The big line is the entry's name (Sure's description). With a note it is the note; without one it already is the
  merchant's name (plan 5.3). New: **when the big line is a note and the entry has a merchant, the merchant's name is the first item of the
  small line** ("Amazon · Test Wallet · Groceries"). Without a note nothing is repeated.
- **+ button (#59).** The home screen's button is the normal-size round button in the bottom right corner (it was the large one).
- **Look-alike merchants for notification drafts (#60).** `lib/domain/merchant_match.dart` (pure, tested). Names are lower-cased, accents
  and punctuation removed, cut into words, and noise words ("Europe", "GmbH", "Ltd", "online" ...) dropped. Score: same words 90; all words
  of one name inside the other 80 (minus 2 per extra word); one a prefix of the other (3 letters or more) 70; a small spelling difference
  60. An exact match (100) is used silently as before. Otherwise the draft form **pre-selects the best look-alike** and shows under the merchant
  field: "Suggested from the notification, which said "Amazon Europe". Tap one to choose:" with up to 4 look-alikes and one more choice
  **Use "Amazon Europe" (new)**. Picking a merchant with the normal picker removes the box. No schema change; nothing is logged. Only drafts made
  from a notification use it (shortcuts and typing in the form are unchanged).


### Tags made in the app (issue #61, decision Q27)
- **What the owner sees.** In the tag picker (entry form, shortcut editor) a search box filters the tags. A name that no tag has shows
  **Create the tag "X"**. Tapping it makes the tag at once, on the phone, and selects it. Works offline. A tag the server does not have yet is
  written "X (new)" in the picker and on the form.
- **How it is stored (schema version 11).** New table `pending_tags` (`id` = a local UUID, `name`, `color`, `created_at`). Entries, drafts and
  shortcuts hold the local id in their `tag_ids` like any tag id, so the form, the shortcuts and the history need no special case. The tag
  list the screens read is the downloaded tags **plus** the pending ones. A name that already exists (ignoring case, also among the pending
  tags) never makes a second tag. The colour is one of Sure's ten tag colours, picked from the name (the same name always gets the same colour).
- **How it reaches the server.** `lib/sync/tag_creator.dart`, called by the uploader and the change uploader right before the merchant step
  (plan 6.2 step 4) for every pending tag among the entry's `tag_ids`: `POST /api/v1/tags` with `{"tag": {"name", "color"}}`. On 201 the local id is replaced by
  the server's id **in one database transaction** in entries, drafts and shortcuts, and the pending row is deleted. A pending tag that only a
  draft or shortcut uses is not sent until an entry with it is sent.
- **Safe to repeat.** Sure refuses a second tag with the very same name (422). Its check is **case-sensitive**: "GIFT" next to "Gift" is
  accepted (seen in the contract tests on a real Sure 0.7.6, 2026-11-26), so the phone itself avoids near-copies: a name that matches an existing or
  pending tag ignoring case never makes a new tag. On a 422 the app downloads the tag list and uses the tag with that exact name (else one that
  differs only in case); this also fixes "the answer was lost" and "the tag was made in the web app meanwhile". Only if the list has no such tag
  either, the entry becomes `needs_attention` (`tag_rejected`; the resolve screen offers "Remove the new tags"). No transaction request has left yet
  when this step fails, so it never causes an unclear state. Offline, 5xx and other failures: the entry waits (`tag_unavailable`), nothing is sent for the transaction.
- **Logging.** One new event code `tagCreated` with a count. Tag names are never logged.
- **Known limits / verified.** The request and answer of `POST /tags` (201 with `id`, `name`, `color`) are checked by the contract test against a real
  Sure 0.7.6 in CI. The 422 for the exact same name and the case-sensitive name check are checked there too (green on 2026-11-26). Still only tried with fakes: the offline flow on a phone. A pending tag
  cannot be renamed or deleted in the app. English only.

### Widgets rebuilt (issue #57, decision Q28)
*Replaced in large parts by "One widget, put together by the user" (decision Q40) at the end of this file.*

Changes to the home-screen widgets (issue #30 section above stays the base; where they differ, this section wins).
- **The strip ("add, drafts and shortcuts").** Resizable from 1 to 5 cells wide and **4 when added**. Cell 1 = Add, cell 2 = **Drafts**, cells 3 to 5 =
  the first three shortcuts in the user's order. Shortcut names may use **two lines**. The Drafts button is a grey circle when no draft waits and a **green
  circle with the number** on a white badge when some do ("99+" above 99). The app draws that picture (`renderDraftsTile`, same PNG path as the shortcut
  tiles, name `_drafts`) and writes the count as `drafts` in the snapshot. The count is only a number, so it is written **also while the app lock is on**
  (the lock still hides balances). A tap on Drafts opens the **oldest** draft's form (the one the home screen shows first); with no draft it only
  brings the app to its home screen.
- **The single button (1x1)** now asks when added: **Add transaction**, **Drafts** or one shortcut. The stored choice of widgets added before stays a
  shortcut id; the two new choices are stored as `@add` and `@drafts` (a shortcut id never starts with `@`).
- **The balance widget (the owner calls it the budget widget).** Two ways, chosen when it is added: **"Each account next to the others"** (accounts may
  have different currencies) and **"One total"** (what it always did; one account shows its balance; same currency only). Widgets added before this
  change keep working as **total**. In "each" the accounts fill the widget by its size: up to **5 columns and 2 rows** (columns follow the width in cells,
  rows the height), in the order of the home screen; accounts that do not fit are not shown (resize the widget to see more). A tap on one account opens a
  **new entry with that account chosen**; a tap anywhere else, and a tap on a total, opens the app. The new entry is pushed on top of the app's home
  screen, so Back leads to the app's home screen (an entry being typed is never thrown away, same as for Add and shortcuts). An account that is no longer on
  the home screen gives a short message instead. With the app lock on the widget still shows only "Open Sure Companion".
- **Files.** Dart: `widget_snapshot.dart` (`drafts`, `WidgetLaunchKind`, the `drafts` and `account` actions), `widget_sync_controller.dart`,
  `widget_tiles.dart` (`renderDraftsTile`), `widget_launch_listener.dart`, `home_widgets.dart`. Kotlin: `WidgetData.kt`, `ShortcutsStripWidget.kt`,
  `SingleShortcutWidget.kt`, `BalanceWidget.kt`, `PickShortcutActivity.kt`, `PickAccountsActivity.kt`, `MainActivity.kt`; resources: `widget_strip.xml`,
  `widget_single.xml`, `widget_balance.xml`, `ic_widget_drafts.xml`, `widget_info_strip.xml`, `widget_info_balance.xml`, `strings.xml`.
- **Known limits / not run here.** The Dart side runs in `test/ui/widget_flows_test.dart`, `test/domain/widget_snapshot_test.dart` and
  `test/repo_rules_test.dart` (names match on both sides). **Nothing of the Kotlin side, the layouts, the resizing, the pickers or the Back button was
  run**: the sandbox has no Android SDK, so only the Actions build checks that it compiles. English only. Widgets of an older version redraw on the next
  start of the app.

### Widgets resized (issue #67, decision Q32)
*Replaced in large parts by "One widget, put together by the user" (decision Q40) at the end of this file.*

Changes to the three home-screen widgets (the two sections above stay the base; where they differ, this section wins). Mock-ups that were
reviewed with the owner: `docs/mockups/widgets-review.html`.
- **Size is read, not guessed.** The old rule "a cell is about 70 dp" is gone (Samsung cells are bigger and change with the grid). `WidgetData.size()`
  takes the size Android reports for the current orientation (portrait: smallest width, largest height; landscape: the other way). A widget at least
  **150 dp high counts as two rows**. Before Android has told the size, each widget draws its size when added.
- **The strip** can be **one or two rows** high (`resizeMode` both ways, up to 240 dp high). A row holds as many buttons as fit at **64 dp or more** each
  (at most 5), the second row continues the same order (Add, Drafts, shortcuts), so a full two-row strip has up to 10 buttons. On a Samsung 4×5 grid a
  4-cell strip may hold 5 buttons per row (as before). The pictures take the room they have: 28 to 60 dp, names 11 or 12 sp.
- **The single button** can be resized from **1×1 to 2×2**. Square or tall: picture over the name, 32 to 80 dp, name up to 16 sp at 2×2. Wide (about
  2×1, with the name on): the name sits right of the picture. The whole widget is the tap area.
- **Names on or off** per widget (`names_<id>` in the widget preferences, on unless switched off). The strip has a small settings screen for it
  (`StripSettingsActivity`, "Settings" on a long press; on Android 12 and newer the strip is placed without it, `configuration_optional`; older
  Android shows it once when the strip is added). The single button has the switch at the top of its picker. Without names the pictures get bigger.
  Choosing and ordering the strip's buttons is **not** part of this (owner: "not yet").
- **The balance widget, "each account".** One row high: the accounts side by side, as many as fit at **76 dp** each (at most 5); accounts that do not fit
  are **not** shown and there is **no "+ more" box** (the owner resizes the widget, or adds a second one with other accounts). Two rows high: a **list**,
  one account per line (name left, amount right), up to 8 lines as the height allows, under a "Balances … as of" header. A tap on a line or a box opens a
  new entry with that account (as before). "One total" is unchanged. Amounts **get smaller to fit** (Android auto-size, Android 8 and newer) instead of
  being cut with "…"; in the list the name gives way to the amount. Up to 240 dp high (was 150 dp, too low for two Samsung rows).
- **Look.** The widgets **follow the phone's light or dark mode** (`values/widget_colors.xml`, `values-night/widget_colors.xml`), neutral colours,
  background 95% opaque, names in a medium-weight font. On Android 12 and newer the corners match the phone's own widgets
  (`drawable-v31/widget_background.xml`) and the widget picker shows a preview (`widget_strip_preview.xml`, `widget_balance_preview.xml`, the single
  button's own layout). No wallpaper colours and no transparency setting (owner: follow the phone).
- **Sharper pictures.** Shortcut and Drafts pictures are drawn at **256 px** (`widgetTilePx`, was 96), sharp up to about 72 dp on a 3.5× screen. At most
  10 pictures of about 10 to 20 KB each are stored, and at most 10 are in one widget update (about 2.6 MB of bitmap memory, well under Android's limit).
- **Android versions.** Picture sizes are set from code only on **Android 12 and newer** (`setViewLayoutWidth`); older phones keep 40 dp pictures, but
  get the rows, the list and the names switch.
- **Files.** Dart: `widget_tiles.dart`, test `test/ui/widget_tiles_test.dart`. Kotlin: `WidgetData.kt`, `ShortcutsStripWidget.kt`,
  `SingleShortcutWidget.kt`, `BalanceWidget.kt`, `PickShortcutActivity.kt`, new `StripSettingsActivity.kt`, `AndroidManifest.xml`; resources:
  `widget_strip.xml`, `widget_single.xml`, `widget_balance.xml`, the two preview layouts, `widget_background.xml` (+ `-v31`), `widget_colors.xml`
  (+ night), the three `widget_info_*.xml`, `strings.xml`.
- **Known limits / not run here.** Only the picture size is tested here. **The Kotlin side, the layouts, the resizing, the light/dark look and the
  settings screens were not run**: no Android SDK in the sandbox, so only the Actions build checks that it compiles. The dp limits (150, 64, 76) are
  estimates for Galaxy phones; launchers differ. Widgets placed before this version keep working (names on) and redraw on the next app start.


### Split between accounts (issue #58, reworked by issue #69, decision Q29)
- **What the owner sees (issue #69: the same rows as the split by category).** On a **new** expense or income, a **small outlined split button**
  (the same two-way arrow as next to the category field) sits to the right of the account picker. *(Since issue #87: a labelled
  text button "Split between accounts" under the account picker.)*
  1. The main amount field stays and is the **total** ("Total amount").
  2. Pressed: the account field gives way to rows. Row 1 = `+` button, amount, account drop-down (the account chosen so far is kept); row 2 =
     `X` button, amount, account drop-down (empty). `+` adds a row (never more rows than accounts that could fill them), `X` removes one; with
     **one** row left the split is off and the plain account field comes back with that row's account.
  3. **The last row fills itself in** exactly like the category split (total minus the other rows, until the user types there).
  4. The line under the rows says "x still to assign" / "x too much" / "The parts add up to the total". **Sending needs the parts to add up
     exactly**, every part an amount and an account; otherwise nothing is saved and red text says what is missing.
  5. **It can be kept as a draft**, also while the parts do not add up or rows are empty (only a typed amount must be valid). Opening the draft
     brings the rows back; an account that is gone or in another currency comes back empty. (The split by category can be a draft too.)
  6. **Only accounts in the first row's currency** can be chosen in the other rows (the parts add up to one total). The button only shows when
     there is such an account. Changing the first row to another currency empties the rows whose account no longer fits.
  7. Date, category, merchant, tags and note are shared. **Not together with a split by category**: while one is on, the other's button is off
     and a line says so. Not for transfers (the Transfer switch drops the split), not when changing an entry.
  8. **Fixes from the review of PR #72:** a draft whose first account is gone (and no other account can take its place) still opens
     with its rows, the first row empty, so saving the draft again keeps them; the amount the form filled into the last row is not
     kept in a draft, so a reopened draft's last row follows the total again; Save never does nothing silently: a row whose account
     is gone by now (or repeats another row's) asks for an account again ("Choose an account for every part."); choosing a first row
     in another currency also empties the amounts that do not fit that currency (`12,50` in yen).
- **What is made.** One ordinary entry per row, all in **one database write** (`EntriesRepository.createSplitLocal`): never one without the others. Each has its own
  local id, its own `external_id`, its own account and amount, and sends, changes and deletes on its own like any entry. **Nothing links them afterwards**
  (no group id, no schema change). The "most used" count counts both; the note for the suggestions is remembered once; the account the form opens with
  next time is the first one.
- **Sending.** One sync sends both (plan 6.2). If one account refuses or fails, the other is still sent; the failed one waits or needs attention exactly like
  any entry (plan 6.3, 6.4), and the "uncertain send" locks apply per entry and account. The "Saved" message reports the first part that is not on the server.
- **Known limits.** Because the two entries are not linked, editing or deleting one does not touch the other. A split with a new merchant or a new tag
  uses the same name or local tag for both: the server finds or creates the merchant by name, and a new tag is made once (the first entry that is sent
  replaces the local id in both). English only.
- **Files (issue #69).** The rows reuse `SplitEditor` (`lib/ui/split_editor.dart`, a row's `choiceId` is a category or an account) and `SplitRows`
  (`lib/ui/widgets/split_rows.dart`, the field right of the amount is passed in). Drafts: `DraftSplitPart` in `lib/domain/draft.dart`, the columns
  `drafts.account_split` and `drafts.category_split` (schema version 13; drift migration and test).
- **Tested only with fakes.** The repository, the sync with two accounts (including one account refusing), the drafts and the form (`test/data/entries_repository_test.dart`,
  `test/sync/split_test.dart`, `test/data/drafts_repository_test.dart`, `test/ui/split_editor_test.dart`, `test/ui/m6_screens_test.dart`) run against fakes.
  Not run against a real Sure or on a phone.

### Keep the transaction history (issue #70, decision Q31)
- **What changed.** The older months are no longer dropped at the start of a session (`pruneSyncedBefore` is gone). `EntriesRepository`
  stores the first day of the oldest month downloaded (`historyKeptFrom` / `keepHistoryFrom`, `settings` key `history_kept_from`; it only
  ever moves back). Every successful download of the current month and every "Load one older month" (also an empty one) moves it.
  `EntriesController.historyPeriod` runs from that day to the end of the current month; "Load older" asks for the month before it.
- **Update from the server.** `TransactionsSync.run` downloads the current month as before, then, on the first successful download of a
  session or when `SyncController.refresh` (pull down) asked for it, `refreshOlderMonths` reads all kept older months in one request series
  and merges them view-only with the normal rules (a missing transaction is removed only when the list is complete). A failure is ignored:
  the automatic refresh is tried once per session (not again on every resume), a pull down tries again, and a pull down whose month
  download failed asks again with the next download.
- **Update from an earlier version.** Older months loaded before issue #70 have no `history_kept_from`; the first download after the
  update starts the history at the first day of the period that holds the oldest of them (`oldestOlderDate`), so they show and are
  refreshed.
- **Known limits.** One request per 100 transactions of the kept history on each refresh (at most 20 pages; a longer list is not complete,
  so nothing is removed from it, only added and updated). A transaction dated before the oldest kept month (typed with an old date on the
  phone) still leaves the history once it is on the server. The kept months only grow; there is no button to drop them.
- **Tests (fakes only):** `test/sync/older_history_test.dart` (kept across sessions, web change / delete / add arrive, one extra request per
  session and per pull down, none without older months, the month that ends stays, a failed refresh is not repeated on every download,
  a failed pull down asks again, older months of an earlier version are kept). Not run against a real Sure or on a phone.

### Two halves on a wide screen (issue #102, decision Q36)
- **When.** The screen is split when its **smallest side is at least 600 dp** (`isTwoPaneSize` in `lib/ui/panes.dart`): an unfolded
  foldable (Galaxy Z Fold 6: about 700 dp) and a tablet. A phone held sideways (smallest side about 360 to 410 dp) stays one screen.
  Folded, everything is as before.
- **Where.** At the fold or hinge Android reports when it runs from top to bottom (`MediaQuery.displayFeatures`), so nothing lies in the
  crease; otherwise in the middle, with a thin line. A fold across the screen (tabletop) is not used.
- **What shows.** The **newest two pages** side by side: the newest on the right, the one before it on the left. With only the home
  screen open, the right half shows the **history**. Opening a page **from the left half replaces the right half**; opening one **from
  the right half moves the right page to the left** and the new one comes on the right. Back (the phone's back gesture) closes the right
  page; the left page moves back to the right. The left page shows no back arrow (Back always closes the newest page).
  This gives, among others: home + history, home + new entry, home + settings, settings + a settings page, history + the tapped entry
  (the history moves left with its filter and order), the waiting list + the resolve screen, shortcuts + the shortcut editor,
  notification settings + a watched app or a mask.
- **What stays full-screen.** The category, merchant, tag and app pickers, the history filter, sign-in and API key screens, and dialogs.
- **Nothing typed is lost.** Older pages stay alive (hidden), so folding and unfolding keep every page as it was, a half-typed entry
  included. Replacing a **form** on the right (entry form, resolve's edit, shortcut editor, mask editor) from the left half first asks
  "Close the form on the right?" ("Keep it" / "Close it"). A home-screen widget's request still opens **on top** and never replaces
  anything.
- **How.** `PaneController` (a `NavigatorObserver`) keeps a copy of the page stack; `PaneScope` (between the lock and the Navigator)
  decides wide or not and where the split is; `PaneRoute` is a page that, split, is not opaque, has no invisible barrier over the other
  half and places itself with `PaneFrame`; on one screen it moves exactly like a `MaterialPageRoute`. The first page is a `PaneRoute` too
  (`onGenerateRoute`). Screens open pages with `openPane` (or `pushPane` for widget requests); pickers keep `Navigator.push`.
- **Tests (fakes only):** `test/ui/panes_test.dart` (split rule, home + history, replace from the left, shift from the right, back, left
  half tappable, form replaced only after asking, history beside home moves left, fold and unfold keep typed text, split at a hinge,
  tabletop fold ignored). Not yet run on a foldable.
- **Known limits.** Switching halves has a short fade, no sliding. Pickers cover both halves. The history filter is not kept when the
  phone is folded while only home + history show (the history beside home is rebuilt).

### Sure's look and words (issue #101, decision Q37)
- **Compared with:** Sure v0.7.6 at a narrow portrait width (the web app's phone layout: `app/views/layouts/application.html.erb`,
  `transactions/`, `entries/_entry_group.html.erb`, the design system in `app/assets/tailwind/sure-design-system/`) and Sure's own
  mobile app (`mobile/lib/theme/`).
- **Words.** The app uses Sure's English words: **transaction** (not "entry") in every text, the list is **"Transactions"**, the form
  **"New transaction"** / **"Edit transaction"**, home **"Recent transactions"** and **"+ New transaction"**, and the field that fills
  Sure's `name` is **"Description"** (was "Note"; also "Earlier descriptions" for its suggestions and in shortcuts and resolve).
  Expense / Income / Transfer, Account, Amount, Category, Date, Merchant, Tags were already Sure's words. Only the texts changed:
  code names and l10n keys stay (`entryTitle`, `Entry`, …).
- **Colours and shapes.** `lib/app/sure_tokens.dart` (copied from Sure, plan 4.2) holds Sure's light and dark palettes;
  `buildTheme` maps them onto Material: page = Sure's `surface`, cards, dialogs and fields = `container`, grey boxes =
  `containerInset`; `primary` = Sure's main button colour (near-black in light mode, white in dark mode), so filled buttons, the
  + button and switches look like Sure's; text buttons and outlined buttons use the text colour. `AppColors` takes Sure's `success`
  green (income, online), `info` blue (transfers) and text colour (expenses). Section headings are Sure's secondary grey. Corners:
  buttons 10 px, cards 12 px, text fields 8 px. The type tabs (Expense / Income / Transfer) are a neutral pill like Sure's.
- **Font.** Geist (Regular, Medium, SemiBold, Bold) in `assets/fonts/`, with its `OFL.txt` (also shown in the app's licence list).
- **Transactions list.** Day groups as in Sure: `_DayHeader` and `_BoxPart` in `lib/ui/history_screen.dart` draw, line by line (the list
  stays lazy), a grey box per day with the header "TODAY · 3" and the day's total, and a card with the lines inside. `dayTotals`
  (`lib/domain/transfer.dart`): income plus, expenses minus, per currency, transfers left out. A screen reader hears the header in
  normal case: "Yesterday, 2 transactions, total 2,00 €". Sorted by amount: one box, no header.
- **Category badges.** `CategoryAvatar` draws the icon (or the first letter) in the category's colour on `categoryTint` (the colour at
  20 % in dark mode, 12 % in light mode, over the page colour; grey without a colour). `TransferAvatar` the same in blue. The
  home-screen widgets kept their filled tiles until Q40.
- **Not taken (later, ask first):** Sure's bottom navigation bar and its summary card (count, income, expenses) above the list.
- **Tests (fakes only):** theme rules (`test/ui/interface_rules_test.dart`), tinted badge (`test/ui/category_icon_test.dart`), amount
  colours (`test/ui/home_layout_test.dart`), day groups, totals and spoken header (`test/ui/history_screens_test.dart`), `dayTotals`
  (`test/domain/transfer_test.dart`); all tests that look for a text use the new words.

### Monthly stats (issue #106, decision Q38)
- **What.** A month's expenses and income by category, for the accounts listed on the home screen, without any Sure budget: a small
  card on home (this month) and the stats screen (plan 13, screen 14). Computed on the phone from its own copy
  (`computeMonthStats` in `lib/domain/month_stats.dart`), so it works offline; only `lib/sync/` talks to the server, as before.
- **Why not Sure's budgets or reports.** A Sure budget is a plan for the whole family; without one there is nothing to show, and it
  cannot be limited to some accounts. Sure v0.7.6 has no reports endpoint; `/cash_flow` and `/spending_vs_normal` count the whole
  family and need the server. Checked again against v0.7.7 and v0.7.8-alpha.4 (2026-12-17): nothing new for this.
- **What counts** (the rules of Sure's reports, `IncomeStatement::ScopedTransactionsQuery`):
  - the calendar month, up to today (a planned entry later in the month does not count), and only accounts with "On the home screen"
    (or, with the header's toggle on "All", every account added to the app: the phone downloads entries of those only);
  - entries waiting to be sent count; one about to be deleted does not;
  - Sure's kinds `funds_movement` (a transfer between own accounts), `cc_payment` and `one_time` do not count; `loan_payment` and
    `investment_contribution` count as expenses whatever their direction (Sure's default family setting; the API does not say when
    a family turned it off); everything else counts as what it is;
  - an entry Sure marks `excluded` does not count, which leaves out the original of a split made in the web app (its parts count);
  - a split made on the phone counts with each part in its category (Sure marks its original excluded, but the phone keeps it as one
    entry with its parts);
  - a transfer made on the phone does not count, unless Sure reports a half as a loan payment; a web transfer stored before
    version 14 (no kind yet) does not count;
  - a subcategory counts in its parent's slice; entries without a category form one grey "Uncategorized" slice; a category the phone
    does not know keeps its own slice ("Unknown category");
  - only the family's main currency; entries in other currencies are left out and a note says how many (several currencies:
    issue #105).
- **Months.** Every month the phone keeps (issue #70) shows at once. Going back to the month before the oldest one kept downloads it
  on arrival, like "Load older" (`EntriesController.loadOlder`, one month per step, at most 24 back); offline the screen says "Not
  downloaded yet" with a "Download" button. The back arrow waits until the month shown is on the phone.
- **The status line moves** into the header (see screen 3): it had to make room for the card, and the owner asked for it.
- **Database:** `entries.kind` and `entries.excluded` (schema version 14, migration and test). Stored by the download, the answer to
  a create or change, and the link of a sent entry; a row whose kind or mark changed is updated even when nothing else changed.
- **Tests (fakes only):** `test/domain/month_stats_test.dart` (every rule above), `test/data/entries_changes_test.dart` (kind and
  mark stored and filled in), `test/data/migration_test.dart` (v13 to v14), `test/ui/stats_screens_test.dart` (card, rings, switch,
  blink, month download online and offline, swipe, offline entry, largest text), `test/ui/home_layout_test.dart` (header chip,
  order), `test/ui/accessibility_test.dart`. Not yet checked against a real Sure.
- **Known limits.** Until the first download after the update, entries stored before have no kind: web transfers are left out, but a
  loan payment, a one-time entry or an excluded entry made in the web app counts as a normal entry, and both the original and the
  parts of a web split count. Sure's setting "investment contributions are not spending" cannot be read through the API.
  The rings have no animation when switching.

### Second design review (decision Q39)

Rules every screen follows, with the one place in the code that holds each:

- **Unsaved changes:** `LeaveGuard` (`lib/ui/widgets/leave_guard.dart`) around every form. It compares what the user can change with how
  the form was opened. `PaneRoute` asks the same guard before the other half replaces a form.
- **Deleting, removing, discarding:** `confirmDestructive` (`lib/ui/widgets/destructive.dart`).
- **The small line under a transaction:** `entryDetailLine` and `transferDetailLines` (`lib/ui/entry_details.dart`); a category's name
  comes from `categoryText`.
- **Expense, income, transfer:** `TypeTabs` (`lib/ui/widgets/type_tabs.dart`).
- **Bottom of a scrolling page:** `pagePadding` (`lib/ui/widgets/page_padding.dart`) keeps clear of Android's button bar.

Only screens changed: nothing in the queue, the sync, the database or what is sent to the server. Tests:
`test/ui/design_review_test.dart`.

### One widget, put together by the user (decision Q40)
Where this differs from the three older widget sections, this one wins. The file the app writes, the taps and the privacy rules stay as there.

- **One widget.** `WidgetConfig` (Kotlin and Dart, the same JSON: `buttons`, `accounts`, `total`, `names`) says what a widget shows.
  It is stored per widget as `config_<id>` in the widget preferences. The three provider classes (`SureWidget.kt`) only differ in the
  size when added and in what they start with; **their names must stay**, because Android finds a placed widget by its class name.
- **Widgets placed before.** Without a `config_<id>`, `WidgetConfig.initial` reads the old keys (`single_`, `balance_`,
  `balance_mode_`, `names_`), so an old widget shows what it showed. The new form is written when its settings are saved.
- **What fits.** `WidgetPlan` holds all sizes and rules, without Android classes: two rows from 150 dp; a button at least 60 dp wide
  (56 dp next to balances), at most 5 in a row; a balance at least 88 dp wide or 30 dp high. In a flat widget the width is handed out in
  turns: a balance, a button, a balance, … Amounts get smaller to fit (Android 8 and newer); one that still does not fit ends in "…",
  never in a wrong number. Names of several words get two lines where there is room, and are left out in a widget that is too low.
  The phone's text size counts.
- **Drawing.** `WidgetRenderer` builds every widget from small layouts (`widget_flat`, `widget_tall`, `widget_buttons` as the frame;
  `widget_balance_*` and `widget_button*` inside), so there is one place for the look. Colours are Sure's tokens
  (`widget_colors.xml`; a test compares them with `sure_tokens.dart`). New, Drafts (with its number) and the warning sign are Android
  drawings that follow dark mode; the app only draws the shortcut pictures, on a see-through tint that fits both modes.
- **Settings.** `WidgetSettingsActivity` shows a Flutter screen of its own (`widgetSettingsMain` in `main.dart`,
  `lib/ui/widget_settings_screen.dart`). It starts without the app's plugins, database, key or network and knows only the widget file.
  The picture on top is drawn by the same `WidgetRenderer`, so it is what the home screen will show. With the app lock on, screenshots
  of it are blocked.
- **Shortcuts and accounts that are gone** are left out of the widget and dropped from the choice when its settings are saved.
- **Tests.** `test/domain/widget_config_test.dart`, `test/ui/widget_settings_screen_test.dart` (with a fake Android side),
  `test/repo_rules_test.dart` (names on both sides, colours, resources).
- **Known limits.** The Kotlin side has no automated test in Actions; only the build checks it. (While building, the widgets were drawn
  with Android 12's own code in many sizes, in light and dark mode and with large text, and looked at.) A widget is as fresh as the last time
  the app was open. Android 7 to 11 show the button pictures at one size (40 dp).
