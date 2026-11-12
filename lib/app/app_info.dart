import 'package:package_info_plus/package_info_plus.dart';

/// Set by CI with `--dart-define=BUILD_TIME=...`. Empty for a local build.
const String _buildTimeDefine = String.fromEnvironment('BUILD_TIME');

/// What the About screen shows about this build.
class AppInfo {
  const AppInfo({
    required this.version,
    required this.buildNumber,
    required this.buildTime,
  });

  final String version;
  final String buildNumber;

  /// null when the build time was not provided (local builds).
  final String? buildTime;
}

Future<AppInfo> loadAppInfo() async {
  final info = await PackageInfo.fromPlatform();
  return AppInfo(
    version: info.version,
    buildNumber: info.buildNumber,
    buildTime: _buildTimeDefine.isEmpty ? null : _buildTimeDefine,
  );
}
