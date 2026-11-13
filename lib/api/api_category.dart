/// One category from `GET /api/v1/categories` (Sure v0.7.6 view
/// `categories/_category.json.jbuilder`). Only the fields the app uses.
library;

class ApiCategory {
  const ApiCategory({
    required this.id,
    required this.name,
    this.color,
    this.icon,
    this.parentId,
    this.parentName,
  });

  final String id;

  /// Shown on screen only. Never logged.
  final String name;

  /// Hex such as `#e99537`.
  final String? color;

  /// A Lucide icon name such as `shopping-cart`.
  final String? icon;
  final String? parentId;
  final String? parentName;

  /// Returns null if [json] is not a category the way Sure v0.7.6 sends it.
  static ApiCategory? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final id = json['id'];
    final name = json['name'];
    if (id is! String || id.isEmpty) return null;
    if (name is! String) return null;
    final color = json['color'];
    final icon = json['icon'];
    final parent = json['parent'];
    String? parentId;
    String? parentName;
    if (parent is Map<String, dynamic>) {
      final pid = parent['id'];
      final pname = parent['name'];
      if (pid is String && pid.isNotEmpty) parentId = pid;
      if (pname is String) parentName = pname;
    }
    return ApiCategory(
      id: id,
      name: name,
      color: color is String ? color : null,
      icon: icon is String ? icon : null,
      parentId: parentId,
      parentName: parentId == null ? null : parentName,
    );
  }
}

/// One page of `GET /api/v1/categories`.
class CategoriesPage {
  const CategoriesPage({required this.categories, required this.totalPages});

  final List<ApiCategory> categories;
  final int totalPages;

  /// Returns null if [json] does not look like a categories answer, or if one
  /// category in it is malformed. Never a partial list (a half-read list would
  /// make the other categories look deleted).
  static CategoriesPage? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final list = json['categories'];
    if (list is! List) return null;
    final categories = <ApiCategory>[];
    for (final item in list) {
      final category = ApiCategory.fromJson(item);
      if (category == null) return null;
      categories.add(category);
    }
    final pagination = json['pagination'];
    final pages = pagination is Map<String, dynamic>
        ? pagination['total_pages']
        : null;
    return CategoriesPage(
      categories: categories,
      totalPages: pages is int && pages >= 1 ? pages : 1,
    );
  }
}
