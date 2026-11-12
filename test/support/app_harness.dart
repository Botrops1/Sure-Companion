import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/app/app.dart';
import 'package:sure_companion/app/app_info.dart';
import 'package:sure_companion/data/repo/connection_repository.dart';
import 'package:sure_companion/security/safe_logger.dart';
import 'package:sure_companion/state/connection_controller.dart';
import 'package:sure_companion/sync/connection_service.dart';

import 'fake_sure.dart';
import 'memory_secret_store.dart';

const testAppInfo = AppInfo(
  version: '0.1.0',
  buildNumber: '7',
  buildTime: null,
);

/// The whole app on a fake Sure server and an in-memory secure storage.
class AppHarness {
  AppHarness({FakeSure? sure, MemorySecretStore? store})
    : sure = sure ?? (FakeSure()..upHosts.add('sure.example.ts.net')),
      store = store ?? MemorySecretStore();

  final FakeSure sure;
  final MemorySecretStore store;
  final SafeLogger log = SafeLogger();

  late ConnectionController controller;

  /// Starts the app like a new process would: reads the stored settings.
  Future<void> start(
    WidgetTester tester, {
    Size size = const Size(400, 1200),
    double textScale = 1,
  }) async {
    // A tall screen by default, so nothing needs scrolling in tests.
    // [size] is in dp (logical pixels).
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    controller = ConnectionController(
      ConnectionRepository(store),
      ConnectionService(sure.client(logger: log)),
      logger: log,
    );
    // A fresh app, not an update of an earlier one (it would keep its routes).
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      SureCompanionApp(
        appInfo: Future.value(testAppInfo),
        connection: controller,
      ),
    );
    await controller.load();
    await tester.pumpAndSettle();
  }
}

/// Pre-filled storage for "the owner already set the app up".
Map<String, String> setUpStorage({
  List<String> addresses = const ['https://sure.example.ts.net'],
  bool allowUnencrypted = false,
  String key = testKey,
}) => {
  'server_settings':
      '{"addresses":[${addresses.map((a) => '"$a"').join(',')}],'
      '"allowUnencrypted":$allowUnencrypted,"lastWorking":null}',
  'family': '{"id":"$familyId","name":"Test Family"}',
  'api_key': key,
};
