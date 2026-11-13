import 'package:drift/drift.dart';

/// Small key/value table for the app's own settings that are not secret
/// (plan 5.4): server addresses, the family this phone is bound to, ...
@DataClassName('SettingRow')
class SettingsTable extends Table {
  @override
  String get tableName => 'settings';

  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// The family's settings as the server last reported them (plan 5.1).
/// One row at most.
@DataClassName('FamilySettingsRow')
class FamilySettingsTable extends Table {
  @override
  String get tableName => 'family_settings';

  TextColumn get familyId => text()();
  TextColumn get name => text()();
  TextColumn get currency => text()();
  TextColumn get locale => text()();
  TextColumn get dateFormat => text()();
  TextColumn get timezone => text()();
  IntColumn get monthStartDay => integer()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {familyId};
}

/// Accounts as the server last reported them, plus this phone's own choices
/// (`selected`, `sortOrder`). Plan 5.1.
@DataClassName('AccountRow')
class AccountsTable extends Table {
  @override
  String get tableName => 'accounts';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get accountType => text()();
  TextColumn get subtype => text().nullable()();
  TextColumn get currency => text()();
  TextColumn get classification => text().nullable()();
  TextColumn get status => text()();

  /// Minor units of [currency] (cents for EUR). Never a double.
  IntColumn get balanceCents => integer()();
  IntColumn get cashBalanceCents => integer().nullable()();
  DateTimeColumn get fetchedAt => dateTime()();

  /// Shown on the home screen. Local to this phone.
  BoolColumn get selected => boolean().withDefault(const Constant(false))();

  /// Position among the selected accounts. Local to this phone.
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  /// Set when the server stopped listing the account (deleted or disabled).
  /// The row stays, so later entries that point at it keep making sense.
  DateTimeColumn get goneOnServerAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
