import '../domain/history_filter.dart';
import 'accounts_controller.dart';
import 'entries_controller.dart';
import 'lookups_controller.dart';

/// The names the history filter searches in, from what the screens already
/// know (accounts, categories, merchants and tags of the local database).
class ScreenHistoryNames implements HistoryNames {
  const ScreenHistoryNames(this._accounts, this._entries, this._lookups);

  final AccountsController _accounts;
  final EntriesController _entries;
  final LookupsController _lookups;

  @override
  String? accountName(String id) => _accounts.accountName(id);

  @override
  String? categoryLabel(String? id) => _entries.categoryLabel(id);

  @override
  String? categoryParentId(String? id) => _entries.categoryById(id)?.parentId;

  @override
  String? merchantName(String? id) => _lookups.merchantById(id)?.name;

  @override
  String? tagName(String id) => _lookups.tagById(id)?.name;
}
