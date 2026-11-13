import '../api/api_result.dart';
import '../api/family_settings.dart';
import '../api/sure_api_client.dart';
import '../data/repo/accounts_repository.dart';
import '../data/repo/family_settings_repository.dart';
import '../security/safe_logger.dart';
import 'connection_service.dart';

/// Downloads the family settings and the accounts into the local database.
///
/// M2's part of the sync (plan 6.2 steps 2 and 5). It runs right after the
/// connection check succeeded, so the address is already chosen and the family
/// settings were just downloaded by that check. M4 grows this into the full
/// sync engine.
class AccountsSync {
  AccountsSync(
    this._client,
    this._accounts,
    this._family, {
    SafeLogger? logger,
    DateTime Function()? clock,
  }) : _log = logger ?? SafeLogger.instance,
       _clock = clock ?? DateTime.now;

  final SureApiClient _client;
  final AccountsRepository _accounts;
  final FamilySettingsRepository _family;
  final SafeLogger _log;
  final DateTime Function() _clock;

  /// Forgets the downloaded accounts and family settings. For a confirmed
  /// switch to another family: they belong to the old one.
  Future<void> forgetCachedData() async {
    await _accounts.deleteAll();
    await _family.deleteAll();
  }

  /// [family] must belong to the family this phone is bound to (the caller
  /// checks), because it replaces the stored copy.
  ///
  /// [ConnectionOutcome.connected] means everything was stored. Any other
  /// outcome stored nothing from the account list, and the old list stays.
  Future<ConnectionOutcome> run(
    AddressChoice choice,
    String apiKey,
    FamilySettings family,
  ) async {
    await _family.save(family, _clock());
    return refreshAccounts(choice, apiKey);
  }

  /// Only the account list (balances), without the family settings. Used for
  /// the extra refresh a few seconds after an upload (plan 6.2 step 6).
  Future<ConnectionOutcome> refreshAccounts(
    AddressChoice choice,
    String apiKey,
  ) async {
    final result = await _client.fetchAccounts(choice.address, apiKey);
    switch (result) {
      case ApiErr(:final failure):
        return outcomeFor(failure);
      case ApiOk(:final value):
        await _accounts.replaceFromServer(value, _clock());
        _log.log(LogEvent.accountsStored, count: value.length);
        return ConnectionOutcome.connected;
    }
  }
}
