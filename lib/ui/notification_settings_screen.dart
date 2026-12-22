import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../security/notification_reader.dart';
import '../security/safe_logger.dart';
import '../state/notification_reader_controller.dart';
import 'notification_mask_editor_screen.dart';
import 'panes.dart';
import 'widgets/destructive.dart';
import 'widgets/info_button.dart';
import 'widgets/page_padding.dart';
import 'widgets/section_heading.dart';

/// "Payment notifications" (decision Q25): the switch, whether Android allows
/// notification access, and the apps whose messages become drafts.
class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // The user may come back from Android's settings: ask again.
    context.read<NotificationReaderController>().refreshStatus();
  }

  Future<void> _toggle(bool on) async {
    setState(() => _busy = true);
    try {
      await context.read<NotificationReaderController>().setEnabled(on);
    } catch (e, s) {
      SafeLogger.instance.log(LogEvent.uiError, error: e, stack: s);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _addApp() async {
    final controller = context.read<NotificationReaderController>();
    final picked = await Navigator.of(context).push<InstalledApp>(
      MaterialPageRoute(builder: (_) => const _AppPickerScreen()),
    );
    if (picked == null) return;
    await controller.addApp(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final controller = context.watch<NotificationReaderController>();
    final status = controller.status;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notificationsTitle),
        // The full explanation, privacy included, one tap away (issue #87,
        // U20); the screen starts with the switch.
        actions: [
          InfoButton(
            title: l10n.notificationsTitle,
            text: l10n.notificationsIntro,
          ),
        ],
      ),
      body: ListView(
        padding: pagePadding(context, const EdgeInsets.symmetric(vertical: 8)),
        children: [
          SwitchListTile(
            title: Text(l10n.notificationsSwitch),
            subtitle: Text(l10n.notificationsShort),
            value: controller.enabled,
            onChanged: _busy || !controller.loaded ? null : _toggle,
          ),
          if (controller.enabled) ...[
            ListTile(
              leading: Icon(
                status.accessGranted
                    ? Icons.check_circle_outline
                    : Icons.error_outline,
                color: status.accessGranted ? null : scheme.error,
              ),
              title: Text(
                status.accessGranted
                    ? l10n.notificationsAccessGranted
                    : l10n.notificationsAccessMissing,
              ),
              subtitle: status.accessGranted
                  ? null
                  : Text(l10n.notificationsAccessHelp),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: controller.openAccessSettings,
                    child: Text(l10n.notificationsOpenAccess),
                  ),
                  if (!status.accessGranted)
                    TextButton(
                      onPressed: controller.openAppInfo,
                      child: Text(l10n.notificationsOpenAppInfo),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SectionHeading(l10n.notificationsAppsHeading),
            ),
            if (controller.apps.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.notificationsNoApps),
              )
            else
              for (final app in controller.apps)
                ListTile(
                  leading: const Icon(Icons.apps),
                  title: Text(app.label),
                  subtitle: Text(
                    l10n.notificationsAppMasks(
                      controller.masksOf(app.package).length,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openPane<void>(
                    context,
                    _WatchedAppScreen(package: app.package),
                  ),
                ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.tonalIcon(
                  icon: const Icon(Icons.add),
                  label: Text(l10n.notificationsAddApp),
                  onPressed: _addApp,
                ),
              ),
            ),
          ] else
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.notificationsOffHint,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The phone's apps, to pick one to watch. Only launcher apps are listed.
class _AppPickerScreen extends StatefulWidget {
  const _AppPickerScreen();

  @override
  State<_AppPickerScreen> createState() => _AppPickerScreenState();
}

class _AppPickerScreenState extends State<_AppPickerScreen> {
  late final Future<List<InstalledApp>> _apps;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _apps = context.read<NotificationReaderController>().installedApps();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final watched = {
      for (final a in context.watch<NotificationReaderController>().apps)
        a.package,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l10n.notificationsPickAppTitle)),
      body: FutureBuilder<List<InstalledApp>>(
        future: _apps,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            // Before, this kept turning forever.
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.notificationsPickAppError,
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final q = _query.trim().toLowerCase();
          final apps =
              [
                for (final a in snapshot.data!)
                  if (!watched.contains(a.package) &&
                      (q.isEmpty || a.label.toLowerCase().contains(q)))
                    a,
              ]..sort(
                (a, b) =>
                    a.label.toLowerCase().compareTo(b.label.toLowerCase()),
              );
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    labelText: l10n.notificationsPickAppSearch,
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              Expanded(
                child: apps.isEmpty
                    ? Center(child: Text(l10n.notificationsPickAppNone))
                    : ListView(
                        children: [
                          for (final a in apps)
                            ListTile(
                              leading: const Icon(Icons.apps),
                              title: Text(a.label),
                              onTap: () => Navigator.of(context).pop(a),
                            ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// One watched app: the reminder switch, its masks, and "stop reading".
class _WatchedAppScreen extends StatelessWidget {
  const _WatchedAppScreen({required this.package});

  final String package;

  Future<void> _remove(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final controller = context.read<NotificationReaderController>();
    final navigator = Navigator.of(context);
    final ok = await confirmDestructive(
      context,
      title: l10n.notificationsRemoveAppTitle,
      body: l10n.notificationsRemoveAppConfirm,
      action: l10n.notificationsRemove,
    );
    if (!ok) return;
    await controller.removeApp(package);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final controller = context.watch<NotificationReaderController>();
    final app = controller.appByPackage(package);
    if (app == null) {
      return Scaffold(appBar: AppBar());
    }
    final masks = controller.masksOf(package);
    void openMask(String? id) => openPane<void>(
      context,
      NotificationMaskEditorScreen(package: package, maskId: id),
      isEditor: true,
    );
    return Scaffold(
      appBar: AppBar(title: Text(app.label)),
      body: ListView(
        padding: pagePadding(context, const EdgeInsets.symmetric(vertical: 8)),
        children: [
          SwitchListTile(
            title: Text(l10n.notificationsReminderSwitch),
            subtitle: Text(l10n.notificationsReminderSubtitle),
            value: app.reminderDrafts,
            onChanged: (on) => controller.setReminderDrafts(package, on),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SectionHeading(l10n.notificationsMasksHeading),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Text(
              masks.isEmpty
                  ? l10n.notificationsNoMasks
                  : l10n.notificationsMasksHelp,
              style: textTheme.bodySmall,
            ),
          ),
          for (final m in masks)
            ListTile(
              leading: const Icon(Icons.text_snippet_outlined),
              title: Text(
                [?m.titlePattern, ?m.textPattern].join('  ·  '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openMask(m.id),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonalIcon(
                icon: const Icon(Icons.add),
                label: Text(l10n.notificationsAddMask),
                onPressed: () => openMask(null),
              ),
            ),
          ),
          const Divider(),
          ListTile(
            iconColor: scheme.error,
            textColor: scheme.error,
            leading: const Icon(Icons.remove_circle_outline),
            title: Text(l10n.notificationsRemoveApp),
            onTap: () => _remove(context),
          ),
        ],
      ),
    );
  }
}
