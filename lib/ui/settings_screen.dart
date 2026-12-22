import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app/app_info.dart';
import '../domain/category_order.dart';
import '../domain/lock_grace.dart';
import '../domain/number_format_choice.dart';
import '../l10n/app_localizations.dart';
import '../security/safe_logger.dart';
import '../state/accounts_controller.dart';
import '../state/background_controller.dart';
import '../state/connection_controller.dart';
import '../state/diagnostics_builder.dart';
import '../state/diagnostics_persister.dart';
import '../state/entries_controller.dart';
import '../state/lock_controller.dart';
import '../state/lookups_controller.dart';
import '../state/notification_reader_controller.dart';
import 'about_screen.dart';
import 'connection_settings_screen.dart';
import 'notification_settings_screen.dart';
import 'panes.dart';
import 'widgets/info_button.dart';
import 'widgets/page_padding.dart';
import 'widgets/section_heading.dart';

/// Plan 13, screen 12: everything the user can set, in one list. The server
/// addresses and the key have their own screen (it came with M1); the rest is
/// here: app lock, category order, number format, diagnostics and About.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.appInfo});

  final Future<AppInfo> appInfo;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  void _open(Widget screen) => openPane<void>(context, screen);

  Future<void> _toggleLock(bool wanted) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final lock = context.read<LockController>();
    if (!wanted) {
      await lock.disable();
      return;
    }
    final result = await lock.enable();
    if (!mounted) return;
    switch (result) {
      case LockEnableResult.enabled:
        break;
      case LockEnableResult.unsupported:
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.settingsLockNoScreenLock)),
        );
      case LockEnableResult.failed:
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.settingsLockEnableFailed)),
        );
    }
  }

  String _graceName(AppLocalizations l10n, LockGrace grace) => switch (grace) {
    LockGrace.everyOpen => l10n.settingsLockGraceEveryOpen,
    LockGrace.oneMinute => l10n.settingsLockGraceOneMinute,
    LockGrace.fiveMinutes => l10n.settingsLockGraceFiveMinutes,
  };

  Future<void> _chooseLockGrace() async {
    final l10n = AppLocalizations.of(context);
    final lock = context.read<LockController>();
    final chosen = await showDialog<LockGrace>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.settingsLockGraceTitle),
        children: [
          for (final grace in LockGrace.values)
            _ChoiceTile(
              title: _graceName(l10n, grace),
              selected: lock.grace == grace,
              onTap: () => Navigator.pop(context, grace),
            ),
        ],
      ),
    );
    if (chosen != null) await lock.setGrace(chosen);
  }

  Future<void> _toggleBackground(bool wanted) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final background = context.read<BackgroundController>();
    if (!wanted) {
      if (!await background.disable() && mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.settingsBackgroundFailed)),
        );
      }
      return;
    }
    final result = await background.enable();
    if (!mounted) return;
    switch (result) {
      case BackgroundEnableResult.enabled:
        break;
      case BackgroundEnableResult.permissionDenied:
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.settingsBackgroundNeedsPermission)),
        );
      case BackgroundEnableResult.failed:
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.settingsBackgroundFailed)),
        );
    }
  }

  Future<void> _chooseCategoryOrder() async {
    final l10n = AppLocalizations.of(context);
    final lookups = context.read<LookupsController>();
    final chosen = await showDialog<CategorySort>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.settingsCategoryOrder),
        children: [
          for (final sort in CategorySort.values)
            _ChoiceTile(
              title: sort == CategorySort.use
                  ? l10n.categorySortUse
                  : l10n.categorySortName,
              selected: lookups.categorySort == sort,
              onTap: () => Navigator.pop(context, sort),
            ),
        ],
      ),
    );
    if (chosen != null) await lookups.setCategorySort(chosen);
  }

  Future<void> _chooseNumberFormat() async {
    final l10n = AppLocalizations.of(context);
    final accounts = context.read<AccountsController>();
    final current = accounts.numberFormatOverride;
    final currency = accounts.familyCurrency;
    // `''` is "same as Sure" (a dialog result cannot be null and also mean
    // "closed without choosing").
    final chosen = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.settingsNumberFormat),
        children: [
          _ChoiceTile(
            title: l10n.settingsNumberFormatExample(
              l10n.settingsNumberFormatSame,
              numberFormatExample(accounts.familyLocale, currency),
            ),
            selected: current == null,
            onTap: () => Navigator.pop(context, ''),
          ),
          for (final choice in numberFormatChoices)
            _ChoiceTile(
              title: l10n.settingsNumberFormatExample(
                choice.name,
                numberFormatExample(choice.locale, currency),
              ),
              selected: current == choice.locale,
              onTap: () => Navigator.pop(context, choice.locale),
            ),
        ],
      ),
    );
    if (chosen == null) return;
    final locale = chosen.isEmpty ? null : chosen;
    await accounts.setNumberFormat(locale);
  }

  Future<void> _showDiagnostics() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final logger = context.read<SafeLogger>();
    final persister = context.read<DiagnosticsPersister?>();
    final info = await widget.appInfo;
    // The background check saves its events from another process (issue #96):
    // read them back before the text is made.
    await persister?.refresh();
    if (!mounted) return;
    final report = buildDiagnostics(
      info: info,
      connection: context.read<ConnectionController>(),
      accounts: context.read<AccountsController>(),
      entries: context.read<EntriesController>(),
      lock: context.read<LockController>(),
      logger: logger,
      numberFormatOverride: context
          .read<AccountsController>()
          .numberFormatOverride,
    ).format();
    final copy = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.diagnosticsDialogTitle),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.diagnosticsDialogBody),
              const SizedBox(height: 12),
              SelectableText(
                report,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(fontFamily: 'monospace'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonClose),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.diagnosticsCopy),
          ),
        ],
      ),
    );
    if (copy != true) return;
    await Clipboard.setData(ClipboardData(text: report));
    logger.log(LogEvent.diagnosticsCopied);
    messenger.showSnackBar(SnackBar(content: Text(l10n.diagnosticsCopied)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lock = context.watch<LockController>();
    final background = context.watch<BackgroundController>();
    final lookups = context.watch<LookupsController>();
    final accounts = context.watch<AccountsController>();
    // Signed in with email and password instead of an API key.
    final login = context.watch<ConnectionController>().usesLogin;
    // A stored value that is not on the list counts as "same as Sure".
    final numberFormatValue =
        numberFormatChoiceFor(accounts.numberFormatOverride)?.name ??
        l10n.settingsNumberFormatSame;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: pagePadding(context, const EdgeInsets.symmetric(vertical: 8)),
        children: [
          _SectionHeader(l10n.settingsSectionConnection),
          ListTile(
            leading: const Icon(Icons.dns_outlined),
            title: Text(
              login ? l10n.settingsServerTitleLogin : l10n.settingsServerTitle,
            ),
            subtitle: Text(
              login
                  ? l10n.settingsServerSubtitleLogin
                  : l10n.settingsServerSubtitle,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(const ConnectionSettingsScreen()),
          ),
          _SectionHeader(l10n.settingsSectionSecurity),
          _SwitchTile(
            icon: Icons.lock_outline,
            title: l10n.settingsLockTitle,
            subtitle: l10n.settingsLockShort,
            info: l10n.settingsLockSubtitle,
            value: lock.enabled,
            // Not while the system prompt is on screen.
            onChanged: lock.busy ? null : _toggleLock,
          ),
          if (lock.enabled)
            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: Text(l10n.settingsLockGraceTitle),
              subtitle: Text(_graceName(l10n, lock.grace)),
              trailing: InfoButton(
                title: l10n.settingsLockGraceTitle,
                text: l10n.settingsLockGraceNote,
              ),
              onTap: lock.busy ? null : _chooseLockGrace,
            ),
          if (lock.enabled && lock.noScreenLock)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                l10n.settingsLockNoScreenLockOpened,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.error),
              ),
            ),
          _SectionHeader(l10n.settingsSectionSync),
          _SwitchTile(
            icon: Icons.notifications_active_outlined,
            title: l10n.settingsBackgroundTitle,
            subtitle: l10n.settingsBackgroundShort,
            info: l10n.settingsBackgroundSubtitle,
            value: background.enabled,
            // Not while the permission dialog is on screen.
            onChanged: background.busy ? null : _toggleBackground,
          ),
          // Decision Q25: payment notifications of chosen apps become drafts.
          ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: Text(l10n.settingsNotificationsTitle),
            subtitle: Text(
              context.watch<NotificationReaderController>().enabled
                  ? l10n.settingsNotificationsSubtitleOn
                  : l10n.settingsNotificationsSubtitleOff,
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () =>
                openPane<void>(context, const NotificationSettingsScreen()),
          ),
          _SectionHeader(l10n.settingsSectionDisplay),
          ListTile(
            leading: const Icon(Icons.swap_vert),
            title: Text(l10n.settingsCategoryOrder),
            subtitle: Text(
              lookups.categorySort == CategorySort.use
                  ? l10n.categorySortUse
                  : l10n.categorySortName,
            ),
            onTap: _chooseCategoryOrder,
          ),
          ListTile(
            leading: const Icon(Icons.numbers),
            title: Text(l10n.settingsNumberFormat),
            subtitle: Text(numberFormatValue),
            trailing: InfoButton(
              title: l10n.settingsNumberFormat,
              text: l10n.settingsNumberFormatNote,
            ),
            enabled: accounts.loaded,
            onTap: _chooseNumberFormat,
          ),
          _SectionHeader(l10n.settingsSectionHelp),
          ListTile(
            leading: const Icon(Icons.copy_all_outlined),
            title: Text(l10n.settingsDiagnosticsTitle),
            subtitle: Text(l10n.settingsDiagnosticsShort),
            trailing: InfoButton(
              title: l10n.settingsDiagnosticsTitle,
              text: l10n.settingsDiagnosticsSubtitle,
            ),
            onTap: _showDiagnostics,
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(l10n.aboutTitle),
            subtitle: Text(l10n.settingsAboutSubtitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(AboutScreen(appInfo: widget.appInfo)),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: SectionHeading(text),
    );
  }
}

/// One line of a choice dialog; a check mark shows the current one.
class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.title,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(title),
      selected: selected,
      trailing: selected ? const Icon(Icons.check) : null,
      onTap: onTap,
    );
  }
}

/// A setting that is switched on or off, with a short line under its title and
/// the full explanation behind an ⓘ (issue #87, U20). A tap anywhere on the row
/// flips the switch.
class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.info,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String info;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    // One element for a screen reader: the title, the line under it and the
    // switch's state, like the SwitchListTile it replaces.
    return MergeSemantics(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        enabled: onChanged != null,
        onTap: onChanged == null ? null : () => onChanged(!value),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InfoButton(title: title, text: info),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}
