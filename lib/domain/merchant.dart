/// A merchant as the screens see it. Built by `LookupsRepository`.
class EntryMerchant {
  const EntryMerchant({
    required this.id,
    required this.name,
    this.type,
    this.goneOnServerAt,
  });

  final String id;

  /// For display only. Never logged.
  final String name;
  final String? type;

  /// Set when the server stopped listing the merchant.
  final DateTime? goneOnServerAt;

  bool get isGone => goneOnServerAt != null;
}

/// A merchant name as typed, made fit for the server: whitespace collapsed to
/// single spaces and at most 100 characters. Null if nothing is left.
String? cleanMerchantName(String typed) {
  final text = typed.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (text.isEmpty) return null;
  return text.length > 100 ? text.substring(0, 100).trim() : text;
}

/// The merchant whose name equals [typed] (ignoring case and surrounding
/// spaces), so a typed name that already exists is never made a second time.
EntryMerchant? merchantNamed(Iterable<EntryMerchant> merchants, String typed) {
  final wanted = typed.trim().toLowerCase();
  if (wanted.isEmpty) return null;
  for (final m in merchants) {
    if (!m.isGone && m.name.trim().toLowerCase() == wanted) return m;
  }
  return null;
}
