/// The part of `GET /api/v1/family_settings` that M1 needs (Sure v0.7.6 view
/// `family_settings/show.json.jbuilder`: `id`, `name`, `currency`, ...).
/// More fields are read in M2.
library;

class FamilySettings {
  const FamilySettings({required this.id, required this.name});

  /// Stays the same for a family. Used to notice a wrong server address.
  final String id;

  /// Shown on screen only. Never logged.
  final String name;

  /// Returns null if [json] does not look like a family-settings answer.
  static FamilySettings? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final id = json['id'];
    if (id is! String || id.isEmpty) return null;
    final name = json['name'];
    return FamilySettings(id: id, name: name is String ? name : '');
  }
}
