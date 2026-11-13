/// A tag as the screens see it. Built by `LookupsRepository`.
class EntryTag {
  const EntryTag({
    required this.id,
    required this.name,
    this.color,
    this.goneOnServerAt,
  });

  final String id;

  /// For display only. Never logged.
  final String name;

  /// Hex such as `#3b82f6`.
  final String? color;

  /// Set when the server stopped listing the tag.
  final DateTime? goneOnServerAt;

  bool get isGone => goneOnServerAt != null;
}
