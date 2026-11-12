# Sure API findings (for a Flutter cash-transaction / budget client)

> Note: this was written from a newer `main` commit. The server runs **v0.7.6**; the facts the app relies on were re-checked against tag `v0.7.6` (commit `605d002`) in `docs/plan.md` section 1, which takes precedence (e.g. no `/api/v1/version` in 0.7.6, `POST /merchants` is CSV-only, the rate limit is off on self-hosted servers).

Source: `we-promise/sure` at commit `426fefe9dc55fd7716a5310c2e26920c5839d922` (2026-11-10, default branch, shallow clone). Read-only; nothing in that repo was modified.
Routes: `config/routes.rb` (`namespace :api / :v1`, ~line 808). Controllers: `app/controllers/api/v1`.

All paths are relative to the server root, e.g. `https://your-sure-host/api/v1/...`. Responses are always JSON. Lists are paginated with `page` and `per_page` (default 25, max 100).

Legend for the "Need" column: **AUTH** = login/API-key auth, **ACC** = list accounts, **CAT** = list categories, **TX** = create/edit/delete transactions, **BUD-R** = read budgets, **BUD-W** = edit budgets (none exist, see section 2).
Scope column: `read` = needs `read` or `read_write`; `write` = needs `read_write`; `none` = unauthenticated.

## 1. Endpoints under `app/controllers/api/v1`

### Auth (`auth_controller.rb`)

| Method | Path | Scope | Purpose | Need |
|---|---|---|---|---|
| POST | `/api/v1/auth/login` | none | Email + password (+ `otp_code` if MFA) and a `device` object; returns access token, refresh token and user. | **AUTH** |
| POST | `/api/v1/auth/refresh` | none | Exchange `refresh_token` for a new access/refresh pair (old token revoked). | **AUTH** |
| POST | `/api/v1/auth/signup` | none | Create a user/family and return tokens. | |
| GET | `/api/v1/auth/sso_providers` | none | List SSO providers the server accepts for mobile login. | |
| POST | `/api/v1/auth/sso_exchange` | none | Exchange an SSO one-time code for tokens. | |
| POST | `/api/v1/auth/sso_link` | none | Link an SSO identity to an existing account. | |
| POST | `/api/v1/auth/sso_create_account` | none | Create an account from an SSO identity. | |
| PATCH | `/api/v1/auth/enable_ai` | write | Turn on AI features for the user. | |

### Core finance data

| Method | Path | Scope | Purpose | Need |
|---|---|---|---|---|
| GET | `/api/v1/accounts` | read | Paginated list of accounts visible to the user. | **ACC** |
| GET | `/api/v1/accounts/:id` | read | One account. | ACC (optional) |
| GET | `/api/v1/categories` | read | List categories (filterable, paginated). | **CAT** |
| GET | `/api/v1/categories/:id` | read | One category. | CAT (optional) |
| POST | `/api/v1/categories` | `read_write` | Create a category (422 if the family's categories are locked; guests rejected). | |
| GET | `/api/v1/transactions` | read | List transactions with filters (`search`, dates, account, etc.). | TX (to show list) |
| GET | `/api/v1/transactions/:id` | read | One transaction. | TX |
| POST | `/api/v1/transactions` | write | Create a transaction. Body under `transaction`: `account_id` (required), `date`, `amount`, `name`, `currency`, `nature` (`income`/`inflow` or `expense`/`outflow`; other/absent = amount used as given), `category_id`, `merchant_id`, `notes`, `tag_ids[]`, `user_modified`. Optional `external_id` + `source` for idempotent creates. | **TX** |
| PATCH/PUT | `/api/v1/transactions/:id` | write | Update a transaction. | **TX** |
| DELETE | `/api/v1/transactions/:id` | write | Delete a transaction. | **TX** |
| GET/POST/PATCH/DELETE | `/api/v1/transactions/:transaction_id/split` | read / write | Show, create, update, remove a transaction split. | |
| GET | `/api/v1/budgets` | read | List budgets (filter `start_date`, `end_date`). | **BUD-R** |
| GET | `/api/v1/budgets/:id` | read | One budget, with budget categories and derived amounts. | **BUD-R** |
| GET | `/api/v1/budget_categories` | read | List per-category budget lines (filter `budget_id`, `category_id`, dates). | **BUD-R** |
| GET | `/api/v1/budget_categories/:id` | read | One budget category line. | **BUD-R** |
| GET | `/api/v1/merchants`, `/merchants/:id` | read | List / show merchants. | |
| POST | `/api/v1/merchants` | write | Create a merchant. | |
| GET | `/api/v1/tags`, `/tags/:id` | read | List / show tags. | |
| POST/PATCH/DELETE | `/api/v1/tags`, `/tags/:id` | `read_write` | Create, update, delete tags. | |
| GET | `/api/v1/balances`, `/balances/:id` | read | Account balance history. | |
| GET | `/api/v1/balance_sheet` | read | Assets / liabilities / net worth. | |
| GET | `/api/v1/cash_flow` | read | Server-calculated cash flow. | |
| GET | `/api/v1/spending_vs_normal` | read | Spending compared with the usual. | |
| GET | `/api/v1/insights` | read | List insights. | |
| PATCH | `/api/v1/insights/:id/acknowledge` | write | Acknowledge an insight. | |
| GET | `/api/v1/family_settings` | read | Family settings (currency, month start day, etc.). | |
| GET | `/api/v1/holdings`, `/holdings/:id` | read | Investment holdings. | |
| GET/POST/PATCH/DELETE | `/api/v1/trades`, `/trades/:id` | read / write | Investment trades (list, show, create, update, delete). | |
| GET | `/api/v1/transfers`, `/transfers/:id` | read | Transfers between accounts. | |
| GET | `/api/v1/rejected_transfers`, `/rejected_transfers/:id` | read | Transfer matches the user rejected. | |
| GET/POST/PATCH | `/api/v1/valuations`, `/valuations/:id` | read / write | Account valuations (list, show, create, update). | |
| GET/POST/PATCH/DELETE | `/api/v1/recurring_transactions`, `/:id` | read / write | Recurring transactions. | |
| GET | `/api/v1/securities`, `/securities/:id` | read | Securities. | |
| GET/POST | `/api/v1/security_prices`, `/security_prices/:id` | read / write | Security prices (create is self-hosted only, guests rejected). | |
| GET | `/api/v1/rules`, `/rules/:id` | read | Rules. | |
| GET | `/api/v1/rule_runs`, `/rule_runs/:id` | read | Rule execution history. | |

### Import / export / sync / admin

| Method | Path | Scope | Purpose |
|---|---|---|---|
| GET/POST | `/api/v1/imports`, `/imports/:id` | read / write | List, show, create imports. |
| POST | `/api/v1/imports/preflight` | read | Validate an import before creating it. |
| GET | `/api/v1/imports/:id/rows` | read | Rows of an import. |
| GET/POST | `/api/v1/import_sessions/:id`, `/import_sessions` | read / write | Chunked import sessions (show, create). |
| POST | `/api/v1/import_sessions/:id/chunks` | write | Upload a chunk. |
| POST | `/api/v1/import_sessions/:id/publish` | write | Publish the session. |
| GET/POST | `/api/v1/account_statements`, `/:id` | read / write | Account statements (needs statement-manager permission). |
| GET/POST | `/api/v1/family_exports`, `/:id` | read / write | Family exports (admin only). |
| GET | `/api/v1/family_exports/:id/download` | read | Download an export (admin only). |
| POST | `/api/v1/sync` | write | Trigger a family sync. |
| GET | `/api/v1/syncs`, `/syncs/:id`, `/syncs/latest` | read | Sync history / status. |
| GET | `/api/v1/provider_connections` | read | Bank-provider connections. |
| GET | `/api/v1/usage` | read | API usage / rate-limit info. |
| GET | `/api/v1/version` | read (public for the public version request) | Server version. |
| POST/DELETE | `/api/v1/push_subscriptions`, `/:id` | write | Register / remove a push subscription. |
| GET | `/api/v1/users/reset/status` | read | Status of a data reset (admin). |
| DELETE | `/api/v1/users/reset` | write | Reset family data (admin, destructive). |
| DELETE | `/api/v1/users/me` | write | Delete own account (destructive). |

### Chat (needs `ai_enabled`)

| Method | Path | Scope | Purpose |
|---|---|---|---|
| GET/POST/PATCH/DELETE | `/api/v1/chats`, `/chats/:id` | read / write | AI chats. |
| POST | `/api/v1/chats/:chat_id/messages` | write | Send a message. |
| POST | `/api/v1/chats/:chat_id/messages/retry` | write | Retry the last message. |

### FinanceKit (Apple-side bank data; not relevant to this client)

`GET /api/v1/financekit/capabilities`, `POST/GET/DELETE /api/v1/financekit/connections[/:id]`, `PUT .../connections/:id/account_mappings/:source_id`, `POST .../connections/:id/{activate,credential,repair}`, `GET/PATCH .../connections/:id/conflicts[/:id]`, `POST/GET /api/v1/financekit/publishers/:publisher_id/batches[/:batch_id]`. Scope is `read` for GET/HEAD and `write` for everything else.

`test_controller.rb` only has routes in the Rails test environment.

### Minimum set for your client

- **Login / key auth:** `POST /auth/login`, `POST /auth/refresh`, or just send `X-Api-Key` (section 3). `GET /accounts` is a cheap way to validate a pasted key.
- **Accounts:** `GET /accounts`.
- **Categories:** `GET /categories`.
- **Transactions:** `POST /transactions`, `PATCH /transactions/:id`, `DELETE /transactions/:id`, and `GET /transactions` to show what was entered.
- **Budgets (read):** `GET /budgets`, `GET /budgets/:id`, `GET /budget_categories`, `GET /budget_categories/:id`.
- **Budgets (edit):** nothing in the API. See section 2.

## 2. Are budgets available through the API?

**Read: yes. Write: no.**

- `GET /api/v1/budgets` and `/budgets/:id`, and `GET /api/v1/budget_categories` and `/budget_categories/:id`, exist (routes at `config/routes.rb` lines 837-838; `resources ..., only: [ :index, :show ]`). Controllers: `budgets_controller.rb`, `budget_categories_controller.rb`. They need the `read` scope.
- There are **no** create/update/delete budget endpoints in the API. The code comment in `budgets_controller.rb` says it directly ("this API is read-only"), and `mobile/lib/services/budgets_service.dart` is documented as "Read-only client for the budgets API".
- Visibility: the household budget (`user_id` nil), the caller's own personal budget, and personal budgets whose owners shared them with the caller (`BudgetShare`).
- Budget fields: `id`, `start_date`, `end_date`, `name`, `currency`, `initialized`, `current`, `budgeted_spending[_cents]`, `expected_income[_cents]`, `allocated_spending[_cents]`, and derived `actual_spending`, `actual_income`, `available_to_spend`, `available_to_allocate` (each with a `_cents` twin and a formatted string).
- Budget-category fields: `id`, `budget_id`, `currency`, `subcategory`, `inherits_parent_budget`, `rollover_enabled`, `budgeted_spending[_cents]`, `display_budgeted_spending[_cents]`, derived `actual_spending`, `rolled_over_amount`, `available_to_spend` (with `_cents`), and a nested `category` (`id`, `name`, `color`, `lucide_icon`, `parent_id`).
- Caveats: derived amounts are omitted from list responses, so the official mobile app fetches each budget and each budget category with the show endpoint to get actuals (see `budgets_provider.dart`). `GET /budget_categories` also recomputes rollover chains, so a read can write.

**What the web app uses for editing** (session-cookie, CSRF-protected HTML/Turbo controllers, not API-key accessible):

- `PATCH /budgets/:month_year` (`BudgetsController#update`) sets `budget[budgeted_spending]` and `budget[expected_income]`.
- `POST /budgets/:month_year/copy_previous` copies the previous month's budget.
- `PATCH /budgets/:month_year/budget_categories/:id` (`BudgetCategoriesController#update`) sets `budget_category[budgeted_spending]` and `rollover_enabled`.
- `POST /budgets/:month_year/budget_categories/move` moves an amount between categories (`budget_category_move[amount]`).

(`:month_year` is a month identifier, not a UUID.) Using these from a client would mean emulating a browser login session and CSRF tokens. That is fragile and I would not do it. Realistic options for a client that edits budgets: keep the client read-only for budgets and edit in the web UI; or add API endpoints upstream (or in a fork) backed by the same `Budget`/`BudgetCategory` models.

## 3. How API keys work

Code: `app/models/api_key.rb`, `app/controllers/settings/api_keys_controller.rb`, `app/controllers/api/v1/base_controller.rb`, `app/services/api_rate_limiter.rb`.

- **Header:** `X-Api-Key: <key>`. OAuth/mobile tokens use `Authorization: Bearer <access_token>`. If an `Authorization` header is present it is tried first, then the API key.
- **Creation:** in the web app under Settings -> API keys (`/settings/api_keys`). The key is a random 64-character hex string (`SecureRandom.hex(32)`) and is shown once at creation. Only `name` and one `scopes` value can be set in the form.
- **Scopes:** exactly one value, either `read` or `read_write` (validated). `read_write` includes `read`. Read endpoints accept either, write endpoints (POST/PATCH/PUT/DELETE) need `read_write`. A key with insufficient scope gets `403 insufficient_scope`. Some endpoints add role checks on top: guests are read-only for family config, admin-only exports and resets, `ai_enabled` for chats.
- **Expiry:** the `api_keys` table has an `expires_at` column and `ApiKey#active?` honors it, but the web form never sets it, so **keys created in the UI do not expire**. They stay valid until revoked (`revoked_at`, via the Revoke action in settings). Key names must be unique among a user's active keys.
- **Sources:** the `source` column is one of `web`, `mobile`, `monitoring` (default `web`). A demo monitoring key cannot be revoked.
- **Rate limit:** 100 requests/hour per key (the "standard" tier; all keys are standard today). Responses carry `X-RateLimit-Limit`, `X-RateLimit-Remaining`, `X-RateLimit-Reset`. Over the limit gives `429 rate_limit_exceeded` with `Retry-After`. Rate limiting applies only to API-key auth, not to OAuth tokens. It needs Redis on the server.
- **Errors:** missing/invalid/expired/revoked key gives `401 unauthorized`; a deactivated user gives `401`.
- **Other auth (mobile login):** `POST /auth/login` returns a Doorkeeper access token with scope `read_write`, `expires_in` 30 days, plus a refresh token. `POST /auth/refresh` returns a new pair with another 30 days and revokes the old access token. The login body needs `email`, `password`, optional `otp_code`, and a `device` object with `device_id`, `device_name`, `device_type` (`ios`/`android`/`web`), `os_version`, `app_version`. If MFA is on and no code is sent you get `401` with `mfa_required: true`. Local login can be disabled on SSO-only servers (`403`). Logging in again on a device revokes that device's previous tokens.
- Note: `docs/api/merchants.md` says "lacks the `write` scope"; in the code the scope names a key can hold are only `read` and `read_write`, and "write" is the permission check.

## 4. The official Flutter app in `mobile/`

Package name `sure_mobile`; SDK `>=3.3.0 <4.0.0`, Flutter `>=3.27.0`. State management is `provider`. Files below are under `mobile/lib/`.

### API client

There is no single client class. Each `services/*.dart` file builds URLs and calls `package:http` directly.

- `services/api_config.dart`: base URL (default `https://demo.sure.am`, persisted via shared_preferences), API-key mode flag and value, custom proxy headers, `getAuthHeaders(token)` (returns `X-Api-Key` in key mode, otherwise `Authorization: Bearer`), and `jsonHeaders()`.
- `services/transactions_service.dart`: create, list, get, update, delete, bulk-delete transactions.
- `services/accounts_service.dart`, `services/account_detail_service.dart`: accounts, balances, holdings.
- `services/categories_service.dart`, `services/merchants_service.dart`, `services/tags_service.dart`: lookups.
- `services/budgets_service.dart`: read-only `/budgets` and `/budget_categories`. `models/budget.dart` and `providers/budgets_provider.dart` hold the model and state.
- Others: `balance_sheet_service.dart`, `cash_flow_service.dart`, `chat_service.dart`, `user_service.dart`, `response_list_parser.dart`.
- Offline support: `services/offline_storage_service.dart`, `database_helper.dart` (sqflite), `sync_service.dart`, `connectivity_service.dart`, `models/offline_transaction.dart` (see `mobile/docs/OFFLINE_FEATURES.md`).

### Login

- `screens/login_screen.dart`: email/password/OTP form, SSO buttons, server URL field, and `ApiKeyLoginDialog` for pasting an API key.
- `providers/auth_provider.dart`: login, logout, token refresh, state.
- `services/auth_service.dart`: calls `/auth/login`, `/auth/signup`, `/auth/refresh`, the SSO endpoints, `/auth/enable_ai`. API-key login validates the key by calling `GET /api/v1/accounts` with `X-Api-Key`.
- `services/device_service.dart`: builds the `device` payload.
- Also: `screens/backend_config_screen.dart` (server URL), `screens/sso_onboarding_screen.dart`, `models/auth_tokens.dart`, `models/user.dart`, `models/sso_provider.dart`.

### Token storage

- `services/auth_service.dart` uses `FlutterSecureStorage` with keys `auth_tokens` (JSON of `AuthTokens`: access token, refresh token, type, expires_in, created_at), `user_data`, `api_key`, and `auth_mode` (`api_key` when a key is used).
- `services/custom_proxy_headers_service.dart` also stores custom proxy headers in secure storage.
- The backend URL and preferences go to `shared_preferences` (`preferences_service.dart`, `api_config.dart`); these are not secret.
- `services/log_service.dart` redacts `Authorization`, `X-Api-Key`, tokens, and passwords from logs.

### Biometric lock

- `services/biometric_service.dart`: wraps `local_auth` (`isDeviceSupported` plus enrolled-biometrics check, `authenticate`; `biometricOnly: false`, so device PIN/passcode is accepted as a fallback).
- `screens/biometric_lock_screen.dart`: the lock UI. It prompts automatically on show and has an optional logout button.
- `main.dart`: when the app is `paused` and the preference is on, it sets `_isLocked` and overlays `BiometricLockScreen` on `MainNavigationScreen`.
- `services/preferences_service.dart`: the `biometric_enabled` flag (shared_preferences, default false). The toggle lives in `screens/settings_screen.dart`.
- Note: the lock is a UI gate. Tokens are not bound to biometrics in the keystore.

### Package dependencies (`mobile/pubspec.yaml`)

Runtime:

| Package | Version | Used for |
|---|---|---|
| flutter (sdk), flutter_localizations (sdk) | sdk | Framework, i18n |
| cupertino_icons | ^1.0.6 | Icons |
| http | ^1.1.0 | API calls |
| provider | ^6.1.1 | State management |
| shared_preferences | ^2.2.2 | Non-secret prefs, backend URL, biometric flag |
| flutter_secure_storage | ^10.0.0 | Tokens, API key |
| intl | any | Formatting, localization |
| sqflite | ^2.4.2 | Offline queue |
| path | ^1.9.1 | DB paths |
| connectivity_plus | ^7.0.0 | Online/offline state |
| uuid | ^4.5.2 | Client IDs / idempotency |
| app_links | ^6.4.0 | SSO deep links |
| url_launcher | ^6.2.5 | Open sign-up / SSO URLs |
| flutter_svg | ^2.2.0 | SVG assets |
| package_info_plus | ^8.0.0 | App version for the device payload |
| local_auth | ^2.3.0 | Biometric lock |
| flutter_markdown | ^0.7.2 | Chat rendering |
| sentry_flutter | ^8.14.2 | Telemetry |
| upgrader | ^13.5.0 | Update prompts |

Dev: `flutter_test` (sdk), `flutter_lints ^6.0.0`, `flutter_launcher_icons ^0.14.4`.

For your own client the useful subset is: `http`, `provider`, `flutter_secure_storage`, `shared_preferences`, `local_auth`, `intl`, `uuid`, and optionally `sqflite` + `connectivity_plus` for offline entry.

## Practical notes for your client

- A single API key with `read_write` covers everything you listed except budget editing, and needs no login flow (just `X-Api-Key`). Keys don't expire, but the key is long-lived and powerful, so keep it in secure storage. The login route gives 30-day tokens with refresh instead.
- Send `external_id` and `source` on transaction creates to make retries idempotent (an existing entry is returned instead of a duplicate; `source` requires `external_id`).
- `amount` sign: use `nature: "expense"` or `"income"` and the server signs it (expense positive, income negative). Without `nature`, your amount is used as given.
- Create needs a writable `account_id` (`GET /accounts`). `category_id`, `merchant_id`, and `tag_ids` must exist, or you get a validation error.
- At 100 requests/hour per API key, avoid the official app's one-request-per-budget-category pattern; fetch `GET /budgets/:id` and `GET /budget_categories?budget_id=...` only when needed, and cache.
- Budgets are read-only in the API today.
