# Sure Companion

**Add transactions to your self-hosted [Sure](https://github.com/we-promise/sure) finance server from your phone, even
without a connection.**

Sure Companion is an **unofficial**, offline-first Android app. It is not affiliated with the Sure project. It keeps its
own encrypted copy of your accounts and recent transactions on the phone, so you can enter an expense in the shop, on the
train or in a basement, and the app sends it to your Sure server as soon as it can.

<table>
  <tr>
    <td><img src="docs/screenshots/home.png" alt="Home screen with shortcuts and account balances" width="220"></td>
    <td><img src="docs/screenshots/new-entry.png" alt="New entry form" width="220"></td>
    <td><img src="docs/screenshots/history.png" alt="Transaction history" width="220"></td>
    <td><img src="docs/screenshots/offline.png" alt="Offline with one entry waiting to be sent" width="220"></td>
  </tr>
  <tr>
    <td align="center">Home</td>
    <td align="center">New entry</td>
    <td align="center">History</td>
    <td align="center">Offline</td>
  </tr>
</table>

*The pictures show invented data. They are made by `tool/screenshots/` from the real screens.*

## Features

- **Works offline.** An entry is saved in the phone's encrypted database first, then sent. If the server cannot be
  reached, it waits. The home screen counts what is waiting, shows how long the oldest has waited, and turns red if
  something needs you. Nothing is ever dropped automatically.
- **Fast entry.** The big **+** button opens a form for an expense, an income or a **transfer** between two of your
  accounts (same currency). Your most used categories are one tap away.
- **Shortcuts.** Make a button for a place you go often ("Bakery": account, merchant, category, note, tags, and if you like a
  fixed amount). Tap it, type the amount, save. Buttons wear the colour and icon of their category.
- **Accounts at a glance.** Balances grouped by currency, with a total per currency and a note for what is still waiting on
  the phone. Credit cards are supported.
- **History you can change.** The current month, grouped by day and filterable by account, including what other people
  entered in the web app. Load older months one at a time. Edit or delete an entry from the phone.
- **Careful with your data.** Before it changes or deletes anything that is already on the server, the app reads it again.
  If someone changed it in the web app in the meantime, you see both versions and choose.
- **Categories, merchants and tags** with the colours and icons they have in Sure, subcategories under their parent,
  and suggestions from your earlier notes.
- **Home-screen widgets.** *Add and shortcuts* (resizable), *One shortcut*, and *Balance* (one account, or the total of
  several accounts with the same currency).
- **App lock.** Fingerprint, face or screen lock when the app opens, optionally only after it was away for 1 or 5 minutes.
  While it is on, the recent-apps card is blank and screenshots are blocked.
- **Background check (optional, off by default).** Android wakes the app every few hours to send waiting entries and shows one
  notification if something has waited more than a day or needs your attention. The notification never shows amounts or names.
- **Your formats.** Amounts and dates follow your family's settings in Sure, or the number format you choose in Settings.
- **Copy diagnostics.** A report of app version, counts and event codes that you can read before you copy it. It never
  contains amounts, names, notes, keys or addresses.

## What you need on the Sure side

- A self-hosted **Sure v0.7.6** server you can reach from your phone (for example over Tailscale with HTTPS). Other versions
  are not checked.
- An **API key with the `read_write` scope** (Sure: Settings, API keys, New). Use one key per phone, so you can revoke a lost
  phone's key alone. If you cannot make a key, the app can also **sign in with email and password** (with the two-factor code
  if you use one). That login **cannot be revoked for one phone**: in Sure 0.7.6 only deactivating your whole user ends it.
  The app does not store your password, only what the server returns.
- If several people share one family, each person is a user with the **member** role (not guest), and each cash account is
  shared with them with **full control**. Otherwise Sure refuses new entries, and the app says so.
- Plain `http://` is accepted only for home-network addresses (`192.168.x.x`, `10.x.x.x`, and so on), only after you switch
  it on, and never for a public address.

## Getting the app

Download the latest signed APK from the
[**Releases** page](https://github.com/Botrops1/Sure-Companion/releases/latest) and open it on your phone. Android will ask
you to allow installing from your browser or file manager the first time.

- **Updates** install over the previous version because every release is signed with the same key.
- An APK you or someone else builds from a fork is signed with a different key, so it will **not** install over a release (and
  the other way round). Pick one source and stay with it, or uninstall first (this removes the app's data on the phone).
- Builds from every push appear as artifacts of the
  [Actions runs](https://github.com/Botrops1/Sure-Companion/actions). They need a GitHub login, expire after 30 days, and
  are meant for testing. Without signing secrets they are named `…-UNSIGNED-debug`.

## Privacy and security

- Everything the app keeps lives in an **encrypted database** (SQLCipher) in the app's private folder. The key for it is in
  Android's keystore. The API key is stored in the keystore too. Google backups of the app are switched off.
- The **app lock** is a door in front of the app, not the encryption itself. It can only be switched on after you unlocked once,
  so you cannot lock yourself out. If your phone has no screen lock at all, the lock has nothing to ask and the app opens (it
  says so in Settings).
- **No analytics, no crash reporting, no ads.** The only server the app talks to is yours. The app's log can only hold event
  codes, HTTP methods, path templates, status codes, counts and durations: never an amount, a name, a note, a key or an
  address.
- **Widgets** need a small unencrypted file in the app's private folder (shortcut and account names, and balances only while the
  app lock is off). With the lock on, no balance is written at all.
- **Lost phone:** revoke its API key in Sure (not possible for a phone signed in with email and password, see above). The data
  on the phone stays encrypted behind the phone's own screen lock.

## Known limits

- It is built around one family's setup and is tested against **Sure v0.7.6** only. Expect rough edges, and use it at your own
  risk (see the licence: no warranty). It is not on the Play Store and there is no promise of support.
- Sure's API cannot create real transfers. A transfer made in the app arrives as two entries that Sure suggests as a
  transfer; confirm it once in the web app. Until then Sure's budgets and reports count it as an expense plus an income
  (balances are right either way).
- Entries made as a split or a transfer in the web app are shown but cannot be changed on the phone.
- Not built: budgets, investment and loan accounts, other languages than English.
- Shortcuts and settings live on one phone only. They are not synced between phones.

## Reporting a problem

Open an issue and say which step failed and what you expected and saw, for example: "Add entry: expected the entry to show as
waiting, saw nothing". Then open **Settings, Copy diagnostics**, read the text (it is shown before it is copied), copy it and
paste it into the issue.

Please **never** put real amounts, keys, server addresses or screenshots of your finances into an issue, even though the
diagnostics are built not to contain them. Check before you paste anywhere public.

## Building yourself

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

To refresh the pictures above: `flutter test tool/screenshots/screenshots_test.dart`.

The design is in [`docs/plan.md`](docs/plan.md) and the decisions behind it in
[`docs/open-questions.md`](docs/open-questions.md).

## Licence

GNU Affero General Public License v3.0 (see [`LICENSE`](LICENSE)). The app is built to work with
[Sure](https://github.com/we-promise/sure), which uses the same licence (see [`third_party/sure/NOTICE`](third_party/sure/NOTICE)).
