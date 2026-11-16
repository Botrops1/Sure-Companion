// Written for this app. Not copied from Sure's mobile/ folder.
//
// `POST /api/v1/auth/login` and `POST /api/v1/auth/refresh` (Sure v0.7.6,
// `Api::V1::AuthController`). Only the fields the app uses. The `user` object
// of the answer (it holds the email) is deliberately ignored.
library;

/// The two tokens a login or a refresh returns.
class LoginTokens {
  const LoginTokens({required this.accessToken, this.refreshToken});

  /// Valid for 30 days. Sent as `Authorization: Bearer`.
  final String accessToken;

  /// Exchanged for a new pair when the access token stops working. A refresh
  /// revokes the old pair, so the new one must be stored before it is used.
  final String? refreshToken;

  /// Returns null if [json] does not look like a login answer.
  static LoginTokens? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final access = json['access_token'];
    if (access is! String || access.isEmpty) return null;
    final refresh = json['refresh_token'];
    return LoginTokens(
      accessToken: access,
      refreshToken: refresh is String && refresh.isNotEmpty ? refresh : null,
    );
  }
}

/// The `device` object Sure wants with a login. Sure keeps one login per
/// device id: logging in again on the same device ends its earlier tokens.
class DeviceInfo {
  const DeviceInfo({required this.deviceId, required this.appVersion});

  /// A random id made once per installation. Not the phone's own id.
  final String deviceId;
  final String appVersion;

  Map<String, String> toJson() => {
    'device_id': deviceId,
    'device_name': 'Sure Companion',
    'device_type': 'android',
    'os_version': 'Android',
    'app_version': appVersion,
  };
}
