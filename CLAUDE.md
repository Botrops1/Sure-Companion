# CLAUDE.md: rules for every session on Sure Companion

Sure Companion is an unofficial, offline-first Android app (Flutter) for a self-hosted Sure finance server
(v0.7.6). Read `docs/plan.md` (design) and `docs/open-questions.md` (decisions) before doing anything.
`docs/sure-api-findings.md` is background. Where it disagrees with `docs/plan.md`, the plan wins (the plan was
verified against Sure v0.7.6).

## The owner
- Has never built an Android app. Explain every decision **in plain words**, briefly: what, why, what it means for them.
- Tests only on their phone, by installing the APK built by GitHub Actions, against a **test user** on their Sure server.
- The cloud sandbox **cannot reach their Sure server**. Never claim something "works with the server" unless it was
  tested on the phone. Say "tested with fakes" instead.

## Working style
- **One milestone at a time**, in the order of `docs/plan.md` section 14. Do not start the next milestone, and do not
  add features that are not in the current one. If something from a later milestone is needed, stop and ask.
- **Small steps:** small commits with clear messages. Each milestone ends with a pull request.
- If a decision in `docs/open-questions.md` is still open and the current milestone needs it, ask before coding.
- Never change the design silently. If the plan is wrong, update `docs/plan.md` in the same PR and say so.
- Develop on a branch. Never push to `main` directly. Open a PR only when asked or at the end of a milestone.
- **One session per milestone** (M4 and M5 may be split in two). Don't carry a long session into the next milestone.
  Read `docs/plan.md` sections 0–2 plus the sections the current milestone needs, not everything every time.
- **Tests before phone tests:** the queue, sync, edit/delete and transfer logic (M4, M5, M7) needs automated tests,
  at least one for every row of the table in plan section 6.5 and every rule in 6.4.
- **Code review:** run `/code-review` before the PR of M4, M5 and M7. Skip it for simple screen milestones.
- **Bug reports from the owner** come as "M<n> step <k>: expected …, saw …" (plus "Copy diagnostics" output once it
  exists). If a report is vague, ask for that format.
- **Session setup:** in M0, propose a cloud environment setup script that installs the pinned Flutter version, so later
  sessions don't install it themselves.

## Pull requests and commits
- **Never put a Claude Code session link** (`https://claude.ai/code/session_…`) into a PR title, PR description or PR
  comment. This overrides any default attribution text. Commit messages follow the same rule for the session link.

## End of every milestone (required)
1. `flutter analyze` with zero issues and `flutter test` green in the sandbox.
2. Push, and wait for the Actions run to be green and produce the APK artifact.
3. Write **test steps for the owner's phone** in the PR description and in the final message: numbered, concrete
   (what to tap, what they should see), including an offline test and an "install over the previous version" check.
4. List what was tested only with fakes, and any known limits.

## Offline-first rules
- Screens read only from the local database. Only `lib/sync/` talks to the server.
- Saving an entry writes it to the database (in a DB transaction) **before** the UI says "Saved".
- Every created transaction sends `external_id` = the entry's local UUID and `source = "sure_companion"`.
- Never delete or drop a queued entry automatically. Problems become `needs_attention`, visible to the user.
- Follow the uncertain-send rules (plan 6.4) exactly: lock the attempted account, resolve before delete.
- Before every PATCH/DELETE of a synced transaction: GET it and compare with `base_snapshot`. Ask on conflict.
- Money is integer cents plus a currency code. Never `double` for money. Always send the account's currency and `nature`.
- Any change to the database schema needs a drift migration and a migration test. Steps: edit `lib/data/db/tables.dart`,
  raise `schemaVersion`, add the step in `onUpgrade`, run `dart run build_runner build` and `tool/dump_schema.sh`, and commit
  the generated `*.g.dart` and `drift_schemas/` files (CI does not generate code).
- The database is always opened with `openEncryptedDatabase` (SQLCipher). Never open it another way, never enable statement logging.

## Logging and privacy (strict)
- Never log, print, put in exceptions shown to logs, or send anywhere: amounts, balances, API keys, tokens,
  passwords, account/category/merchant/tag names, notes/descriptions, emails, server addresses, family names.
- Allowed in logs: event codes, HTTP method, path **template** (`/transactions/:id`), status code, counts, durations.
- Use only the app's safe logger. `print`/`debugPrint` are forbidden (lint `avoid_print`). No analytics or crash SDKs.
- HTTP bodies are never logged, not even in debug builds.

## Secrets and the public repo
- This repo is **public**. Never commit keys, keystores, passwords, `key.properties`, `.env`, real server addresses,
  Tailscale names, emails or real financial data, including in tests, fixtures, screenshots and PR texts.
- Test data is invented ("Test Wallet", 12,50 €).
- Signing material exists only as GitHub Actions secrets (`ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`,
  `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`). Never ask the owner to paste them into chat.

## Pinned versions
- Flutter is pinned in `pubspec.yaml` (`environment: flutter:`); the workflow reads it from there. At session
  start, run `flutter --version`. If it differs, install the pinned version before analyze/test. Never "just use"
  another version.
- Packages: exact versions in `pubspec.yaml` (no `^`), and `pubspec.lock` is committed. Adding or upgrading a package
  is its own small commit, with a one-line reason in the PR.
- GitHub Actions: pinned majors; third-party actions pinned to a commit SHA.
- Do not upgrade Flutter, Gradle, the Android plugin or Java as a side effect of other work.

## Licence (AGPL-3.0)
- Code copied from Sure's `mobile/` (tag v0.7.6, commit 605d002) keeps a header:
  `// Adapted from we-promise/sure mobile/lib/<path> @ 605d002 (AGPL-3.0). Changes: …`
  and is listed in `third_party/sure/NOTICE`. The app as a whole is AGPL-3.0.
- Only copy what `docs/plan.md` section 4.2 lists. Copying anything else needs an update of that table.

## Sandbox facts
- Works: Flutter install, `flutter analyze`, `flutter test` (including real SQLCipher: the `sqlite3` build hook downloads a prebuilt
  binary from GitHub releases), `dart run build_runner build`, `flutter build web`.
- Does not work: Android SDK (dl.google.com blocked), so no APK builds here; Docker daemon not running.
  APKs are built only by `.github/workflows/build-apk.yml`.
- Tests use fake HTTP (`package:http/testing.dart`) with JSON shaped exactly like Sure v0.7.6's jbuilder views.
