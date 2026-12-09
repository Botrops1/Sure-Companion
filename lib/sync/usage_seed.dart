import '../api/api_result.dart';
import '../api/api_transaction.dart';
import '../api/sure_api_client.dart';
import '../data/repo/accounts_repository.dart';
import '../data/repo/categories_repository.dart';
import '../data/repo/entries_repository.dart';
import '../data/repo/lookups_repository.dart';
import '../domain/date_period.dart';
import '../domain/entry.dart';
import '../domain/note_suggestions.dart';
import '../domain/transfer.dart';
import '../security/safe_logger.dart';
import 'connection_service.dart';

/// Reads the last 90 days of the chosen accounts to fill the "most used"
/// category order and the note suggestions (plan 8, "90-day seed"). At most
/// [maxPages] requests of 100 transactions, newest first.
///
/// It runs on the first download and then again when the last one is older than
/// [maxAge], so uses older than 90 days drop out and what the web app added is
/// picked up. It is a convenience: whatever goes wrong is only logged, never
/// shown, and the next check tries again.
class UsageSeed {
  UsageSeed(
    this._client,
    this._accounts,
    this._categories,
    this._lookups,
    this._entries, {
    SafeLogger? logger,
    DateTime Function()? clock,
    this.maxAge = const Duration(days: 7),
    this.maxPages = 5,
    this.days = 90,
  }) : _log = logger ?? SafeLogger.instance,
       _clock = clock ?? DateTime.now;

  final SureApiClient _client;
  final AccountsRepository _accounts;
  final CategoriesRepository _categories;
  final LookupsRepository _lookups;
  final EntriesRepository _entries;
  final SafeLogger _log;
  final DateTime Function() _clock;

  /// How long a seed counts as fresh.
  final Duration maxAge;

  /// The most requests one seed may use.
  final int maxPages;

  /// How far back it looks.
  final int days;

  Future<void> run(AddressChoice choice, String apiKey) async {
    try {
      final last = await _lookups.usageSeededAt();
      final now = _clock();
      if (last != null && now.difference(last) < maxAge) return;
      final accounts = [
        for (final a in await _accounts.loadAll())
          if (a.selected && !a.isGone) a.id,
      ];
      // Nothing chosen yet: nothing to ask for (an empty list would mean "all").
      if (accounts.isEmpty) return;

      final today = DateTime(now.year, now.month, now.day);
      final result = await _client.fetchTransactions(
        choice.address,
        apiKey,
        accountIds: accounts,
        startDate: isoDate(today.subtract(Duration(days: days))),
        endDate: isoDate(today),
        maxPages: maxPages,
      );
      switch (result) {
        case ApiErr():
          return;
        case ApiOk(:final value):
          await _store(value.items, now);
      }
    } catch (e, s) {
      // Only the type (CLAUDE.md): the message could hold a name.
      _log.log(LogEvent.uiError, error: e, stack: s);
    }
  }

  Future<void> _store(List<ApiTransaction> items, DateTime now) async {
    final known = {for (final c in await _categories.loadAll()) c.id: c};
    final accountNames = [for (final a in await _accounts.loadAll()) a.name];
    final categoryCounts = <String, int>{};
    final notes = <String, NoteCandidate>{};
    for (final t in items) {
      final categoryId = t.categoryId;
      if (categoryId != null) {
        categoryCounts[categoryId] = (categoryCounts[categoryId] ?? 0) + 1;
      }
      // A name that is only the category's name is no note the user wrote.
      if (!isRememberableNote(t.name, categoryName: known[categoryId]?.name)) {
        continue;
      }
      // Neither is the name this app gives the halves of a transfer made
      // without a note ("Transfer to <account>", M7), nor a half of a transfer
      // Sure has matched.
      if (t.readOnlyReason == EntryReadOnly.webTransfer ||
          isDefaultTransferName(t.name, accountNames)) {
        continue;
      }
      final text = t.name.trim();
      final date = parseIsoDate(t.date) ?? now;
      final before = notes[text];
      notes[text] = NoteCandidate(
        text,
        (before?.useCount ?? 0) + 1,
        before == null || date.isAfter(before.lastUsedAt)
            ? date
            : before.lastUsedAt,
      );
    }
    // What was saved on this phone and the server has not seen yet is not in
    // the answer: count it on top, so it is not lost by the replacement.
    for (final e in await _entries.loadNotSynced()) {
      if (e.serverId != null || e.categoryId == null) continue;
      categoryCounts[e.categoryId!] = (categoryCounts[e.categoryId!] ?? 0) + 1;
    }
    await _lookups.replaceUsageFromSeed(
      categoryCounts: categoryCounts,
      notes: notes,
      seededAt: now,
    );
    _log.log(LogEvent.usageSeeded, count: items.length);
  }
}
