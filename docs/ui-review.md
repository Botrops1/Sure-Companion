# App interface review (December 2026)

Status: **built** (issues #86 to #88). A second review followed in December 2026: see decision Q39 in `open-questions.md`.
The text below is the review as it was written. Each finding has an id (U1, U2, …) so we can say "do U3, skip U12".

How this was made: the current screens were drawn with the screenshot tool (`tool/screenshots/`, fake server,
invented data, 400 × 1500 dp) and the code in `lib/ui/` and `lib/app/theme.dart` was read. Nothing was tested on a
phone. The comparison is with Material 3 guidance and with patterns that well-known money apps share (Monzo,
Revolut, Wallet by BudgetBakers, Spendee, Monefy, YNAB). We don't copy any of them; we only use the common patterns.

## Overall verdict

The base is solid: Material 3, one calm accent colour, round category icons used the same way everywhere, big
readable amounts, care for large text sizes and screen readers, and an honest offline status. The problems are
not "bad design" but **drift**: each screen was built in its own milestone and made its own small choices (date
format, text field style, list style, where the main button sits, how much explanation text). Together that makes
the app feel less "one piece" than it is. Most fixes are small and need no change to the plan.

## A. Consistency between screens (the main topic)

| Id | What we see | Why it matters | Proposal | Size |
|----|-------------|----------------|----------|------|
| U1 | **Three date formats.** History and the form use Sure's format (17.11.2026). The Waiting screen shows `2026-11-17` (raw ISO). The status line and "Last checked" use the phone's US style ("Nov 17, 2026 9:15 AM") when it is not today. | Dates are what people scan most after amounts. Three formats look like three apps. | One date helper everywhere: Sure's date format, plus the time where needed. | small |
| U2 | **Two text field styles.** Entry form, filters, shortcut editor and history search use an underline. Sign-in, API key and "Server address" use a full box. | Fields are the most repeated element. Mixed styles look unfinished. | Pick one (recommended: the box style, "outlined", or Material 3's "filled"), set it once in the theme. | small |
| U3 | **Same field, different words.** Entry form: "Merchant (optional) / Choose a merchant / Choose tags". Shortcut editor: "Merchant / No merchant chosen / No tags chosen". Amount is the big first field in the form but the 4th small field in the shortcut editor. Category has a ▼ in the form and an ✕ in the editor. | Users learn a field once; it should look and read the same wherever it appears. | Same labels, same empty text, same order (amount first) in both forms. | small |
| U4 | **Navigation hints vary.** In Settings, "Server and key" and "About" have a › arrow, "Payment notifications" also opens a screen but has none. "Server and key" opens a screen titled "Connection". | The › tells "this opens a page". A title that differs from the button makes people wonder if they landed right. | › on every row that opens a page; screen title = row title. | small |
| U5 | **Cards are 4 px off the grid.** Cards keep Flutter's default 4 px margin, so their edge sits inside the headings above them (Home, Shortcuts, Choose accounts), while the status box and the Connection card sit flush. | Edges that almost line up look like a mistake. | Card margin 0 in the theme; spacing comes from the list. | small |
| U6 | **Sort and Filter icons look alike** and sit next to each other on History (☰-like lines both). The category picker uses the same "sort" icon. | People tap the wrong one. | Sort → `swap_vert` icon (or move sorting into the Filters screen); filter keeps its funnel-lines icon. | small |
| U7 | **List rows have five looks.** History: flat row with icon. Waiting: one card per entry, bold title, no category icon, ISO date, and "Tap to change or delete" in each card *and* again under the list. Drafts on Home: another row type. Shortcuts and Choose accounts: cards. Settings: flat rows. | An entry should look the same wherever it shows. | One shared "entry row" (icon, title, account · category, amount, small status badge) used in History, Waiting and Drafts. Remove the duplicate hint on Waiting. | medium |
| U8 | **Main button placement varies.** Entry form and shortcut editor: Save at the end of the content (scrolls away on small phones, hidden by the keyboard). Filters: "Show entries" pinned at the bottom. Shortcuts: "New shortcut" small pill on the left. Waiting: "Try sending now" at the top. | One rule = muscle memory. Money apps keep Save always reachable. | Rule: the screen's main action is pinned at the bottom (like Filters), full width. Secondary actions are text buttons. | medium |
| U9 | **Two labelling systems in the form.** "Date" is a bold heading above chips, "Account"/"Category" are small labels inside fields. Section headings are teal on Settings but white on Home and Choose accounts. | Small, but adds to the "patchwork" feel. | One heading style for sections (decide teal or white) and consistent field labels. | small |
| U10 | **No shared design rules in code.** The theme only sets the colour seed and the app bar. Font sizes are set by hand in 4 files; green/blue/white are hard-coded (`Colors.green.shade400` etc.) in 3. Online-green and the teal accent are two near-identical hues. | This is the root cause of U2–U9: without central rules, every screen re-decides. | Add to the theme: input, card, chip, list tile and button styles; a spacing scale (4/8/12/16/24, already used de facto); income/transfer/online colours in one place. | medium |
| U11 | **App is always dark**, though a light theme exists in code and the widgets now follow the phone's light/dark mode (issue #67). | A light-mode user sees light widgets and a dark app. | Follow the phone setting (default) with an option "Always dark". Needs a decision in `open-questions.md`. | medium |

## B. Home screen

| Id | What we see | Proposal | Size |
|----|-------------|----------|------|
| U12 | The status line takes the top spot and wraps to two lines: "Online, updated Nov 17, 2026 9:15 AM, 1 pending". Successful apps show sync state quietly and only shout when the user must act. | When all is fine: one short line "✓ Up to date · 9:15" (or "1 waiting"). Keep the coloured box and buttons for offline-with-waiting and problems. | small |
| U13 | Account name is as big and bold as the balance (issue #49, on your request), so three rows of bold text compete. | Re-check on the phone: name regular weight, balance bold. If you still prefer #49, keep it. | small |
| U14 | A currency with one account shows "Test Dollars 700,00 $" and again "Total 700,00 $". | Hide "Total" when the card has one account. | small |
| U15 | History is a card at the bottom. Most money apps show the **last 3–5 entries on home** with "See all". | Replace the card with "Recent" rows (the U7 row) + "See all". Changes plan screen 3 → needs plan update. | medium |
| U16 | The "+" button has no text. | Extended button "+ New entry" that shrinks to "+" when scrolling (Material 3 pattern). | small |

## C. Entry form (the most used screen)

| Id | What we see | Proposal | Size |
|----|-------------|----------|------|
| U17 | **Bug:** on a transfer the note says "If you leave this empty, the category name is used", but transfers have no category. | Show a transfer-specific hint, or none. | small |
| U18 | Empty amount is just a blank line with € far right. In quick-entry apps the amount is the hero. | Placeholder "0,00", larger number, currency right after the number. | small |
| U19 | The split buttons are unlabeled fork icons in tall outlined shapes next to Account and Category. They make those two fields narrower than the rest and their meaning isn't obvious. | A text button "Split" under the field (or in the ⋮ menu), fields full width. | small |
| U20 | Transfer shows a 5-line explanation permanently. Settings rows have up to 8 lines of subtitle; Payment notifications starts with a 9-line paragraph. | Rule: subtitles ≤ 2 lines. Longer explanations behind an ⓘ or shown once. Text stays in l10n, just moved. | medium |
| U21 | On "New entry", "Today" is selected *and* the date chip is teal: two highlighted things. | Only the selected chip is highlighted; the date chip is neutral unless a custom date is chosen. | small |

## D. History and filters

| Id | What we see | Proposal | Size |
|----|-------------|----------|------|
| U22 | Day headers are plain dates "17.11.2026". | "Today", "Yesterday", then "Mon 16.11." — common in money apps. Optional: day total on the right. | small |
| U23 | The period is a text line "Entries of 01.11.2026 to 30.11.2026" and older months come with a button at the end. | Month header "November 2026" (the button at the end can stay). A full month switcher would be a feature → later. | small |
| U24 | A waiting entry gets a third text line "Waiting · unsynced for less than 1 min". | A small clock badge on the icon or next to the amount; text stays for screen readers. | small |
| U25 | Filters: intro text touches the app bar; collapsed groups don't say what's selected. | Normal top spacing; show "2 selected" on a closed group. | small |

## E. Settings and other screens

| Id | What we see | Proposal | Size |
|----|-------------|----------|------|
| U26 | Connection screen: "Remove key" looks like a normal button; "Test" sits left, arrows and bin right in the same card. | Destructive actions in the error colour; actions of one card on one side. | small |
| U27 | Choose accounts: three icons (eye, red minus, handle) squeeze the name, so "Cash or bank account" wraps. | Eye as a switch or in a ⋮ menu; keep handle. | small |

## What already works well (keep it)

- Round category icons with the category colour, used in picker, form, history and shortcuts.
- Shortcut chips outlined in the category colour: unique and easy to recognise.
- Big, tabular amounts; green only for income; blue for transfers.
- Large text sizes handled (Wrap instead of Row), 48 dp touch targets, screen-reader labels.
- Offline status that is honest and explains what happens to waiting entries.
- Filters screen: pinned main button and "Reset" at top right. A good model for other screens (U8).

## Order and issues

The first plan had 11 issues (#74 to #84, tracking #85). To need fewer PRs and APK builds they were merged
into three, one PR each:

1. **#86 UI part 1/3: fixes and design rules.** U1, U2, U3, U4, U5, U6, U7 (duplicate hint), U9, U10, U14, U17,
   U21, U25, U26, and no APK build for docs-only pushes. Owner chose: outlined text fields (U2), teal section
   headings (U9).
2. **#87 UI part 2/3: layout** (needs #86). U7 shared entry row, U8 pinned main action, U12 quieter status,
   U18/U19 form header, U20 shorter texts, U24 waiting badge, U27 Choose accounts icons. Owner chose: an
   "On the home screen" switch instead of the eye (U27).
3. **#88 UI part 3/3: decisions** (needs #87). U11 light/dark, U13 account row weight, U15 recent entries on
   Home, U16 labelled "+", U22/U23 history headers.
