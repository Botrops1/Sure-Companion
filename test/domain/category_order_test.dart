// M6: subcategories under their parents, "most used" and "by name" order.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/category.dart';
import 'package:sure_companion/domain/category_order.dart';

EntryCategory cat(
  String id,
  String name, {
  String? parent,
  String? parentName,
}) =>
    EntryCategory(id: id, name: name, parentId: parent, parentName: parentName);

List<String> names(List<CategoryGroup> groups) => [
  for (final g in groups) ...[
    g.category.name,
    for (final c in g.children) '  ${c.name}',
  ],
];

void main() {
  final all = [
    cat('food', 'Food'),
    cat('bread', 'Bread', parent: 'food', parentName: 'Food'),
    cat('groceries', 'Groceries', parent: 'food', parentName: 'Food'),
    cat('fun', 'Fun'),
    cat('pay', 'Salary'),
  ];

  test('by name: groups and children alphabetical, children under parents', () {
    expect(names(groupCategories(all, CategorySort.name, {'pay': 99})), [
      'Food',
      '  Bread',
      '  Groceries',
      'Fun',
      'Salary',
    ]);
  });

  test('most used: after several Groceries entries, Groceries moves to the '
      'top (M6 step 2)', () {
    final usage = {'groceries': 5, 'bread': 1, 'fun': 3};
    expect(names(groupCategories(all, CategorySort.use, usage)), [
      'Food', // 5 + 1 = 6 beats Fun's 3
      '  Groceries',
      '  Bread',
      'Fun',
      'Salary',
    ]);
  });

  test('most used: equal use falls back to the name', () {
    expect(names(groupCategories(all, CategorySort.use, const {})), [
      'Food',
      '  Bread',
      '  Groceries',
      'Fun',
      'Salary',
    ]);
  });

  test('a parent that is used by itself counts too', () {
    final usage = {'fun': 2, 'food': 3};
    expect(names(groupCategories(all, CategorySort.use, usage)).first, 'Food');
  });

  test('a subcategory whose parent is not in the list is a group of its own, '
      'never lost', () {
    final orphan = [cat('bread', 'Bread', parent: 'gone', parentName: 'Old')];
    expect(names(groupCategories(orphan, CategorySort.name, const {})), [
      'Bread',
    ]);
  });

  test('the setting is stored as text; anything unknown means most used', () {
    expect(CategorySort.fromDb('name'), CategorySort.name);
    expect(CategorySort.fromDb('use'), CategorySort.use);
    expect(CategorySort.fromDb(null), CategorySort.use);
    expect(CategorySort.fromDb('nonsense'), CategorySort.use);
    expect(CategorySort.name.dbName, 'name');
  });
}
