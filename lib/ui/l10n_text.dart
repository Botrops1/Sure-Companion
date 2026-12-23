import '../domain/amount_input.dart';
import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/server_address.dart';
import '../l10n/app_localizations.dart';
import '../state/connection_controller.dart';
import '../state/entries_controller.dart';

/// Plain-words text for each reason an address was refused.
String addressRejectionText(AppLocalizations l10n, AddressRejection reason) {
  switch (reason) {
    case AddressRejection.empty:
      return l10n.addressErrorEmpty;
    case AddressRejection.invalidUrl:
      return l10n.addressErrorInvalid;
    case AddressRejection.unsupportedScheme:
      return l10n.addressErrorScheme;
    case AddressRejection.credentialsInUrl:
      return l10n.addressErrorCredentials;
    case AddressRejection.queryOrFragment:
      return l10n.addressErrorQuery;
    case AddressRejection.httpNotSupported:
      return l10n.addressErrorHttp;
    case AddressRejection.duplicate:
      return l10n.addressErrorDuplicate;
    case AddressRejection.tooMany:
      return l10n.addressErrorTooMany;
  }
}

String addressKindLabel(AppLocalizations l10n, AddressKind kind) {
  switch (kind) {
    case AddressKind.ownCertificate:
      return l10n.addressKindOwnCertificate;
    case AddressKind.secure:
      return l10n.addressKindSecure;
  }
}

/// Used in "Using your …" on the home screen.
String addressKindVia(AppLocalizations l10n, AddressKind kind) {
  switch (kind) {
    case AddressKind.ownCertificate:
      return l10n.homeViaOwnCertificate;
    case AddressKind.secure:
      return l10n.homeViaSecure;
  }
}

String keySubmitErrorText(AppLocalizations l10n, KeySubmitResult result) {
  switch (result) {
    case KeySubmitResult.invalidFormat:
      return l10n.keyErrorFormat;
    case KeySubmitResult.offline:
      return l10n.keyErrorOffline;
    case KeySubmitResult.certificateProblem:
      return l10n.keyErrorCertificate;
    case KeySubmitResult.insecureAddress:
      return l10n.keyErrorInsecureAddress;
    case KeySubmitResult.rejected:
      return l10n.keyErrorRejected;
    case KeySubmitResult.forbidden:
      return l10n.keyErrorForbidden;
    case KeySubmitResult.rateLimited:
      return l10n.keyErrorRateLimited;
    case KeySubmitResult.serverProblem:
      return l10n.keyErrorServer;
    case KeySubmitResult.success:
    case KeySubmitResult.needsFamilyConfirmation:
      return '';
  }
}

/// Short plain-words name of an account kind, or null for kinds the app has no
/// wording for (the list then shows only the currency).
String? accountKindLabel(AppLocalizations l10n, String type) {
  switch (type) {
    case 'depository':
      return l10n.accountKindDepository;
    case 'other_asset':
      return l10n.accountKindOtherAsset;
    case 'property':
      return l10n.accountKindProperty;
    case 'vehicle':
      return l10n.accountKindVehicle;
  }
  return null;
}

/// The message after an entry was saved and the send attempt is over.
/// [login]: the phone is signed in with email and password, so a refused
/// credential is "the login", not "the key".
String sendReportText(
  AppLocalizations l10n,
  SendReport report, {
  bool login = false,
}) {
  switch (report.result) {
    case SendResult.sent:
      return l10n.entrySent;
    case SendResult.saved:
      return l10n.entryResultSaved;
    case SendResult.offline:
      return l10n.entryResultOffline;
    case SendResult.keyProblem:
      return login ? l10n.entryResultLogin : l10n.entryResultKey;
    case SendResult.wrongFamily:
      return l10n.entryResultWrongFamily;
    case SendResult.serverBusy:
      return l10n.entryResultBusy;
    case SendResult.serverProblem:
      return l10n.entryResultServer;
    case SendResult.serverError:
      return l10n.entryResultServerError;
    case SendResult.uncertain:
      return l10n.entryResultUncertain;
    case SendResult.refused:
      return l10n.entryResultRefused(report.code ?? 'rejected');
    case SendResult.differs:
      return l10n.entryResultDiffers;
    case SendResult.gone:
      return l10n.entryResultGone;
    case SendResult.conflict:
      return l10n.entryResultConflict;
  }
}

/// The message after an entry was deleted and the send attempt is over.
String deleteReportText(AppLocalizations l10n, DeleteReport report) {
  switch (report) {
    case DeleteReport.done:
      return l10n.entryDeleteDone;
    case DeleteReport.waiting:
      return l10n.entryDeleteWaiting;
    case DeleteReport.needsDecision:
      return l10n.entryDeleteDecision;
    case DeleteReport.problem:
      return l10n.entryDeleteProblem;
  }
}

/// "less than 1 min", "14 min", "2 h 14 min", "3 d 4 h".
String durationText(AppLocalizations l10n, Duration duration) {
  final minutes = duration.inMinutes;
  if (minutes < 1) return l10n.durationLessThanMinute;
  if (minutes < 60) return l10n.durationMinutes(minutes);
  final hours = duration.inHours;
  if (hours < 24) return l10n.durationHoursMinutes(hours, minutes % 60);
  return l10n.durationDaysHours(duration.inDays, hours % 24);
}

/// What the waiting-and-problems screen says about one entry, in plain words.
/// [login] as in [sendReportText].
String entryStatusText(
  AppLocalizations l10n,
  Entry entry, {
  bool login = false,
}) {
  final code = entry.lastError;
  if (entry.needsAttention) {
    switch (code) {
      case EntryError.differsFromServer:
        return l10n.entryStatusDiffers;
      case EntryError.conflict:
        return l10n.entryStatusConflict;
      case EntryError.goneOnServer:
        return l10n.entryStatusGoneOnServer;
      case EntryError.deleteConflict:
        return l10n.entryStatusDeleteConflict;
      case EntryError.accountGone:
        return l10n.entryStatusAccountGone;
      case EntryError.categoryGone:
        return l10n.entryStatusCategoryGone;
      case EntryError.tagGone:
        return l10n.entryStatusTagGone;
      case EntryError.merchantGone:
        return l10n.entryStatusMerchantGone;
      case EntryError.merchantRejected:
        return l10n.entryStatusMerchantRejected;
      case EntryError.tagRejected:
        return l10n.entryStatusTagRejected;
      case EntryError.serverError:
      case EntryError.serverErrorUpdate:
      case EntryError.serverErrorDelete:
        return l10n.entryStatusServerErrorStopped;
      case EntryError.deleteRejected:
        return l10n.entryStatusDeleteRejected;
      case EntryError.splitRefused:
        return l10n.entryStatusSplitRefused;
      case EntryError.splitDiffers:
        return l10n.entryStatusSplitDiffers;
      default:
        return l10n.entryStatusRefused(code ?? 'rejected');
    }
  }
  switch (code) {
    case null:
      if (entry.syncState == SyncState.pendingUpdate) {
        return l10n.entryStatusUpdateWaiting;
      }
      if (entry.syncState == SyncState.pendingDelete) {
        return l10n.entryStatusDeleteWaiting;
      }
      return entry.attempt == SendAttempt.unknown
          ? l10n.entryStatusUnclear
          : l10n.entryStatusWaiting;
    case EntryError.offline:
      return l10n.entryStatusOffline;
    case EntryError.network:
    case EntryError.timeout:
      return l10n.entryStatusUnclear;
    case EntryError.serverError:
    case EntryError.unexpected:
      return l10n.entryStatusServerError(entry.attemptCount);
    case EntryError.serverProblem:
    case EntryError.redirected:
      return l10n.entryStatusServerProblem;
    case EntryError.merchantUnavailable:
      return l10n.entryStatusMerchantUnavailable;
    case EntryError.tagUnavailable:
      return l10n.entryStatusTagUnavailable;
    case EntryError.rateLimited:
      return l10n.entryStatusBusy;
    case EntryError.wrongFamily:
      return l10n.entryStatusWrongFamily;
    default:
      return EntryError.isKeyProblem(code)
          ? (login ? l10n.entryStatusLogin : l10n.entryStatusKey)
          : l10n.entryStatusWaiting;
  }
}

/// The one-line reason in the queue part of the home status box (issue #46), or null when the
/// waiting entries have no problem.
/// [login] as in [sendReportText].
String? queueProblemText(
  AppLocalizations l10n,
  ConnectionPhase phase,
  EntriesController entries, {
  bool login = false,
}) {
  switch (phase) {
    case ConnectionPhase.offline:
      return l10n.queueProblemOffline;
    case ConnectionPhase.keyRejected:
    case ConnectionPhase.forbidden:
    case ConnectionPhase.noKey:
      return login ? l10n.queueProblemLogin : l10n.queueProblemKey;
    case ConnectionPhase.serverProblem:
    case ConnectionPhase.wrongFamily:
      return l10n.queueProblemServer;
    case ConnectionPhase.certificateProblem:
      return l10n.queueProblemCertificate;
    case ConnectionPhase.insecureAddress:
      return l10n.queueProblemInsecureAddress;
    default:
      return entries.hasSendProblem ? l10n.queueProblemLastTry : null;
  }
}

/// Why typed text is not an amount, in plain words.
String amountProblemText(
  AppLocalizations l10n,
  AmountProblem problem,
  String currency,
) {
  switch (problem) {
    case AmountProblem.empty:
      return l10n.entryAmountErrorEmpty;
    case AmountProblem.notANumber:
      return l10n.entryAmountErrorFormat;
    case AmountProblem.tooManyDecimals:
      return l10n.entryAmountErrorDecimals(currency, minorUnitDigits(currency));
    case AmountProblem.zero:
      return l10n.entryAmountErrorZero;
    case AmountProblem.tooBig:
      return l10n.entryAmountErrorBig;
  }
}
