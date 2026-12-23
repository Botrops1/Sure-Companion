import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// The app's name, shown in the title bar and on the About screen.
  ///
  /// In en, this message translates to:
  /// **'Sure Companion'**
  String get appName;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutTitle;

  /// No description provided for @aboutTooltip.
  ///
  /// In en, this message translates to:
  /// **'About this app'**
  String get aboutTooltip;

  /// No description provided for @aboutUnofficial.
  ///
  /// In en, this message translates to:
  /// **'Unofficial companion for Sure. Not affiliated with the Sure project.'**
  String get aboutUnofficial;

  /// No description provided for @aboutVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get aboutVersion;

  /// No description provided for @aboutVersionValue.
  ///
  /// In en, this message translates to:
  /// **'{version} (build {build})'**
  String aboutVersionValue(String version, String build);

  /// No description provided for @aboutBuildTime.
  ///
  /// In en, this message translates to:
  /// **'Built'**
  String get aboutBuildTime;

  /// No description provided for @aboutBuildTimeUnknown.
  ///
  /// In en, this message translates to:
  /// **'unknown (local build)'**
  String get aboutBuildTimeUnknown;

  /// No description provided for @aboutLicence.
  ///
  /// In en, this message translates to:
  /// **'Licence'**
  String get aboutLicence;

  /// No description provided for @aboutLicenceValue.
  ///
  /// In en, this message translates to:
  /// **'GNU Affero General Public License v3.0 (AGPL-3.0)'**
  String get aboutLicenceValue;

  /// No description provided for @aboutSourceCode.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get aboutSourceCode;

  /// No description provided for @aboutOpenSourceLicences.
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get aboutOpenSourceLicences;

  /// No description provided for @aboutLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get aboutLoading;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSectionConnection.
  ///
  /// In en, this message translates to:
  /// **'Connection'**
  String get settingsSectionConnection;

  /// No description provided for @settingsServerTitle.
  ///
  /// In en, this message translates to:
  /// **'Server and key'**
  String get settingsServerTitle;

  /// No description provided for @settingsServerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Server addresses, replace or remove the API key'**
  String get settingsServerSubtitle;

  /// No description provided for @settingsServerTitleLogin.
  ///
  /// In en, this message translates to:
  /// **'Server and login'**
  String get settingsServerTitleLogin;

  /// No description provided for @settingsServerSubtitleLogin.
  ///
  /// In en, this message translates to:
  /// **'Server addresses, sign in again or sign out'**
  String get settingsServerSubtitleLogin;

  /// No description provided for @settingsSectionSecurity.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get settingsSectionSecurity;

  /// No description provided for @settingsLockTitle.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get settingsLockTitle;

  /// No description provided for @settingsLockSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Ask for your fingerprint or screen lock when the app opens. While it is on, the recent-apps view shows a blank card and screenshots are blocked.'**
  String get settingsLockSubtitle;

  /// No description provided for @settingsLockGraceTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask again'**
  String get settingsLockGraceTitle;

  /// No description provided for @settingsLockGraceEveryOpen.
  ///
  /// In en, this message translates to:
  /// **'Every time the app opens'**
  String get settingsLockGraceEveryOpen;

  /// No description provided for @settingsLockGraceOneMinute.
  ///
  /// In en, this message translates to:
  /// **'After 1 minute away'**
  String get settingsLockGraceOneMinute;

  /// No description provided for @settingsLockGraceFiveMinutes.
  ///
  /// In en, this message translates to:
  /// **'After 5 minutes away'**
  String get settingsLockGraceFiveMinutes;

  /// No description provided for @settingsLockShort.
  ///
  /// In en, this message translates to:
  /// **'Fingerprint or screen lock when the app opens.'**
  String get settingsLockShort;

  /// No description provided for @settingsLockGraceNote.
  ///
  /// In en, this message translates to:
  /// **'A fresh start of the app always asks. The time away is counted by the phone\'s own clock, so changing the date or time does not unlock.'**
  String get settingsLockGraceNote;

  /// No description provided for @settingsLockNoScreenLock.
  ///
  /// In en, this message translates to:
  /// **'This phone has no screen lock, so the app lock has nothing to ask for. Set a PIN, pattern or fingerprint in Android\'s settings first.'**
  String get settingsLockNoScreenLock;

  /// No description provided for @settingsLockEnableFailed.
  ///
  /// In en, this message translates to:
  /// **'The lock stayed off, because unlocking did not work. Try again.'**
  String get settingsLockEnableFailed;

  /// No description provided for @settingsLockNoScreenLockOpened.
  ///
  /// In en, this message translates to:
  /// **'The app lock is on, but this phone has no screen lock, so the app opened without asking. Set a screen lock in Android\'s settings.'**
  String get settingsLockNoScreenLockOpened;

  /// No description provided for @settingsSectionDisplay.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get settingsSectionDisplay;

  /// No description provided for @settingsCategoryOrder.
  ///
  /// In en, this message translates to:
  /// **'Category order'**
  String get settingsCategoryOrder;

  /// No description provided for @settingsNumberFormat.
  ///
  /// In en, this message translates to:
  /// **'Number format'**
  String get settingsNumberFormat;

  /// No description provided for @settingsNumberFormatSame.
  ///
  /// In en, this message translates to:
  /// **'Same as your Sure server'**
  String get settingsNumberFormatSame;

  /// No description provided for @settingsNumberFormatNote.
  ///
  /// In en, this message translates to:
  /// **'How amounts are written. Dates keep the date format of your Sure server. The app\'s text is English only for now.'**
  String get settingsNumberFormatNote;

  /// No description provided for @settingsNumberFormatExample.
  ///
  /// In en, this message translates to:
  /// **'{name}: {example}'**
  String settingsNumberFormatExample(String name, String example);

  /// No description provided for @settingsSectionHelp.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get settingsSectionHelp;

  /// No description provided for @settingsDiagnosticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Copy diagnostics'**
  String get settingsDiagnosticsTitle;

  /// No description provided for @settingsDiagnosticsShort.
  ///
  /// In en, this message translates to:
  /// **'For bug reports. Nothing private is copied.'**
  String get settingsDiagnosticsShort;

  /// No description provided for @settingsDiagnosticsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For bug reports: the last events as codes and counts. No amounts, names, descriptions, keys or addresses.'**
  String get settingsDiagnosticsSubtitle;

  /// No description provided for @diagnosticsDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get diagnosticsDialogTitle;

  /// No description provided for @diagnosticsDialogBody.
  ///
  /// In en, this message translates to:
  /// **'This is everything that will be copied. Check it before you paste it anywhere.'**
  String get diagnosticsDialogBody;

  /// No description provided for @diagnosticsCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get diagnosticsCopy;

  /// No description provided for @diagnosticsCopied.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics copied.'**
  String get diagnosticsCopied;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @infoMoreAbout.
  ///
  /// In en, this message translates to:
  /// **'More about {topic}'**
  String infoMoreAbout(String topic);

  /// No description provided for @settingsAboutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Version, licence and source code'**
  String get settingsAboutSubtitle;

  /// No description provided for @lockReason.
  ///
  /// In en, this message translates to:
  /// **'Unlock Sure Companion'**
  String get lockReason;

  /// No description provided for @lockTitle.
  ///
  /// In en, this message translates to:
  /// **'Sure Companion is locked'**
  String get lockTitle;

  /// No description provided for @lockUnlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get lockUnlock;

  /// No description provided for @lockFailed.
  ///
  /// In en, this message translates to:
  /// **'That did not work. Try again.'**
  String get lockFailed;

  /// No description provided for @lockSettingUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The app could not open its protected storage, so it stays locked. Nothing was deleted.'**
  String get lockSettingUnreadable;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @discardChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard your changes?'**
  String get discardChangesTitle;

  /// No description provided for @discardChangesBody.
  ///
  /// In en, this message translates to:
  /// **'What you typed or chose here is not saved yet.'**
  String get discardChangesBody;

  /// No description provided for @discardChangesKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get discardChangesKeep;

  /// No description provided for @discardChangesDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discardChangesDiscard;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonRetry;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect to Sure'**
  String get setupTitle;

  /// No description provided for @setupIntro.
  ///
  /// In en, this message translates to:
  /// **'Sure Companion needs the address of your Sure server, for example https://192.168.1.20 for a server at home. Add it, then tap “Test”. If the server uses its own certificate, the app shows its fingerprint so you can compare and trust it.'**
  String get setupIntro;

  /// No description provided for @setupContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get setupContinue;

  /// No description provided for @setupNeedAddress.
  ///
  /// In en, this message translates to:
  /// **'Add at least one address to continue.'**
  String get setupNeedAddress;

  /// No description provided for @addressesHeading.
  ///
  /// In en, this message translates to:
  /// **'Server addresses'**
  String get addressesHeading;

  /// No description provided for @addressFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get addressFieldLabel;

  /// No description provided for @addressFieldHint.
  ///
  /// In en, this message translates to:
  /// **'https://your-server.example'**
  String get addressFieldHint;

  /// No description provided for @addressAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addressAdd;

  /// No description provided for @addressLimit.
  ///
  /// In en, this message translates to:
  /// **'You can keep up to {count} addresses.'**
  String addressLimit(int count);

  /// No description provided for @addressTest.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get addressTest;

  /// No description provided for @addressTesting.
  ///
  /// In en, this message translates to:
  /// **'Testing…'**
  String get addressTesting;

  /// No description provided for @addressReachable.
  ///
  /// In en, this message translates to:
  /// **'Reachable ✓'**
  String get addressReachable;

  /// No description provided for @addressNotReachable.
  ///
  /// In en, this message translates to:
  /// **'Not reachable from here right now'**
  String get addressNotReachable;

  /// No description provided for @addressBlocked.
  ///
  /// In en, this message translates to:
  /// **'Not used: unencrypted http:// is no longer possible. Remove it and add the https:// address.'**
  String get addressBlocked;

  /// No description provided for @addressMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get addressMoveUp;

  /// No description provided for @addressMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get addressMoveDown;

  /// No description provided for @addressRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove address'**
  String get addressRemove;

  /// No description provided for @addressRemoveConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this address?'**
  String get addressRemoveConfirmTitle;

  /// No description provided for @addressRemoveConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The app no longer uses it. If you trusted its certificate, you have to compare and trust it again when you add the address back.'**
  String get addressRemoveConfirmBody;

  /// No description provided for @addressKindOwnCertificate.
  ///
  /// In en, this message translates to:
  /// **'Home server (its own certificate is trusted)'**
  String get addressKindOwnCertificate;

  /// No description provided for @addressKindSecure.
  ///
  /// In en, this message translates to:
  /// **'Secure address'**
  String get addressKindSecure;

  /// No description provided for @addressErrorEmpty.
  ///
  /// In en, this message translates to:
  /// **'Type the address of your Sure server.'**
  String get addressErrorEmpty;

  /// No description provided for @addressErrorInvalid.
  ///
  /// In en, this message translates to:
  /// **'This does not look like a server address.'**
  String get addressErrorInvalid;

  /// No description provided for @addressErrorScheme.
  ///
  /// In en, this message translates to:
  /// **'Only https:// addresses are possible.'**
  String get addressErrorScheme;

  /// No description provided for @addressErrorCredentials.
  ///
  /// In en, this message translates to:
  /// **'Leave out any name or password in the address. The key is entered on the next screen.'**
  String get addressErrorCredentials;

  /// No description provided for @addressErrorQuery.
  ///
  /// In en, this message translates to:
  /// **'Leave out everything after the address (no ? or #).'**
  String get addressErrorQuery;

  /// No description provided for @addressErrorHttp.
  ///
  /// In en, this message translates to:
  /// **'Unencrypted http:// is not possible: your key and amounts would travel readable over the Wi-Fi. Use the https:// address of your server.'**
  String get addressErrorHttp;

  /// No description provided for @addressErrorDuplicate.
  ///
  /// In en, this message translates to:
  /// **'This address is already in the list.'**
  String get addressErrorDuplicate;

  /// No description provided for @addressErrorTooMany.
  ///
  /// In en, this message translates to:
  /// **'The list is full. Remove an address first.'**
  String get addressErrorTooMany;

  /// No description provided for @addressCertificateUntrusted.
  ///
  /// In en, this message translates to:
  /// **'Certificate not trusted yet. Tap “Test” to check it.'**
  String get addressCertificateUntrusted;

  /// No description provided for @certificateTrustTitle.
  ///
  /// In en, this message translates to:
  /// **'Trust this server certificate?'**
  String get certificateTrustTitle;

  /// No description provided for @certificateTrustBody.
  ///
  /// In en, this message translates to:
  /// **'The server uses its own certificate. Compare this fingerprint with the one you wrote down when you made the certificate (step 2 of the server setup). Trust it only if every character is the same.'**
  String get certificateTrustBody;

  /// No description provided for @certificateChangedTitle.
  ///
  /// In en, this message translates to:
  /// **'The server certificate has changed'**
  String get certificateChangedTitle;

  /// No description provided for @certificateChangedBody.
  ///
  /// In en, this message translates to:
  /// **'This address shows a different certificate than the one you trusted. If you did not make a new certificate on your server, do not trust it: another device may be pretending to be your server. Nothing was sent to it.\n\nNew fingerprint:'**
  String get certificateChangedBody;

  /// No description provided for @certificateCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare all 32 pairs:'**
  String get certificateCompare;

  /// No description provided for @certificateTrust.
  ///
  /// In en, this message translates to:
  /// **'Trust'**
  String get certificateTrust;

  /// No description provided for @certificateTrustNew.
  ///
  /// In en, this message translates to:
  /// **'Trust the new one'**
  String get certificateTrustNew;

  /// No description provided for @certificateTrusted.
  ///
  /// In en, this message translates to:
  /// **'Certificate trusted. Testing again…'**
  String get certificateTrusted;

  /// No description provided for @keyTitle.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get keyTitle;

  /// No description provided for @keyGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'How to get a key'**
  String get keyGuideTitle;

  /// No description provided for @keyGuideSteps.
  ///
  /// In en, this message translates to:
  /// **'In Sure, open Settings → API keys → New. Choose the scope “read_write”. Name the key after this phone, for example “Pixel – Mum”. Copy the key and paste it here. Sure shows a key only once.'**
  String get keyGuideSteps;

  /// No description provided for @keyFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get keyFieldLabel;

  /// No description provided for @keyShow.
  ///
  /// In en, this message translates to:
  /// **'Show key'**
  String get keyShow;

  /// No description provided for @keyHide.
  ///
  /// In en, this message translates to:
  /// **'Hide key'**
  String get keyHide;

  /// No description provided for @keyConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get keyConnect;

  /// No description provided for @keyChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the key…'**
  String get keyChecking;

  /// No description provided for @keyConnectedSnack.
  ///
  /// In en, this message translates to:
  /// **'Connected to {family}'**
  String keyConnectedSnack(String family);

  /// No description provided for @keyErrorFormat.
  ///
  /// In en, this message translates to:
  /// **'This does not look like a key. Check that you copied all of it, with no spaces or line breaks inside.'**
  String get keyErrorFormat;

  /// No description provided for @keyErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'The server is not reachable right now. Connect to your home Wi-Fi and try again. The key was not saved.'**
  String get keyErrorOffline;

  /// No description provided for @keyErrorInsecureAddress.
  ///
  /// In en, this message translates to:
  /// **'Only an old http:// address is saved, which is no longer used. Go back, add the https:// address and try again. The key was not saved.'**
  String get keyErrorInsecureAddress;

  /// No description provided for @keyErrorCertificate.
  ///
  /// In en, this message translates to:
  /// **'The server\'s certificate is not trusted yet, so nothing was sent. Go back, tap “Test” next to the address and trust the certificate first. The key was not saved.'**
  String get keyErrorCertificate;

  /// No description provided for @keyErrorRejected.
  ///
  /// In en, this message translates to:
  /// **'Sure does not accept this key. It may be wrong or revoked. The key was not saved.'**
  String get keyErrorRejected;

  /// No description provided for @keyErrorForbidden.
  ///
  /// In en, this message translates to:
  /// **'Sure refused this key. Check that it is active and has the scope “read_write”. The key was not saved.'**
  String get keyErrorForbidden;

  /// No description provided for @keyErrorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'The server is busy. Try again in a few minutes.'**
  String get keyErrorRateLimited;

  /// No description provided for @keyErrorServer.
  ///
  /// In en, this message translates to:
  /// **'The server answered, but not the way Sure does. Check the address. The key was not saved.'**
  String get keyErrorServer;

  /// No description provided for @differentFamilyTitle.
  ///
  /// In en, this message translates to:
  /// **'A different Sure family'**
  String get differentFamilyTitle;

  /// No description provided for @differentFamilyBody.
  ///
  /// In en, this message translates to:
  /// **'This key belongs to a different Sure family than the one this phone was connected to before. Only continue if you really changed servers.'**
  String get differentFamilyBody;

  /// No description provided for @differentFamilyContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue anyway'**
  String get differentFamilyContinue;

  /// No description provided for @differentFamilyLoginBody.
  ///
  /// In en, this message translates to:
  /// **'This login belongs to a different Sure family than the one this phone was connected to before. Only continue if you really changed servers.'**
  String get differentFamilyLoginBody;

  /// No description provided for @keyUseLoginInstead.
  ///
  /// In en, this message translates to:
  /// **'Sign in with email and password instead'**
  String get keyUseLoginInstead;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Email and password'**
  String get signInTitle;

  /// No description provided for @signInWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'An API key is the safer way'**
  String get signInWarningTitle;

  /// No description provided for @signInWarning.
  ///
  /// In en, this message translates to:
  /// **'With an API key you can switch off just this phone in Sure (Settings → API keys). A login with email and password cannot be switched off for one phone: Sure 0.7.6 has no page for it, and the only way to end it is to deactivate your whole Sure user. Use this only if you cannot make an API key.'**
  String get signInWarning;

  /// No description provided for @signInPrivacy.
  ///
  /// In en, this message translates to:
  /// **'The app does not store your email or password. It keeps only the login the server returns, in the phone\'s protected storage.'**
  String get signInPrivacy;

  /// No description provided for @signInEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get signInEmail;

  /// No description provided for @signInPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get signInPassword;

  /// No description provided for @signInShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get signInShowPassword;

  /// No description provided for @signInHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get signInHidePassword;

  /// No description provided for @signInCodeTitle.
  ///
  /// In en, this message translates to:
  /// **'Second step'**
  String get signInCodeTitle;

  /// No description provided for @signInCodeHelp.
  ///
  /// In en, this message translates to:
  /// **'Your account asks for a code. Open your authenticator app and type the current 6-digit code.'**
  String get signInCodeHelp;

  /// No description provided for @signInCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get signInCode;

  /// No description provided for @signInButton.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInButton;

  /// No description provided for @signInChecking.
  ///
  /// In en, this message translates to:
  /// **'Signing in…'**
  String get signInChecking;

  /// No description provided for @signInChangeDetails.
  ///
  /// In en, this message translates to:
  /// **'Change email or password'**
  String get signInChangeDetails;

  /// No description provided for @signInErrorFormat.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and your password.'**
  String get signInErrorFormat;

  /// No description provided for @signInErrorCredentials.
  ///
  /// In en, this message translates to:
  /// **'Sure does not accept this email and password. Nothing was saved.'**
  String get signInErrorCredentials;

  /// No description provided for @signInErrorCode.
  ///
  /// In en, this message translates to:
  /// **'Sure does not accept this code. Codes change every 30 seconds, so type the current one. Nothing was saved.'**
  String get signInErrorCode;

  /// No description provided for @signInErrorDisabled.
  ///
  /// In en, this message translates to:
  /// **'This server does not allow email and password logins. Use an API key instead.'**
  String get signInErrorDisabled;

  /// No description provided for @signInErrorOffline.
  ///
  /// In en, this message translates to:
  /// **'The server is not reachable right now. Connect to your home Wi-Fi and try again. Nothing was saved.'**
  String get signInErrorOffline;

  /// No description provided for @signInErrorInsecureAddress.
  ///
  /// In en, this message translates to:
  /// **'Only an old http:// address is saved, which is no longer used. Go back and add the https:// address. Nothing was sent.'**
  String get signInErrorInsecureAddress;

  /// No description provided for @signInErrorCertificate.
  ///
  /// In en, this message translates to:
  /// **'The server\'s certificate is not trusted yet, so nothing was sent. Go back, tap “Test” next to the address and trust the certificate first.'**
  String get signInErrorCertificate;

  /// No description provided for @signInErrorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'The server is busy. Try again in a few minutes.'**
  String get signInErrorRateLimited;

  /// No description provided for @signInErrorServer.
  ///
  /// In en, this message translates to:
  /// **'The server answered, but not the way Sure does. Check the address. Nothing was saved.'**
  String get signInErrorServer;

  /// No description provided for @homeSettingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get homeSettingsTooltip;

  /// No description provided for @homeChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking the connection…'**
  String get homeChecking;

  /// No description provided for @homeCheckAgain.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get homeCheckAgain;

  /// No description provided for @homeConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get homeConnected;

  /// No description provided for @homeOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get homeOnline;

  /// No description provided for @homeStatusUpdated.
  ///
  /// In en, this message translates to:
  /// **'{state}, updated {when}'**
  String homeStatusUpdated(String state, String when);

  /// No description provided for @homeStatusShort.
  ///
  /// In en, this message translates to:
  /// **'{state} · {when}'**
  String homeStatusShort(String state, String when);

  /// No description provided for @homeStatusShortPending.
  ///
  /// In en, this message translates to:
  /// **'{state} · {count} pending'**
  String homeStatusShortPending(String state, int count);

  /// No description provided for @homeStatusShortChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get homeStatusShortChecking;

  /// No description provided for @homeStatusShortKey.
  ///
  /// In en, this message translates to:
  /// **'Key problem'**
  String get homeStatusShortKey;

  /// No description provided for @homeStatusShortLogin.
  ///
  /// In en, this message translates to:
  /// **'Login problem'**
  String get homeStatusShortLogin;

  /// No description provided for @homeStatusShortBusy.
  ///
  /// In en, this message translates to:
  /// **'Server busy'**
  String get homeStatusShortBusy;

  /// No description provided for @homeStatusShortFamily.
  ///
  /// In en, this message translates to:
  /// **'Wrong family'**
  String get homeStatusShortFamily;

  /// No description provided for @homeStatusShortCertificate.
  ///
  /// In en, this message translates to:
  /// **'Certificate problem'**
  String get homeStatusShortCertificate;

  /// No description provided for @homeStatusShortHttps.
  ///
  /// In en, this message translates to:
  /// **'Needs https://'**
  String get homeStatusShortHttps;

  /// No description provided for @homeStatusShortServer.
  ///
  /// In en, this message translates to:
  /// **'Server problem'**
  String get homeStatusShortServer;

  /// No description provided for @homeStatusPending.
  ///
  /// In en, this message translates to:
  /// **'{count} pending'**
  String homeStatusPending(int count);

  /// No description provided for @homeStatusWithPending.
  ///
  /// In en, this message translates to:
  /// **'{status}, {pending}'**
  String homeStatusWithPending(String status, String pending);

  /// No description provided for @homeStatusOpenHint.
  ///
  /// In en, this message translates to:
  /// **'Shows the connection details'**
  String get homeStatusOpenHint;

  /// No description provided for @homeStatusCloseHint.
  ///
  /// In en, this message translates to:
  /// **'Hides the connection details'**
  String get homeStatusCloseHint;

  /// No description provided for @homeFamily.
  ///
  /// In en, this message translates to:
  /// **'Family: {name}'**
  String homeFamily(String name);

  /// No description provided for @homeVia.
  ///
  /// In en, this message translates to:
  /// **'Using your {kind}'**
  String homeVia(String kind);

  /// No description provided for @homeViaOwnCertificate.
  ///
  /// In en, this message translates to:
  /// **'home server'**
  String get homeViaOwnCertificate;

  /// No description provided for @homeViaSecure.
  ///
  /// In en, this message translates to:
  /// **'secure address'**
  String get homeViaSecure;

  /// No description provided for @homeLastChecked.
  ///
  /// In en, this message translates to:
  /// **'Last checked at {time}'**
  String homeLastChecked(String time);

  /// No description provided for @homeOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get homeOffline;

  /// No description provided for @homeOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'The server is not reachable right now. The app keeps working without a connection.'**
  String get homeOfflineBody;

  /// No description provided for @homeKeyRejected.
  ///
  /// In en, this message translates to:
  /// **'Your key no longer works'**
  String get homeKeyRejected;

  /// No description provided for @homeKeyRejectedBody.
  ///
  /// In en, this message translates to:
  /// **'Sure no longer accepts the key. Enter a new one. Nothing on this phone was deleted.'**
  String get homeKeyRejectedBody;

  /// No description provided for @homeKeyEnterNew.
  ///
  /// In en, this message translates to:
  /// **'Enter a new key'**
  String get homeKeyEnterNew;

  /// No description provided for @homeLoginRejected.
  ///
  /// In en, this message translates to:
  /// **'Your login no longer works'**
  String get homeLoginRejected;

  /// No description provided for @homeLoginRejectedBody.
  ///
  /// In en, this message translates to:
  /// **'Sure no longer accepts the login. Sign in again. Nothing on this phone was deleted.'**
  String get homeLoginRejectedBody;

  /// No description provided for @homeLoginForbidden.
  ///
  /// In en, this message translates to:
  /// **'The server refused this login'**
  String get homeLoginForbidden;

  /// No description provided for @homeLoginForbiddenBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in again. If it is refused again, check in Sure that your user is still active.'**
  String get homeLoginForbiddenBody;

  /// No description provided for @homeForbidden.
  ///
  /// In en, this message translates to:
  /// **'The server refused this key'**
  String get homeForbidden;

  /// No description provided for @homeForbiddenBody.
  ///
  /// In en, this message translates to:
  /// **'Check that the key is active and has the scope “read_write”.'**
  String get homeForbiddenBody;

  /// No description provided for @homeRateLimited.
  ///
  /// In en, this message translates to:
  /// **'The server is busy'**
  String get homeRateLimited;

  /// No description provided for @homeRateLimitedBody.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Try again in a few minutes.'**
  String get homeRateLimitedBody;

  /// No description provided for @homeWrongFamily.
  ///
  /// In en, this message translates to:
  /// **'A different Sure family answered'**
  String get homeWrongFamily;

  /// No description provided for @homeWrongFamilyBody.
  ///
  /// In en, this message translates to:
  /// **'This address points to a different Sure family than the one this phone was connected to. Check your server addresses. Your key was not changed.'**
  String get homeWrongFamilyBody;

  /// No description provided for @homeServerAddresses.
  ///
  /// In en, this message translates to:
  /// **'Server addresses'**
  String get homeServerAddresses;

  /// No description provided for @homeCertificateProblem.
  ///
  /// In en, this message translates to:
  /// **'Server certificate not trusted'**
  String get homeCertificateProblem;

  /// No description provided for @homeCertificateProblemBody.
  ///
  /// In en, this message translates to:
  /// **'The server showed a certificate the app does not trust (a new one, or a changed one). Nothing was sent. Open the server addresses and tap “Test” to check it.'**
  String get homeCertificateProblemBody;

  /// No description provided for @homeCertificateChangedBody.
  ///
  /// In en, this message translates to:
  /// **'The server\'s certificate has changed since you trusted it. Nothing was sent. If you did not make a new certificate, someone may be pretending to be your server. Open the server addresses and tap “Test” to check it.'**
  String get homeCertificateChangedBody;

  /// No description provided for @queueProblemCertificate.
  ///
  /// In en, this message translates to:
  /// **'The server\'s certificate is not trusted. Nothing was sent.'**
  String get queueProblemCertificate;

  /// No description provided for @homeInsecureAddress.
  ///
  /// In en, this message translates to:
  /// **'Your server address needs https://'**
  String get homeInsecureAddress;

  /// No description provided for @homeInsecureAddressBody.
  ///
  /// In en, this message translates to:
  /// **'Unencrypted http:// addresses are no longer used, so nothing was sent. Open the server addresses, add your server\'s https:// address and remove the old one.'**
  String get homeInsecureAddressBody;

  /// No description provided for @queueProblemInsecureAddress.
  ///
  /// In en, this message translates to:
  /// **'Only an old http:// address is saved. Add the https:// address.'**
  String get queueProblemInsecureAddress;

  /// No description provided for @homeServerProblem.
  ///
  /// In en, this message translates to:
  /// **'The server did not answer as expected'**
  String get homeServerProblem;

  /// No description provided for @homeServerProblemBody.
  ///
  /// In en, this message translates to:
  /// **'Something answered, but it does not behave like Sure. Check your server addresses.'**
  String get homeServerProblemBody;

  /// No description provided for @homeAccountsHeading.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get homeAccountsHeading;

  /// No description provided for @homeChooseAccounts.
  ///
  /// In en, this message translates to:
  /// **'Choose accounts'**
  String get homeChooseAccounts;

  /// No description provided for @homeNoAccountsChosen.
  ///
  /// In en, this message translates to:
  /// **'No accounts chosen yet'**
  String get homeNoAccountsChosen;

  /// No description provided for @homeNoAccountsChosenBody.
  ///
  /// In en, this message translates to:
  /// **'Choose the accounts you want to see on this screen.'**
  String get homeNoAccountsChosenBody;

  /// No description provided for @homeNoAccountsOnHome.
  ///
  /// In en, this message translates to:
  /// **'No accounts on the home screen'**
  String get homeNoAccountsOnHome;

  /// No description provided for @homeNoAccountsOnHomeBody.
  ///
  /// In en, this message translates to:
  /// **'Under Choose accounts, switch on “On the home screen” for an account to list it here.'**
  String get homeNoAccountsOnHomeBody;

  /// No description provided for @homeNoAccountsLoaded.
  ///
  /// In en, this message translates to:
  /// **'No accounts downloaded yet'**
  String get homeNoAccountsLoaded;

  /// No description provided for @homeNoAccountsLoadedBody.
  ///
  /// In en, this message translates to:
  /// **'Accounts are downloaded when the app is connected to your server. Pull down to try again.'**
  String get homeNoAccountsLoadedBody;

  /// No description provided for @homeAccountGone.
  ///
  /// In en, this message translates to:
  /// **'Not found on the server any more. The balance is the last one the app knew.'**
  String get homeAccountGone;

  /// No description provided for @homeTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get homeTotal;

  /// No description provided for @homeBalancesUpdated.
  ///
  /// In en, this message translates to:
  /// **'Balances updated {when}'**
  String homeBalancesUpdated(String when);

  /// No description provided for @homeBalancesNotUpdated.
  ///
  /// In en, this message translates to:
  /// **'Balances have not been downloaded yet'**
  String get homeBalancesNotUpdated;

  /// No description provided for @accountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose accounts'**
  String get accountsTitle;

  /// No description provided for @accountsAddedHeading.
  ///
  /// In en, this message translates to:
  /// **'Your accounts'**
  String get accountsAddedHeading;

  /// No description provided for @accountsAddedIntro.
  ///
  /// In en, this message translates to:
  /// **'You can add transactions and transfers to these accounts. The switch decides whether an account is also listed on the home screen.'**
  String get accountsAddedIntro;

  /// No description provided for @accountsOnHome.
  ///
  /// In en, this message translates to:
  /// **'On the home screen'**
  String get accountsOnHome;

  /// No description provided for @accountsOnHomeFor.
  ///
  /// In en, this message translates to:
  /// **'{name} on the home screen'**
  String accountsOnHomeFor(String name);

  /// No description provided for @accountsAddedEmpty.
  ///
  /// In en, this message translates to:
  /// **'None yet. Tap an account below to add it.'**
  String get accountsAddedEmpty;

  /// No description provided for @accountsOtherHeading.
  ///
  /// In en, this message translates to:
  /// **'Other accounts on your Sure server'**
  String get accountsOtherHeading;

  /// No description provided for @accountsOtherEmpty.
  ///
  /// In en, this message translates to:
  /// **'No other accounts to choose from.'**
  String get accountsOtherEmpty;

  /// No description provided for @accountsNoneLoadedTitle.
  ///
  /// In en, this message translates to:
  /// **'No accounts downloaded yet'**
  String get accountsNoneLoadedTitle;

  /// No description provided for @accountsNoneLoadedBody.
  ///
  /// In en, this message translates to:
  /// **'The app needs a connection to your server to download your accounts.'**
  String get accountsNoneLoadedBody;

  /// No description provided for @accountsDownload.
  ///
  /// In en, this message translates to:
  /// **'Download accounts'**
  String get accountsDownload;

  /// No description provided for @accountsHiddenNote.
  ///
  /// In en, this message translates to:
  /// **'Investment, crypto, loan and other liability accounts are not offered.'**
  String get accountsHiddenNote;

  /// No description provided for @accountsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add {name} to the app'**
  String accountsAdd(String name);

  /// No description provided for @accountsRemoveConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this account from the app?'**
  String get accountsRemoveConfirmTitle;

  /// No description provided for @accountsRemoveConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'New transactions cannot be added to it any more, and it leaves the home screen. Nothing is deleted on Sure, and you can add it again below.'**
  String get accountsRemoveConfirmBody;

  /// No description provided for @accountsRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get accountsRemoveConfirm;

  /// No description provided for @accountsRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from the app'**
  String accountsRemove(String name);

  /// No description provided for @commonDragHandle.
  ///
  /// In en, this message translates to:
  /// **'Drag to change the order'**
  String get commonDragHandle;

  /// No description provided for @accountsGone.
  ///
  /// In en, this message translates to:
  /// **'Not found on the server any more'**
  String get accountsGone;

  /// No description provided for @accountsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{currency} · {kind}'**
  String accountsSubtitle(String currency, String kind);

  /// No description provided for @accountKindDepository.
  ///
  /// In en, this message translates to:
  /// **'Cash or bank account'**
  String get accountKindDepository;

  /// No description provided for @accountKindOtherAsset.
  ///
  /// In en, this message translates to:
  /// **'Other asset'**
  String get accountKindOtherAsset;

  /// No description provided for @accountKindProperty.
  ///
  /// In en, this message translates to:
  /// **'Property'**
  String get accountKindProperty;

  /// No description provided for @accountKindVehicle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get accountKindVehicle;

  /// No description provided for @storageErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The phone\'s secure storage cannot be read'**
  String get storageErrorTitle;

  /// No description provided for @storageErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing was deleted. Try again. If it keeps failing, restart the phone.'**
  String get storageErrorBody;

  /// No description provided for @databaseErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'The app\'s database cannot be opened'**
  String get databaseErrorTitle;

  /// No description provided for @databaseErrorBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing was deleted. Try again. If it keeps failing, restart the phone. As a last resort, clear this app\'s storage in the Android settings. That removes everything the app keeps on this phone, including the key.'**
  String get databaseErrorBody;

  /// No description provided for @connectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Server and key'**
  String get connectionTitle;

  /// No description provided for @connectionKeySection.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get connectionKeySection;

  /// No description provided for @connectionKeyStored.
  ///
  /// In en, this message translates to:
  /// **'A key is stored on this phone.'**
  String get connectionKeyStored;

  /// No description provided for @connectionLoginSection.
  ///
  /// In en, this message translates to:
  /// **'Email and password login'**
  String get connectionLoginSection;

  /// No description provided for @connectionLoginStored.
  ///
  /// In en, this message translates to:
  /// **'This phone is signed in with email and password. The app keeps only the login the server gave it, not your password.'**
  String get connectionLoginStored;

  /// No description provided for @connectionLoginNote.
  ///
  /// In en, this message translates to:
  /// **'Sure 0.7.6 cannot end this login for one phone; signing out here only removes it from this phone. An API key is the safer way.'**
  String get connectionLoginNote;

  /// No description provided for @connectionRefreshLogin.
  ///
  /// In en, this message translates to:
  /// **'Refresh login'**
  String get connectionRefreshLogin;

  /// No description provided for @connectionRefreshDone.
  ///
  /// In en, this message translates to:
  /// **'Login renewed.'**
  String get connectionRefreshDone;

  /// No description provided for @connectionRefreshRejected.
  ///
  /// In en, this message translates to:
  /// **'The server no longer accepts this login. Sign in again.'**
  String get connectionRefreshRejected;

  /// No description provided for @connectionRefreshOffline.
  ///
  /// In en, this message translates to:
  /// **'The server is not reachable right now. Nothing was changed.'**
  String get connectionRefreshOffline;

  /// No description provided for @connectionSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get connectionSignInAgain;

  /// No description provided for @connectionUseKeyInstead.
  ///
  /// In en, this message translates to:
  /// **'Use an API key instead'**
  String get connectionUseKeyInstead;

  /// No description provided for @connectionSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get connectionSignOut;

  /// No description provided for @connectionSignOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out on this phone?'**
  String get connectionSignOutTitle;

  /// No description provided for @connectionSignOutBody.
  ///
  /// In en, this message translates to:
  /// **'The app will ask you to sign in or enter a key again. Your server addresses stay. Nothing else is deleted. The login itself stays valid on the server until it expires (up to 30 days); Sure 0.7.6 cannot end it for this phone alone.'**
  String get connectionSignOutBody;

  /// No description provided for @connectionKeyReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace key'**
  String get connectionKeyReplace;

  /// No description provided for @connectionKeyRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove key'**
  String get connectionKeyRemove;

  /// No description provided for @connectionKeyRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove the key from this phone?'**
  String get connectionKeyRemoveTitle;

  /// No description provided for @connectionKeyRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'The app will ask for a key again. Your server addresses stay. Nothing else is deleted.'**
  String get connectionKeyRemoveBody;

  /// No description provided for @homeNewEntry.
  ///
  /// In en, this message translates to:
  /// **'New transaction'**
  String get homeNewEntry;

  /// No description provided for @homeAddToAccount.
  ///
  /// In en, this message translates to:
  /// **'New transaction for {name}'**
  String homeAddToAccount(String name);

  /// No description provided for @queueWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 transaction is waiting to be sent to Sure} other{{count} transactions are waiting to be sent to Sure}}'**
  String queueWaiting(int count);

  /// No description provided for @queueNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 transaction needs your attention} other{{count} transactions need your attention}}'**
  String queueNeedsAttention(int count);

  /// No description provided for @queueUnsyncedFor.
  ///
  /// In en, this message translates to:
  /// **'Oldest transaction: unsynced for {duration}'**
  String queueUnsyncedFor(String duration);

  /// No description provided for @queueSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get queueSending;

  /// No description provided for @queueSafe.
  ///
  /// In en, this message translates to:
  /// **'Nothing is lost. The transactions are kept on this phone and sent as soon as the server can be reached.'**
  String get queueSafe;

  /// No description provided for @queueProblemOffline.
  ///
  /// In en, this message translates to:
  /// **'The server cannot be reached right now.'**
  String get queueProblemOffline;

  /// No description provided for @queueProblemKey.
  ///
  /// In en, this message translates to:
  /// **'Your key does not work, so nothing can be sent.'**
  String get queueProblemKey;

  /// No description provided for @queueProblemLogin.
  ///
  /// In en, this message translates to:
  /// **'Your login does not work, so nothing can be sent.'**
  String get queueProblemLogin;

  /// No description provided for @queueProblemServer.
  ///
  /// In en, this message translates to:
  /// **'The server is not answering the way Sure does.'**
  String get queueProblemServer;

  /// No description provided for @queueProblemLastTry.
  ///
  /// In en, this message translates to:
  /// **'The last try did not work. Open the list to see why.'**
  String get queueProblemLastTry;

  /// No description provided for @queueShowList.
  ///
  /// In en, this message translates to:
  /// **'Show list'**
  String get queueShowList;

  /// No description provided for @queueTryNow.
  ///
  /// In en, this message translates to:
  /// **'Try now'**
  String get queueTryNow;

  /// No description provided for @durationLessThanMinute.
  ///
  /// In en, this message translates to:
  /// **'less than 1 min'**
  String get durationLessThanMinute;

  /// No description provided for @durationMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String durationMinutes(int minutes);

  /// No description provided for @durationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String durationHoursMinutes(int hours, int minutes);

  /// No description provided for @durationDaysHours.
  ///
  /// In en, this message translates to:
  /// **'{days} d {hours} h'**
  String durationDaysHours(int days, int hours);

  /// No description provided for @homeAccountWaiting.
  ///
  /// In en, this message translates to:
  /// **'{amount} waiting on this phone'**
  String homeAccountWaiting(String amount);

  /// No description provided for @waitingTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting and problems'**
  String get waitingTitle;

  /// No description provided for @waitingEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is waiting'**
  String get waitingEmpty;

  /// No description provided for @waitingEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Every transaction you saved is on the server.'**
  String get waitingEmptyBody;

  /// No description provided for @waitingIntro.
  ///
  /// In en, this message translates to:
  /// **'These transactions and changes are saved on this phone but the server does not have them (yet). Nothing here is ever deleted by the app.'**
  String get waitingIntro;

  /// No description provided for @waitingTryNow.
  ///
  /// In en, this message translates to:
  /// **'Try sending now'**
  String get waitingTryNow;

  /// No description provided for @waitingSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get waitingSending;

  /// No description provided for @waitingTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try this transaction again'**
  String get waitingTryAgain;

  /// No description provided for @waitingUnsyncedFor.
  ///
  /// In en, this message translates to:
  /// **'Unsynced for {duration}'**
  String waitingUnsyncedFor(String duration);

  /// No description provided for @waitingUnknownAccount.
  ///
  /// In en, this message translates to:
  /// **'Unknown account'**
  String get waitingUnknownAccount;

  /// No description provided for @waitingUnknownCategory.
  ///
  /// In en, this message translates to:
  /// **'Unknown category'**
  String get waitingUnknownCategory;

  /// No description provided for @entryStatusWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting to be sent.'**
  String get entryStatusWaiting;

  /// No description provided for @entryStatusOffline.
  ///
  /// In en, this message translates to:
  /// **'Not sent: the server could not be reached. It is sent when it can be.'**
  String get entryStatusOffline;

  /// No description provided for @entryStatusUnclear.
  ///
  /// In en, this message translates to:
  /// **'A request went out, but no answer came back, so the app does not know if it arrived. Sending it again is safe: Sure recognises it and does not create it twice.'**
  String get entryStatusUnclear;

  /// No description provided for @entryStatusServerError.
  ///
  /// In en, this message translates to:
  /// **'Sure reported an error, so the app does not know if it arrived. It will try again (tried {count} of 3).'**
  String entryStatusServerError(int count);

  /// No description provided for @entryStatusServerErrorStopped.
  ///
  /// In en, this message translates to:
  /// **'Sure kept reporting an error, so the app stopped trying. Check that this account is shared with your Sure user with full control, then try this transaction again.'**
  String get entryStatusServerErrorStopped;

  /// No description provided for @entryStatusKey.
  ///
  /// In en, this message translates to:
  /// **'Not sent: your key does not work. Enter a new key on the home screen. The transaction stays here.'**
  String get entryStatusKey;

  /// No description provided for @entryStatusLogin.
  ///
  /// In en, this message translates to:
  /// **'Not sent: your login does not work. Sign in again from the home screen. The transaction stays here.'**
  String get entryStatusLogin;

  /// No description provided for @entryStatusBusy.
  ///
  /// In en, this message translates to:
  /// **'Not sent: the server is busy.'**
  String get entryStatusBusy;

  /// No description provided for @entryStatusWrongFamily.
  ///
  /// In en, this message translates to:
  /// **'Not sent: this address belongs to a different Sure family.'**
  String get entryStatusWrongFamily;

  /// No description provided for @entryStatusServerProblem.
  ///
  /// In en, this message translates to:
  /// **'Not sent: the server did not answer the way Sure does.'**
  String get entryStatusServerProblem;

  /// No description provided for @entryStatusDiffers.
  ///
  /// In en, this message translates to:
  /// **'Sure has this transaction, but with different values than you typed. It is kept as it is until you can decide what to do.'**
  String get entryStatusDiffers;

  /// No description provided for @entryStatusAccountGone.
  ///
  /// In en, this message translates to:
  /// **'The account of this transaction no longer exists on the server, so it is not sent.'**
  String get entryStatusAccountGone;

  /// No description provided for @entryStatusCategoryGone.
  ///
  /// In en, this message translates to:
  /// **'The category of this transaction no longer exists on the server, so it is not sent.'**
  String get entryStatusCategoryGone;

  /// No description provided for @entryStatusRefused.
  ///
  /// In en, this message translates to:
  /// **'Sure rejected this transaction ({code}). It is kept here.'**
  String entryStatusRefused(String code);

  /// No description provided for @entryTitle.
  ///
  /// In en, this message translates to:
  /// **'New transaction'**
  String get entryTitle;

  /// No description provided for @entryTypeExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get entryTypeExpense;

  /// No description provided for @entryTypeIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get entryTypeIncome;

  /// No description provided for @entryTypeTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get entryTypeTransfer;

  /// No description provided for @entryTransferEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit transfer'**
  String get entryTransferEditTitle;

  /// No description provided for @entryTransferFromLabel.
  ///
  /// In en, this message translates to:
  /// **'From account'**
  String get entryTransferFromLabel;

  /// No description provided for @entryTransferToLabel.
  ///
  /// In en, this message translates to:
  /// **'To account'**
  String get entryTransferToLabel;

  /// No description provided for @entryTransferToChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose the account the money goes to'**
  String get entryTransferToChoose;

  /// No description provided for @entryTransferToRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose the account the money goes to'**
  String get entryTransferToRequired;

  /// No description provided for @entryTransferNoTarget.
  ///
  /// In en, this message translates to:
  /// **'A transfer needs a second account with the same currency. Add more accounts under Choose accounts first.'**
  String get entryTransferNoTarget;

  /// No description provided for @entryTransferShort.
  ///
  /// In en, this message translates to:
  /// **'Saved as two transactions. Confirm the pair once in the web app.'**
  String get entryTransferShort;

  /// No description provided for @entryTransferNote.
  ///
  /// In en, this message translates to:
  /// **'A transfer is saved as two transactions: money out of the first account and money into the second. Sure pairs them as a transfer by itself. Confirm the pair once in the web app; until then Sure\'s budgets and reports count it as an expense plus an income. Balances are right either way.'**
  String get entryTransferNote;

  /// No description provided for @entryTransferEditNote.
  ///
  /// In en, this message translates to:
  /// **'Changing a transfer replaces both of its transactions in Sure: the old ones are deleted and new ones are created. That is done when the server can be reached.'**
  String get entryTransferEditNote;

  /// No description provided for @entryTransferTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfer: {from} → {to}'**
  String entryTransferTitle(String from, String to);

  /// No description provided for @entryTransferSemantics.
  ///
  /// In en, this message translates to:
  /// **'Transfer from {from} to {to}'**
  String entryTransferSemantics(String from, String to);

  /// No description provided for @entryTransferDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this transfer?'**
  String get entryTransferDeleteConfirmTitle;

  /// No description provided for @entryTransferDeleteConfirmOnServer.
  ///
  /// In en, this message translates to:
  /// **'Both transactions of the transfer are removed from this phone now, and from Sure as soon as the server can be reached.'**
  String get entryTransferDeleteConfirmOnServer;

  /// No description provided for @resolveTransferHalfNote.
  ///
  /// In en, this message translates to:
  /// **'This transaction is one half of a transfer. The other half waits until this one is settled, so the two never end up different.'**
  String get resolveTransferHalfNote;

  /// No description provided for @resolveTransferDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete the transfer'**
  String get resolveTransferDelete;

  /// No description provided for @resolveTransferDeleteHint.
  ///
  /// In en, this message translates to:
  /// **'Deletes both halves of the transfer.'**
  String get resolveTransferDeleteHint;

  /// No description provided for @entryTransferOneHalfTitle.
  ///
  /// In en, this message translates to:
  /// **'Only half of a transfer'**
  String get entryTransferOneHalfTitle;

  /// No description provided for @entryTransferOneHalfBody.
  ///
  /// In en, this message translates to:
  /// **'Only one of the two transactions of this transfer is left on this phone (the other one was deleted). It cannot be changed here, only deleted.'**
  String get entryTransferOneHalfBody;

  /// No description provided for @entryAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get entryAmountLabel;

  /// No description provided for @entryAccountSplitAdd.
  ///
  /// In en, this message translates to:
  /// **'Split between accounts'**
  String get entryAccountSplitAdd;

  /// No description provided for @entryAccountSplitTotal.
  ///
  /// In en, this message translates to:
  /// **'Total amount'**
  String get entryAccountSplitTotal;

  /// No description provided for @entryAccountSplitNeedAccounts.
  ///
  /// In en, this message translates to:
  /// **'Choose an account for every part.'**
  String get entryAccountSplitNeedAccounts;

  /// No description provided for @entryAccountSplitNote.
  ///
  /// In en, this message translates to:
  /// **'One transaction is made per account, with the same date, category, merchant, tags and description. Later each one is changed or deleted on its own. Only accounts in the same currency can share a split. Splitting by category is off while the accounts are split.'**
  String get entryAccountSplitNote;

  /// No description provided for @entryAccountSplitBlocked.
  ///
  /// In en, this message translates to:
  /// **'Splitting by account is off while the categories are split.'**
  String get entryAccountSplitBlocked;

  /// No description provided for @entryAmountErrorEmpty.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount.'**
  String get entryAmountErrorEmpty;

  /// No description provided for @entryAmountErrorFormat.
  ///
  /// In en, this message translates to:
  /// **'Enter the amount with digits and at most one comma or dot, for example 12,50. No thousands separators.'**
  String get entryAmountErrorFormat;

  /// No description provided for @entryAmountErrorDecimals.
  ///
  /// In en, this message translates to:
  /// **'{currency} has {digits, plural, =0{no decimals} =1{1 decimal} other{{digits} decimals}}.'**
  String entryAmountErrorDecimals(String currency, int digits);

  /// No description provided for @entryAmountErrorZero.
  ///
  /// In en, this message translates to:
  /// **'The amount must be more than zero.'**
  String get entryAmountErrorZero;

  /// No description provided for @entryAmountErrorBig.
  ///
  /// In en, this message translates to:
  /// **'This amount is too large.'**
  String get entryAmountErrorBig;

  /// No description provided for @entryAccountLabel.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get entryAccountLabel;

  /// No description provided for @entryNoAccountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your accounts first'**
  String get entryNoAccountsTitle;

  /// No description provided for @entryNoAccountsBody.
  ///
  /// In en, this message translates to:
  /// **'Transactions are added to one of the accounts you added under Choose accounts.'**
  String get entryNoAccountsBody;

  /// No description provided for @entryCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get entryCategoryLabel;

  /// No description provided for @entryCategoryChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a category'**
  String get entryCategoryChoose;

  /// No description provided for @entryBudgetLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left in {category}'**
  String entryBudgetLeft(String amount, String category);

  /// No description provided for @entryBudgetOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} over budget in {category}'**
  String entryBudgetOver(String amount, String category);

  /// No description provided for @entryCategoryRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a category.'**
  String get entryCategoryRequired;

  /// No description provided for @entrySplitButton.
  ///
  /// In en, this message translates to:
  /// **'Split between categories'**
  String get entrySplitButton;

  /// No description provided for @entrySplitAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a part'**
  String get entrySplitAdd;

  /// No description provided for @entrySplitRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove this part'**
  String get entrySplitRemove;

  /// No description provided for @entrySplitAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Part {number}'**
  String entrySplitAmountLabel(int number);

  /// No description provided for @entrySplitCategoryChoose.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get entrySplitCategoryChoose;

  /// No description provided for @entrySplitLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} still to assign'**
  String entrySplitLeft(String amount);

  /// No description provided for @entrySplitOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} too much'**
  String entrySplitOver(String amount);

  /// No description provided for @entrySplitFits.
  ///
  /// In en, this message translates to:
  /// **'The parts add up to the total.'**
  String get entrySplitFits;

  /// No description provided for @entrySplitNeedTotal.
  ///
  /// In en, this message translates to:
  /// **'Enter the total amount above first.'**
  String get entrySplitNeedTotal;

  /// No description provided for @entrySplitNeedAmounts.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount for every part.'**
  String get entrySplitNeedAmounts;

  /// No description provided for @entrySplitNeedCategories.
  ///
  /// In en, this message translates to:
  /// **'Choose a category for every part.'**
  String get entrySplitNeedCategories;

  /// No description provided for @entrySplitSumError.
  ///
  /// In en, this message translates to:
  /// **'The parts add up to {parts}, but the total is {total}.'**
  String entrySplitSumError(String parts, String total);

  /// No description provided for @entryNoCategoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'No categories downloaded yet'**
  String get entryNoCategoriesTitle;

  /// No description provided for @entryNoCategoriesBody.
  ///
  /// In en, this message translates to:
  /// **'Categories are downloaded when the app is connected to your server. Go back, pull down on the home screen and try again.'**
  String get entryNoCategoriesBody;

  /// No description provided for @entryDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get entryDateLabel;

  /// No description provided for @entryDateToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get entryDateToday;

  /// No description provided for @entryDateYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get entryDateYesterday;

  /// No description provided for @entryDatePick.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get entryDatePick;

  /// No description provided for @entryNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get entryNoteLabel;

  /// No description provided for @entryNoteHelper.
  ///
  /// In en, this message translates to:
  /// **'If you leave this empty, the category name is used.'**
  String get entryNoteHelper;

  /// No description provided for @entryNoteHelperTransfer.
  ///
  /// In en, this message translates to:
  /// **'If you leave this empty, the transactions are named \"Transfer to …\" and \"Transfer from …\".'**
  String get entryNoteHelperTransfer;

  /// No description provided for @entrySave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get entrySave;

  /// No description provided for @entrySaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get entrySaving;

  /// No description provided for @entrySaveError.
  ///
  /// In en, this message translates to:
  /// **'The transaction could not be saved on this phone. Nothing was changed. Try again.'**
  String get entrySaveError;

  /// No description provided for @categoryPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a category'**
  String get categoryPickerTitle;

  /// No description provided for @categoryPickerSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get categoryPickerSelected;

  /// No description provided for @entrySavedSending.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. Sending to Sure…'**
  String get entrySavedSending;

  /// No description provided for @entrySent.
  ///
  /// In en, this message translates to:
  /// **'Saved and sent to Sure ✓'**
  String get entrySent;

  /// No description provided for @entryResultSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone.'**
  String get entryResultSaved;

  /// No description provided for @entryResultOffline.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. The server is not reachable, so it was not sent.'**
  String get entryResultOffline;

  /// No description provided for @entryResultKey.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. Not sent: the key does not work. See the home screen.'**
  String get entryResultKey;

  /// No description provided for @entryResultLogin.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. Not sent: the login does not work. See the home screen.'**
  String get entryResultLogin;

  /// No description provided for @entryResultWrongFamily.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. Not sent: this address belongs to a different Sure family.'**
  String get entryResultWrongFamily;

  /// No description provided for @entryResultBusy.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. Not sent: the server is busy. Try again in a few minutes.'**
  String get entryResultBusy;

  /// No description provided for @entryResultServer.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. Not sent: the server did not answer the way Sure does.'**
  String get entryResultServer;

  /// No description provided for @entryResultServerError.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. Sure reported an error, so the app does not know if it arrived. Check that this account is shared with your Sure user with full control.'**
  String get entryResultServerError;

  /// No description provided for @entryResultUncertain.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. The server did not answer, so the app does not know if it arrived.'**
  String get entryResultUncertain;

  /// No description provided for @entryResultRefused.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone, but Sure rejected it ({code}). The transaction is kept and needs your attention.'**
  String entryResultRefused(String code);

  /// No description provided for @entryResultGone.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. It cannot be sent: its account, category, tag or merchant no longer exists on the server. It needs your attention.'**
  String get entryResultGone;

  /// No description provided for @entryResultDiffers.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. Sure has it, but with different values. The transaction is kept and needs your attention.'**
  String get entryResultDiffers;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get historyTitle;

  /// No description provided for @historyOpenBody.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String historyOpenBody(String from, String to);

  /// No description provided for @historySearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search transactions'**
  String get historySearchHint;

  /// No description provided for @historySearchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get historySearchClear;

  /// No description provided for @historyFilterButton.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get historyFilterButton;

  /// No description provided for @historyFilterButtonCount.
  ///
  /// In en, this message translates to:
  /// **'Filters, {count} on'**
  String historyFilterButtonCount(int count);

  /// No description provided for @historySortButton.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get historySortButton;

  /// No description provided for @historySortNewest.
  ///
  /// In en, this message translates to:
  /// **'Date, newest first'**
  String get historySortNewest;

  /// No description provided for @historySortOldest.
  ///
  /// In en, this message translates to:
  /// **'Date, oldest first'**
  String get historySortOldest;

  /// No description provided for @historySortLargest.
  ///
  /// In en, this message translates to:
  /// **'Amount, largest first'**
  String get historySortLargest;

  /// No description provided for @historySortSmallest.
  ///
  /// In en, this message translates to:
  /// **'Amount, smallest first'**
  String get historySortSmallest;

  /// No description provided for @historyFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get historyFilterTitle;

  /// No description provided for @historyFilterReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get historyFilterReset;

  /// No description provided for @historyFilterShow.
  ///
  /// In en, this message translates to:
  /// **'Show transactions'**
  String get historyFilterShow;

  /// No description provided for @historyFilterNote.
  ///
  /// In en, this message translates to:
  /// **'Filters look at the months this screen has loaded. Use \"Load one older month\" to search further back.'**
  String get historyFilterNote;

  /// No description provided for @historyFilterAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get historyFilterAccounts;

  /// No description provided for @historyFilterCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get historyFilterCategories;

  /// No description provided for @historyFilterMerchants.
  ///
  /// In en, this message translates to:
  /// **'Merchants'**
  String get historyFilterMerchants;

  /// No description provided for @historyFilterTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get historyFilterTags;

  /// No description provided for @historyFilterSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String historyFilterSelected(int count);

  /// No description provided for @historyFilterNothingToChoose.
  ///
  /// In en, this message translates to:
  /// **'Nothing to choose from yet'**
  String get historyFilterNothingToChoose;

  /// No description provided for @historyFilterType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get historyFilterType;

  /// No description provided for @historyFilterTypeAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get historyFilterTypeAll;

  /// No description provided for @historyFilterTypeExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get historyFilterTypeExpense;

  /// No description provided for @historyFilterTypeIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get historyFilterTypeIncome;

  /// No description provided for @historyFilterTypeTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get historyFilterTypeTransfer;

  /// No description provided for @historyFilterPeriod.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get historyFilterPeriod;

  /// No description provided for @historyPeriodAny.
  ///
  /// In en, this message translates to:
  /// **'Any date'**
  String get historyPeriodAny;

  /// No description provided for @historyPeriodLast7.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get historyPeriodLast7;

  /// No description provided for @historyPeriodLast30.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get historyPeriodLast30;

  /// No description provided for @historyPeriodThis.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get historyPeriodThis;

  /// No description provided for @historyPeriodLast.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get historyPeriodLast;

  /// No description provided for @historyPeriodCustom.
  ///
  /// In en, this message translates to:
  /// **'Choose dates'**
  String get historyPeriodCustom;

  /// No description provided for @historyPeriodFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get historyPeriodFrom;

  /// No description provided for @historyPeriodTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get historyPeriodTo;

  /// No description provided for @historyPeriodNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get historyPeriodNotSet;

  /// No description provided for @historyPeriodClearDate.
  ///
  /// In en, this message translates to:
  /// **'Clear this date'**
  String get historyPeriodClearDate;

  /// No description provided for @historyFilterAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get historyFilterAmount;

  /// No description provided for @historyFilterAmountMin.
  ///
  /// In en, this message translates to:
  /// **'At least'**
  String get historyFilterAmountMin;

  /// No description provided for @historyFilterAmountMax.
  ///
  /// In en, this message translates to:
  /// **'At most'**
  String get historyFilterAmountMax;

  /// No description provided for @historyFilterAmountProblem.
  ///
  /// In en, this message translates to:
  /// **'Not an amount'**
  String get historyFilterAmountProblem;

  /// No description provided for @historyFilterAmountRange.
  ///
  /// In en, this message translates to:
  /// **'The first amount is larger than the second'**
  String get historyFilterAmountRange;

  /// No description provided for @historyChipAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts: {count}'**
  String historyChipAccounts(int count);

  /// No description provided for @historyChipCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories: {count}'**
  String historyChipCategories(int count);

  /// No description provided for @historyChipMerchants.
  ///
  /// In en, this message translates to:
  /// **'Merchants: {count}'**
  String historyChipMerchants(int count);

  /// No description provided for @historyChipTags.
  ///
  /// In en, this message translates to:
  /// **'Tags: {count}'**
  String historyChipTags(int count);

  /// No description provided for @historyChipFrom.
  ///
  /// In en, this message translates to:
  /// **'from {amount}'**
  String historyChipFrom(String amount);

  /// No description provided for @historyChipUpTo.
  ///
  /// In en, this message translates to:
  /// **'up to {amount}'**
  String historyChipUpTo(String amount);

  /// No description provided for @historyChipBetween.
  ///
  /// In en, this message translates to:
  /// **'{min} to {max}'**
  String historyChipBetween(String min, String max);

  /// No description provided for @historyChipRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove filter: {name}'**
  String historyChipRemove(String name);

  /// No description provided for @historyClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear all filters'**
  String get historyClearFilters;

  /// No description provided for @historyNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No transactions match'**
  String get historyNoMatch;

  /// No description provided for @historyNoMatchBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing in the months shown fits your filters. Change them, or load an older month.'**
  String get historyNoMatchBody;

  /// No description provided for @historyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No transactions in this period'**
  String get historyEmpty;

  /// No description provided for @historyEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Transactions you add, and transactions from the web app, appear here. Pull down to download them.'**
  String get historyEmptyBody;

  /// No description provided for @historyWaitingTag.
  ///
  /// In en, this message translates to:
  /// **'Waiting · unsynced for {duration}'**
  String historyWaitingTag(String duration);

  /// No description provided for @historyAttentionTag.
  ///
  /// In en, this message translates to:
  /// **'Needs your attention'**
  String get historyAttentionTag;

  /// What a screen reader says for a day header of the transactions list (issue #101). The header itself shows the day, a dot and the number.
  ///
  /// In en, this message translates to:
  /// **'{day}, {count, plural, =1{1 transaction} other{{count} transactions}}'**
  String historyDayHeading(String day, int count);

  /// What a screen reader says for a day's total in the transactions list, after the day header.
  ///
  /// In en, this message translates to:
  /// **'total {amounts}'**
  String historyDayTotal(String amounts);

  /// No description provided for @historyReadOnlySplitTag.
  ///
  /// In en, this message translates to:
  /// **'Split · change it in the web app'**
  String get historyReadOnlySplitTag;

  /// No description provided for @historyReadOnlyTransferTag.
  ///
  /// In en, this message translates to:
  /// **'Transfer · change it in the web app'**
  String get historyReadOnlyTransferTag;

  /// No description provided for @historyReadOnlyOlderTag.
  ///
  /// In en, this message translates to:
  /// **'Older month · view only'**
  String get historyReadOnlyOlderTag;

  /// No description provided for @historyReadOnlyOlder.
  ///
  /// In en, this message translates to:
  /// **'This transaction is from a month before the current one. The phone only shows older months. Change or delete it in the web app.'**
  String get historyReadOnlyOlder;

  /// No description provided for @historyLoadOlder.
  ///
  /// In en, this message translates to:
  /// **'Load one older month'**
  String get historyLoadOlder;

  /// No description provided for @historyLoadingOlder.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get historyLoadingOlder;

  /// No description provided for @historyOlderEmpty.
  ///
  /// In en, this message translates to:
  /// **'The server has no transactions in that month.'**
  String get historyOlderEmpty;

  /// No description provided for @historyOlderOffline.
  ///
  /// In en, this message translates to:
  /// **'The server cannot be reached. Older months need a connection.'**
  String get historyOlderOffline;

  /// No description provided for @historyOlderProblem.
  ///
  /// In en, this message translates to:
  /// **'Could not load that month. Try again later.'**
  String get historyOlderProblem;

  /// No description provided for @historyOlderNoAccounts.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one account first.'**
  String get historyOlderNoAccounts;

  /// No description provided for @historyReadOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Only shown here'**
  String get historyReadOnlyTitle;

  /// No description provided for @historyReadOnlySplit.
  ///
  /// In en, this message translates to:
  /// **'This transaction is split into parts. The phone only shows it. Change or delete it in the web app.'**
  String get historyReadOnlySplit;

  /// No description provided for @historyReadOnlyTransfer.
  ///
  /// In en, this message translates to:
  /// **'This transaction belongs to a transfer made in the web app. The phone only shows it. Change or delete it in the web app.'**
  String get historyReadOnlyTransfer;

  /// No description provided for @entryEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit transaction'**
  String get entryEditTitle;

  /// No description provided for @entryDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get entryDelete;

  /// No description provided for @entryDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this transaction?'**
  String get entryDeleteConfirmTitle;

  /// No description provided for @entryDeleteConfirmNever.
  ///
  /// In en, this message translates to:
  /// **'It was never sent to Sure, so it is simply removed from this phone.'**
  String get entryDeleteConfirmNever;

  /// No description provided for @entryDeleteConfirmOnServer.
  ///
  /// In en, this message translates to:
  /// **'It is removed from this phone now, and from Sure as soon as the server can be reached.'**
  String get entryDeleteConfirmOnServer;

  /// No description provided for @entryDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted.'**
  String get entryDeleted;

  /// No description provided for @entryDeleteSending.
  ///
  /// In en, this message translates to:
  /// **'Deleted on this phone. Removing it on Sure…'**
  String get entryDeleteSending;

  /// No description provided for @entryDeleteDone.
  ///
  /// In en, this message translates to:
  /// **'Deleted on Sure ✓'**
  String get entryDeleteDone;

  /// No description provided for @entryDeleteWaiting.
  ///
  /// In en, this message translates to:
  /// **'Deleted on this phone. It is removed on Sure as soon as the server can be reached.'**
  String get entryDeleteWaiting;

  /// No description provided for @entryDeleteDecision.
  ///
  /// In en, this message translates to:
  /// **'Not deleted on Sure yet: the transaction was changed in the web app. Open it in “Waiting and problems” to decide.'**
  String get entryDeleteDecision;

  /// No description provided for @entryDeleteProblem.
  ///
  /// In en, this message translates to:
  /// **'Not deleted on Sure yet. “Waiting and problems” shows why.'**
  String get entryDeleteProblem;

  /// No description provided for @entryNotEditable.
  ///
  /// In en, this message translates to:
  /// **'This transaction cannot be changed here.'**
  String get entryNotEditable;

  /// No description provided for @entryGoneTitle.
  ///
  /// In en, this message translates to:
  /// **'This transaction is no longer here'**
  String get entryGoneTitle;

  /// No description provided for @entryGoneBody.
  ///
  /// In en, this message translates to:
  /// **'It was removed. Go back to see the list.'**
  String get entryGoneBody;

  /// No description provided for @entryMoveNote.
  ///
  /// In en, this message translates to:
  /// **'Moving a transaction to another account deletes it in Sure and creates it again in the new account. That is done when the server can be reached.'**
  String get entryMoveNote;

  /// No description provided for @entryFromServerNote.
  ///
  /// In en, this message translates to:
  /// **'Starting from the version on the server.'**
  String get entryFromServerNote;

  /// No description provided for @resolveTitle.
  ///
  /// In en, this message translates to:
  /// **'Decide'**
  String get resolveTitle;

  /// No description provided for @resolveConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'Changed in two places'**
  String get resolveConflictTitle;

  /// No description provided for @resolveConflictBody.
  ///
  /// In en, this message translates to:
  /// **'This transaction was changed in the web app after the phone last looked, and you changed it on this phone as well. Nothing was sent. Choose which version to keep.'**
  String get resolveConflictBody;

  /// No description provided for @resolveDiffersTitle.
  ///
  /// In en, this message translates to:
  /// **'Sure has other values'**
  String get resolveDiffersTitle;

  /// No description provided for @resolveDiffersBody.
  ///
  /// In en, this message translates to:
  /// **'Sure has this transaction, but with other values than the phone has. Nothing was changed on the server. Choose which version to keep.'**
  String get resolveDiffersBody;

  /// No description provided for @resolvePhoneVersion.
  ///
  /// In en, this message translates to:
  /// **'On this phone'**
  String get resolvePhoneVersion;

  /// No description provided for @resolveServerVersion.
  ///
  /// In en, this message translates to:
  /// **'On the server'**
  String get resolveServerVersion;

  /// No description provided for @resolveNote.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get resolveNote;

  /// No description provided for @resolveKeepPhone.
  ///
  /// In en, this message translates to:
  /// **'Keep phone version'**
  String get resolveKeepPhone;

  /// No description provided for @resolveKeepPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'Sends the values from this phone to Sure and replaces what is there.'**
  String get resolveKeepPhoneHint;

  /// No description provided for @resolveKeepServer.
  ///
  /// In en, this message translates to:
  /// **'Keep server version'**
  String get resolveKeepServer;

  /// No description provided for @resolveKeepServerHint.
  ///
  /// In en, this message translates to:
  /// **'Takes over what Sure has. The changes on this phone are dropped.'**
  String get resolveKeepServerHint;

  /// No description provided for @resolveEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit…'**
  String get resolveEdit;

  /// No description provided for @resolveEditHint.
  ///
  /// In en, this message translates to:
  /// **'Start from the server version and change it.'**
  String get resolveEditHint;

  /// No description provided for @resolveGoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Deleted in the web app'**
  String get resolveGoneTitle;

  /// No description provided for @resolveGoneBody.
  ///
  /// In en, this message translates to:
  /// **'This transaction no longer exists on the server. It was probably deleted in the web app. You changed it on this phone, so the app asks instead of guessing.'**
  String get resolveGoneBody;

  /// No description provided for @resolveRecreate.
  ///
  /// In en, this message translates to:
  /// **'Re-create it'**
  String get resolveRecreate;

  /// No description provided for @resolveRecreateHint.
  ///
  /// In en, this message translates to:
  /// **'Creates it again in Sure as a new transaction with the values from this phone.'**
  String get resolveRecreateHint;

  /// No description provided for @resolveDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get resolveDiscard;

  /// No description provided for @resolveDiscardHint.
  ///
  /// In en, this message translates to:
  /// **'Removes the transaction from this phone. Nothing is sent.'**
  String get resolveDiscardHint;

  /// No description provided for @resolveDiscardConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard this transaction?'**
  String get resolveDiscardConfirmTitle;

  /// No description provided for @resolveDiscardConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'It is removed from this phone. It no longer exists on the server either.'**
  String get resolveDiscardConfirmBody;

  /// No description provided for @resolveDeleteConflictTitle.
  ///
  /// In en, this message translates to:
  /// **'Changed in the web app'**
  String get resolveDeleteConflictTitle;

  /// No description provided for @resolveDeleteConflictBody.
  ///
  /// In en, this message translates to:
  /// **'You deleted this transaction on this phone, but it was changed in the web app after the phone last looked. Nothing was deleted on the server.'**
  String get resolveDeleteConflictBody;

  /// No description provided for @resolveDeleteAnyway.
  ///
  /// In en, this message translates to:
  /// **'Delete anyway'**
  String get resolveDeleteAnyway;

  /// No description provided for @resolveKeepIt.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get resolveKeepIt;

  /// No description provided for @resolveKeepItHint.
  ///
  /// In en, this message translates to:
  /// **'Keeps the version from the server.'**
  String get resolveKeepItHint;

  /// No description provided for @resolveAccountGoneTitle.
  ///
  /// In en, this message translates to:
  /// **'The account is gone'**
  String get resolveAccountGoneTitle;

  /// No description provided for @resolveAccountGoneBody.
  ///
  /// In en, this message translates to:
  /// **'The account of this transaction no longer exists on the server, so the transaction was not sent. Choose another account.'**
  String get resolveAccountGoneBody;

  /// No description provided for @resolveCategoryGoneTitle.
  ///
  /// In en, this message translates to:
  /// **'The category is gone'**
  String get resolveCategoryGoneTitle;

  /// No description provided for @resolveCategoryGoneBody.
  ///
  /// In en, this message translates to:
  /// **'The category of this transaction no longer exists on the server, so the transaction was not sent. Choose another category.'**
  String get resolveCategoryGoneBody;

  /// No description provided for @resolveUseAccount.
  ///
  /// In en, this message translates to:
  /// **'Use this account'**
  String get resolveUseAccount;

  /// No description provided for @resolveUseCategory.
  ///
  /// In en, this message translates to:
  /// **'Use this category'**
  String get resolveUseCategory;

  /// No description provided for @resolveNoAccounts.
  ///
  /// In en, this message translates to:
  /// **'There is no other account with the same currency. Add accounts under Choose accounts first.'**
  String get resolveNoAccounts;

  /// No description provided for @resolveSaved.
  ///
  /// In en, this message translates to:
  /// **'Done. The transaction goes up as soon as the server can be reached.'**
  String get resolveSaved;

  /// No description provided for @resolveSavedDiscarded.
  ///
  /// In en, this message translates to:
  /// **'Discarded.'**
  String get resolveSavedDiscarded;

  /// No description provided for @resolveSavedServer.
  ///
  /// In en, this message translates to:
  /// **'Kept the server version.'**
  String get resolveSavedServer;

  /// No description provided for @resolveGone.
  ///
  /// In en, this message translates to:
  /// **'This transaction is no longer here.'**
  String get resolveGone;

  /// No description provided for @waitingTapToChange.
  ///
  /// In en, this message translates to:
  /// **'Tap to change or delete.'**
  String get waitingTapToChange;

  /// No description provided for @waitingTapToDecide.
  ///
  /// In en, this message translates to:
  /// **'Tap to decide what to do.'**
  String get waitingTapToDecide;

  /// No description provided for @entryStatusUpdateWaiting.
  ///
  /// In en, this message translates to:
  /// **'Your change is waiting to be sent.'**
  String get entryStatusUpdateWaiting;

  /// No description provided for @entryStatusDeleteWaiting.
  ///
  /// In en, this message translates to:
  /// **'You deleted this transaction. The delete is waiting to be sent.'**
  String get entryStatusDeleteWaiting;

  /// No description provided for @entryStatusConflict.
  ///
  /// In en, this message translates to:
  /// **'Changed in the web app and on this phone. Nothing was sent.'**
  String get entryStatusConflict;

  /// No description provided for @entryStatusGoneOnServer.
  ///
  /// In en, this message translates to:
  /// **'Deleted in the web app, but you changed it on this phone.'**
  String get entryStatusGoneOnServer;

  /// No description provided for @entryStatusDeleteConflict.
  ///
  /// In en, this message translates to:
  /// **'You deleted it here, but it was changed in the web app. Nothing was deleted on the server.'**
  String get entryStatusDeleteConflict;

  /// No description provided for @entryStatusReadOnly.
  ///
  /// In en, this message translates to:
  /// **'Only shown here.'**
  String get entryStatusReadOnly;

  /// No description provided for @homeRecentHeading.
  ///
  /// In en, this message translates to:
  /// **'Recent transactions'**
  String get homeRecentHeading;

  /// No description provided for @homeRecentSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get homeRecentSeeAll;

  /// No description provided for @homeRecentEmpty.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet in the accounts listed here.'**
  String get homeRecentEmpty;

  /// No description provided for @entryResultConflict.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. This transaction was also changed or deleted in the web app, so nothing was sent. It needs your attention.'**
  String get entryResultConflict;

  /// No description provided for @entryStatusDeleteRejected.
  ///
  /// In en, this message translates to:
  /// **'Sure refused to delete this transaction. It is kept here until you try again.'**
  String get entryStatusDeleteRejected;

  /// No description provided for @entryStatusSplitRefused.
  ///
  /// In en, this message translates to:
  /// **'Sure would not split this transaction (it may be pending or a transfer there). Open it and take the split away, or split it in the web app.'**
  String get entryStatusSplitRefused;

  /// No description provided for @entryStatusSplitDiffers.
  ///
  /// In en, this message translates to:
  /// **'Sure already has a split of this transaction with other parts. Open it and take the split away, or look at it in the web app.'**
  String get entryStatusSplitDiffers;

  /// No description provided for @categoryPickerOrder.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get categoryPickerOrder;

  /// No description provided for @categorySortUse.
  ///
  /// In en, this message translates to:
  /// **'Most used first'**
  String get categorySortUse;

  /// No description provided for @categorySortName.
  ///
  /// In en, this message translates to:
  /// **'By name'**
  String get categorySortName;

  /// No description provided for @categoryPickerNoUse.
  ///
  /// In en, this message translates to:
  /// **'Used in the last 90 days, counted on this phone.'**
  String get categoryPickerNoUse;

  /// No description provided for @entryMerchantLabel.
  ///
  /// In en, this message translates to:
  /// **'Merchant (optional)'**
  String get entryMerchantLabel;

  /// No description provided for @entryMerchantChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a merchant'**
  String get entryMerchantChoose;

  /// No description provided for @entryMerchantUnknown.
  ///
  /// In en, this message translates to:
  /// **'Another merchant'**
  String get entryMerchantUnknown;

  /// No description provided for @entryMerchantNewMark.
  ///
  /// In en, this message translates to:
  /// **'{name} (new)'**
  String entryMerchantNewMark(String name);

  /// No description provided for @entryMerchantSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Suggested from the notification, which said “{original}”. Tap one to choose:'**
  String entryMerchantSuggestion(String original);

  /// No description provided for @entryMerchantUseOriginal.
  ///
  /// In en, this message translates to:
  /// **'Use “{name}” (new)'**
  String entryMerchantUseOriginal(String name);

  /// No description provided for @entrySimilarTitle.
  ///
  /// In en, this message translates to:
  /// **'Like your transaction of {date}:'**
  String entrySimilarTitle(String date);

  /// No description provided for @entrySimilarUse.
  ///
  /// In en, this message translates to:
  /// **'Use these'**
  String get entrySimilarUse;

  /// No description provided for @entrySimilarDismiss.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get entrySimilarDismiss;

  /// No description provided for @entryDeletedMark.
  ///
  /// In en, this message translates to:
  /// **'{name} (deleted)'**
  String entryDeletedMark(String name);

  /// No description provided for @merchantPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a merchant'**
  String get merchantPickerTitle;

  /// No description provided for @merchantPickerSearch.
  ///
  /// In en, this message translates to:
  /// **'Search, or type a new name'**
  String get merchantPickerSearch;

  /// No description provided for @merchantPickerNew.
  ///
  /// In en, this message translates to:
  /// **'Add “{name}” as a new merchant'**
  String merchantPickerNew(String name);

  /// No description provided for @merchantPickerNewHint.
  ///
  /// In en, this message translates to:
  /// **'It is created on the server when the transaction is sent.'**
  String get merchantPickerNewHint;

  /// No description provided for @merchantPickerNone.
  ///
  /// In en, this message translates to:
  /// **'No merchant'**
  String get merchantPickerNone;

  /// No description provided for @merchantPickerCannotClear.
  ///
  /// In en, this message translates to:
  /// **'A merchant that is already on the server can be replaced, but not removed (Sure does not allow it).'**
  String get merchantPickerCannotClear;

  /// No description provided for @merchantPickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no merchants yet. Type a name to add one.'**
  String get merchantPickerEmpty;

  /// No description provided for @entryTagsLabel.
  ///
  /// In en, this message translates to:
  /// **'Tags (optional)'**
  String get entryTagsLabel;

  /// No description provided for @entryTagsChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose tags'**
  String get entryTagsChoose;

  /// No description provided for @entryTagUnknown.
  ///
  /// In en, this message translates to:
  /// **'Another tag'**
  String get entryTagUnknown;

  /// No description provided for @tagPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose tags'**
  String get tagPickerTitle;

  /// No description provided for @tagPickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no tags yet. Type a name above to create one.'**
  String get tagPickerEmpty;

  /// No description provided for @tagPickerSearch.
  ///
  /// In en, this message translates to:
  /// **'Find or create a tag'**
  String get tagPickerSearch;

  /// No description provided for @tagPickerCreate.
  ///
  /// In en, this message translates to:
  /// **'Create the tag “{name}”'**
  String tagPickerCreate(String name);

  /// No description provided for @tagPickerCreateHint.
  ///
  /// In en, this message translates to:
  /// **'It is made on the server with the next sync, so this works offline too.'**
  String get tagPickerCreateHint;

  /// No description provided for @tagPickerNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No tag has this name.'**
  String get tagPickerNoMatch;

  /// No description provided for @entryTagNewMark.
  ///
  /// In en, this message translates to:
  /// **'{name} (new)'**
  String entryTagNewMark(String name);

  /// No description provided for @tagPickerDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get tagPickerDone;

  /// No description provided for @entryNoteSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Earlier descriptions'**
  String get entryNoteSuggestions;

  /// No description provided for @entryQuickCategories.
  ///
  /// In en, this message translates to:
  /// **'Most used categories'**
  String get entryQuickCategories;

  /// No description provided for @entryStatusTagGone.
  ///
  /// In en, this message translates to:
  /// **'A tag of this transaction no longer exists on the server, so it is not sent.'**
  String get entryStatusTagGone;

  /// No description provided for @entryStatusMerchantGone.
  ///
  /// In en, this message translates to:
  /// **'The merchant of this transaction no longer exists on the server, so it is not sent.'**
  String get entryStatusMerchantGone;

  /// No description provided for @entryStatusMerchantRejected.
  ///
  /// In en, this message translates to:
  /// **'Sure did not accept the new merchant of this transaction, so it is not sent.'**
  String get entryStatusMerchantRejected;

  /// No description provided for @entryStatusMerchantUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The new merchant could not be created yet. It is tried again with the next sync.'**
  String get entryStatusMerchantUnavailable;

  /// No description provided for @entryStatusTagRejected.
  ///
  /// In en, this message translates to:
  /// **'Sure did not accept a new tag of this transaction, so it is not sent.'**
  String get entryStatusTagRejected;

  /// No description provided for @entryStatusTagUnavailable.
  ///
  /// In en, this message translates to:
  /// **'A new tag could not be created yet. It is tried again with the next sync.'**
  String get entryStatusTagUnavailable;

  /// No description provided for @resolveTagRejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'A new tag was not accepted'**
  String get resolveTagRejectedTitle;

  /// No description provided for @resolveTagRejectedBody.
  ///
  /// In en, this message translates to:
  /// **'Sure did not accept a new tag of this transaction, so the transaction was not sent. Send it without the new tags, or edit the transaction.'**
  String get resolveTagRejectedBody;

  /// No description provided for @resolveRemoveNewTags.
  ///
  /// In en, this message translates to:
  /// **'Remove the new tags'**
  String get resolveRemoveNewTags;

  /// No description provided for @resolveTagGoneTitle.
  ///
  /// In en, this message translates to:
  /// **'A tag is gone'**
  String get resolveTagGoneTitle;

  /// No description provided for @resolveTagGoneBody.
  ///
  /// In en, this message translates to:
  /// **'A tag of this transaction no longer exists on the server, so the transaction was not sent. Remove the missing tag, or edit the transaction.'**
  String get resolveTagGoneBody;

  /// No description provided for @resolveRemoveTags.
  ///
  /// In en, this message translates to:
  /// **'Remove the missing tags'**
  String get resolveRemoveTags;

  /// No description provided for @resolveMerchantGoneTitle.
  ///
  /// In en, this message translates to:
  /// **'The merchant is gone'**
  String get resolveMerchantGoneTitle;

  /// No description provided for @resolveMerchantGoneBody.
  ///
  /// In en, this message translates to:
  /// **'The merchant of this transaction no longer exists on the server, so the transaction was not sent. Choose another merchant.'**
  String get resolveMerchantGoneBody;

  /// No description provided for @resolveMerchantRejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'The new merchant was not accepted'**
  String get resolveMerchantRejectedTitle;

  /// No description provided for @resolveMerchantRejectedBody.
  ///
  /// In en, this message translates to:
  /// **'Sure did not accept the new merchant of this transaction, so the transaction was not sent. Choose another merchant, or send it without one.'**
  String get resolveMerchantRejectedBody;

  /// No description provided for @resolveUseMerchant.
  ///
  /// In en, this message translates to:
  /// **'Use this merchant'**
  String get resolveUseMerchant;

  /// No description provided for @resolveNoMerchant.
  ///
  /// In en, this message translates to:
  /// **'Send without a merchant'**
  String get resolveNoMerchant;

  /// No description provided for @shortcutsHeading.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts'**
  String get shortcutsHeading;

  /// No description provided for @shortcutsManage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get shortcutsManage;

  /// No description provided for @shortcutsEmpty.
  ///
  /// In en, this message translates to:
  /// **'A shortcut is a button for a place you go often, or a transfer you make often. It fills in the account, category, merchant, description and tags for you, and the amount too if you want, so you only type what is left.'**
  String get shortcutsEmpty;

  /// No description provided for @shortcutsAddFirst.
  ///
  /// In en, this message translates to:
  /// **'Create a shortcut'**
  String get shortcutsAddFirst;

  /// No description provided for @shortcutsTitle.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts'**
  String get shortcutsTitle;

  /// No description provided for @shortcutsIntro.
  ///
  /// In en, this message translates to:
  /// **'Tap a shortcut on the home screen to open the transaction form already filled in. Drag the handle to change the order.'**
  String get shortcutsIntro;

  /// No description provided for @shortcutsNone.
  ///
  /// In en, this message translates to:
  /// **'You have no shortcuts yet.'**
  String get shortcutsNone;

  /// No description provided for @shortcutsAdd.
  ///
  /// In en, this message translates to:
  /// **'New shortcut'**
  String get shortcutsAdd;

  /// No description provided for @widgetSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Widget'**
  String get widgetSettingsTitle;

  /// No description provided for @widgetSettingsPreview.
  ///
  /// In en, this message translates to:
  /// **'How the widget will look'**
  String get widgetSettingsPreview;

  /// No description provided for @widgetSettingsFits.
  ///
  /// In en, this message translates to:
  /// **'Everything fits at the widget\'s size.'**
  String get widgetSettingsFits;

  /// No description provided for @widgetSettingsHidden.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 thing does not fit} other{{count} things do not fit}} at the widget\'s size. Untick something, or make the widget bigger on the home screen.'**
  String widgetSettingsHidden(int count);

  /// No description provided for @widgetSettingsNoData.
  ///
  /// In en, this message translates to:
  /// **'Open Sure Companion once, so the widget knows your accounts and shortcuts.'**
  String get widgetSettingsNoData;

  /// No description provided for @widgetSettingsBalances.
  ///
  /// In en, this message translates to:
  /// **'Balances'**
  String get widgetSettingsBalances;

  /// No description provided for @widgetSettingsLocked.
  ///
  /// In en, this message translates to:
  /// **'The app lock is on, so widgets do not show balances.'**
  String get widgetSettingsLocked;

  /// No description provided for @widgetSettingsNoAccounts.
  ///
  /// In en, this message translates to:
  /// **'No accounts on the app\'s home screen yet.'**
  String get widgetSettingsNoAccounts;

  /// No description provided for @widgetSettingsTotal.
  ///
  /// In en, this message translates to:
  /// **'Show one total'**
  String get widgetSettingsTotal;

  /// No description provided for @widgetSettingsTotalCurrencies.
  ///
  /// In en, this message translates to:
  /// **'Only for accounts in the same currency'**
  String get widgetSettingsTotalCurrencies;

  /// No description provided for @widgetSettingsButtons.
  ///
  /// In en, this message translates to:
  /// **'Buttons'**
  String get widgetSettingsButtons;

  /// No description provided for @widgetSettingsNew.
  ///
  /// In en, this message translates to:
  /// **'New transaction'**
  String get widgetSettingsNew;

  /// No description provided for @widgetSettingsDrafts.
  ///
  /// In en, this message translates to:
  /// **'Drafts'**
  String get widgetSettingsDrafts;

  /// No description provided for @widgetSettingsShortcut.
  ///
  /// In en, this message translates to:
  /// **'Shortcut'**
  String get widgetSettingsShortcut;

  /// No description provided for @widgetSettingsNoShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts you save in the app can be added here too.'**
  String get widgetSettingsNoShortcuts;

  /// No description provided for @widgetSettingsNames.
  ///
  /// In en, this message translates to:
  /// **'Names under the buttons'**
  String get widgetSettingsNames;

  /// No description provided for @widgetSettingsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Choose at least one balance or button.'**
  String get widgetSettingsEmpty;

  /// No description provided for @widgetSettingsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Try again.'**
  String get widgetSettingsFailed;

  /// No description provided for @widgetShortcutGone.
  ///
  /// In en, this message translates to:
  /// **'This widget points at a shortcut that was deleted. Open the widget\'s settings to choose another: press and hold it on the home screen.'**
  String get widgetShortcutGone;

  /// No description provided for @widgetAccountGone.
  ///
  /// In en, this message translates to:
  /// **'This widget shows an account that is no longer on the home screen. Open the widget\'s settings to choose others: press and hold it on the home screen.'**
  String get widgetAccountGone;

  /// No description provided for @shortcutsProblemMark.
  ///
  /// In en, this message translates to:
  /// **'Needs your attention'**
  String get shortcutsProblemMark;

  /// No description provided for @shortcutUseTooltip.
  ///
  /// In en, this message translates to:
  /// **'{label}: new transaction'**
  String shortcutUseTooltip(String label);

  /// No description provided for @shortcutProblemAccount.
  ///
  /// In en, this message translates to:
  /// **'Its account is gone from the server, or it was removed from your accounts in the app.'**
  String get shortcutProblemAccount;

  /// No description provided for @shortcutProblemToAccount.
  ///
  /// In en, this message translates to:
  /// **'The account it moves money to is gone from the server, or it was removed from your accounts in the app.'**
  String get shortcutProblemToAccount;

  /// No description provided for @shortcutProblemCategory.
  ///
  /// In en, this message translates to:
  /// **'Its category was deleted on the server.'**
  String get shortcutProblemCategory;

  /// No description provided for @shortcutProblemMerchant.
  ///
  /// In en, this message translates to:
  /// **'Its merchant was deleted on the server.'**
  String get shortcutProblemMerchant;

  /// No description provided for @shortcutProblemTags.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One of its tags was deleted on the server.} other{{count} of its tags were deleted on the server.}}'**
  String shortcutProblemTags(int count);

  /// No description provided for @shortcutProblemTitle.
  ///
  /// In en, this message translates to:
  /// **'This shortcut needs a change'**
  String get shortcutProblemTitle;

  /// No description provided for @shortcutProblemFix.
  ///
  /// In en, this message translates to:
  /// **'Choose a replacement'**
  String get shortcutProblemFix;

  /// No description provided for @shortcutProblemUseAnyway.
  ///
  /// In en, this message translates to:
  /// **'Use it without the missing parts'**
  String get shortcutProblemUseAnyway;

  /// No description provided for @shortcutSummaryTags.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 tag} other{{count} tags}}'**
  String shortcutSummaryTags(int count);

  /// No description provided for @shortcutSummaryTransfer.
  ///
  /// In en, this message translates to:
  /// **'{from} → {to}'**
  String shortcutSummaryTransfer(String from, String to);

  /// No description provided for @shortcutSummaryNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing is filled in. Open it to choose what it fills in.'**
  String get shortcutSummaryNothing;

  /// No description provided for @shortcutNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New shortcut'**
  String get shortcutNewTitle;

  /// No description provided for @shortcutEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit shortcut'**
  String get shortcutEditTitle;

  /// No description provided for @shortcutLabelLabel.
  ///
  /// In en, this message translates to:
  /// **'Name of the button'**
  String get shortcutLabelLabel;

  /// No description provided for @shortcutLabelHelper.
  ///
  /// In en, this message translates to:
  /// **'For example the shop or the place. At most {max} characters.'**
  String shortcutLabelHelper(int max);

  /// No description provided for @shortcutLabelRequired.
  ///
  /// In en, this message translates to:
  /// **'Give the shortcut a name.'**
  String get shortcutLabelRequired;

  /// No description provided for @shortcutFillsIn.
  ///
  /// In en, this message translates to:
  /// **'What it fills in (all optional)'**
  String get shortcutFillsIn;

  /// No description provided for @shortcutFillsInTransfer.
  ///
  /// In en, this message translates to:
  /// **'What it fills in'**
  String get shortcutFillsInTransfer;

  /// No description provided for @shortcutAccountAny.
  ///
  /// In en, this message translates to:
  /// **'The account I used last'**
  String get shortcutAccountAny;

  /// No description provided for @shortcutAccountLabel.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get shortcutAccountLabel;

  /// No description provided for @shortcutCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get shortcutCategoryLabel;

  /// No description provided for @shortcutCategoryChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a category'**
  String get shortcutCategoryChoose;

  /// No description provided for @shortcutMerchantLabel.
  ///
  /// In en, this message translates to:
  /// **'Merchant'**
  String get shortcutMerchantLabel;

  /// No description provided for @shortcutMerchantChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a merchant'**
  String get shortcutMerchantChoose;

  /// No description provided for @shortcutNoteLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get shortcutNoteLabel;

  /// No description provided for @shortcutAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount (optional)'**
  String get shortcutAmountLabel;

  /// No description provided for @shortcutAmountHelper.
  ///
  /// In en, this message translates to:
  /// **'Filled in for you when you tap the button. You can still change it there.'**
  String get shortcutAmountHelper;

  /// No description provided for @shortcutAmountNeedsAccount.
  ///
  /// In en, this message translates to:
  /// **'Choose an account first: the amount is in that account\'s currency.'**
  String get shortcutAmountNeedsAccount;

  /// No description provided for @shortcutFromRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose the account the money leaves.'**
  String get shortcutFromRequired;

  /// No description provided for @shortcutTagsLabel.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get shortcutTagsLabel;

  /// No description provided for @shortcutTagsChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose tags'**
  String get shortcutTagsChoose;

  /// No description provided for @shortcutClear.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get shortcutClear;

  /// No description provided for @shortcutGoneValue.
  ///
  /// In en, this message translates to:
  /// **'Not available any more'**
  String get shortcutGoneValue;

  /// No description provided for @shortcutReplaceRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a replacement, or remove it.'**
  String get shortcutReplaceRequired;

  /// No description provided for @shortcutSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get shortcutSave;

  /// No description provided for @shortcutSaved.
  ///
  /// In en, this message translates to:
  /// **'Shortcut saved.'**
  String get shortcutSaved;

  /// No description provided for @shortcutSaveError.
  ///
  /// In en, this message translates to:
  /// **'The shortcut could not be saved. Please try again.'**
  String get shortcutSaveError;

  /// No description provided for @shortcutDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete shortcut'**
  String get shortcutDelete;

  /// No description provided for @shortcutDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this shortcut?'**
  String get shortcutDeleteConfirmTitle;

  /// No description provided for @shortcutDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Only the button is removed. Transactions you made with it stay.'**
  String get shortcutDeleteConfirmBody;

  /// No description provided for @shortcutDeleted.
  ///
  /// In en, this message translates to:
  /// **'Shortcut deleted.'**
  String get shortcutDeleted;

  /// No description provided for @shortcutGoneBody.
  ///
  /// In en, this message translates to:
  /// **'This shortcut no longer exists.'**
  String get shortcutGoneBody;

  /// No description provided for @settingsSectionSync.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get settingsSectionSync;

  /// No description provided for @settingsBackgroundTitle.
  ///
  /// In en, this message translates to:
  /// **'Check in the background'**
  String get settingsBackgroundTitle;

  /// No description provided for @settingsBackgroundShort.
  ///
  /// In en, this message translates to:
  /// **'Android may wake the app to send waiting transactions.'**
  String get settingsBackgroundShort;

  /// No description provided for @settingsBackgroundSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Every few hours Android may wake the app to send waiting transactions. You get a notification only if something needs you: transactions waiting for more than a day, transactions that need your attention, or a key the server refuses. The notification never shows amounts or names. Android decides the exact times.'**
  String get settingsBackgroundSubtitle;

  /// No description provided for @settingsBackgroundNeedsPermission.
  ///
  /// In en, this message translates to:
  /// **'The check stayed off, because notifications are not allowed. Allow notifications for Sure Companion in Android\'s settings, then switch it on again.'**
  String get settingsBackgroundNeedsPermission;

  /// No description provided for @settingsBackgroundFailed.
  ///
  /// In en, this message translates to:
  /// **'The background check could not be changed. Please try again.'**
  String get settingsBackgroundFailed;

  /// No description provided for @backgroundAlertTitle.
  ///
  /// In en, this message translates to:
  /// **'Sure Companion'**
  String get backgroundAlertTitle;

  /// No description provided for @backgroundAlertNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'Some transactions need your attention. Open the app to look at them.'**
  String get backgroundAlertNeedsAttention;

  /// No description provided for @backgroundAlertKeyProblem.
  ///
  /// In en, this message translates to:
  /// **'Waiting transactions cannot be sent: the server refuses the key. Open the app to see why.'**
  String get backgroundAlertKeyProblem;

  /// No description provided for @backgroundAlertWaitingLong.
  ///
  /// In en, this message translates to:
  /// **'Some transactions have been waiting to be sent for more than a day. Open the app to send them.'**
  String get backgroundAlertWaitingLong;

  /// No description provided for @backgroundAlertChannelName.
  ///
  /// In en, this message translates to:
  /// **'Transactions not sent'**
  String get backgroundAlertChannelName;

  /// No description provided for @backgroundAlertChannelDescription.
  ///
  /// In en, this message translates to:
  /// **'A warning when transactions have not reached the server for a long time or need your attention.'**
  String get backgroundAlertChannelDescription;

  /// No description provided for @draftsHeading.
  ///
  /// In en, this message translates to:
  /// **'Drafts'**
  String get draftsHeading;

  /// No description provided for @draftsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{(1 item)} other{({count} items)}}'**
  String draftsCount(int count);

  /// No description provided for @draftsCountShown.
  ///
  /// In en, this message translates to:
  /// **'(1 item shown and {more} more)'**
  String draftsCountShown(int more);

  /// No description provided for @draftsShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get draftsShowAll;

  /// No description provided for @draftsShowFewer.
  ///
  /// In en, this message translates to:
  /// **'Show fewer'**
  String get draftsShowFewer;

  /// No description provided for @draftNoAmount.
  ///
  /// In en, this message translates to:
  /// **'No amount'**
  String get draftNoAmount;

  /// No description provided for @draftReminder.
  ///
  /// In en, this message translates to:
  /// **'Payment message'**
  String get draftReminder;

  /// No description provided for @draftFromNotificationTooltip.
  ///
  /// In en, this message translates to:
  /// **'Made from a notification'**
  String get draftFromNotificationTooltip;

  /// No description provided for @draftUntitled.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get draftUntitled;

  /// No description provided for @entrySaveAsDraft.
  ///
  /// In en, this message translates to:
  /// **'Save as draft'**
  String get entrySaveAsDraft;

  /// No description provided for @entryDraftTitle.
  ///
  /// In en, this message translates to:
  /// **'Finish draft'**
  String get entryDraftTitle;

  /// No description provided for @entryDraftSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved as draft. It stays on this phone until you finish it.'**
  String get entryDraftSaved;

  /// No description provided for @entryDraftSaveError.
  ///
  /// In en, this message translates to:
  /// **'The draft could not be saved on this phone. Try again.'**
  String get entryDraftSaveError;

  /// No description provided for @entryDraftGone.
  ///
  /// In en, this message translates to:
  /// **'This draft was deleted meanwhile.'**
  String get entryDraftGone;

  /// No description provided for @entryDraftAmountOtherCurrency.
  ///
  /// In en, this message translates to:
  /// **'The draft says {amount}. Pick an account in that currency, or type the amount.'**
  String entryDraftAmountOtherCurrency(String amount);

  /// No description provided for @entryDraftSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'From the notification'**
  String get entryDraftSourceTitle;

  /// No description provided for @entryDraftSourceNote.
  ///
  /// In en, this message translates to:
  /// **'Only you see this text. It is never sent to Sure and is deleted with the draft.'**
  String get entryDraftSourceNote;

  /// No description provided for @draftDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete draft'**
  String get draftDelete;

  /// No description provided for @draftDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this draft?'**
  String get draftDeleteConfirmTitle;

  /// No description provided for @draftDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'It was never sent to Sure. It is simply removed from this phone.'**
  String get draftDeleteConfirmBody;

  /// No description provided for @draftDeleted.
  ///
  /// In en, this message translates to:
  /// **'Draft deleted.'**
  String get draftDeleted;

  /// No description provided for @settingsNotificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment notifications'**
  String get settingsNotificationsTitle;

  /// No description provided for @settingsNotificationsSubtitleOn.
  ///
  /// In en, this message translates to:
  /// **'On: messages of the apps you chose become drafts'**
  String get settingsNotificationsSubtitleOn;

  /// No description provided for @settingsNotificationsSubtitleOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsNotificationsSubtitleOff;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment notifications'**
  String get notificationsTitle;

  /// No description provided for @notificationsIntro.
  ///
  /// In en, this message translates to:
  /// **'Sure Companion can read the notifications of apps you choose, for example Google Wallet or your bank app, and turn each payment message into a draft for you to finish. Android only offers one permission for this, and it shows the app every notification. So Sure Companion drops the notifications of all other apps at once, without reading them, keeps only the title and text of the apps you chose, stores them encrypted on this phone, and never sends them anywhere.'**
  String get notificationsIntro;

  /// No description provided for @notificationsShort.
  ///
  /// In en, this message translates to:
  /// **'Payment messages of the apps you choose become drafts. Kept on this phone only.'**
  String get notificationsShort;

  /// No description provided for @notificationsSwitch.
  ///
  /// In en, this message translates to:
  /// **'Read payment notifications'**
  String get notificationsSwitch;

  /// No description provided for @notificationsAccessGranted.
  ///
  /// In en, this message translates to:
  /// **'Notification access: allowed'**
  String get notificationsAccessGranted;

  /// No description provided for @notificationsAccessMissing.
  ///
  /// In en, this message translates to:
  /// **'Notification access: not allowed yet'**
  String get notificationsAccessMissing;

  /// No description provided for @notificationsAccessHelp.
  ///
  /// In en, this message translates to:
  /// **'Tap \"Open Android settings\" and switch on Sure Companion. If the switch is greyed out (Android does that for apps installed from a file): open \"App info\", tap the menu (⋮) at the top right, choose \"Allow restricted settings\", then try again.'**
  String get notificationsAccessHelp;

  /// No description provided for @notificationsOpenAccess.
  ///
  /// In en, this message translates to:
  /// **'Open Android settings'**
  String get notificationsOpenAccess;

  /// No description provided for @notificationsOpenAppInfo.
  ///
  /// In en, this message translates to:
  /// **'App info'**
  String get notificationsOpenAppInfo;

  /// No description provided for @notificationsOffHint.
  ///
  /// In en, this message translates to:
  /// **'When you switch this off, also switch Sure Companion off under Android\'s notification access, so Android stops offering it any notification.'**
  String get notificationsOffHint;

  /// No description provided for @notificationsAppsHeading.
  ///
  /// In en, this message translates to:
  /// **'Apps to read'**
  String get notificationsAppsHeading;

  /// No description provided for @notificationsNoApps.
  ///
  /// In en, this message translates to:
  /// **'No app chosen yet. Add the app that shows your payments.'**
  String get notificationsNoApps;

  /// No description provided for @notificationsAddApp.
  ///
  /// In en, this message translates to:
  /// **'Add an app'**
  String get notificationsAddApp;

  /// No description provided for @notificationsPickAppTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose an app'**
  String get notificationsPickAppTitle;

  /// No description provided for @notificationsPickAppSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get notificationsPickAppSearch;

  /// No description provided for @notificationsPickAppNone.
  ///
  /// In en, this message translates to:
  /// **'No apps found.'**
  String get notificationsPickAppNone;

  /// No description provided for @notificationsPickAppError.
  ///
  /// In en, this message translates to:
  /// **'The list of apps could not be read. Go back and try again.'**
  String get notificationsPickAppError;

  /// No description provided for @notificationsAppMasks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No mask yet} =1{1 mask} other{{count} masks}}'**
  String notificationsAppMasks(int count);

  /// No description provided for @notificationsReminderSwitch.
  ///
  /// In en, this message translates to:
  /// **'Draft also when no mask matches'**
  String get notificationsReminderSwitch;

  /// No description provided for @notificationsReminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A message of this app that no mask can read still becomes a draft with only the date and the text, so you do not miss a payment.'**
  String get notificationsReminderSubtitle;

  /// No description provided for @notificationsMasksHeading.
  ///
  /// In en, this message translates to:
  /// **'Masks'**
  String get notificationsMasksHeading;

  /// No description provided for @notificationsMasksHelp.
  ///
  /// In en, this message translates to:
  /// **'A mask says how a message of this app looks. The first mask that fits is used.'**
  String get notificationsMasksHelp;

  /// No description provided for @notificationsNoMasks.
  ///
  /// In en, this message translates to:
  /// **'No mask yet. Without one, messages only make date-only drafts (if switched on above).'**
  String get notificationsNoMasks;

  /// No description provided for @notificationsAddMask.
  ///
  /// In en, this message translates to:
  /// **'Add a mask'**
  String get notificationsAddMask;

  /// No description provided for @notificationsRemoveApp.
  ///
  /// In en, this message translates to:
  /// **'Stop reading this app'**
  String get notificationsRemoveApp;

  /// No description provided for @notificationsRemoveAppTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop reading this app?'**
  String get notificationsRemoveAppTitle;

  /// No description provided for @notificationsRemoveAppConfirm.
  ///
  /// In en, this message translates to:
  /// **'Its masks are deleted. Drafts it made stay.'**
  String get notificationsRemoveAppConfirm;

  /// No description provided for @notificationsRemove.
  ///
  /// In en, this message translates to:
  /// **'Stop reading'**
  String get notificationsRemove;

  /// No description provided for @maskNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New mask'**
  String get maskNewTitle;

  /// No description provided for @maskEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit mask'**
  String get maskEditTitle;

  /// No description provided for @maskEditorHelp.
  ///
  /// In en, this message translates to:
  /// **'Write the message as it looks and put {amount} where the amount stands and {merchant} where the shop\'s name stands. A * stands for any text that does not matter. Upper and lower case and extra spaces do not matter. Example: title {merchant}, text {amount} with Visa *'**
  String maskEditorHelp(String amount, String merchant);

  /// No description provided for @maskTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title pattern (optional)'**
  String get maskTitleLabel;

  /// No description provided for @maskTextLabel.
  ///
  /// In en, this message translates to:
  /// **'Text pattern (optional)'**
  String get maskTextLabel;

  /// No description provided for @maskTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Makes'**
  String get maskTypeLabel;

  /// No description provided for @maskAccountLabel.
  ///
  /// In en, this message translates to:
  /// **'Account (optional)'**
  String get maskAccountLabel;

  /// No description provided for @maskAccountNone.
  ///
  /// In en, this message translates to:
  /// **'No account'**
  String get maskAccountNone;

  /// No description provided for @maskCategoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category (optional)'**
  String get maskCategoryLabel;

  /// No description provided for @maskCategoryNone.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get maskCategoryNone;

  /// No description provided for @maskTestHeading.
  ///
  /// In en, this message translates to:
  /// **'Try it'**
  String get maskTestHeading;

  /// No description provided for @maskTestTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Example title'**
  String get maskTestTitleLabel;

  /// No description provided for @maskTestTextLabel.
  ///
  /// In en, this message translates to:
  /// **'Example text'**
  String get maskTestTextLabel;

  /// No description provided for @maskTestRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent messages of this app:'**
  String get maskTestRecent;

  /// No description provided for @maskTestNoMatch.
  ///
  /// In en, this message translates to:
  /// **'The mask does not fit this example.'**
  String get maskTestNoMatch;

  /// No description provided for @maskTestResult.
  ///
  /// In en, this message translates to:
  /// **'Fits. Amount: {amount}. Merchant: {merchant}.'**
  String maskTestResult(String amount, String merchant);

  /// No description provided for @maskTestNothing.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get maskTestNothing;

  /// No description provided for @maskProblemEmpty.
  ///
  /// In en, this message translates to:
  /// **'Write at least a title or a text pattern.'**
  String get maskProblemEmpty;

  /// No description provided for @maskProblemTwoAmounts.
  ///
  /// In en, this message translates to:
  /// **'{amount} may appear only once.'**
  String maskProblemTwoAmounts(String amount);

  /// No description provided for @maskProblemTwoMerchants.
  ///
  /// In en, this message translates to:
  /// **'{merchant} may appear only once.'**
  String maskProblemTwoMerchants(String merchant);

  /// No description provided for @maskProblemUnknown.
  ///
  /// In en, this message translates to:
  /// **'Only {amount} and {merchant} can stand in curly brackets.'**
  String maskProblemUnknown(String amount, String merchant);

  /// No description provided for @maskSave.
  ///
  /// In en, this message translates to:
  /// **'Save mask'**
  String get maskSave;

  /// No description provided for @maskDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete mask'**
  String get maskDelete;

  /// No description provided for @maskDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this mask?'**
  String get maskDeleteConfirmTitle;

  /// No description provided for @maskDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Messages it fitted are no longer read by it. Drafts it made stay.'**
  String get maskDeleteConfirmBody;

  /// No description provided for @maskSaveError.
  ///
  /// In en, this message translates to:
  /// **'The mask could not be saved. Try again.'**
  String get maskSaveError;

  /// No description provided for @paneLeaveFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Close the form on the right?'**
  String get paneLeaveFormTitle;

  /// No description provided for @paneLeaveFormBody.
  ///
  /// In en, this message translates to:
  /// **'What you typed there is not saved yet and would be lost.'**
  String get paneLeaveFormBody;

  /// No description provided for @paneLeaveFormKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get paneLeaveFormKeep;

  /// No description provided for @paneLeaveFormLeave.
  ///
  /// In en, this message translates to:
  /// **'Close it'**
  String get paneLeaveFormLeave;

  /// No description provided for @statsTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly stats'**
  String get statsTitle;

  /// No description provided for @statsCardHint.
  ///
  /// In en, this message translates to:
  /// **'Opens the monthly stats'**
  String get statsCardHint;

  /// No description provided for @statsExpenses.
  ///
  /// In en, this message translates to:
  /// **'Expenses'**
  String get statsExpenses;

  /// No description provided for @statsIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get statsIncome;

  /// No description provided for @statsDifference.
  ///
  /// In en, this message translates to:
  /// **'Difference'**
  String get statsDifference;

  /// No description provided for @statsPreviousMonth.
  ///
  /// In en, this message translates to:
  /// **'Previous month'**
  String get statsPreviousMonth;

  /// No description provided for @statsNextMonth.
  ///
  /// In en, this message translates to:
  /// **'Next month'**
  String get statsNextMonth;

  /// No description provided for @statsShowIncomeHint.
  ///
  /// In en, this message translates to:
  /// **'Shows the income ring outside'**
  String get statsShowIncomeHint;

  /// No description provided for @statsShowExpensesHint.
  ///
  /// In en, this message translates to:
  /// **'Shows the expenses ring outside'**
  String get statsShowExpensesHint;

  /// No description provided for @categoryUncategorized.
  ///
  /// In en, this message translates to:
  /// **'Uncategorized'**
  String get categoryUncategorized;

  /// No description provided for @statsNoExpenses.
  ///
  /// In en, this message translates to:
  /// **'No expenses in this month.'**
  String get statsNoExpenses;

  /// No description provided for @statsNoIncome.
  ///
  /// In en, this message translates to:
  /// **'No income in this month.'**
  String get statsNoIncome;

  /// No description provided for @statsNoAccounts.
  ///
  /// In en, this message translates to:
  /// **'No accounts are listed on the home screen, so there is nothing to count.'**
  String get statsNoAccounts;

  /// No description provided for @statsNoAccountsAdded.
  ///
  /// In en, this message translates to:
  /// **'No accounts are added to the app yet, so there is nothing to count.'**
  String get statsNoAccountsAdded;

  /// No description provided for @statsScopeHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get statsScopeHome;

  /// No description provided for @statsScopeAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get statsScopeAll;

  /// No description provided for @statsScopeHomeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Accounts on the home screen'**
  String get statsScopeHomeTooltip;

  /// No description provided for @statsScopeAllTooltip.
  ///
  /// In en, this message translates to:
  /// **'All accounts added to the app'**
  String get statsScopeAllTooltip;

  /// No description provided for @statsOtherCurrencies.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 transaction in another currency is not counted.} other{{count} transactions in other currencies are not counted.}}'**
  String statsOtherCurrencies(int count);

  /// No description provided for @statsPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String statsPercent(String percent);

  /// No description provided for @statsNotDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Not downloaded yet'**
  String get statsNotDownloaded;

  /// No description provided for @statsNotDownloadedBody.
  ///
  /// In en, this message translates to:
  /// **'This month is not on the phone yet. It can be downloaded while the server can be reached.'**
  String get statsNotDownloadedBody;

  /// No description provided for @statsDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get statsDownload;

  /// No description provided for @statsDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading…'**
  String get statsDownloading;

  /// No description provided for @statsDownloadOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline: try again when the server can be reached.'**
  String get statsDownloadOffline;

  /// No description provided for @statsDownloadProblem.
  ///
  /// In en, this message translates to:
  /// **'The month could not be downloaded. Try again later.'**
  String get statsDownloadProblem;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
