import 'package:flutter/services.dart';

import '../domain/widget_config.dart';

/// What the settings of a widget start with.
class WidgetSettingsData {
  const WidgetSettingsData({
    required this.choices,
    required this.config,
    this.tiles = const {},
  });

  final WidgetChoices choices;
  final WidgetConfig config;

  /// The pictures of the shortcut buttons (PNG), by shortcut id.
  final Map<String, Uint8List> tiles;
}

/// How the widget will look, drawn by Android itself.
class WidgetPreview {
  const WidgetPreview({
    required this.width,
    required this.height,
    required this.hiddenBalances,
    required this.hiddenButtons,
    this.picture,
  });

  /// The widget's size on the home screen, in dp.
  final int width;
  final int height;

  /// How much of the choice does not fit at this size.
  final int hiddenBalances;
  final int hiddenButtons;
  final Uint8List? picture;
}

/// The Android side of the widget settings (`WidgetSettingsActivity.kt`,
/// decision Q40).
abstract class WidgetSettingsHost {
  Future<WidgetSettingsData> load();

  /// Null when Android could not draw it.
  Future<WidgetPreview?> preview(WidgetConfig config);

  /// Stores the choice, redraws the widget and closes the settings.
  Future<void> save(WidgetConfig config);

  /// Closes the settings without storing; a new widget is then not added.
  Future<void> close();
}

class PlatformWidgetSettingsHost implements WidgetSettingsHost {
  const PlatformWidgetSettingsHost();

  static const MethodChannel _channel = MethodChannel(
    'io.github.botrops1.surecompanion/widget_settings',
  );

  @override
  Future<WidgetSettingsData> load() async {
    final map = await _channel.invokeMapMethod<String, Object?>('load');
    return WidgetSettingsData(
      choices: WidgetChoices.parse(map?['snapshot'] as String?),
      config: WidgetConfig.parse(map?['config'] as String? ?? ''),
      tiles: (map?['tiles'] as Map? ?? const {}).cast<String, Uint8List>(),
    );
  }

  @override
  Future<WidgetPreview?> preview(WidgetConfig config) async {
    try {
      final map = await _channel.invokeMapMethod<String, Object?>('preview', {
        'config': config.toJson(),
      });
      if (map == null) return null;
      return WidgetPreview(
        width: map['width']! as int,
        height: map['height']! as int,
        hiddenBalances: map['hiddenBalances']! as int,
        hiddenButtons: map['hiddenButtons']! as int,
        picture: map['picture'] as Uint8List?,
      );
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> save(WidgetConfig config) =>
      _channel.invokeMethod<void>('save', {'config': config.toJson()});

  @override
  Future<void> close() => _channel.invokeMethod<void>('close');
}
