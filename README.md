# Sure Companion

An **unofficial** offline-first Android app for quickly entering transactions into a self-hosted
[Sure](https://github.com/we-promise/sure) finance server. **Not affiliated with the Sure project.**

The app keeps its own encrypted copy of your accounts and recent transactions on the phone, so you can add entries
without a connection and let it sync to your Sure server later.

## Status

Early development. Milestone **M8 (shortcuts)**: after you connect and choose your accounts (M1, M2), the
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
