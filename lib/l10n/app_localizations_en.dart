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
  String get homeFoundationsTitle => 'Foundations build';

  @override
  String get homeFoundationsBody =>
      'This version only checks that the app installs, updates and starts. Features arrive in later steps.';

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
}
