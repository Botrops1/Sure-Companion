/// A tag as the screens see it. Built by `LookupsRepository`.
class EntryTag {
  const EntryTag({
    required this.id,
    required this.name,
    this.color,
    this.goneOnServerAt,
    this.isPending = false,
  });

  final String id;

  /// For display only. Never logged.
  final String name;

  /// Hex such as `#3b82f6`.
  final String? color;

  /// Set when the server stopped listing the tag.
  final DateTime? goneOnServerAt;

  bool get isGone => goneOnServerAt != null;

  /// Made on this phone and not yet created on the server (issue #61). The id
  /// is a local one; the sync swaps it for the server's id.
  final bool isPending;
}

/// A tag name as typed, made fit for the server: whitespace collapsed to single
/// spaces and at most 50 characters. Null if nothing is left.
String? cleanTagName(String typed) {
  final text = typed.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (text.isEmpty) return null;
  return text.length > 50 ? text.substring(0, 50).trim() : text;
}

/// The tag whose name equals [typed] (ignoring case and surrounding spaces).
EntryTag? tagNamed(Iterable<EntryTag> tags, String typed) {
  final wanted = typed.trim().toLowerCase();
  if (wanted.isEmpty) return null;
  for (final t in tags) {
    if (!t.isGone && t.name.trim().toLowerCase() == wanted) return t;
  }
  return null;
}

/// The colours Sure itself offers for new tags. A tag made on the phone gets one
/// of them, chosen from its name so the same name always looks the same.
const List<String> tagPalette = [
  '#e99537',
  '#4da568',
  '#6471eb',
  '#db5a54',
  '#df4e92',
  '#c44fe9',
  '#eb5a2a',
  '#61c9ea',
  '#805dee',
  '#6ad28a',
];

String tagColorFor(String name) {
  var sum = 0;
  for (final unit in name.trim().toLowerCase().codeUnits) {
    sum = (sum * 31 + unit) & 0x7fffffff;
  }
  return tagPalette[sum % tagPalette.length];
}
