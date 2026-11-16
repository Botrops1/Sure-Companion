# Sure Companion

An **unofficial** offline-first Android app for quickly entering transactions into a self-hosted
[Sure](https://github.com/we-promise/sure) finance server. **Not affiliated with the Sure project.**

The app keeps its own encrypted copy of your accounts and recent transactions on the phone, so you can add entries
without a connection and let it sync to your Sure server later.

## Status

Early development. Milestone **M9 (settings, app lock, polish)**: after you connect and choose your accounts (M1, M2), the
big **+** button (or a tap on an account) opens a form for an expense or an income: amount, account, category, date and
note (M3). The entry is saved in the encrypted database on the phone first, then sent to Sure. Everything is shown in your
family's formats (for example `1.234,56 €`). If the server cannot be reached, the entry stays on the phone. The home screen
counts the waiting entries, shows how long the oldest has been waiting and turns red when something went wrong. The app
sends what is waiting when it opens, when you come back to it, right after you save, when you pull down, and again after
10 s, 30 s and 2 min while it stays open (M4).

**History (M5):** the current month, grouped by day and filtered by account, also shows what other people entered in the
web app. Tap an entry to change it, swipe it away (or use the bin icon) to delete it. Before every change or delete of an
entry that is already on the server, the app reads it again, so it never overwrites or deletes something you changed in
the web app without asking: you see both versions and choose. Entries made as a split or a transfer in the web app are
shown but cannot be changed on the phone.

**Categories, tags, merchants (M6):** categories show the colour and icon they have in the web app, with subcategories
under their parent, the most used first (or by name: the ⇅ menu in the category list). An entry can have a merchant (pick
one, or type a new name: the app creates it on your server when the entry is sent) and tags with their colours. When you
type three letters in the note, up to three earlier notes are offered.

**Transfers (M7):** in the entry form choose **Transfer** to move money between two of your accounts with the same
currency. The app saves it as two entries (money out of one account, money into the other) and sends them in that order.
Sure then suggests the pair as a transfer; confirm it once in the web app (until then Sure's budgets and reports count it as
an expense plus an income; balances are right either way). In the history and the waiting list a transfer is one line;
changing it replaces both entries in Sure, deleting it deletes both.

**Shortcuts (M8):** make a button for a place you go often ("Bakery": account, merchant, category, note, tags, and if you
like a fixed amount) or for a transfer you make often (two arrows on the button). On the home screen, tap it, type the amount
(or just save, if the shortcut has one) and save. A button is outlined in the colour of its category and shows the category's
icon. Buttons are made and put in order under **Manage**. If something a shortcut uses was deleted on the server, the button
shows a warning and asks you to choose a replacement (or to use it without the missing part).

**Settings, app lock, polish (M9):** the gear icon on the home screen opens the settings: the server addresses and key, the
**app lock**, the category order, the **number format**, **Copy diagnostics** and About. With the app lock on, the app asks for your
fingerprint, face or screen lock every time it opens or comes back from the background (or, if you choose, only after it was away for
1 or 5 minutes; a fresh start always asks), and its card in Android's recent-apps view is
blank. The number format writes amounts the way you like (`€1,234.56` or `1.234,56 €`), whatever your Sure server uses. The app
is in English only for now.

## What you need on the Sure side

- A self-hosted **Sure v0.7.6** server you can reach from your phone (for example over Tailscale with HTTPS). Other versions are not
  checked.
- An **API key with the `read_write` scope** (Sure: Settings, API keys, New). One key per phone, so you can revoke a lost phone's key
  alone. (If you cannot make a key, the app can also **sign in with email and password**, with the two-factor code if you use one. That login
  **cannot be revoked for one phone**: in Sure 0.7.6 only deactivating your whole user ends it. The app does not store your password, only
  what the server returns.)
- If several people use one family: each person is a user with the **member** role (not guest), and each cash account is shared with
  them with **full control**. Otherwise Sure refuses new entries and the app says so.
- Plain `http://` is accepted only for home-network addresses (`192.168.x.x`, `10.x.x.x`, ...), only after you switch it on, and
  never for a public address.

**Widgets (issue #30):** three home-screen widgets: *Add and shortcuts* (resizable: one cell is the Add button, every extra cell
shows a shortcut with its category colour and icon), *One shortcut*, and *Balance* (one account, or the total of several accounts of
the same currency). A tap opens the app. With the app lock on, the balance widget shows no amount.

## Privacy and security

- Everything the app keeps lives in an **encrypted database** (SQLCipher) in the app's private folder. The key for it is in Android's
  keystore. The API key is stored in the keystore too. Google backups of the app are switched off.
- The **app lock** is a door in front of the app, not the encryption itself. Turn it on in Settings; it can only be switched on after
  you unlocked once, so you cannot lock yourself out. While it is on, Android also blocks screenshots of the app. If your phone has no
  screen lock at all, the lock has nothing to ask and the app opens (it says so in Settings).
- **No analytics, no crash reporting, no ads.** The only server the app talks to is yours. The app's log can only hold event codes,
  HTTP methods, path templates, status codes, counts and durations: never an amount, a name, a note, a key or an address.
- **Widgets** need a small unencrypted file in the app's private folder (shortcut and account names, and balances only while the app
  lock is off). With the lock on no balance is written at all.
- **Lost phone:** revoke its API key in Sure (not possible for a phone signed in with email and password, see above). The data on the phone stays encrypted behind the phone's own screen lock.

## Known limits

- It syncs while the app is open. Optionally (Settings → "Check in the background", off by default) Android also wakes it every few hours to send waiting entries and shows **one** notification if entries have waited more than a day, need your attention, or the server refuses the key. The notification never shows amounts or names (issue #17).
- Not built: budgets, investment and credit-card accounts, loans, other languages than English, email and password login.
- Sure's API cannot create real transfers. A transfer made in the app arrives as two entries that Sure suggests as a transfer; you
  confirm it once in the web app.
- Shortcuts and settings live on one phone only; they are not synced between phones.
- Early software, built around one family's setup. Expect rough edges, and read the plan before you rely on it.

## Reporting a problem

Say which step failed and what you expected and saw, for example: "M9 step 3: expected a blank card, saw the app". Then open
**Settings, Copy diagnostics**, read the text (it is shown before it is copied), copy it and paste it into the report. It holds the
app version, counts, and the last events as codes. It never holds amounts, names, notes, keys or addresses; please check anyway
before you paste it anywhere public.

The plan is in [`docs/plan.md`](docs/plan.md) and the open decisions in
[`docs/open-questions.md`](docs/open-questions.md).

Targets Sure **v0.7.6**.

## Getting the app

APKs are built by GitHub Actions (`.github/workflows/build-apk.yml`) on every push. Open the latest run in the
Actions tab and download the `sure-companion-…` artifact. Updates install over the previous version as long as they
come from the same signing key.

## Building yourself

Flutter is pinned in `pubspec.yaml` (`environment: flutter:`). Use exactly that version:

```
tool/install_flutter.sh          # installs the pinned version into ~/flutter-sdk (or pass a folder)
flutter pub get
flutter analyze
flutter test
```

Building an APK needs the Android SDK. Without the signing secrets the workflow builds a clearly named
`…-UNSIGNED-debug` APK.

## Privacy

No analytics, no crash reporting. The app's logger cannot hold amounts, names, keys or server addresses by design.
Never put real financial data, keys or server addresses into issues, tests or screenshots.

## Licence

GNU Affero General Public License v3.0 (see [`LICENSE`](LICENSE)). Parts are adapted from Sure, which uses the same
licence (see [`third_party/sure/NOTICE`](third_party/sure/NOTICE)).
