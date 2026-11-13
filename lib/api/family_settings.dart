/// `GET /api/v1/family_settings` (Sure v0.7.6 view
/// `family_settings/show.json.jbuilder`). Only the fields the app uses.
library;

class FamilySettings {
  const FamilySettings({
    required this.id,
    required this.name,
    required this.currency,
    this.locale = '',
    this.dateFormat = '',
    this.timezone = '',
    this.monthStartDay = 1,
  });

  /// Stays the same for a family. Used to notice a wrong server address.
  final String id;

  /// Shown on screen only. Never logged.
  final String name;

  /// The family's main currency, for example `EUR`.
  final String currency;

  /// For example `de`. Decides how amounts are written (plan 1, question 5).
  final String locale;

  /// A strftime pattern such as `%d.%m.%Y`. Kept for later milestones.
  final String dateFormat;
  final String timezone;

  /// 1 to 28. "This month" starts on this day (plan 1, question 5; used from M5).
  final int monthStartDay;

  /// Returns null if [json] does not look like a family-settings answer.
  static FamilySettings? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final id = json['id'];
    if (id is! String || id.isEmpty) return null;
    final currency = json['currency'];
    if (currency is! String || currency.isEmpty) return null;
    final name = json['name'];
    final locale = json['locale'];
    final dateFormat = json['date_format'];
    final timezone = json['timezone'];
    final monthStart = json['month_start_day'];
    return FamilySettings(
      id: id,
      name: name is String ? name : '',
      currency: currency,
      locale: locale is String ? locale : '',
      dateFormat: dateFormat is String ? dateFormat : '',
      timezone: timezone is String ? timezone : '',
      monthStartDay: monthStart is int && monthStart >= 1 && monthStart <= 28
          ? monthStart
          : 1,
    );
  }
}
