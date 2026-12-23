import 'package:sure_companion/domain/widget_config.dart';
import 'package:sure_companion/security/widget_settings_host.dart';

/// Stands in for the Android side of the widget settings.
class FakeWidgetSettingsHost implements WidgetSettingsHost {
  FakeWidgetSettingsHost(this.data);

  final WidgetSettingsData data;

  /// What [preview] answers.
  WidgetPreview? answer;
  bool failSave = false;

  final List<WidgetConfig> previews = [];
  WidgetConfig? saved;
  int closed = 0;

  @override
  Future<WidgetSettingsData> load() async => data;

  @override
  Future<WidgetPreview?> preview(WidgetConfig config) async {
    previews.add(config);
    return answer;
  }

  @override
  Future<void> save(WidgetConfig config) async {
    if (failSave) throw StateError('no');
    saved = config;
  }

  @override
  Future<void> close() async => closed++;
}
