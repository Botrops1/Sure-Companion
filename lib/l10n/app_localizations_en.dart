// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Sure Companion';

  @override
  String get aboutTitle => 'About';

  @override
  String get aboutTooltip => 'About this app';

  @override
  String get aboutUnofficial =>
      'Unofficial companion for Sure. Not affiliated with the Sure project.';

  @override
  String get aboutVersion => 'Version';

  @override
  String aboutVersionValue(String version, String build) {
    return '$version (build $build)';
  }

  @override
  String get aboutBuildTime => 'Built';

  @override
  String get aboutBuildTimeUnknown => 'unknown (local build)';

  @override
  String get aboutLicence => 'Licence';

  @override
  String get aboutLicenceValue =>
      'GNU Affero General Public License v3.0 (AGPL-3.0)';

  @override
  String get aboutSourceCode => 'Source code';

  @override
  String get aboutOpenSourceLicences => 'Open-source licences';

  @override
  String get aboutLoading => 'Loading…';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionConnection => 'Connection';

  @override
  String get settingsServerTitle => 'Server and key';

  @override
  String get settingsServerSubtitle =>
      'Server addresses, replace or remove the API key';

  @override
  String get settingsServerTitleLogin => 'Server and login';

  @override
  String get settingsServerSubtitleLogin =>
      'Server addresses, sign in again or sign out';

  @override
  String get settingsSectionSecurity => 'Security';

  @override
  String get settingsLockTitle => 'App lock';

  @override
  String get settingsLockSubtitle =>
      'Ask for your fingerprint or screen lock when the app opens. While it is on, the recent-apps view shows a blank card and screenshots are blocked.';

  @override
  String get settingsLockGraceTitle => 'Ask again';

  @override
  String get settingsLockGraceEveryOpen => 'Every time the app opens';

  @override
  String get settingsLockGraceOneMinute => 'After 1 minute away';

  @override
  String get settingsLockGraceFiveMinutes => 'After 5 minutes away';

  @override
  String get settingsLockShort =>
      'Fingerprint or screen lock when the app opens.';

  @override
  String get settingsLockGraceNote =>
      'A fresh start of the app always asks. The time away is counted by the phone\'s own clock, so changing the date or time does not unlock.';

  @override
  String get settingsLockNoScreenLock =>
      'This phone has no screen lock, so the app lock has nothing to ask for. Set a PIN, pattern or fingerprint in Android\'s settings first.';

  @override
  String get settingsLockEnableFailed =>
      'The lock stayed off, because unlocking did not work. Try again.';

  @override
  String get settingsLockNoScreenLockOpened =>
      'The app lock is on, but this phone has no screen lock, so the app opened without asking. Set a screen lock in Android\'s settings.';

  @override
  String get settingsSectionDisplay => 'Display';

  @override
  String get settingsCategoryOrder => 'Category order';

  @override
  String get settingsNumberFormat => 'Number format';

  @override
  String get settingsNumberFormatSame => 'Same as your Sure server';

  @override
  String get settingsNumberFormatNote =>
      'How amounts are written. Dates keep the date format of your Sure server. The app\'s text is English only for now.';

  @override
  String settingsNumberFormatExample(String name, String example) {
    return '$name: $example';
  }

  @override
  String get settingsSectionHelp => 'Help';

  @override
  String get settingsDiagnosticsTitle => 'Copy diagnostics';

  @override
  String get settingsDiagnosticsShort =>
      'For bug reports. Nothing private is copied.';

  @override
  String get settingsDiagnosticsSubtitle =>
      'For bug reports: the last events as codes and counts. No amounts, names, descriptions, keys or addresses.';

  @override
  String get diagnosticsDialogTitle => 'Diagnostics';

  @override
  String get diagnosticsDialogBody =>
      'This is everything that will be copied. Check it before you paste it anywhere.';

  @override
  String get diagnosticsCopy => 'Copy';

  @override
  String get diagnosticsCopied => 'Diagnostics copied.';

  @override
  String get commonClose => 'Close';

  @override
  String infoMoreAbout(String topic) {
    return 'More about $topic';
  }

  @override
  String get settingsAboutSubtitle => 'Version, licence and source code';

  @override
  String get lockReason => 'Unlock Sure Companion';

  @override
  String get lockTitle => 'Sure Companion is locked';

  @override
  String get lockUnlock => 'Unlock';

  @override
  String get lockFailed => 'That did not work. Try again.';

  @override
  String get lockSettingUnreadable =>
      'The app could not open its protected storage, so it stays locked. Nothing was deleted.';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get discardChangesTitle => 'Discard your changes?';

  @override
  String get discardChangesBody =>
      'What you typed or chose here is not saved yet.';

  @override
  String get discardChangesKeep => 'Keep editing';

  @override
  String get discardChangesDiscard => 'Discard';

  @override
  String get commonRetry => 'Try again';

  @override
  String get setupTitle => 'Connect to Sure';

  @override
  String get setupIntro =>
      'Sure Companion needs the address of your Sure server, for example https://192.168.1.20 for a server at home. Add it, then tap “Test”. If the server uses its own certificate, the app shows its fingerprint so you can compare and trust it.';

  @override
  String get setupContinue => 'Continue';

  @override
  String get setupNeedAddress => 'Add at least one address to continue.';

  @override
  String get addressesHeading => 'Server addresses';

  @override
  String get addressFieldLabel => 'Server address';

  @override
  String get addressFieldHint => 'https://your-server.example';

  @override
  String get addressAdd => 'Add';

  @override
  String addressLimit(int count) {
    return 'You can keep up to $count addresses.';
  }

  @override
  String get addressTest => 'Test';

  @override
  String get addressTesting => 'Testing…';

  @override
  String get addressReachable => 'Reachable ✓';

  @override
  String get addressNotReachable => 'Not reachable from here right now';

  @override
  String get addressBlocked =>
      'Not used: unencrypted http:// is no longer possible. Remove it and add the https:// address.';

  @override
  String get addressMoveUp => 'Move up';

  @override
  String get addressMoveDown => 'Move down';

  @override
  String get addressRemove => 'Remove address';

  @override
  String get addressRemoveConfirmTitle => 'Remove this address?';

  @override
  String get addressRemoveConfirmBody =>
      'The app no longer uses it. If you trusted its certificate, you have to compare and trust it again when you add the address back.';

  @override
  String get addressKindOwnCertificate =>
      'Home server (its own certificate is trusted)';

  @override
  String get addressKindSecure => 'Secure address';

  @override
  String get addressErrorEmpty => 'Type the address of your Sure server.';

  @override
  String get addressErrorInvalid => 'This does not look like a server address.';

  @override
  String get addressErrorScheme => 'Only https:// addresses are possible.';

  @override
  String get addressErrorCredentials =>
      'Leave out any name or password in the address. The key is entered on the next screen.';

  @override
  String get addressErrorQuery =>
      'Leave out everything after the address (no ? or #).';

  @override
  String get addressErrorHttp =>
      'Unencrypted http:// is not possible: your key and amounts would travel readable over the Wi-Fi. Use the https:// address of your server.';

  @override
  String get addressErrorDuplicate => 'This address is already in the list.';

  @override
  String get addressErrorTooMany =>
      'The list is full. Remove an address first.';

  @override
  String get addressCertificateUntrusted =>
      'Certificate not trusted yet. Tap “Test” to check it.';

  @override
  String get certificateTrustTitle => 'Trust this server certificate?';

  @override
  String get certificateTrustBody =>
      'The server uses its own certificate. Compare this fingerprint with the one you wrote down when you made the certificate (step 2 of the server setup). Trust it only if every character is the same.';

  @override
  String get certificateChangedTitle => 'The server certificate has changed';

  @override
  String get certificateChangedBody =>
      'This address shows a different certificate than the one you trusted. If you did not make a new certificate on your server, do not trust it: another device may be pretending to be your server. Nothing was sent to it.\n\nNew fingerprint:';

  @override
  String get certificateCompare => 'Compare all 32 pairs:';

  @override
  String get certificateTrust => 'Trust';

  @override
  String get certificateTrustNew => 'Trust the new one';

  @override
  String get certificateTrusted => 'Certificate trusted. Testing again…';

  @override
  String get keyTitle => 'API key';

  @override
  String get keyGuideTitle => 'How to get a key';

  @override
  String get keyGuideSteps =>
      'In Sure, open Settings → API keys → New. Choose the scope “read_write”. Name the key after this phone, for example “Pixel – Mum”. Copy the key and paste it here. Sure shows a key only once.';

  @override
  String get keyFieldLabel => 'API key';

  @override
  String get keyShow => 'Show key';

  @override
  String get keyHide => 'Hide key';

  @override
  String get keyConnect => 'Connect';

  @override
  String get keyChecking => 'Checking the key…';

  @override
  String keyConnectedSnack(String family) {
    return 'Connected to $family';
  }

  @override
  String get keyErrorFormat =>
      'This does not look like a key. Check that you copied all of it, with no spaces or line breaks inside.';

  @override
  String get keyErrorOffline =>
      'The server is not reachable right now. Connect to your home Wi-Fi and try again. The key was not saved.';

  @override
  String get keyErrorInsecureAddress =>
      'Only an old http:// address is saved, which is no longer used. Go back, add the https:// address and try again. The key was not saved.';

  @override
  String get keyErrorCertificate =>
      'The server\'s certificate is not trusted yet, so nothing was sent. Go back, tap “Test” next to the address and trust the certificate first. The key was not saved.';

  @override
  String get keyErrorRejected =>
      'Sure does not accept this key. It may be wrong or revoked. The key was not saved.';

  @override
  String get keyErrorForbidden =>
      'Sure refused this key. Check that it is active and has the scope “read_write”. The key was not saved.';

  @override
  String get keyErrorRateLimited =>
      'The server is busy. Try again in a few minutes.';

  @override
  String get keyErrorServer =>
      'The server answered, but not the way Sure does. Check the address. The key was not saved.';

  @override
  String get differentFamilyTitle => 'A different Sure family';

  @override
  String get differentFamilyBody =>
      'This key belongs to a different Sure family than the one this phone was connected to before. Only continue if you really changed servers.';

  @override
  String get differentFamilyContinue => 'Continue anyway';

  @override
  String get differentFamilyLoginBody =>
      'This login belongs to a different Sure family than the one this phone was connected to before. Only continue if you really changed servers.';

  @override
  String get keyUseLoginInstead => 'Sign in with email and password instead';

  @override
  String get signInTitle => 'Email and password';

  @override
  String get signInWarningTitle => 'An API key is the safer way';

  @override
  String get signInWarning =>
      'With an API key you can switch off just this phone in Sure (Settings → API keys). A login with email and password cannot be switched off for one phone: Sure 0.7.6 has no page for it, and the only way to end it is to deactivate your whole Sure user. Use this only if you cannot make an API key.';

  @override
  String get signInPrivacy =>
      'The app does not store your email or password. It keeps only the login the server returns, in the phone\'s protected storage.';

  @override
  String get signInEmail => 'Email';

  @override
  String get signInPassword => 'Password';

  @override
  String get signInShowPassword => 'Show password';

  @override
  String get signInHidePassword => 'Hide password';

  @override
  String get signInCodeTitle => 'Second step';

  @override
  String get signInCodeHelp =>
      'Your account asks for a code. Open your authenticator app and type the current 6-digit code.';

  @override
  String get signInCode => 'Code';

  @override
  String get signInButton => 'Sign in';

  @override
  String get signInChecking => 'Signing in…';

  @override
  String get signInChangeDetails => 'Change email or password';

  @override
  String get signInErrorFormat => 'Enter your email and your password.';

  @override
  String get signInErrorCredentials =>
      'Sure does not accept this email and password. Nothing was saved.';

  @override
  String get signInErrorCode =>
      'Sure does not accept this code. Codes change every 30 seconds, so type the current one. Nothing was saved.';

  @override
  String get signInErrorDisabled =>
      'This server does not allow email and password logins. Use an API key instead.';

  @override
  String get signInErrorOffline =>
      'The server is not reachable right now. Connect to your home Wi-Fi and try again. Nothing was saved.';

  @override
  String get signInErrorInsecureAddress =>
      'Only an old http:// address is saved, which is no longer used. Go back and add the https:// address. Nothing was sent.';

  @override
  String get signInErrorCertificate =>
      'The server\'s certificate is not trusted yet, so nothing was sent. Go back, tap “Test” next to the address and trust the certificate first.';

  @override
  String get signInErrorRateLimited =>
      'The server is busy. Try again in a few minutes.';

  @override
  String get signInErrorServer =>
      'The server answered, but not the way Sure does. Check the address. Nothing was saved.';

  @override
  String get homeSettingsTooltip => 'Settings';

  @override
  String get homeChecking => 'Checking the connection…';

  @override
  String get homeCheckAgain => 'Check again';

  @override
  String get homeConnected => 'Connected';

  @override
  String get homeOnline => 'Online';

  @override
  String homeStatusUpdated(String state, String when) {
    return '$state, updated $when';
  }

  @override
  String homeStatusShort(String state, String when) {
    return '$state · $when';
  }

  @override
  String homeStatusShortPending(String state, int count) {
    return '$state · $count pending';
  }

  @override
  String get homeStatusShortChecking => 'Checking…';

  @override
  String get homeStatusShortKey => 'Key problem';

  @override
  String get homeStatusShortLogin => 'Login problem';

  @override
  String get homeStatusShortBusy => 'Server busy';

  @override
  String get homeStatusShortFamily => 'Wrong family';

  @override
  String get homeStatusShortCertificate => 'Certificate problem';

  @override
  String get homeStatusShortHttps => 'Needs https://';

  @override
  String get homeStatusShortServer => 'Server problem';

  @override
  String homeStatusPending(int count) {
    return '$count pending';
  }

  @override
  String homeStatusWithPending(String status, String pending) {
    return '$status, $pending';
  }

  @override
  String get homeStatusOpenHint => 'Shows the connection details';

  @override
  String get homeStatusCloseHint => 'Hides the connection details';

  @override
  String homeFamily(String name) {
    return 'Family: $name';
  }

  @override
  String homeVia(String kind) {
    return 'Using your $kind';
  }

  @override
  String get homeViaOwnCertificate => 'home server';

  @override
  String get homeViaSecure => 'secure address';

  @override
  String homeLastChecked(String time) {
    return 'Last checked at $time';
  }

  @override
  String get homeOffline => 'Offline';

  @override
  String get homeOfflineBody =>
      'The server is not reachable right now. The app keeps working without a connection.';

  @override
  String get homeKeyRejected => 'Your key no longer works';

  @override
  String get homeKeyRejectedBody =>
      'Sure no longer accepts the key. Enter a new one. Nothing on this phone was deleted.';

  @override
  String get homeKeyEnterNew => 'Enter a new key';

  @override
  String get homeLoginRejected => 'Your login no longer works';

  @override
  String get homeLoginRejectedBody =>
      'Sure no longer accepts the login. Sign in again. Nothing on this phone was deleted.';

  @override
  String get homeLoginForbidden => 'The server refused this login';

  @override
  String get homeLoginForbiddenBody =>
      'Sign in again. If it is refused again, check in Sure that your user is still active.';

  @override
  String get homeForbidden => 'The server refused this key';

  @override
  String get homeForbiddenBody =>
      'Check that the key is active and has the scope “read_write”.';

  @override
  String get homeRateLimited => 'The server is busy';

  @override
  String get homeRateLimitedBody =>
      'Too many requests. Try again in a few minutes.';

  @override
  String get homeWrongFamily => 'A different Sure family answered';

  @override
  String get homeWrongFamilyBody =>
      'This address points to a different Sure family than the one this phone was connected to. Check your server addresses. Your key was not changed.';

  @override
  String get homeServerAddresses => 'Server addresses';

  @override
  String get homeCertificateProblem => 'Server certificate not trusted';

  @override
  String get homeCertificateProblemBody =>
      'The server showed a certificate the app does not trust (a new one, or a changed one). Nothing was sent. Open the server addresses and tap “Test” to check it.';

  @override
  String get homeCertificateChangedBody =>
      'The server\'s certificate has changed since you trusted it. Nothing was sent. If you did not make a new certificate, someone may be pretending to be your server. Open the server addresses and tap “Test” to check it.';

  @override
  String get queueProblemCertificate =>
      'The server\'s certificate is not trusted. Nothing was sent.';

  @override
  String get homeInsecureAddress => 'Your server address needs https://';

  @override
  String get homeInsecureAddressBody =>
      'Unencrypted http:// addresses are no longer used, so nothing was sent. Open the server addresses, add your server\'s https:// address and remove the old one.';

  @override
  String get queueProblemInsecureAddress =>
      'Only an old http:// address is saved. Add the https:// address.';

  @override
  String get homeServerProblem => 'The server did not answer as expected';

  @override
  String get homeServerProblemBody =>
      'Something answered, but it does not behave like Sure. Check your server addresses.';

  @override
  String get homeAccountsHeading => 'Accounts';

  @override
  String get homeChooseAccounts => 'Choose accounts';

  @override
  String get homeNoAccountsChosen => 'No accounts chosen yet';

  @override
  String get homeNoAccountsChosenBody =>
      'Choose the accounts you want to see on this screen.';

  @override
  String get homeNoAccountsOnHome => 'No accounts on the home screen';

  @override
  String get homeNoAccountsOnHomeBody =>
      'Under Choose accounts, switch on “On the home screen” for an account to list it here.';

  @override
  String get homeNoAccountsLoaded => 'No accounts downloaded yet';

  @override
  String get homeNoAccountsLoadedBody =>
      'Accounts are downloaded when the app is connected to your server. Pull down to try again.';

  @override
  String get homeAccountGone =>
      'Not found on the server any more. The balance is the last one the app knew.';

  @override
  String get homeTotal => 'Total';

  @override
  String homeBalancesUpdated(String when) {
    return 'Balances updated $when';
  }

  @override
  String get homeBalancesNotUpdated => 'Balances have not been downloaded yet';

  @override
  String get accountsTitle => 'Choose accounts';

  @override
  String get accountsAddedHeading => 'Your accounts';

  @override
  String get accountsAddedIntro =>
      'You can add transactions and transfers to these accounts. The switch decides whether an account is also listed on the home screen.';

  @override
  String get accountsOnHome => 'On the home screen';

  @override
  String accountsOnHomeFor(String name) {
    return '$name on the home screen';
  }

  @override
  String get accountsAddedEmpty => 'None yet. Tap an account below to add it.';

  @override
  String get accountsOtherHeading => 'Other accounts on your Sure server';

  @override
  String get accountsOtherEmpty => 'No other accounts to choose from.';

  @override
  String get accountsNoneLoadedTitle => 'No accounts downloaded yet';

  @override
  String get accountsNoneLoadedBody =>
      'The app needs a connection to your server to download your accounts.';

  @override
  String get accountsDownload => 'Download accounts';

  @override
  String get accountsHiddenNote =>
      'Investment, crypto, loan and other liability accounts are not offered.';

  @override
  String accountsAdd(String name) {
    return 'Add $name to the app';
  }

  @override
  String get accountsRemoveConfirmTitle => 'Remove this account from the app?';

  @override
  String get accountsRemoveConfirmBody =>
      'New transactions cannot be added to it any more, and it leaves the home screen. Nothing is deleted on Sure, and you can add it again below.';

  @override
  String get accountsRemoveConfirm => 'Remove';

  @override
  String accountsRemove(String name) {
    return 'Remove $name from the app';
  }

  @override
  String get commonDragHandle => 'Drag to change the order';

  @override
  String get accountsGone => 'Not found on the server any more';

  @override
  String accountsSubtitle(String currency, String kind) {
    return '$currency · $kind';
  }

  @override
  String get accountKindDepository => 'Cash or bank account';

  @override
  String get accountKindOtherAsset => 'Other asset';

  @override
  String get accountKindProperty => 'Property';

  @override
  String get accountKindVehicle => 'Vehicle';

  @override
  String get storageErrorTitle => 'The phone\'s secure storage cannot be read';

  @override
  String get storageErrorBody =>
      'Nothing was deleted. Try again. If it keeps failing, restart the phone.';

  @override
  String get databaseErrorTitle => 'The app\'s database cannot be opened';

  @override
  String get databaseErrorBody =>
      'Nothing was deleted. Try again. If it keeps failing, restart the phone. As a last resort, clear this app\'s storage in the Android settings. That removes everything the app keeps on this phone, including the key.';

  @override
  String get connectionTitle => 'Server and key';

  @override
  String get connectionKeySection => 'API key';

  @override
  String get connectionKeyStored => 'A key is stored on this phone.';

  @override
  String get connectionLoginSection => 'Email and password login';

  @override
  String get connectionLoginStored =>
      'This phone is signed in with email and password. The app keeps only the login the server gave it, not your password.';

  @override
  String get connectionLoginNote =>
      'Sure 0.7.6 cannot end this login for one phone; signing out here only removes it from this phone. An API key is the safer way.';

  @override
  String get connectionRefreshLogin => 'Refresh login';

  @override
  String get connectionRefreshDone => 'Login renewed.';

  @override
  String get connectionRefreshRejected =>
      'The server no longer accepts this login. Sign in again.';

  @override
  String get connectionRefreshOffline =>
      'The server is not reachable right now. Nothing was changed.';

  @override
  String get connectionSignInAgain => 'Sign in again';

  @override
  String get connectionUseKeyInstead => 'Use an API key instead';

  @override
  String get connectionSignOut => 'Sign out';

  @override
  String get connectionSignOutTitle => 'Sign out on this phone?';

  @override
  String get connectionSignOutBody =>
      'The app will ask you to sign in or enter a key again. Your server addresses stay. Nothing else is deleted. The login itself stays valid on the server until it expires (up to 30 days); Sure 0.7.6 cannot end it for this phone alone.';

  @override
  String get connectionKeyReplace => 'Replace key';

  @override
  String get connectionKeyRemove => 'Remove key';

  @override
  String get connectionKeyRemoveTitle => 'Remove the key from this phone?';

  @override
  String get connectionKeyRemoveBody =>
      'The app will ask for a key again. Your server addresses stay. Nothing else is deleted.';

  @override
  String get homeNewEntry => 'New transaction';

  @override
  String homeAddToAccount(String name) {
    return 'New transaction for $name';
  }

  @override
  String queueWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions are waiting to be sent to Sure',
      one: '1 transaction is waiting to be sent to Sure',
    );
    return '$_temp0';
  }

  @override
  String queueNeedsAttention(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions need your attention',
      one: '1 transaction needs your attention',
    );
    return '$_temp0';
  }

  @override
  String queueUnsyncedFor(String duration) {
    return 'Oldest transaction: unsynced for $duration';
  }

  @override
  String get queueSending => 'Sending…';

  @override
  String get queueSafe =>
      'Nothing is lost. The transactions are kept on this phone and sent as soon as the server can be reached.';

  @override
  String get queueProblemOffline => 'The server cannot be reached right now.';

  @override
  String get queueProblemKey =>
      'Your key does not work, so nothing can be sent.';

  @override
  String get queueProblemLogin =>
      'Your login does not work, so nothing can be sent.';

  @override
  String get queueProblemServer =>
      'The server is not answering the way Sure does.';

  @override
  String get queueProblemLastTry =>
      'The last try did not work. Open the list to see why.';

  @override
  String get queueShowList => 'Show list';

  @override
  String get queueTryNow => 'Try now';

  @override
  String get durationLessThanMinute => 'less than 1 min';

  @override
  String durationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String durationDaysHours(int days, int hours) {
    return '$days d $hours h';
  }

  @override
  String homeAccountWaiting(String amount) {
    return '$amount waiting on this phone';
  }

  @override
  String get waitingTitle => 'Waiting and problems';

  @override
  String get waitingEmpty => 'Nothing is waiting';

  @override
  String get waitingEmptyBody =>
      'Every transaction you saved is on the server.';

  @override
  String get waitingIntro =>
      'These transactions and changes are saved on this phone but the server does not have them (yet). Nothing here is ever deleted by the app.';

  @override
  String get waitingTryNow => 'Try sending now';

  @override
  String get waitingSending => 'Sending…';

  @override
  String get waitingTryAgain => 'Try this transaction again';

  @override
  String waitingUnsyncedFor(String duration) {
    return 'Unsynced for $duration';
  }

  @override
  String get waitingUnknownAccount => 'Unknown account';

  @override
  String get waitingUnknownCategory => 'Unknown category';

  @override
  String get entryStatusWaiting => 'Waiting to be sent.';

  @override
  String get entryStatusOffline =>
      'Not sent: the server could not be reached. It is sent when it can be.';

  @override
  String get entryStatusUnclear =>
      'A request went out, but no answer came back, so the app does not know if it arrived. Sending it again is safe: Sure recognises it and does not create it twice.';

  @override
  String entryStatusServerError(int count) {
    return 'Sure reported an error, so the app does not know if it arrived. It will try again (tried $count of 3).';
  }

  @override
  String get entryStatusServerErrorStopped =>
      'Sure kept reporting an error, so the app stopped trying. Check that this account is shared with your Sure user with full control, then try this transaction again.';

  @override
  String get entryStatusKey =>
      'Not sent: your key does not work. Enter a new key on the home screen. The transaction stays here.';

  @override
  String get entryStatusLogin =>
      'Not sent: your login does not work. Sign in again from the home screen. The transaction stays here.';

  @override
  String get entryStatusBusy => 'Not sent: the server is busy.';

  @override
  String get entryStatusWrongFamily =>
      'Not sent: this address belongs to a different Sure family.';

  @override
  String get entryStatusServerProblem =>
      'Not sent: the server did not answer the way Sure does.';

  @override
  String get entryStatusDiffers =>
      'Sure has this transaction, but with different values than you typed. It is kept as it is until you can decide what to do.';

  @override
  String get entryStatusAccountGone =>
      'The account of this transaction no longer exists on the server, so it is not sent.';

  @override
  String get entryStatusCategoryGone =>
      'The category of this transaction no longer exists on the server, so it is not sent.';

  @override
  String entryStatusRefused(String code) {
    return 'Sure rejected this transaction ($code). It is kept here.';
  }

  @override
  String get entryTitle => 'New transaction';

  @override
  String get entryTypeExpense => 'Expense';

  @override
  String get entryTypeIncome => 'Income';

  @override
  String get entryTypeTransfer => 'Transfer';

  @override
  String get entryTransferEditTitle => 'Edit transfer';

  @override
  String get entryTransferFromLabel => 'From account';

  @override
  String get entryTransferToLabel => 'To account';

  @override
  String get entryTransferToChoose => 'Choose the account the money goes to';

  @override
  String get entryTransferToRequired => 'Choose the account the money goes to';

  @override
  String get entryTransferNoTarget =>
      'A transfer needs a second account with the same currency. Add more accounts under Choose accounts first.';

  @override
  String get entryTransferShort =>
      'Saved as two transactions. Confirm the pair once in the web app.';

  @override
  String get entryTransferNote =>
      'A transfer is saved as two transactions: money out of the first account and money into the second. Sure pairs them as a transfer by itself. Confirm the pair once in the web app; until then Sure\'s budgets and reports count it as an expense plus an income. Balances are right either way.';

  @override
  String get entryTransferEditNote =>
      'Changing a transfer replaces both of its transactions in Sure: the old ones are deleted and new ones are created. That is done when the server can be reached.';

  @override
  String entryTransferTitle(String from, String to) {
    return 'Transfer: $from → $to';
  }

  @override
  String entryTransferSemantics(String from, String to) {
    return 'Transfer from $from to $to';
  }

  @override
  String get entryTransferDeleteConfirmTitle => 'Delete this transfer?';

  @override
  String get entryTransferDeleteConfirmOnServer =>
      'Both transactions of the transfer are removed from this phone now, and from Sure as soon as the server can be reached.';

  @override
  String get resolveTransferHalfNote =>
      'This transaction is one half of a transfer. The other half waits until this one is settled, so the two never end up different.';

  @override
  String get resolveTransferDelete => 'Delete the transfer';

  @override
  String get resolveTransferDeleteHint =>
      'Deletes both halves of the transfer.';

  @override
  String get entryTransferOneHalfTitle => 'Only half of a transfer';

  @override
  String get entryTransferOneHalfBody =>
      'Only one of the two transactions of this transfer is left on this phone (the other one was deleted). It cannot be changed here, only deleted.';

  @override
  String get entryAmountLabel => 'Amount';

  @override
  String get entryAccountSplitAdd => 'Split between accounts';

  @override
  String get entryAccountSplitTotal => 'Total amount';

  @override
  String get entryAccountSplitNeedAccounts =>
      'Choose an account for every part.';

  @override
  String get entryAccountSplitNote =>
      'One transaction is made per account, with the same date, category, merchant, tags and description. Later each one is changed or deleted on its own. Only accounts in the same currency can share a split. Splitting by category is off while the accounts are split.';

  @override
  String get entryAccountSplitBlocked =>
      'Splitting by account is off while the categories are split.';

  @override
  String get entryAmountErrorEmpty => 'Enter an amount.';

  @override
  String get entryAmountErrorFormat =>
      'Enter the amount with digits and at most one comma or dot, for example 12,50. No thousands separators.';

  @override
  String entryAmountErrorDecimals(String currency, int digits) {
    String _temp0 = intl.Intl.pluralLogic(
      digits,
      locale: localeName,
      other: '$digits decimals',
      one: '1 decimal',
      zero: 'no decimals',
    );
    return '$currency has $_temp0.';
  }

  @override
  String get entryAmountErrorZero => 'The amount must be more than zero.';

  @override
  String get entryAmountErrorBig => 'This amount is too large.';

  @override
  String get entryAccountLabel => 'Account';

  @override
  String get entryNoAccountsTitle => 'Choose your accounts first';

  @override
  String get entryNoAccountsBody =>
      'Transactions are added to one of the accounts you added under Choose accounts.';

  @override
  String get entryCategoryLabel => 'Category';

  @override
  String get entryCategoryChoose => 'Choose a category';

  @override
  String entryBudgetLeft(String amount, String category) {
    return '$amount left in $category';
  }

  @override
  String entryBudgetOver(String amount, String category) {
    return '$amount over budget in $category';
  }

  @override
  String get entryCategoryRequired => 'Choose a category.';

  @override
  String get entrySplitButton => 'Split between categories';

  @override
  String get entrySplitAdd => 'Add a part';

  @override
  String get entrySplitRemove => 'Remove this part';

  @override
  String entrySplitAmountLabel(int number) {
    return 'Part $number';
  }

  @override
  String get entrySplitCategoryChoose => 'Category';

  @override
  String entrySplitLeft(String amount) {
    return '$amount still to assign';
  }

  @override
  String entrySplitOver(String amount) {
    return '$amount too much';
  }

  @override
  String get entrySplitFits => 'The parts add up to the total.';

  @override
  String get entrySplitNeedTotal => 'Enter the total amount above first.';

  @override
  String get entrySplitNeedAmounts => 'Enter an amount for every part.';

  @override
  String get entrySplitNeedCategories => 'Choose a category for every part.';

  @override
  String entrySplitSumError(String parts, String total) {
    return 'The parts add up to $parts, but the total is $total.';
  }

  @override
  String get entryNoCategoriesTitle => 'No categories downloaded yet';

  @override
  String get entryNoCategoriesBody =>
      'Categories are downloaded when the app is connected to your server. Go back, pull down on the home screen and try again.';

  @override
  String get entryDateLabel => 'Date';

  @override
  String get entryDateToday => 'Today';

  @override
  String get entryDateYesterday => 'Yesterday';

  @override
  String get entryDatePick => 'Pick a date';

  @override
  String get entryNoteLabel => 'Description (optional)';

  @override
  String get entryNoteHelper =>
      'If you leave this empty, the category name is used.';

  @override
  String get entryNoteHelperTransfer =>
      'If you leave this empty, the transactions are named \"Transfer to …\" and \"Transfer from …\".';

  @override
  String get entrySave => 'Save';

  @override
  String get entrySaving => 'Saving…';

  @override
  String get entrySaveError =>
      'The transaction could not be saved on this phone. Nothing was changed. Try again.';

  @override
  String get categoryPickerTitle => 'Choose a category';

  @override
  String get categoryPickerSelected => 'Selected';

  @override
  String get entrySavedSending => 'Saved on this phone. Sending to Sure…';

  @override
  String get entrySent => 'Saved and sent to Sure ✓';

  @override
  String get entryResultSaved => 'Saved on this phone.';

  @override
  String get entryResultOffline =>
      'Saved on this phone. The server is not reachable, so it was not sent.';

  @override
  String get entryResultKey =>
      'Saved on this phone. Not sent: the key does not work. See the home screen.';

  @override
  String get entryResultLogin =>
      'Saved on this phone. Not sent: the login does not work. See the home screen.';

  @override
  String get entryResultWrongFamily =>
      'Saved on this phone. Not sent: this address belongs to a different Sure family.';

  @override
  String get entryResultBusy =>
      'Saved on this phone. Not sent: the server is busy. Try again in a few minutes.';

  @override
  String get entryResultServer =>
      'Saved on this phone. Not sent: the server did not answer the way Sure does.';

  @override
  String get entryResultServerError =>
      'Saved on this phone. Sure reported an error, so the app does not know if it arrived. Check that this account is shared with your Sure user with full control.';

  @override
  String get entryResultUncertain =>
      'Saved on this phone. The server did not answer, so the app does not know if it arrived.';

  @override
  String entryResultRefused(String code) {
    return 'Saved on this phone, but Sure rejected it ($code). The transaction is kept and needs your attention.';
  }

  @override
  String get entryResultGone =>
      'Saved on this phone. It cannot be sent: its account, category, tag or merchant no longer exists on the server. It needs your attention.';

  @override
  String get entryResultDiffers =>
      'Saved on this phone. Sure has it, but with different values. The transaction is kept and needs your attention.';

  @override
  String get historyTitle => 'Transactions';

  @override
  String historyOpenBody(String from, String to) {
    return '$from to $to';
  }

  @override
  String get historySearchHint => 'Search transactions';

  @override
  String get historySearchClear => 'Clear search';

  @override
  String get historyFilterButton => 'Filters';

  @override
  String historyFilterButtonCount(int count) {
    return 'Filters, $count on';
  }

  @override
  String get historySortButton => 'Sort';

  @override
  String get historySortNewest => 'Date, newest first';

  @override
  String get historySortOldest => 'Date, oldest first';

  @override
  String get historySortLargest => 'Amount, largest first';

  @override
  String get historySortSmallest => 'Amount, smallest first';

  @override
  String get historyFilterTitle => 'Filters';

  @override
  String get historyFilterReset => 'Reset';

  @override
  String get historyFilterShow => 'Show transactions';

  @override
  String get historyFilterNote =>
      'Filters look at the months this screen has loaded. Use \"Load one older month\" to search further back.';

  @override
  String get historyFilterAccounts => 'Accounts';

  @override
  String get historyFilterCategories => 'Categories';

  @override
  String get historyFilterMerchants => 'Merchants';

  @override
  String get historyFilterTags => 'Tags';

  @override
  String historyFilterSelected(int count) {
    return '$count selected';
  }

  @override
  String get historyFilterNothingToChoose => 'Nothing to choose from yet';

  @override
  String get historyFilterType => 'Type';

  @override
  String get historyFilterTypeAll => 'All';

  @override
  String get historyFilterTypeExpense => 'Expense';

  @override
  String get historyFilterTypeIncome => 'Income';

  @override
  String get historyFilterTypeTransfer => 'Transfer';

  @override
  String get historyFilterPeriod => 'Period';

  @override
  String get historyPeriodAny => 'Any date';

  @override
  String get historyPeriodLast7 => 'Last 7 days';

  @override
  String get historyPeriodLast30 => 'Last 30 days';

  @override
  String get historyPeriodThis => 'This month';

  @override
  String get historyPeriodLast => 'Last month';

  @override
  String get historyPeriodCustom => 'Choose dates';

  @override
  String get historyPeriodFrom => 'From';

  @override
  String get historyPeriodTo => 'To';

  @override
  String get historyPeriodNotSet => 'Not set';

  @override
  String get historyPeriodClearDate => 'Clear this date';

  @override
  String get historyFilterAmount => 'Amount';

  @override
  String get historyFilterAmountMin => 'At least';

  @override
  String get historyFilterAmountMax => 'At most';

  @override
  String get historyFilterAmountProblem => 'Not an amount';

  @override
  String get historyFilterAmountRange =>
      'The first amount is larger than the second';

  @override
  String historyChipAccounts(int count) {
    return 'Accounts: $count';
  }

  @override
  String historyChipCategories(int count) {
    return 'Categories: $count';
  }

  @override
  String historyChipMerchants(int count) {
    return 'Merchants: $count';
  }

  @override
  String historyChipTags(int count) {
    return 'Tags: $count';
  }

  @override
  String historyChipFrom(String amount) {
    return 'from $amount';
  }

  @override
  String historyChipUpTo(String amount) {
    return 'up to $amount';
  }

  @override
  String historyChipBetween(String min, String max) {
    return '$min to $max';
  }

  @override
  String historyChipRemove(String name) {
    return 'Remove filter: $name';
  }

  @override
  String get historyClearFilters => 'Clear all filters';

  @override
  String get historyNoMatch => 'No transactions match';

  @override
  String get historyNoMatchBody =>
      'Nothing in the months shown fits your filters. Change them, or load an older month.';

  @override
  String get historyEmpty => 'No transactions in this period';

  @override
  String get historyEmptyBody =>
      'Transactions you add, and transactions from the web app, appear here. Pull down to download them.';

  @override
  String historyWaitingTag(String duration) {
    return 'Waiting · unsynced for $duration';
  }

  @override
  String get historyAttentionTag => 'Needs your attention';

  @override
  String historyDayHeading(String day, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions',
      one: '1 transaction',
    );
    return '$day, $_temp0';
  }

  @override
  String historyDayTotal(String amounts) {
    return 'total $amounts';
  }

  @override
  String get historyReadOnlySplitTag => 'Split · change it in the web app';

  @override
  String get historyReadOnlyTransferTag =>
      'Transfer · change it in the web app';

  @override
  String get historyReadOnlyOlderTag => 'Older month · view only';

  @override
  String get historyReadOnlyOlder =>
      'This transaction is from a month before the current one. The phone only shows older months. Change or delete it in the web app.';

  @override
  String get historyLoadOlder => 'Load one older month';

  @override
  String get historyLoadingOlder => 'Loading…';

  @override
  String get historyOlderEmpty =>
      'The server has no transactions in that month.';

  @override
  String get historyOlderOffline =>
      'The server cannot be reached. Older months need a connection.';

  @override
  String get historyOlderProblem =>
      'Could not load that month. Try again later.';

  @override
  String get historyOlderNoAccounts => 'Choose at least one account first.';

  @override
  String get historyReadOnlyTitle => 'Only shown here';

  @override
  String get historyReadOnlySplit =>
      'This transaction is split into parts. The phone only shows it. Change or delete it in the web app.';

  @override
  String get historyReadOnlyTransfer =>
      'This transaction belongs to a transfer made in the web app. The phone only shows it. Change or delete it in the web app.';

  @override
  String get entryEditTitle => 'Edit transaction';

  @override
  String get entryDelete => 'Delete';

  @override
  String get entryDeleteConfirmTitle => 'Delete this transaction?';

  @override
  String get entryDeleteConfirmNever =>
      'It was never sent to Sure, so it is simply removed from this phone.';

  @override
  String get entryDeleteConfirmOnServer =>
      'It is removed from this phone now, and from Sure as soon as the server can be reached.';

  @override
  String get entryDeleted => 'Deleted.';

  @override
  String get entryDeleteSending =>
      'Deleted on this phone. Removing it on Sure…';

  @override
  String get entryDeleteDone => 'Deleted on Sure ✓';

  @override
  String get entryDeleteWaiting =>
      'Deleted on this phone. It is removed on Sure as soon as the server can be reached.';

  @override
  String get entryDeleteDecision =>
      'Not deleted on Sure yet: the transaction was changed in the web app. Open it in “Waiting and problems” to decide.';

  @override
  String get entryDeleteProblem =>
      'Not deleted on Sure yet. “Waiting and problems” shows why.';

  @override
  String get entryNotEditable => 'This transaction cannot be changed here.';

  @override
  String get entryGoneTitle => 'This transaction is no longer here';

  @override
  String get entryGoneBody => 'It was removed. Go back to see the list.';

  @override
  String get entryMoveNote =>
      'Moving a transaction to another account deletes it in Sure and creates it again in the new account. That is done when the server can be reached.';

  @override
  String get entryFromServerNote => 'Starting from the version on the server.';

  @override
  String get resolveTitle => 'Decide';

  @override
  String get resolveConflictTitle => 'Changed in two places';

  @override
  String get resolveConflictBody =>
      'This transaction was changed in the web app after the phone last looked, and you changed it on this phone as well. Nothing was sent. Choose which version to keep.';

  @override
  String get resolveDiffersTitle => 'Sure has other values';

  @override
  String get resolveDiffersBody =>
      'Sure has this transaction, but with other values than the phone has. Nothing was changed on the server. Choose which version to keep.';

  @override
  String get resolvePhoneVersion => 'On this phone';

  @override
  String get resolveServerVersion => 'On the server';

  @override
  String get resolveNote => 'Description';

  @override
  String get resolveKeepPhone => 'Keep phone version';

  @override
  String get resolveKeepPhoneHint =>
      'Sends the values from this phone to Sure and replaces what is there.';

  @override
  String get resolveKeepServer => 'Keep server version';

  @override
  String get resolveKeepServerHint =>
      'Takes over what Sure has. The changes on this phone are dropped.';

  @override
  String get resolveEdit => 'Edit…';

  @override
  String get resolveEditHint => 'Start from the server version and change it.';

  @override
  String get resolveGoneTitle => 'Deleted in the web app';

  @override
  String get resolveGoneBody =>
      'This transaction no longer exists on the server. It was probably deleted in the web app. You changed it on this phone, so the app asks instead of guessing.';

  @override
  String get resolveRecreate => 'Re-create it';

  @override
  String get resolveRecreateHint =>
      'Creates it again in Sure as a new transaction with the values from this phone.';

  @override
  String get resolveDiscard => 'Discard';

  @override
  String get resolveDiscardHint =>
      'Removes the transaction from this phone. Nothing is sent.';

  @override
  String get resolveDiscardConfirmTitle => 'Discard this transaction?';

  @override
  String get resolveDiscardConfirmBody =>
      'It is removed from this phone. It no longer exists on the server either.';

  @override
  String get resolveDeleteConflictTitle => 'Changed in the web app';

  @override
  String get resolveDeleteConflictBody =>
      'You deleted this transaction on this phone, but it was changed in the web app after the phone last looked. Nothing was deleted on the server.';

  @override
  String get resolveDeleteAnyway => 'Delete anyway';

  @override
  String get resolveKeepIt => 'Keep it';

  @override
  String get resolveKeepItHint => 'Keeps the version from the server.';

  @override
  String get resolveAccountGoneTitle => 'The account is gone';

  @override
  String get resolveAccountGoneBody =>
      'The account of this transaction no longer exists on the server, so the transaction was not sent. Choose another account.';

  @override
  String get resolveCategoryGoneTitle => 'The category is gone';

  @override
  String get resolveCategoryGoneBody =>
      'The category of this transaction no longer exists on the server, so the transaction was not sent. Choose another category.';

  @override
  String get resolveUseAccount => 'Use this account';

  @override
  String get resolveUseCategory => 'Use this category';

  @override
  String get resolveNoAccounts =>
      'There is no other account with the same currency. Add accounts under Choose accounts first.';

  @override
  String get resolveSaved =>
      'Done. The transaction goes up as soon as the server can be reached.';

  @override
  String get resolveSavedDiscarded => 'Discarded.';

  @override
  String get resolveSavedServer => 'Kept the server version.';

  @override
  String get resolveGone => 'This transaction is no longer here.';

  @override
  String get waitingTapToChange => 'Tap to change or delete.';

  @override
  String get waitingTapToDecide => 'Tap to decide what to do.';

  @override
  String get entryStatusUpdateWaiting => 'Your change is waiting to be sent.';

  @override
  String get entryStatusDeleteWaiting =>
      'You deleted this transaction. The delete is waiting to be sent.';

  @override
  String get entryStatusConflict =>
      'Changed in the web app and on this phone. Nothing was sent.';

  @override
  String get entryStatusGoneOnServer =>
      'Deleted in the web app, but you changed it on this phone.';

  @override
  String get entryStatusDeleteConflict =>
      'You deleted it here, but it was changed in the web app. Nothing was deleted on the server.';

  @override
  String get entryStatusReadOnly => 'Only shown here.';

  @override
  String get homeRecentHeading => 'Recent transactions';

  @override
  String get homeRecentSeeAll => 'See all';

  @override
  String get homeRecentEmpty =>
      'No transactions yet in the accounts listed here.';

  @override
  String get entryResultConflict =>
      'Saved on this phone. This transaction was also changed or deleted in the web app, so nothing was sent. It needs your attention.';

  @override
  String get entryStatusDeleteRejected =>
      'Sure refused to delete this transaction. It is kept here until you try again.';

  @override
  String get entryStatusSplitRefused =>
      'Sure would not split this transaction (it may be pending or a transfer there). Open it and take the split away, or split it in the web app.';

  @override
  String get entryStatusSplitDiffers =>
      'Sure already has a split of this transaction with other parts. Open it and take the split away, or look at it in the web app.';

  @override
  String get categoryPickerOrder => 'Order';

  @override
  String get categorySortUse => 'Most used first';

  @override
  String get categorySortName => 'By name';

  @override
  String get categoryPickerNoUse =>
      'Used in the last 90 days, counted on this phone.';

  @override
  String get entryMerchantLabel => 'Merchant (optional)';

  @override
  String get entryMerchantChoose => 'Choose a merchant';

  @override
  String get entryMerchantUnknown => 'Another merchant';

  @override
  String entryMerchantNewMark(String name) {
    return '$name (new)';
  }

  @override
  String entryMerchantSuggestion(String original) {
    return 'Suggested from the notification, which said “$original”. Tap one to choose:';
  }

  @override
  String entryMerchantUseOriginal(String name) {
    return 'Use “$name” (new)';
  }

  @override
  String entrySimilarTitle(String date) {
    return 'Like your transaction of $date:';
  }

  @override
  String get entrySimilarUse => 'Use these';

  @override
  String get entrySimilarDismiss => 'Not now';

  @override
  String entryDeletedMark(String name) {
    return '$name (deleted)';
  }

  @override
  String get merchantPickerTitle => 'Choose a merchant';

  @override
  String get merchantPickerSearch => 'Search, or type a new name';

  @override
  String merchantPickerNew(String name) {
    return 'Add “$name” as a new merchant';
  }

  @override
  String get merchantPickerNewHint =>
      'It is created on the server when the transaction is sent.';

  @override
  String get merchantPickerNone => 'No merchant';

  @override
  String get merchantPickerCannotClear =>
      'A merchant that is already on the server can be replaced, but not removed (Sure does not allow it).';

  @override
  String get merchantPickerEmpty =>
      'There are no merchants yet. Type a name to add one.';

  @override
  String get entryTagsLabel => 'Tags (optional)';

  @override
  String get entryTagsChoose => 'Choose tags';

  @override
  String get entryTagUnknown => 'Another tag';

  @override
  String get tagPickerTitle => 'Choose tags';

  @override
  String get tagPickerEmpty =>
      'There are no tags yet. Type a name above to create one.';

  @override
  String get tagPickerSearch => 'Find or create a tag';

  @override
  String tagPickerCreate(String name) {
    return 'Create the tag “$name”';
  }

  @override
  String get tagPickerCreateHint =>
      'It is made on the server with the next sync, so this works offline too.';

  @override
  String get tagPickerNoMatch => 'No tag has this name.';

  @override
  String entryTagNewMark(String name) {
    return '$name (new)';
  }

  @override
  String get tagPickerDone => 'Done';

  @override
  String get entryNoteSuggestions => 'Earlier descriptions';

  @override
  String get entryQuickCategories => 'Most used categories';

  @override
  String get entryStatusTagGone =>
      'A tag of this transaction no longer exists on the server, so it is not sent.';

  @override
  String get entryStatusMerchantGone =>
      'The merchant of this transaction no longer exists on the server, so it is not sent.';

  @override
  String get entryStatusMerchantRejected =>
      'Sure did not accept the new merchant of this transaction, so it is not sent.';

  @override
  String get entryStatusMerchantUnavailable =>
      'The new merchant could not be created yet. It is tried again with the next sync.';

  @override
  String get entryStatusTagRejected =>
      'Sure did not accept a new tag of this transaction, so it is not sent.';

  @override
  String get entryStatusTagUnavailable =>
      'A new tag could not be created yet. It is tried again with the next sync.';

  @override
  String get resolveTagRejectedTitle => 'A new tag was not accepted';

  @override
  String get resolveTagRejectedBody =>
      'Sure did not accept a new tag of this transaction, so the transaction was not sent. Send it without the new tags, or edit the transaction.';

  @override
  String get resolveRemoveNewTags => 'Remove the new tags';

  @override
  String get resolveTagGoneTitle => 'A tag is gone';

  @override
  String get resolveTagGoneBody =>
      'A tag of this transaction no longer exists on the server, so the transaction was not sent. Remove the missing tag, or edit the transaction.';

  @override
  String get resolveRemoveTags => 'Remove the missing tags';

  @override
  String get resolveMerchantGoneTitle => 'The merchant is gone';

  @override
  String get resolveMerchantGoneBody =>
      'The merchant of this transaction no longer exists on the server, so the transaction was not sent. Choose another merchant.';

  @override
  String get resolveMerchantRejectedTitle =>
      'The new merchant was not accepted';

  @override
  String get resolveMerchantRejectedBody =>
      'Sure did not accept the new merchant of this transaction, so the transaction was not sent. Choose another merchant, or send it without one.';

  @override
  String get resolveUseMerchant => 'Use this merchant';

  @override
  String get resolveNoMerchant => 'Send without a merchant';

  @override
  String get shortcutsHeading => 'Shortcuts';

  @override
  String get shortcutsManage => 'Manage';

  @override
  String get shortcutsEmpty =>
      'A shortcut is a button for a place you go often, or a transfer you make often. It fills in the account, category, merchant, description and tags for you, and the amount too if you want, so you only type what is left.';

  @override
  String get shortcutsAddFirst => 'Create a shortcut';

  @override
  String get shortcutsTitle => 'Shortcuts';

  @override
  String get shortcutsIntro =>
      'Tap a shortcut on the home screen to open the transaction form already filled in. Drag the handle to change the order.';

  @override
  String get shortcutsNone => 'You have no shortcuts yet.';

  @override
  String get shortcutsAdd => 'New shortcut';

  @override
  String get widgetSettingsTitle => 'Widget';

  @override
  String get widgetSettingsPreview => 'How the widget will look';

  @override
  String get widgetSettingsFits => 'Everything fits at the widget\'s size.';

  @override
  String widgetSettingsHidden(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count things do not fit',
      one: '1 thing does not fit',
    );
    return '$_temp0 at the widget\'s size. Untick something, or make the widget bigger on the home screen.';
  }

  @override
  String get widgetSettingsNoData =>
      'Open Sure Companion once, so the widget knows your accounts and shortcuts.';

  @override
  String get widgetSettingsBalances => 'Balances';

  @override
  String get widgetSettingsLocked =>
      'The app lock is on, so widgets do not show balances.';

  @override
  String get widgetSettingsNoAccounts =>
      'No accounts on the app\'s home screen yet.';

  @override
  String get widgetSettingsTotal => 'Show one total';

  @override
  String get widgetSettingsTotalCurrencies =>
      'Only for accounts in the same currency';

  @override
  String get widgetSettingsButtons => 'Buttons';

  @override
  String get widgetSettingsNew => 'New transaction';

  @override
  String get widgetSettingsDrafts => 'Drafts';

  @override
  String get widgetSettingsShortcut => 'Shortcut';

  @override
  String get widgetSettingsNoShortcuts =>
      'Shortcuts you save in the app can be added here too.';

  @override
  String get widgetSettingsNames => 'Names under the buttons';

  @override
  String get widgetSettingsEmpty => 'Choose at least one balance or button.';

  @override
  String get widgetSettingsFailed => 'Could not save. Try again.';

  @override
  String get widgetShortcutGone =>
      'This widget points at a shortcut that was deleted. Open the widget\'s settings to choose another: press and hold it on the home screen.';

  @override
  String get widgetAccountGone =>
      'This widget shows an account that is no longer on the home screen. Open the widget\'s settings to choose others: press and hold it on the home screen.';

  @override
  String get shortcutsProblemMark => 'Needs your attention';

  @override
  String shortcutUseTooltip(String label) {
    return '$label: new transaction';
  }

  @override
  String get shortcutProblemAccount =>
      'Its account is gone from the server, or it was removed from your accounts in the app.';

  @override
  String get shortcutProblemToAccount =>
      'The account it moves money to is gone from the server, or it was removed from your accounts in the app.';

  @override
  String get shortcutProblemCategory =>
      'Its category was deleted on the server.';

  @override
  String get shortcutProblemMerchant =>
      'Its merchant was deleted on the server.';

  @override
  String shortcutProblemTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count of its tags were deleted on the server.',
      one: 'One of its tags was deleted on the server.',
    );
    return '$_temp0';
  }

  @override
  String get shortcutProblemTitle => 'This shortcut needs a change';

  @override
  String get shortcutProblemFix => 'Choose a replacement';

  @override
  String get shortcutProblemUseAnyway => 'Use it without the missing parts';

  @override
  String shortcutSummaryTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tags',
      one: '1 tag',
    );
    return '$_temp0';
  }

  @override
  String shortcutSummaryTransfer(String from, String to) {
    return '$from → $to';
  }

  @override
  String get shortcutSummaryNothing =>
      'Nothing is filled in. Open it to choose what it fills in.';

  @override
  String get shortcutNewTitle => 'New shortcut';

  @override
  String get shortcutEditTitle => 'Edit shortcut';

  @override
  String get shortcutLabelLabel => 'Name of the button';

  @override
  String shortcutLabelHelper(int max) {
    return 'For example the shop or the place. At most $max characters.';
  }

  @override
  String get shortcutLabelRequired => 'Give the shortcut a name.';

  @override
  String get shortcutFillsIn => 'What it fills in (all optional)';

  @override
  String get shortcutFillsInTransfer => 'What it fills in';

  @override
  String get shortcutAccountAny => 'The account I used last';

  @override
  String get shortcutAccountLabel => 'Account';

  @override
  String get shortcutCategoryLabel => 'Category';

  @override
  String get shortcutCategoryChoose => 'Choose a category';

  @override
  String get shortcutMerchantLabel => 'Merchant';

  @override
  String get shortcutMerchantChoose => 'Choose a merchant';

  @override
  String get shortcutNoteLabel => 'Description';

  @override
  String get shortcutAmountLabel => 'Amount (optional)';

  @override
  String get shortcutAmountHelper =>
      'Filled in for you when you tap the button. You can still change it there.';

  @override
  String get shortcutAmountNeedsAccount =>
      'Choose an account first: the amount is in that account\'s currency.';

  @override
  String get shortcutFromRequired => 'Choose the account the money leaves.';

  @override
  String get shortcutTagsLabel => 'Tags';

  @override
  String get shortcutTagsChoose => 'Choose tags';

  @override
  String get shortcutClear => 'Remove';

  @override
  String get shortcutGoneValue => 'Not available any more';

  @override
  String get shortcutReplaceRequired => 'Choose a replacement, or remove it.';

  @override
  String get shortcutSave => 'Save';

  @override
  String get shortcutSaved => 'Shortcut saved.';

  @override
  String get shortcutSaveError =>
      'The shortcut could not be saved. Please try again.';

  @override
  String get shortcutDelete => 'Delete shortcut';

  @override
  String get shortcutDeleteConfirmTitle => 'Delete this shortcut?';

  @override
  String get shortcutDeleteConfirmBody =>
      'Only the button is removed. Transactions you made with it stay.';

  @override
  String get shortcutDeleted => 'Shortcut deleted.';

  @override
  String get shortcutGoneBody => 'This shortcut no longer exists.';

  @override
  String get settingsSectionSync => 'Automatic';

  @override
  String get settingsBackgroundTitle => 'Check in the background';

  @override
  String get settingsBackgroundShort =>
      'Android may wake the app to send waiting transactions.';

  @override
  String get settingsBackgroundSubtitle =>
      'Every few hours Android may wake the app to send waiting transactions. You get a notification only if something needs you: transactions waiting for more than a day, transactions that need your attention, or a key the server refuses. The notification never shows amounts or names. Android decides the exact times.';

  @override
  String get settingsBackgroundNeedsPermission =>
      'The check stayed off, because notifications are not allowed. Allow notifications for Sure Companion in Android\'s settings, then switch it on again.';

  @override
  String get settingsBackgroundFailed =>
      'The background check could not be changed. Please try again.';

  @override
  String get backgroundAlertTitle => 'Sure Companion';

  @override
  String get backgroundAlertNeedsAttention =>
      'Some transactions need your attention. Open the app to look at them.';

  @override
  String get backgroundAlertKeyProblem =>
      'Waiting transactions cannot be sent: the server refuses the key. Open the app to see why.';

  @override
  String get backgroundAlertWaitingLong =>
      'Some transactions have been waiting to be sent for more than a day. Open the app to send them.';

  @override
  String get backgroundAlertChannelName => 'Transactions not sent';

  @override
  String get backgroundAlertChannelDescription =>
      'A warning when transactions have not reached the server for a long time or need your attention.';

  @override
  String get draftsHeading => 'Drafts';

  @override
  String draftsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '($count items)',
      one: '(1 item)',
    );
    return '$_temp0';
  }

  @override
  String draftsCountShown(int more) {
    return '(1 item shown and $more more)';
  }

  @override
  String get draftsShowAll => 'Show all';

  @override
  String get draftsShowFewer => 'Show fewer';

  @override
  String get draftNoAmount => 'No amount';

  @override
  String get draftReminder => 'Payment message';

  @override
  String get draftFromNotificationTooltip => 'Made from a notification';

  @override
  String get draftUntitled => 'Draft';

  @override
  String get entrySaveAsDraft => 'Save as draft';

  @override
  String get entryDraftTitle => 'Finish draft';

  @override
  String get entryDraftSaved =>
      'Saved as draft. It stays on this phone until you finish it.';

  @override
  String get entryDraftSaveError =>
      'The draft could not be saved on this phone. Try again.';

  @override
  String get entryDraftGone => 'This draft was deleted meanwhile.';

  @override
  String entryDraftAmountOtherCurrency(String amount) {
    return 'The draft says $amount. Pick an account in that currency, or type the amount.';
  }

  @override
  String get entryDraftSourceTitle => 'From the notification';

  @override
  String get entryDraftSourceNote =>
      'Only you see this text. It is never sent to Sure and is deleted with the draft.';

  @override
  String get draftDelete => 'Delete draft';

  @override
  String get draftDeleteConfirmTitle => 'Delete this draft?';

  @override
  String get draftDeleteConfirmBody =>
      'It was never sent to Sure. It is simply removed from this phone.';

  @override
  String get draftDeleted => 'Draft deleted.';

  @override
  String get settingsNotificationsTitle => 'Payment notifications';

  @override
  String get settingsNotificationsSubtitleOn =>
      'On: messages of the apps you chose become drafts';

  @override
  String get settingsNotificationsSubtitleOff => 'Off';

  @override
  String get notificationsTitle => 'Payment notifications';

  @override
  String get notificationsIntro =>
      'Sure Companion can read the notifications of apps you choose, for example Google Wallet or your bank app, and turn each payment message into a draft for you to finish. Android only offers one permission for this, and it shows the app every notification. So Sure Companion drops the notifications of all other apps at once, without reading them, keeps only the title and text of the apps you chose, stores them encrypted on this phone, and never sends them anywhere.';

  @override
  String get notificationsShort =>
      'Payment messages of the apps you choose become drafts. Kept on this phone only.';

  @override
  String get notificationsSwitch => 'Read payment notifications';

  @override
  String get notificationsAccessGranted => 'Notification access: allowed';

  @override
  String get notificationsAccessMissing =>
      'Notification access: not allowed yet';

  @override
  String get notificationsAccessHelp =>
      'Tap \"Open Android settings\" and switch on Sure Companion. If the switch is greyed out (Android does that for apps installed from a file): open \"App info\", tap the menu (⋮) at the top right, choose \"Allow restricted settings\", then try again.';

  @override
  String get notificationsOpenAccess => 'Open Android settings';

  @override
  String get notificationsOpenAppInfo => 'App info';

  @override
  String get notificationsOffHint =>
      'When you switch this off, also switch Sure Companion off under Android\'s notification access, so Android stops offering it any notification.';

  @override
  String get notificationsAppsHeading => 'Apps to read';

  @override
  String get notificationsNoApps =>
      'No app chosen yet. Add the app that shows your payments.';

  @override
  String get notificationsAddApp => 'Add an app';

  @override
  String get notificationsPickAppTitle => 'Choose an app';

  @override
  String get notificationsPickAppSearch => 'Search';

  @override
  String get notificationsPickAppNone => 'No apps found.';

  @override
  String get notificationsPickAppError =>
      'The list of apps could not be read. Go back and try again.';

  @override
  String notificationsAppMasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count masks',
      one: '1 mask',
      zero: 'No mask yet',
    );
    return '$_temp0';
  }

  @override
  String get notificationsReminderSwitch => 'Draft also when no mask matches';

  @override
  String get notificationsReminderSubtitle =>
      'A message of this app that no mask can read still becomes a draft with only the date and the text, so you do not miss a payment.';

  @override
  String get notificationsMasksHeading => 'Masks';

  @override
  String get notificationsMasksHelp =>
      'A mask says how a message of this app looks. The first mask that fits is used.';

  @override
  String get notificationsNoMasks =>
      'No mask yet. Without one, messages only make date-only drafts (if switched on above).';

  @override
  String get notificationsAddMask => 'Add a mask';

  @override
  String get notificationsRemoveApp => 'Stop reading this app';

  @override
  String get notificationsRemoveAppTitle => 'Stop reading this app?';

  @override
  String get notificationsRemoveAppConfirm =>
      'Its masks are deleted. Drafts it made stay.';

  @override
  String get notificationsRemove => 'Stop reading';

  @override
  String get maskNewTitle => 'New mask';

  @override
  String get maskEditTitle => 'Edit mask';

  @override
  String maskEditorHelp(String amount, String merchant) {
    return 'Write the message as it looks and put $amount where the amount stands and $merchant where the shop\'s name stands. A * stands for any text that does not matter. Upper and lower case and extra spaces do not matter. Example: title $merchant, text $amount with Visa *';
  }

  @override
  String get maskTitleLabel => 'Title pattern (optional)';

  @override
  String get maskTextLabel => 'Text pattern (optional)';

  @override
  String get maskTypeLabel => 'Makes';

  @override
  String get maskAccountLabel => 'Account (optional)';

  @override
  String get maskAccountNone => 'No account';

  @override
  String get maskCategoryLabel => 'Category (optional)';

  @override
  String get maskCategoryNone => 'No category';

  @override
  String get maskTestHeading => 'Try it';

  @override
  String get maskTestTitleLabel => 'Example title';

  @override
  String get maskTestTextLabel => 'Example text';

  @override
  String get maskTestRecent => 'Recent messages of this app:';

  @override
  String get maskTestNoMatch => 'The mask does not fit this example.';

  @override
  String maskTestResult(String amount, String merchant) {
    return 'Fits. Amount: $amount. Merchant: $merchant.';
  }

  @override
  String get maskTestNothing => 'none';

  @override
  String get maskProblemEmpty => 'Write at least a title or a text pattern.';

  @override
  String maskProblemTwoAmounts(String amount) {
    return '$amount may appear only once.';
  }

  @override
  String maskProblemTwoMerchants(String merchant) {
    return '$merchant may appear only once.';
  }

  @override
  String maskProblemUnknown(String amount, String merchant) {
    return 'Only $amount and $merchant can stand in curly brackets.';
  }

  @override
  String get maskSave => 'Save mask';

  @override
  String get maskDelete => 'Delete mask';

  @override
  String get maskDeleteConfirmTitle => 'Delete this mask?';

  @override
  String get maskDeleteConfirmBody =>
      'Messages it fitted are no longer read by it. Drafts it made stay.';

  @override
  String get maskSaveError => 'The mask could not be saved. Try again.';

  @override
  String get paneLeaveFormTitle => 'Close the form on the right?';

  @override
  String get paneLeaveFormBody =>
      'What you typed there is not saved yet and would be lost.';

  @override
  String get paneLeaveFormKeep => 'Keep it';

  @override
  String get paneLeaveFormLeave => 'Close it';

  @override
  String get statsTitle => 'Monthly stats';

  @override
  String get statsCardHint => 'Opens the monthly stats';

  @override
  String get statsExpenses => 'Expenses';

  @override
  String get statsIncome => 'Income';

  @override
  String get statsDifference => 'Difference';

  @override
  String get statsPreviousMonth => 'Previous month';

  @override
  String get statsNextMonth => 'Next month';

  @override
  String get statsShowIncomeHint => 'Shows the income ring outside';

  @override
  String get statsShowExpensesHint => 'Shows the expenses ring outside';

  @override
  String get categoryUncategorized => 'Uncategorized';

  @override
  String get statsNoExpenses => 'No expenses in this month.';

  @override
  String get statsNoIncome => 'No income in this month.';

  @override
  String get statsNoAccounts =>
      'No accounts are listed on the home screen, so there is nothing to count.';

  @override
  String get statsNoAccountsAdded =>
      'No accounts are added to the app yet, so there is nothing to count.';

  @override
  String get statsScopeHome => 'Home';

  @override
  String get statsScopeAll => 'All';

  @override
  String get statsScopeHomeTooltip => 'Accounts on the home screen';

  @override
  String get statsScopeAllTooltip => 'All accounts added to the app';

  @override
  String statsOtherCurrencies(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transactions in other currencies are not counted.',
      one: '1 transaction in another currency is not counted.',
    );
    return '$_temp0';
  }

  @override
  String statsPercent(String percent) {
    return '$percent%';
  }

  @override
  String get statsNotDownloaded => 'Not downloaded yet';

  @override
  String get statsNotDownloadedBody =>
      'This month is not on the phone yet. It can be downloaded while the server can be reached.';

  @override
  String get statsDownload => 'Download';

  @override
  String get statsDownloading => 'Downloading…';

  @override
  String get statsDownloadOffline =>
      'Offline: try again when the server can be reached.';

  @override
  String get statsDownloadProblem =>
      'The month could not be downloaded. Try again later.';
}
