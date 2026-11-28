# Security policy

Sure Companion handles financial data and the key to your Sure server, so security reports are welcome.

## Reporting a vulnerability

Please **do not open a public issue** for a security problem.

Report it privately instead:
[**Report a vulnerability**](https://github.com/Botrops1/Sure-Companion/security/advisories/new)
(GitHub's private vulnerability reporting; only the maintainer sees it).

Helpful to include:

- what an attacker can do, and what they need for it (for example: on the same Wi-Fi, another app on the phone,
  physical access to an unlocked phone);
- the steps to reproduce it, the app version (shown on the About screen) and the Android version;
- invented data only: never real amounts, API keys, server addresses or screenshots of your finances.

This is a hobby project maintained in spare time. Expect a first answer within about two weeks. Once a fix is released,
the advisory is published and credits you, unless you prefer not to be named.

## Supported versions

Only the **latest release** gets fixes. Please check that the problem still exists there.

## In scope

- The Android app in this repository: storage on the phone, the connection to the server (HTTPS, certificate pinning),
  the app lock, widgets, payment notifications, logs and diagnostics.
- The build and release workflows in `.github/workflows/`.

## Not in scope

- The Sure server itself: report those to the [Sure project](https://github.com/we-promise/sure/security).
- Attacks that need a rooted phone, or an unlocked phone in someone else's hands while the app lock is off.
- Setups that ignore the app's own warnings, for example trusting a certificate fingerprint you did not compare.

How the app protects your data is described in the README, section
[Security and privacy](README.md#security-and-privacy).
