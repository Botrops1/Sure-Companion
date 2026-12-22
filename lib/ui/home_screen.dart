import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/app_info.dart';
import '../domain/account.dart';
import '../domain/draft.dart';
import '../domain/entry.dart';
import '../domain/history_filter.dart';
import '../domain/money.dart';
import '../domain/shortcut.dart';
import '../domain/transfer.dart';
import '../l10n/app_localizations.dart';
import '../state/accounts_controller.dart';
import '../state/connection_controller.dart';
import '../state/drafts_controller.dart';
import '../state/entries_controller.dart';
import '../state/lookups_controller.dart';
import '../state/shortcuts_controller.dart';
import '../state/sync_controller.dart';
import 'accounts_setup_screen.dart';
import 'amount_colors.dart';
import 'api_key_screen.dart';
import 'connection_settings_screen.dart';
import 'entry_details.dart';
import 'entry_form_screen.dart';
import 'history_screen.dart';
import 'l10n_text.dart';
import 'panes.dart';
import 'settings_screen.dart';
import 'shortcut_checks.dart';
import 'shortcuts_screen.dart';
import 'sign_in_screen.dart';
import 'stats_screen.dart';
import 'status_tone.dart';
import 'time_text.dart';
import 'waiting_screen.dart';
import 'widgets/category_avatar.dart';
import 'widgets/elapsed.dart';
import 'widgets/entry_row.dart';
import 'widgets/section_heading.dart';

/// Home: the connection status, then the chosen accounts with their balances.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.appInfo});

  final Future<AppInfo> appInfo;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// "+ New entry" with its text at the top of the list; only "+" once the
  /// list is scrolled, so it covers less (issue #88).
  final _extended = ValueNotifier<bool>(true);

  /// The status box is open (a tap on the status in the header).
  bool _statusOpen = false;

  Future<AppInfo> get appInfo => widget.appInfo;

  @override
  void dispose() {
    _extended.dispose();
    super.dispose();
  }

  void _open(BuildContext context, Widget screen) =>
      openPane<void>(context, screen, isEditor: screen is EntryFormScreen);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        // A little less space around the title (16 by default), so the folded
        // status fits on a 360 dp phone.
        titleSpacing: 12,
        // The folded status sits between the name and the gear (issue #106).
        // The name keeps its own width (at most 60% of the bar, for the
        // largest text); the status takes the rest and shortens its text with
        // "…" only when even that does not fit.
        title: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * 0.6,
                ),
                child: Text(
                  l10n.appName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  // A little smaller than a usual title, so the status fits
                  // beside it on a 360 dp phone.
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontSize: 18),
                ),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _StatusChip(
                    open: _statusOpen,
                    onToggle: () => setState(() => _statusOpen = !_statusOpen),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.homeSettingsTooltip,
            onPressed: () => _open(context, SettingsScreen(appInfo: appInfo)),
          ),
        ],
      ),
      floatingActionButton: ValueListenableBuilder<bool>(
        valueListenable: _extended,
        builder: (context, extended, _) => FloatingActionButton.extended(
          // With its text showing, a tooltip would only repeat it for a
          // screen reader.
          tooltip: extended ? null : l10n.homeNewEntry,
          isExtended: extended,
          onPressed: () => _open(context, const EntryFormScreen()),
          icon: const Icon(Icons.add),
          label: Text(l10n.homeNewEntry),
        ),
      ),
      // Pull down = check again and send what waits (plan 6.1: manual trigger).
      // Scrolling, and a list that changes its length (it can jump back to
      // the top without scrolling), both decide whether the text shows.
      body: NotificationListener<Notification>(
        onNotification: (n) {
          final metrics = switch (n) {
            ScrollUpdateNotification(:final metrics) => metrics,
            ScrollMetricsNotification(:final metrics) => metrics,
            _ => null,
          };
          if (metrics != null && metrics.axis == Axis.vertical) {
            _extended.value = metrics.pixels <= 8;
          }
          return false;
        },
        child: RefreshIndicator(
          onRefresh: () => context.read<SyncController>().refresh(),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
            children: [
              // The open status is the first card, above everything else
              // (issue #106).
              if (_statusOpen)
                _StatusBox(onClose: () => setState(() => _statusOpen = false)),
              const StatsCard(),
              // Decision Q25: only there while drafts exist, above the shortcuts.
              const _DraftsSection(),
              const _ShortcutsSection(),
              const SizedBox(height: 24),
              _AccountsSection(
                onChoose: () => _open(context, const AccountsSetupScreen()),
              ),
              const _RecentSection(),
            ],
          ),
        ),
      ),
    );
  }
}

/// The accounts the user chose, with balances from the local database. Works
/// offline: it never waits for the server.
class _AccountsSection extends StatelessWidget {
  const _AccountsSection({required this.onChoose});

  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accounts = context.watch<AccountsController>();
    if (!accounts.loaded) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A Wrap, not a Row: with the largest text size the button moves to a
        // second line instead of overflowing.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SectionHeading(l10n.homeAccountsHeading),
            // The empty card below has the same button, bigger.
            if (accounts.onHome.isNotEmpty || !accounts.hasDownloadedAccounts)
              TextButton(
                onPressed: onChoose,
                child: Text(l10n.homeChooseAccounts),
              ),
          ],
        ),
        // Without the button the header row is lower: the same gap by eye.
        SizedBox(
          height: accounts.onHome.isEmpty && accounts.hasDownloadedAccounts
              ? 12
              : 4,
        ),
        if (accounts.onHome.isEmpty)
          _EmptyAccounts(
            // Three cases: nothing downloaded, nothing added, or accounts
            // added but none of them listed here (issue #42).
            title: !accounts.hasDownloadedAccounts
                ? l10n.homeNoAccountsLoaded
                : accounts.added.isEmpty
                ? l10n.homeNoAccountsChosen
                : l10n.homeNoAccountsOnHome,
            body: !accounts.hasDownloadedAccounts
                ? l10n.homeNoAccountsLoadedBody
                : accounts.added.isEmpty
                ? l10n.homeNoAccountsChosenBody
                : l10n.homeNoAccountsOnHomeBody,
            // Nothing to choose from before the first download.
            onChoose: accounts.hasDownloadedAccounts ? onChoose : null,
          )
        else
          // One card per currency: its accounts, then the total of that
          // currency (issue #29).
          for (final group in accounts.groups)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _CurrencyCard(group: group, money: accounts.money),
            ),
      ],
    );
  }
}

/// The shortcuts (plan 13, screen 3): one button per place the user goes often.
/// A tap opens the entry form already filled in, with the cursor in the amount.
/// Works offline: it reads only the local database.
class _ShortcutsSection extends StatelessWidget {
  const _ShortcutsSection();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final controller = context.watch<ShortcutsController>();
    if (!controller.loaded) return const SizedBox.shrink();
    void manage() => openPane<void>(context, const ShortcutsScreen());

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // A Wrap, not a Row: with the largest text size the button moves to a
          // second line instead of overflowing.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SectionHeading(l10n.shortcutsHeading),
              TextButton(onPressed: manage, child: Text(l10n.shortcutsManage)),
            ],
          ),
          if (controller.shortcuts.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.shortcutsEmpty, style: textTheme.bodyMedium),
                    const SizedBox(height: 12),
                    FilledButton.tonal(
                      onPressed: manage,
                      child: Text(l10n.shortcutsAddFirst),
                    ),
                  ],
                ),
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final shortcut in controller.shortcuts)
                  _ShortcutChip(shortcut: shortcut),
              ],
            ),
        ],
      ),
    );
  }
}

/// Unfinished entries kept on this phone (decision Q25). Shown only while there
/// is at least one. Closed, it shows only the oldest draft and says how many
/// more there are; "Show all" opens the whole list (issue #47). A tap on a
/// draft opens the entry form with it.
class _DraftsSection extends StatefulWidget {
  const _DraftsSection();

  @override
  State<_DraftsSection> createState() => _DraftsSectionState();
}

class _DraftsSectionState extends State<_DraftsSection> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final drafts = context.watch<DraftsController>();
    if (!drafts.loaded || drafts.drafts.isEmpty) return const SizedBox.shrink();
    // The controller lists the newest first; here the oldest comes first, so
    // the draft that has waited longest is the one that stays in view.
    final oldestFirst = drafts.drafts.reversed.toList();
    final total = oldestFirst.length;
    final canExpand = total > 1;
    final expanded = canExpand && _showAll;
    final shown = expanded ? oldestFirst : oldestFirst.take(1).toList();
    final count = expanded || !canExpand
        ? l10n.draftsCount(total)
        : l10n.draftsCountShown(total - 1);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The heading with its small count, and the button on the right. The
          // heading and count are a Wrap, so with the largest text size the
          // count moves to a second line instead of overflowing.
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SectionHeading(l10n.draftsHeading),
                    Text(
                      count,
                      key: const Key('drafts-count'),
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (canExpand)
                TextButton(
                  key: const Key('drafts-toggle'),
                  onPressed: () => setState(() => _showAll = !_showAll),
                  child: Text(
                    expanded ? l10n.draftsShowFewer : l10n.draftsShowAll,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [for (final draft in shown) _DraftTile(draft: draft)],
            ),
          ),
        ],
      ),
    );
  }
}

class _DraftTile extends StatelessWidget {
  const _DraftTile({required this.draft});

  final Draft draft;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final accounts = context.watch<AccountsController>();
    final entries = context.watch<EntriesController>();
    final lookups = context.watch<LookupsController>();
    final c = draft.content;
    final cents = c.amountCents;
    final currency = c.currency;
    // With a minus for an expense, like every other row.
    final signed = cents == null || c.type != EntryType.expense
        ? cents
        : -cents;
    final amount = signed != null && currency != null
        ? accounts.money.format(Money(signed, currency))
        : l10n.draftNoAmount;
    String? nameOf(String? id) => [
      for (final cat in entries.categories)
        if (cat.id == id) cat.name,
    ].firstOrNull;
    // A draft split by category is named after its categories, like a saved
    // split entry (issue #69).
    final splitNames = <String>{
      for (final part in c.categorySplit ?? const <DraftSplitPart>[])
        ?nameOf(part.id),
    };
    final categoryName = splitNames.length > 1
        ? splitNames.join(' + ')
        : nameOf(c.categoryId);
    final merchantName =
        c.newMerchantName ?? lookups.merchantById(c.merchantId)?.name;
    final what =
        merchantName ??
        c.note ??
        categoryName ??
        (draft.fromNotification ? l10n.draftReminder : l10n.draftUntitled);
    // What is known so far, in the order of the other rows: date, account,
    // category. What is still open is simply not there.
    final accountNames = <String>{
      for (final id
          in c.accountSplit != null && !c.type.isTransfer
              ? [for (final part in c.accountSplit!) part.id]
              : [c.accountId])
        if (id != null) ?accounts.accountName(id),
    }.join(' + ');
    final toName = c.toAccountId == null
        ? null
        : accounts.accountName(c.toAccountId!);
    final details = [
      dayText(c.date, entries.dateFormat),
      if (c.type.isTransfer && accountNames.isNotEmpty && toName != null)
        l10n.entryTransferTitle(accountNames, toName)
      else if (accountNames.isNotEmpty)
        accountNames,
      if (!c.type.isTransfer && categoryName != null && categoryName != what)
        categoryName,
    ].join(' · ');
    final category = splitNames.length > 1
        ? null
        : entries.categoryById(c.categoryId);
    // The same row as an entry in the history (issue #87, U7). A draft without
    // a category shows what it came from: a notification or the form.
    final icon = PlainEntryAvatar(
      icon: draft.fromNotification
          ? Icons.notifications_outlined
          : Icons.edit_note_outlined,
    );
    return EntryRow(
      avatar: category != null
          ? CategoryAvatar(category, size: entryAvatarSize)
          : icon,
      // Said for a screen reader, and written when the icon is left out at
      // the largest text sizes.
      badgeText: draft.fromNotification
          ? l10n.draftFromNotificationTooltip
          : null,
      title: Text(
        what,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodyLarge,
      ),
      lines: [details],
      amount: amount,
      amountColor: cents == null
          ? scheme.onSurfaceVariant
          : amountColor(
              context,
              c.type == EntryType.income
                  ? AmountKind.income
                  : (c.type.isTransfer
                        ? AmountKind.transfer
                        : AmountKind.expense),
            ),
      onTap: () => openPane<void>(
        context,
        EntryFormScreen(draftId: draft.id),
        isEditor: true,
      ),
    );
  }
}

class _ShortcutChip extends StatelessWidget {
  const _ShortcutChip({required this.shortcut});

  final Shortcut shortcut;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final problems = shortcutProblems(context, shortcut);
    // Outlined in the colour of its category (red while something is gone) and
    // with its icon before the name, so a button is recognised at a glance.
    final outline = shortcutOutline(context, shortcut, problems);
    return ActionChip(
      tooltip: l10n.shortcutUseTooltip(shortcut.label),
      avatar: shortcutIcon(context, shortcut, problems),
      label: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 240),
        child: Text(shortcut.label, overflow: TextOverflow.ellipsis),
      ),
      side: outline == null ? null : BorderSide(color: outline, width: 2),
      onPressed: () => openShortcut(context, shortcut),
    );
  }
}

/// The last entries (issue #88: four, only of the accounts listed on the home
/// screen), the same rows as in the history, and "See all", which opens the
/// history with no filter.
class _RecentSection extends StatelessWidget {
  const _RecentSection();

  /// How many entries the home screen shows (owner's decision, issue #88).
  static const int count = 4;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final entries = context.watch<EntriesController>();
    final accounts = context.watch<AccountsController>();
    if (!entries.loaded || !accounts.loaded) return const SizedBox.shrink();
    final onHome = {for (final a in accounts.onHome) a.id};
    bool listed(ListItem item) {
      final entry = item.entry;
      if (entry != null) return onHome.contains(entry.accountId);
      return item.transfer!.halves.any((h) => onHome.contains(h.accountId));
    }

    // Not only this month: on the 1st, last month's entries are still the
    // recent ones (entries dated after today are left out).
    final recent = sortHistory([
      for (final item in entries.recentItems)
        if (listed(item)) item,
    ], HistorySort.newest).take(count).toList();

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // A Wrap, not a Row: with the largest text size the button moves to
          // a second line instead of overflowing.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SectionHeading(l10n.homeRecentHeading),
              TextButton(
                key: const Key('home-see-all'),
                onPressed: () => openPane<void>(context, const HistoryScreen()),
                child: Text(l10n.homeRecentSeeAll),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Card(
            child: recent.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      l10n.homeRecentEmpty,
                      style: textTheme.bodyMedium,
                    ),
                  )
                : Column(
                    children: [
                      for (final item in recent) RecentEntryTile(item: item),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _EmptyAccounts extends StatelessWidget {
  const _EmptyAccounts({
    required this.title,
    required this.body,
    required this.onChoose,
  });

  final String title;
  final String body;

  /// The next step, as a real button in the card (as the empty shortcuts card
  /// has one).
  final VoidCallback? onChoose;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(body, style: textTheme.bodyMedium),
            if (onChoose != null) ...[
              const SizedBox(height: 12),
              FilledButton(
                onPressed: onChoose,
                child: Text(AppLocalizations.of(context).homeChooseAccounts),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The accounts of one currency and, under them, the total of that currency.
class _CurrencyCard extends StatelessWidget {
  const _CurrencyCard({required this.group, required this.money});

  final AccountGroup group;
  final MoneyFormat money;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final total = group.total;
    return Card(
      child: Column(
        children: [
          for (final account in group.accounts)
            _AccountTile(account: account, money: money),
          // A card with one account shows no total: it would repeat the
          // balance just above it (issue #86, U14). Gone accounts are not in
          // the total, so they do not count here either.
          if (total != null &&
              group.accounts.where((a) => !a.isGone).length > 1) ...[
            const Divider(height: 1, indent: 16, endIndent: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: _AmountRow(
                label: l10n.homeTotal,
                amount: money.format(total),
                bold: true,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({required this.account, required this.money});

  final Account account;
  final MoneyFormat money;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    // Entries that are only on this phone: shown next to the server balance,
    // never added to it (decision Q18).
    final entries = context.watch<EntriesController>();
    final waitingCents = entries.waitingCentsFor(account.id);
    final hasWaiting = entries.waitingCountFor(account.id) > 0;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _AmountRow(
            label: account.name,
            amount: money.format(account.balance),
            dimmed: account.isGone,
          ),
          if (hasWaiting)
            Text(
              l10n.homeAccountWaiting(
                '${waitingCents > 0 ? '+' : ''}'
                '${money.format(Money(waitingCents, account.currency))}',
              ),
              style: textTheme.bodySmall,
            ),
          if (account.isGone)
            Text(
              l10n.homeAccountGone,
              style: textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
        ],
      ),
    );
    // Tap an account = new entry for that account (plan 13, screen 3). An
    // account the server no longer has cannot receive entries.
    if (account.isGone) return content;
    // One element for a screen reader: the name, the balance and what waits,
    // read as the label of the button ("Test Wallet, 12,50 €, button").
    return MergeSemantics(
      child: Semantics(
        button: true,
        hint: l10n.homeAddToAccount(account.name),
        child: InkWell(
          onTap: () => openPane<void>(
            context,
            EntryFormScreen(initialAccountId: account.id),
            isEditor: true,
          ),
          child: content,
        ),
      ),
    );
  }
}

/// A name on the left and an amount on the right. The name wraps; the amount
/// does not shrink.
class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.amount,
    this.bold = false,
    this.dimmed = false,
  });

  final String label;
  final String amount;
  final bool bold;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    // At the largest text sizes the amount goes under the name: beside it, a
    // name broke in the middle of a word ("Saving-s").
    final stacked = MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    final color = dimmed ? scheme.onSurfaceVariant : null;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final name = Text(
              label,
              // An account name looks like its balance: same font, size
              // and weight (issue #49). The Total row keeps its own style.
              style: bold
                  ? textTheme.titleMedium?.copyWith(color: color)
                  : textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
            );
            final value = FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                amount,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            );
            if (stacked) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  name,
                  Align(alignment: Alignment.centerRight, child: value),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: name),
                const SizedBox(width: 12),
                // The amount keeps its size as long as it fits in 65% of the
                // row. Only an extreme amount shrinks, so a number never
                // overflows or pushes the name out.
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * 0.65,
                  ),
                  child: value,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// What the status says for each connection phase: the icon, the colour, the
/// title, the lines under it and the button (if the user can fix something).
class _StatusView {
  _StatusView(
    BuildContext context,
    ConnectionController controller, {
    required VoidCallback onEnterKey,
    required VoidCallback onAddresses,
  }) {
    final l10n = AppLocalizations.of(context);
    // Signed in with email and password: there is no key to talk about.
    final login = controller.usesLogin;
    title = l10n.homeChecking;
    switch (controller.phase) {
      case ConnectionPhase.connected:
        icon = Icons.check_circle_outline;
        title = l10n.homeConnected;
        final name = controller.familyName;
        if (name != null && name.isNotEmpty) lines.add(l10n.homeFamily(name));
        final active = controller.activeAddress;
        if (active != null) {
          lines.add(l10n.homeVia(addressKindVia(l10n, active.address.kind)));
        }
      case ConnectionPhase.offline:
        icon = Icons.cloud_off;
        explainsQueueProblem = true;
        title = l10n.homeOffline;
        lines.add(l10n.homeOfflineBody);
        final name = controller.familyName;
        if (name != null && name.isNotEmpty) lines.add(l10n.homeFamily(name));
      case ConnectionPhase.keyRejected:
        icon = Icons.key_off;
        explainsQueueProblem = true;
        title = login ? l10n.homeLoginRejected : l10n.homeKeyRejected;
        lines.add(
          login ? l10n.homeLoginRejectedBody : l10n.homeKeyRejectedBody,
        );
        action = FilledButton(
          onPressed: onEnterKey,
          child: Text(
            login ? l10n.connectionSignInAgain : l10n.homeKeyEnterNew,
          ),
        );
      case ConnectionPhase.forbidden:
        icon = Icons.block;
        explainsQueueProblem = true;
        title = login ? l10n.homeLoginForbidden : l10n.homeForbidden;
        lines.add(login ? l10n.homeLoginForbiddenBody : l10n.homeForbiddenBody);
        action = FilledButton(
          onPressed: onEnterKey,
          child: Text(
            login ? l10n.connectionSignInAgain : l10n.homeKeyEnterNew,
          ),
        );
      case ConnectionPhase.rateLimited:
        icon = Icons.hourglass_bottom;
        title = l10n.homeRateLimited;
        lines.add(l10n.homeRateLimitedBody);
      case ConnectionPhase.wrongFamily:
        icon = Icons.warning_amber;
        explainsQueueProblem = true;
        title = l10n.homeWrongFamily;
        lines.add(l10n.homeWrongFamilyBody);
        action = FilledButton(
          onPressed: onAddresses,
          child: Text(l10n.homeServerAddresses),
        );
      case ConnectionPhase.certificateProblem:
        icon = Icons.gpp_maybe_outlined;
        title = l10n.homeCertificateProblem;
        lines.add(
          controller.untrustedCertificate?.changed ?? false
              ? l10n.homeCertificateChangedBody
              : l10n.homeCertificateProblemBody,
        );
        action = FilledButton(
          onPressed: onAddresses,
          child: Text(l10n.homeServerAddresses),
        );
      case ConnectionPhase.insecureAddress:
        icon = Icons.lock_open;
        title = l10n.homeInsecureAddress;
        lines.add(l10n.homeInsecureAddressBody);
        action = FilledButton(
          onPressed: onAddresses,
          child: Text(l10n.homeServerAddresses),
        );
      case ConnectionPhase.serverProblem:
        icon = Icons.error_outline;
        explainsQueueProblem = true;
        title = l10n.homeServerProblem;
        lines.add(l10n.homeServerProblemBody);
        action = FilledButton(
          onPressed: onAddresses,
          child: Text(l10n.homeServerAddresses),
        );
      case ConnectionPhase.unchecked:
      case ConnectionPhase.loading:
      case ConnectionPhase.noKey:
      case ConnectionPhase.storageError:
      case ConnectionPhase.databaseError:
        break;
    }
    if (controller.isChecking &&
        controller.phase == ConnectionPhase.unchecked) {
      title = l10n.homeChecking;
    }
  }

  IconData icon = Icons.sync;
  late String title;
  final lines = <String>[];
  Widget? action;

  /// True when [lines] already say why entries cannot be sent (no connection, a
  /// key that does not work, ...), so the queue part of the box does not say it
  /// a second time.
  bool explainsQueueProblem = false;
}

/// What the connection status says now (issues #29, #41, #46, #87 and
/// #106), worked out once for the header and for the box.
///
/// Green when online, grey when offline, red when offline with entries
/// waiting. Any other problem (a key that no longer works, ...) shows its short
/// title in red, so a problem is never hidden behind "Online" (decision Q5).
class _StatusSummary {
  _StatusSummary(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    controller = context.watch<ConnectionController>();
    final entries = context.watch<EntriesController>();
    waiting = entries.waitingCount;
    attention = entries.needsAttentionCount;
    final pending = waiting + attention;
    final phase = controller.phase;
    final tone = statusTone(phase, pending, hasProblem: entries.hasSendProblem);
    color = statusColor(context, tone);
    void leaveTo(Widget screen) => openPane<void>(context, screen);
    view = _StatusView(
      context,
      controller,
      onEnterKey: () => leaveTo(
        controller.usesLogin ? const SignInScreen() : const ApiKeyScreen(),
      ),
      onAddresses: () => leaveTo(const ConnectionSettingsScreen()),
    );
    final last = controller.lastCheckedAt;
    final settled =
        phase != ConnectionPhase.unchecked && phase != ConnectionPhase.loading;
    final online = phase == ConnectionPhase.connected;
    final known = online || phase == ConnectionPhase.offline;
    final state = online ? l10n.homeOnline : l10n.homeOffline;

    // The long form, the first line of the open box.
    var text = view.title;
    if (known) {
      text = last == null
          ? state
          : l10n.homeStatusUpdated(
              state,
              formatWhen(
                context,
                last,
                dateFormat: entries.dateFormat,
                now: entries.now(),
              ),
            );
    }
    if (controller.isChecking && !settled) {
      text = l10n.homeChecking;
    } else if (pending > 0) {
      text = l10n.homeStatusWithPending(text, l10n.homeStatusPending(pending));
    }
    longText = text;

    // The short form in the header, between the app name and the gear (issue
    // #106): it has to fit there folded.
    if (controller.isChecking && !settled) {
      shortText = l10n.homeStatusShortChecking;
    } else if (known) {
      shortText = pending > 0
          ? l10n.homeStatusShortPending(state, pending)
          : last == null
          ? state
          : l10n.homeStatusShort(
              state,
              formatWhenShort(
                context,
                last,
                dateFormat: entries.dateFormat,
                now: entries.now(),
              ),
            );
    } else {
      shortText =
          _shortTitle(l10n, phase, login: controller.usesLogin) ?? view.title;
    }
  }

  late final ConnectionController controller;
  late final _StatusView view;
  late final Color color;
  late final int waiting;
  late final int attention;
  late final String longText;
  late final String shortText;

  static String? _shortTitle(
    AppLocalizations l10n,
    ConnectionPhase phase, {
    required bool login,
  }) => switch (phase) {
    ConnectionPhase.keyRejected || ConnectionPhase.forbidden =>
      login ? l10n.homeStatusShortLogin : l10n.homeStatusShortKey,
    ConnectionPhase.rateLimited => l10n.homeStatusShortBusy,
    ConnectionPhase.wrongFamily => l10n.homeStatusShortFamily,
    ConnectionPhase.certificateProblem => l10n.homeStatusShortCertificate,
    ConnectionPhase.insecureAddress => l10n.homeStatusShortHttps,
    ConnectionPhase.serverProblem => l10n.homeStatusShortServer,
    _ => null,
  };
}

/// The folded status in the header, between the app name and the settings
/// gear (issue #106; before, it was the first line of the list): an icon and
/// a short text in the status colour. A tap opens the full status as the
/// first card of the home screen ([_StatusBox]); another tap closes it.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.open, required this.onToggle});

  final bool open;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final status = _StatusSummary(context);
    final color = status.color;
    return Semantics(
      button: true,
      expanded: open,
      hint: open ? l10n.homeStatusCloseHint : l10n.homeStatusOpenHint,
      child: InkWell(
        key: const Key('status-line'),
        borderRadius: BorderRadius.circular(24),
        onTap: onToggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (status.controller.isChecking)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(status.view.icon, size: 16, color: color),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    status.shortText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                    style: textTheme.labelMedium?.copyWith(color: color),
                  ),
                ),
                Icon(
                  open ? Icons.expand_less : Icons.expand_more,
                  size: 16,
                  color: color,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The open status: a box in the status colour, the first card of the home
/// screen (issue #106). It holds the long line ("Offline, updated 14:32, 3
/// pending") and the full status, with the queue (issue #46): how many entries
/// wait, how long the oldest has waited, why nothing is sent, "Show list" and
/// "Try now". A tap on its first line closes it, like the header does.
class _StatusBox extends StatelessWidget {
  const _StatusBox({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final status = _StatusSummary(context);
    final color = status.color;
    return Container(
      key: const Key('status-box'),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        border: Border.all(color: color.withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: true,
            expanded: true,
            hint: l10n.homeStatusCloseHint,
            child: InkWell(
              key: const Key('status-box-line'),
              borderRadius: BorderRadius.circular(12),
              onTap: onClose,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Icon(status.view.icon, size: 20, color: color),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          status.longText,
                          style: textTheme.titleSmall?.copyWith(color: color),
                        ),
                      ),
                      Icon(Icons.expand_less, size: 20, color: color),
                    ],
                  ),
                ),
              ),
            ),
          ),
          _StatusDetails(
            view: status.view,
            showTitle: !status.longText.startsWith(status.view.title),
            color: color,
            waiting: status.waiting,
            attention: status.attention,
          ),
        ],
      ),
    );
  }
}

/// The full status, inside the box under the status line. It follows the
/// connection while it is open (for example while "Check again" runs).
class _StatusDetails extends StatelessWidget {
  const _StatusDetails({
    required this.view,
    required this.showTitle,
    required this.color,
    required this.waiting,
    required this.attention,
  });

  final _StatusView view;
  final bool showTitle;
  final Color color;
  final int waiting;
  final int attention;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final controller = context.watch<ConnectionController>();
    final accounts = context.watch<AccountsController>();
    final entries = context.watch<EntriesController>();
    final sync = context.watch<SyncController>();
    final last = controller.lastCheckedAt;
    final balances = accounts.updatedAt;
    final pending = waiting + attention;
    final since = pending > 0 ? entries.oldestUnsyncedSince : null;
    final problem = pending > 0 && !view.explainsQueueProblem
        ? queueProblemText(
            l10n,
            controller.phase,
            entries,
            login: controller.usesLogin,
          )
        : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Not when the line above starts with the same words.
          if (showTitle)
            Semantics(
              header: true,
              child: Text(
                view.title,
                style: textTheme.titleMedium?.copyWith(color: color),
              ),
            ),
          for (final line in view.lines)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(line, style: textTheme.bodyMedium),
            ),
          if (waiting > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                l10n.queueWaiting(waiting),
                style: textTheme.bodyMedium,
              ),
            ),
          if (attention > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                l10n.queueNeedsAttention(attention),
                style: textTheme.bodyMedium,
              ),
            ),
          if (since != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: ElapsedText(
                since: since,
                now: entries.now,
                builder: (duration) =>
                    l10n.queueUnsyncedFor(durationText(l10n, duration)),
                style: textTheme.bodyMedium,
              ),
            ),
          if (problem != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                problem,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (pending > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(l10n.queueSafe, style: textTheme.bodySmall),
            ),
          if (last != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                l10n.homeLastChecked(
                  formatWhen(
                    context,
                    last,
                    dateFormat: entries.dateFormat,
                    now: entries.now(),
                  ),
                ),
                style: textTheme.bodySmall,
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              balances == null
                  ? l10n.homeBalancesNotUpdated
                  : l10n.homeBalancesUpdated(
                      formatWhen(
                        context,
                        balances,
                        dateFormat: entries.dateFormat,
                        now: entries.now(),
                      ),
                    ),
              style: textTheme.bodySmall,
            ),
          ),
          if (view.action != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: view.action,
            ),
          // A Wrap, not a Row: at the largest text size the buttons go on a
          // second line instead of overflowing.
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                if (pending > 0) ...[
                  TextButton(
                    onPressed: () =>
                        openPane<void>(context, const WaitingScreen()),
                    child: Text(l10n.queueShowList),
                  ),
                  TextButton(
                    onPressed: sync.isSyncing ? null : sync.syncNow,
                    child: Text(
                      sync.isSyncing ? l10n.queueSending : l10n.queueTryNow,
                    ),
                  ),
                ],
                TextButton(
                  onPressed: controller.isChecking
                      ? null
                      : () => context.read<SyncController>().refresh(),
                  child: Text(l10n.homeCheckAgain),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
