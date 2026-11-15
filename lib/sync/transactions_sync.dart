import '../api/api_result.dart';
import '../api/sure_api_client.dart';
import '../data/repo/accounts_repository.dart';
import '../data/repo/entries_repository.dart';
import '../data/repo/family_settings_repository.dart';
import '../domain/date_period.dart';
import '../security/safe_logger.dart';
import 'connection_service.dart';

/// How a download ended.
class DownloadReport {
  const DownloadReport({
    this.stop,
    this.merged = const MergeReport(),
    this.found = 0,
  });

  /// How many transactions the server listed (for "Load older": none means an
  /// empty month).
  final int found;

  /// Why the download did not happen or stopped, or null when it went well.
  /// Nothing was changed on the phone in that case.
  final ConnectionOutcome? stop;
  final MergeReport merged;

  bool get ok => stop == null;
}

/// The download of the current period's transactions (plan 6.2 step 5): one
/// request for the chosen accounts and the family's current month (more pages
/// only when a month holds more than 100), merged into the phone's copy by
/// [EntriesRepository.mergeServerTransactions].
///
/// It runs after the upload, so entries the phone just sent are already linked
/// to their server ids.
class TransactionsSync {
  TransactionsSync(
    this._client,
    this._accounts,
    this._family,
    this._entries, {
    SafeLogger? logger,
    DateTime Function()? clock,
  }) : _log = logger ?? SafeLogger.instance,
       _clock = clock ?? DateTime.now;

  final SureApiClient _client;
  final AccountsRepository _accounts;
  final FamilySettingsRepository _family;
  final EntriesRepository _entries;
  final SafeLogger _log;
  final DateTime Function() _clock;

  /// True when at least one account is chosen (otherwise there is nothing to
  /// download).
  Future<bool> hasChosenAccounts() async =>
      (await _accounts.loadAll()).any((a) => a.selected && !a.isGone);

  /// The period this phone keeps up to date and shows in the history.
  Future<DatePeriod> currentPeriodNow() async {
    final family = await _family.load();
    return currentPeriod(_clock(), family?.monthStartDay ?? 1);
  }

  Future<DownloadReport> run(ServerSession session) async {
    final accounts = [
      for (final a in await _accounts.loadAll())
        if (a.selected && !a.isGone) a.id,
    ];
    // Nothing chosen: nothing to ask for (an empty list would mean "all").
    if (accounts.isEmpty) return const DownloadReport();

    final period = await currentPeriodNow();
    final result = await _client.fetchTransactions(
      session.choice.address,
      session.apiKey,
      accountIds: accounts,
      startDate: period.start,
      endDate: period.end,
    );
    switch (result) {
      case ApiErr(:final failure):
        return DownloadReport(stop: outcomeFor(failure));
      case ApiOk(:final value):
        final merged = await _entries.mergeServerTransactions(
          value.items,
          accountIds: accounts.toSet(),
          period: period,
          // A list that was cut short or left something out must not delete
          // anything.
          complete: value.complete,
        );
        _log.log(LogEvent.transactionsStored, count: value.items.length);
        // Issue #19: the older months loaded in an earlier session are only a
        // copy. The first successful download of a session drops them again,
        // unless the user has loaded some already in this session.
        if (!_olderLoadedThisSession && !_prunedThisSession) {
          _prunedThisSession = true;
          await _entries.pruneSyncedBefore(period.start);
        }
        return DownloadReport(merged: merged);
    }
  }

  bool _prunedThisSession = false;
  bool _olderLoadedThisSession = false;

  /// "Load older" (issue #19): downloads one month before the current one and
  /// stores it view-only. [month] is the period to fetch.
  Future<DownloadReport> runOlder(
    ServerSession session,
    DatePeriod month,
  ) async {
    final accounts = [
      for (final a in await _accounts.loadAll())
        if (a.selected && !a.isGone) a.id,
    ];
    if (accounts.isEmpty) return const DownloadReport();
    final result = await _client.fetchTransactions(
      session.choice.address,
      session.apiKey,
      accountIds: accounts,
      startDate: month.start,
      endDate: month.end,
    );
    switch (result) {
      case ApiErr(:final failure):
        return DownloadReport(stop: outcomeFor(failure));
      case ApiOk(:final value):
        _olderLoadedThisSession = true;
        final merged = await _entries.mergeServerTransactions(
          value.items,
          accountIds: accounts.toSet(),
          period: month,
          complete: value.complete,
          viewOnly: true,
        );
        _log.log(LogEvent.transactionsStored, count: value.items.length);
        return DownloadReport(merged: merged, found: value.items.length);
    }
  }
}
