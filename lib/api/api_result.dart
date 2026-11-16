/// Result type for calls to the Sure server: a value or a failure, never an
/// exception that could carry data in its message.
library;

enum ApiFailureKind {
  /// No connection, DNS failure, refused connection.
  network,
  timeout,

  /// HTTP 401: the key is revoked or wrong.
  unauthorized,

  /// HTTP 403: the key may not do this (for example a read-only key).
  forbidden,

  /// HTTP 429 (hosted Sure only).
  rateLimited,

  /// HTTP 422: Sure refused the data (see [ApiFailure.errorCode]).
  rejected,

  /// HTTP 404: the thing is not there (for example a transaction that was
  /// deleted in the web app).
  notFound,

  /// HTTP 5xx.
  serverError,

  /// HTTP 3xx. Redirects are never followed, so the key cannot be sent on to
  /// another host.
  redirected,

  /// The server answered, but not with what Sure v0.7.6 sends.
  unexpected,
}

class ApiFailure {
  const ApiFailure(
    this.kind, {
    this.statusCode,
    this.retryAfter,
    this.errorCode,
    this.mfaRequired = false,
  });

  final ApiFailureKind kind;
  final int? statusCode;

  /// Sure's short error code from the answer body, for example
  /// `validation_failed` or `insufficient_scope`. Only lower-case letters and
  /// underscores are kept, so free text from the server never gets in here.
  final String? errorCode;

  /// From the `Retry-After` header (HTTP 429).
  final Duration? retryAfter;

  /// HTTP 401 from the login with `mfa_required: true`: the password was right
  /// and the account also needs a code from the authenticator app.
  final bool mfaRequired;
}

sealed class ApiResult<T> {
  const ApiResult();
}

class ApiOk<T> extends ApiResult<T> {
  const ApiOk(this.value);
  final T value;
}

class ApiErr<T> extends ApiResult<T> {
  const ApiErr(this.failure);
  final ApiFailure failure;
}
