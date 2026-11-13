import '../api/api_result.dart';
import '../api/sure_api_client.dart';
import '../data/repo/categories_repository.dart';
import '../security/safe_logger.dart';
import 'connection_service.dart';

/// Downloads the categories into the local database (plan 6.2 step 2, "lookups
/// older than 24 h"). Runs right after the connection check, so the address is
/// already chosen.
class CategoriesSync {
  CategoriesSync(
    this._client,
    this._categories, {
    SafeLogger? logger,
    DateTime Function()? clock,
    this.maxAge = const Duration(hours: 24),
  }) : _log = logger ?? SafeLogger.instance,
       _clock = clock ?? DateTime.now;

  final SureApiClient _client;
  final CategoriesRepository _categories;
  final SafeLogger _log;
  final DateTime Function() _clock;

  /// Categories newer than this are not downloaded again, unless asked.
  final Duration maxAge;

  Future<void> forgetCachedData() => _categories.deleteAll();

  /// Downloads when there are none yet, when they are older than [maxAge], or
  /// when [force] is set (pull to refresh, a new key).
  ///
  /// [ConnectionOutcome.connected] means "nothing went wrong" (also when no
  /// download was needed). Any other outcome stored nothing and the old list
  /// stays.
  Future<ConnectionOutcome> run(
    AddressChoice choice,
    String apiKey, {
    bool force = false,
  }) async {
    if (!force) {
      final last = await _categories.lastUpdated();
      if (last != null && _clock().difference(last) < maxAge) {
        return ConnectionOutcome.connected;
      }
    }
    final result = await _client.fetchCategories(choice.address, apiKey);
    switch (result) {
      case ApiErr(:final failure):
        return outcomeFor(failure);
      case ApiOk(:final value):
        await _categories.replaceFromServer(value, _clock());
        _log.log(LogEvent.categoriesStored, count: value.length);
        return ConnectionOutcome.connected;
    }
  }
}
