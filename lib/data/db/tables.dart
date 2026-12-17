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

  /// Added to the app: the entry form, transfers, shortcuts and the history
  /// filter offer it, and its entries are downloaded. Local to this phone.
  BoolColumn get selected => boolean().withDefault(const Constant(false))();

  /// Also listed on the home screen (issue #42). Only meaningful while
  /// [selected] is true. Local to this phone.
  BoolColumn get showOnHome => boolean().withDefault(const Constant(true))();

  /// Position among the selected accounts. Local to this phone.
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  /// Set when the server stopped listing the account (deleted or disabled).
  /// The row stays, so later entries that point at it keep making sense.
  DateTimeColumn get goneOnServerAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Categories as the server last reported them (plan 5.1). A category the
/// server stops listing stays, flagged, because entries may point at it.
@DataClassName('CategoryRow')
class CategoriesTable extends Table {
  @override
  String get tableName => 'categories';

  TextColumn get id => text()();
  TextColumn get name => text()();

  /// Hex such as `#e99537`. Shown from M6 on.
  TextColumn get color => text().nullable()();

  /// A Lucide icon name such as `shopping-cart`. Shown from M6 on.
  TextColumn get icon => text().nullable()();
  TextColumn get parentId => text().nullable()();
  TextColumn get parentName => text().nullable()();
  DateTimeColumn get fetchedAt => dateTime()();

  /// Set when the server stopped listing the category.
  DateTimeColumn get goneOnServerAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// What is left of each category's budget for one period (issue #18): the
/// household budget of the family's current month as the server last said it.
/// Only a cache: it is replaced as a whole at every download.
@DataClassName('BudgetLineRow')
class BudgetsTable extends Table {
  @override
  String get tableName => 'budgets';

  /// First day of the budget's period, `yyyy-MM-dd`.
  TextColumn get periodStart => text()();
  TextColumn get categoryId => text()();

  /// The parent category, for a subcategory without a line of its own.
  TextColumn get parentId => text().nullable()();
  TextColumn get currency => text()();

  /// Budgeted minus spent, minor units, negative when over budget.
  IntColumn get availableCents => integer()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {periodStart, categoryId};
}

/// Every transaction, typed on this phone or downloaded from the server
/// (plan 5.2). Since M3 only phone-made expenses and incomes are written; the
/// other columns are there for the milestones that follow (M4 sync, M5 edit and
/// delete, M6 tags and merchants, M7 transfers), so none of them needs another
/// table change.
///
/// Texts such as `type` and `sync_state` hold the names of the enums in
/// `lib/domain/entry.dart`.
@DataClassName('EntryRow')
@TableIndex(name: 'entries_sync_state', columns: {#syncState})
@TableIndex(name: 'entries_date', columns: {#date})
class EntriesTable extends Table {
  @override
  String get tableName => 'entries';

  /// UUID made on the phone. For phone-made entries it is also the
  /// `external_id` sent to Sure.
  TextColumn get localId => text()();

  /// Sure's transaction id, once known.
  TextColumn get serverId => text().nullable()();

  /// The `external_id` that creates of this entry carry, when it is not
  /// [localId]. Empty for almost every entry. Set only when a synced entry is
  /// moved to another account: that is "delete + create" and the new create
  /// needs a fresh id (plan 6.4 rule 3). Added in schema version 3.
  TextColumn get externalId => text().nullable()();

  /// `expense`, `income`, `transfer_out`, `transfer_in`.
  TextColumn get type => text()();
  TextColumn get transferGroupId => text().nullable()();
  TextColumn get accountId => text()();

  /// Always positive (the type says the direction). Never a double.
  IntColumn get amountCents => integer()();
  TextColumn get currency => text()();

  /// The calendar date as `yyyy-MM-dd`. Text on purpose: a date without a time
  /// must not move with the time zone.
  TextColumn get date => text()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get merchantId => text().nullable()();

  /// A merchant the user typed that does not exist on the server yet (plan 6.2
  /// step 4, decision Q7). The sync creates it first, then writes its id to
  /// [merchantId] and clears this. Added in schema version 4.
  TextColumn get newMerchantName => text().nullable()();

  /// JSON list of tag ids.
  TextColumn get tagIds => text().withDefault(const Constant('[]'))();

  /// Sure's visible description of the transaction (plan 5.3). This is the
  /// "note" the user types.
  TextColumn get name => text()();
  TextColumn get notes => text().nullable()();

  /// `phone` or `server`.
  TextColumn get origin => text()();

  /// `synced`, `pending_create`, `pending_update`, `pending_delete`,
  /// `needs_attention`.
  TextColumn get syncState => text()();

  /// `none`, `in_flight`, `unknown`: did a request leave the phone, and do we
  /// know what became of it? (plan 6.4)
  TextColumn get attempt => text().withDefault(const Constant('none'))();

  /// The account used in the last create attempt. Locked while `attempt` is
  /// `unknown` (plan 6.4 rule 3).
  TextColumn get attemptedAccountId => text().nullable()();

  /// JSON: the server version we last saw (plan 7).
  TextColumn get baseSnapshot => text().nullable()();

  /// When this row first differed from the server.
  DateTimeColumn get unsyncedSince => dateTime().nullable()();
  IntColumn get attemptCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastAttemptAt => dateTime().nullable()();
  DateTimeColumn get nextAttemptAt => dateTime().nullable()();

  /// A short code (for example `validation_failed`), never a message with
  /// content.
  TextColumn get lastError => text().nullable()();

  /// `split`, `web_transfer`, ... or null.
  TextColumn get readOnlyReason => text().nullable()();

  /// A split made on the phone (plan 14, "Split entries"): JSON list of
  /// `{category_id, amount_cents}` lines that add up to [amountCents], two or
  /// more. Null for an entry that is not split. [categoryId] holds the first
  /// line's category, so every screen that knows only one category keeps
  /// working. After the split reached the server each line also holds the
  /// `server_id` of its part. Added in schema version 11.
  TextColumn get splitLines => text().nullable()();

  /// True once the server holds this split (Sure's `POST .../split` worked, or
  /// a repeat of it found the same split already there). Added in version 11.
  BoolColumn get splitSent => boolean().withDefault(const Constant(false))();

  /// Sure's `kind` of a downloaded transaction (`standard`, `funds_movement`,
  /// `cc_payment`, `loan_payment`, `one_time`, `investment_contribution`), or
  /// null for an entry the server has not described yet. The monthly stats
  /// count it the way Sure's reports do (issue #106). Added in version 14.
  TextColumn get kind => text().nullable()();

  /// Sure's `excluded` mark: the transaction is left out of Sure's budgets and
  /// reports (also the original of a split made in the web app). Added in
  /// version 14.
  BoolColumn get excluded => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {localId};
}

/// Tags as the server last reported them (plan 5.1). A tag the server stops
/// listing stays, flagged, because entries may point at it. Added in schema
/// version 4.
@DataClassName('TagRow')
class TagsTable extends Table {
  @override
  String get tableName => 'tags';

  TextColumn get id => text()();
  TextColumn get name => text()();

  /// Hex such as `#3b82f6`.
  TextColumn get color => text().nullable()();
  DateTimeColumn get fetchedAt => dateTime()();
  DateTimeColumn get goneOnServerAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Tags made on the phone that the server does not have yet (issue #61). The
/// `id` is a local UUID; entries, drafts and shortcuts use it in their tag
/// lists like any tag id, and the sync swaps it for the server's id when the
/// tag has been created. Added in schema version 11.
@DataClassName('PendingTagRow')
class PendingTagsTable extends Table {
  @override
  String get tableName => 'pending_tags';

  TextColumn get id => text()();
  TextColumn get name => text()();

  /// Hex such as `#3b82f6`, chosen by the app.
  TextColumn get color => text()();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Merchants as the server last reported them (plan 5.1). They have no colour
/// in the API. Added in schema version 4.
@DataClassName('MerchantRow')
class MerchantsTable extends Table {
  @override
  String get tableName => 'merchants';

  TextColumn get id => text()();
  TextColumn get name => text()();

  /// `FamilyMerchant` or `ProviderMerchant`.
  TextColumn get type => text().nullable()();
  DateTimeColumn get fetchedAt => dateTime()();
  DateTimeColumn get goneOnServerAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// How often each category was used in about the last 90 days (plan 5.4). Fills
/// the "most used" order of the category list. Added in schema version 4.
@DataClassName('CategoryUsageRow')
class CategoryUsageTable extends Table {
  @override
  String get tableName => 'category_usage';

  TextColumn get categoryId => text()();
  IntColumn get useCount90d => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {categoryId};
}

/// Earlier notes (the description of a transaction) for the suggestions under
/// the note field (plan 5.4). Added in schema version 4.
@DataClassName('NoteHistoryRow')
class NoteHistoryTable extends Table {
  @override
  String get tableName => 'note_history';

  TextColumn get noteText => text().named('text')();
  IntColumn get useCount => integer().withDefault(const Constant(1))();
  DateTimeColumn get lastUsedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {noteText};
}

/// The user's shortcuts (plan 5.4, M8): shop buttons on the home screen that
/// prefill the entry form. Local to this phone; never sent to the server. Added
/// in schema version 5.
///
/// Everything except [label] and [type] is optional: a shortcut prefills what it
/// holds and leaves the rest of the form as usual. The ids point at server data
/// (account, category, merchant, tags); when the server no longer has one of
/// them the shortcut is flagged on screen and keeps its id, so the user can pick
/// a replacement. Nothing here is dropped by itself.
@DataClassName('ShortcutRow')
class ShortcutsTable extends Table {
  @override
  String get tableName => 'shortcuts';

  /// UUID made on the phone.
  TextColumn get id => text()();

  /// The button's text, chosen by the user.
  TextColumn get label => text()();

  /// Place in the user's order, 0 first.
  IntColumn get position => integer().withDefault(const Constant(0))();

  /// `expense`, `income` or `transfer_out` (a transfer; names of `EntryType`).
  TextColumn get type => text().withDefault(const Constant('expense'))();

  /// The account of an expense or income, or the one a transfer leaves.
  TextColumn get accountId => text().nullable()();

  /// The account a transfer goes to (transfer shortcuts only). Added in schema
  /// version 6.
  TextColumn get toAccountId => text().nullable()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get merchantId => text().nullable()();

  /// A merchant the user typed that the server did not have yet (plan 6.2 step
  /// 4): the entry form hands it on and the sync creates it.
  TextColumn get newMerchantName => text().nullable()();

  /// The note the form starts with.
  TextColumn get note => text().nullable()();

  /// An amount the form starts with, in minor units of [currency]. Never a
  /// double. Set only together with an account (its currency is [currency]).
  /// Added in schema version 6.
  IntColumn get amountCents => integer().nullable()();

  /// The currency [amountCents] is in. Added in schema version 6.
  TextColumn get currency => text().nullable()();

  /// JSON list of tag ids.
  TextColumn get tagIds => text().withDefault(const Constant('[]'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// The last sanitised log events (plan 5.4, issue #22), so "Copy diagnostics"
/// still has them after Android killed the app. Holds exactly the fields of
/// `LogEntry` in `lib/security/safe_logger.dart` and nothing else: event code,
/// method, path template, status code, count, duration and exception type name.
/// No free text. Capped at 200 rows by `DiagnosticsRepository`. Added in schema
/// version 8.
@DataClassName('DiagnosticRow')
class DiagnosticsTable extends Table {
  @override
  String get tableName => 'diagnostics';

  /// Order of writing; the oldest rows (smallest id) are removed first.
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get time => dateTime()();

  /// The `LogEvent` name.
  TextColumn get event => text()();

  /// The `LogHttpMethod` name.
  TextColumn get method => text().nullable()();
  TextColumn get pathTemplate => text().nullable()();
  IntColumn get statusCode => integer().nullable()();
  IntColumn get count => integer().nullable()();
  IntColumn get durationMs => integer().nullable()();
  TextColumn get errorType => text().nullable()();
}

/// Unfinished entries that stay on this phone (plan "Drafts and payment
/// notifications", decision Q25). Never sent to the server and never seen by
/// the sync: a draft is not an entry. Only [date] is always set. Added in schema
/// version 10.
@DataClassName('DraftRow')
class DraftsTable extends Table {
  @override
  String get tableName => 'drafts';

  /// UUID made on the phone.
  TextColumn get id => text()();

  /// `expense`, `income` or `transfer_out` (names of `EntryType`).
  TextColumn get type => text().withDefault(const Constant('expense'))();
  TextColumn get accountId => text().nullable()();

  /// The account a transfer goes to (transfer drafts only).
  TextColumn get toAccountId => text().nullable()();

  /// In minor units of [currency]. Never a double. Both set or both empty.
  IntColumn get amountCents => integer().nullable()();
  TextColumn get currency => text().nullable()();

  /// `yyyy-MM-dd`.
  TextColumn get date => text()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get merchantId => text().nullable()();
  TextColumn get newMerchantName => text().nullable()();
  TextColumn get note => text().nullable()();

  /// JSON list of tag ids.
  TextColumn get tagIds => text().withDefault(const Constant('[]'))();

  /// Issue #69: a split between accounts that is not finished yet, as JSON
  /// `[{account_id, amount_cents?, currency?}]` (two or more), or null. Added
  /// in schema version 13.
  TextColumn get accountSplit => text().nullable()();

  /// The same for an unfinished split between categories:
  /// `[{category_id, amount_cents?, currency?}]`, or null. Added in schema
  /// version 13.
  TextColumn get categorySplit => text().nullable()();

  /// `form` (saved from the entry form) or `notification`.
  TextColumn get origin => text()();

  /// The package name of the app whose notification made this draft.
  TextColumn get sourceApp => text().nullable()();

  /// The notification's title and text (at most 1000 characters), so the user
  /// can check what was read. Never logged, never sent.
  TextColumn get sourceText => text().nullable()();

  /// The id of the notification capture this draft was made from: one capture
  /// never makes two drafts.
  TextColumn get captureId => text().nullable().unique()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Apps whose notifications are read (decision Q25). Added in schema version 10.
@DataClassName('NotificationAppRow')
class NotificationAppsTable extends Table {
  @override
  String get tableName => 'notification_apps';

  /// Android package name.
  TextColumn get package => text()();

  /// The app's name when it was added. For display only.
  TextColumn get label => text()();

  /// When no mask matches: make a draft with only the date and the text.
  BoolColumn get reminderDrafts =>
      boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column> get primaryKey => {package};
}

/// How a watched app's notification is read (decision Q25). Added in schema
/// version 10.
@DataClassName('NotificationMaskRow')
class NotificationMasksTable extends Table {
  @override
  String get tableName => 'notification_masks';

  /// UUID made on the phone.
  TextColumn get id => text()();

  /// The watched app this mask belongs to.
  TextColumn get package => text()();

  /// Place in the app's order, 0 first (tried first).
  IntColumn get position => integer().withDefault(const Constant(0))();

  /// Patterns with `{amount}`, `{merchant}` and `*`. At least one is set.
  TextColumn get titlePattern => text().nullable()();
  TextColumn get textPattern => text().nullable()();

  /// `expense` or `income`.
  TextColumn get type => text().withDefault(const Constant('expense'))();
  TextColumn get accountId => text().nullable()();
  TextColumn get categoryId => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}
