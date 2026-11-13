/// Tags and merchants as Sure v0.7.6 sends them: `GET /api/v1/tags` and
/// `GET /api/v1/merchants` each answer with a plain JSON array (no wrapper, no
/// paging), and `POST /api/v1/merchants` answers with the merchants it made.
library;

class ApiTag {
  const ApiTag({required this.id, required this.name, this.color});

  final String id;

  /// Shown on screen only. Never logged.
  final String name;

  /// Hex such as `#3b82f6`.
  final String? color;

  /// Null if [json] is not a tag the way Sure v0.7.6 sends it.
  static ApiTag? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final id = json['id'];
    final name = json['name'];
    if (id is! String || id.isEmpty || name is! String) return null;
    final color = json['color'];
    return ApiTag(id: id, name: name, color: color is String ? color : null);
  }

  /// The whole list or null: one tag that is not understood makes the list
  /// unusable, because a half-read list would make the other tags look deleted.
  static List<ApiTag>? listFromJson(Object? json) {
    if (json is! List) return null;
    final tags = <ApiTag>[];
    for (final item in json) {
      final tag = ApiTag.fromJson(item);
      if (tag == null) return null;
      tags.add(tag);
    }
    return tags;
  }
}

class ApiMerchant {
  const ApiMerchant({required this.id, required this.name, this.type});

  final String id;

  /// Shown on screen only. Never logged.
  final String name;

  /// `FamilyMerchant` or `ProviderMerchant`.
  final String? type;

  static ApiMerchant? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final id = json['id'];
    final name = json['name'];
    if (id is! String || id.isEmpty || name is! String) return null;
    final type = json['type'];
    return ApiMerchant(id: id, name: name, type: type is String ? type : null);
  }

  /// The whole list or null, like [ApiTag.listFromJson].
  static List<ApiMerchant>? listFromJson(Object? json) {
    if (json is! List) return null;
    final merchants = <ApiMerchant>[];
    for (final item in json) {
      final merchant = ApiMerchant.fromJson(item);
      if (merchant == null) return null;
      merchants.add(merchant);
    }
    return merchants;
  }
}

/// The answer to `POST /api/v1/merchants` (the CSV upload): how many merchants
/// were made, and which. A name the family already had is skipped, so
/// [merchants] can be empty although nothing went wrong.
class MerchantCreateAnswer {
  const MerchantCreateAnswer(this.merchants);

  final List<ApiMerchant> merchants;

  static MerchantCreateAnswer? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final list = ApiMerchant.listFromJson(json['merchants']);
    return list == null ? null : MerchantCreateAnswer(list);
  }
}
