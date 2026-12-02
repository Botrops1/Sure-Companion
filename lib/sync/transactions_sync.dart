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
/// request for the chosen accounts and the current calendar month (more pages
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

  /// The period this phone keeps up to date and shows in the history: the
  /// calendar month (issue #88; it was the family's month).
  Future<DatePeriod> currentPeriodNow() async => calendarMonth(_clock());

  /// The family's current month (plan 6.2 step 5): budgets are kept per
  /// family month, also after the history moved to calendar months (#88).
  Future<DatePeriod> familyPeriodNow() async {
    final family = await _family.load();
    return currentPeriod(_clock(), family?.monthStartDay ?? 1);
  }

  /// Downloads the current period. The first successful download of a session,
  /// and every one with [refreshOlder] (pull down), also reads the older
  /// months the phone keeps again (issue #70), see [refreshOlderMonths].
  Future<DownloadReport> run(
    ServerSession session, {
    bool refreshOlder = false,
  }) async {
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
        // Issue #70: what the phone downloaded once stays. When the period
        // moves on, the month that was current stays in the history.
        await _entries.keepHistoryFrom(period.start);
        await _adoptEarlierOlderMonths();
        if (refreshOlder || !_olderRefreshedThisSession) {
          await refreshOlderMonths(session, accounts, period);
        }
        return DownloadReport(merged: merged);
    }
  }

  /// The automatic refresh of the older months was tried in this session
  /// (also when it failed: a failure is tried again only by a pull down or the
  /// next session, so a server problem does not cost the whole history on
  /// every resume).
  bool _olderRefreshedThisSession = false;

  /// Older months loaded by a version before issue #70 have no
  /// `history_kept_from`: the history starts at the first day of the period
  /// that holds the oldest of them, so they are shown and refreshed again.
  Future<void> _adoptEarlierOlderMonths() async {
    final oldest = await _entries.oldestOlderDate();
    final date = oldest == null ? null : parseIsoDate(oldest);
    if (date == null) return;
    await _entries.keepHistoryFrom(calendarMonth(date).start);
  }

  /// Issue #70: reads the months the phone keeps before [current] again, in
  /// one request series (`start_date` = the oldest kept day), and merges them
  /// view-only like "Load older": changes made in the web app arrive, and what
  /// the server no longer lists goes (only when the list is complete). A
  /// problem here changes nothing and is not reported: the next session or
  /// pull down tries again. Returns false when the server could not be read.
  Future<bool> refreshOlderMonths(
    ServerSession session,
    List<String> accounts,
    DatePeriod current,
  ) async {
    _olderRefreshedThisSession = true;
    final from = await _entries.historyKeptFrom();
    if (from == null || from.compareTo(current.start) >= 0) return true;
    final older = DatePeriod(from, calendarMonthBefore(current.start).end);
    final result = await _client.fetchTransactions(
      session.choice.address,
      session.apiKey,
      accountIds: accounts,
      startDate: older.start,
      endDate: older.end,
    );
    switch (result) {
      case ApiErr():
        return false;
      case ApiOk(:final value):
        await _entries.mergeServerTransactions(
          value.items,
          accountIds: accounts.toSet(),
          period: older,
          complete: value.complete,
          viewOnly: true,
        );
        _log.log(LogEvent.transactionsStored, count: value.items.length);
        return true;
    }
  }

  /// "Load older" (issue #19): downloads one month before the oldest one the
  /// phone keeps and stores it view-only, for good (issue #70). [month] is the
  /// period to fetch.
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
        final merged = await _entries.mergeServerTransactions(
          value.items,
          accountIds: accounts.toSet(),
          period: month,
          complete: value.complete,
          viewOnly: true,
        );
        // Issue #70: the month stays on the phone, also when it was empty.
        await _entries.keepHistoryFrom(month.start);
        _log.log(LogEvent.transactionsStored, count: value.items.length);
        return DownloadReport(merged: merged, found: value.items.length);
    }
  }
}
