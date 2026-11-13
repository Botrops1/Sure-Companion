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

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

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
  /// **'Sure Companion needs the address of your Sure server. Add the address you use when you are away from home first (for example your Tailscale address), then a home-network address as a fallback. The app tries them in this order.'**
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
  /// **'Not used: unencrypted connections are switched off'**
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

  /// No description provided for @addressKindTailscale.
  ///
  /// In en, this message translates to:
  /// **'Tailscale address'**
  String get addressKindTailscale;

  /// No description provided for @addressKindHomeNetwork.
  ///
  /// In en, this message translates to:
  /// **'Home network address'**
  String get addressKindHomeNetwork;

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
  /// **'Only https:// and http:// addresses are possible.'**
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

  /// No description provided for @addressErrorHttpPublic.
  ///
  /// In en, this message translates to:
  /// **'Unencrypted http:// is only possible for home-network addresses such as 192.168.x.x. Use https:// for this address.'**
  String get addressErrorHttpPublic;

  /// No description provided for @addressErrorHttpNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This address is not encrypted (http). To use it, switch on “Allow unencrypted connection on my home network” below first.'**
  String get addressErrorHttpNotAllowed;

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

  /// No description provided for @allowUnencryptedTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow unencrypted connection on my home network'**
  String get allowUnencryptedTitle;

  /// No description provided for @allowUnencryptedWarning.
  ///
  /// In en, this message translates to:
  /// **'Without https, your key and your amounts travel unencrypted over the Wi-Fi, and anyone on that network could read them. This only works for addresses such as 192.168.x.x. A Tailscale https address is safer.'**
  String get allowUnencryptedWarning;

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
  /// **'The server is not reachable right now. Connect to Tailscale or your home Wi-Fi and try again. The key was not saved.'**
  String get keyErrorOffline;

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

  /// No description provided for @homeSettingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Connection settings'**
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

  /// No description provided for @homeViaTailscale.
  ///
  /// In en, this message translates to:
  /// **'Tailscale address'**
  String get homeViaTailscale;

  /// No description provided for @homeViaHomeNetwork.
  ///
  /// In en, this message translates to:
  /// **'home network address'**
  String get homeViaHomeNetwork;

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

  /// No description provided for @accountsShownHeading.
  ///
  /// In en, this message translates to:
  /// **'Shown on the home screen'**
  String get accountsShownHeading;

  /// No description provided for @accountsShownEmpty.
  ///
  /// In en, this message translates to:
  /// **'None yet. Tap an account below to show it.'**
  String get accountsShownEmpty;

  /// No description provided for @accountsOtherHeading.
  ///
  /// In en, this message translates to:
  /// **'Other accounts'**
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
  /// **'Investment, crypto, loan and credit card accounts are not offered.'**
  String get accountsHiddenNote;

  /// No description provided for @accountsShow.
  ///
  /// In en, this message translates to:
  /// **'Show {name} on the home screen'**
  String accountsShow(String name);

  /// No description provided for @accountsHide.
  ///
  /// In en, this message translates to:
  /// **'Hide {name} from the home screen'**
  String accountsHide(String name);

  /// No description provided for @accountsDragHandle.
  ///
  /// In en, this message translates to:
  /// **'Drag to change the order'**
  String get accountsDragHandle;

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
  /// **'Connection'**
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
  /// **'New entry'**
  String get homeNewEntry;

  /// No description provided for @homeAddToAccount.
  ///
  /// In en, this message translates to:
  /// **'New entry for {name}'**
  String homeAddToAccount(String name);

  /// No description provided for @queueWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry is waiting to be sent to Sure} other{{count} entries are waiting to be sent to Sure}}'**
  String queueWaiting(int count);

  /// No description provided for @queueNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry needs your attention} other{{count} entries need your attention}}'**
  String queueNeedsAttention(int count);

  /// No description provided for @queueUnsyncedFor.
  ///
  /// In en, this message translates to:
  /// **'Oldest entry: unsynced for {duration}'**
  String queueUnsyncedFor(String duration);

  /// No description provided for @queueSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get queueSending;

  /// No description provided for @queueSafe.
  ///
  /// In en, this message translates to:
  /// **'Nothing is lost. The entries are kept on this phone and sent as soon as the server can be reached.'**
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
  /// **'Every entry you saved is on the server.'**
  String get waitingEmptyBody;

  /// No description provided for @waitingIntro.
  ///
  /// In en, this message translates to:
  /// **'These entries are saved on this phone but the server does not have them (yet). Nothing here is ever deleted by the app.'**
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
  /// **'Try this entry again'**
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

  /// No description provided for @waitingLaterNote.
  ///
  /// In en, this message translates to:
  /// **'Changing or deleting an entry that is waiting comes in a following version of the app.'**
  String get waitingLaterNote;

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
  /// **'Sure kept reporting an error, so the app stopped trying. Check that this account is shared with your Sure user with full control, then try this entry again.'**
  String get entryStatusServerErrorStopped;

  /// No description provided for @entryStatusKey.
  ///
  /// In en, this message translates to:
  /// **'Not sent: your key does not work. Enter a new key on the home screen. The entry stays here.'**
  String get entryStatusKey;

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
  /// **'Sure has this entry, but with different values than you typed. It is kept as it is until you can decide what to do.'**
  String get entryStatusDiffers;

  /// No description provided for @entryStatusAccountGone.
  ///
  /// In en, this message translates to:
  /// **'The account of this entry no longer exists on the server, so it is not sent.'**
  String get entryStatusAccountGone;

  /// No description provided for @entryStatusCategoryGone.
  ///
  /// In en, this message translates to:
  /// **'The category of this entry no longer exists on the server, so it is not sent.'**
  String get entryStatusCategoryGone;

  /// No description provided for @entryStatusRefused.
  ///
  /// In en, this message translates to:
  /// **'Sure rejected this entry ({code}). It is kept here.'**
  String entryStatusRefused(String code);

  /// No description provided for @entryTitle.
  ///
  /// In en, this message translates to:
  /// **'New entry'**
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

  /// No description provided for @entryAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get entryAmountLabel;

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
  /// **'Entries are added to one of the accounts you chose for the home screen.'**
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

  /// No description provided for @entryCategoryRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a category.'**
  String get entryCategoryRequired;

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
  /// **'Note (optional)'**
  String get entryNoteLabel;

  /// No description provided for @entryNoteHelper.
  ///
  /// In en, this message translates to:
  /// **'If you leave this empty, the category name is used.'**
  String get entryNoteHelper;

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
  /// **'The entry could not be saved on this phone. Nothing was changed. Try again.'**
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
  /// **'Saved on this phone, but Sure rejected it ({code}). The entry is kept and needs your attention.'**
  String entryResultRefused(String code);

  /// No description provided for @entryResultGone.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. It cannot be sent: its account or category no longer exists on the server. It needs your attention.'**
  String get entryResultGone;

  /// No description provided for @entryResultDiffers.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. Sure has it, but with different values. The entry is kept and needs your attention.'**
  String get entryResultDiffers;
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
