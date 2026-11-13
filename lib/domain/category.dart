/// A category as the screens see it. Built by `CategoriesRepository`.
class EntryCategory {
  const EntryCategory({
    required this.id,
    required this.name,
    this.color,
    this.icon,
    this.parentId,
    this.parentName,
    this.goneOnServerAt,
  });

  final String id;

  /// For display only. Never logged.
  final String name;
  final String? color;
  final String? icon;
  final String? parentId;
  final String? parentName;

  /// Set when the server stopped listing the category.
  final DateTime? goneOnServerAt;

  bool get isGone => goneOnServerAt != null;

  /// "Parent › Child" for a subcategory, the plain name otherwise. This is
  /// what the plain list of M3 shows and sorts by, so children sit under their
  /// parent.
  String get label {
    final parent = parentName;
    return parent == null || parent.isEmpty ? name : '$parent › $name';
  }
}
