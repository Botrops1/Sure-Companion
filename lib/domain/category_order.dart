import 'category.dart';

/// How the category list is sorted (plan 14, M6).
enum CategorySort {
  /// The most used first (the last 90 days).
  use('use'),

  /// Alphabetical.
  name('name');

  const CategorySort(this.dbName);

  /// The text stored in the `settings` table.
  final String dbName;

  /// Unknown or missing text means the default: most used first.
  static CategorySort fromDb(String? text) =>
      text == 'name' ? CategorySort.name : CategorySort.use;
}

/// A top-level category with its subcategories, as the picker shows them.
class CategoryGroup {
  const CategoryGroup(this.category, this.children);

  final EntryCategory category;
  final List<EntryCategory> children;

  /// Everything in the group, the parent first.
  Iterable<EntryCategory> get all => [category, ...children];
}

/// Groups [categories] under their parents and sorts them.
///
/// - A subcategory sits under its parent. A subcategory whose parent is not in
///   the list (for example a parent the server dropped) is a group of its own,
///   so it is never lost.
/// - [CategorySort.name]: groups and subcategories alphabetically.
/// - [CategorySort.use]: groups by the use of the parent plus all its children,
///   subcategories by their own use; equal use falls back to the name.
///   [usage] maps a category id to its use count (missing = 0).
List<CategoryGroup> groupCategories(
  Iterable<EntryCategory> categories,
  CategorySort sort,
  Map<String, int> usage,
) {
  final list = categories.toList();
  final ids = {for (final c in list) c.id};
  final children = <String, List<EntryCategory>>{};
  final roots = <EntryCategory>[];
  for (final c in list) {
    final parent = c.parentId;
    if (parent != null && ids.contains(parent)) {
      children.putIfAbsent(parent, () => []).add(c);
    } else {
      roots.add(c);
    }
  }

  int byName(EntryCategory a, EntryCategory b) =>
      a.name.toLowerCase().compareTo(b.name.toLowerCase());
  int uses(EntryCategory c) => usage[c.id] ?? 0;
  int byUse(EntryCategory a, EntryCategory b) {
    final d = uses(b) - uses(a);
    return d != 0 ? d : byName(a, b);
  }

  int groupUse(EntryCategory root) =>
      uses(root) +
      (children[root.id] ?? const []).fold<int>(0, (sum, c) => sum + uses(c));

  final kids = sort == CategorySort.use ? byUse : byName;
  final groups = [
    for (final root in roots)
      CategoryGroup(
        root,
        [...(children[root.id] ?? const <EntryCategory>[])]..sort(kids),
      ),
  ];
  groups.sort((a, b) {
    if (sort == CategorySort.use) {
      final d = groupUse(b.category) - groupUse(a.category);
      if (d != 0) return d;
    }
    return byName(a.category, b.category);
  });
  return groups;
}
