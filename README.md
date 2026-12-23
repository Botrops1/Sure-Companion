# Sure Companion

[![Build APK](https://github.com/Botrops1/Sure-Companion/actions/workflows/build-apk.yml/badge.svg?branch=main)](https://github.com/Botrops1/Sure-Companion/actions/workflows/build-apk.yml)
[![Latest release](https://img.shields.io/github/v/release/Botrops1/Sure-Companion)](https://github.com/Botrops1/Sure-Companion/releases/latest)
[![Licence: AGPL-3.0](https://img.shields.io/badge/licence-AGPL--3.0-blue)](LICENSE)
![Android 7+](https://img.shields.io/badge/Android-7.0%2B-3ddc84)

**Add transactions to your self-hosted [Sure](https://github.com/we-promise/sure) finance server from your phone, even
without a connection.**

Sure Companion is an **unofficial**, offline-first Android app. It is not affiliated with the Sure project. It keeps its
own encrypted copy of your accounts and recent transactions on the phone, so you can enter an expense in the shop, on the
train or in a basement, and the app sends it to your Sure server as soon as it can reach it.

<table>
  <tr>
    <td><img src="docs/screenshots/home.png" alt="Home screen with shortcuts, account balances and recent transactions" width="240"></td>
    <td><img src="docs/screenshots/new-entry.png" alt="New transaction form" width="240"></td>
    <td><img src="docs/screenshots/history.png" alt="Transactions grouped by day, with day totals" width="240"></td>
  </tr>
  <tr>
    <td align="center">Home</td>
    <td align="center">New transaction</td>
    <td align="center">Transactions</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/offline.png" alt="Offline, with one transaction waiting on the phone" width="240"></td>
    <td><img src="docs/screenshots/split.png" alt="One purchase split between two categories" width="240"></td>
    <td><img src="docs/screenshots/home-light.png" alt="Home screen in light mode with a draft" width="240"></td>
  </tr>
  <tr>
    <td align="center">Offline, one transaction waiting</td>
    <td align="center">Split between categories</td>
    <td align="center">Light mode, with a draft</td>
  </tr>
  <tr>
    <td><img src="docs/screenshots/stats.png" alt="Monthly stats with a ring of expenses by category and the list of categories" width="240"></td>
    <td colspan="2"><img src="docs/screenshots/two-pages.png" alt="Home and the list of transactions side by side on an unfolded screen" width="480"></td>
  </tr>
  <tr>
    <td align="center">Monthly stats</td>
    <td colspan="2" align="center">Two pages side by side (foldables and tablets)</td>
  </tr>
</table>

*The pictures show invented data. They are made by `tool/screenshots/` from the real screens (see
[Building it yourself](#building-it-yourself)).*

## Contents

- [Key features](#key-features)
- [Security and privacy](#security-and-privacy)
- [What you need on the Sure side](#what-you-need-on-the-sure-side)
- [Getting the app](#getting-the-app)
- [First start](#first-start)
- [Known limits](#known-limits)
- [Reporting a problem](#reporting-a-problem)
- [Building it yourself](#building-it-yourself)
- [Contributing](#contributing)
- [Licence](#licence)

## Key features

### Offline first

- An entry is written to the phone's encrypted database **before** the app says "Saved", then sent. If the server cannot be
  reached, it waits.
- The home screen counts what is waiting, shows how long the oldest entry has waited, and turns red if something needs you.
- **Nothing is ever dropped automatically.** An entry the server refuses is kept and marked "needs attention", with a screen
  that explains what happened and offers the ways out.
- **No duplicates.** Every entry carries its own id (`external_id`), and when an answer from the server is lost the app checks
  what arrived before it sends anything again.

### Entering transactions

- The **+** button opens a form for an **expense**, an **income** or a **transfer** between two of your accounts (same
  currency). Your most used categories are one tap away, and earlier notes are suggested after three letters.
- **Split by category:** one purchase, several categories (for example an online order with gifts and household items). It stays
  one transaction in Sure, using Sure's own split feature; the last part fills itself in with what is left.
- **Split by account:** pay one purchase from two or more accounts in the same currency, with the same rows as the split by
  category. This makes one ordinary entry per account, all saved in one step (never one without the others).
- A split by category and a split by account cannot be combined in one entry.
- **Remaining budget:** for an expense in the current month the form shows "€X left in Groceries" from the household budget in Sure.

### Drafts

- **Save as draft** keeps an unfinished entry on the phone: every field may be empty except the date, and an unfinished split
  (by category or by account) is kept with its rows. A draft is never sent and never counted in balances.
- Drafts appear on the home screen above the shortcuts (the oldest first, "Show all" for the rest). Tap one to finish it; saving
  it turns it into a real entry and removes the draft in the same step.
- **Payment notifications (optional, off by default):** the app can turn the notifications of apps you pick (a wallet or a bank
  app) into drafts. You write simple patterns such as `{amount} with Visa*` and `{merchant}`, test them on a real message in the
  app, and every matching payment becomes a draft with amount, merchant, account and category filled in. A message that matches no
  pattern can still make a date-only reminder draft, so nothing is missed. When the merchant name in a notification is close to
  one you already have ("Amazon Europe" and "Amazon"), the app suggests the existing one.

### Shortcuts

- A shortcut is a button for something you enter often ("Bakery": account, merchant, category, note, tags, and if you like a
  fixed amount). Tap it, type the amount, save. A shortcut can also be a transfer.
- Buttons wear the colour and icon of their category. Create, edit and reorder them under **Manage**.
- If something a shortcut uses was deleted in the web app, the shortcut says so and asks for a replacement.

### Categories, merchants and tags

- **Categories** come from Sure with their colours and icons, subcategories under their parent, sorted by "most used" (or by
  name). They are picked in the app; new categories are created in Sure's web app.
- **Create merchants in the app.** Type a name in the merchant picker that does not exist yet and choose
  **Add "…" as a new merchant**. It works offline: the merchant is made on the server just before the entry that uses it.
- **Create tags in the app.** Type a name in the tag picker and choose **Create the tag "…"**. It works offline too, gets one of
  Sure's tag colours, and is shown as "… (new)" until it is on the server. A name that already exists (in any letter case) never
  makes a second tag.

### Accounts and transactions

- Balances grouped by currency, with a total per currency and a note for what is still waiting on the phone. Credit cards are
  supported. **Choose accounts** decides which accounts the app uses, their order, and which ones the home screen lists.
- **Recent transactions** on the home screen: the last four transactions of the listed accounts, one tap from "See all".
- **Transactions** shows the current calendar month grouped by day ("Today", "Yesterday", then the date, each with the day's total, as in Sure), including what other
  people entered in the web app. "Load one older month" goes further back; months loaded once **stay on the phone** and are
  refreshed from the server at the start of each session and when you pull down. Search, filter (account, category, merchant,
  tag, type, period, amount) and sort by date or amount.
- **Edit or delete** an entry from the phone. Before it changes or deletes anything that is already on the server, the app reads
  it again. If someone changed it in the web app in the meantime, you see both versions and choose.

### Monthly stats

- A card on the home screen shows this month's expenses and income. A tap opens two rings (expenses and income by category) and
  the list of categories; swipe or use the arrows to see other months. No budget needed.
- It counts the accounts on your home screen, or all accounts in the app with the **Home | All** switch. Transfers between your own
  accounts, credit card payments and one-time transactions are left out, like in Sure's reports.

### Home-screen widgets

- **You choose what a widget shows:** account balances (one, several, or one total), a New button, a Drafts button (grey when there
  are none, green with the number when some wait) and your shortcuts, in any mix and order.
- The widget's settings show a picture of the result. They open when you add a widget; later, press and hold the widget.
- **Any size:** one row high, the balances stand left and the buttons right; taller, the balances become a list above the buttons.
- A tap on a balance opens a new transaction with that account; Drafts opens the oldest draft; a shortcut opens its form.
- Widgets follow the phone's light or dark mode.
- Widgets never talk to the server and never change data by themselves; a tap only opens the app.

### Everything else

- **Light and dark mode:** the app follows the phone's setting, in Sure's colours, font and words.
- **Foldables and tablets:** on a wide screen the app shows two pages side by side (for example home and the transactions), split
  at the fold. Folding keeps everything, also a half-typed entry.
- **App lock** with fingerprint, face or screen lock, optionally only after the app was away for 1 or 5 minutes.
- **Check in the background (optional, off by default):** Android wakes the app every few hours to send waiting entries, and shows
  one notification if something has waited more than a day or needs your attention.
- **Your formats:** amounts and dates follow your family's settings in Sure, or a number format you choose.
- **Email and password sign-in** as an alternative to an API key (with the two-factor code if you use one).
- **Copy diagnostics** for bug reports: app version, counts and event codes, shown to you before it is copied.

## Security and privacy

A finance app for a self-hosted server should not be the weak spot of your setup. This is how Sure Companion handles that.

### Network: HTTPS only

- **Only `https://` addresses are accepted.** Plain `http://` is refused in the app's code, and Android's network security config
  blocks unencrypted traffic as well. On a shared Wi-Fi, HTTP would expose your API key and your amounts to anyone on it.
- **Tailscale works out of the box.** `tailscale serve` gives your server an address like `https://sure.<tailnet>.ts.net` with a
  publicly trusted certificate, so the phone needs no extra step, and your server is never exposed to the internet.
- A server with a domain and a normal certificate (for example Let's Encrypt behind a reverse proxy) works the same way.
- **Home network without Tailscale or a domain:** run Caddy with a self-made certificate in front of Sure, and the app
  **pins that certificate by its SHA-256 fingerprint**. You compare the fingerprint once and tap "Trust"; nothing (no key, no
  password) is sent before that. Afterwards that address accepts only this exact certificate, so a device pretending to be your
  server, for example at the same `192.168.x.x` address on another Wi-Fi, gets nothing. Step by step:
  [`docs/lan-https-setup.md`](docs/lan-https-setup.md).
- Up to three addresses (for example Tailscale and the home network). The app checks which one answers with Sure's `/up` health
  check (no key is sent there) and uses the first that does.
- **The only server the app talks to is yours.** No analytics, no crash reporting, no ads, no third-party services.

### Few permissions

The app asks Android for very little:

| Permission | Why |
|---|---|
| `INTERNET` | To reach your Sure server. |
| `USE_BIOMETRIC` | The fingerprint or face prompt of the app lock. Only used when you switch the lock on. |
| `POST_NOTIFICATIONS` | Only for the optional background check. Asked only when you switch that on. |
| Notification access | Only for the optional payment notifications, and only if you grant it in Android's settings. |

- **No** location, contacts, camera, microphone, storage, phone or SMS permissions, and no "see all installed apps"
  (`QUERY_ALL_PACKAGES`). To pick apps for payment notifications, the app lists only launcher apps.
- **Payment notifications are fenced in.** Android hands every notification to an app with notification access; there is no
  narrower permission. So the part of the app that receives them is **switched off as a component** until you turn the feature
  on. Then it throws away every notification of an app you did not pick before reading it, reads only the title and text of
  the others, keeps them encrypted (AES-GCM, key in the Android Keystore) until the app turns them into drafts, and never sends
  or logs them.

### Data on the phone

- Everything the app keeps lives in an **encrypted database** (SQLCipher) in the app's private folder. Its key, and the API key
  (or the sign-in tokens), are kept by Android's secure storage (Keystore). The app checks that encryption is really active and
  refuses to open the database otherwise. Your password is never stored.
- **Google backups of the app are switched off**, so your data is not copied to the cloud.
- **The app lock** asks for fingerprint, face or screen lock. While it is on, the recent-apps card is blank and screenshots are
  blocked. It fails closed (an error never opens the app) and can only be switched on after one successful unlock, so you cannot
  lock yourself out. It is a door in front of the app; the encryption underneath does not depend on it.
- **Widgets** need a small unencrypted file in the app's private folder, because Android draws them without starting the app. It
  holds shortcut and account names, and balances **only while the app lock is off**. With the lock on, no balance is written at
  all and widgets show "Hidden" in its place.
- **Notifications** the app shows never contain amounts or names.

### Logs and diagnostics

- The app's log can hold only event codes, HTTP methods, path templates (`/transactions/:id`), status codes, counts and
  durations: **never** an amount, a balance, a name, a note, a key, a token, an email or a server address. HTTP bodies are never
  logged, not even in debug builds.
- Automated tests guard the basics on every build: no `print` outside the safe logger, no analytics or crash-reporting
  package, no Android permission beyond the three above, Google backup off, and only system certificate authorities in
  Android's network config.
- "Copy diagnostics" shows the text before copying it, so you can see that.

### Lost phone

- Revoke that phone's API key in Sure (Settings, API keys). The app then gets "unauthorised" and stops. This is why one key per
  phone is recommended.
- A phone signed in with **email and password** cannot be revoked on its own in Sure 0.7.6; only deactivating the whole user ends
  that login. Prefer an API key where you can.
- The data on the phone stays encrypted behind the phone's own screen lock.

## What you need on the Sure side

- A self-hosted **Sure v0.7.6** server that the phone can reach over **HTTPS** (see above). Other versions are not checked.
- An **API key with the `read_write` scope** (Sure: Settings, API keys, New). Use one key per phone, so you can revoke a lost
  phone's key alone. Without a key, the app can sign in with email and password instead (see "Lost phone" for the drawback).
- If several people share one family, each person is a user with the **member** role (not guest), and each account they enter
  into is shared with them with **full control**. Otherwise Sure refuses new entries, and the app says so.

## Getting the app

Download the latest signed APK from the
[**Releases** page](https://github.com/Botrops1/Sure-Companion/releases/latest) and open it on your phone. Android will ask
you to allow installing from your browser or file manager the first time.

- **Updates** install over the previous version because every release is signed with the same key.
- **Checking a download (optional):** each release lists the APK's SHA-256 checksum and the SHA-256 of the signing
  certificate. The certificate is the same for every release; `apksigner verify --print-certs <file>.apk` shows it.
- An APK you or someone else builds from a fork is signed with a different key, so it will **not** install over a release (and
  the other way round). Pick one source and stay with it, or uninstall first (this removes the app's data on the phone).
- For **payment notifications** on Android 13 or newer, an app installed from a file must first be allowed "restricted settings":
  Settings, Apps, Sure Companion, ⋮, Allow restricted settings. The app explains this on its notification screen.
- Builds from every push appear as artifacts of the
  [Actions runs](https://github.com/Botrops1/Sure-Companion/actions). They need a GitHub login, are kept for 2 days, and
  are meant for testing. Without signing secrets they are named `…-UNSIGNED-debug`.

## First start

1. **Connect to Sure:** add the address of your Sure server (for example `https://sure.example.ts.net`) and tap **Test**. You
   can add up to three addresses (for example Tailscale and the home network). If the server uses its own certificate, the app
   shows its fingerprint so you can compare it and trust it. Nothing secret is sent before that.
2. **API key:** paste a key with the `read_write` scope (or choose to sign in with email and password instead).
3. **Choose accounts:** pick the accounts you enter into from the phone, put them in your order, and decide which ones the home
   screen lists.
4. Tap **+ New entry**. That is all; the rest (shortcuts, widgets, app lock, payment notifications) is optional and lives under
   Settings and **Manage**.

## Known limits

- Tested against **Sure v0.7.6** only. Expect rough edges, and use it at your own risk (see the licence: no warranty). It is not
  on the Play Store and there is no promise of support.
- Sure's API cannot create real transfers. A transfer made in the app arrives as two entries that Sure suggests as a
  transfer; confirm it once in the web app. Until then Sure's budgets and reports count it as an expense plus an income
  (balances are right either way).
- Once a split is on the server, it is changed or deleted in the web app, not on the phone. The same goes for splits and
  transfers made in the web app.
- Categories cannot be created on the phone (Sure's web app does that).
- Payment notifications depend on how each app words its messages; an app update can change the wording, and then a pattern
  needs adjusting.
- Not built: editing budgets, investment and loan accounts, languages other than English.
- Shortcuts, drafts and settings live on one phone only. They are not synced between phones.

## Reporting a problem

Open an issue and say what you did, what you expected and what you saw, for example: "Add entry: expected the entry to show as
waiting, saw nothing". Then open **Settings, Copy diagnostics**, read the text (it is shown before it is copied), copy it and
paste it into the issue.

Please **never** put real amounts, keys, server addresses or screenshots of your finances into an issue, even though the
diagnostics are built not to contain them. Check before you paste anywhere public.

**Security problems** go through a private report, not an issue: see [`SECURITY.md`](SECURITY.md).

## Building it yourself

Flutter is pinned in `pubspec.yaml` (`environment: flutter:`). Use exactly that version:

```
tool/install_flutter.sh          # installs the pinned version into ~/flutter-sdk (or pass a folder)
flutter pub get
flutter analyze
flutter test
```

Building an APK needs the Android SDK. The workflow in `.github/workflows/build-apk.yml` builds one on GitHub. To sign it
with your own key, add the four secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and
`ANDROID_KEY_PASSWORD` to your fork. Never commit a keystore.

**Releases:** raise `version:` in `pubspec.yaml`, move the "Unreleased" notes in [`CHANGELOG.md`](CHANGELOG.md) under a
`## [<version>]` heading and merge to `main`. Then either, in the browser, open **Actions, Build APK, Run workflow**, pick
branch `main` and tick **Make a release**, or tag that commit and push the tag (`git tag v0.1.0 && git push origin v0.1.0`).
The workflow builds the signed APK and makes a **draft** release with the APK, its checksum, the certificate fingerprint and
the changelog section. Nothing is public until the draft is published on GitHub; from the browser way, publishing it also makes
the tag. A version that is already tagged, a tag that does not match `pubspec.yaml`, a missing changelog section, or missing
signing secrets stops the release.

`.github/workflows/contract-tests.yml` starts a real Sure v0.7.6 in Docker behind Caddy and checks the API calls the app relies on.

To refresh the pictures above: `flutter test tool/screenshots/screenshots_test.dart`.

The design is in [`docs/plan.md`](docs/plan.md) and the decisions behind it in
[`docs/open-questions.md`](docs/open-questions.md). [`CLAUDE.md`](CLAUDE.md) holds the rules for AI-assisted coding sessions
on this repository.

## Contributing

This is a small hobby project, built for one family's setup and shared in case it helps other Sure self-hosters. Issues with
clear reports (see [Reporting a problem](#reporting-a-problem)) are welcome. For anything bigger than a small fix, please open
an issue first so we can agree on it before you spend time on code. Keep to the rules in [`CLAUDE.md`](CLAUDE.md) (they apply
to people too): money is integer cents, screens only read the local database, nothing private in logs, and tests for any change
to the queue or the sync.

## Licence

GNU Affero General Public License v3.0 (see [`LICENSE`](LICENSE)). The app is built to work with
[Sure](https://github.com/we-promise/sure), which uses the same licence. Some code is adapted from Sure's mobile app (see
[`third_party/sure/NOTICE`](third_party/sure/NOTICE)).
