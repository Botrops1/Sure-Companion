// Written for this app. Not copied from Sure's mobile/ folder.

/// How the app proves who it is to Sure.
///
/// Everywhere in the app "the key" is one string. For an **API key** (the
/// recommended way, plan 1 question 4 and decision Q2) that string is the key.
/// For an **email and password login** (issue #15) it is the access token the
/// server returned, marked with a prefix. The prefix is the only thing that
/// tells the two apart, so nothing else in the app needs to know. The API
/// client (`SureApiClient`, the only code that builds requests) turns the
/// string into the right header (the API-key header for a key,
/// `Authorization: Bearer` for a login token).
///
/// The prefix contains characters an API key (64 hex characters) never has,
/// and a key typed by the user is refused if it starts with it, so only the
/// login code can make such a string.
abstract final class ApiCredential {
  static const String _loginPrefix = 'login-token:';

  /// The string kept and passed around for a login's access token.
  static String forLoginToken(String accessToken) =>
      '$_loginPrefix$accessToken';

  /// Is [credential] an access token from an email and password login?
  static bool isLoginToken(String credential) =>
      credential.startsWith(_loginPrefix);

  /// The access token inside a login credential ([isLoginToken] must be true).
  static String loginTokenOf(String credential) =>
      credential.substring(_loginPrefix.length);
}
