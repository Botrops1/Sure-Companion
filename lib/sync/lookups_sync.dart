import '../api/api_result.dart';
import '../api/sure_api_client.dart';
import '../data/repo/lookups_repository.dart';
import '../security/safe_logger.dart';
import 'connection_service.dart';

/// Downloads the tags and the merchants into the local database (plan 6.2 step
/// 2, "lookups older than 24 h"). Runs right after the categories, so the
/// address is already chosen.
class LookupsSync {
  LookupsSync(
    this._client,
    this._lookups, {
    SafeLogger? logger,
    DateTime Function()? clock,
    this.maxAge = const Duration(hours: 24),
  }) : _log = logger ?? SafeLogger.instance,
       _clock = clock ?? DateTime.now;

  final SureApiClient _client;
  final LookupsRepository _lookups;
  final SafeLogger _log;
  final DateTime Function() _clock;

  /// Lists newer than this are not downloaded again, unless asked.
  final Duration maxAge;

  Future<void> forgetCachedData() => _lookups.deleteAll();

  /// Tags first, then merchants. [ConnectionOutcome.connected] means "nothing
  /// went wrong" (also when no download was needed). Any other outcome stored
  /// nothing of that list and the old one stays.
  Future<ConnectionOutcome> run(
    AddressChoice choice,
    String apiKey, {
    bool force = false,
  }) async {
    final tags = await _tags(choice, apiKey, force);
    if (tags != ConnectionOutcome.connected) return tags;
    return _merchants(choice, apiKey, force);
  }

  bool _fresh(DateTime? last) =>
      last != null && _clock().difference(last) < maxAge;

  Future<ConnectionOutcome> _tags(
    AddressChoice choice,
    String apiKey,
    bool force,
  ) async {
    if (!force && _fresh(await _lookups.tagsFetchedAt())) {
      return ConnectionOutcome.connected;
    }
    final result = await _client.fetchTags(choice.address, apiKey);
    switch (result) {
      case ApiErr(:final failure):
        return outcomeFor(failure);
      case ApiOk(:final value):
        await _lookups.replaceTagsFromServer(value, _clock());
        _log.log(LogEvent.tagsStored, count: value.length);
        return ConnectionOutcome.connected;
    }
  }

  Future<ConnectionOutcome> _merchants(
    AddressChoice choice,
    String apiKey,
    bool force,
  ) async {
    if (!force && _fresh(await _lookups.merchantsFetchedAt())) {
      return ConnectionOutcome.connected;
    }
    final result = await _client.fetchMerchants(choice.address, apiKey);
    switch (result) {
      case ApiErr(:final failure):
        return outcomeFor(failure);
      case ApiOk(:final value):
        await _lookups.replaceMerchantsFromServer(value, _clock());
        _log.log(LogEvent.merchantsStored, count: value.length);
        return ConnectionOutcome.connected;
    }
  }
}
