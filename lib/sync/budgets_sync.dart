import '../api/api_result.dart';
import '../api/sure_api_client.dart';
import '../data/repo/budgets_repository.dart';
import '../domain/date_period.dart';
import '../security/safe_logger.dart';
import 'connection_service.dart';

/// Downloads what is left of the household budget's categories for the family's
/// current month (issue #18), after the month's transactions. Two requests at
/// most (find the budget, read it), and not again within [minInterval].
///
/// A problem here never disturbs the rest of the sync: the old cache stays, the
/// form simply shows what it last knew.
class BudgetsSync {
  BudgetsSync(
    this._client,
    this._budgets, {
    SafeLogger? logger,
    DateTime Function()? clock,
    this.minInterval = const Duration(minutes: 5),
  }) : _log = logger ?? SafeLogger.instance,
       _clock = clock ?? DateTime.now;

  final SureApiClient _client;
  final BudgetsRepository _budgets;
  final SafeLogger _log;
  final DateTime Function() _clock;

  /// The shortest time between two downloads (the key allows 100 requests per
  /// hour).
  final Duration minInterval;

  String? _lastPeriodStart;
  DateTime? _lastAt;

  Future<void> run(ServerSession session, DatePeriod period) async {
    final last = _lastAt;
    final now = _clock();
    if (_lastPeriodStart == period.start &&
        last != null &&
        now.difference(last) < minInterval) {
      return;
    }
    final result = await _client.fetchBudget(
      session.choice.address,
      session.apiKey,
      startDate: period.start,
      endDate: period.end,
    );
    switch (result) {
      case ApiErr():
        // Nothing is stored; the request itself was logged by the client.
        return;
      case ApiOk(:final value):
        _lastPeriodStart = period.start;
        _lastAt = now;
        await _budgets.replace(period.start, value, now);
        _log.log(LogEvent.budgetsStored, count: value?.lines.length ?? 0);
    }
  }
}
