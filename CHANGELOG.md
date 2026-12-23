# Changelog

What changed in each release of Sure Companion. The newest release is at the top.

The release workflow copies the section of a version into its GitHub release notes, so every release needs a section here
with a heading of the form `## [0.1.0]` before its tag is pushed.

## [Unreleased]

## [0.3.0]

Home-screen widgets you put together yourself (decision Q40), and a second look at the design of every screen (decision Q39).
Checked against **Sure v0.7.6** only. Installs over 0.2.0 and keeps everything on the phone, including the widgets you placed.

### Added
- **One widget, your choice.** Every home-screen widget can show any mix of account balances (one, several or one total), New,
  Drafts and your shortcuts, in the order you like. A new settings screen shows a picture of the widget while you choose, and says
  when something does not fit. Press and hold a widget to open its settings later.

### Fixed
- Going back from a transaction, shortcut or mask you changed no longer throws your typing away without a word: the app asks
  "Discard your changes?" first. An untouched form still closes at once.
- Lists and buttons at the bottom of a page no longer end under Android's button bar.
- Switches that are off, chosen chips and the empty stats rings can be seen in light mode.
- With large text, "Expense", "Transfer", account names and "Description" no longer break in the middle of a word.
- Signed in with email and password, the app now speaks of your login instead of a key, and "Sign in again" opens the right screen.
- If the list of apps for payment notifications cannot be read, the app says so instead of loading forever.

### Changed
- Every list of transactions uses the same small line: date, merchant, account, category. "Waiting and problems" now also shows
  the merchant, the parts of a split and the description of a transfer. Drafts show their account and category, and a minus for an expense.
- A transaction without a category is called "Uncategorized" everywhere (it was "Unknown category" in the lists).
- Removing a server address, removing an account from the app and deleting a mask ask first. Everything that deletes or discards
  something has the same question and a red button.
- The home screen without accounts has a "Choose accounts" button in the card.
- Home-screen widgets have one clear look in Sure's colours, the same as the app, in light and dark mode. Widgets you already placed
  stay where they are and keep what they show.
- Clearer titles: "New mask" and "Edit mask", "Email and password", "Server and login", and "Automatic" for the background settings.

## [0.2.0]

Monthly stats, Sure's look and words, and two halves on foldables and tablets. Checked against **Sure v0.7.6** only. Installs
over 0.1.0 and keeps everything on the phone: the app upgrades its database once by itself, and the first sync after the
update fills in what the stats need.

### Fixed
- Copy diagnostics: an error that happens inside Flutter's own code now says where in Flutter it happened, so the
  `_TypeError` after a notification import (issue #97) can be found.
- Copy diagnostics now shows what the background check did, also when the app has been running for days. Before, those lines only
  appeared after the app was closed and opened again.

### Changed
- The app now looks and speaks like Sure (issue #101): Sure's black, grey and white colours instead of the teal accent, Sure's
  font (Geist), Sure's green and blue for income and transfers, and category icons in their colour on a light tint. The
  transactions list groups each day in a grey box with the number of transactions and the day's total, as in Sure.
- Sure's words: "entry" is now "transaction" everywhere, the list is called "Transactions", the button "New transaction", and the
  "Note" field is now "Description" (it is the description Sure shows in its lists).
- The connection status moved into the header, between the app name and the settings gear, in a short form ("Online · 14:32",
  "Offline · 3 pending", "Key problem"). A tap opens the full status as the first card on the home screen (issue #106).
- When the app logs an unexpected error, the diagnostics now also say where in the app it happened (a file name and a line number, nothing
  from your data). This helps to find the cause of an error that shows up when you open the app.

### Added
- Monthly stats: a small card on home shows this month's expenses and income; a tap opens a screen with two rings (expenses and
  income by category) and the list of categories. Swipe or use the arrows to see other months. Only the accounts on your home
  screen count, and transfers between your own accounts, credit card payments and one-time transactions are left out, like in Sure's
  reports. A Home | All switch in its header counts all accounts in the app instead, and is remembered. The rings stay in place while the
  category list scrolls. No budget needed (issue #106).
- Foldables and tablets: unfolded, the app shows two pages side by side, split at the fold. Home with the history, a new
  entry, or the settings; the settings with one of their pages; the history with the entry you tapped; the waiting list with
  the entry to fix; shortcuts with the editor. Back closes the right page. Folding keeps everything, also a half-typed
  entry (issue #102).
- A draft made from a payment notification offers the category, note and tags of your last entry with the same merchant (or,
  without a merchant, the same amount): one tap on "Use these" fills the empty fields (issue #95).
- A draft opens without the keyboard: it pops up only when you tap the amount or the note (issue #99).

## [0.1.0]

The first public release. Checked against **Sure v0.7.6** only.

### Entering transactions
- Expenses, incomes and transfers between two of your accounts (same currency), with the most used categories one tap away
  and suggestions from earlier notes.
- Split one purchase between categories (one transaction in Sure) or between accounts (one entry per account, saved together).
- Drafts: keep an unfinished entry, including an unfinished split, and finish it later.
- Optional payment notifications: notifications of apps you pick (a wallet or a bank app) become drafts, using patterns you
  write and test in the app.
- Shortcuts for entries you make often, in the colour and icon of their category.
- Create merchants and tags on the phone, also offline.

### Offline first
- Every entry is saved in the phone's encrypted database before the app says "Saved", and sent when the server can be reached.
- Nothing is dropped automatically; an entry the server refuses is kept and marked "needs attention".
- No duplicates: each entry carries its own id, and a lost answer is checked before anything is sent again.
- Optional background check that sends waiting entries every few hours.

### Accounts and history
- Balances per currency, recent entries on the home screen.
- History in calendar months, grouped by day, with search, filters and sorting. Months loaded once stay on the phone and are
  refreshed from the server.
- Edit and delete entries; a change made meanwhile in the web app is shown and you choose.

### Widgets
- Add, drafts and shortcuts (one or two rows), one button (1x1 to 2x2), and balance (accounts side by side, a list, or one
  total). They follow the phone's light or dark mode.

### Security and privacy
- HTTPS only, with certificate pinning for a home server with its own certificate.
- Encrypted database (SQLCipher), keys in the Android Keystore, Google backups off.
- App lock with fingerprint, face or screen lock.
- No analytics, no crash reporting, no ads; logs never hold amounts, names, keys or addresses.

### Known limits
- Transfers arrive in Sure as two entries that Sure suggests as a transfer; confirm them once in the web app.
- Splits and transfers that are already on the server are changed in the web app, not on the phone.
- English only. Shortcuts, drafts and settings are not synced between phones.
