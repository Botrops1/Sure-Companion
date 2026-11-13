import '../domain/amount_input.dart';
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
    case AddressRejection.httpNeedsPrivateAddress:
      return l10n.addressErrorHttpPublic;
    case AddressRejection.httpNotAllowed:
      return l10n.addressErrorHttpNotAllowed;
    case AddressRejection.duplicate:
      return l10n.addressErrorDuplicate;
    case AddressRejection.tooMany:
      return l10n.addressErrorTooMany;
  }
}

String addressKindLabel(AppLocalizations l10n, AddressKind kind) {
  switch (kind) {
    case AddressKind.tailscale:
      return l10n.addressKindTailscale;
    case AddressKind.homeNetwork:
      return l10n.addressKindHomeNetwork;
    case AddressKind.secure:
      return l10n.addressKindSecure;
  }
}

/// Used in "Using your …" on the home screen.
String addressKindVia(AppLocalizations l10n, AddressKind kind) {
  switch (kind) {
    case AddressKind.tailscale:
      return l10n.homeViaTailscale;
    case AddressKind.homeNetwork:
      return l10n.homeViaHomeNetwork;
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
String sendReportText(AppLocalizations l10n, SendReport report) {
  switch (report.result) {
    case SendResult.sent:
      return l10n.entrySent;
    case SendResult.saved:
      return l10n.entryResultSaved;
    case SendResult.offline:
      return l10n.entryResultOffline;
    case SendResult.keyProblem:
      return l10n.entryResultKey;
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
