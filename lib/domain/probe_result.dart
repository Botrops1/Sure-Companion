/// The result of a server health check (`GET /up`), as screens see it.
library;

/// What the health check found at an address.
enum ProbeOutcome {
  reachable,

  /// No answer, or not a 2xx answer.
  unreachable,

  /// The server showed a certificate the app does not trust: a new one (no
  /// pin yet) or one that differs from the pin. Nothing was sent.
  untrustedCertificate,
}

class ProbeResult {
  const ProbeResult._(this.outcome, [this.fingerprint]);

  static const reachable = ProbeResult._(ProbeOutcome.reachable);
  static const unreachable = ProbeResult._(ProbeOutcome.unreachable);
  const ProbeResult.untrusted(String fingerprint)
    : this._(ProbeOutcome.untrustedCertificate, fingerprint);

  final ProbeOutcome outcome;

  /// The refused certificate's SHA-256 fingerprint, for
  /// [ProbeOutcome.untrustedCertificate] only. Shown to the user to compare;
  /// never logged.
  final String? fingerprint;

  bool get isReachable => outcome == ProbeOutcome.reachable;
}
