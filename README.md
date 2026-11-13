# Sure Companion

An **unofficial** offline-first Android app for quickly entering transactions into a self-hosted
[Sure](https://github.com/we-promise/sure) finance server. **Not affiliated with the Sure project.**

The app keeps its own encrypted copy of your accounts and recent transactions on the phone, so you can add entries
without a connection and let it sync to your Sure server later.

## Status

Early development. Milestone **M2 (accounts with balances)**: after you connect (M1: server addresses, API key), the app
downloads your accounts into an encrypted database on the phone. You choose which cash accounts the home screen shows,
drag them into your order, and see their balances (formatted for your family's language, for example `1.234,56 €`),
the time of the last update, and a total per currency. The home screen also works without a connection, with the last
known balances. You cannot add transactions yet (that is M3). The plan is in [`docs/plan.md`](docs/plan.md) and the open
decisions in [`docs/open-questions.md`](docs/open-questions.md).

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
