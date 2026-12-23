import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../app/theme.dart';
import '../domain/widget_config.dart';
import '../l10n/app_localizations.dart';
import '../security/widget_settings_host.dart';
import 'widgets/bottom_actions.dart';
import 'widgets/leave_guard.dart';
import 'widgets/section_heading.dart';

/// The settings of one home-screen widget as an app of its own (decision Q40):
/// Android opens it from the home screen, without the rest of Sure Companion.
class WidgetSettingsApp extends StatelessWidget {
  const WidgetSettingsApp({super.key, required this.host});

  final WidgetSettingsHost host;

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle: (context) => AppLocalizations.of(context).appName,
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: WidgetSettingsScreen(host: host),
  );
}

/// Choose what a widget shows and in which order, with a picture of the result.
class WidgetSettingsScreen extends StatefulWidget {
  const WidgetSettingsScreen({super.key, required this.host});

  final WidgetSettingsHost host;

  @override
  State<WidgetSettingsScreen> createState() => _WidgetSettingsScreenState();
}

class _WidgetSettingsScreenState extends State<WidgetSettingsScreen> {
  WidgetSettingsData? _data;
  WidgetConfig _config = const WidgetConfig();
  WidgetPreview? _preview;
  Brightness? _brightness;
  bool _saving = false;
  bool _failed = false;

  /// Only the answer to the newest request for a picture counts.
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The picture follows the phone's light or dark mode, like the widget.
    final brightness = MediaQuery.platformBrightnessOf(context);
    if (_brightness != null && _brightness != brightness) {
      unawaited(_draw());
    }
    _brightness = brightness;
  }

  Future<void> _load() async {
    final data = await widget.host.load();
    if (!mounted) return;
    setState(() {
      _data = data;
      _config = data.choices.clean(data.config);
    });
    await _draw();
  }

  /// What is stored: a total only where there is something to add up.
  WidgetConfig get _result => _config.copyWith(
    total: _config.total && _data!.choices.canTotal(_config.accounts),
  );

  Future<void> _draw() async {
    if (_data == null) return;
    final request = ++_request;
    final preview = _config.isEmpty ? null : await widget.host.preview(_result);
    if (mounted && request == _request) setState(() => _preview = preview);
  }

  void _change(WidgetConfig config) {
    setState(() => _config = config);
    unawaited(_draw());
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _failed = false;
    });
    try {
      await widget.host.save(_result);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _failed = true;
        });
      }
    }
  }

  Future<void> _close() async {
    // With unsaved changes the guard answers this and asks first.
    if (await Navigator.of(context).maybePop()) return;
    await widget.host.close();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final data = _data;
    final appBar = AppBar(
      leading: IconButton(
        icon: const Icon(Icons.close),
        tooltip: l10n.commonClose,
        onPressed: _close,
      ),
      title: Text(l10n.widgetSettingsTitle),
    );
    if (data == null) {
      return Scaffold(
        appBar: appBar,
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final textTheme = Theme.of(context).textTheme;
    final choices = data.choices;
    final accounts = {for (final a in choices.accounts) a.id: a};
    final shortcuts = {for (final s in choices.shortcuts) s.id: s};
    final canTotal = choices.canTotal(_config.accounts);

    Widget note(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: textTheme.bodySmall),
    );

    // The picture stays in view while the user ticks, where there is room.
    final screen = MediaQuery.sizeOf(context);
    final pinned =
        screen.height >= 600 && MediaQuery.textScalerOf(context).scale(1) < 1.3;
    final preview = _PreviewCard(
      preview: _preview,
      empty: _config.isEmpty,
      maxHeight: (screen.height * 0.28).clamp(90, 240),
    );

    return LeaveGuard(
      current: () => _config.toJson(),
      fields: const [],
      saving: _saving,
      onLeave: widget.host.close,
      child: Scaffold(
        appBar: appBar,
        body: WithBottomActions(
          content: Column(
            children: [
              if (pinned)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: preview,
                ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (!pinned) ...[preview, const SizedBox(height: 24)],
                    if (!choices.known) note(l10n.widgetSettingsNoData),
                    SectionHeading(l10n.widgetSettingsBalances),
                    const SizedBox(height: 4),
                    if (choices.locked) note(l10n.widgetSettingsLocked),
                    if (choices.known && accounts.isEmpty)
                      note(l10n.widgetSettingsNoAccounts),
                    _ChoiceList(
                      all: [...accounts.keys],
                      chosen: _config.accounts,
                      onChanged: (ids) =>
                          _change(_config.copyWith(accounts: ids)),
                      title: (id) => accounts[id]?.name ?? '',
                      subtitle: (id) => accounts[id]?.currency,
                    ),
                    if (_config.accounts.length > 1)
                      SwitchListTile(
                        key: const ValueKey('widget-total'),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                        ),
                        title: Text(l10n.widgetSettingsTotal),
                        subtitle: canTotal
                            ? null
                            : Text(l10n.widgetSettingsTotalCurrencies),
                        value: _config.total && canTotal,
                        onChanged: canTotal
                            ? (on) => _change(_config.copyWith(total: on))
                            : null,
                      ),
                    const SizedBox(height: 24),
                    SectionHeading(l10n.widgetSettingsButtons),
                    const SizedBox(height: 4),
                    _ChoiceList(
                      all: [
                        WidgetConfig.add,
                        WidgetConfig.drafts,
                        ...shortcuts.keys,
                      ],
                      chosen: _config.buttons,
                      onChanged: (ids) =>
                          _change(_config.copyWith(buttons: ids)),
                      title: (id) => switch (id) {
                        WidgetConfig.add => l10n.widgetSettingsNew,
                        WidgetConfig.drafts => l10n.widgetSettingsDrafts,
                        _ => shortcuts[id]?.label ?? '',
                      },
                      subtitle: (id) => shortcuts.containsKey(id)
                          ? l10n.widgetSettingsShortcut
                          : null,
                      picture: (id) => _ButtonPicture(id, data.tiles[id]),
                    ),
                    if (choices.known && shortcuts.isEmpty)
                      note(l10n.widgetSettingsNoShortcuts),
                    if (_config.buttons.isNotEmpty)
                      SwitchListTile(
                        key: const ValueKey('widget-names'),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                        ),
                        title: Text(l10n.widgetSettingsNames),
                        value: _config.names,
                        onChanged: (on) => _change(_config.copyWith(names: on)),
                      ),
                  ],
                ),
              ),
            ],
          ),
          actions: BottomActions(
            message: _failed
                ? Text(
                    l10n.widgetSettingsFailed,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  )
                : _config.isEmpty
                ? Text(l10n.widgetSettingsEmpty)
                : null,
            primary: FilledButton(
              onPressed: _config.isEmpty || _saving ? null : _save,
              child: Text(l10n.entrySave),
            ),
          ),
        ),
      ),
    );
  }
}

/// The widget as the home screen will show it, and what does not fit.
class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.preview,
    required this.empty,
    required this.maxHeight,
  });

  final WidgetPreview? preview;
  final bool empty;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final preview = this.preview;
    final picture = preview?.picture;
    if (preview == null || picture == null) {
      return SizedBox(height: empty ? 0 : 104);
    }
    final hidden = preview.hiddenBalances + preview.hiddenButtons;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            // Darker than the page: it stands for the home screen behind.
            color: theme.colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Image.memory(
                picture,
                width: preview.width.toDouble(),
                height: preview.height.toDouble(),
                gaplessPlayback: true,
                semanticLabel: l10n.widgetSettingsPreview,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          hidden == 0
              ? l10n.widgetSettingsFits
              : l10n.widgetSettingsHidden(hidden),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: hidden == 0 ? null : theme.colorScheme.error,
          ),
        ),
      ],
    );
  }
}

/// Things to tick: the chosen ones first, in the widget's order, which the
/// handle changes; the others under them.
class _ChoiceList extends StatelessWidget {
  const _ChoiceList({
    required this.all,
    required this.chosen,
    required this.onChanged,
    required this.title,
    required this.subtitle,
    this.picture,
  });

  final List<String> all;
  final List<String> chosen;
  final ValueChanged<List<String>> onChanged;
  final String Function(String id) title;
  final String? Function(String id) subtitle;
  final Widget Function(String id)? picture;

  Widget _row(BuildContext context, String id, {int? index}) {
    final subtitle = this.subtitle(id);
    final picture = this.picture?.call(id);
    return Row(
      key: ValueKey('choice-$id'),
      children: [
        Expanded(
          child: CheckboxListTile(
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            value: index != null,
            onChanged: (on) => onChanged(
              on == true
                  ? [...chosen, id]
                  : [
                      for (final c in chosen)
                        if (c != id) c,
                    ],
            ),
            secondary: picture,
            title: Text(title(id)),
            subtitle: subtitle == null ? null : Text(subtitle),
          ),
        ),
        SizedBox(
          width: 48,
          height: 48,
          child: index == null || chosen.length < 2
              ? null
              : ReorderableDragStartListener(
                  index: index,
                  child: Tooltip(
                    message: AppLocalizations.of(context).commonDragHandle,
                    child: const Icon(Icons.drag_handle),
                  ),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ReorderableListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        itemCount: chosen.length,
        onReorderItem: (from, to) {
          final ids = [...chosen];
          ids.insert(to, ids.removeAt(from));
          onChanged(ids);
        },
        itemBuilder: (context, index) =>
            _row(context, chosen[index], index: index),
      ),
      for (final id in all)
        if (!chosen.contains(id)) _row(context, id),
    ],
  );
}

/// The round picture a button has on the widget, small.
class _ButtonPicture extends StatelessWidget {
  const _ButtonPicture(this.id, this.tile);

  final String id;
  final Uint8List? tile;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const size = 32.0;
    final tile = this.tile;
    if (tile != null) {
      return Image.memory(
        tile,
        width: size,
        height: size,
        excludeFromSemantics: true,
      );
    }
    final (icon, background, foreground) = switch (id) {
      WidgetConfig.add => (Icons.add, scheme.primary, scheme.onPrimary),
      WidgetConfig.drafts => (
        Icons.notes,
        scheme.secondaryContainer,
        scheme.onSurface,
      ),
      _ => (Icons.bolt, scheme.secondaryContainer, scheme.onSurfaceVariant),
    };
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: background,
      foregroundColor: foreground,
      child: Icon(icon, size: 18),
    );
  }
}
