/// Budgets from `GET /api/v1/budgets` and `GET /api/v1/budgets/:id` (Sure
/// v0.7.6; issue #18). Only the fields the app uses. Read-only: the API has no
/// way to change a budget.
///
/// The list answer leaves out the spent amounts; the single budget includes the
/// budget categories with `available_to_spend_cents` (docs/sure-api-findings.md
/// section 2). The parsers are tolerant: anything they cannot read is left out
/// (a budget line) or makes the whole answer unusable, never a guess.
library;

/// One entry of the budget list.
class ApiBudgetListItem {
  const ApiBudgetListItem({
    required this.id,
    required this.startDate,
    required this.current,
    this.personal = false,
  });

  /// A personal budget of one user (the answer carries an owner). The app uses
  /// the household budget only (decision for issue #18). When the answer says
  /// nothing about an owner, the budget counts as the household one.
  final bool personal;

  final String id;

  /// `yyyy-MM-dd`.
  final String startDate;

  /// Sure's own flag for the budget of the running month.
  final bool current;

  static List<ApiBudgetListItem>? listFromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final list = json['budgets'];
    if (list is! List) return null;
    final items = <ApiBudgetListItem>[];
    for (final item in list) {
      if (item is! Map<String, dynamic>) return null;
      final id = item['id'];
      final start = item['start_date'];
      if (id is! String || id.isEmpty || start is! String) return null;
      items.add(
        ApiBudgetListItem(
          id: id,
          startDate: start,
          current: item['current'] == true,
          personal: item['user_id'] is String,
        ),
      );
    }
    return items;
  }
}

/// What is left of one category's budget.
class ApiBudgetLine {
  const ApiBudgetLine({
    required this.categoryId,
    required this.availableCents,
    this.parentId,
  });

  final String categoryId;

  /// The category's parent, for a subcategory that inherits the parent's line.
  final String? parentId;

  /// Budgeted minus spent, in minor units. Negative when over budget.
  final int availableCents;
}

/// One budget with its lines.
class ApiBudget {
  const ApiBudget({
    required this.id,
    required this.startDate,
    required this.currency,
    required this.lines,
  });

  final String id;
  final String startDate;
  final String currency;
  final List<ApiBudgetLine> lines;

  /// Returns null if [json] is not a budget the way Sure sends it. Accepts the
  /// budget at the top level or under a `budget` key.
  static ApiBudget? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final root = json['budget'] is Map<String, dynamic>
        ? json['budget'] as Map<String, dynamic>
        : json;
    final id = root['id'];
    final start = root['start_date'];
    final currency = root['currency'];
    final lines = root['budget_categories'];
    if (id is! String || id.isEmpty) return null;
    if (start is! String || currency is! String || currency.isEmpty) {
      return null;
    }
    if (lines is! List) return null;
    final parsed = <ApiBudgetLine>[];
    for (final line in lines) {
      final one = _line(line);
      if (one != null) parsed.add(one);
    }
    return ApiBudget(
      id: id,
      startDate: start,
      currency: currency,
      lines: parsed,
    );
  }

  static ApiBudgetLine? _line(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final category = json['category'];
    if (category is! Map<String, dynamic>) return null;
    final id = category['id'];
    if (id is! String || id.isEmpty) return null;
    final available = json['available_to_spend_cents'];
    if (available is! int) return null;
    final parent = category['parent_id'];
    return ApiBudgetLine(
      categoryId: id,
      parentId: parent is String && parent.isNotEmpty ? parent : null,
      availableCents: available,
    );
  }
}
