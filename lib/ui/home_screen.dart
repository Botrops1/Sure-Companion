import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/app_info.dart';
import '../l10n/app_localizations.dart';
import '../domain/account.dart';
import '../domain/date_period.dart';
import '../domain/sure_date_format.dart';
import '../domain/money.dart';
import '../domain/shortcut.dart';
import '../state/accounts_controller.dart';
import '../state/connection_controller.dart';
import '../state/entries_controller.dart';
import '../state/shortcuts_controller.dart';
import '../state/sync_controller.dart';
import 'accounts_setup_screen.dart';
import 'api_key_screen.dart';
import 'connection_settings_screen.dart';
import 'entry_form_screen.dart';
import 'history_screen.dart';
import 'l10n_text.dart';
import 'settings_screen.dart';
import 'shortcut_checks.dart';
import 'shortcuts_screen.dart';
import 'time_text.dart';
import 'waiting_screen.dart';

/// Home: the connection status, then the chosen accounts with their balances.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.appInfo});

  final Future<AppInfo> appInfo;

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = context.watch<ConnectionController>();
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appName),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.homeSettingsTooltip,
            onPressed: () => _open(context, SettingsScreen(appInfo: appInfo)),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.large(
        tooltip: l10n.homeNewEntry,
        onPressed: () => _open(context, const EntryFormScreen()),
        child: const Icon(Icons.add),
      ),
      // Pull down = check again and send what waits (plan 6.1: manual trigger).
      body: RefreshIndicator(
        onRefresh: () => context.read<SyncController>().refresh(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
          children: [
            _StatusCard(
              controller: controller,
              onEnterKey: () => _open(context, const ApiKeyScreen()),
              onAddresses: () =>
                  _open(context, const ConnectionSettingsScreen()),
            ),
            const _QueueCard(),
            const _ShortcutsSection(),
            const _HistoryCard(),
            const SizedBox(height: 24),
            _AccountsSection(
              onChoose: () => _open(context, const AccountsSetupScreen()),
            ),
          ],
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
    final textTheme = Theme.of(context).textTheme;
    final accounts = context.watch<AccountsController>();
    if (!accounts.loaded) return const SizedBox.shrink();

    final updatedAt = accounts.updatedAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A Wrap, not a Row: with the largest text size the button moves to a
        // second line instead of overflowing.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.homeAccountsHeading,
                style: textTheme.titleMedium,
              ),
            ),
            TextButton(
              onPressed: onChoose,
              child: Text(l10n.homeChooseAccounts),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (accounts.shown.isEmpty)
          _EmptyAccounts(
            title: accounts.hasDownloadedAccounts
                ? l10n.homeNoAccountsChosen
                : l10n.homeNoAccountsLoaded,
            body: accounts.hasDownloadedAccounts
                ? l10n.homeNoAccountsChosenBody
                : l10n.homeNoAccountsLoadedBody,
          )
        else ...[
          Card(
            child: Column(
              children: [
                for (final account in accounts.shown)
                  _AccountTile(account: account, money: accounts.money),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  for (final total in accounts.totals)
                    _AmountRow(
                      label: l10n.homeTotal,
                      amount: accounts.money.format(total),
                      bold: true,
                    ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          updatedAt == null
              ? l10n.homeBalancesNotUpdated
              : l10n.homeBalancesUpdated(formatWhen(context, updatedAt)),
          style: textTheme.bodySmall,
          textAlign: TextAlign.center,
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
    void manage() => Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ShortcutsScreen()));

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
              Semantics(
                header: true,
                child: Text(
                  l10n.shortcutsHeading,
                  style: textTheme.titleMedium,
                ),
              ),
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

/// The way into the history of the current month (plan 13, screen 7).
class _HistoryCard extends StatelessWidget {
  const _HistoryCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final entries = context.watch<EntriesController>();
    if (!entries.loaded) return const SizedBox.shrink();
    final period = entries.period;
    String day(String iso) {
      final date = parseIsoDate(iso);
      return date == null ? iso : formatSureDate(date, entries.dateFormat);
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: const Icon(Icons.receipt_long_outlined),
          title: Text(l10n.homeHistory),
          subtitle: Text(
            l10n.homeHistoryBody(day(period.start), day(period.end)),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const HistoryScreen()),
          ),
        ),
      ),
    );
  }
}

/// Entries that are on the phone but not (yet) on the server (plan 13, screen
/// 3): how many, how long the oldest has been waiting, and a red banner when
/// something went wrong (decision Q5). It stays until the entries are sent.
class _QueueCard extends StatelessWidget {
  const _QueueCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final entries = context.watch<EntriesController>();
    final sync = context.watch<SyncController>();
    final phase = context.watch<ConnectionController>().phase;
    final waiting = entries.waitingCount;
    final attention = entries.needsAttentionCount;
    if (waiting + attention == 0) return const SizedBox.shrink();

    final problem = queueProblemText(l10n, phase, entries);
    final isRed = problem != null || attention > 0;
    final foreground = isRed ? scheme.onErrorContainer : null;
    final since = entries.oldestUnsyncedSince;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Card(
        color: isRed ? scheme.errorContainer : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    isRed ? Icons.error_outline : Icons.schedule,
                    color: foreground,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (waiting > 0)
                          Text(
                            l10n.queueWaiting(waiting),
                            style: textTheme.titleSmall?.copyWith(
                              color: foreground,
                            ),
                          ),
                        if (attention > 0)
                          Text(
                            l10n.queueNeedsAttention(attention),
                            style: textTheme.titleSmall?.copyWith(
                              color: foreground,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (since != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ElapsedText(
                    since: since,
                    now: entries.now,
                    builder: (duration) =>
                        l10n.queueUnsyncedFor(durationText(l10n, duration)),
                    style: textTheme.bodyMedium?.copyWith(color: foreground),
                  ),
                ),
              if (problem != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    problem,
                    style: textTheme.bodyMedium?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.queueSafe,
                  style: textTheme.bodySmall?.copyWith(color: foreground),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const WaitingScreen(),
                        ),
                      ),
                      child: Text(l10n.queueShowList),
                    ),
                    TextButton(
                      onPressed: sync.isSyncing ? null : sync.syncNow,
                      child: Text(
                        sync.isSyncing ? l10n.queueSending : l10n.queueTryNow,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A line of text that depends on how long ago [since] was, and counts up by
/// itself (every 30 seconds) while it is on screen.
class ElapsedText extends StatefulWidget {
  const ElapsedText({
    super.key,
    required this.since,
    required this.now,
    required this.builder,
    this.style,
  });

  final DateTime since;

  /// The phone's clock (replaced in tests).
  final DateTime Function() now;
  final String Function(Duration elapsed) builder;
  final TextStyle? style;

  @override
  State<ElapsedText> createState() => _ElapsedTextState();
}

class _ElapsedTextState extends State<ElapsedText> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var elapsed = widget.now().difference(widget.since);
    if (elapsed.isNegative) elapsed = Duration.zero;
    return Text(widget.builder(elapsed), style: widget.style);
  }
}

class _EmptyAccounts extends StatelessWidget {
  const _EmptyAccounts({required this.title, required this.body});

  final String title;
  final String body;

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
          ],
        ),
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
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => EntryFormScreen(initialAccountId: account.id),
            ),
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
    final color = dimmed ? scheme.onSurfaceVariant : null;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: (bold ? textTheme.titleMedium : textTheme.bodyLarge)
                      ?.copyWith(color: color),
                ),
              ),
              const SizedBox(width: 12),
              // The amount keeps its size as long as it fits in 65% of the
              // row. Only an extreme amount at the largest text size shrinks,
              // so a number never overflows or pushes the name out.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth * 0.65,
                ),
                child: FittedBox(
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
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.controller,
    required this.onEnterKey,
    required this.onAddresses,
  });

  final ConnectionController controller;
  final VoidCallback onEnterKey;
  final VoidCallback onAddresses;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    IconData icon = Icons.sync;
    Color? color;
    String title = l10n.homeChecking;
    final lines = <String>[];
    Widget? action;

    switch (controller.phase) {
      case ConnectionPhase.connected:
        icon = Icons.check_circle_outline;
        color = scheme.primary;
        title = l10n.homeConnected;
        final name = controller.familyName;
        if (name != null && name.isNotEmpty) lines.add(l10n.homeFamily(name));
        final active = controller.activeAddress;
        if (active != null) {
          lines.add(l10n.homeVia(addressKindVia(l10n, active.address.kind)));
        }
      case ConnectionPhase.offline:
        icon = Icons.cloud_off;
        title = l10n.homeOffline;
        lines.add(l10n.homeOfflineBody);
        final name = controller.familyName;
        if (name != null && name.isNotEmpty) lines.add(l10n.homeFamily(name));
      case ConnectionPhase.keyRejected:
        icon = Icons.key_off;
        color = scheme.error;
        title = l10n.homeKeyRejected;
        lines.add(l10n.homeKeyRejectedBody);
        action = FilledButton(
          onPressed: onEnterKey,
          child: Text(l10n.homeKeyEnterNew),
        );
      case ConnectionPhase.forbidden:
        icon = Icons.block;
        color = scheme.error;
        title = l10n.homeForbidden;
        lines.add(l10n.homeForbiddenBody);
        action = FilledButton(
          onPressed: onEnterKey,
          child: Text(l10n.homeKeyEnterNew),
        );
      case ConnectionPhase.rateLimited:
        icon = Icons.hourglass_bottom;
        color = scheme.error;
        title = l10n.homeRateLimited;
        lines.add(l10n.homeRateLimitedBody);
      case ConnectionPhase.wrongFamily:
        icon = Icons.warning_amber;
        color = scheme.error;
        title = l10n.homeWrongFamily;
        lines.add(l10n.homeWrongFamilyBody);
        action = FilledButton(
          onPressed: onAddresses,
          child: Text(l10n.homeServerAddresses),
        );
      case ConnectionPhase.serverProblem:
        icon = Icons.error_outline;
        color = scheme.error;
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

    final last = controller.lastCheckedAt;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (controller.isChecking)
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(icon, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    controller.isChecking &&
                            controller.phase == ConnectionPhase.unchecked
                        ? l10n.homeChecking
                        : title,
                    style: textTheme.titleMedium?.copyWith(color: color),
                  ),
                ),
              ],
            ),
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(line, style: textTheme.bodyMedium),
              ),
            if (last != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.homeLastChecked(formatWhen(context, last)),
                  style: textTheme.bodySmall,
                ),
              ),
            if (action != null)
              Padding(padding: const EdgeInsets.only(top: 12), child: action),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: controller.isChecking
                    ? null
                    : () => context.read<SyncController>().refresh(),
                child: Text(l10n.homeCheckAgain),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
