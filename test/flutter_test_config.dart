import 'dart:async';

import 'package:drift/drift.dart' show driftRuntimeOptions;

/// Runs before every test file. Tests open several in-memory databases in one
/// run (a "restart" of the app, a wrong-key check), which drift warns about in
/// debug builds. The app itself opens exactly one.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  await testMain();
}
